local ns = select(2, ...)
local L = ns.L
local OA = ns.OneForAll

-- OneForAll's dungeon bosses: each one's level (BOSS_LEVELS, or the level its own GetBossLevel learned in game), its
-- creature type (BOSS_TYPES, GetBossType) and whether it only comes when summoned (BOSS_SUMMONED), by its dungeon's boss
-- list (DUNGEONS: name, npcID). Read while OneForAll is installed, never copied. Said on @loot's tooltips (Loot.lua's
-- I.LootTipMore), in "what level is vancleef" (Suggest.lua's LevelOf) and by "summoned bosses in blackrock spire".

local B = {}
OA.Bosses = B
ns.OneForAllBosses = B
local Num, Lower = ns.Num, ns.Lower
local SEP = ns.DETAIL_SEP
local Words = OA.Words

--- Its bosses, checked: { list = { { name, words, npc, inst, iwords, boss (OneForAll's own record) } }, byNpc, byName,
--- byPlace ("<instance words>\001<boss words>") }, or nil.
function B.Data()
	return OA.Part("bosses", "DUNGEONS", L["Its bosses' levels and types are unavailable."], function(raw)
		local out = { list = {}, byNpc = {}, byName = {}, byPlace = {} }
		for _, d in ipairs(raw) do
			local inst = type(d) == "table" and OA.Text(d.name)
			if inst and type(d.bosses) == "table" then
				local iw = Words(inst)
				for _, b in ipairs(d.bosses) do
					local name = type(b) == "table" and OA.Text(b.name)
					if name then
						local r = { name = name, words = Words(name), npc = Num(b.npcID), inst = inst, iwords = iw, boss = b }
						out.list[#out.list + 1] = r
						if r.npc and not out.byNpc[r.npc] then out.byNpc[r.npc] = r end
						if not out.byName[r.words] then out.byName[r.words] = r end
						out.byPlace[iw .. "\001" .. r.words] = r
						for _, a in ipairs(type(b.aliases) == "table" and b.aliases or {}) do
							if OA.Text(a) and not out.byName[Words(a)] then out.byName[Words(a)] = r end
						end
					end
				end
			end
		end
		if #out.list == 0 then return nil, "OneForAll.DUNGEONS: no boss in the shape expected" end
		return out
	end, true)
end

--- The boss an NPC id, or a boss's and its instance's names, are (OneForAll's English names: on another client only
--- the id finds it), or nil.
function B.Find(boss, inst, npc)
	local d = B.Data()
	if not d then return nil end
	if npc and d.byNpc[npc] then return d.byNpc[npc] end
	if type(boss) ~= "string" then return nil end
	local bw = Words(ns.Plain(boss))
	if type(inst) == "string" then
		local r = d.byPlace[Words(ns.Plain(inst)) .. "\001" .. bw]
		if r then return r end
	end
	return d.byName[bw]
end

--- A boss by what's typed ("vancleef", "edwin vancleef"): its whole name, else the first whose name has those words
--- whole; nil.
function B.Named(what)
	local d = B.Data()
	if not (d and type(what) == "string" and what ~= "") then return nil end
	local w = Words(what)
	if d.byName[w] then return d.byName[w] end
	if #w < 4 then return nil end
	local pad = " " .. w .. " "
	for _, r in ipairs(d.list) do
		if (" " .. r.words .. " "):find(pad, 1, true) then return r end
	end
end

--- What OneForAll says of a boss: its level (text: "51", "61-62"), its creature type, summoned or not.
function B.Info(r)
	local lib = OA.Lib()
	if not (lib and r) then return nil, nil, false end
	local level = OA.Text(OA.Call(lib.GetBossLevel, lib, r.boss))
	if not level then
		local t = type(lib.BOSS_LEVELS) == "table" and lib.BOSS_LEVELS or {}
		level = OA.Text((r.npc and t[r.npc]) or t[r.name])
	end
	if level == "??" or level == "?" then level = nil end
	local ctype = OA.Text(OA.Call(lib.GetBossType, lib, r.boss))
	if not ctype and r.npc and type(lib.BOSS_TYPES) == "table" then ctype = OA.Text(lib.BOSS_TYPES[r.npc]) end
	local summoned = r.npc ~= nil and type(lib.BOSS_SUMMONED) == "table" and lib.BOSS_SUMMONED[r.npc] == true
	return level, ctype, summoned
end

--- A boss's level, type and "Summoned" as one line ("Level 59  ·  Dragonkin  ·  Summoned"; `noLevel`: without the
--- level), or nil when OneForAll says none of them.
function B.Said(r, noLevel)
	local level, ctype, summoned = B.Info(r)
	local parts = {}
	if level and not noLevel then parts[#parts + 1] = L["Level %s"]:format(level) end
	if ctype then parts[#parts + 1] = ctype end
	if summoned then parts[#parts + 1] = L["Summoned"] end
	return #parts > 0 and table.concat(parts, SEP) or nil
end

--- A boss's level as two numbers (lo, hi), or nil.
function B.Levels(r)
	local level = B.Info(r)
	local lo, hi = tostring(level or ""):match("^(%d+)%s*%-%s*(%d+)$")
	if lo then return tonumber(lo), tonumber(hi) end
	lo = tonumber(level or "")
	return lo, lo
end

OA.AddStatus(function()
	local d = B.Data()
	return d and L["boss levels and types (on @loot)"] or nil
end)

----------------------------------------------------------------------
-- "summoned bosses in blackrock spire", "which bosses are summoned", "summonable bosses in stratholme"
----------------------------------------------------------------------

local SUMMON = { summoned = true, summonable = true, summon = true }
local BOSS = { boss = true, bosses = true }
local FILL = { ["in"] = true, of = true, the = true, at = true, ["for"] = true, all = true, list = true, show = true, what = true,
	which = true, are = true, is = true, me = true, can = true, be = true, i = true, that = true, who = true, get = true, need = true,
	to = true, a = true, an = true, only = true, dungeon = true, dungeons = true, instance = true }

--- The question: { inst = the instances' words asked (nil: every one), place }, or nil.
function B.Question(text)
	local t = ns.QuestionText(text)
	if not t then return nil end
	local summon, boss, rest = false, false, {}
	for w in t:gmatch("%S+") do
		if SUMMON[w] then summon = true elseif BOSS[w] then boss = true elseif not FILL[w] then rest[#rest + 1] = w end
	end
	if not (summon and boss) then return nil end
	local d = B.Data()
	if not d then return nil end
	if #rest == 0 then return {} end
	local want = table.concat(rest, " ")
	-- (an instance's words, or its shorthand's: "ubrs", "blackrock spire" = both spires)
	local S = ns.Shorthand
	local wants = { want }
	for _, f in ipairs(S and type(S[want]) == "table" and S[want] or {}) do if type(f) == "string" then wants[#wants + 1] = Words(f) end end
	local found = {}
	for _, r in ipairs(d.list) do
		for _, w in ipairs(wants) do
			if (" " .. r.iwords .. " "):find(" " .. w .. " ", 1, true) then found[r.iwords] = true end
		end
	end
	if not next(found) then return nil end
	return { inst = found, place = ns.UpperFirst(want) }
end

local function BossWalk(e)
	local P = ns.Pipes
	local line = P and P.Phrase and P.Phrase(e.name, "drops") or (e.name .. " > drops")
	if ns.UI and ns.UI.WalkTo then ns.UI:WalkTo(line, e) end
end
B.Walk = BossWalk -- (Suggest.lua's bosses of an instance walk the same way)

function B.Answer(q)
	q = q or {}
	local d = B.Data()
	local rows = {}
	for _, r in ipairs(d and d.list or {}) do
		if not q.inst or q.inst[r.iwords] then
			local level, ctype, summoned = B.Info(r)
			if summoned then
				local parts = { r.inst }
				if level then parts[#parts + 1] = L["Level %s"]:format(level) end
				if ctype then parts[#parts + 1] = ctype end
				rows[#rows + 1] = { key = "boss:" .. r.name .. ":" .. r.inst, name = r.name, kind = "pipe", kindLabel = L["Bosses"],
					detail = table.concat(parts, SEP), activate = BossWalk, staysOpen = true,
					icon = "Interface\\Icons\\INV_Misc_Bone_ElfSkull_01", _lname = Lower(r.name) }
			end
		end
	end
	table.sort(rows, function(a, b) if a.detail ~= b.detail then return a.detail < b.detail end return a.name < b.name end)
	local title = L["Bosses"] .. SEP .. L["Summoned"] .. (q.place and (SEP .. q.place) or "")
	if #rows == 0 then return { ns.NoteRow(L["OneForAll knows no summoned boss there"]) }, title end
	ns.ScoreInOrder(rows)
	return rows, title
end

----------------------------------------------------------------------
-- @bossability: what the raid bosses cast (1.16.6, the player's ask), from OneForAll's list for the raids that are open
-- (BOSS_ABILITIES[raid][boss] = { { spell id, English name, icon } }); each one's name and text are the game's own.
--   "onyxia abilities", "what does bandalar do", "hyjal boss abilities", "who casts flame breath"   (BA.Question)
----------------------------------------------------------------------

local BA = {}
ns.BossAbilities = BA
local Safe, Str = ns.Safe, ns.Str
BA.DETAIL = 62 -- (bytes a row's boss and text take together: the whole text is in its tooltip)

--- Its raid bosses' abilities, checked: { { id, name (English), icon, boss, inst, bwords, iwords } }, by raid, boss and
--- its own order; or nil.
function BA.Data()
	return OA.Part("bossAbilities", "BOSS_ABILITIES", L["Its raid boss abilities (@bossability) are unavailable."], function(raw)
		local raids, out = {}, {}
		for inst, bosses in pairs(raw) do
			if OA.Text(inst) and type(bosses) == "table" then
				for boss, list in pairs(bosses) do
					if OA.Text(boss) and type(list) == "table" then raids[#raids + 1] = { inst, boss, list } end
				end
			end
		end
		table.sort(raids, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end return a[2] < b[2] end)
		for _, r in ipairs(raids) do
			for _, a in ipairs(r[3]) do
				local id = type(a) == "table" and Num(a[1])
				if id then
					out[#out + 1] = { id = id, name = OA.Text(a[2]), icon = OA.Text(a[3]), boss = r[2], inst = r[1], bwords = Words(r[2]), iwords = Words(r[1]) }
				end
			end
		end
		if #out == 0 then return nil, "OneForAll.BOSS_ABILITIES: no ability in the shape expected" end
		return out
	end, true)
end

-- the game's texts, asked for once each; the list is made again when they come in (some spells have none)
local asked = {}
local function SpellText(id)
	local SP = ns.Spells
	if not (SP and SP.DescOf and SP.DescOf(id, nil, nil, asked)) then return nil end
	local text = Str(Safe(C_Spell.GetSpellDescription, id))
	text = text and ns.Plain(text):gsub("%s+", " ") or ""
	return text ~= "" and text or nil
end
function BA.ForgetTexts() asked = {} end -- (tests)

local function Link(e) return Safe(C_Spell and C_Spell.GetSpellLink, e.spellID) or e.name end
local CHATBOX, LinkIt = ns.ChatBoxPair(Link)
local function ShowOnWowhead(e)
	ns:ShowText(L["Wowhead: %s"]:format(tostring(e.name)), ns.ClassSpells.WOWHEAD:format(e.spellID), { compact = true })
end
local function Tooltip(e, t)
	if not pcall(t.SetHyperlink, t, "spell:" .. e.spellID) then
		t:SetText(e.name, 1, 0.82, 0)
		local text = SpellText(e.spellID)
		if text then t:AddLine(text, 1, 1, 1, true) end
	end
	t:AddLine(" ")
	t:AddLine(e.boss .. SEP .. e.inst, 1, 0.82, 0)
	t:AddLine(L["Listed by OneForAll"], 0.5, 0.5, 0.5)
	ns.KeyHints(t, L["Enter: show its Wowhead page    Shift+Enter: link it in chat"], 0.6, 0.6, 0.6, true)
end

--- "Inflicts Fire damage to enemies in..." : `text` in at most `n` bytes, whole words.
function BA.Short(text, n)
	if #text <= n then return text end
	return (ns.Cut(text, n):gsub("%s+%S*$", ""):gsub("[%s,;:%.]+$", "")) .. "..."
end

function BA.Rows()
	local out = {}
	for i, a in ipairs(BA.Data() or {}) do
		local name = ns.SpellName(a.id) or a.name
		if name then
			local text = SpellText(a.id)
			out[#out + 1] = {
				key = "ba:" .. a.boss .. ":" .. a.id, kind = "bossability", name = name, _lname = Lower(name), spellID = a.id,
				boss = a.boss, inst = a.inst, bwords = a.bwords, iwords = a.iwords,
				icon = Safe(C_Spell and C_Spell.GetSpellTexture, a.id) or (a.icon and "Interface\\Icons\\" .. a.icon) or "Interface\\Icons\\INV_Misc_Bone_ElfSkull_01",
				detail = a.boss .. (text and (SEP .. BA.Short(text, BA.DETAIL - #a.boss)) or ""),
				text = Lower(("%s %s %s %s boss raid ability %s"):format(a.boss, a.bwords, a.inst, a.name or "", text or "")),
				-- (below your own spells of the same name: Fireball, Blizzard, Cleave)
				_rank = (ns.ClassSpells and ns.ClassSpells.OTHER_RANK or -1.6) - i / 10000,
				activate = ShowOnWowhead, tooltip = Tooltip, getLink = Link,
				secondary = LinkIt, secondarySecure = CHATBOX, secondaryIsOpen = ns.ChatBoxNeverOpen,
			}
		end
	end
	return out
end

OA.AddSetup(function()
	if not BA.Data() or ns.providers.bossability then return end
	local SP = ns.Spells
	if not BA.watcher and SP and SP.WatchDescs then
		BA.watcher = SP.WatchDescs(function() return asked end, function() return SP.DESC_WAIT end, function() ns:Changed("bossability") end)
	end
	ns:RegisterProvider("bossability", {
		label = L["Boss ability"], color = "ffd05050", aliases = { "bossability", "bossabilities", "bossspell", "bossspells" },
		namesOnly = true, lazy = true, collect = BA.Rows,
	})
end)
OA.AddStatus(function()
	local d = BA.Data()
	return d and L["%d raid boss abilities (@bossability)"]:format(#d) or nil
end)

-- (words of the same thing: "hyjal", "well of sorrow", and a raid's shorthand, "ony")
local LINK = { the = true, of = true }
local function InAll(words, names)
	names = " " .. names .. " "
	for _, w in ipairs(words) do if not LINK[w] and not names:find(" " .. w .. " ", 1, true) then return false end end
	return true
end
--- Which bosses these words name, a boss or a raid: { [boss] = its raid }, and the raid when it's one that was named; nil.
function BA.Named(words)
	local said = false
	for _, w in ipairs(words) do said = said or not LINK[w] end
	local d = said and BA.Data()
	if not d then return nil end
	local short = ns.Shorthand and ns.Shorthand[table.concat(words, " ")]
	local out, raid, long = {}, nil, false
	for _, w in ipairs(words) do long = long or #w >= 4 end -- ("old", "of": no name alone)
	if not (long or short) then return nil end
	for _, a in ipairs(d) do if InAll(words, a.bwords) then out[a.boss] = a.inst end end
	if next(out) then return out end
	for _, a in ipairs(d) do
		local is = InAll(words, a.iwords)
		for _, s in ipairs(type(short) == "table" and short or {}) do is = is or (type(s) == "string" and Words(s) == a.iwords) end
		if is then out[a.boss], raid = a.inst, a.inst end
	end
	if next(out) then return out, raid end
end

do
	local F = ns.Filters
	-- boss:onyxia, boss:hyjal (a boss or a raid, spaces as _)
	F._.KEYS.boss = function(v)
		local words = {}
		for w in Words((v:gsub("_", " "))):gmatch("%S+") do words[#words + 1] = w end
		if #words == 0 then return nil end
		local named
		return function(e)
			if e.kind ~= "bossability" then return false end
			if named == nil then named = BA.Named(words) or false end
			return named and named[e.boss] ~= nil or false
		end
	end
	F.VALUES.boss, F.APPLIES.boss = { "onyxia", "hyjal", "barrow_deeps" }, { ["*"] = { "bossability" } }
	F.HELP[#F.HELP + 1] = { "boss:onyxia", L["@bossability, with OneForAll: what a raid's bosses cast, by the boss or the raid (boss:hyjal)"] }
end

-- (true: a cue by itself; 1: one only with "boss" or "raid" said: "thorns spell" is a druid's, not the Council of Thorns')
local CUES = { ability = 1, abilities = true, spell = 1, spells = true, mechanic = true, mechanics = true, skill = 1, skills = true,
	attack = 1, attacks = true, move = 1, moves = true }
local ASK = {}
for w in ([[what whats which are is the a an of for in on at do does did can could have has got use uses cast casts using show list
	all me my i to s and there will should know about]]):gmatch("%S+") do ASK[w] = true end
local RAID = { raid = true, raids = true, boss = true, bosses = true }

local function Split(s)
	local out = {}
	for w in s:gmatch("%S+") do out[#out + 1] = w end
	return out
end

--- The question: { words (a boss's or a raid's; none: all), bosses, raid }, { spell = an ability's words }, or
--- { unknown = a boss whose abilities OneForAll doesn't have }; nil when it isn't about a boss's abilities.
function BA.Question(text)
	if not ns.providers.bossability then return nil end
	local t = ns.QuestionText(text)
	if not t then return nil end
	t = table.concat(Split(t), " ")
	-- "who casts flame breath", "which boss uses tail sweep"
	local spell = t:match("^who casts? (.+)$") or t:match("^wh[oia][ct]?h? boss casts? (.+)$") or t:match("^wh[ai][tc]h? boss uses? (.+)$")
		or t:match("^wh[ai][tc]h? boss has (.+)$") or t:match("^who uses (.+)$")
	if spell then
		local w = Words(spell)
		for _, a in ipairs(BA.Data() or {}) do
			local own = ns.SpellName(a.id)
			if Words(a.name or ""):find(w, 1, true) or (own and Words(own):find(w, 1, true)) then return { spell = w } end
		end
		return nil
	end
	-- "what does onyxia do", "what does bandalar cast"; else a word for abilities
	local does = t:match("^what does (.+) do$") or t:match("^what do (.+) do$") or t:match("^what does (.+) cast$")
		or t:match("^what can (.+) do$") or t:match("^what can (.+) cast$")
	local rest, cue, raid = {}, does ~= nil, false
	for _, w in ipairs(Split(does or t)) do
		if CUES[w] then cue = CUES[w] == true or cue or 1
		elseif RAID[w] then raid = true
		elseif LINK[w] or not ASK[w] then rest[#rest + 1] = w end
	end
	while LINK[rest[1] or ""] do table.remove(rest, 1) end
	while LINK[rest[#rest] or ""] do table.remove(rest) end
	if not cue or (cue == 1 and not raid) then return nil end
	if #rest == 0 then return raid and not does and { words = {} } or nil end
	local bosses, place = BA.Named(rest)
	if bosses then return { words = rest, bosses = bosses, raid = place } end
	-- (a boss it has no abilities of: said, not "nothing found"; its whole name, or with "boss" one of its words)
	local d = B.Data()
	local name = table.concat(rest, " ")
	local r = d and (d.byName[name] or ((raid or #name >= 7) and not does and B.Named(name)))
	local CS = ns.ClassSpells and ns.ClassSpells.Q
	if r and not (CS and CS.Question and CS.Question(text)) then return { unknown = r.name } end
	return nil
end

function BA.Line(q)
	if q.spell then return "@bossability " .. q.spell .. " " end
	if q.unknown then return "@bossability boss:" .. Words(q.unknown):gsub(" ", "_") .. " " end
	return #q.words > 0 and ("@bossability boss:%s "):format(table.concat(q.words, "_")) or "@bossability "
end
--- The footer: the boss with its level and type, or the raid.
function BA.Footer(q)
	if q.unknown then return nil end
	local one = q.bosses and next(q.bosses)
	if one and not next(q.bosses, one) then
		local r = B.Find(one, q.bosses[one])
		return ns.Detail(one, q.bosses[one], r and B.Said(r) or nil)
	end
	return ns.Detail(L["Raid boss abilities"], q.raid)
end
function BA.None(q)
	if q.unknown then return { ns.NoteRow(L["OneForAll doesn't list what %s casts"]:format(q.unknown)) } end
	return nil
end
