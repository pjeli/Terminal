-- Quest items you no longer need (1.10.4, the player's pick from the 2026-12-01 addon survey; Search/Questions/QuestItems.lua):
-- a quest item you hold is judged by every quest Questie ties it to (relatedQuests, startQuest): no longer needed when
-- each is done, not for you, or shut for good; still needed when one is in your log, repeatable, or still to do. Only
-- quest items; your bags and bank, not your alts'. is:unneeded, is:needed; "quest items i no longer need"; the tooltip.
local T = ...
local ns, check = T.ns, T.check
local QI, F, L = ns.QuestItems, ns.Filters, ns.L

io.write("[quest items you no longer need]\n")

local QD, QR, QA = ns.QuestieData, ns.QuestRewards, ns.QuestAccess
local was = { db = QD.DB, forYou = QR.ForYou, reasons = QA.Reasons, requires = QR.Requires, log = C_QuestLog,
	instant = C_Item.GetItemInfoInstant, info = C_Item.GetItemInfo }
-- quests: 100 done, 101 not for you, 102 in your log, 103 still to do, 104 shut (an exclusive one done), 105 repeatable
local ITEMS = {
	[1] = { related = { 100, 101 } }, -- every quest done or not yours: no longer needed
	[2] = { related = { 100, 102 } }, -- one in your log: needed
	[3] = { start = 103 }, -- starts a quest still to do: needed
	[4] = { related = { 104 } }, -- shut for good: no longer needed
	[5] = { related = { 100 }, class = 7 }, -- Linen Cloth a quest asked for: not a quest item, not judged
	[6] = { related = { 105 } }, -- repeatable: needed
	[8] = { class = 12 }, -- a quest item Questie ties to nothing: can't tell
	[9] = { start = 100 }, -- starts a quest done: no longer needed
	[10] = { related = { 106 } }, -- a daily done today: still needed (the game counts it done until the reset)
	[12] = { start = 103, class = 0 }, -- starts a quest, of no quest class: a quest item for is:quest too (one rule)
	[11] = { related = { 100 }, class = 0, unloaded = true, bind = 4 }, -- binds as a quest item, not loaded yet: not judged now
}
local NAMES = { [100] = "Wanted: Hogger", [101] = "The Collector", [104] = "Fang of the Raptor" }
local queried = 0
local fakeDB = {
	QueryItemSingle = function(id, field)
		queried = queried + 1
		local it = ITEMS[id]
		if not it then return nil end
		if field == "relatedQuests" then return it.related end
		if field == "startQuest" then return it.start end
	end,
	QueryQuestSingle = function(id, field) if field == "name" then return NAMES[id] end end,
}
QD.DB = function() return fakeDB end
QR.ForYou = function(q) return q ~= 101 end
QR.Requires = function(q) if q == 105 then return { repeatable = true } end if q == 106 then return { daily = true } end end
QA.Reasons = function(q) if q == 104 then return { { what = "excl", ids = { 99 } } } end return {} end
local done = { [100] = true, [106] = true }
_G.C_QuestLog = setmetatable({ IsQuestFlaggedCompleted = function(q) return done[q] == true end,
	GetLogIndexForQuestID = function(q) if q == 102 then return 3 end end }, { __index = was.log })
C_Item.GetItemInfoInstant = function(id)
	local it = ITEMS[id]
	return id, "x", "y", "", 0, it and it.class or 12, 0
end
C_Item.GetItemInfo = function(id)
	local it = ITEMS[id]
	if it and it.unloaded then return nil end
	return "x", "l", 1, 1, 1, "Quest", "Quest", 1, "", 1, 0, 0, 0, it and it.bind or 0
end
QI.Forget()

local function Row(id, kind) return { kind = kind or "items", itemID = id, name = "item " .. id } end

do -- the verdicts
	local function V(id) local v = QI.Judge(id, Row(id)) return v and (v.needed and "needed" or "gone") or "?" end
	check(V(1) == "gone" and V(4) == "gone" and V(9) == "gone", "done, not for you, shut for good, a started quest done: no longer needed")
	check(V(2) == "needed" and V(3) == "needed" and V(6) == "needed", "in your log, still to do, repeatable: needed")
	check(V(5) == "?" and V(8) == "?" and V(77) == "?", "not a quest item, no quest known, unknown to Questie: not judged")
	-- (review 1.10.6) a daily done today: needed; an item not loaded yet: judged once it is
	check(V(10) == "needed", "a daily's item, the daily done today: still needed")
	check(V(11) == "?", "not loaded yet: not judged")
	ITEMS[11].unloaded = nil
	check(V(11) == "gone", "loaded since: its quest binding read, judged (not kept as \"not a quest item\")")
	local f, n = F.Parse("is:unneeded"), F.Parse("is:needed")
	check(F.Pass(Row(1), { f }) and not F.Pass(Row(2), { f }) and not F.Pass(Row(5), { f }) and F.Pass(Row(2), { n }),
		"is:unneeded, is:needed on your bags")
	local inLog = Row(4); inLog.questID = 300
	check(not F.Pass(inLog, { f }) and F.Pass(inLog, { n }), "a row the game ties to a quest in your log: needed")
	local bank = { kind = "bank", key = 1, name = "item 1" }
	check(F.Pass(bank, { f }), "your bank's (its id as the row's key)")
	check(not F.Pass(Row(1, "stored"), { f }) and not F.Pass(Row(1, "loot"), { f }), "your alts' and the loot tables': not judged")
	-- turned in since: judged again
	check(V(3) == "needed", "103 still to do")
	done[103] = true
	T.Fire("QUEST_TURNED_IN", 103)
	check(V(3) == "gone", "103 turned in: its item no longer needed (judged again)")
	done[103] = nil
	T.Fire("QUEST_TURNED_IN", 103)
end

do -- (1.10.10) one rule with is:quest; the verdicts not thrown away on every quest log tick; the footer's counts
	local isq = F.Parse("is:quest")
	check(F.Pass(Row(12), { isq }), "is:quest: an item that starts a quest counts (QI.Starts)")
	QI.Judge(1, Row(1)); QI.Judge(5, Row(5))
	local before = queried
	T.Fire("QUEST_LOG_UPDATE")
	QI.Judge(1, Row(1))
	check(queried == before, "QUEST_LOG_UPDATE: kept, Questie not asked again")
	T.Fire("QUEST_TURNED_IN", 999)
	before = queried
	QI.Judge(5, Row(5))
	check(queried == before, "a quest turned in: \"not a quest item\" still kept (it never depends on quests)")
	check(QI.Footer({}, { Row(1) }):find(L["%d item"]:format(1), 1, true) and not QI.Footer({}, {}):find("0", 1, true),
		"the footer: \"1 item\", no \"0 items\" beside the None row: " .. QI.Footer({}, { Row(1) }))
	local applies = table.concat(F.APPLIES.is.unneeded, ",")
	check(applies:find("gear", 1, true) and applies:find("mats", 1, true), "offered on every list of yours it judges: " .. applies)
end

do -- the tooltip
	local tip = { lines = {} }
	function tip:AddLine(s) self.lines[#self.lines + 1] = s end
	QI.TipLine(Row(1), tip)
	local text = table.concat(tip.lines, "\n")
	check(text:find(L["No longer needed: %s"]:format(""), 1, true) and text:find(L["%s (%s)"]:format("Wanted: Hogger", L["done"]), 1, true)
		and text:find(L["%s (%s)"]:format("The Collector", L["not for you"]), 1, true), "no longer needed: its quests said: " .. text)
	tip.lines = {}
	QI.TipLine(Row(2), tip)
	text = table.concat(tip.lines, "\n")
	check(text:find(L["Still needed: %s"]:format(""), 1, true) and text:find(L["in your quest log"], 1, true), "still needed: " .. text)
	tip.lines = {}
	QI.TipLine(Row(5), tip)
	QI.TipLine(Row(1, "loot"), tip)
	check(#tip.lines == 0, "not a quest item, not yours: nothing said")
end

do -- the question
	local Q = QI.Question
	check(Q("quest items i no longer need") and Q("quest items i do not need") and Q("quest items i dont need anymore")
		and Q("useless quest items") and Q("quest items to delete"), "\"no longer\", \"do not\": read (the search's \"not\" words allowed)")
	check(QI.Line(Q("quest items i no longer need")):find("is:unneeded sort:name", 1, true) and QI.Line(Q("useless quest items")):find("is:unneeded", 1, true)
		and QI.Line(Q("quest items to delete")):find("is:unneeded", 1, true), "no longer needed: " .. QI.Line(Q("quest items i no longer need")))
	check(QI.Line(Q("quest items i still need")):find("is:needed", 1, true) and QI.Line(Q("my quest items")):find("is:quest", 1, true),
		"still needed; every quest item")
	check(QI.Line(Q("quest items i need")):find("is:needed", 1, true), "quest items i need: the needed ones")
	check(Q("quest log") == nil and Q("quest items in stormwind") == nil and Q("items") == nil and Q("hogger quest items") == nil,
		"other lines: not this question")
	check(QI.Line(Q("quest items i no longer need")):find("^@item"), "your bags first")
	QD.DB = function() return nil end
	QI.Forget()
	check(QI.Judge(1, Row(1)) == nil and QI.Footer({}, {}) == L["Judging quest items needs Questie or QuestieDB"], "without Questie's data: nothing judged, said")
end

QD.DB, QR.ForYou, QA.Reasons, QR.Requires, _G.C_QuestLog = was.db, was.forYou, was.reasons, was.requires, was.log
C_Item.GetItemInfoInstant, C_Item.GetItemInfo = was.instant, was.info
QI.Forget()
