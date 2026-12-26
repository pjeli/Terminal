local ns = select(2, ...)
local L = ns.L
local I = ns.Integrations
local Safe = ns.Safe -- (Util.lua)
local RunSliced, WaypointLink, NearestSpawn = I.RunSliced, I._.WaypointLink, I._.NearestSpawn

----------------------------------------------------------------------
-- Questie
----------------------------------------------------------------------

local npc = { list = nil, busy = false, on = false }
I.npc = npc
local qdb = { list = nil, busy = false }
I.qdb = qdb

-- The data comes from QuestieData.lua: the QuestieDB addon alone, or through Questie (same data).
local QD = ns.QuestieData
local function QuestieReady() return QD.Ready() end -- (the data can be read: QuestieDB loaded, and Questie ready if installed)
local function QDB() return QD.DB() end

--- One field of a Questie NPC (minLevel, maxLevel, zoneID, npcFlags...), for the search filters.
-- the small fields filters ask of every NPC row on every keystroke ("vendor", "nearest repair"): read once per NPC
-- (rank: QuestieDB's npc field 6, cmangos' creature_template rank: 0 normal, 1 elite, 2 rare elite, 3 world boss, 4
-- rare; read as its own field, nil when a version has none.)
local SMALL = { npcFlags = true, friendlyToFaction = true, minLevel = true, maxLevel = true, zoneID = true, subName = true,
	subNameEn = true, rank = true }
I.NPC_RANKS = { elite = { [1] = true, [2] = true }, rare = { [2] = true, [4] = true }, rareelite = { [2] = true }, boss = { [3] = true } }
--- An NPC's rank as the game names it ("Elite", "Rare", "Rare Elite", "Boss"), or nil for a normal one.
function I.NpcRankName(id)
	local r = ns.Num(id and I.NpcField(id, "rank"))
	-- (the fallbacks Terminal's own texts; "Rare Elite" one text, not two words put together in English order: review)
	if r == 1 then return ns.GameText("ELITE", L["Elite"]) end
	if r == 2 then return L["Rare Elite"] end
	if r == 3 then return ns.GameText("BOSS", L["Boss"]) end
	if r == 4 then return ns.GameText("ITEM_QUALITY3_DESC", L["Rare"]) end
	return nil
end
-- "subNameEn": an NPC's title as QuestieDB's base data has it, in English, on a client in another language (QuestieDB
-- translates titles there: "Bergbaulehrer", "Maître des mineurs"; Terminal matches titles in English). Nil on an
-- English client, or from a QuestieDB that can't say (no GetRaw): the title as read then
local ENGLISH_CLIENT = ns.LOCALE == nil or ns.LOCALE == "enUS" or ns.LOCALE == "enGB"
local function Query(DB, id, field)
	if field == "subNameEn" then
		if ENGLISH_CLIENT or not DB.RawNPCSingle then return nil end
		return ns.Str(Safe(DB.RawNPCSingle, id, "subName"))
	end
	return Safe(DB.QueryNPCSingle, id, field)
end
local fieldCache, NONE, fieldFrom = {}, {}, nil
function I.NpcField(id, field)
	-- (a small field read before: from the cache, without asking for the database first)
	if fieldFrom and SMALL[field] then
		local byId = fieldCache[field]
		local v = byId and byId[id]
		if v ~= nil then
			if v == NONE then return nil end
			return v
		end
	end
	local DB = QDB()
	if not DB then return nil end
	if not SMALL[field] then return Query(DB, id, field) or nil end
	if fieldFrom ~= DB then fieldCache, fieldFrom = {}, DB end -- (another database: QuestieDB reloaded, tests)
	local byId = fieldCache[field]
	if not byId then byId = {}; fieldCache[field] = byId end
	local v = byId[id]
	if v == nil then
		v = Query(DB, id, field)
		if v == nil then v = NONE end
		byId[id] = v
	end
	if v == NONE then return nil end
	return v
end
I.ClearNpcFields = function() fieldCache = {} end

--- Questie's names for the NPC flag bits (they differ between game versions).
function I.NpcFlagDefs()
	local DB = QDB()
	return DB and DB.npcFlags or nil
end
I._.ClearNpcFields = I.ClearNpcFields

-- Each list's names are also kept as one text ("\n<name, lowercase>\t<id>" per line), for the
-- "Search Questie for this" rows: built along with the list the first time, and kept when the list
-- is freed, so plain searches never need the list itself (npc.names, qdb.names; FindNames).

-- an NPC's title ("Mining Trainer", "Banker"), lowercase too: searched as the row's text ("mining trainer in org")
local function NpcSub(DB, id)
	local sub = ns.Str(Safe(DB.QueryNPCSingle, id, "subName"))
	if not sub then return nil end
	return sub, ns.Lower(sub)
end

-- (and what another part of Terminal adds to an NPC's text: a hunter's beasts to tame, OneForAll's: "tameable cat
-- teaches bite 4;"; I.NpcExtraText, Pets.lua)
local function NpcListRow(DB, id, name, meta)
	local lname = ns.Lower(name)
	local sub, lsub = NpcSub(DB, id)
	local x = I.NpcExtraText and I.NpcExtraText(id)
	local text = x and ((lsub and (lsub .. " ") or "") .. x) or lsub
	return setmetatable({ _compact = true, key = id, name = name, _lname = lname, sub = sub, _ltext = text }, meta), lname, lsub
end

--- I.NpcExtraText changed (a hunter's pets added): the NPC list made already gets the beasts' words.
function I.NpcExtrasChanged()
	if not (npc.list and I.NpcExtraText) then return end
	for _, r in ipairs(npc.list) do
		local x = I.NpcExtraText(rawget(r, "key"))
		if x then
			local sub = rawget(r, "sub")
			r._ltext = (sub and (ns.Lower(sub) .. " ") or "") .. x
		end
	end
end

local function IndexNPCs(after)
	local function finish() if after then after() end end
	if npc.list or npc.busy or not QuestieReady() then return finish() end
	local DB = QDB()
	if not DB then return finish() end
	-- (its database without the calls Terminal reads: said, not an empty list with no word why)
	-- (npc.failed: .integrations says so, not "indexing NPCs..." for the rest of the session)
	if type(DB.QueryNPCSingle) ~= "function" or type(DB.NpcIds) ~= "function" then
		npc.failed = true
		I.Failed("Questie", L["@npc is unavailable."], "QueryNPCSingle " .. type(DB.QueryNPCSingle) .. ", NpcIds " .. type(DB.NpcIds))
		return finish()
	end
	local okIds, ids = pcall(DB.NpcIds)
	if not okIds or type(ids) ~= "table" then
		npc.failed = true
		I.Failed("Questie", L["@npc is unavailable."], "NpcIds: " .. tostring(ids))
		return finish()
	end
	npc.busy, npc.failed = true, nil
	local out, meta = {}, npc.meta
	local names = not npc.names and {} or nil
	RunSliced("questie: NPCs", #ids, function(i)
		local id = ids[i]
		local name = Safe(DB.QueryNPCSingle, id, "name")
		if ns.Str(name) then
			-- compact: the name, title and id; everything else is shared (npc.meta)
			local row, lname, lsub = NpcListRow(DB, id, name, meta)
			out[#out + 1] = row
			-- (the title on the name's line: "mining trainer" finds Makaru; the name shown comes from the id)
			if names then names[#names + 1] = "\n" .. lname .. (lsub and (" <" .. lsub .. ">") or "") .. "\t" .. id end
		end
	end, function()
		-- (ids but not one name: the database's shape changed; said, not an empty @npc with no word why.)
		if #ids > 0 and #out == 0 then I.Failed("Questie", L["@npc is unavailable."], "QueryNPCSingle(id, \"name\"): no names") end
		npc.list, npc.busy, npc.count = out, false, #out -- (count: said by .integrations once the list is freed)
		if names then npc.names, npc.nameQuery = table.concat(names) .. "\n", "QueryNPCSingle" end
		local p = ns.providers.npc
		if p then
			p._dirty = true
			-- built at login, never searched: freed like an unused list (~5 MB for WoW Forever's 11.7k NPCs); the names
			-- text stays for the hint rows, and the next @npc search builds it again
			if not p._usedAt then p._usedAt = GetTime() end
		end
		if ns.UI and ns.UI:IsShown() then ns.UI:QuietRedo() end -- (held for F5 when a list is shown)
		finish()
	end)
end

--- How many names in the text have every typed word (up to 100), the first one's id, the
--- first FEW ids (a list with only one or two matches shows them as results, not as a hint), and
--- the first one's line (its name, and an NPC's title in <>).
--- Scans for the longest word with a plain find (C speed) and checks the others on its line.
--- tick: called every so often (the search's own budget check, which may pause it a frame).
local function FindNames(blob, tokens, tick)
	if type(blob) ~= "string" or #tokens == 0 then return nil, 0 end
	local lead = tokens[1]
	for k = 2, #tokens do if #tokens[k] > #lead then lead = tokens[k] end end
	local pos, count, firstId, looked, ids, firstLine = 1, 0, nil, 0, {}, nil
	-- the one named: the name exactly as typed first, then one with the words in its name (not its title), then the
	-- first
	local phrase, rank = table.concat(tokens, " "), 0
	while count < 100 do
		local at = blob:find(lead, pos, true)
		if not at then break end
		local lineEnd = blob:find("\n", at, true) or (#blob + 1)
		local tab = blob:find("\t", at, true)
		if tab and tab < lineEnd then -- (a match in the name, not in the id after it)
			local all, name = true, nil
			-- the line cut out only to check the other words, or while a better line may come
			if #tokens > 1 or rank < 3 then
				local from = math.max(1, at - 120)
				local back = blob:sub(from, at):match(".*\n()")
				name = blob:sub(back and (from + back - 1) or at, tab - 1)
				for k = 1, #tokens do
					if tokens[k] ~= lead and not name:find(tokens[k], 1, true) then all = false break end
				end
			end
			if all then
				count = count + 1
				local id = tonumber(blob:sub(tab + 1, lineEnd - 1))
				if name and rank < 3 then
					local own, r = name:match("^(.-) <") or name, 1
					if own == phrase then r = 3
					else
						r = 2
						for k = 1, #tokens do if not own:find(tokens[k], 1, true) then r = 1 break end end
					end
					if r > rank then rank, firstId, firstLine = r, id, name end
				end
				firstId = firstId or id
				if id and #ids < I.HINT_FEW then ids[#ids + 1] = id end
			end
		end
		pos = lineEnd
		looked = looked + 1
		if tick and looked % 64 == 0 then tick() end
	end
	return firstId, count, ids, firstLine
end
I.FindNames = FindNames

--- Is the line exactly a quest's or an NPC's whole name (Questie's)? "What Is Going On?" is a quest, not the calendar's
--- question.
function I.IsName(text)
	if type(text) ~= "string" then return false end
	local lt = ns.Lower(text):gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
	if lt == "" then return false end
	for _, t in ipairs({ qdb, npc }) do
		local blob = t.names
		if type(blob) == "string" and (blob:find("\n" .. lt .. "\t", 1, true) or blob:find("\n" .. lt .. " <", 1, true)) then
			return true
		end
	end
	return false
end

--- The NPC whose whole name is `lname` (lowercase), from the names text (which outlives the list: no list built, none
--- kept alive): its id, or nil.
function I.NpcIdNamed(lname)
	local blob = npc.names
	if type(blob) ~= "string" or type(lname) ~= "string" or lname == "" then return nil end
	local at, stop = blob:find("\n" .. lname .. "\t", 1, true)
	if not at then at, stop = blob:find("\n" .. lname .. " <", 1, true) end
	if not at then return nil end
	local tab = blob:find("\t", stop, true)
	local lineEnd = blob:find("\n", stop, true) or (#blob + 1)
	return tab and tab < lineEnd and tonumber(blob:sub(tab + 1, lineEnd - 1)) or nil
end

--- Every NPC whose whole name is `lname`, as I.NpcIdNamed finds one: their ids ({} none).
function I.NpcIdsNamed(lname)
	local blob, ids = npc.names, {}
	if type(blob) ~= "string" or type(lname) ~= "string" or lname == "" then return ids end
	for _, after in ipairs({ "\t", " <" }) do
		local want, from = "\n" .. lname .. after, 1
		while true do
			local at, stop = blob:find(want, from, true)
			if not at then break end
			local tab, lineEnd = blob:find("\t", stop, true), blob:find("\n", stop, true) or (#blob + 1)
			local id = tab and tab < lineEnd and tonumber(blob:sub(tab + 1, lineEnd - 1))
			if id then ids[#ids + 1] = id end
			from = stop
		end
	end
	return ids
end

--- The NPC called `name` in English (as Terminal's own data names someone: the Legacy rewards' innkeeper): its id,
--- or nil. An English client's names text says. On another, QuestieDB translates names, so its untranslated ones are
--- read (GetRaw) rather than not finding him: every NPC once, into one text ("\nname\tid") kept for the session (before,
--- each name asked for read them all again until found). That's 120 ms, and its askers, Legacy's innkeeper and a
--- recipe's vendor, answer in the same call: so the idle warm-up reads them ahead, a slice a frame, once Questie's quests
--- are in; asked for before that's done, what's left is read at once.
I.NAMES_ENGLISH = ENGLISH_CLIENT -- (tests: another client's)
local englishFrom, english = nil, nil -- the database read; { ids, out, at (the next NPC) } while reading, then { names }
local function EnglishStart()
	local DB = QDB()
	if not (DB and DB.RawNPCSingle and DB.NpcIds) then return nil end
	if englishFrom ~= DB then englishFrom, english = DB, nil end
	if not english then
		local ids = DB.NpcIds() or {}
		if #ids == 0 then return nil end -- (not in yet: asked again)
		english = { ids = ids, raw = DB.RawNPCSingle, out = {}, at = 1 }
	end
	return english
end
local function EnglishOne(e)
	local id = e.ids[e.at]
	local n = Safe(e.raw, id, "name")
	if type(n) == "string" then e.out[#e.out + 1] = "\n" .. n .. "\t" .. id end
	e.at = e.at + 1
end
local function EnglishDone(e)
	e.names = table.concat(e.out) .. "\n"
	ns:Trace(("questie: %d NPCs read for their English names"):format(#e.ids))
	e.ids, e.out, e.raw = nil, nil, nil
end
function I.WarmEnglishNames()
	if I.NAMES_ENGLISH then return end
	local e = EnglishStart()
	if not e or e.names or e.at > 1 then return end
	RunSliced("questie: English names", #e.ids, function(i)
		if not e.names and i >= e.at then EnglishOne(e) end
	end, function()
		if not e.names then EnglishDone(e) end
	end)
end
ns:AfterWarm("questie", I.WarmEnglishNames)
function I.NpcIdNamedEnglish(name)
	if type(name) ~= "string" or name == "" then return nil end
	local id = I.NpcIdNamed(ns.Lower(name))
	if id or I.NAMES_ENGLISH then return id end
	local e = EnglishStart()
	if not e then return nil end
	if not e.names then
		while e.at <= #e.ids do EnglishOne(e) end
		EnglishDone(e)
	end
	local _, stop = e.names:find("\n" .. name .. "\t", 1, true) -- (the first of a name)
	return stop and tonumber(e.names:match("^%d+", stop + 1)) or nil
end

--- Are these words, in this order, whole words of an NPC's or a quest's name (not a title)? "dalaran mage", "stockade
--- guard", "orgrimmar reveler" are NPCs, not mages in Dalaran: Simple mode then reads no place in them.
function I.NamedAs(tokens)
	if #tokens < 2 then return false end
	local phrase = table.concat(tokens, " ")
	for _, t in ipairs({ npc, qdb }) do
		local blob, pos = t.names, 1
		while type(blob) == "string" do
			local at, stop = blob:find(phrase, pos, true)
			if not at then break end
			local lineEnd = blob:find("\n", stop, true) or (#blob + 1)
			local tab = blob:find("\t", stop, true)
			local from = math.max(1, at - 120)
			local back = blob:sub(from, at):match(".*\n()")
			local head = back and blob:sub(from + back - 1, at - 1) or ""
			if tab and tab < lineEnd and not head:find("<", 1, true)
				and not blob:sub(at - 1, at - 1):find("%w") and not blob:sub(stop + 1, stop + 1):find("%w") then
				return true
			end
			pos = stop + 1
		end
	end
	return false
end

--- The provider's hintFind: the first matching name (as the game writes it), the count, the first ids (UI shows those
--- rows themselves when there are only a few: hintRow), and the first match's line in the index ("kyra boucher <reagent
--- vendor>": lowercase, an NPC's title in <>), for the overview to tell a match in the name from one in the title.
local function HintFind(t, tokens, tick)
	local id, count, ids, line = FindNames(t.names, tokens, tick)
	if not id then return nil, 0 end
	local DB = QDB()
	local name = DB and t.nameQuery and Safe(DB[t.nameQuery], id, "name")
	return type(name) == "string" and name or tostring(id), count, ids, line
end

--- A list's row by id: from the list when it's built (sorted by id: a binary search), else made
--- on the spot like the list makes it (the NPC list may have been freed; quests still indexing).
local function ListRow(list, id)
	if not list then return nil end
	local lo, hi = 1, #list
	while lo <= hi do
		local mid = math.floor((lo + hi) / 2)
		local k = rawget(list[mid], "key")
		if k == id then return list[mid] elseif k < id then lo = mid + 1 else hi = mid - 1 end
	end
end

local function NpcHintRow(_, id)
	local row = ListRow(npc.list, id)
	if row then return row end
	local DB = QDB()
	local name = DB and Safe(DB.QueryNPCSingle, id, "name")
	if not ns.Str(name) then return nil end
	return (NpcListRow(DB, id, name, npc.meta))
end

local function QuestHintRow(_, id)
	local row = ListRow(qdb.list, id)
	if row then return row end
	local DB = QDB()
	local name = DB and Safe(DB.QueryQuestSingle, id, "name")
	if not ns.Str(name) then return nil end
	return setmetatable({ _compact = true, key = id, name = name, _lname = ns.Lower(name),
		level = Safe(DB.QueryQuestSingle, id, "questLevel"), _ltext = "quest questie" }, qdb.meta)
end

-- rows by id for the chains (Chains.lua: an item's sellers and droppers, a quest that rewards it)
function I.NpcRow(id) return NpcHintRow(nil, id) end
function I.QuestRow(id) return QuestHintRow(nil, id) end
--- One field of Questie's item (vendors, npcDrops, objectDrops, questRewards...), or nil.
function I.ItemField(id, field)
	local DB = QDB()
	return DB and DB.QueryItemSingle and Safe(DB.QueryItemSingle, id, field) or nil
end
--- A game object's name (a vein, a herb, a chest), or nil.
function I.ObjectName(id)
	local DB = QDB()
	local name = DB and DB.QueryObjectSingle and Safe(DB.QueryObjectSingle, id, "name")
	return ns.Str(name)
end

--- Where the NPC stands: uiMapID, position {x,y} (0-1), and whether that's a dungeon's
--- entrance rather than the NPC itself.
local function NpcLocation(id)
	local DB = QDB()
	local spawnsByZone = DB and Safe(DB.QueryNPCSingle, id, "spawns")
	if type(spawnsByZone) ~= "table" and DB and DB.GetNPC then
		local n = Safe(DB.GetNPC, DB, id)
		spawnsByZone = type(n) == "table" and n.spawns or nil
	end
	if type(spawnsByZone) ~= "table" then return end
	-- (the first area pairs gave and its first spawn, while the row's "N yd" and arrow are its nearest spawn on your
	-- continent: "nearest murloc forager" said 10 yd, Enter showed another zone and pinned it there, and ">> party"
	-- linked that spot. Where you are known: that same spawn.)
	local ui, c, isDoor = NearestSpawn(spawnsByZone, I.Here())
	if ui then return ui, { x = c[1] / 100, y = c[2] / 100 }, isDoor end
	-- (else the areas in order, the same answer every time; one out in the world before a dungeon's entrance)
	local zones = {}
	for zone in pairs(spawnsByZone) do if type(zone) == "number" then zones[#zones + 1] = zone end end
	table.sort(zones)
	local door
	for _, zone in ipairs(zones) do
		local spawns = spawnsByZone[zone]
		c = type(spawns) == "table" and spawns[1]
		-- (a dungeon's: its entrance, whatever spot it has inside (Questie's { -1, -1 } for most))
		local doors = type(c) == "table" and I.Entrances and I.Entrances(zone)
		if doors then
			if not door then door = { doors[1][1], { x = doors[1][2][1] / 100, y = doors[1][2][2] / 100 } } end
		elseif type(c) == "table" and c[1] and c[1] >= 0 then
			ui = QD.UiMapOfArea(zone)
			if ui then return ui, { x = c[1] / 100, y = c[2] / 100 } end
		end
	end
	if door then return door[1], door[2], true end
end

local function ShowNpc(e)
	local M = ns.Maps
	local mapID, pos, dungeon = NpcLocation(e.npcID)
	if not mapID then
		ns:Print(L["Questie has no known location for %s."]:format(e.npcName or e.name))
		return
	end
	if not InCombatLockdown() then
		-- Questie's own marker for it on the map
		local QM = QD.Module("QuestieMap")
		if QM and QM.ShowNPC then Safe(QM.ShowNPC, QM, e.npcID) end
	end
	M.ShowAfter({ name = (e.npcName or e.name) .. (dungeon and (" " .. L["(dungeon entrance)"]) or ""), mapID = mapID, pos = pos })
end

local function NpcPin(e)
	local mapID, pos = NpcLocation(e.npcID or (e.kind == "npc" and rawget(e, "key")) or nil)
	local name = e.npcName or e.name
	if not mapID then
		ns:Print(L["Questie has no known location for %s."]:format(name))
	else
		local pin = ns.Maps.Place({ name = name, mapID = mapID, pos = pos })
		if pin then ns:Print(ns.Maps.PinLine(pin, name)) return end
		ns:Print(L["Can't set a waypoint there."])
	end
end

I.NpcPin = NpcPin -- (the console's pin)

--- A map pin link where the NPC stands, for chat (>> party): the waypoint is set (a C API), then its link.
function I.NpcPinLink(e)
	local mapID, pos = NpcLocation(e.npcID)
	if not (mapID and pos and ns.Maps and ns.Maps.Place and ns.Maps.Place({ name = e.name, mapID = mapID, pos = pos }, true)) then return nil end -- (the game's pin: its link)
	return WaypointLink()
end

-- Shift+Enter targets the NPC: "/targetexact <name>" on the secure macro button, pressed by the game
-- (targeting is protected: never from Terminal's code). The waypoint stays on Enter (the map opens on
-- the NPC and pins it, Maps.ShowAfter); without the press (in combat: Enter can't be bound then),
-- Shift+Enter says so and only pins it.
local function TargetMacro(e) return "/targetexact " .. (e.npcName or e.name) end
local NPC_TARGET = { macro = TargetMacro }
local NeverTargeted = ns.Never
local function TargetFallback(e)
	if InCombatLockdown() then ns:Print(L["In combat: can't target %s from here; pinning it instead."]:format(tostring(e.name))) end
	NpcPin(e)
end

local function OpenNpcDirect(e)
	-- no press could be set up: the map shown already shows it; else it's pinned and where to open the map said (never
	-- opened from Terminal's own code: it taints the map)
	if InCombatLockdown() then ns:Print(L["In combat: can't open %s now."]:format(e.name)) return end
	if not NpcLocation(e.npcID) then -- nowhere to show it: leave the map alone
		ns:Print(L["Questie has no known location for %s."]:format(e.npcName or e.name))
		return
	end
	if ns.Maps.MapOpen() then C_Timer.After(0.1, function() ShowNpc(e) end) return end
	NpcPin(e)
	ns:Print(L["Open %s from its button or key (opening it from Terminal's own code would taint it)."]:format(L["World Map"]))
end

-- (for QuestieQuests.lua: the quest rows' actions and the providers' setup)
local IP = I._
IP.HintFind, IP.NpcHintRow, IP.QuestHintRow, IP.IndexNPCs, IP.NpcLocation = HintFind, NpcHintRow, QuestHintRow, IndexNPCs, NpcLocation
IP.ShowNpc, IP.NpcPin, IP.OpenNpcDirect = ShowNpc, NpcPin, OpenNpcDirect
IP.NPC_TARGET, IP.NeverTargeted, IP.TargetFallback = NPC_TARGET, NeverTargeted, TargetFallback
