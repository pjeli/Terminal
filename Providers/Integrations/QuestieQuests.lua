local ns = select(2, ...)
local L = ns.L
local I = ns.Integrations
local Safe = ns.Safe -- (Util.lua)
local RunSliced = I.RunSliced
local npc, qdb = I.npc, I.qdb
local QD = ns.QuestieData
local QuestieReady = QD.Ready -- (the data can be read: QuestieDB loaded, and Questie ready if installed)
local function QDB() return QD.DB() end
local IP = I._
local HintFind, NpcHintRow, QuestHintRow, IndexNPCs, NpcLocation = IP.HintFind, IP.NpcHintRow, IP.QuestHintRow, IP.IndexNPCs, IP.NpcLocation
local ShowNpc, OpenNpcDirect = IP.ShowNpc, IP.OpenNpcDirect
local NPC_TARGET, NeverTargeted, TargetFallback, ClearNpcFields = IP.NPC_TARGET, IP.NeverTargeted, IP.TargetFallback, IP.ClearNpcFields

----------------------------------------------------------------------
-- Questie's quests (@questie), and the Questie providers (@npc, @mailbox, @questie)
----------------------------------------------------------------------

--- A quest's objectives ("Bring Sharptalon's Claw to Senani Thunderheart...") from Questie's
--- database, lowercased for the search, or nil. Questie keeps them as a list of lines.
local function ObjectivesText(DB, id)
	local t = Safe(DB.QueryQuestSingle, id, "objectivesText")
	if type(t) == "table" then
		local parts = {}
		for _, line in ipairs(t) do
			if type(line) == "string" and not (issecretvalue and issecretvalue(line)) then parts[#parts + 1] = line end
		end
		t = table.concat(parts, " ")
	end
	if ns.Str(t) then return ns.Lower(t) end
end

--- Quest names, levels, zones and objectives from Questie's database, a slice at a time.
local function IndexQuests()
	if qdb.list or qdb.busy or not QuestieReady() then return end
	local DB = QDB()
	if not DB then return end
	if type(DB.QueryQuestSingle) ~= "function" or type(DB.QuestIds) ~= "function" then -- (said: I.Failed)
		I.Failed("Questie", L["@questie is unavailable."], "QueryQuestSingle " .. type(DB.QueryQuestSingle) .. ", QuestIds " .. type(DB.QuestIds))
		return
	end
	local okIds, ids = pcall(DB.QuestIds)
	if not okIds or type(ids) ~= "table" then
		I.Failed("Questie", L["@questie is unavailable."], "QuestIds: " .. tostring(ids))
		return
	end
	qdb.busy = true
	local out = {}
	local zones = {} -- zoneOrSort -> { name, searchable text }: thousands of quests share a few hundred zones
	local function Zone(zone)
		local z = zones[zone]
		if not z then
			local zname = type(zone) == "number" and zone > 0 and C_Map and C_Map.GetAreaInfo and Safe(C_Map.GetAreaInfo, zone) or nil
			zname = type(zname) == "string" and zname or nil
			z = { zname, ns.Lower("quest questie " .. (zname or "")) }
			zones[zone] = z
		end
		return z
	end
	local names = not qdb.names and {} or nil
	RunSliced("questie: quests", #ids, function(i)
		local id = ids[i]
		local name = Safe(DB.QueryQuestSingle, id, "name")
		if ns.Str(name) then
			local z = Zone(Safe(DB.QueryQuestSingle, id, "zoneOrSort") or 0)
			-- searched too: who to talk to, what to kill or bring, where
			local obj = ObjectivesText(DB, id)
			local lname = ns.Lower(name)
			out[#out + 1] = setmetatable({
				_compact = true, key = id, name = name, _lname = lname,
				level = Safe(DB.QueryQuestSingle, id, "questLevel"),
				zone = z[1],
				_ltext = obj and (z[2] .. " " .. obj) or z[2],
			}, qdb.meta)
			if names then names[#names + 1] = "\n" .. lname .. "\t" .. id end
		end
	end, function()
		-- (ids but not one name: the database's shape changed; said, not an empty @questie with no word why.)
		if #ids > 0 and #out == 0 then I.Failed("Questie", L["@questie is unavailable."], "QueryQuestSingle(id, \"name\"): no names") end
		qdb.list, qdb.busy = out, false
		if names then qdb.names, qdb.nameQuery = table.concat(names) .. "\n", "QueryQuestSingle" end
		ns:Changed("questie")
		-- the towns' middles from the quests' words, for "vendor goldshire" (a few a frame, a little later)
		-- (in a fight it waits for the fight to end: Places.lua)
		C_Timer.After(2, function() I.BuildTowns() end)
		-- the items quests reward (Rewards.lua: "outlaw sabre quest"), a little later again
		C_Timer.After(4, function() if ns.QuestRewards then ns.QuestRewards.Build() end end)
		if ns.UI and ns.UI:IsShown() then ns.UI:QuietRedo() end -- (held for F5 when a list is shown)
	end)
end

--- Who starts a quest: an NPC id, or a word for what else does ("an object", "an item"). Of several NPCs, one of yours
--- (Pipes.Friendly, as is:foryou counts a quest yours when any giver is), the nearest of those: until 1.6.8 the first
--- listed, maybe the other side's, whose distance and map pin the quest's row then gave (the mismatch hunt).
local function GiverRow(nid) return I.NpcRow and I.NpcRow(nid) or nil end
local function GiverDistance(nid, here)
	if type(nid) ~= "number" then return false end
	return here and I.NpcDistance and I.NpcDistance(nid, here) or nil
end
local function QuestGiver(id)
	local DB = QDB()
	local by = DB and Safe(DB.QueryQuestSingle, id, "startedBy")
	if type(by) ~= "table" then return nil end
	if type(by[1]) == "table" and by[1][1] then
		local pick = by[1][1]
		if by[1][2] then
			pick = I.PickFriendly(by[1], GiverRow, GiverDistance, I.Here and I.Here() or nil) or by[1][1]
		end
		local name = Safe(DB.QueryNPCSingle, pick, "name")
		return pick, type(name) == "string" and name or nil
	end
	if type(by[2]) == "table" and by[2][1] then return nil, nil, L["an object"] end
	if type(by[3]) == "table" and by[3][1] then return nil, nil, L["an item"] end
end

I.QuestGiver = QuestGiver -- (Rewards.lua: the quests whose reward is an upgrade, their giver's distance)

-- What each NPC sells and drops, by NPC, and what each container holds (1.15.9: a clam, a lockbox: `held`, by item id; a
-- chest, a vein: `chest`, by object id): Questie keeps it by item (each item's vendors, npcDrops, itemDrops and
-- objectDrops), so every item is
-- read once, in slices, the first time it's asked (I.NpcItems), or at once for the Console (I.BuildNpcItems, its shell
-- waiting while it does), and let go after I.NPC_ITEMS_IDLE seconds unused. { sold = { [npc] = { item ids } }, drops =
-- { ... } }.
I.NPC_ITEMS_IDLE = 600
local npcItems -- (nil: not read; .building while it's read; .done)
local NPC_ITEM_FIELDS = { sold = "vendors", drops = "npcDrops", held = "itemDrops", chest = "objectDrops" }
local function NpcItemsNew() return { sold = {}, drops = {}, held = {}, chest = {} } end
local function NpcItemsAdd(DB, t, id)
	for which, field in pairs(NPC_ITEM_FIELDS) do
		local list = Safe(DB.QueryItemSingle, id, field)
		if type(list) == "table" then
			local by = t[which]
			for _, n in pairs(list) do
				if type(n) == "number" then
					local l = by[n]
					if not l then l = {}; by[n] = l end
					l[#l + 1] = id
				end
			end
		end
	end
end
-- (let go by Core.lua's idle sweep, once a minute: unused for I.NPC_ITEMS_IDLE)
local function NpcItemsIdle(now)
	local t = npcItems
	if t and t.done and (now or GetTime()) - (t.usedAt or 0) >= I.NPC_ITEMS_IDLE then npcItems = nil end
end
ns.idleHolds = ns.idleHolds or {}
ns.idleHolds[#ns.idleHolds + 1] = NpcItemsIdle
local function ItemIds(DB)
	if not (DB and DB.QueryItemSingle and DB.ItemIds) then return nil end
	local ok, ids = pcall(DB.ItemIds)
	return ok and type(ids) == "table" and ids or nil
end
--- The items an NPC sells (`which` "sold") or drops ("drops"), item ids; nil and true while they're still being read
--- (asked again once they're in: the search's loading); nil, nil without Questie.
function I.NpcItems(npcID, which)
	local t = npcItems
	if t and t.done then
		t.usedAt = GetTime()
		return t[which] and t[which][npcID] or {}
	end
	if t and t.building then return nil, true end
	local DB = QDB()
	local ids = ItemIds(DB)
	if not ids then return nil, nil end
	t = NpcItemsNew()
	t.building = true
	npcItems = t
	-- (t.dropped: the Console read it all at once meanwhile, I.BuildNpcItems; this one stops)
	RunSliced("questie: what NPCs sell and drop", #ids, function(i) if not t.dropped then NpcItemsAdd(DB, t, ids[i]) end end, function()
		if t.dropped then return end
		t.building, t.done, t.usedAt = nil, true, GetTime()
		if ns.UI and ns.UI:IsShown() and ns.UI.RetryWhenLoaded and ns.UI.edit then ns.UI:RetryWhenLoaded(ns.UI.edit:GetText()) end
	end)
	return nil, true
end
--- The objects something is found in, by this (lowercase) name: their ids ({} none), or nil and true while they're read.
function I.ChestsNamed(lname)
	local _, busy = I.NpcItems(0, "chest")
	if busy then return nil, true end
	local t = npcItems
	if not t then return {} end
	if not t.chestNames then
		t.chestNames = {}
		for id in pairs(t.chest) do
			local n = I.ObjectName(id)
			n = n and ns.Lower(n)
			if n then
				t.chestNames[n] = t.chestNames[n] or {}
				table.insert(t.chestNames[n], id)
			end
		end
	end
	return t.chestNames[lname] or {}
end
--- The same read at once, `step(i, n)` called every so often (the Console's shell: it may wait a frame); true when in.
function I.BuildNpcItems(step)
	if npcItems and npcItems.done then npcItems.usedAt = GetTime() return true end
	local DB = QDB()
	local ids = ItemIds(DB)
	if not ids then return false end
	-- (a search's read in frames under way: let go, not read twice at once)
	if npcItems and npcItems.building then npcItems.dropped = true end
	local t = NpcItemsNew()
	for i, id in ipairs(ids) do
		NpcItemsAdd(DB, t, id)
		if step and i % 200 == 0 then step(i, #ids) end
	end
	t.done, t.usedAt = true, GetTime()
	npcItems = t
	return true
end
function I.ForgetNpcItems() npcItems = nil end -- (tests)
--- Is the index read and held now (not let go by the idle sweep, not being read)?
function I.NpcItemsReady() return npcItems ~= nil and npcItems.done == true end

local function InLog(id)
	return C_QuestLog and C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(id) and true or false
end

local function Done(id)
	return C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and Safe(C_QuestLog.IsQuestFlaggedCompleted, id) and true or false
end

--- A quest from Questie's database. Enter (or a click) shows its Wowhead link, selected in a small
--- window: Ctrl+C copies it (addons can't put text on the clipboard themselves) and the window
--- closes. Shift+Enter opens it in the game: the quest log for a quest you're on (as @questlog
--- does), otherwise its quest giver on the map. Entries are compact: these are shared, and
--- worked out when read (the quest's state can change).
local function LogEntry(id)
	local p = ns.providers.quests
	if not p then return nil end
	for _, l in ipairs(ns:GetEntries(p)) do
		if l.questID == id then return l end
	end
end

-- Wowhead has a WoW Forever section (/forever), with pages in the same form as its others.
I.WOWHEAD_QUEST = "https://www.wowhead.com/forever/quest=%d"

local function CopyQuestLink(t)
	local url = I.WOWHEAD_QUEST:format(t.qid)
	ns:ShowText(L["Wowhead: %s"]:format(tostring(t.name)), url, { compact = true })
end

--- What a quest is sent to chat as, the way Questie links one: the game's own quest link when there is one
--- (anyone can click it; Questie turns it into its own link for players who have Questie), else Questie's
--- "[[level] Name (id)]", which Questie's chat filter makes a clickable link with its tooltip. (Questie's own
--- "|Hquestie:" links are only made on the receiving end: chat doesn't carry links it doesn't know.) Nil without Questie.
function I.QuestieQuestLink(id)
	id = tonumber(id)
	if not id then return nil end
	local QL = QD.AnyModule("QuestieLink")
	if QL then
		local s = Safe(QL.GetNativeQuestLinkStringById, id) or Safe(QL.GetQuestLinkStringById, id)
		if type(s) == "string" and s ~= "" then return s end
	end
	-- (an older Questie without those: the same bracket text, which its chat filter reads)
	local DB = QDB() or QD.AnyModule("QuestieDB")
	local name = DB and Safe(DB.QueryQuestSingle, id, "name")
	if not ns.Str(name) then return nil end
	return "[" .. name .. " (" .. id .. ")]"
end
local function QuestieShareLink(t) return I.QuestieQuestLink(t.qid) end

local function Status(id)
	return InLog(id) and L["in log"] or (Done(id) and L["done"] or nil)
end

local function Giver(fn)
	return function(entry)
		local npcID, npcName, other = QuestGiver(entry.qid)
		if not npcID then
			ns:Print(other and L["%s is started by %s."]:format(entry.name, other) or L["%s: Questie doesn't know who starts it."]:format(entry.name))
			return
		end
		fn({ name = entry.name, npcID = npcID, npcName = (npcName or L["quest giver"]) .. " (" .. entry.name .. ")" })
	end
end
local GIVER_AFTER, GIVER_OPEN = Giver(ShowNpc), Giver(OpenNpcDirect)

-- a field that comes from the quest log entry while the quest is in the log
local function FromLog(field, otherwise)
	return function(t)
		local l = InLog(t.qid) and LogEntry(t.qid)
		if l then return l[field] end
		return otherwise
	end
end

--- A Questie quest's tooltip: the log's own when you're on it (progress and all), else Questie's: level, zone, the
--- level it needs, its objectives, who starts it, then its rewards (ns.QuestTip, Quests.lua: the game's numbers where
--- it has them, QuestieDB's experience otherwise).
local function QuestieTooltip(e, t)
	local QT = ns.QuestTip
	local id = e.qid
	local l = InLog(id) and LogEntry(id)
	if l and l.tooltip then return l.tooltip(l, t) end
	local DB = QDB()
	local lines = {}
	local objs = DB and Safe(DB.QueryQuestSingle, id, "objectivesText")
	for _, s in ipairs(type(objs) == "table" and objs or {}) do
		if ns.Str(s) then lines[#lines + 1] = s end
	end
	local needs = DB and ns.Num(Safe(DB.QueryQuestSingle, id, "requiredLevel"))
	local npcID, npcName, other = QuestGiver(id)
	local done = Done(id)
	QT.Draw(t, { id = id, name = e.name, level = e.level, zone = e.zone, needs = needs, lines = lines,
		giver = npcName or other, status = done and L["Done"] or nil, statusColour = done and QT.COLOURS[1] or nil })
end

-- (qid is the row's key, read through here: a row of 8 raw fields grew to a 16-slot table the first time a search
-- wrote its score on it, ~1.6 MB over 5000 quests; 7 leave room)
local QUESTIE_LAZY = {
	qid = function(t) return rawget(t, "key") end,
	detail = function(t)
		local parts = {}
		if t.level and t.level > 0 then parts[#parts + 1] = L["Lv %d"]:format(t.level) end
		if t.zone then parts[#parts + 1] = t.zone end
		local st = Status(t.qid)
		if st then parts[#parts + 1] = st end
		return table.concat(parts, ns.DETAIL_SEP)
	end,
	icon = function(t)
		return Done(t.qid) and "Interface\\RAIDFRAME\\ReadyCheck-Ready" or "Interface\\GossipFrame\\AvailableQuestIcon"
	end,
	-- Shift+Enter: the quest in the game (log, or the giver on the map), through the game's own key (Maps.lua loads
	-- before this file, so its specs are there to read)
	secondarySecure = function(t)
		local l = InLog(t.qid) and LogEntry(t.qid)
		if l then return l.secure end
		return ns.Maps.SecureFor(t)
	end,
	secondaryIsOpen = FromLog("isOpen", ns.Maps.IsOpenFor),
	-- the zone the map switches to for a quest you don't have: its giver's
	mapTarget = function(t)
		local npcID = QuestGiver(t.qid)
		return npcID and (NpcLocation(npcID)) or nil
	end,
	secondaryAfter = FromLog("after", GIVER_AFTER),
	secondary = FromLog("activate", GIVER_OPEN),
}

I.MAILBOX_RETRY = 5 -- (s: @mailbox read before Questie was ready is read again this much later)
-- the lists of objects QuestieDB knows (Objects.lua's kinds)
I.OBJECT_LISTS = {
	{ kind = "mailbox", color = "ffc9a0dc", aliases = { "mailbox", "mailboxes" } }, -- ("mail" is your mail: Mail.lua)
	{ kind = "forge", color = "ffd8a878", aliases = { "forge", "forges" } },
	{ kind = "anvil", color = "ffa8b8c8", aliases = { "anvil", "anvils" } },
	{ kind = "cookingfire", color = "ffe89858", aliases = { "cookingfire", "cookingfires" } },
	{ kind = "moonwell", color = "ffa0c0f0", aliases = { "moonwell", "moonwells" } },
}
local function SetupQuestie()
	-- Questie, or the QuestieDB addon alone (a Blizzard-like UI with Questie's data)
	if npc.on or not (QD.HasQuestie() or QD.Lib()) then return end
	npc.on = true
	ns:RegisterProvider("npc", {
		busy = function() return npc.busy and L["Indexing Questie's NPCs"] or nil end,
		hintFind = function(_, tokens, tick) return HintFind(npc, tokens, tick) end,
		hintRow = NpcHintRow,
		label = L["NPC"],
		color = "ffe0a060",
		aliases = { "npc", "npcs", "n", "mob", "vendor" },
		hintLabel = L["Questie's NPCs"],
		explicit = true, -- tens of thousands of names: only searched with @npc
		noCombat = true,
		idleDrop = 600, -- freed after 10 minutes without an @npc search; re-read when next wanted
		held = function() return npc.list ~= nil end,
		-- (and the NPCs' small fields the filters read, and the places' in-town answers: review)
		onDrop = function() npc.list = nil; ClearNpcFields(); if I.ForgetPlaceNpcs then I.ForgetPlaceNpcs() end end,
		collect = function()
			if not npc.list then IndexNPCs() end
			return npc.list or {}
		end,
	})
	-- @mailbox, @forge, @anvil: every one QuestieDB knows (its objects), one row per spot; sort:distance, near:, in: work
	-- on them (forges and anvils: 0.67.10, the player's ask, for blacksmiths and engineers; cooking fires and moonwells:
	-- 0.68.1)
	if QD.Lib() and type(QD.Lib().Object) == "table" or (QDB() and QDB().QueryObjectSingle) then
		for _, def in ipairs(I.OBJECT_LISTS) do
			local kind = def.kind
			ns:RegisterProvider(kind, {
				label = I.OBJECT_LOOK[kind].label,
				color = def.color,
				aliases = def.aliases,
				explicit = true, -- (only with @mailbox, or "nearest mailbox" in Simple mode)
				lazy = true,
				-- (QuestieDB's objects read for their names the first time, a slice a frame: said once, by the first list)
				busy = def == I.OBJECT_LISTS[1] and function() return I.ObjectsReading() and L["Indexing Questie's objects"] or nil end or nil,
				-- (made when first asked for, not at login, and freed after 10 minutes unused: the cooking fires are
				-- ~2,000 rows, 1.5 MB, which 0.68.10 had built at every login and kept)
				idleDrop = 600,
				-- (read before Questie is ready, the list was empty for the session: "No mailbox known near you". Now
				-- it's read again a moment later, and once Questie is)
				collect = function()
					if not QD.Ready() then
						C_Timer.After(I.MAILBOX_RETRY, function() ns:Changed(kind) end)
						return {}
					end
					return I.ObjectRows(kind)
				end,
			})
			QD.OnReady(function() ns:Changed(kind) end)
		end
	end
	npc.meta = ns:CompactMeta(ns.providers.npc, {
		icon = "Interface\\Icons\\INV_Misc_Head_Human_01",
		isOpen = ns.Maps.IsOpenFor,
		after = ShowNpc,
		activate = OpenNpcDirect,
		secondarySecure = NPC_TARGET,
		secondaryIsOpen = NeverTargeted,
		secondary = TargetFallback,
	}, {
		npcID = function(t) return rawget(t, "key") end,
		detail = function(t)
			-- (a beast to tame says its family, level and what it teaches: I.NpcExtraDetail, Pets.lua)
			local x = I.NpcExtraDetail and I.NpcExtraDetail(t.npcID)
			local sub = rawget(t, "sub")
			local d = x and ((sub and (sub .. ns.DETAIL_SEP) or "") .. x) or sub or (L["NPC"] .. "  #" .. t.npcID)
			local inside = I.NpcDungeon and I.NpcDungeon(t.npcID)
			if inside then d = d .. ns.DETAIL_SEP .. L["in %s"]:format(inside) end -- (pointed at its entrance)
			local rank = I.NpcRankName and I.NpcRankName(t.npcID) -- ("Rare Elite")
			if rank then d = d .. ns.DETAIL_SEP .. rank end
			return d
		end,
		inDungeon = function(t) return I.NpcDungeon and I.NpcDungeon(t.npcID) or false end,
		tooltip = function(t) return I.NpcExtraTooltip and I.NpcExtraTooltip(t.npcID) or nil end, -- (a beast to tame's)
		mapTarget = function(t) return (NpcLocation(t.npcID)) end, -- the zone the map switches to
		secure = function(t) return ns.Maps.SecureFor(t) end,
	})
	ns:RegisterProvider("questie", {
		label = "Questie",
		color = "ffb48cff",
		aliases = { "questie", "questdb", "allquests" },
		hintLabel = L["Questie's quests"],
		explicit = true, -- every quest in the game: only searched with @questie
		busy = function() return qdb.busy and L["Indexing Questie's quests"] or nil end,
		hintFind = function(_, tokens, tick) return HintFind(qdb, tokens, tick) end,
		hintRow = QuestHintRow,
		-- Enter only shows a link (fine in combat); Shift+Enter opens windows (not in combat).
		-- No quest events: a quest's state (in log, done) is read when its row is drawn.
		-- (kept: a few thousand quests, and their objectives are the slow part to read again)
		collect = function()
			if not qdb.list then IndexQuests() end
			return qdb.list or {}
		end,
	})
	qdb.meta = ns:CompactMeta(ns.providers.questie, { activate = CopyQuestLink, shareLink = QuestieShareLink, noCombatSecondary = true,
		tooltip = QuestieTooltip }, QUESTIE_LAZY)
	-- built in the background after login (with their names text); the NPC list is freed when
	-- unused and built again for the next @npc search, the quest list (a few thousand) is kept
	-- one after the other (both at once doubled the work per frame right after login)
	local function index()
		C_Timer.After(2, function() IndexNPCs(IndexQuests) end)
	end
	QD.OnReady(index)
end

I._.ObjectivesText, I._.SetupQuestie = ObjectivesText, SetupQuestie
