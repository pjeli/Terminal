-- A quest's whole chain from any step (1.11.2, the player: "provide users a list of the quest chain from any step in the
-- chain", after looking at the QuestChain addon; Search/Questions/QuestAccess.lua's QA.Whole and QA.ChainRows): the
-- quests before it, it, the ones after, each where you stand, the first step's breadcrumbs, "one or the other", how far
-- you are; "my quest chains". A mocked LibQuestieDB, as questaccess.lua does.
local T = ...
local RestoreLists = T.KeepLists()
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local I, QD, QR, QA, L = ns.Integrations, ns.QuestieData, ns.QuestRewards, ns.QuestAccess, ns.L

local function drop(id)
	ns.providers[id] = nil
	for i = #ns.providerOrder, 1, -1 do if ns.providerOrder[i] == id then table.remove(ns.providerOrder, i) end end
	ns:AliasesChanged()
end
local function Entity(rows)
	local ids = {}
	for id in pairs(rows) do ids[#ids + 1] = id end
	table.sort(ids)
	return { Get = function(id, field) return rows[id] and rows[id][field] end, GetAllIds = function() return ids end }
end
local function Fresh()
	I.npc.on, I.npc.list, I.npc.names, I.npc.busy = false, nil, nil, false
	I.qdb.list, I.qdb.names, I.qdb.busy = nil, nil, false
	drop("npc"); drop("questie")
	QD.ResetForTests()
	ns.Filters.ClearCache()
	QR.Forget(); QR.ForgetRequires(); QR.ForgetFaction()
	QA.Forget()
	ns.Pipes.ClearSteps()
end
local function Names(rows)
	local t = {}
	for i, e in ipairs(rows) do t[i] = tostring(e.name) end
	return table.concat(t, " | ")
end
local SEP = ns.DETAIL_SEP

io.write("[quest chain: the whole chain from any step]\n")
do
	local Q = C_QuestLog
	local F = ns.Filters
	local save = { Q = _G.Questie, L = _G.QuestieLoader, Lib = _G.LibQuestieDB, race = _G.UnitRace, class = _G.UnitClass,
		level = _G.UnitLevel, done = Q.IsQuestFlaggedCompleted, log = Q.GetLogIndexForQuestID, easy = ns.db.easyMode,
		quests = ns.providers.quests, fit = F.GearFit, gain = F.GainOf, index = QR.Index, rewardsOf = QR.RewardsOf }
	_G.Questie, _G.QuestieLoader = nil, nil
	_G.UnitRace = function() return "Human", "Human", 1 end
	_G.UnitClass = function() return "Warrior", "WARRIOR", 1 end
	_G.UnitLevel = function() return 8 end
	local done, inLog = { [11] = true }, { [12] = 3 }
	Q.IsQuestFlaggedCompleted = function(id) return done[id] == true end
	Q.GetLogIndexForQuestID = function(id) return inLog[id] end
	local Z = 12
	_G.LibQuestieDB = {
		Quest = Entity({
			[10] = { name = "Report to the Abbey", questLevel = 5, zoneOrSort = Z, breadcrumbForQuestId = 11 },
			[11] = { name = "Wolves at the Gate", questLevel = 5, zoneOrSort = Z, breadcrumbs = { 10 } },
			[12] = { name = "Kobold Mines", questLevel = 6, zoneOrSort = Z, preQuestSingle = { 11 } },
			[13] = { name = "The Fargodeep Mine", questLevel = 7, zoneOrSort = Z, preQuestSingle = { 12 } },
			[14] = { name = "Choose Steel", questLevel = 8, zoneOrSort = Z, preQuestSingle = { 13 }, exclusiveTo = { 15 } },
			[15] = { name = "Choose Fire", questLevel = 8, zoneOrSort = Z, preQuestSingle = { 13 }, exclusiveTo = { 14 } },
			[16] = { name = "The Final Battle", questLevel = 20, requiredLevel = 20, zoneOrSort = Z, preQuestSingle = { 14, 15 } },
			[17] = { name = "The Horde's Way", questLevel = 8, zoneOrSort = Z, preQuestSingle = { 13 }, requiredRaces = 2 + 16 + 32 + 128 },
			[20] = { name = "Lonely Quest", questLevel = 6, zoneOrSort = Z },
		}),
		Npc = Entity({ [240] = { name = "Marshal Dughan", spawns = { [12] = { { 42.1, 65.9 } } }, npcFlags = 2 } }),
		Item = Entity({ [9004] = { name = "Linen Cloth", vendors = { 240 } } }),
		flavor = { name = "Forever", rules = "Classic" },
		Enum = { byExpansion = { Classic = { npcFlags = { QUEST_GIVER = 2, VENDOR = 4, TRAINER = 16 } } } },
	}
	local ok, err = pcall(function()
		Fresh()
		I.Setup(); FlushAll()
		ns.db.easyMode = false
		check(#ns:GetEntries(ns.providers.questie) == 9, "[chain] the quests indexed")

		-- from a middle step: the steps before it, it, the ones after; the other side's quest left out; "pick one of two"
		-- side by side, the quest after both last
		local res = UI:Search("@questie kobold mines > chain")
		check(Names(res) == "Wolves at the Gate | Kobold Mines | The Fargodeep Mine | Choose Steel | Choose Fire | The Final Battle | "
			.. L["%d of %d done"]:format(1, 6) .. SEP .. L["%d in your log"]:format(1), "[chain] from step 2, in order: " .. Names(res))
		local by = {}
		for _, r in ipairs(res) do by[tostring(r.name)] = tostring(r.detail) end
		check(by["Wolves at the Gate"]:find("^" .. L["step %d of %d"]:format(1, 6)) and by["Wolves at the Gate"]:find(L["done"], 1, true),
			"[chain] step 1: done: " .. by["Wolves at the Gate"])
		check(by["Kobold Mines"]:find(L["the quest itself"], 1, true) and by["Kobold Mines"]:find(L["in log"], 1, true),
			"[chain] the quest asked: said, in your log: " .. by["Kobold Mines"])
		check(by["The Fargodeep Mine"]:find(L["Needs %s first"]:format("Kobold Mines"), 1, true),
			"[chain] the next: what it waits for: " .. by["The Fargodeep Mine"])
		check(by["Choose Steel"]:find(L["one or the other with %s"]:format("Choose Fire"), 1, true)
			and by["Choose Fire"]:find(L["one or the other with %s"]:format("Choose Steel"), 1, true), "[chain] one or the other: " .. by["Choose Steel"])
		check(by["The Final Battle"]:find(L["Requires level %d"]:format(20), 1, true), "[chain] the last: its level: " .. by["The Final Battle"])
		local sum = res[#res]
		check(sum.chainSummary and sum.noActivate and tostring(sum.detail):find(L["next: %s"]:format("Kobold Mines"), 1, true),
			"[chain] the last row: how far, what's next: " .. tostring(sum.detail))
		-- from the last step, and from the first: the same chain
		check(Names(UI:Search("@questie the final battle > chain")) == Names(res), "[chain] from the last step: the same")
		-- (from step 1 its lead-up is itself, the steps after it the same)
		check(Names(UI:Search("@questie wolves at the gate > chain")) == Names(res), "[chain] from the first step: the same")

		-- a step you can take now; the chain begun or not: its breadcrumb, an optional lead-in, until it is
		done[11], inLog[12] = nil, nil
		ns.Pipes.ClearSteps()
		res = UI:Search("@questie kobold mines > chain")
		local function Starts(s, w) s = tostring(s) return s:sub(1, #w) == w end
		check(res[1].name == "Report to the Abbey" and Starts(res[1].detail, L["optional lead-in"])
			and Starts(res[2].detail, L["step %d of %d"]:format(1, 6)) and tostring(res[2].detail):find(L["can take now"], 1, true),
			"[chain] not begun: its breadcrumb first, not a step; step 1 can be taken: " .. Names(res) .. " / " .. tostring(res[1].detail) .. " / " .. tostring(res[2].detail))
		check(res[#res].name == L["%d of %d done"]:format(0, 6), "[chain] the breadcrumb isn't counted: " .. tostring(res[#res].name))
		done[11] = true
		ns.Pipes.ClearSteps()
		check(UI:Search("@questie kobold mines > chain")[1].name == "Wolves at the Gate", "[chain] begun: its breadcrumb folded away")
		-- asked of the breadcrumb itself: it leads into the chain
		res = UI:Search("@questie report to the abbey > chain")
		check(res[1].name == "Report to the Abbey" and res[2].name == "Wolves at the Gate", "[chain] from a breadcrumb: on into the chain: " .. Names(res))

		-- a quest no chain holds: said so (Simple mode in its words)
		res = UI:Search("@questie lonely quest > chain")
		check(res[1] and res[1].noActivate, "[chain] a quest alone: nothing: " .. Names(res))
		ns.db.easyMode = true
		UI:Hide(); FlushAll()
		UI:Open("quest chain for lonely quest"); FlushAll()
		res = UI.Results()
		check(res[1] and ns.Lower(res[1].name) == ns.Lower(L["%s isn't part of a chain: no quest comes before or after it"]:format("lonely quest")),
			"[chain] Simple mode: said in words: " .. Names(res))
		for _, s in ipairs({ "quest chain for kobold mines", "kobold mines quest chain", "questline for kobold mines", "where does kobold mines lead" }) do
			UI:Hide(); FlushAll()
			UI:Open(s); FlushAll()
			res = UI.Results()
			check(#res == 7 and res[2].name == "Kobold Mines", "[chain] " .. s .. ": " .. Names(res))
		end
		check(ns.Pipes.Canonical("quests before kobold mines") == "kobold mines > leadup", "[chain] the quests before one: > leadup")
		UI:Hide(); FlushAll()

		-- the best upgrade still ahead
		QR.Index, QR.RewardsOf = function() return {} end, function() return nil end
		F.GearFit = function() return function(row) return rawget(row, "key") == 16 end end
		F.GainOf = function() return { gain = 12, item = "Blade of Valor" } end
		ns.Pipes.ClearSteps()
		ns.db.easyMode = false
		res = UI:Search("@questie kobold mines > chain")
		check(tostring(res[#res].detail):find(L["best for you: %s (step %d)"]:format("Blade of Valor", 6), 1, true),
			"[chain] the best upgrade ahead, and where: " .. tostring(res[#res].detail))
		QR.Index, QR.RewardsOf, F.GearFit, F.GainOf = save.index, save.rewardsOf, save.fit, save.gain

		-- "my quest chains": your log's quests in a chain, each where it stands; Enter its whole chain
		inLog[12] = 3
		local logSpec = { macro = "/click QuestLogMicroButton" } -- (a log row's own Enter: the game's press)
		ns.providers.quests = { id = "quests", label = "Quest", _entries = {
			{ name = "Kobold Mines", questID = 12, kind = "quests", secure = logSpec },
			{ name = "Lonely Quest", questID = 20, kind = "quests" } } }
		check(ns.QuestChains.Question("my quest chains") and ns.QuestChains.Question("quest chains in my log")
			and not ns.QuestChains.Question("quest chain for kobold mines") and not ns.QuestChains.Question("my quests"),
			"[my chains] the question, and not the others")
		-- (review) a quest word or "questline" needed: "my chains" is Simple mode's search for chain items
		check(not ns.QuestChains.Question("my chains") and not ns.QuestChains.Question("my chain") and ns.QuestChains.Question("my questlines")
			and ns.QuestChains.Question("my quest chain"), "[my chains] \"my chains\": a search, not the question; \"my questlines\": it")
		local rows = ns.QuestChains.Answer()
		check(#rows == 1 and rows[1].name == "Kobold Mines"
			and tostring(rows[1].detail):find(L["step %d of %d"]:format(2, 6), 1, true)
			and tostring(rows[1].detail):find(L["ends with %s"]:format("The Final Battle"), 1, true),
			"[my chains] the one in a chain, where it stands: " .. Names(rows) .. " / " .. tostring(rows[1] and rows[1].detail))
		local walked
		local was = UI.WalkTo
		UI.WalkTo = function(_, text) walked = text end
		rows[1].activate(rows[1])
		UI.WalkTo = was
		check(walked == "Kobold Mines > chain", "[my chains] Enter: its whole chain: " .. tostring(walked))
		check(rows[1].secure == false and rows[1].secondarySecure == logSpec,
			"[my chains] Enter isn't the log row's press (it opened the quest log); Shift+Enter is")
		done[11] = nil
		inLog[12] = nil
		ns.providers.quests._entries = { { name = "Lonely Quest", questID = 20, kind = "quests" } }
		rows = ns.QuestChains.Answer()
		check(#rows == 1 and rows[1].noActivate, "[my chains] none in your log: said so")
	end)
	check(ok, "[chain] ran: " .. tostring(err))
	ns.providers.quests = save.quests
	ns.db.easyMode = save.easy
	UI:Hide(); FlushAll()
	Fresh()
	_G.Questie, _G.QuestieLoader, _G.LibQuestieDB = save.Q, save.L, save.Lib
	_G.UnitRace, _G.UnitClass, _G.UnitLevel = save.race, save.class, save.level
	Q.IsQuestFlaggedCompleted, Q.GetLogIndexForQuestID = save.done, save.log
	QR.Index, QR.RewardsOf, F.GearFit, F.GainOf = save.index, save.rewardsOf, save.fit, save.gain
	RestoreLists()
end
