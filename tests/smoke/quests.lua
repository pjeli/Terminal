-- Quests to drop (Quests.lua's marks, QuestDrop.lua): grey quests and quests in zones left behind, Shift+Enter has the
-- game ask, ">> drop" / ">>> drop", "Drop all N", Terminal's confirmation, the filters and Alt+`.
local T = ...
local ns, UI, S, check, log, logHas, key, FlushAll = T.ns, T.UI, T.S, T.check, T.log, T.logHas, T.key, T.FlushAll
local QD = ns.QuestDrop

io.write("[quests to drop]\n")
do
	local Q = C_QuestLog
	local save = {
		num = Q.GetNumQuestLogEntries, info = Q.GetInfo, obj = Q.GetQuestObjectives, ready = Q.ReadyForTurnIn,
		isComplete = Q.IsComplete, trivial = Q.IsQuestTrivial, sel = Q.SetSelectedQuest, getSel = Q.GetSelectedQuest,
		setAb = Q.SetAbandonQuest, ab = Q.AbandonQuest, idx = Q.GetLogIndexForQuestID, title = Q.GetTitleForQuestID,
		pi = _G.C_PlayerInfo, map = _G.C_Map, uiMap = _G.GetQuestUiMapID, ul = _G.UnitLevel, gt = _G.GetTime,
		qmq = _G.QuestMapQuestOptions_AbandonQuest, easy = ns.db.easyMode, print = ns.Print, out = ns.Output,
	}
	-- a level 24's log: Elwynn (1-10), Westfall (10-20), Stranglethorn (30-45), and a city with no levels
	local quests = {
		{ title = "Westfall", isHeader = true },
		{ title = "The Defias Brotherhood", questID = 102, level = 18 },
		{ title = "Westfall Stew", questID = 103, level = 12 },
		{ title = "Elwynn Forest", isHeader = true },
		{ title = "Kobold Camp Cleanup", questID = 101, level = 4 },
		{ title = "Duskwood", isHeader = true },
		{ title = "Supplies for Darkshire", questID = 105, level = 22 },
		{ title = "Stranglethorn Vale", isHeader = true },
		{ title = "Raptor Mastery", questID = 104, level = 33 },
		{ title = "Stormwind", isHeader = true },
		{ title = "Messenger", questID = 106, level = 20 },
	}
	local DIFF = { [101] = 0, [102] = 1, [103] = 0, [104] = 3, [105] = 2, [106] = 2 } -- (0 = Trivial: the log shows it grey)
	local MAP = { [101] = 1429, [102] = 1436, [103] = 1436, [104] = 1434, [105] = 1431 } -- (106: no zone)
	local LEVELS = { [1429] = { 1, 10, "Elwynn Forest" }, [1436] = { 10, 20, "Westfall" }, [1434] = { 30, 45, "Stranglethorn Vale" },
		[1431] = { 15, 24, "Duskwood" } } -- (Duskwood tops out at your level: not behind you yet)
	local inLog = { [101] = true, [102] = true, [103] = true, [104] = true, [105] = true, [106] = true }
	local abandoned, selected, setAbandon = {}, 104, nil
	Q.GetNumQuestLogEntries = function() return #quests end
	Q.GetInfo = function(i) return quests[i] end
	Q.GetQuestObjectives = function() return {} end
	Q.ReadyForTurnIn = function(id) return id == 103 end
	Q.IsQuestTrivial = function() return false end -- (not asked: the difficulty answers first)
	Q.GetSelectedQuest = function() return selected end
	Q.SetSelectedQuest = function(id) selected = id end
	Q.SetAbandonQuest = function() setAbandon = selected end
	Q.AbandonQuest = function() if setAbandon then abandoned[#abandoned + 1] = setAbandon; inLog[setAbandon] = nil end end
	Q.GetLogIndexForQuestID = function(id) return inLog[id] and 1 or nil end
	Q.GetTitleForQuestID = function(id) return "Quest " .. id end
	_G.C_PlayerInfo = setmetatable({ GetContentDifficultyQuestForPlayer = function(id) return DIFF[id] end }, { __index = save.pi })
	_G.C_Map = setmetatable({
		GetMapLevels = function(ui) local l = LEVELS[ui] if l then return l[1], l[2], 0, 0 end end,
		GetMapInfo = function(ui) local l = LEVELS[ui] return l and { name = l[3] } or nil end,
	}, { __index = save.map })
	_G.GetQuestUiMapID = function(id) return MAP[id] or 0 end
	_G.UnitLevel = function() return 24 end
	_G.QuestMapQuestOptions_AbandonQuest = function(id) log[#log + 1] = "AbandonDialog " .. id end
	local clock = 9000
	_G.GetTime = function() return clock end
	local printed = {}
	ns.Print = function(_, m) printed[#printed + 1] = m end
	local said = {}
	ns.Output = function(_, lines) for _, l in ipairs(lines or {}) do said[#said + 1] = l end end
	ns.db.easyMode = false; UI:EasyChanged()
	ns.providers.quests._dirty = true
	local function row(id)
		for _, e in ipairs(ns:GetEntries(ns.providers.quests)) do if e.questID == id then return e end end
	end
	local function ids(rows)
		local t = {}
		for _, e in ipairs(rows) do t[#t + 1] = e.lead and "all" or tostring(e.questID or e.name) end
		return table.concat(t, ",")
	end

	-- the marks: the game's grey, the world map's zone levels; a complete one is never one to drop
	local kobold, defias, stew, raptor, msg = row(101), row(102), row(103), row(104), row(106)
	check(kobold.grey and kobold.behind and kobold.drop and kobold.detail:find("grey", 1, true),
		"grey for your level (the log's own colour): one to drop: " .. tostring(kobold.detail))
	check(not defias.grey and defias.behind and defias.drop and defias.detail:find("zone left behind (Lv 10-20)", 1, true),
		"green, but its zone tops out at 20: left behind: " .. tostring(defias.detail))
	check(stew.grey and stew.complete and not stew.drop, "grey but complete: turn it in, not one to drop")
	check(not raptor.grey and not raptor.behind and not raptor.drop and not msg.behind and not msg.drop,
		"a quest at your level, and one in a city with no levels: not to drop")
	check(not row(105).behind and not row(105).drop, "a zone that tops out at your own level isn't left behind yet")
	-- Shift+Enter: one to drop has Terminal ask (its own dialog, then the C calls: 0.46.2; the game's Abandon from a /run
	-- line showed its StaticPopup tainted); the others still track
	check(kobold.secondarySecure == nil and kobold.secondary ~= nil, "Shift+Enter on one to drop: no game press, Terminal asks")
	check(raptor.secondarySecure == nil and raptor.secondary ~= nil, "Shift+Enter on any other quest: tracks it, as before")
	local mark = #log
	kobold.secondary(kobold)
	local one = QD.Pending()
	local dlg1 = _G.TerminalDropQuests
	check(one and #one == 1 and one[1].questID == 101 and QD.app.IsShown() and dlg1.title:GetText():find("Drop Kobold Camp Cleanup?", 1, true)
		and not logHas("AbandonDialog", mark + 1), "Shift+Enter on one to drop: Terminal's confirmation for that one: " .. tostring(dlg1.title:GetText()))
	check(dlg1.yes:GetText() == "Drop it" and dlg1.no:GetText() == "Keep it", "its buttons say it: " .. tostring(dlg1.yes:GetText()))
	QD.Decide(false); FlushAll()
	check(#abandoned == 0 and not QD.app.IsShown(), "kept: nothing dropped")
	local saveCombat = _G.InCombatLockdown
	_G.InCombatLockdown = function() return true end
	mark = #log
	kobold.secondary(kobold)
	_G.InCombatLockdown = saveCombat
	check(printed[#printed] and printed[#printed]:find("In combat: drop it once", 1, true) and not logHas("SuperTrack", mark + 1) and not QD.app.IsShown(),
		"in combat: it says so (one quest: \"drop it\"), and doesn't track it instead: " .. tostring(printed[#printed]))
	local enter, shift = ns.Easy.Verbs(kobold)
	local _, rshift = ns.Easy.Verbs(raptor)
	check(enter == "show in quest log" and shift == "drop" and rshift == "track", "the footer's verbs: drop / track")

	-- the question
	local q = QD.Question("quests to drop")
	check(q and #q.words == 0 and not q.grey and not q.behind, "quests to drop: the question")
	check(QD.Question("Which quests should I abandon?") and QD.Question("old quests") and QD.Question("drop my quests"),
		"and the like")
	q = QD.Question("grey quests")
	check(q and q.grey and not q.behind, "grey quests: only grey ones")
	q = QD.Question("quests in zones I've left behind")
	check(q and q.behind and not q.grey, "zones left behind: only those")
	q = QD.Question("westfall quests to drop")
	check(q and #q.words == 1 and q.words[1] == "westfall", "other words narrow it")
	check(QD.Question("quest") == nil and QD.Question("drop") == nil and QD.Question("quest drops") == nil
		and QD.Question("@quest is:drop") == nil and QD.Question("kobold camp cleanup") == nil and QD.Question(".drop") == nil,
		"other lines aren't")

	-- the answer: grey first, then by level; "Drop all N" on top; complete ones left out, said
	local res = UI:SearchText("quests to drop")
	check(ids(res) == "all,101,102" and res[1].lead and res[1].name == "Drop all 2", "the answer: " .. ids(res))
	check(UI.answerNote and UI.answerNote:find("grey, or in a zone", 1, true) and UI.answerNote:find("1 complete left out", 1, true),
		"its note: " .. tostring(UI.answerNote))
	check(ids(UI:SearchText("grey quests")) == "101", "grey quests (the complete one left out): " .. ids(UI:SearchText("grey quests")))
	check(ids(UI:SearchText("outleveled quests")) == "all,101,102", "quests in zones left behind")
	check(ids(UI:SearchText("westfall quests to drop")) == "102", "narrowed by a zone's name")
	-- (0.63.7, review) a filter after it: "Drop all" for the ones left, none for one
	check(ids(UI:SearchText("quests to drop is:grey")) == "101", "a filter after it leaves one: no \"Drop all\": " .. ids(UI:SearchText("quests to drop is:grey")))
	check(ids(UI:SearchText("raptor quests to drop")) == "" and UI.answerNote == "None of those quests is one to drop", "nothing there: said")
	-- (0.50.7, review) a quest's own name with a cue word in it: a search, unless it plainly asks or names one to drop
	for _, line in ipairs({ "old blanchy quest", "grey wolf quest", "remove curse quest", "quest item drop", "old murk-eye quest" }) do
		check(QD.Question(line) == nil, line .. ": a search")
	end
	check(QD.Question("old westfall quests") and QD.Question("abandon raptor quests"), "words naming one, or plainly asked: the question")
	-- the filters, and Alt+`
	local function names(text)
		local t = {}
		for _, e in ipairs(UI:Search(text)) do if e.questID then t[#t + 1] = e.questID end end
		table.sort(t)
		return table.concat(t, ",")
	end
	check(names("@quest is:grey") == "101,103" and names("@quest is:leftbehind") == "101,102,103" and names("@quest is:drop") == "101,102",
		"@quest is:grey / is:leftbehind / is:drop: " .. names("@quest is:grey") .. " / " .. names("@quest is:leftbehind") .. " / " .. names("@quest is:drop"))
	check(ns.Easy.ToAdvanced("quests to drop") == "@questlog is:drop sort:grey " and ns.Easy.ToAdvanced("grey quests") == "@questlog is:grey -is:complete sort:grey "
		and ns.Easy.ToAdvanced("westfall quests to drop") == "@questlog is:drop westfall sort:grey ",
		"Alt+` writes it: " .. tostring(ns.Easy.ToAdvanced("quests to drop")))
	check(names("@quest is:grey -is:complete") == "101", "and that finds the same")
	-- (the recipes' is:grey still answers for recipes only)
	check(ns.Filters.Parse("is:grey")({ recipeID = 5, difficulty = ns.Filters.DIFF.grey }) and not ns.Filters.Parse("is:grey")(raptor),
		"is:grey: a grey recipe still, and a quest only when it's grey")

	-- Shift+Enter in the answer: Terminal asks, nothing pressed
	UI:Open("quests to drop"); FlushAll()
	key("DOWN")
	local sel = UI.Results()[UI.sel]
	S.armed = nil
	_G.IsShiftKeyDown = function() return true end
	key("ENTER")
	_G.IsShiftKeyDown = function() return false end
	local proxy = _G.TerminalMacroProxy
	local pa = QD.Pending()
	check(sel and sel.questID == 101 and S.armed == nil and pa and #pa == 1 and pa[1].questID == 101,
		"Shift+Enter: Terminal asks to drop it, nothing pressed: " .. tostring(S.armed))
	QD.Decide(false); FlushAll()
	UI:Disarm(); UI:Hide(); FlushAll()

	-- ">> drop": the selected quest (Terminal asks); not a quest: nothing pressed
	UI:Open("@quest is:drop >> drop"); FlushAll()
	check(UI.sendTo and UI.sendTo.drop and #UI.Results() == 2 and _G.TerminalFrame and true, ">> drop keeps the list")
	local first = UI.Results()[1]
	S.armed = nil
	key("ENTER")
	local p1 = QD.Pending()
	check(S.armed == nil and p1 and #p1 == 1 and p1[1].questID == first.questID and QD.app.IsShown(),
		">> drop: Enter has Terminal ask to drop the selected one, nothing pressed: " .. tostring(S.armed))
	QD.Decide(false); FlushAll()
	UI:Disarm(); UI:Hide(); FlushAll()
	UI:Open("hearthstone >> drop"); FlushAll()
	S.armed = nil
	printed = {}
	key("ENTER")
	check(S.armed == nil and printed[1] and printed[1]:find("Only quests in your log", 1, true), ">> drop on an item: nothing pressed, said")
	UI:Disarm(); UI:Hide(); FlushAll()

	-- ">>> drop": one row; Enter shows Terminal's confirmation naming them (the complete one kept)
	UI:Open("@quest is:leftbehind >>> drop"); FlushAll()
	local top = UI.Results()[1]
	check(#UI.Results() == 1 and top.name == "Drop all 2 quests" and top.detail:find("1 complete kept", 1, true),
		">>> drop collapses into one row: " .. tostring(top.name) .. " / " .. tostring(top.detail))
	local status = UI.status and UI.status:GetText() or ""
	check(status:find("Enter drops all 2: Terminal asks first", 1, true), "the footer says so: " .. status)
	key("ENTER")
	local pend = QD.Pending()
	check(pend and #pend == 2 and pend[1].questID == 101 and pend[2].questID == 102 and QD.app.IsShown() and not UI:IsShown(),
		"Enter: Terminal's confirmation, the terminal gone")
	check(#abandoned == 0, "nothing dropped before the answer")
	local dlg = _G.TerminalDropQuests
	check(dlg.title:GetText():find("Drop 2 quests?", 1, true) and dlg.body:GetText():find("Kobold Camp Cleanup, The Defias Brotherhood", 1, true),
		"it names them: " .. tostring(dlg.body:GetText()))
	dlg.scripts.OnKeyDown(dlg, "ENTER") -- (at once: a held Enter's repeat)
	check(QD.Pending() and #abandoned == 0, "an Enter the moment it shows doesn't answer it")
	clock = clock + 1
	dlg.scripts.OnKeyDown(dlg, "ENTER")
	FlushAll()
	check(table.concat(abandoned, ",") == "101,102" and not QD.app.IsShown() and selected == 104,
		"Enter: both dropped, the log's selection put back: " .. table.concat(abandoned, ","))
	check(said[#said] == "Dropped 2 quests: Kobold Camp Cleanup, The Defias Brotherhood", "a line says which: " .. tostring(said[#said]))

	-- ">>> drop" after any quest search: what you listed, even one that isn't grey (not complete ones)
	UI:Open("@quest raptor >>> drop"); FlushAll()
	check(UI.Results()[1].name == "Drop the 1 quest", ">>> drop takes the quests you listed: " .. tostring(UI.Results()[1].name))
	UI:Hide(); FlushAll()

	-- (a call the game took isn't a quest gone) one that stays in the log is named as not dropped; one that leaves it a
	-- moment later is dropped; one the game says can't be abandoned isn't tried
	do
		local ab, can = Q.AbandonQuest, Q.CanAbandonQuest
		local list = { { questID = 101, name = "Slow" }, { questID = 102, name = "Stays" }, { questID = 105, name = "Can't" } }
		inLog[101], inLog[102], inLog[105] = true, true, true
		local tried = {}
		Q.AbandonQuest = function()
			tried[#tried + 1] = setAbandon
			if setAbandon == 101 then C_Timer.After(1.2, function() inLog[101] = nil end) end
		end
		Q.CanAbandonQuest = function(id) return id ~= 105 end
		local at = #said
		QD.DropAll(list); FlushAll()
		check(#said == at + 2 and said[at + 1] == "Dropped 1 quest: Slow" and said[at + 2]:find("Not dropped", 1, true)
			and said[at + 2]:find("Stays, Can't", 1, true), "dropped is what left the log: " .. table.concat(said, " / ", at + 1))
		check(table.concat(tried, ",") == "101,102", "one that can't be abandoned isn't tried: " .. table.concat(tried, ","))
		Q.CanAbandonQuest = nil
		inLog[101] = true
		QD.DropAll({ list[1] }); FlushAll()
		check(said[#said] == "Dropped 1 quest: Slow", "a client without CanAbandonQuest: dropped all the same: " .. said[#said])
		Q.AbandonQuest, Q.CanAbandonQuest = ab, can
		inLog[101], inLog[102], inLog[105] = nil, nil, true
	end

	-- Esc keeps them; a quest gone meanwhile is said
	abandoned, said = {}, {}
	inLog[101], inLog[102] = true, true
	QD.Confirm({ kobold, defias })
	clock = clock + 1
	dlg.scripts.OnKeyDown(dlg, "ESCAPE")
	FlushAll()
	check(#abandoned == 0 and not QD.app.IsShown() and QD.Pending() == nil, "Esc keeps them")
	QD.Confirm({ kobold, defias })
	inLog[101] = nil -- (turned in meanwhile)
	QD.Decide(true); FlushAll()
	check(table.concat(abandoned, ",") == "102" and said[#said]:find("Not dropped", 1, true) and said[#said]:find("Kobold", 1, true),
		"one no longer in the log: said: " .. tostring(said[#said]))
	inLog[101], inLog[102] = true, true
	abandoned, said = {}, {}

	-- the answer's "Drop all 2" and the right-click menu's line open the same confirmation
	UI:Open("quests to drop"); FlushAll()
	UI:Activate(1)
	FlushAll()
	pend = QD.Pending()
	check(pend and #pend == 2 and QD.app.IsShown(), "\"Drop all 2\": the confirmation")
	QD.Decide(false); FlushAll()
	UI:Open("quests to drop"); FlushAll()
	UI:ShowRowMenu(2)
	local m, line = _G.TerminalRowMenu, nil
	for _, b in ipairs(m.lines) do
		if b:IsShown() and b.fs:GetText() == "Drop all 2 quests" then line = b end
	end
	check(line ~= nil, "the right-click menu: Drop all 2 quests")
	if line then line.item.run() end
	FlushAll()
	check(QD.Pending() and #QD.Pending() == 2, "which opens the confirmation")
	QD.Decide(false); FlushAll()
	UI:HideRowMenu(); UI:Hide(); FlushAll()
	check(#abandoned == 0, "(nothing dropped by those)")

	-- a level gained rebuilds the marks
	check(ns.providers.quests.events and table.concat(ns.providers.quests.events, ","):find("PLAYER_LEVEL_UP", 1, true),
		"a level gained rebuilds the log's marks")

	-- the tooltip (0.45.10): name, level and zone, objectives, then the rewards: experience, money, items
	io.write("[quest tooltips: rewards]\n")
	do
		local QT = ns.QuestTip
		local QDm = ns.QuestieData
		local was = { xp = _G.GetQuestLogRewardXP, money = _G.GetQuestLogRewardMoney, nr = _G.GetNumQuestLogRewards,
			ri = _G.GetQuestLogRewardInfo, nc = _G.GetNumQuestLogChoices, ci = _G.GetQuestLogChoiceInfo,
			have = _G.HaveQuestRewardData, req = Q.RequestLoadQuestByID, lib = QDm.Lib, mod = QDm.Module, max = _G.GetMaxPlayerLevel,
			maxx = _G.GetMaxLevelForPlayerExpansion, upd = UI.UpdateTooltip }
		local XP = { [102] = 1450, [105] = 900 }
		local MONEY = { [102] = 2500 }
		local loaded = { [105] = false }
		_G.GetQuestLogRewardXP = function(id) return XP[id] or 0, XP[id] or 0 end
		_G.GetQuestLogRewardMoney = function(id) return MONEY[id] or 0 end
		_G.GetNumQuestLogRewards = function(id) return id == 102 and 1 or 0 end
		_G.GetQuestLogRewardInfo = function(i, id) if id == 102 and i == 1 then return "Defias Mask", 133694, 1, 2 end end
		_G.GetNumQuestLogChoices = function(id) return id == 102 and 2 or 0 end
		_G.GetQuestLogChoiceInfo = function(i, id)
			if id == 102 then return ({ "Leggings", "Gloves" })[i], 1, 1, 3 end
		end
		_G.HaveQuestRewardData = function(id) return loaded[id] ~= false end
		local asked = {}
		Q.RequestLoadQuestByID = function(id) asked[#asked + 1] = id end
		-- QuestieDB's base experience for Raptor Mastery (the game gives no number for it here)
		QDm.Module = function() return nil end
		QDm.Lib = function() return { Support = { Get = function(n) if n == "QuestXP" then return { db = { [104] = { 33, 3000 }, [101] = { 4, 450 } } } end end } } end
		QT.ForgetAsks()
		local function Tip(e)
			local lines = {}
			local tip = { SetText = function(_, s) lines[#lines + 1] = s end, AddLine = function(_, s) lines[#lines + 1] = s end,
				AddDoubleLine = function(_, a, b) lines[#lines + 1] = a .. "=" .. b end }
			e.tooltip(e, tip)
			return table.concat(lines, "\n")
		end
		ns.providers.quests._dirty = true
		local d = Tip(row(102))
		check(d:find("^The Defias Brotherhood\nLevel 18  ·  Westfall", 1) and d:find("Rewards\n1,450 experience\n", 1, true),
			"a log quest's tooltip: name, level and zone, the game's experience: " .. d)
		check(d:find("25", 1, true) and d:find("Defias Mask", 1, true) and d:find("Leggings", 1, true) and d:find("Gloves", 1, true),
			"its money and items, and the ones to choose from")
		check(not d:find("Questie", 1, true), "the game's number: not marked as Questie's")
		d = Tip(row(104))
		check(d:find("3,000 experience=Questie's figure", 1, true), "no number from the game: QuestieDB's, marked as Questie's: " .. d)
		check(QT.Scale(450, 4, 24) == 45 and QT.Scale(1000, 20, 25) == 1000 and QT.Scale(1000, 20, 26) == 800
			and QT.Scale(3000, 33, 24) == 3000 and QT.Scale(1100, 11, 19) == 440 and QT.Scale(1330, 20, 20) == 1350
			and QT.Scale(1170, 20, 26) == 925 and QT.Scale(87, 20, 20) == 85,
			"experience at your level: all of it up to 5 levels above the quest, a fifth less a level past that, a tenth at least")
		check(Tip(row(101)):find("45 experience=Questie's figure", 1, true), "a grey quest: a tenth of it")
		check(Tip(row(103)):find("Ready to turn in", 1, true) and Tip(row(101)):find("one to drop", 1, true), "its state under the objectives")
		_G.GetMaxPlayerLevel, _G.GetMaxLevelForPlayerExpansion = function() return 24 end, nil
		check(Tip(row(104)):find("No experience at your level", 1, true), "at the level cap: none")
		_G.GetMaxPlayerLevel = was.max
		-- rewards the client hasn't loaded: the game is asked, and the tooltip drawn again when they come
		d = Tip(row(105))
		check(#asked == 1 and asked[1] == 105 and d:find("Retrieving data", 1, true), "rewards not loaded: asked for, said so: " .. d)
		Tip(row(105))
		check(#asked == 1, "asked once")
		local redrawn = 0
		UI:Open("@quest supplies"); FlushAll()
		local t = _G.TerminalTooltip
		check(t and t.entry and t.entry.questID == 105, "the log's rows show Terminal's tooltip (the selected row)")
		UI.UpdateTooltip = function(self) redrawn = redrawn + 1 return was.upd(self) end
		QT.waiter:GetScript("OnEvent")(QT.waiter, "QUEST_DATA_LOAD_RESULT", 999, true)
		check(redrawn == 0 and QT.Ask(105) == true, "another quest's answer: nothing redrawn, its own still awaited")
		loaded[105] = true
		QT.waiter:GetScript("OnEvent")(QT.waiter, "QUEST_DATA_LOAD_RESULT", 105, true)
		check(redrawn == 1, "its answer: the tooltip drawn again")
		UI.UpdateTooltip = was.upd
		-- the game couldn't load them: not asked again for a while
		loaded[105] = false
		Tip(row(105))
		check(#asked == 1, "not asked again at once: " .. #asked)
		clock = clock + QT.ASK_AGAIN + 1
		Tip(row(105))
		check(#asked == 2, "asked again later: " .. #asked)
		UI:Hide(); FlushAll()
		_G.GetQuestLogRewardXP, _G.GetQuestLogRewardMoney, _G.GetNumQuestLogRewards = was.xp, was.money, was.nr
		_G.GetQuestLogRewardInfo, _G.GetNumQuestLogChoices, _G.GetQuestLogChoiceInfo = was.ri, was.nc, was.ci
		_G.HaveQuestRewardData, Q.RequestLoadQuestByID, QDm.Lib, QDm.Module = was.have, was.req, was.lib, was.mod
		_G.GetMaxLevelForPlayerExpansion = was.maxx
		QT.ForgetAsks()
	end

	Q.GetNumQuestLogEntries, Q.GetInfo, Q.GetQuestObjectives, Q.ReadyForTurnIn = save.num, save.info, save.obj, save.ready
	Q.IsComplete, Q.IsQuestTrivial, Q.SetSelectedQuest, Q.GetSelectedQuest = save.isComplete, save.trivial, save.sel, save.getSel
	Q.SetAbandonQuest, Q.AbandonQuest, Q.GetLogIndexForQuestID, Q.GetTitleForQuestID = save.setAb, save.ab, save.idx, save.title
	_G.C_PlayerInfo, _G.C_Map, _G.GetQuestUiMapID, _G.UnitLevel, _G.GetTime = save.pi, save.map, save.uiMap, save.ul, save.gt
	_G.QuestMapQuestOptions_AbandonQuest, ns.Print, ns.Output = save.qmq, save.print, save.out
	ns.db.easyMode = save.easy; UI:EasyChanged()
	ns.providers.quests._dirty = true
end

io.write("[quests: the game's own quest windows are only pointed at (0.49.2 review)]\n")
do
	-- the after-step looks for the quest's row in whatever quest window shows: one the game made is never clicked from
	-- Terminal's code (its quest dialog with an NPC, QuestFrame, lists quest titles too: a click chose the quest there,
	-- tainted)
	local was = { uic = rawget(UIParent, "GetChildren"), qmShown = QuestMapFrame.shown, wmShown = WorldMapFrame.shown,
		sec = _G.issecurevariable, show = ns.Highlight.Show, print = ns.Print, tql = _G.ToggleQuestLog, twm = _G.ToggleWorldMap,
		qf = _G.QuestFrame, popup = _G.QuestLogPopupDetailFrame, mine = _G.PartsyQuestLog, classic = _G.ForeverClassicUIQuestLog }
	QuestMapFrame.shown = false
	_G.ForeverClassicUIQuestLog = nil -- (ClassicUIForever's log: not on)
	ns.providers.quests._dirty = true
	local row = T.names(ns:GetEntries(ns.providers.quests))["Wolves Across the Border"]
	local clicked, shown = {}, nil
	ns.Highlight.Show = function(_, target) shown = target end
	-- (who made a frame: the game, but for one addon's quest log)
	_G.issecurevariable = function(a)
		if type(a) == "string" then return a ~= "PartsyQuestLog", a == "PartsyQuestLog" and "PartsyAddon" or nil end
		return true
	end
	local function Window(name)
		local f = T.Obj("Frame"); f.shown = true; f.__name = name; _G[name] = f
		local b = T.Obj("Button"); b.shown = true; b.text = "Wolves Across the Border"
		b.Click = function() clicked[#clicked + 1] = name end
		f.GetChildren = function() return b end
		UIParent.GetChildren = function() return f end
		return b
	end
	Window("QuestFrame")
	if row then row.after(row) end
	FlushAll()
	check(row and #clicked == 0 and shown == nil, "the quest dialog with an NPC (QuestFrame): no quest log, its title button neither clicked nor pointed at")
	local popupRow = Window("QuestLogPopupDetailFrame")
	if row then row.after(row) end
	FlushAll()
	check(#clicked == 0 and shown == popupRow, "a quest window the game made: the quest's row pointed at, never clicked")
	shown = nil
	local mineRow = Window("PartsyQuestLog")
	if row then row.after(row) end
	FlushAll()
	check(#clicked == 1 and clicked[1] == "PartsyQuestLog" and shown == mineRow, "another addon's quest log: its row clicked (selects it there) and pointed at")

	-- Enter's own fallback (no quest key, no button): never ToggleQuestLog / ToggleWorldMap from Terminal's code (the map then
	-- held what it wrote); said, or pointed at in the log when it shows
	UIParent.GetChildren = was.uic
	local toggled, said = false, nil
	_G.ToggleQuestLog = function() toggled = true end
	_G.ToggleWorldMap = function() toggled = true end
	ns.Print = function(_, msg) said = msg end
	shown = nil
	if row then row.activate(row) end
	FlushAll()
	check(row and not toggled and said and said:find("Open your quest log", 1, true) and shown == nil,
		"the log not showing: said where to open it, nothing opened from here: " .. tostring(said))
	QuestMapFrame.shown, WorldMapFrame.shown = true, true
	local details = T.Obj("Frame"); details.shown = true; details.questID = 33
	rawset(QuestMapFrame, "DetailsFrame", details)
	said = nil
	if row then row.activate(row) end
	FlushAll()
	check(not toggled and said == nil and shown == details, "the log showing on its details: pointed at there")
	rawset(QuestMapFrame, "DetailsFrame", nil)
	QuestMapFrame.shown, WorldMapFrame.shown, UIParent.GetChildren = was.qmShown, was.wmShown, was.uic
	_G.issecurevariable, ns.Highlight.Show, ns.Print, _G.ToggleQuestLog, _G.ToggleWorldMap = was.sec, was.show, was.print, was.tql, was.twm
	_G.QuestFrame, _G.QuestLogPopupDetailFrame, _G.PartsyQuestLog = was.qf, was.popup, was.mine
	_G.ForeverClassicUIQuestLog = was.classic
	ns.providers.quests._dirty = true
end
