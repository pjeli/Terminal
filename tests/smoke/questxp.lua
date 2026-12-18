-- Quests by the experience they give you and the money they pay (1.13.5, the player's pick): xp:>2000, sort:xp (each
-- row saying "+3,450 xp"), pays:>1g, sort:money; "best xp quests", "my best xp quests", "quests that
-- pay the most" (Providers/Quests.lua's QT.RowXP / RowMoney and ns.QuestXP; Bar.lua's B.NoteRows).
local T = ...
local ns, check = T.ns, T.check
local QT, QX, F, B, L = ns.QuestTip, ns.QuestXP, ns.Filters, ns.Bar, ns.L

io.write("[questxp: quests by experience and money]\n")

local XP = { [33] = 450, [40] = 3450, [41] = 1200, [42] = 0 }
local MONEY = { [33] = 2500, [40] = 15000 }
local asked = 0
local was = { xp = rawget(_G, "GetQuestLogRewardXP"), money = rawget(_G, "GetQuestLogRewardMoney"), level = _G.UnitLevel,
	max = rawget(_G, "GetMaxLevelForPlayerExpansion") }
_G.GetQuestLogRewardXP = function(id) asked = asked + 1 return XP[id] or 0 end
_G.GetQuestLogRewardMoney = function(id) return MONEY[id] or 0 end
local level = 30
_G.UnitLevel = function() return level end
_G.GetMaxLevelForPlayerExpansion = function() return 60 end

local function Row(kind, id, name)
	if kind == "quests" then return { kind = "quests", questID = id, name = name, detail = "Lv 30" } end
	return { kind = "questie", qid = id, name = name, detail = "Lv 31" }
end

local ok, err = pcall(function()
	T.Fire("PLAYER_LEVEL_UP")
	do -- a row's experience and money, kept per quest
		local a, b = Row("quests", 33, "Wolves"), Row("questie", 40, "Big One")
		check(QT.RowXP(a) == 450 and QT.RowXP(b) == 3450 and QT.RowMoney(b) == 15000 and QT.RowMoney(Row("questie", 41, "x")) == nil,
			"the game's numbers; no money when it doesn't say")
		local before = asked
		QT.RowXP(b)
		check(asked == before, "asked once per quest")
		XP[40] = 3500
		T.Fire("PLAYER_LEVEL_UP")
		check(QT.RowXP(b) == 3500, "a level up: asked again")
		XP[40] = 3450
		T.Fire("QUEST_LOG_UPDATE")
		check(QT.RowXP(b) == 3500, "(review 1.13.12) the log changing doesn't forget them all")
		T.Fire("QUEST_DATA_LOAD_RESULT", 40, true)
		check(QT.RowXP(b) == 3450, "a quest's data coming in: that one asked again")
		check(QT.RowXP({ kind = "npc", qid = 40 }) == nil, "only quests")
	end

	do -- the filters and the sorts' words
		local function Pass(word, e) local f = F.Parse(word) return f ~= nil and F.Pass(e, { f }) end
		local big, small = Row("questie", 40, "Big One"), Row("quests", 33, "Wolves")
		check(Pass("xp:>2000", big) and not Pass("xp:>2000", small) and Pass("xp:400-500", small), "xp: a range")
		check(Pass("pays:>1g", big), "pays:>1g: 1g 50s")
		check(not Pass("pays:>1g", small), "pays:>1g: not 25s")
		check(Pass("pays:<1g", small), "pays:<1g: 25s")
		check(F.SortOf("sort:xp") == "xp" and F.SortOf("sort:pays") == "pays" and F.SortOf("sort:money") == "value" and F.SortOf("sort:-xp") == "-xp"
			and F.SortOf("sort:experience") == "xp", "sort:xp; sort:pays the quest's money (sort:money: vendor value, as the steps say it)")
	end

	do -- sorted: the most first, each row saying it
		local rows = { Row("quests", 33, "Wolves"), Row("questie", 40, "Big One"), Row("questie", 41, "Middle"), Row("questie", 42, "None") }
		B.SortRows(rows, "xp", 10)
		table.sort(rows, function(a, b) return (a._score or 0) > (b._score or 0) end)
		check(rows[1].qid == 40 and rows[2].qid == 41 and rows[3].questID == 33, "the most experience first: " .. tostring(rows[1].name))
		B.NoteRows(rows, "xp")
		check(rawget(rows[1], "detail") == nil, "(review 1.13.12) the detail made only when drawn")
		local keyed = B.NoteRows({ { kind = "questie", key = 40, qid = 40, name = "Big One", detail = "Lv 31" } }, "xp")[1]
		check(ns.Pipes.Id(keyed) == "questie:40|", "a chain step knows the row it shows (ChainRun's Id): " .. tostring(ns.Pipes.Id(keyed)))
		check(rows[1].detail == ns.Detail(L["+%s xp"]:format(ns.Thousands(3450)), "Lv 31") and rows[1].qid == 40,
			"each row says it, before its own detail (a view): " .. tostring(rows[1].detail))
		check(rows[4].detail == "Lv 31", "none: no note")
		local money = { Row("quests", 33, "Wolves"), Row("questie", 40, "Big One") }
		B.NoteRows(money, "pays")
		check(money[2].detail == ns.Detail(ns.Money(15000), "Lv 31"), "sort:money says the money: " .. tostring(money[2].detail))
		local plain = { Row("quests", 33, "Wolves") }
		B.NoteRows(plain, "name")
		check(rawget(plain[1], "detail") == "Lv 30", "other sorts: rows left as they are")
		local res = T.UI:Search("@quest sort:xp")
		check(res[1] and res[1].detail and res[1].detail:find(L["+%s xp"]:format("450"), 1, true), "a search sorted by it: " .. tostring(res[1] and res[1].detail))
	end

	do -- the questions
		local function Line(text) local q = QX.Question(text) return q and QX.Line(q) end
		check(Line("best xp quests") == "@questie is:cantake sort:xp " and Line("quests worth the most xp") == "@questie is:cantake sort:xp ",
			"best xp quests: the ones you can take: " .. tostring(Line("best xp quests")))
		check(Line("my best xp quests") == "@quest sort:xp " and Line("quests that pay the most") == "@quest sort:pays "
			and Line("best xp quests in duskwood") == "@questie is:cantake duskwood sort:xp ", "yours; money; a place")
		check(QX.Question("best xp zones") == nil and QX.Question("quests") == nil and QX.Question("xp quests money") == nil,
			"not its own: zones, quests alone")
		-- (review 1.13.12)
		check(Line("best xp quests for my level") == "@questie is:cantake sort:xp " and Line("best xp quests for level 30") == "@questie is:cantake lvl:30 sort:xp "
			and Line("quests that give 1000 xp") == "@questie is:cantake xp:>=1000 sort:xp ", "my level isn't my log; numbers as filters: "
			.. tostring(Line("quests that give 1000 xp")))
		check(QX.Question("best xp quests above my level") == nil and QX.Question("zones with the best xp quests") == nil
			and QX.Question("quests in gold coast quarry") == nil, "a level compared, other lists, a place: not its own")
		check(ns.Questions.Ranked("best xp quests")[1].a.id == "QuestXP", "the registry gives it the line (over the zones)")
		check(QX.Footer({}) == L["Quests you can take now, the most experience for you first (the game's number, else QuestieDB's)"], "its footer")
		level = 60
		check(QX.Footer({}) == L["You're at the level cap: quests give no experience (sort:pays: the money they pay)"], "at the cap: says so")
		local easy = ns.db.easyMode
		ns.db.easyMode = true
		check(QX.Footer({}) == L["You're at the level cap: quests give no experience (\"quests that pay the most\": the money they pay)"],
			"(review 1.13.12) Simple mode: no Advanced syntax")
		ns.db.easyMode = easy
		check(QX.Line({ mine = true }) == "@quest sort:pays ", "your log at the cap: by money")
		level = 30
	end

	do -- (1.13.7) "will my quests level me": what your log's quests give together against the next level
		local function Line(text) local q = QX.Question(text) return q and QX.Line(q) end
		check(Line("will my quests level me") == "@quest sort:xp " and Line("can i level from my quests") == "@quest sort:xp "
			and Line("how much xp are my quests worth") == "@quest sort:xp ", "your log, the most first: " .. tostring(Line("will my quests level me")))
		check(QX.Question("quests level 30") == nil and QX.Question("quests above my level") == nil
			and QX.Question("quests at my level") == nil and QX.Question("quests 2 levels below my level") == nil,
			"not without \"my\", nor a level compared (the levels' filter)")
		local xpNow, xpMax = rawget(_G, "UnitXP"), rawget(_G, "UnitXPMax")
		local ready = C_QuestLog.ReadyForTurnIn
		_G.UnitXP = function() return 9000 end
		_G.UnitXPMax = function() return 12000 end -- (3,000 to level 31)
		C_QuestLog.ReadyForTurnIn = function(id) return id == 33 or id == 41 end
		local rows = { Row("quests", 33, "Wolves"), Row("quests", 40, "Big One"), Row("quests", 41, "Middle") }
		local sum = QX.Sum(rows)
		check(sum.ready == 2 and sum.readyXP == 1650 and sum.all == 3 and sum.allXP == 5100 and sum.need == 3000 and sum.next == 31,
			"ready 2 (1,650), all 3 (5,100), 3,000 to level 31")
		local f = QX.Footer({ mine = true }, rows)
		check(f == L["Ready to turn in: %s"]:format(L["%d give %s xp, %s short of level %d"]:format(2, ns.Thousands(1650), ns.Thousands(1350), 31))
			.. ns.DETAIL_SEP .. L["Your quests: %s"]:format(L["%d give %s xp, enough for level %d"]:format(3, ns.Thousands(5100), 31)),
			"the footer compares: " .. f)
		C_QuestLog.ReadyForTurnIn = function() return true end
		f = QX.Footer({ mine = true }, rows)
		check(f == L["Your quests: %s"]:format(L["%d give %s xp, enough for level %d"]:format(3, ns.Thousands(5100), 31)), "all ready: said once: " .. f)
		check(QX.Footer({ mine = true }, {}) == L["The experience each quest in your log gives you now, the most first"], "none: as before")
		_G.UnitXP, _G.UnitXPMax, C_QuestLog.ReadyForTurnIn = xpNow, xpMax, ready
	end
end)

_G.GetQuestLogRewardXP, _G.GetQuestLogRewardMoney, _G.UnitLevel = was.xp, was.money, was.level
_G.GetMaxLevelForPlayerExpansion = was.max
T.Fire("PLAYER_LEVEL_UP")
check(ok, "questxp tests ran: " .. tostring(err))
