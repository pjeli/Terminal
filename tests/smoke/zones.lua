-- Zones (level bands: Z.LEVELS, the fishing skills Z.FISHING): the three questions in plain words, their answers, lvl: on
-- zones and dungeons, and the map rows' level text.
local T = ...
local ns, UI, check = T.ns, T.UI, T.check
local Z, F = ns.Zones, ns.Filters

-- questions, and searches that only look like them
do
	local function Q(text) return (Z.Question(text)) end
	check(Q("where should i level") == "level" and Q("Where should I quest?") == "level"
		and Q("what quests should i do") == "level", "zones: 'where should i level' is a question")
	check(Q("what dungeon should i do") == "dungeon" and Q("which instance") == "dungeon", "zones: dungeon questions")
	check(Q("what raid should i do") == "raid", "zones: raid question")
	check(Q("where should i fish") == "fish" and Q("where can i fish") == "fish" and Q("fishing zones") == "fish",
		"zones: fishing questions")
	local _, lv = Z.Question("zones for level 35")
	check(Z.Question("zones for level 35") == "level" and lv == 35, "zones: a level said in the question")
	local k2, l2 = Z.Question("dungeon for 25")
	check(k2 == "dungeon" and l2 == 25, "zones: 'dungeon for 25'")
	check(not Q("dungeon") and not Q("fishing") and not Q("where is hogger") and not Q("where do i turn in hogger quest")
		and not Q("fishing trainer") and not Q("best sword")
		and not Q("@dungeon lvl:25") and not Q(".help where should i level") and not Q("nearest dungeon"),
		"zones: searches that look like questions stay searches")
end

-- answers
do
	local save = { lvl = UnitLevel, gp = _G.GetProfessions, gpi = _G.GetProfessionInfo }
	UnitLevel = function() return 23 end
	local rows, note = Z.Answer("level")
	check(note == "Zones for level 23" and #rows > 0, "zones: level answer says the level")
	local first = rows[1]
	check(first and first.kind == "maps" and first.mapID and Z.Of(first.mapID).min <= 23 and Z.Of(first.mapID).max >= 23,
		"zones: the first zone is in range for you")
	local okAll = true
	for _, r in ipairs(rows) do
		local z = Z.Of(r.mapID)
		if not (z.min - 2 <= 23 and 23 <= z.max + 2) then okAll = false end
	end
	check(okAll, "zones: only zones near your level")
	check(rows[1]._score > rows[#rows]._score and first.detail:find("Lv ", 1, true), "zones: ranked, level in the detail")
	local said = Z.Answer("level", 55)
	check(#said > 0 and Z.Of(said[1].mapID).max >= 55, "zones: a said level is used instead of yours")

	-- fishing: skill 130 = zones up to 130 first (the most demanding first), then the next tier(s)
	_G.GetProfessions = function() return nil, nil, nil, 4 end
	_G.GetProfessionInfo = function(i) if i == 4 then return "Fishing", nil, 130, 300, 0, 0, 356 end end
	local fish, fnote = Z.Answer("fish")
	check(fnote == "Your fishing: 130" and #fish > 0 and Z.Of(fish[1].mapID).fish == 130, "zones: best fishing first")
	local sawNeed = false
	for _, r in ipairs(fish) do
		if Z.Of(r.mapID).fish > 130 then sawNeed = r.detail:find("needs", 1, true) ~= nil end
	end
	check(sawNeed, "zones: the next fishing zones say what they need")
	_G.GetProfessions = function() return end
	local _, none = Z.Answer("fish")
	check(none:find("haven't learned", 1, true), "zones: no Fishing learned")

	-- dungeons: the entrance rows whose range fits
	if ns.providers.dungeon then
		local d, dn = Z.Answer("dungeon", 25)
		local fits = #d > 0
		for _, r in ipairs(d) do if not (r.minLevel - 3 <= 25 and 25 <= r.level + 1) then fits = false end end
		check(dn == "Dungeons for level 25" and fits, "zones: dungeons for a level")
		local names = {}
		local dup = false
		for _, r in ipairs(d) do if names[r.name] then dup = true end names[r.name] = true end
		check(not dup, "zones: one row per dungeon")
	end

	-- (1.16.4) one zone's fishing: the skill it needs beside yours, then the fish OneForAll knows are caught there; the
	-- zone by its name, a part of it after "in" or "for", its shorthand, or where you are
	do
		local function Zone(text) local k, z = Z.Question(text) return k == "fishzone" and z.name or nil end
		for text, want in pairs({ ["fishing skill for feralas"] = "Feralas", ["what can i fish in tanaris"] = "Tanaris",
			["feralas fishing"] = "Feralas", ["Fishing level for the barrens?"] = "The Barrens", ["fishing in barrens"] = "The Barrens",
			["how much fishing do i need for un'goro crater"] = "Un'Goro Crater", ["where can i fish in stv"] = "Stranglethorn Vale",
			["fishing in stranglethorn"] = "Stranglethorn Vale", ["what can i catch in azshara"] = "Azshara", ["feralas fish"] = "Feralas" }) do
			check(Zone(text) == want, "zones: " .. text .. ": " .. tostring(Zone(text)))
		end
		for _, text in ipairs({ "swamp fish", "fishing trainer in feralas", "fishing quests in feralas", "feralas", "fish feast",
			"fishing skill", "quests in feralas" }) do
			check(Zone(text) == nil, "zones: " .. text .. ": not a zone's fishing")
		end
		local cm, here = rawget(_G, "C_Map"), 1444
		_G.C_Map = setmetatable({ GetBestMapForUnit = function() return here end }, { __index = cm or {} })
		check(Zone("what can i fish here") == "Feralas", "zones: here: the zone you're in: " .. tostring(Zone("what can i fish here")))
		here = nil
		check(Zone("fishing here") == nil, "zones: here, not known: a search")
		_G.C_Map = cm

		_G.GetProfessions = function() return nil, nil, nil, 4 end
		_G.GetProfessionInfo = function(i) if i == 4 then return "Fishing", nil, 230, 300, 0, 0, 356 end end
		local RS = ns.OneForAll.Reagents
		local data, names = RS.Data, C_Item.GetItemNameByID
		RS.Data = function() return { raw = { [13422] = { f = "Tanaris, Azshara" }, [13759] = { f = "Moonglade" }, [13756] = { f = "Feralas" } }, n = 3 } end
		C_Item.GetItemNameByID = function(id) return ({ [13422] = "Stonescale Eel", [13759] = "Raw Nightfin Snapper", [13756] = "Raw Summer Bass" })[id] or names(id) end
		local fr, fn = Z.Answer(Z.Question("fishing skill for feralas"))
		check(#fr == 2 and fr[1].mapID == 1444 and fr[1].detail:find("Fishing 205 (330 in places)", 1, true)
			and fr[1].detail:find("deeper spots need 330", 1, true) and fr[2].itemID == 13756 and fn == "Your fishing: 230",
			"zones: Feralas's skill, then its fish: " .. tostring(fr[1] and fr[1].detail) .. " / " .. #fr)
		local tr = Z.Answer(Z.Question("what can i fish in tanaris"))
		check(#tr == 2 and tr[1].detail:find("yours is enough", 1, true) and tr[2].itemID == 13422, "zones: Tanaris: yours is enough, the eel")
		RS.Data, C_Item.GetItemNameByID = data, names
		local top = ns.Questions.Ranked("what can i fish in tanaris")[1]
		check(top and top.a.id == "Zones", "zones: asked before the chains: " .. tostring(top and top.a.id))
		-- a fish by name: where it's caught, the chain's
		check(ns.Pipes.Canonical("where to fish stonescale eel") == "stonescale eel > sources"
			and ns.Pipes.Canonical("where do i catch stonescale eel") == "stonescale eel > sources"
			and ns.Pipes.Canonical("where should i fish") == nil and ns.Pipes.Canonical("where can i fish") == nil,
			"where to fish <a fish>: its sources")
		_G.GetProfessions = function() return end
	end

	-- through the search: the answer, and its footer note
	local res = UI:SearchText("where should i level")
	check(#res > 0 and res[1].kind == "maps" and UI.answerNote == "Zones for level 23", "zones: the search answers it")
	-- a level said in the question, through the search (before 0.43.15 the search dropped it: `a and f()` keeps one value)
	UI:SearchText("zones for level 35")
	check(UI.answerNote == "Zones for level 35", "the search answers for the level said: " .. tostring(UI.answerNote))
	UI:SearchText("hearthstone")
	check(UI.answerNote == nil, "zones: a plain search drops the note")
	UnitLevel, _G.GetProfessions, _G.GetProfessionInfo = save.lvl, save.gp, save.gpi
end

-- lvl: on zones and dungeons, and the level text
do
	local ashen = { kind = "maps", mapID = 1440, name = "Ashenvale" }
	check(F.Parse("lvl:25")(ashen) and not F.Parse("lvl:40")(ashen), "zones: lvl: on a zone row")
	local city = { kind = "maps", mapID = 1453, name = "Stormwind City" }
	check(not F.Parse("lvl:25")(city), "zones: a city has no level")
	local dun = { kind = "dungeon", minLevel = 22, level = 30, name = "Blackfathom Deeps" }
	check(F.Parse("lvl:24")(dun) and not F.Parse("lvl:35")(dun), "zones: lvl: on a dungeon's range")
	check(Z.LevelText(Z.Of(1440)) == "Lv 18-30" and Z.LevelText(Z.Of(2482)) == "Lv 60" and Z.LevelText(Z.Of(1453)) == nil,
		"zones: level text")
end

-- "fishing spots" asks the same; the questions have Advanced forms (Alt+`), with fish: on zones (0.43.18)
do
	local E, F = ns.Easy, ns.Filters
	check(Z.Question("fishing spots") == "fish" and Z.Question("fishing pools") == "fish" and Z.Question("leveling spots") == "level",
		"fishing spots / pools, leveling spots: questions")
	check(Z.Question("spots") == nil and Z.Question("fishing") == nil, "a lone word stays a search")
	check(Z.Question("dungeon locations") == nil and Z.Question("raid places") == nil and Z.Question("quest areas") == nil
		and Z.Question("instance locations") == nil, "place words ask only about fishing and levelling (0.43.27)")
	local saveLvl, saveGP, saveGPI = UnitLevel, _G.GetProfessions, _G.GetProfessionInfo
	UnitLevel = function() return 23 end
	-- (0.55.7: as said: ranked by how well each fits, which "@map lvl:23" didn't do; and answered in Advanced mode too)
	check(E.ToAdvanced("where should i fish") == "where should i fish " and E.ToAdvanced("where should i level") == "where should i level "
		and E.ToAdvanced("dungeon for 30") == "dungeon for 30 ", "zone questions as said: " .. E.ToAdvanced("where should i level"))
	for _, q in ipairs({ "where should i level", "what dungeon should i do", "dungeon for 30" }) do check(T.SameAsAdvanced(q)) end
	check(E.ToAdvanced("mats for thorium belt") == "thorium belt > mats " and E.ToAdvanced("what killed me") == "@combatlog is:mine is:death sort:list ",
		"chains and combat questions: their Advanced forms")
	-- fish: on zone rows
	_G.GetProfessions = function() return nil, nil, nil, 4 end
	_G.GetProfessionInfo = function(i) if i == 4 then return "Fishing", nil, 130, 300, 0, 0, 356 end end
	local stv, azs, elw, sw = { kind = "maps", mapID = 1434 }, { kind = "maps", mapID = 1447 }, { kind = "maps", mapID = 1429 }, { kind = "maps", mapID = 1453 }
	local mine = F.Parse("fish:mine")
	check(mine(stv) and mine(elw) and mine(sw) and not mine(azs), "fish:mine: the zones your skill (130) is enough for")
	check(F.Parse("fish:205")(azs) and not F.Parse("fish:100")(stv), "fish:<skill>: what that skill is enough for")
	check(F.Parse("fish:200-400")(azs) and not F.Parse("fish:200-400")(stv), "fish:<range>: zones needing that much")
	check(not mine({ kind = "npc", key = 1 }), "fish: only judges zones")
	UnitLevel, _G.GetProfessions, _G.GetProfessionInfo = saveLvl, saveGP, saveGPI
end

-- (review, 0.57.7) the quest counts are kept until Questie's list or your quest log is made again, not every time some
-- other list is
io.write("[zones: quest counts kept until the quests change]\n")
do
	local ns, check = T.ns, T.check
	local Z = ns.Zones
	local save = { questie = ns.providers.questie, quests = ns.providers.quests, done = C_QuestLog.IsQuestFlaggedCompleted }
	local reads = 0
	local list = { { key = 1, level = 10, zone = "Elwynn Forest" }, { key = 2, level = 11, zone = "Elwynn Forest" } }
	ns.providers.questie = { id = "questie", collect = function() return list end, _entries = list }
	ns.providers.quests = { id = "quests", _entries = {} }
	C_QuestLog.IsQuestFlaggedCompleted = function() reads = reads + 1 return false end
	local getWas = ns.GetEntries
	ns.GetEntries = function(self, p) if p == ns.providers.questie then return list end return getWas(self, p) end
	local c = Z.QuestCounts(10)
	check(c and c["Elwynn Forest"] == 2 and reads == 2, "counted: " .. tostring(c and c["Elwynn Forest"]))
	ns.entriesGen = (ns.entriesGen or 0) + 1 -- (another list made again)
	Z.QuestCounts(10)
	check(reads == 2, "another list made again: the counts kept, not read again: " .. reads)
	ns.providers.quests._entries = {} -- (your quest log made again: a quest turned in)
	Z.QuestCounts(10)
	check(reads == 4, "your quest log made again: counted again")
	ns.GetEntries = getWas
	ns.providers.questie, ns.providers.quests, C_QuestLog.IsQuestFlaggedCompleted = save.questie, save.quests, save.done
end

-- (0.67.1) the zones' records: the level ranges (Z.LEVELS) with the fishing skills (Z.FISHING, generated) beside them
do
	local stv, hb = Z.Of(1434), Z.Of(1424)
	check(stv and stv.min == 30 and stv.max == 45 and stv.fish == 130 and stv.fishHigh == 205,
		"zones: Stranglethorn's levels, its fishing and the higher skill in places")
	check(hb and hb.min == 20 and hb.max == 35 and hb.fish == 55 and hb.fishHigh == nil, "zones: Hillsbrad's")
	check(Z.Of(1453).min == nil and Z.Of(1453).fish == 1, "zones: a city has no level range, only fishing")
	check(Z.Of(2548) and Z.Of(2548).min == 35 and Z.Of(2548).fish == nil, "zones: WoW Forever's own: levels, no fishing known")
	check(Z.Of(2652) == nil, "zones: Shen'dralas not listed until it has a published range")
	local n = 0
	for ui in pairs(Z.FISHING) do
		n = n + 1
		if not Z.Of(ui) then check(false, "zones: fishing for a zone Z.LEVELS doesn't list: " .. ui) end
	end
	check(n == 43 and #Z.LIST == #Z.LEVELS, "zones: every fishing skill is one of the listed zones' (" .. n .. ")")
end
