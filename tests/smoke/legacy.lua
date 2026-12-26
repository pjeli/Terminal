-- WoW Forever's Legacy and PvP ranks (Providers/Legacy.lua): the generated block's shape; @legacy (challenges, one per
-- name and category, is:todo, cat:), the points, @legacyreward (Enter: a waypoint to the innkeeper), @legacyperk
-- (C_Traits), @pvprank (rank:), the questions. The game's calls are mocked here and put back at the end.
local T = ...
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local LG = ns.Legacy
local P = ns.providers

io.write("[legacy: the generated block]\n")
do
	local ok, cats = #LG.CHALLENGES >= 100, {}
	for _, c in ipairs(LG.CHALLENGES) do
		if not (type(c[1]) == "number" and type(c[2]) == "number" and c[2] >= 15568 and c[2] <= 15626 and type(c[3]) == "number" and c[3] >= 1) then ok = false end
		cats[c[2]] = true
	end
	check(ok and cats[15579] and cats[15588] and cats[15593], "challenges: { achievement, category (15568-15626), points }: " .. #LG.CHALLENGES)
	local shaped, tracks = #LG.REWARDS > 0, {}
	for _, r in ipairs(LG.REWARDS) do
		if #r ~= 8 then shaped = false end
		for i = 1, 8 do if type(r[i]) ~= "number" then shaped = false end end
		tracks[r[2]] = (tracks[r[2]] or 0) + 1
	end
	local gone = true
	for _, c in ipairs(LG.CHALLENGES) do if c[1] == 64283 then gone = false end end
	check(gone, "\"Played in the WoW: Forever Beta\" gives nothing any more: not a challenge to do (1.14.1)")
	check(shaped and tracks[LG.LEGACY_TRACK] == 4 and (tracks[LG.PVP_TRACK] or 0) >= 14, "rewards: 8 numbers each, both tracks")
	check(LG.CLASS_OF[15579] == "MAGE" and LG.LEGACY_FACTION == 2802 and LG.PVP_FACTION == 2800 and LG.POINTS_CURRENCY == 4225
		and #LG.TREES == 3 and type(LG.CLAIM.npc) == "string" and LG.CURRENCY.rankPoints == 3468,
		"the ids Blizzard's windows use, and who gives the rewards: " .. tostring(LG.CLAIM.npc))
end

-- (one worth more than a point: every challenge gives 1 since the client's build 71619, the beta's 16 taken away)
local worth
for _, c in ipairs(LG.CHALLENGES) do if c[1] == 62382 then worth = c end end
worth[3] = 16
-- the game, as far as these lists read it
local was = { info = _G.GetAchievementInfo, num = _G.GetCategoryNumAchievements, cat = _G.GetCategoryInfo, mf = _G.C_MajorFactions,
	traits = _G.C_Traits, cur = C_CurrencyInfo.GetCurrencyInfo, item = C_Item.GetItemNameByID, spell = C_Spell.GetSpellName,
	desc = C_Spell.GetSpellDescription, trace = ns.Trace, npcId = ns.Integrations.NpcIdNamed, npcRow = ns.Integrations.NpcRow,
	pin = ns.Integrations.NpcPin, print = ns.Print, easy = ns.db.easyMode, frame = _G.LegacySystemFrame, output = ns.Output }
local ACH = { -- id = { name, completed, description }
	[61994] = { "Novice Mage", false, "Reach Level 25 for the first time on a Mage" },
	[63978] = { "Novice Mage", true, "Reach Level 25 for the first time on a Mage" },
	[63979] = { "Experienced Mage", false, "Reach Level 45 for the first time on a Mage" },
	[62015] = { "Journeyman Blacksmith", false, "Reach 75 skill in Blacksmithing" },
	[684] = { "Conqueror of the Lair", true, "Defeat Onyxia" },
	[62382] = { "Explorer", false, "Explore the world" },
}
local LISTED = { [15579] = { 63978, 63979 }, [15588] = { 62015 }, [15594] = { 684 }, [15596] = { 62382 } }
local CATS = { [15579] = { "Mage", 15568 }, [15568] = { "Classes", -1 }, [15588] = { "Blacksmithing", 15586 },
	[15586] = { "Tradeskills", -1 }, [15594] = { "Raids", -1 }, [15596] = { "Adventure", -1 } }
_G.GetAchievementInfo = function(a, i)
	local id = a
	if i then id = LISTED[a] and LISTED[a][i] end
	local x = id and ACH[id]
	if not x then return nil end
	return id, x[1], 0, x[2], 1, 1, 26, x[3], 0, 136000 + id % 1000, nil, false, x[4] ~= false
end
_G.GetCategoryNumAchievements = function(c) return LISTED[c] and #LISTED[c] or 0 end
_G.GetCategoryInfo = function(c) local x = CATS[c] if x then return x[1], x[2] end end
local renown, pvp = 20, { renownLevel = 11, renownReputationEarned = 1200, renownLevelThreshold = 3000 }
_G.C_MajorFactions = {
	GetCurrentRenownLevel = function(f) if f == 2802 then return renown end return 0 end,
	GetMajorFactionProgressionInfo = function(f) if f == 2800 then return pvp end end,
	GetRenownRewardsForLevel = function(f, lvl)
		if f == 2802 and lvl == 15 then return { { renownRewardID = 1856, name = "Replica Ironforge Air Rifle", description = "Join a shootout." } } end
		if f == 2802 and lvl == 25 then return { { renownRewardID = 1857, name = "Spectral Bear Cub", icon = 294471 } } end
		if f == 2800 and lvl == 11 then return { { renownRewardID = 2009, name = "Rank 11 Rewards", description = "Black War Mounts" } } end
		if f == 2800 and lvl == 1 then return { { renownRewardID = 1832, name = "Rank 1 Rewards", description = "Faction Tabard" } } end
		if f == 2800 and lvl == 12 then return { { renownRewardID = 1843, description = "Elite Leg Upgrade" }, { renownRewardID = 2010, description = "Elite Shoulder Upgrade" } } end
		return {}
	end,
}
C_CurrencyInfo.GetCurrencyInfo = function(id) if id == 3468 then return { quantity = 1200, name = "Rank Points" } end end
C_Item.GetItemNameByID = function(id) if id == 277717 then return "Spectral Bear Tabard" end end
local PERK_TREES = { [1187] = { 5001, 5002 }, [1188] = { 5003, 5004 }, [1189] = {} }
_G.C_Traits = {
	GetConfigIDByTreeID = function(t) if t == 1188 then return 901 end if PERK_TREES[t] then return 900 end end,
	GetTreeCurrencyInfo = function(c, t) if c == 900 and t == 1187 then return { { traitCurrencyID = 4225, quantity = 3, spent = 17 } } end return {} end,
	GetTreeNodes = function(t) return PERK_TREES[t] end,
	GetNodeInfo = function(c, n)
		if n == 5001 then return { isVisible = true, maxRanks = 3, activeRank = 2, entryIDs = { 61 } } end
		if n == 5002 then return { isVisible = true, maxRanks = 1, activeRank = 0, activeEntry = { entryID = 62 }, entryIDs = { 62 } } end
		if n == 5003 then return { isVisible = false, maxRanks = 1, activeRank = 0, entryIDs = { 63 } } end
		if n == 5004 and c == 901 then return { isVisible = true, maxRanks = 2, activeRank = 1, entryIDs = { 64 } } end
	end,
	GetEntryInfo = function(_, e) return { definitionID = e + 10 } end,
	GetDefinitionInfo = function(d)
		if d == 71 then return { spellID = 9001 } end
		if d == 72 then return { overrideName = "Swift Learner", overrideDescription = "Learn faster." } end
		if d == 74 then return { overrideName = "Pathfinder", overrideDescription = "Run |cffffffffquicker|r." } end
		return {}
	end,
}
C_Spell.GetSpellName = function(id) if id == 9001 then return "Herbal Insight" end return was.spell(id) end
C_Spell.GetSpellDescription = function(id) if id == 9001 then return "Find more herbs." end end
local traced = {}
ns.Trace = function(_, msg) traced[#traced + 1] = msg end
local pinned, printed = nil, {}
ns.Integrations.NpcIdNamed = function(n) if n == "innkeeper wiley" then return 6791 end end
ns.Integrations.NpcRow = function(id) if id == 6791 then return { name = "Innkeeper Wiley" } end end
ns.Integrations.NpcPin = function(e) pinned = e end
ns.Print = function(_, msg) printed[#printed + 1] = msg end
ns.Output = function() end
ns.db.easyMode = false; UI:EasyChanged()

local function Fresh() for _, id in ipairs({ "legacy", "legacyreward", "legacyperk", "pvprank" }) do P[id]._dirty = true end UI.lastScan, UI.lastExtra = nil, nil end
local function Rows(id) Fresh() return ns:GetEntries(P[id]) end
local function Names(rows)
	local t = {}
	for _, e in ipairs(rows) do if e.name and not e.noActivate and e.kind then t[#t + 1] = e.name end end
	return table.concat(t, ", ")
end
local function ByName(rows, name) for _, e in ipairs(rows) do if e.name == name then return e end end end

io.write("[legacy: challenges, points]\n")
do
	local rows = Rows("legacy")
	check(rows[1] and rows[1].name == "Legacy points: 20" and tostring(rows[1].detail):find("3 to spend", 1, true)
		and tostring(rows[1].detail):find("2 of 5 done", 1, true),
		"the points on top: the reward track's level, the tree's unspent, challenges done: " .. tostring(rows[1] and rows[1].name) .. " / " .. tostring(rows[1] and rows[1].detail))
	local mage, n = nil, 0
	for _, e in ipairs(rows) do if e.name == "Novice Mage" then mage = e n = n + 1 end end
	check(n == 1 and mage.key == 63978 and mage.isDone == true, "a challenge under two ids: one row, the one the game lists: " .. n .. " " .. tostring(mage and mage.key))
	local exp = ByName(rows, "Experienced Mage")
	check(exp and exp.isDone == false and tostring(exp.detail) == "Mage" and exp.classFile == "MAGE"
		and ByName(rows, "Journeyman Blacksmith").detail == "Blacksmithing", "its group is the category's name: " .. tostring(exp and exp.detail))
	check(tostring(ByName(rows, "Explorer").detail):find("16 pts", 1, true), "16 points: said")
	check(#rows == 6, "only the achievements the game has: " .. #rows)
	check(exp.secure == LG.SECURE and LG.SECURE.binding == "TOGGLEACHIEVEMENT" and exp.isOpen(exp) == false and exp.getLink
		and exp.secondary, "Enter: the achievement key (the Legacy window on Challenges); Shift+Enter: its link")
	_G.LegacySystemFrame = { IsShown = function() return true end, currentPage = 2 }
	check(exp.isOpen(exp) == true, "Challenges already shown: nothing pressed")
	_G.LegacySystemFrame = was.frame
	-- (1.3.12, review) on Forever no achievement key: the achievement button, else the Legacy window's own
	local S = ns.Secure
	local function Got(spec) local r = S.Resolve(spec, exp) return r and (r.macro or r.binding) end
	check(Got(LG.SECURE) == "TOGGLEACHIEVEMENT" or Got(LG.SECURE) == nil, "elsewhere: the achievement key")
	local tl, route = rawget(_G, "ToggleLegacySystemUI"), ns.db.legacyRoute
	_G.ToggleLegacySystemUI = function() end
	check(Got(LG.SECURE) == "/click AchievementMicroButton", "on Forever: the achievement button pressed: " .. tostring(Got(LG.SECURE)))
	ns.db.legacyRoute = false
	check(Got(LG.SECURE) == "/click LegacyMicroButton", "that button seen not to open Challenges: the Legacy button")
	ns.db.legacyRoute = route
	local ach = ns.providers.achievements
	if ach then
		local spec
		for _, e in ipairs(ns:GetEntries(ach) or {}) do if e.secure then spec = e.secure break end end
		check(spec == nil or Got(spec) == "/click AchievementMicroButton", "an achievement row on Forever: the button too: " .. tostring(spec and Got(spec)))
	end
	_G.ToggleLegacySystemUI = tl
	-- earned only by another character: not done, as the window shows it
	ACH[684][4] = false
	local alt = ByName(Rows("legacy"), "Conqueror of the Lair")
	check(alt and alt.isDone == false, "a challenge another character earned: not done (the window's wasEarnedByMe)")
	ACH[684][4] = nil
	-- the rewards read the challenges only when neither the track nor the currency says
	local asked, gi = 0, _G.GetAchievementInfo
	_G.GetAchievementInfo = function(...) asked = asked + 1 return gi(...) end
	Rows("legacyreward")
	_G.GetAchievementInfo = gi
	check(asked == 0, "@legacyreward with the reward track: no challenge read: " .. asked)
	local SL = ns.Filters.APPLIES.sort.list
	local has = {}
	for _, x in ipairs(SL) do has[x] = true end
	check(has.legacy and has.legacyreward and has.legacyperk and has.pvprank, "sort:list applies to the four lists")
	Rows("legacy")
	check(Names(UI:Search("@legacy is:todo sort:list")) == "Experienced Mage, Journeyman Blacksmith, Explorer",
		"@legacy is:todo: " .. Names(UI:Search("@legacy is:todo sort:list")))
	check(Names(UI:Search("@legacy is:done sort:list")) == "Novice Mage, Conqueror of the Lair", "@legacy is:done: " .. Names(UI:Search("@legacy is:done sort:list")))
	check(Names(UI:Search("@legacy cat:mage sort:list")) == "Novice Mage, Experienced Mage", "cat:mage: " .. Names(UI:Search("@legacy cat:mage sort:list")))
	check(Names(UI:Search("@legacy cat:tradeskills")) == "Journeyman Blacksmith" and Names(UI:Search("@legacy cat:blacksmith")) == "Journeyman Blacksmith",
		"cat: a parent's name, a start: " .. Names(UI:Search("@legacy cat:tradeskills")))
	check(LG.GroupHas("player vs. player", "pvp") and not LG.GroupHas("raids", "pvp"), "cat:pvp: Player vs. Player by its initials")
	-- no reward track, no currency: the points of the challenges done
	local mf = _G.C_MajorFactions
	_G.C_MajorFactions = nil
	rows = Rows("legacy")
	check(rows[1].name == "Legacy points: 2", "no track or currency: the challenges done count: " .. tostring(rows[1].name))
	_G.C_MajorFactions = mf
end

io.write("[legacy: rewards, the innkeeper]\n")
do
	local rows = Rows("legacyreward")
	check(Names(rows) == "Replica Ironforge Air Rifle, Spectral Bear Cub, Spectral Bear Tabard",
		"the game's names, else the item's; one with no name left out: " .. Names(rows))
	do -- (1.15.2, the player's self-test: @legacyreward 0 rows, @pvprank your rank alone)
		local mf, item, req = _G.C_MajorFactions, C_Item.GetItemNameByID, C_Item.RequestLoadItemDataByID
		-- the game's rewards under ids Terminal doesn't know: still its rewards, the game's own words
		_G.C_MajorFactions = setmetatable({ GetRenownRewardsForLevel = function(f, lvl)
			if f == 2802 and lvl == 15 then return { { renownRewardID = 99001, name = "Rifle by another id", itemID = 276236 } } end
			if f == 2800 and lvl == 4 then return { { renownRewardID = 99002, description = "Necklace" }, { description = "No id at all" } } end
			return {}
		end }, { __index = mf })
		local got = Names(Rows("legacyreward"))
		check(got == "Rifle by another id, Spectral Bear Tabard", "a reward under another id: listed as the game says it: " .. got)
		got = Names(Rows("pvprank"))
		check(got == "Rank 11, Necklace, No id at all", "the PvP ranks' too: " .. got)
		check(Rows("pvprank")[2].pvpRank == 4 and Rows("pvprank")[2].key ~= Rows("pvprank")[3].key, "at its rank, each its own row")
		-- the game gives nothing yet and the items' names aren't in: asked for, and listed once they are
		_G.C_MajorFactions = setmetatable({ GetRenownRewardsForLevel = function() return {} end }, { __index = mf })
		local names, asked = {}, {}
		-- (whatever earlier reads asked for forgotten: an item is asked for twice at most)
		wipe(LG.names.asked) wipe(LG.names.ids) LG.names.count = 0
		C_Item.GetItemNameByID = function(id) return names[id] end
		C_Item.RequestLoadItemDataByID = function(id) asked[#asked + 1] = id end
		check(#Rows("legacyreward") == 0 and #asked == 4 and LG.names.count == 4, "no names yet: the four items asked for: " .. #asked)
		for _, id in ipairs({ 276236, 277714, 277717, 277718 }) do names[id] = "Item " .. id T.Fire("GET_ITEM_INFO_RECEIVED", id, true) end
		local list = ns:GetEntries(P.legacyreward)
		check(Names(list) == "Item 276236, Item 277714, Item 277717, Item 277718" and LG.names.count == 0, "their names in: the list made again: " .. Names(list))
		-- the PvP ranks' own list is made again for its names (review 1.15.18)
		wipe(LG.pvpNames.asked) wipe(LG.pvpNames.ids) LG.pvpNames.count = 0
		for k in pairs(names) do names[k] = nil end
		for k in pairs(asked) do asked[k] = nil end
		_G.C_MajorFactions = setmetatable({ GetRenownRewardsForLevel = function(f, lvl) return f == 2800 and lvl == 4 and { { renownRewardID = 99003, itemID = 276236 } } or {} end }, { __index = mf })
		local n = #Rows("pvprank")
		check(LG.pvpNames.count > 0, "a PvP reward's name awaited")
		for i = #asked, 1, -1 do local id = asked[i] names[id] = "Item " .. id T.Fire("GET_ITEM_INFO_RECEIVED", id, true) end
		check(#ns:GetEntries(P.pvprank) > n, "its name in: listed: " .. #ns:GetEntries(P.pvprank))
		_G.C_MajorFactions, C_Item.GetItemNameByID, C_Item.RequestLoadItemDataByID = mf, item, req
		-- .selftest says what the game gave and what of it is listed; an empty list fails
		local c
		for _, x in ipairs(ns.SelfTest.CHECKS) do if x.name == "Legacy: the reward tracks" then c = x end end
		Fresh()
		local r = ns.SelfTest.Run(c)
		check(r.ok == true and r.said:find("Legacy: 4 levels, 2 rewards given (renownRewardID, name, description), 3 listed", 1, true) and r.said:find("PvP: 14 levels", 1, true),
			".selftest: " .. r.said)
		_G.C_MajorFactions = setmetatable({ GetRenownRewardsForLevel = function() return {} end }, { __index = mf })
		Fresh()
		r = ns.SelfTest.Run(c)
		check(r.ok == false and r.said:find("PvP: 14 levels, 0 rewards given, 0 listed", 1, true), "nothing given: a failure, said: " .. r.said)
		_G.C_MajorFactions = mf
		rows = Rows("legacyreward")
	end
	local rifle, cub = rows[1], rows[2]
	check(rifle.isDone == true and tostring(rifle.detail):find("15 pts", 1, true) and tostring(rifle.detail):find("(reached)", 1, true)
		and tostring(rifle.detail):find("Innkeeper Wiley, Ratchet", 1, true), "15 points, you have 20: " .. tostring(rifle.detail))
	check(cub.isDone == false and tostring(cub.detail):find("need 5", 1, true) and cub.icon == 294471, "25 points: 5 more: " .. tostring(cub.detail))
	rifle.activate(rifle)
	check(pinned and pinned.npcID == 6791 and pinned.name == "Innkeeper Wiley", "Enter: a waypoint to him (Questie's NPC)")
	ns.Integrations.NpcIdNamed = function() return nil end
	printed = {}
	LG.ToClaimer()
	check(printed[1] and printed[1]:find("Innkeeper Wiley", 1, true), "Questie doesn't know him: said: " .. tostring(printed[1]))
	-- (1.4.3) a client in another language: QuestieDB's names are translated, so the names text has no "innkeeper wiley".
	-- He's found by QuestieDB's untranslated name, read once, and named in the client's language
	local I, QD = ns.Integrations, ns.QuestieData
	local wasDB, wasEnglish, wasRow = QD.DB, I.NAMES_ENGLISH, I.NpcRow
	local raws = 0
	local db = { RawNPCSingle = function(id, field) raws = raws + 1 return field == "name" and ({ [6790] = "Innkeeper Other", [6791] = "Innkeeper Wiley" })[id] or nil end,
		NpcIds = function() return { 100, 6790, 6791, 9000 } end }
	QD.DB = function() return db end
	I.NpcRow = function(id) return id == 6791 and { name = "Gastwirt Wiley" } or nil end
	I.NAMES_ENGLISH = true
	pinned, printed = nil, {}
	LG.ToClaimer()
	check(pinned == nil and printed[1] ~= nil and raws == 0, "an English client asks only its names text (nothing read from QuestieDB): " .. raws)
	I.NAMES_ENGLISH = false
	pinned, printed, raws = nil, {}, 0
	LG.ToClaimer()
	check(pinned and pinned.npcID == 6791 and pinned.name == "Gastwirt Wiley" and raws == 4,
		"another language: found by his English name in QuestieDB's untranslated data (every NPC's read once), named in the client's: "
			.. tostring(pinned and pinned.npcID) .. " / " .. tostring(pinned and pinned.name) .. " / " .. raws)
	check(LG.ClaimText() == "Gastwirt Wiley, Ratchet" and raws == 4, "asked again: the answer kept, QuestieDB not read again: " .. LG.ClaimText() .. " / " .. raws)
	-- (review) the English names are read once for every name asked: another, or someone it doesn't have, reads none again
	-- (each name asked read them all again until found: ~11.7k reads a name)
	check(I.NpcIdNamedEnglish("Innkeeper Other") == 6790 and I.NpcIdNamedEnglish("Nobody At All") == nil and raws == 4,
		"another name, someone QuestieDB doesn't have: from the names read once: " .. raws)
	-- the idle warm-up reads them ahead, a slice a frame; asked meanwhile, only what's left is read
	do
		local clock, bg, ids, ms, most = _G.debugprofilestop, ns.background, {}, 0, 0
		for i = 1, 40 do ids[i] = i end
		local big = { NpcIds = function() return ids end, RawNPCSingle = function(id) raws = raws + 1 return "Npc " .. id end }
		_G.debugprofilestop = function() ms = ms + 3 return ms end
		QD.DB, raws = function() return big end, 0
		for _, fn in ipairs(ns.afterWarm.questie or {}) do if fn == I.WarmEnglishNames then most = 1 end end
		I.WarmEnglishNames()
		local first = raws
		T.Flush()
		check(most == 1 and first > 0 and first < 10 and raws > first and raws < 40, "the English names read ahead, a slice a frame: " .. first .. " / " .. raws)
		check(I.NpcIdNamedEnglish("Npc 40") == 40 and raws == 40, "asked meanwhile: what's left read at once, none twice: " .. raws)
		T.FlushAll()
		check(I.NpcIdNamedEnglish("Npc 4") == 4 and I.NpcIdNamedEnglish("Npc") == nil and raws == 40, "and kept: " .. raws)
		I.NAMES_ENGLISH = true
		QD.DB = function() return { NpcIds = function() error("read") end, RawNPCSingle = function() end } end
		check(pcall(I.WarmEnglishNames), "an English client reads none")
		I.NAMES_ENGLISH = false
		QD.DB, _G.debugprofilestop, ns.background = function() return db end, clock, bg
	end
	db.RawNPCSingle = nil
	check(I.NpcIdNamedEnglish("Somebody Else") == nil, "a QuestieDB that can't give untranslated names: nil, no error")
	QD.DB, I.NAMES_ENGLISH, I.NpcRow = wasDB, wasEnglish, wasRow
	ns.Integrations.NpcIdNamed = was.npcId
end

io.write("[legacy: the tree's perks]\n")
do
	local rows = Rows("legacyperk")
	local herb, swift = ByName(rows, "Herbal Insight"), ByName(rows, "Swift Learner")
	local path = ByName(rows, "Pathfinder")
	check(path and path.rank == 1 and tostring(rawget(path, "_ltext") or path.text):find("run quicker", 1, true),
		"a tree with its own config: its perks read with it, the text without colour codes (1.3.12): " .. Names(rows))
	check(#rows == 3 and herb and herb.rank == 2 and herb.maxRank == 3 and tostring(herb.detail):find("2/3", 1, true) and herb.tip == "Find more herbs."
		and swift and swift.isDone == false and swift.tip == "Learn faster.", "ranks taken of the most, what each does: " .. Names(rows))
	local tr = _G.C_Traits
	_G.C_Traits = { GetConfigIDByTreeID = function() return nil end }
	traced = {}
	rows = Rows("legacyperk")
	check(#rows == 0 and traced[1] and traced[1]:find("legacy: no perks read: no config", 1, true), "nothing from the game: no rows, a trace line: " .. tostring(traced[1]))
	_G.C_Traits = tr
end

io.write("[legacy: pvp ranks]\n")
do
	local rows = Rows("pvprank")
	check(rows[1] and rows[1].name:find("Rank 11", 1, true) and rows[1].detail == "Rank Points 1200/3000", "your rank and Rank Points first: "
		.. tostring(rows[1] and rows[1].name) .. " / " .. tostring(rows[1] and rows[1].detail))
	check(Names(rows) == "Rank 11, Faction Tabard, Black War Mounts, Elite Leg Upgrade, Elite Shoulder Upgrade",
		"the game's names; your side's of a pair; none named: left out: " .. Names(rows))
	local tabard, leg = ByName(rows, "Faction Tabard"), ByName(rows, "Elite Leg Upgrade")
	check(tabard.isDone == true and tostring(tabard.detail):find("(reached)", 1, true) and leg.isDone == false, "(reached) up to your rank")
	check(Names(UI:Search("@pvprank rank:12")) == "Elite Leg Upgrade, Elite Shoulder Upgrade", "rank:12: " .. Names(UI:Search("@pvprank rank:12")))
	check(not leg.level and Names(UI:Search("@pvprank lvl:12")) == "", "a rank isn't a level")
end

io.write("[legacy: questions]\n")
do
	local Q = ns.Questions
	local function Top(line) local c = Q.Ranked(line)[1] return c and c.a.id end
	ns.db.easyMode = true; UI:EasyChanged()
	Fresh()
	local want = { ["legacy points"] = "LegacyPoints", ["which legacy points am i missing"] = "LegacyPoints",
		["what gives legacy points for mage"] = "LegacyPoints", ["legacy rewards"] = "LegacyRewards", ["legacy perks"] = "LegacyPerks",
		["my perks"] = "LegacyPerks", ["my pvp rank"] = "PvpRank", ["rank points"] = "PvpRank", ["what does pvp rank 11 unlock"] = "PvpRank" }
	for line, id in pairs(want) do check(Top(line) == id, ("\"%s\": %s's: %s"):format(line, id, tostring(Top(line)))) end
	local MINE = { LegacyPoints = true, LegacyRewards = true, LegacyPerks = true, PvpRank = true }
	local function Taken(line) for _, c in ipairs(Q.Ranked(line)) do if MINE[c.a.id] then return c.a.id end end end
	check(not Taken("legacy tree") and not Taken("legacy") and not Taken("the challenge") and not Taken("rank 3 fireball") and not Taken("pvp rank 20"),
		"\"legacy tree\" (the window's row), \"legacy\", \"the challenge\", \"rank 3 fireball\", \"pvp rank 20\": not these questions")
	local adv = {
		["legacy points"] = "@legacy sort:list ", ["which legacy points am i missing"] = "@legacy is:todo sort:list ",
		["what gives legacy points for mage"] = "@legacy is:todo cat:mage sort:list ", ["legacy challenges done"] = "@legacy is:done sort:list ", ["legacy challenges i havent done"] = "@legacy is:todo sort:list ",
		["blacksmithing legacy points"] = "@legacy cat:blacksmithing sort:list ", ["legacy rewards"] = "@legacyreward sort:list ",
		["legacy perks"] = "@legacyperk sort:list ", ["my pvp rank"] = "@pvprank sort:list ",
		["what does pvp rank 11 unlock"] = "@pvprank rank:11 sort:list " }
	for line, a in pairs(adv) do
		local got = ns.QueryToAdvanced(line)
		check(got == a, ("Alt+` \"%s\": %s"):format(line, tostring(got)))
	end
	local function Ask(line) Fresh() local rows, note = Q.Answer(line) return Names(rows), note end
	local got, note = Ask("legacy points")
	check(got:find("^Legacy points: 20, Novice Mage") and note == "Legacy points: 20  ·  2 of 5 done", "\"legacy points\": " .. got .. " / " .. tostring(note))
	got = Ask("which legacy points am i missing")
	check(got == "Experienced Mage, Journeyman Blacksmith, Explorer", "\"which legacy points am i missing\": " .. got)
	got = Ask("what gives legacy points for mage")
	check(got == "Experienced Mage", "\"what gives legacy points for mage\": " .. got)
	got = Ask("legacy rewards")
	check(got == "Replica Ironforge Air Rifle, Spectral Bear Cub, Spectral Bear Tabard", "\"legacy rewards\": " .. got)
	got = Ask("legacy perks")
	check(got == "Herbal Insight, Swift Learner, Pathfinder", "\"legacy perks\": " .. got)
	got, note = Ask("my pvp rank")
	check(got:find("^Rank 11") and tostring(note):find("Rank 11", 1, true), "\"my pvp rank\": " .. got .. " / " .. tostring(note))
	got = Ask("what does pvp rank 11 unlock")
	check(got == "Black War Mounts", "\"what does pvp rank 11 unlock\": " .. got)
	-- the Legacy window's row for that page on top (Panels.lua's); with nothing found, it stays
	local ge = ns.GetEntries
	local row = { name = "Legacy Rewards", tab = "LegacySystemFrame.LegacyRewardTrackTab", key = "lr" }
	ns.GetEntries = function(self, p) if p == P.panels then return { row } end return ge(self, p) end
	local lead = ns.LegacyRewards.Lead()
	local none = ns.LegacyRewards.None()
	ns.GetEntries = ge
	check(lead and lead[1] == row and none[1] == row and none[2] and none[2].noActivate, "the window's row first, and with nothing found")
	ns.db.easyMode = false; UI:EasyChanged()
end

_G.GetAchievementInfo, _G.GetCategoryNumAchievements, _G.GetCategoryInfo, _G.C_MajorFactions, _G.C_Traits = was.info, was.num, was.cat, was.mf, was.traits
C_CurrencyInfo.GetCurrencyInfo, C_Item.GetItemNameByID, C_Spell.GetSpellName, C_Spell.GetSpellDescription = was.cur, was.item, was.spell, was.desc
ns.Trace, ns.Integrations.NpcIdNamed, ns.Integrations.NpcRow, ns.Integrations.NpcPin, ns.Print, ns.Output = was.trace, was.npcId, was.npcRow, was.pin, was.print, was.output
_G.LegacySystemFrame = was.frame
ns.db.easyMode = was.easy; UI:EasyChanged()
Fresh()
worth[3] = 1
