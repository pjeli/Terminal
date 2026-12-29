local ns = select(2, ...)
local L = ns.L

-- Filters for the other rows: levels (lvl:), counts (count:), recipes (is:craftable, is:skillup), quests and
-- achievements (is:done/todo/complete), spells (is:ready, is:passive), currencies (is:capped), reputations
-- (standing:), guild and friends (is:online); then the values Tab offers after "key:" and .filters' list.

local F = ns.Filters
local P = F._
local KEYS, IS = P.KEYS, P.IS
local Range = F.Range
local NpcID, NpcField = P.NpcID, P.NpcField
local ItemInfo = P.ItemInfo
local Lower = ns.Lower
local Secret = ns.Secret

--- The quest a row is (not a quest item that merely belongs to one).
local function QuestOf(e)
	local q = rawget(e, "qid") or e.qid
	if q then return q end
	if e.kind == "quests" then return e.questID end
end

----------------------------------------------------------------------
-- What rows know
----------------------------------------------------------------------

--- Level range of a row: items (the level they need), quests, Questie NPCs, dungeons, zones.
local function Levels(e)
	if e.kind == "training" then -- (a grimoire's: the level What's Training says, not the item's)
		local l = e.level
		if type(l) == "number" then return l, l end
		return nil
	end
	if e.itemID then
		local info = ItemInfo(e.itemID)
		local l = info and info.minLevel
		if type(l) == "number" then return l, l end
		return nil
	end
	if NpcID(e) then
		local lo, hi = NpcField(e, "minLevel"), NpcField(e, "maxLevel")
		if type(lo) == "number" then return lo, type(hi) == "number" and hi or lo end
		return nil
	end
	local l = e.level
	if type(l) == "number" then
		local lo = e.minLevel -- (dungeons and raids: their range)
		if type(lo) == "number" and lo <= l then return lo, l end
		return l, l
	end
	if e.kind == "maps" and ns.Zones then -- (zones: their level band)
		local z = ns.Zones.Of(e.mapID)
		if z and z.min then return z.min, z.max end
	end
end

-- xp:>2000, pays:>1g: a quest's experience for you now and the money it pays (Quests.lua, as its tooltip says them;
-- 1.13.5; reward: is the quests' reward items, Rewards.lua)
KEYS.xp = function(v)
	local r = Range(v)
	return r and function(e)
		local QT = ns.QuestTip
		return QT ~= nil and r(QT.RowXP(e)) or false
	end
end
KEYS.exp, KEYS.experience = KEYS.xp, KEYS.xp
KEYS.pays = function(v)
	local r = F.MoneyRange(v)
	return r and function(e)
		local QT = ns.QuestTip
		return QT ~= nil and r(QT.RowMoney(e)) or false
	end
end

local function Count(e)
	local n = e.total or e.count
	return type(n) == "number" and n or nil
end
P.Levels, P.Count = Levels, Count -- (what "| group level", "| sum count" read: Aggregate.lua)

local function Craftable(e)
	local rg = e.reagents
	if type(rg) ~= "table" or #rg == 0 then return false end
	local count = (C_Item and C_Item.GetItemCount) or _G.GetItemCount
	if not count then return false end
	for _, r in ipairs(rg) do
		local have = count(r[1], true) or 0
		if have < (r[2] or 1) then return false end
	end
	return true
end

-- Recipe difficulty, as the profession window colours it: Enum.TradeskillRelativeDifficulty (Optimal 0 = orange,
-- Medium 1 = yellow, Easy 2 = green, Trivial 3 = grey). Kept with each recipe when its window was last read
-- (Professions.lua: `diff`, refreshed whenever the window's list updates, as it does after a skill-up).
local DIFF = (Enum and Enum.TradeskillRelativeDifficulty) or {}
F.DIFF = {
	orange = DIFF.Optimal or 0, yellow = DIFF.Medium or 1, green = DIFF.Easy or 2, grey = DIFF.Trivial or 3,
}
local function Difficulty(e)
	local d = e.recipeID and e.difficulty
	return type(d) == "number" and d or nil
end
-- (the colour at your skill now, as the levelling plan judges it: Plan.lua's PL.ColourNow; the window's when it can't
-- say. 1.6.8, the mismatch hunt)
local NAMES = { [F.DIFF.orange] = "orange", [F.DIFF.yellow] = "yellow", [F.DIFF.green] = "green", [F.DIFF.grey] = "grey" }
local function ColourNow(e)
	-- (a recipe row drawn in its colour now carries it: the filter and the row agree, release review)
	local own = rawget(e, "colourNow")
	if own then return own end
	local PL = ns.Plan
	local c = PL and PL.ColourNow and PL.ColourNow(e)
	if c then return c end
	local d = Difficulty(e)
	return d ~= nil and NAMES[d] or nil
end
local function DiffIs(which) return function(e) return Difficulty(e) ~= nil and ColourNow(e) == which end end
local function SkillUp(e)
	if e.kind == "lockbox" or e.kind == "footlocker" then local c = rawget(e, "colourNow") return c == "orange" or c == "yellow" end
	if not Difficulty(e) then return false end
	local c = ColourNow(e)
	return c == "orange" or c == "yellow"
end
-- is: values only recipes answer: "@profession is:skillup" searches the recipes too (and is:learned, which Tab offers
-- there: "@profession is:learned" listed nothing)
F.RECIPE_IS = { skillup = true, skillups = true, orange = true, yellow = true, green = true, grey = true, gray = true,
	trivial = true, craftable = true, learned = true, known = true }
-- is: values only the recipes you don't know answer: "@recipe is:unknown" searches those too (MissingRecipes.lua)
F.MISSING_IS = { unknown = true, unlearned = true, missing = true, learnable = true, canlearn = true }
--- Does this typed word ask for the recipes you don't know (is:unknown, is:learnable)?
function F.MissingWord(w)
	for v in Lower(w):gmatch("is:(%a+)") do if F.MISSING_IS[v] then return true end end
	return false
end
--- Does this typed word filter by something only recipes have (is:skillup, is:orange|yellow, -is:grey)?
function F.RecipeWord(w)
	for v in Lower(w):gmatch("is:(%a+)") do if F.RECIPE_IS[v] then return true end end
	return false
end

local function Done(q)
	return C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(q) and true or false
end

local function Complete(e)
	if e.kind ~= "quests" or not e.questID then return false end
	local f = C_QuestLog and (C_QuestLog.ReadyForTurnIn or C_QuestLog.IsComplete)
	return f and f(e.questID) and true or false
end

-- A spell off cooldown now (not cached: it changes). The global cooldown doesn't count; passives are never
-- ready; a cooldown the game keeps secret (in combat) can't be judged.
local GCD = 1.5
local function SpellReady(e)
	if e.kind ~= "spells" or e.passive or type(e.spellID) ~= "number" then return false end
	local start, duration, enabled
	if C_Spell and C_Spell.GetSpellCooldown then
		local ok, cd = pcall(C_Spell.GetSpellCooldown, e.spellID)
		if not ok or type(cd) ~= "table" then return false end
		start, duration, enabled = cd.startTime, cd.duration, cd.isEnabled
	elseif _G.GetSpellCooldown then
		local ok, s, d, en = pcall(_G.GetSpellCooldown, e.spellID)
		if not ok then return false end
		start, duration, enabled = s, d, en
	else
		return false
	end
	if Secret(start) or Secret(duration) or Secret(enabled) then return false end
	if enabled == false or enabled == 0 then return false end -- (waits for something to end first: not ready)
	if type(duration) ~= "number" or type(start) ~= "number" then return false end
	if duration <= GCD or start <= 0 then return true end
	return start + duration <= GetTime()
end

--- is:ready: a spell off cooldown, or a quest ready to turn in.
local function Ready(e)
	if e.kind == "spells" then return SpellReady(e) end
	return Complete(e)
end

-- Currencies (rows: quantity, maxQuantity; maxWeeklyQuantity, quantityEarnedThisWeek): at the cap, or this week's.
local Number = ns.Num
local function Capped(e)
	if e.kind ~= "currency" then return false end
	local n, max = Number(e.quantity), Number(e.maxQuantity)
	if n and max and max > 0 and n >= max then return true end
	local week, wmax = Number(e.quantityEarnedThisWeek), Number(e.maxWeeklyQuantity)
	return week ~= nil and wmax ~= nil and wmax > 0 and week >= wmax
end

--- Done / not done: quests by the game's record; achievements by their row's completed (rows without it aren't judged).
local function DoneOf(e)
	-- (a row that says: a Library Book, Providers/Integrations/OneForAll/Books.lua; a compact row's lookup isn't asked:
	-- Questie's quests, 5000 of them, have none)
	local said = rawget(e, "isDone")
	if said == nil and not rawget(e, "_compact") then said = e.isDone end
	if type(said) == "boolean" then return said end
	-- (Attune's: an attunement all done, a step it saw you do; Attune.lua)
	if e.kind == "attune" and ns.Attune then
		if e.isStep then return ns.Attune.StepState(e.stepRec) == "done" end
		local rec = ns.Attune.RecOf(e)
		if not rec or #rec.keys == 0 then return nil end
		local pct = ns.Attune.Mine(rec)
		if pct == nil then return nil end
		return pct >= 100
	end
	local q = QuestOf(e)
	if q then return Done(q) end
	if e.kind == "achievements" and type(e.completed) == "boolean" then return e.completed end
	return nil
end

-- Reputation standings 1-8 (Hated .. Exalted): the game's names (both genders' where they differ), and English
-- always. Rows carry reaction (Reputation.lua); friendship and renown factions have none and are left out.
local STANDING_ENGLISH = {} -- (lowercase: ns.STANDING_ENGLISH's, Util.lua)
for i, w in ipairs(ns.STANDING_ENGLISH) do STANDING_ENGLISH[i] = Lower(w) end
local standingWords -- lowercase name -> 1-8 (made on first use: the game's globals are all in by then)
local function StandingWords()
	if standingWords then return standingWords end
	standingWords = {}
	for i, w in ipairs(STANDING_ENGLISH) do standingWords[w] = i end
	for i = 1, 8 do
		for _, g in ipairs({ _G["FACTION_STANDING_LABEL" .. i], _G["FACTION_STANDING_LABEL" .. i .. "_FEMALE"] }) do
			if type(g) == "string" and g ~= "" then standingWords[Lower(g)] = i end
		end
	end
	return standingWords
end
F._.StandingWords = StandingWords -- (OneForAll's reputation rewards question reads them too)
--- The standing names for Tab: the game's own (lowercase), else English.
local function StandingNames()
	local out = {}
	for i = 1, 8 do
		local g = ns.StandingName and ns.StandingName(i) -- (Util.lua's: the game's, else English)
		out[i] = type(g) == "string" and g ~= "" and Lower(g):gsub(" ", "_") or STANDING_ENGLISH[i]
	end
	return out
end
--- A standing value as a range: names stand for their numbers (honored+ = 6+, <friendly = <5, honored-exalted = 6-8).
local function StandingRange(v)
	local words = StandingWords()
	local bad = false
	local text = v:gsub("[^%d%-%+<>=]+", function(w)
		local n = words[(w:gsub("^%s+", ""):gsub("%s+$", ""))]
		if not n then bad = true return w end
		return tostring(n)
	end)
	if bad then return nil end
	return Range(text)
end
F.StandingRange = StandingRange -- (Aggregate.lua: "| standing:honored+")
-- (tests: Npcs.lua's F.ClearSold forgets the standing names too)
P.ClearStanding = function() standingWords = nil end
----------------------------------------------------------------------
-- Keys for these rows
----------------------------------------------------------------------

-- Levels relative to you: lvl:me (your level), lvl:me+3, lvl:<me, lvl:>=me+1, lvl:me+ (yours and above), lvl:me-2..me+3
-- (from two below to three above). Read when the search is made, so a saved search or alias moves with you as you
-- level.
--- A level value with "me" in it, as numbers ("me+3" at 30: "33", "me-2..me+3": "28-33"); else the value as it is.
function F.MyLevelValue(v)
	if type(v) ~= "string" or not v:find("me", 1, true) then return v end
	-- (a !t question: the asker's level, as the zones' and quests' questions take it: 1.6.4, the mismatch hunt)
	local okL, me = pcall(_G.UnitLevel or function() end, "player")
	if ns.Asker and type(ns.Asker.level) == "number" then okL, me = true, ns.Asker.level end
	me = okL and type(me) == "number" and not ns.Secret(me) and me > 0 and me or nil
	if not me then return nil end
	local function At(sign, n)
		local l = me + (sign == "-" and -1 or 1) * (tonumber(n) or 0)
		return tostring(math.max(1, l))
	end
	local out = v:gsub("me([%+%-])(%d+)", At):gsub("me", tostring(me))
	if out:find("[^%d%.%-%+<>=]") then return nil end -- (another word with "me" in it: not a level)
	-- (a span: "28..33"; "me+" alone is yours and above, as "30+")
	out = out:gsub("%.%.", "-")
	if out:find("%d%-%d") and select(2, out:gsub("%-", "")) > 1 then return nil end
	return out
end

KEYS.lvl = function(v)
	if v:find("me", 1, true) then
		v = F.MyLevelValue(v)
		if not v then return nil end
	end
	local r = Range(v)
	return r and function(e)
		local lo, hi = Levels(e)
		if not lo then return false end
		if lo == hi then return r(lo) end
		for l = lo, hi do if r(l) then return true end end -- (an NPC of levels 10-12)
		return false
	end
end
KEYS.level = KEYS.lvl

-- fish: zones by the fishing skill they need (Zones.lua): fish:mine (your skill: the zones you can fish), fish:150 (what
-- 150 is enough for), fish:130-205 (needing that much). The Advanced form of "where should i fish".
KEYS.fish = function(v)
	local Z = ns.Zones
	local need
	if v == "mine" or v == "me" or v == "my" then
		need = function() return (Z and Z.FishingSkill and Z.FishingSkill()) or 0 end
	elseif tonumber(v) then
		local n = tonumber(v)
		need = function() return n end
	end
	local r = not need and Range(v)
	if not (need or r) then return nil end
	local skill -- (read once per filter: the first row asks)
	return function(e)
		local z = e.kind == "maps" and Z and Z.Of(e.mapID)
		if not (z and z.fish) then return false end
		if r then return r(z.fish) end
		skill = skill or need()
		return z.fish <= skill
	end
end
KEYS.fishing = KEYS.fish

KEYS.count = function(v)
	local r = Range(v)
	return r and function(e) return r(Count(e)) end
end
KEYS.qty = KEYS.count

-- class: a row's class (talents: yours and other classes'): an English or the game's class name, its start, or mine
local function Squash(x) return (Lower(tostring(x or "")):gsub("[%s_%-']", "")) end
local function ClassNameOf(file) local t = rawget(_G, "LOCALIZED_CLASS_NAMES_MALE") return type(t) == "table" and t[file] or file end
KEYS.class = function(v)
	if v == "" then return nil end
	if v == "mine" or v == "me" or v == "my" or v == "myclass" then
		local ok, _, file = pcall(UnitClass, "player")
		local mine = ok and file or nil
		return function(e)
			-- (an item set's: any of its classes, or every class; Providers/Integrations/OneForAll/Armory.lua)
			local set = rawget(e, "classFiles")
			if set or rawget(e, "anyClass") then return rawget(e, "anyClass") == true or (mine ~= nil and set[mine] == true) end
			return e.classFile ~= nil and e.classFile == mine
		end
	end
	local want = Squash(v)
	-- (the classes the value names, once a filter: an item set lists class files)
	local named = {}
	for _, f in ipairs({ "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }) do
		if Squash(f):sub(1, #want) == want or Squash(ClassNameOf(f)):sub(1, #want) == want then named[f] = true end
	end
	return function(e)
		-- (an item set for every class: any class's, as class:mine keeps it)
		if rawget(e, "anyClass") == true then return true end
		local set = rawget(e, "classFiles")
		if set then
			for f in pairs(set) do if named[f] then return true end end
			return false
		end
		if not e.classFile then return false end
		local f, n = Squash(e.classFile), Squash(e.className)
		return f:sub(1, #want) == want or n:sub(1, #want) == want
	end
end

-- What a spell does (0.68.8, the player's pick), as the game gives it (Providers/Spells.lua's SP.Facts): @spell rows,
-- your spellbook's and every class's. cast:instant / cast:channeled / cast:<2 (seconds), cost:0 / cost:mana / cost:<100,
-- range:melee / range:self / range:30 / range:>=20 (yards), cd:0 / cd:<10 (its own cooldown, seconds). A passive spell
-- is cast, costs and reaches nothing: none of them. A fact the game doesn't give passes no spell.
local function SpellFacts(e)
	local S = ns.Spells
	local id = e.spellID
	return type(id) == "number" and S and S.Facts and S.Facts(id) or nil
end
-- (seconds may have tenths, "cast:2.5": the range read over tenths of a second)
local function Tenths(x) return math.floor(x * 10 + 0.5) end
local function SecondsRange(v)
	return Range((v:gsub("%d+%.?%d*", function(n) return tostring(Tenths(tonumber(n) or 0)) end)))
end
-- (one fact through a test: an active spell's, when the game gave it)
local function Fact(field, test)
	return function(e)
		local f = SpellFacts(e)
		return f ~= nil and not f.passive and f[field] ~= nil and test(f[field], f) or false
	end
end
KEYS.cast = function(v)
	if v == "instant" then return Fact("cast", function(c, f) return c == 0 and not f.channeled end) end
	if v == "channeled" or v == "channelled" or v == "channel" then return Fact("cast", function(_, f) return f.channeled end) end
	local r = SecondsRange(v)
	return r and Fact("cast", function(c) return r(Tenths(c)) end)
end
local POWERS = { mana = true, rage = true, energy = true, focus = true }
KEYS.cost = function(v)
	if v == "none" or v == "free" or v == "nothing" then v = "0" end
	if POWERS[v] then return Fact("cost", function(c, f) return c > 0 and f.power == v end) end
	local r = Range(v)
	return r and Fact("cost", function(c) return r(c) end)
end
KEYS.range = function(v)
	if v == "melee" then return Fact("range", function(x) return x > 0 and x <= 5 end) end
	if v == "self" or v == "none" then v = "0" end
	local r = Range(v)
	return r and Fact("range", function(x) return r(x) end)
end
KEYS.cd = function(v)
	if v == "none" then v = "0" end
	local r = SecondsRange(v)
	return r and Fact("cd", function(x) return r(Tenths(x)) end)
end
KEYS.cooldown = KEYS.cd

-- do:<action> (Advanced): Simple mode's action words written as Advanced syntax ("use hearthstone" -> "@item
-- do:use hearthstone", Alt+`): not a filter (every row stays); the search makes each row's Enter that action, as Simple
-- mode's action word does (Search.lua's Scan.Parse, Easy.ActionView); with no @kind, the action's own lists
--- "do:use" -> the action (Easy.ACTIONS) and its word, else nil.
function F.ActionOf(word)
	if type(word) ~= "string" then return nil end
	local k, v = word:match("^(%a+):(%a+)$")
	if not (k and Lower(k) == "do") then return nil end
	local a = ns.Easy and ns.Easy.ACTIONS[Lower(v)]
	if a and a.map and not a.nearest then return a, Lower(v) end
end
KEYS["do"] = function(v)
	if not F.ActionOf("do:" .. v) then return nil end
	return function() return true end
end

-- (a reward's standing is the one it needs: kept only when the search asks for rewards, is:reward or is:canbuy, typed
-- or the bar's; "standing:exalted" alone is the factions you're exalted with. it also listed every reward that needs
-- Exalted. F.rewardsAsked: set by Scan.Parse, Query.lua)
KEYS.standing = function(v)
	local r = StandingRange(v)
	return r and function(e)
		if e.kind ~= "reputation" or (e.repReward and not F.rewardsAsked) then return false end
		return r(e.reaction) or false
	end
end

--- Does a line (and the bar's filters) ask for rewards: is:reward / is:rewards / is:canbuy / is:buyable, not negated?
function F.AsksRewards(text, more)
	local function Has(s)
		s = " " .. Lower(tostring(s or "")) .. " "
		for _, w in ipairs({ "reward", "rewards", "canbuy", "buyable" }) do
			if s:find("[%s|&]is:" .. w .. "[%s|&]") then return true end
		end
		return false
	end
	if Has(text) then return true end
	for _, w in ipairs(more or {}) do if Has(w) then return true end end
	return false
end
KEYS.rep = KEYS.standing

-- source:quest / dungeon / raid / world / crafted / reputation / pvp / collection / other: where a loot item comes from
local SOURCES = { quest = "quest", quests = "quest", dungeon = "dungeon", dungeons = "dungeon", raid = "raid", raids = "raid",
	world = "world", worldboss = "world", crafted = "crafted", craft = "crafted", crafting = "crafted", profession = "crafted",
	professions = "crafted", reputation = "reputation", rep = "reputation", faction = "reputation", factions = "reputation",
	pvp = "pvp", collection = "collection", collections = "collection", other = "other" }
KEYS.source = function(v)
	local want = SOURCES[Lower(v)]
	if not want then return nil end
	return function(e)
		local I = ns.Integrations
		return e.kind == "loot" and I.LootSource ~= nil and I.LootSource(e) == want
	end
end
KEYS.src = KEYS.source

IS.done = function(e) return DoneOf(e) == true end
IS.todo = function(e) return DoneOf(e) == false end
IS.complete = Complete
IS.ready = Ready
P.VOLATILE[Ready] = true -- (narrowing doesn't go by what these said a letter ago: Scan.Volatile)
IS.passive = function(e) return e.kind == "spells" and e.passive == true end
-- spells you can cast that aren't on any bar or key (Spells.lua)
IS.unplaced = function(e) return e.kind == "spells" and ns.Spells ~= nil and ns.Spells.Unplaced(e) end
-- the keybinding helper (Providers/Keybinds.lua, 1.13.4): spells on your bars no key presses; the keys nothing is bound
-- to; actions with no key; bind:ctrl-f, what a key does (bind:f: with any modifier)
-- a statistic that moved since login (Providers/Statistics.lua, 1.13.6)
IS.changed = function(e) local d = e.kind == "statistics" and e.change return type(d) == "number" and d > 0 end
IS.nokey = function(e) return e.kind == "spells" and ns.Keybinds ~= nil and ns.Keybinds.NoKey(e) end
IS.free = function(e) return e.kind == "keybinds" and e.free == true end
IS.unbound = function(e) return e.kind == "keybinds" and e.unbound == true end
KEYS.bind = function(v)
	local K = ns.Keybinds
	if not (K and v and v ~= "") then return nil end
	return function(e)
		if e.kind ~= "keybinds" then return false end
		for _, k in ipairs(e.rawKeys or {}) do
			if K.KeyIs(k, v) then return true end
		end
		return false
	end
end
IS.capped = Capped
IS.craftable = Craftable
-- (a quest: the log's colour for your level, Quests.lua's `diffName`; is:red is a quest's only: 0.63.3)
local function DiffOrQuest(which)
	local recipe = DiffIs(which)
	return function(e)
		if e.kind == "quests" then return e.diffName == which end
		if e.kind == "lockbox" or e.kind == "footlocker" then return rawget(e, "colourNow") == which end -- (its colour at your Lockpicking: Lockboxes.lua)
		return recipe(e)
	end
end
IS.skillup, IS.orange, IS.yellow = SkillUp, DiffOrQuest("orange"), DiffOrQuest("yellow")
IS.green = DiffOrQuest("green")
IS.red = function(e)
	if e.kind == "lockbox" or e.kind == "footlocker" then return rawget(e, "colourNow") == "red" end -- (a lock too hard for you yet)
	return e.kind == "quests" and e.diffName == "red"
end
-- a lockbox your Lockpicking opens now, one you carry (Lockboxes.lua, 1.10.1)
IS.openable = function(e) return (e.kind == "lockbox" or e.kind == "footlocker") and rawget(e, "openable") == true end
IS.carried = function(e) return (e.kind == "lockbox" or e.kind == "writ" or e.kind == "itemuse" or e.kind == "supply") and rawget(e, "carried") == true end -- (a Writ: Writs.lua, 1.16.8)
IS.owned = function(e) return (e.kind == "itemuse" or e.kind == "supply") and (rawget(e, "have") or 0) > 0 end -- (your bank's too, 1.16.18)
IS.pickable, IS.canopen = IS.openable, IS.openable
-- a Waylaid Crate one of whose bundles is in your bags and bank now (Crates.lua, 1.10.3)
IS.fillable = function(e) return (e.kind == "crate" or e.kind == "writ") and rawget(e, "fillable") == true end
-- your quest items no longer needed (every quest they're for done or shut to you), and those still needed
-- (Search/Questions/QuestItems.lua, 1.10.4)
IS.unneeded = function(e) return ns.QuestItems ~= nil and ns.QuestItems.Unneeded(e) end
-- is:bis: on your spec's pre-raid BiS list (OneForAll's: Providers/Integrations/OneForAll/Bis.lua; a search makes its
-- test once, KEYS.is); spec:fury: @bis's rows of that spec, @rotation's (Providers/Rotations.lua)
IS.bis = function(e) return ns.Bis ~= nil and ns.Bis.Filter()(e) end
KEYS.spec = function(v)
	local bis, rotation = ns.Bis and ns.Bis.SpecFilter(v), ns.Rotations and ns.Rotations.SpecFilter(v)
	if not (bis or rotation) then return nil end
	return function(e)
		local f = e.kind == "rotation" and rotation or bis
		return f and f(e) or false
	end
end
IS.needed = function(e) return ns.QuestItems ~= nil and ns.QuestItems.Needed(e) end
IS.leftover, IS.obsolete = IS.unneeded, IS.unneeded
-- quests the tracker shows (the game's, or Questie's), and those where you are (QuestTrack.lua)
IS.tracked = function(e) return e.kind == "quests" and ns.QuestTrack ~= nil and ns.QuestTrack.Tracked(e.questID) end
IS.untracked = function(e) return e.kind == "quests" and ns.QuestTrack ~= nil and not ns.QuestTrack.Tracked(e.questID) end
IS.here = function(e) return e.kind == "quests" and ns.QuestTrack ~= nil and ns.QuestTrack.Here(e) end
IS.watched, IS.nearby = IS.tracked, IS.here
for _, w in ipairs({ "tracked", "untracked", "here" }) do P.VOLATILE[IS[w]] = true end
local RecipeGrey = DiffIs("grey")
-- grey: a recipe the window shows grey, or a quest the quest log shows grey for your level (Quests.lua's `grey`)
IS.grey = function(e)
	if e.kind == "quests" then return e.grey == true end
	if e.kind == "lockbox" or e.kind == "footlocker" then return rawget(e, "colourNow") == "grey" end
	return RecipeGrey(e)
end
-- quests in a zone you've left behind (its levels, as the world map says them, top out below yours), and the ones to
-- drop: grey or left behind, not complete ("quests to drop", QuestDrop.lua)
IS.leftbehind = function(e) return e.kind == "quests" and e.behind ~= nil end
IS.drop = function(e) return e.kind == "quests" and e.drop == true end
IS.outleveled, IS.outlevelled, IS.droppable = IS.leftbehind, IS.leftbehind, IS.drop
-- guild members and friends (Social.lua)
IS.online = function(e) return e.online == true end
IS.offline = function(e) return e.online == false end
-- your mail (Mail.lua): COD, running out within 3 days, unread, sent back to you, from the auction house, with gold
local function MailIs(test) return function(e) return e.kind == "mail" and e.mailKind == "mail" and test(e, e.mail) or false end end
IS.cod = MailIs(function(_, m) return m.cod ~= nil end)
IS.expiring = MailIs(function(e) return e.soon == true end)
IS.unread = MailIs(function(_, m) return not m.read end)
IS.returned = MailIs(function(_, m) return m.returned == true end)
-- (auction mail; every @auction row (Auctions.lua: the auction house's news among them) counts as an auction, a sale
-- with its price as gold; mail you sent: is:sent, to others and to your alts)
IS.auction = function(e)
	return (e.kind == "auctions") or (e.kind == "mail" and e.mailKind == "mail" and e.mail.auction ~= nil) or false
end
IS.money = function(e)
	return (e.kind == "auctions" and e.mailKind == "auction" and e.money ~= nil) or (e.kind == "mail" and e.mailKind == "mail" and e.mail.money ~= nil) or false
end
IS.sent = function(e) return e.kind == "mail" and (e.mailKind == "sent" or (e.mailKind == "mail" and e.mail.sent ~= nil)) or false end
IS.incoming = function(e) return e.kind == "auctions" and e.mailKind == "auction" or false end -- (the news: @auction's)
IS.pending, IS.expected = IS.incoming, IS.incoming
-- (0.55.7, the search's rewrite: what "auctions sold" and "what am i selling" ask, as filters, so Alt+` writes them)
IS.sold = function(e) return e.kind == "auctions" and ((e.mailKind == "auction" and e.news == "sold") or e.ahKind == "sold") or false end
IS.listed = function(e) return e.kind == "auctions" and e.ahKind == "up" or false end
IS.selling = IS.listed
-- yours: the loot you looted (LootLog.lua), what happened to this character (CombatLog.lua: @combatlog lists every
-- character's); the combat log's deaths, crits on you (taken) and your crits (dealt)
IS.mine = function(e)
	if e.kind == "lootlog" then return e.mine == true end
	if e.kind == "combatlog" then return not e.other end
	return false
end
IS.yours = IS.mine
local function CombatIs(test) return function(e) return e.kind == "combatlog" and test(e.what) or false end end
IS.death = CombatIs(function(w) return w == "killed" or w == "died" end)
IS.taken = CombatIs(function(w) return w == "crit" end)
IS.dealt = CombatIs(function(w) return w == "critby" end)
IS.deaths, IS.killed = IS.death, IS.death
-- looter:bob: the loot log's drops that someone looted (the name, _ for a space: looter:bob_stormrage)
KEYS.looter = function(v)
	if v == "" then return nil end
	local want = Lower((v:gsub("_", " ")))
	return function(e) return e.kind == "lootlog" and type(e.looter) == "string" and Lower(e.looter) == want or false end
end
IS.gold, IS.ah = IS.money, IS.auction
-- your group (Group.lua): dead (or a ghost), the role set, out of range (the game's own test; hidden in combat: not
-- judged), missing a buff the group can give; is:online / is:offline above read the same `online`
local function GroupIs(test) return function(e) return e.kind == "group" and test(e) or false end end
IS.dead = GroupIs(function(e) return e.dead == true end)
IS.alive = GroupIs(function(e) return not e.dead end)
IS.tank = GroupIs(function(e) return e.role == "TANK" end)
IS.healer = GroupIs(function(e) return e.role == "HEALER" end)
IS.dps = GroupIs(function(e) return e.role == "DAMAGER" end)
IS.far = GroupIs(function(e) return e.inRange == false end)
IS.inrange = GroupIs(function(e) return e.inRange == true end)
IS.unbuffed = GroupIs(function(e) return not e.dead and e.online ~= false and e.missing ~= nil and #e.missing > 0 end)
IS.outofrange, IS.near, IS.damage, IS.damager, IS.healers, IS.tanks = IS.far, IS.inrange, IS.dps, IS.dps, IS.healer, IS.tank
-- missing:<buff>: group members lacking it (fortitude, int, mark, spirit, shadow, blessing, or any buff's name)
-- quests with your party (GroupQuests.lua): someone in your party lacks it and the game lets you share it; someone in
-- your party is on it too
local function PartyIs(test) return function(e) return e.kind == "groupquests" and test(e) or false end end
IS.shareable = PartyIs(function(e) return e.canShare == true end)
IS.together = PartyIs(function(e) return e.together == true end)
IS.sharable, IS.toshare, IS.common, IS.same = IS.shareable, IS.shareable, IS.together, IS.together
-- lockouts (Lockouts.lua): a raid's (world bosses too) or a dungeon's
-- (Attune's attunements: a raid's, a dungeon's quests, a key, a class quest; Attune.lua)
local function AttuneIs(group)
	return function(e)
		local rec = e.kind == "attune" and not e.isStep and ns.Attune and ns.Attune.RecOf(e)
		return rec and rec.group == group or false
	end
end
local AttuneRaid, AttuneDungeon = AttuneIs("raid"), AttuneIs("dungeon")
-- (a quest in your log: a raid's or a dungeon's by its tag or its header, a class quest under its class's header:
-- Quests.lua)
IS.raid = function(e) return (e.kind == "lockouts" and e.isRaid == true) or (e.kind == "quests" and e.instance == "raid") or AttuneRaid(e) end
IS.dungeon = function(e)
	return (e.kind == "lockouts" and not e.isRaid) or (e.kind == "quests" and e.instance == "dungeon") or AttuneDungeon(e)
end
local AttuneClass = AttuneIs("class")
IS.key = AttuneIs("key")
IS.class = function(e) return (e.kind == "quests" and e.classQuest == true) or AttuneClass(e) end
-- (your gear's wear: Durability.lua)
IS.broken = function(e)
	-- (a macro naming something you don't know or have: Macros.lua, 1.13.8)
	if e.kind == "macros" then return ns.Macros ~= nil and ns.Macros.Why(e) ~= nil end
	return e.kind == "durability" and e.duraKind ~= "total" and e.duraCur == 0
end
-- is:started: an achievement or a quest with some progress made, not done yet or done ("achievements almost done": with
-- is:todo and sort:progress)
IS.started = function(e)
	local A = ns.Aggregate
	local f = A and A.Progress and A.Progress(e)
	return f ~= nil and f > 0
end
-- prof:<profession>: recipes (and recipes to learn) of that profession, the recipe's own: Smelting's are Mining's, as
-- your profession list names it ("_" for a space: prof:first_aid). "what can i craft mining", "blacksmithing plan"
KEYS.prof = function(v)
	v = Lower((v or ""):gsub("_", " "))
	if v == "" then return nil end
	return function(e)
		local n = rawget(e, "profName") or e.profName
		return n ~= nil and Lower(tostring(n)) == v
	end
end
KEYS.profession = KEYS.prof
-- ("what needs repair": the pieces worn, and the "Repair all" row while anything is; 1.0.78, the question kept it)
IS.damaged = function(e)
	if e.kind ~= "durability" then return false end
	if e.duraKind == "total" then
		-- (both its values: "D and D.Total" would keep only the first)
		local D, n = ns.Durability, nil
		if D and D.Total then n = select(2, D.Total()) end
		return (n or 0) > 0
	end
	return (e.duraCur or 0) < (e.duraMax or 0)
end
-- dura:<50: durability in percent (@durability)
KEYS.dura = function(v)
	local r = Range((v:gsub("%%", "")))
	return r and function(e) return e.kind == "durability" and e.duraKind ~= "total" and r(e.duraPct) or false end
end
KEYS.durability = KEYS.dura
IS.keys, IS.classquest = IS.key, IS.class
IS.raids, IS.dungeons, IS.heroic = IS.raid, IS.dungeon, IS.dungeon
-- the calendar (Calendar.lua): holidays, invitations you haven't answered, what's on today
local function CalendarIs(test) return function(e) return e.kind == "calendar" and test(e) or false end end
IS.holiday = CalendarIs(function(e) return e.type == "HOLIDAY" end)
IS.invite = CalendarIs(function(e) return e.pending == true end)
IS.today = CalendarIs(function(e) return ns.Calendar.InSpan(e, "today") end)
IS.holidays, IS.invites, IS.invited = IS.holiday, IS.invite, IS.invite
IS.guild = CalendarIs(function(e) return ns.Calendar.GUILD[e.type] == true end) -- (your guild's events and announcements)
-- when:<span>: on the calendar today, tomorrow, this week (the next 7 days), this weekend, next week, this month or next
-- month (what a Simple-mode question's span becomes in Advanced mode, Alt+`)
KEYS.when = function(v)
	local CA = ns.Calendar
	if not (CA and CA.SPAN_OK[v]) then return nil end
	return function(e) return e.kind == "calendar" and CA.InSpan(e, v) or false end
end
-- Dates: since:<when> keeps rows from then on, older:<when> rows from before it. <when>: today, yesterday (from their
-- midnight), week (the last 7 days), month (30), login (this session), or a time ago: 30m, 2h, 3d, 2w. On the lists
-- that keep times: the loot log, mail, auctions, history, the combat log, buyback.
local SESSION_START = (_G.time and _G.time()) or 0 -- (when the addon loaded: since:login)
-- (every unit .explain says, singular and plural: since:2weeks and older:3hours weren't filters)
local SPAN_SECONDS = { m = 60, min = 60, mins = 60, minute = 60, minutes = 60, h = 3600, hr = 3600, hrs = 3600, hour = 3600,
	hours = 3600, d = 86400, day = 86400, days = 86400, w = 604800, wk = 604800, wks = 604800, week = 604800, weeks = 604800 }
--- When a since:/older: value starts (seconds since the epoch, as time counts), or nil when it isn't one.
function F.TimeStart(v)
	local now = ns.Now()
	if type(v) ~= "string" then return nil end
	v = Lower(v)
	if v == "today" or v == "yesterday" then
		local okD, t = pcall(_G.date, "*t", now)
		if not okD or type(t) ~= "table" then return nil end
		-- (yesterday's midnight by the calendar, and summer time worked out for that day: on the night the clocks
		-- change a day is 23 or 25 hours, not 86400 seconds; review)
		t.hour, t.min, t.sec, t.isdst = 0, 0, 0, nil
		if v == "yesterday" then t.day = t.day - 1 end
		local okT, midnight = pcall(_G.time, t)
		if not okT or type(midnight) ~= "number" then return nil end
		return midnight
	end
	if v == "week" then return now - 7 * 86400 end
	if v == "month" then return now - 30 * 86400 end
	if v == "login" or v == "session" then return SESSION_START end
	local n, unit = v:match("^(%d+%.?%d*)(%a+)$")
	local s = unit and SPAN_SECONDS[unit]
	if s then return now - tonumber(n) * s end
	return nil
end
--- When a row's event happened (seconds since the epoch), or nil for a row with no time: a loot, a mail's arrival, an
--- auction posted or sold, a line run, a hit, a sale to a vendor.
function F.RowTime(e)
	if type(e) ~= "table" then return nil end
	local at = rawget(e, "at")
	if type(at) == "number" then return at end
	local k = e.kind
	if k == "buyback" then return type(e.t) == "number" and e.t or nil end
	if k == "lootlog" then local d = rawget(e, "entry") return type(d) == "table" and type(d.t) == "number" and d.t or nil end
	if k == "mail" then
		local m = rawget(e, "mail")
		if type(m) ~= "table" then return nil end
		if type(m.sent) == "number" then return m.sent end
		local MA = ns.Mail
		if type(m.expires) == "number" and MA and MA.KEEP_DAYS then
			return m.expires - (m.cod and MA.COD_DAYS or MA.KEEP_DAYS) * 86400
		end
		return type(m.first) == "number" and m.first or nil
	end
	if k == "auctions" then
		local a = rawget(e, "auction")
		return type(a) == "table" and (type(a.at) == "number" and a.at or type(a.t) == "number" and a.t) or nil
	end
	return nil
end
-- (when it starts: worked out once, as the search is made)
-- (a statistic: since:login (session) keeps those that moved since; no other time, its moves aren't dated;
-- Statistics.lua, review 1.13.10)
local function StatMoved(e) local d = e.change return type(d) == "number" and d > 0 end
KEYS.since = function(v)
	local from = F.TimeStart(v)
	if from == nil then return nil end
	local login = v == "login" or v == "session"
	return function(e)
		if e.kind == "statistics" then return login and StatMoved(e) end
		local t = F.RowTime(e)
		return t ~= nil and t >= from
	end
end
KEYS.older = function(v)
	local from = F.TimeStart(v)
	if from == nil then return nil end
	return function(e)
		if e.kind == "statistics" then return false end
		local t = F.RowTime(e)
		return t ~= nil and t < from
	end
end
KEYS.before = KEYS.older
KEYS.missing = function(v) return ns.Group and ns.Group.MissingFilter(v) or nil end
KEYS.needs = KEYS.missing
IS.notdone, IS.undone = IS.todo, IS.todo
IS.maxed, IS.offcooldown = IS.capped, IS.ready
IS.skillups, IS.gray, IS.trivial = IS.skillup, IS.grey, IS.grey

-- the values Tab offers after "key:" (the main spellings only)
F.VALUES = {
	is = { "done", "todo", "complete", "ready", "usable", "equippable", "upgrade", "online", "offline", "quest", "soulbound", "boe", "enchanted", "unenchanted", "petfood", "craftable", "skillup",
		"orange", "yellow", "green", "grey", "red", "leftbehind", "drop", "tracked", "untracked", "here", "passive", "unplaced", "known",
		"foryou", "cantake", "itemstart", "started",
		"capped", "vendor", "trainer", "classtrainer", "proftrainer", "flightmaster", "innkeeper", "banker", "repair",
		"auctioneer", "questgiver", "stablemaster", "spirithealer", "battlemaster", "weaponmaster", "pvpvendor", "pvp", "flightpath", "learned", "unlearned", "unknown", "learnable",
		"cod", "expiring", "unread", "returned", "auction", "money", "sent", "incoming", "dead", "tank", "healer", "dps", "far", "inrange", "unbuffed",
		"shareable", "together", "raid", "dungeon", "key", "class", "broken", "damaged", "holiday", "invite", "today", "guild",
		"sold", "listed", "mine", "death", "taken", "dealt", "ability", "reward", "canbuy", "tameable", "elite", "rare", "rareelite", "boss",
		"daily", "repeatable", "openable", "carried", "owned", "fillable", "unneeded", "needed", "bis", "nokey", "free", "unbound", "changed" },
	-- (and the consumables Group.lua's missing: takes: 0.49.2, review)
	missing = { "fortitude", "intellect", "wild", "spirit", "shadow", "blessing", "consumables", "food", "elixir" },
	when = { "today", "tomorrow", "week", "weekend", "nextweek", "month", "nextmonth" },
	since = { "today", "yesterday", "week", "month", "login", "1h", "3d" }, older = { "today", "yesterday", "week", "20d" },
	standing = StandingNames(),
	source = { "dungeon", "raid", "quest", "crafted", "reputation", "world", "pvp", "collection", "other" },
	q = F.QUALITIES, quality = F.QUALITIES,
	stat = F.STATS, stats = F.STATS,
	-- (no "warband": WoW Forever has no warband bank)
	["in"] = { "bags", "bank", "mail", "guild", "equipped" },
	faction = { "horde", "alliance", "neutral", "friendly" },
	sort = { "distance", "plan", "best", "name", "level", "ilvl", "quality", "value", "count", "damage", "line", "owner", "standing", "progress", "list", "grey", "cantake", "need", "xp", "pays", "change", "rested" },
	fish = { "mine", "75", "150", "225", "300" },
	cast = { "instant", "channeled", "<2", ">=3" }, cost = { "0", "mana", "rage", "energy", "<100" },
	range = { "melee", "self", "30", ">=30" }, cd = { "0", "<10", ">60" },
	class = { "mine", "warrior", "paladin", "hunter", "rogue", "priest", "shaman", "mage", "warlock", "druid" },
	["do"] = { "use", "cast", "summon", "equip", "wear", "target", "link", "where" },
	near = { "100", "300", "500", "1000" },
	trainer = { "class", "classes", "profession", "warrior", "paladin", "hunter", "rogue", "priest", "shaman", "mage",
		"warlock", "druid", "blacksmithing", "leatherworking", "tailoring", "alchemy", "engineering", "enchanting",
		"herbalism", "mining", "skinning", "cooking", "fishing", "firstaid", "pet", "demon", "riding" },
	skill = { "any", "alchemy", "blacksmithing", "cooking", "enchanting", "engineering", "firstaid", "fishing", "herbalism",
		"leatherworking", "mining", "skinning", "tailoring" },
}

-- Which lists each value judges: the pick list and Tab offer only the values that judge a list typed (@kinds; "@group
-- quests" = the party quests). A key's "*" covers all its values; a key or value with nothing here is offered
-- everywhere. Keep it in step with the tests above (tests/smoke/search.lua walks every is: value).
local ITEMS = { "items", "gear", "consumables", "mats", "loot", "lootlog", "stored", "bank", "shared" }
local USABLE = { "items", "gear", "consumables", "mats", "loot", "lootlog", "stored", "bank", "shared", "supply", "itemuse" }
local UPGRADES = { "items", "gear", "consumables", "mats", "loot", "lootlog", "stored", "bank", "shared", "questie", "quests" } -- (a quest: by its rewards)
local MADE = { "items", "gear", "consumables", "mats", "loot", "lootlog", "stored", "bank", "shared", "recipes", "missing", "altrecipe" } -- (and what recipes make)
local OWN = { "items", "gear", "consumables", "mats" } -- (stacks of yours: bound or not)
local HELD = { "items", "gear", "stored", "bank", "shared" } -- (copies of yours or your friends': enchanted or not)
local RECIPES = { "recipes", "professions" } -- (@profession is:skillup searches the recipes too)
local RECIPE_QUEST = { "recipes", "professions", "quests", "lockbox", "footlocker" } -- (is:orange: a quest's colour too, a lockbox's)
-- (done / todo: turned in or not, by the game's record: Questie's quests and achievements; a quest in your log is never
-- done, so the quest log isn't offered them. Its own: complete (ready to turn in), grey, leftbehind, drop)
local QUESTS = { "questie", "achievements", "attune", "book", "bis", "writ" } -- (a BiS list's item: done = yours)
local PEOPLE = { "guild", "friends", "who", "group" }
local NPC = { "npc" }
local MAIL = { "mail" }
local GROUP = { "group" }
local SPOTS = { "npc", "footlocker", "mailbox", "forge", "anvil", "cookingfire", "moonwell", "dungeon", "raid", "flight" }
F.APPLIES = {
	is = {
		done = QUESTS, todo = QUESTS, complete = { "quests" }, ready = { "spells" }, -- (ready on a quest = complete: offered once)
		usable = USABLE, equippable = ITEMS, upgrade = UPGRADES, quest = MADE, soulbound = OWN, boe = MADE,
		enchanted = HELD, unenchanted = HELD, petfood = ITEMS,
		online = PEOPLE, offline = PEOPLE,
		craftable = { "recipes", "professions", "writ" }, skillup = { "recipes", "professions", "lockbox", "footlocker" }, orange = RECIPE_QUEST, yellow = RECIPE_QUEST, green = RECIPE_QUEST,
		red = { "quests", "lockbox", "footlocker" }, openable = { "lockbox", "footlocker" }, carried = { "lockbox", "writ", "itemuse", "supply" }, owned = { "itemuse", "supply" }, fillable = { "crate", "writ" }, unneeded = { "items", "gear", "consumables", "mats", "bank" },
		needed = { "items", "gear", "consumables", "mats", "bank" }, bis = { "items", "gear", "loot", "lootlog", "stored", "bank", "shared", "bis", "itemset" },
		tracked = { "quests" }, untracked = { "quests" }, here = { "quests" }, -- (unneeded, needed: QuestItems.lua's MINE)
		elite = { "npc" }, rare = { "npc" }, rareelite = { "npc" }, boss = { "npc" }, worldboss = { "npc" },
		daily = { "questie", "quests" }, repeatable = { "questie", "quests" },
		foryou = { "questie", "quests" }, cantake = { "questie", "quests" }, itemstart = { "questie" }, started = { "achievements", "quests" },
		grey = { "recipes", "professions", "quests", "lockbox", "footlocker" }, leftbehind = { "quests" }, drop = { "quests" },
		passive = { "spells" }, unplaced = { "spells" }, nokey = { "spells" }, changed = { "statistics" }, free = { "keybinds" }, unbound = { "keybinds" }, known = { "spells", "classspells", "camp", "rotation", "writ" }, ability = { "spells" }, tameable = { "npc" }, tamable = { "npc" }, reward = { "reputation" }, rewards = { "reputation" },
		canbuy = { "reputation" }, buyable = { "reputation" }, capped = { "currency" },
		vendor = NPC, trainer = NPC, classtrainer = NPC, proftrainer = NPC, innkeeper = NPC, banker = NPC, repair = NPC,
		auctioneer = NPC, questgiver = NPC, stablemaster = NPC, spirithealer = NPC, battlemaster = NPC, weaponmaster = NPC,
		weaponmasters = NPC, pvpvendor = NPC, pvp = { "npc", "quests" },
		flightmaster = { "npc", "flight" }, flightpath = { "flight" }, learned = { "flight", "recipes", "professions", "writ", "camp" },
		unlearned = { "flight", "recipes", "professions", "missing", "classspells", "writ", "camp", "rotation" },
		unknown = { "flight", "recipes", "professions", "missing", "classspells", "camp", "rotation", "writ" },
		learnable = { "recipes", "professions", "missing" },
		cod = MAIL, expiring = MAIL, unread = MAIL, returned = MAIL, auction = { "mail", "auctions" }, money = { "mail", "auctions" },
		sent = MAIL, incoming = { "auctions" },
		dead = GROUP, tank = GROUP, healer = GROUP, dps = GROUP, far = GROUP, inrange = GROUP, unbuffed = GROUP,
		shareable = { "groupquests" }, together = { "groupquests" },
		raid = { "lockouts", "attune", "quests" }, dungeon = { "lockouts", "attune", "quests" }, key = { "attune" }, class = { "attune", "quests" },
		broken = { "durability", "macros" }, damaged = { "durability" },
		holiday = { "calendar" }, invite = { "calendar" }, today = { "calendar" }, guild = { "calendar" },
		sold = { "auctions" }, listed = { "auctions" }, mine = { "lootlog", "combatlog" },
		death = { "combatlog" }, taken = { "combatlog" }, dealt = { "combatlog" },
	},
	looter = { ["*"] = { "lootlog" } },
	missing = { ["*"] = GROUP },
	when = { ["*"] = { "calendar" } },
	standing = { ["*"] = { "reputation" } },
	source = { ["*"] = { "loot" } }, src = { ["*"] = { "loot" } },
	q = { ["*"] = MADE }, quality = { ["*"] = MADE }, stat = { ["*"] = MADE }, stats = { ["*"] = MADE },
	["in"] = { ["*"] = { "items", "gear", "consumables", "mats", "stored", "bank", "mail" } },
	faction = { ["*"] = { "npc", "flight" } },
	sort = { rested = { "experience" }, distance = SPOTS, plan = RECIPES, best = UPGRADES, ilvl = MADE, quality = MADE, value = MADE, count = MADE,
		name = { "items", "spells", "classspells", "talents", "quests", "recipes" }, level = { "quests", "classspells", "recipes" },
		damage = { "combatlog" }, line = { "attune" }, owner = { "shared" }, standing = { "reputation" }, progress = { "achievements", "quests" },
		grey = { "quests" },
		cantake = { "questie", "quests" }, need = { "missing", "recipes", "lockbox", "footlocker" }, xp = { "questie", "quests" }, pays = { "questie", "quests" }, change = { "statistics" },
		-- (sort:list: the lists that keep an order of their own)
		list = { "quests", "spells", "history", "buyback", "lootlog", "combatlog", "lockouts", "auctions", "calendar", "groupquests",
			"attune", "training", "durability", "mail", "group", "book", "transport", "items", "bank", "stored", "lockbox", "leyline", "crate", "bis", "writ",
			"camp", "itemuse", "rotation", "supply", "footlocker", "bossability" } },
	near = { ["*"] = SPOTS },
	fish = { ["*"] = { "maps" } },
	cast = { ["*"] = { "spells", "classspells" } }, cost = { ["*"] = { "spells", "classspells" } },
	range = { ["*"] = { "spells", "classspells" } }, cd = { ["*"] = { "spells", "classspells" } },
	cooldown = { ["*"] = { "spells", "classspells" } },
	class = { ["*"] = { "talents", "attune", "spells", "classspells", "itemset", "rotation" } },
	spec = { ["*"] = { "bis", "rotation" } },
	trainer = { ["*"] = NPC },
	dura = { ["*"] = { "durability" } }, durability = { ["*"] = { "durability" } },
	reward = { ["*"] = { "questie", "quests" } }, rewards = { ["*"] = { "questie", "quests" } }, -- (Rewards.lua)
	repreward = { ["*"] = { "questie", "quests" } }, -- (Rewards.lua)
	skill = { ["*"] = { "questie", "quests" } }, -- (Rewards.lua)
	prof = { ["*"] = { "recipes", "missing", "altrecipe", "writ" } }, profession = { ["*"] = { "recipes", "missing", "altrecipe", "writ" } },
	since = { ["*"] = { "lootlog", "mail", "auctions", "history", "combatlog", "buyback" },
		login = { "lootlog", "mail", "auctions", "history", "combatlog", "buyback", "statistics" } },
	older = { ["*"] = { "lootlog", "mail", "auctions", "history", "combatlog", "buyback" } },
	before = { ["*"] = { "lootlog", "mail", "auctions", "history", "combatlog", "buyback" } },
	value = { ["*"] = MADE }, worth = { ["*"] = MADE }, slots = { ["*"] = { "items", "loot", "stored", "bank", "shared", "questie", "quests" } },
}

--- The lists the typed words name: every @kind (a set of provider ids), "@group" with "quests" being the party quests'
--- (as Search.lua's Scan.Parse reads it); nil when none is named.
function F.KindsTyped(text)
	local kinds
	local quests = false
	for w in tostring(text or ""):gmatch("%S+") do
		if w:sub(1, 1) == "@" then
			local p = ns.ResolveProvider and ns:ResolveProvider(w:sub(2))
			if p then kinds = kinds or {}; kinds[p.id] = true end
		elseif Lower(w) == "quests" or Lower(w) == "quest" then
			quests = true
		end
	end
	if kinds and kinds.group and quests then kinds.group, kinds.groupquests = nil, true end
	return kinds
end

--- The values Tab and the pick list offer after "key:", for what `before` (the words before it) names: those that judge
--- a list typed, all of them with no @kind typed. Nil when the key has no values to offer.
function F.ValuesFor(key, before)
	key = Lower(key or "")
	local values = F.VALUES[key]
	if not values then return nil end
	local kinds = F.KindsTyped(before)
	local applies = F.APPLIES[key]
	if not (kinds and applies) then return values end
	local out = {}
	for _, v in ipairs(values) do
		local where = applies[v] or applies["*"]
		local fits = where == nil
		for _, k in ipairs(where or {}) do if kinds[k] then fits = true break end end
		if fits then out[#out + 1] = v end
	end
	return out
end

-- the keys, in the order .filters lists them, with an example each (each naming every list it works on, as F.APPLIES
-- says: on:, faction:, near: and sort:distance named fewer)
F.HELP = {
	{ "lvl:20-30", L["quest/NPC level, or the level an item needs (also lvl:<30, lvl:40-, lvl:20+)"] },
	{ "lvl:me+3", L["levels from yours, as you level: lvl:me (yours), lvl:me+1 (next level), lvl:<me, lvl:me-2..me+3 (two below to three above)"] },
	{ "ilvl:60+", L["item level"] },
	{ "value:>1g", L["what it sells to a vendor for (a stack: all of it): value:1g-5g, value:<50s (g s c; a bare number is copper)"] },
	{ "slots:>=10", L["a bag's slots (a quest: the bag it rewards)"] },
	{ "since:yesterday", L["from then on: today, yesterday, week (the last 7 days), month, login, or a time ago (30m, 2h, 3d, 2w); older:20d before it. The loot log, mail, auctions, history, the combat log, buyback"] },
	{ "q:rare+", L["item quality: poor common uncommon rare epic legendary"] },
	{ "stat:stamina", L["an item stat, or what a consumable gives (elixirs, potions, food); with a number: stat:sta>=10 (str agi sta int spi armor ap sp crit hit mp5 fire...)"] },
	{ "slot:wrist", L["item slot, or what a recipe makes or enchants (bracers boots gloves cloak helm ring 2h...)"] },
	{ "type:mail", L["item type or subtype (cloth, sword, potion...)"] },
	{ "in:bank", L["where: bags/bank/mail/guild, a quest's or NPC's zone, a loot item's dungeon or boss"] },
	{ "on:name", L["@stored, @mail, @lockout, @auction: on that character (or guild)"] },
	{ "count:20+", L["how many you have"] },
	{ "class:mage", L["talents and spells of that class (class:mine: yours); without it your own class's come first"] },
	{ "fish:mine", L["@map: zones your fishing skill is enough for (fish:150: what 150 is enough for; fish:130-205: needing that much)"] },
	{ "cast:instant", L["@spell: by cast time: instant, channeled, or seconds (cast:<2, cast:2.5, cast:>=3); passive spells never"] },
	{ "cost:0", L["@spell: by cost: 0 (none), mana, rage, energy, or how much (cost:<100)"] },
	{ "range:30", L["@spell: by range in yards: melee, self, or how far (range:30, range:>=20)"] },
	{ "cd:0", L["@spell: by its own cooldown in seconds: 0 (none), cd:<10, cd:>60 (cooldown: says the same)"] },
	{ "trainer:mage", L["@npc trainers by what they teach: a class, a profession (trainer:mining finds Miners too), a weapon skill (trainer:daggers: its weapon masters), class (your class), classes (any), profession, pet, riding, weapon; a profession's rank (trainer:tailoring:expert: those who can teach Expert)"] },
	{ "faction:horde", L["@npc, @flight: friendly to the Horde / alliance / neutral (both) / friendly (to you)"] },
	{ "standing:honored+", L["reputation standing: hated hostile unfriendly neutral friendly honored revered exalted (also standing:<friendly, standing:4-6)"] },
	{ "source:quest", L["@loot: where it comes from: dungeon raid quest crafted reputation world pvp collection"] },
	{ "is:reward", L["@reputation: the quartermasters' rewards (OneForAll's, and AtlasLoot's faction loot); is:canbuy: those your standing lets you buy; with is:reward, standing: is the standing each needs and sort:standing puts the lowest first"] },
	{ "repreward:stormwind", L["@questie, @quest: the quests that give reputation with that faction (Questie); \"quests for stormwind rep\" in plain words"] },
	{ "skill:tailoring", L["@questie, @quest: the quests that need that profession (skill:any: any one); is:daily, is:repeatable (Questie); \"tailoring quests\", \"daily quests\" in plain words"] },
	{ "is:elite", L["@npc: an NPC's rank, Questie's: is:elite (rare elites too), is:rare, is:rareelite, is:boss; \"rare mobs near me\", \"elite npcs\" in plain words"] },
	{ "is:tameable", L["@npc, for a hunter with OneForAll: the beasts you can tame, with their family and the ranks they teach (@npc \"teaches bite 4;\"); @spell is:ability: your pet's abilities, each rank, learned or not"] },
	{ "near:500", L["@npc, @mailbox, @forge, @anvil, @cookingfire, @moonwell, @footlocker, @dungeon, @raid, @flight: within that many yards of you (near:<300, near:200-800)"] },
	{ "sort:name", L["by name, A to Z; sort:level (the lowest first), sort:ilvl, sort:quality, sort:value, sort:count (the most first): the rows that have it, then the rest"] },
	{ "sort:-level", L["a - turns a sort round: sort:-level the highest first, sort:-name Z to A, sort:-quality the worst first (not sort:best or plan); Simple mode's Sort turns round when picked again, its arrow saying which way"] },
	{ "sort:quality,-level", L["several fields: by the first, then on a tie by the next (sort:quality,-level: the best first, the highest level first among equals); Simple mode's Sort takes a then by with Shift"] },
	{ "sort:line", L["an attunement's steps (> steps) line by line, as Attune's tree reads; else by their numbers: 1, 2a, 2b, 3a..."] },
	{ "prof:mining", L["@recipe: the recipes of that profession, the recipe's own (Smelting's are Mining's; _ for a space, prof:first_aid)"] },
	{ "is:foryou", L["@questie: the quests your race, class and side may take; is:cantake: and whose needs you meet (a profession's skill, a standing)"] },
	{ "is:itemstart", L["@questie: the quests an item starts (the detail says which); is:started: achievements and quests with some progress made"] },
	{ "sort:need", L["recipes to learn: the least skill needed first (those whose skill isn't known last); sort:cantake: the quests you can take first, then by level, saying what each needs"] },
	{ "sort:grey", L["your quest log: the grey quests first, then by level (as \"quests to drop\" lists them)"] },
	{ "sort:list", L["the rows in their list's own order (your quest log's, the spellbook's, the newest first...), not your picks first; a sorted list with no words is listed whole"] },
	{ "sort:distance", L["NPCs, mailboxes, forges, anvils, cooking fires, moonwells, footlockers, dungeon and raid entrances and flight paths closest to you first, with how far (the other rows stay, after them); sort:-distance the farthest first, those with no distance known before them, as if infinitely far (sort:nearest and sort:farthest say the same)"] },
	{ "sort:best", L["with is:upgrade: the biggest upgrades first, by how much each beats what you wear (Simple mode's upgrades sorts so on its own)"] },
	{ "sort:plan", L["levelling a profession: your recipes that still give skill, by how many times your materials make each (bags and bank; with alts too), vendor-bought materials left out; the footer says the skill they'd give"] },
	{ "do:use", L["what Enter does, as Simple mode's action words: use cast summon equip wear target link where (do:cast frost nova)"] },
	{ "is:petfood", L["items your hunter's pet eats (the game says, else Questie's food types); @npc sells:petfood: the vendors of its food"] },
	{ "sells:linen_cloth", L["@npc: Questie vendors selling an item (its name, part of it, or its id; nothing for an unknown item)"] },
	{ "reward:outlaw_sabre", L["@questie, @quest: the quests whose reward is that item (its name, part of it, or a close spelling); reward:bag, reward:quiver, reward:ammo_pouch: any one"] },
	{ "is:drop", L["quests to drop: grey (the quest log shows it grey) or leftbehind (in a zone you've outlevelled), not complete; >>> drop drops every quest listed, Terminal asks first"] },
	{ "is:unneeded", L["your quest items (@item, @bank) no longer needed: every quest Questie ties them to is done or one you can never take; is:needed: the ones still needed (in your log, a quest still to do)"] },
	{ "is:bis", L["with OneForAll or AtlasLoot: items on your spec's pre-raid BiS list (the tree picked in .weights, else your talents'; your class's lists when neither says); @bis lists them, spec:fury another spec's, is:todo the ones you don't have"] },
	{ "is:fillable", L["Waylaid Crates (@crate, with OneForAll): one of whose bundles is in your bags and bank now; \"> bundles\" lists what fills one"] },
	{ "is:carried", L["Craftsman's Writs (@writ): carried (you have the Writ), fillable (you have what it asks for), learned (you know its recipe), craftable (the mats too), todo, done; sort:buycost: the cheapest to fill first"] },
	{ "is:owned", L["@itemuse, @supply: what you have, your bank's too; is:carried: in your bags"] },
	{ "is:openable", L["lockboxes (@lockbox): openable (your Lockpicking opens it now), carried (you carry one); skillup, orange yellow green grey red: their colour at your skill; sort:need: the least skill first"] },
	{ "is:todo", L["quests: done todo complete (ready = complete) grey leftbehind drop; achievements: done todo; items: usable equippable quest soulbound boe enchanted unenchanted; recipes: craftable skillup (orange or yellow) orange yellow green grey; mounts, pets, toys: favorite; items, loot: favorite (starred in DungeonJournal)"] },
	{ "is:ready", L["spells: ready (off cooldown) passive unplaced (not on any bar or key); currencies: capped; NPCs: vendor trainer classtrainer proftrainer flightmaster innkeeper banker repair..."] },
	{ "is:broken", L["@macro: broken (a /cast or /use line naming something you don't know or don't have: the row says which line)"] },
	{ "is:changed", L["@statistic: changed (moved since you logged in; since:login says the same), each row saying how much; sort:change: the most first"] },
	{ "xp:>2000", L["quests (yours and Questie's): the experience each gives you now (the game's number, else QuestieDB's at your level); sort:xp the most first, each row saying it; pays:>1g and sort:pays: the money it pays, when the game knows it"] },
	{ "purpose:elixir", L["the best consumables (@supply, \"best consumables\"), by what they're for: healing, mana, bandage, food, bufffood, drink, flask, elixir, scroll, statpotion, otherbuff, weapon, poison, protection, lure; or what they give: purpose:agility. is:best: the set that counts together, one for each stat; sort:strongest. is:cheap: that set by the most for the money (TradeSkillMaster's or Auctionator's prices); sort:buycost, strong:you (at least half as strong as the best)"] },
	{ "profit:>50s", L["recipes, with TradeSkillMaster or Auctionator: what crafting one brings (the AH price less its cut and the mats, or what a vendor pays; your Legacy Tree's Master Chef and Bartering counted); sort:profit the most first, sort:daily by what 20 of them bring in a day, or as many as sell; craftcost:<1g and sort:craftcost: what the mats cost (@enchant too)"] },
	{ "is:free", L["@keybind: free (the keys nothing is bound to: Enter starts Quick Keybind Mode), unbound (actions with no key); bind:ctrl-f: what that key does (bind:f: with any modifier); @spell is:nokey: spells on your bars that no key presses"] },
	{ "is:known", L["@spell: only your spellbook (without it, the spells you don't know yet are listed too, any class's)"] },
	{ "is:unknown", L["@recipe: the recipes of your professions you don't know yet, with how each is learned (is:learnable: those your skill allows now)"] },
	{ "is:unlearned", L["@flight: flight paths you haven't learned (learned: those you have; one no flight master's map has shown yet counts as unlearned)"] },
	{ "is:dead", L["@group: dead (or a ghost); tank healer dps (the role set); far (out of range) inrange; unbuffed; online offline; missing:fortitude (int, mark, spirit, shadow, blessing, or any buff's name)"] },
	{ "is:shareable", L["@group quests: your quests with who in your party is on each; is:shareable: someone lacks it and you can share it (Enter shares); is:together: someone is on it too"] },
	{ "is:raid", L["@lockout: your characters' raid lockouts (is:dungeon: dungeons'), with bosses down and when each resets; on:<character>"] },
	{ "is:key", L["@attune (with Attune): your attunements, dungeon quests, keys and class quests, with how far along you are; is:raid is:dungeon is:key is:class, is:done is:todo, class:<class>; > steps lists one's steps"] },
	{ "dura:<50", L["@durability: your gear by durability in percent (is:damaged: anything to repair, is:broken: at zero), each with what repairing it costs"] },
	{ "is:holiday", L["@calendar: holidays; is:invite: invitations you haven't answered; is:today: what's on today; is:guild: your guild's events"] },
	{ "when:week", L["@calendar: what's on today, tomorrow, this week (the next 7 days), this weekend, next week (nextweek), this month or next month (nextmonth)"] },
	{ "is:expiring", L["@mail: mail running out within 3 days; cod unread returned (sent back to you) auction money (gold attached) sent (the last hour's, to others too); on:<character>"] },
	{ "is:incoming", L["@auction: your characters' auctions up now with price and time left; is:incoming: the auction house's news (sold, won, outbid, expired); on:<character>"] },
	{ "is:sold", L["@auction: your sales (the last 30 days, and the auction house's news of one); is:listed: your auctions up now"] },
	{ "is:mine", L["@drop: what you looted (looter:bob: what Bob looted); @combatlog: this character's, not your alts'"] },
	{ "is:death", L["@combatlog: what killed you; is:taken: the crits on you; is:dealt: your crits; sort:damage: the biggest first"] },
	{ "in:elwynn_forest", L["a value of several words: _ for the space (in:elwynn_forest, type:one-handed_swords)"] },
	{ "-is:soulbound", L["not that: - or ! before a filter or a word (-is:boe, !q:poor, -cloth)"] },
	{ "q:rare|epic", L["any of them: | between values, filters or words (slot:head|chest, is:boe|q:epic, sword|axe)"] },
	{ "q:rare&type:sword|q:epic&type:axe", L["& joins what must all hold inside a | list (each piece can have its own -)"] },
}
