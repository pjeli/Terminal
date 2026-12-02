local ns = select(2, ...)
local L = ns.L

-- Quest items you no longer need (1.10.4, the player's pick from the 2026-12-01 addon survey: "quest items i no longer
-- need would be huge"). A quest item in your bags or bank is judged by every quest QuestieDB ties it to: the quests
-- that need it (its item's relatedQuests) and the one it starts (startQuest). It's no longer needed when each of them is
-- done, or one you can never take: not for your race, class or side (QR.ForYou), or shut for good by QuestieDB's fields
-- (QuestAccess: an exclusive quest done, the chain gone past it, past its level or reputation cap, its breadcrumb's
-- quest done). A quest in your log, a repeatable or daily one, or one you can still take keeps it. Only quest items
-- are judged (the game flags it, it's quest-class or binds as a quest item, or it starts a quest): Linen Cloth that a
-- quest also asks for is never "no longer needed". Questie's data is needed (Questie or QuestieDB); without it nothing
-- is judged.
--   is:unneeded            your bags' and bank's quest items no longer needed (@item, @bank)
--   is:needed              the quest items still needed (in your log, a quest still to do)
--   "quest items i no longer need", "useless quest items", "quest items to delete", "my quest items"   (QI.Question)
-- The tooltip of an item you hold says which: "No longer needed: Wanted: Hogger (done)" or "Still needed: ...".

local Safe, Num, Str = ns.Safe, ns.Num, ns.Str

local QI = {}
ns.QuestItems = QI

-- QuestAccess's reasons that never go away: an exclusive quest done, the chain past it, its level or reputation cap,
-- its breadcrumb's quest done
QI.FOR_GOOD = { excl = true, past = true, crumbDone = true, maxlevel = true, maxrep = true }

local function DB()
	local QD = ns.QuestieData
	return QD and QD.DB and QD.DB() or nil
end
--- Is Questie's data there but still loading (Questie not ready yet)?
function QI.Loading()
	local QD = ns.QuestieData
	return QD ~= nil and QD.HasQuestie ~= nil and (QD.HasQuestie() or QD.Lib() ~= nil) and not (QD.Ready and QD.Ready())
end
local function NoData()
	return QI.Loading() and L["Questie's data is still loading"] or L["Judging quest items needs Questie or QuestieDB"]
end

-- what's judged, kept until a quest is taken, turned in or dropped, or you level (or the data changes): item id ->
-- verdict. Not QUEST_LOG_UPDATE: it comes with nearly every quest or bag change (review 1.10.10). The items that aren't
-- quest items, and the quest each item starts, never depend on your quests: kept across those (`notQuest`, `starts`).
local kept, keptFrom, notQuest, starts = {}, nil, {}, {}
function QI.Forget() kept, keptFrom, notQuest, starts = {}, nil, {}, {} end
do
	local f = CreateFrame("Frame")
	for _, ev in ipairs({ "QUEST_TURNED_IN", "QUEST_ACCEPTED", "QUEST_REMOVED", "PLAYER_LEVEL_UP" }) do
		pcall(f.RegisterEvent, f, ev)
	end
	f:SetScript("OnEvent", function() kept = {} end)
	QI._frame = f -- (tests)
end

--- The quest an item starts, by Questie's data (kept per item), or nil.
function QI.Starts(id)
	if type(id) ~= "number" then return nil end
	local db = DB()
	if not (db and db.QueryItemSingle) then return nil end
	if keptFrom ~= db then kept, keptFrom, notQuest, starts = {}, db, {}, {} end
	local s = starts[id]
	if s == nil then
		s = Num(Safe(db.QueryItemSingle, id, "startQuest"))
		s = (s and s > 0) and s or false
		starts[id] = s
	end
	return s or nil
end

--- Is this item a quest item, by is:quest's one rule (Search/Filters/Items.lua: the game flags it, it's quest-class,
--- binds as a quest item, or starts a quest)? nil when the client hasn't loaded the item yet (its binding not known:
--- F.loading, the search made again once it is; not kept as "no").
function QI.IsQuestItem(id, e)
	local IS = ns.Filters and ns.Filters._ and ns.Filters._.IS
	if IS and IS.quest and IS.quest(e or { itemID = id, kind = "items" }) then return true end
	local info = C_Item and C_Item.GetItemInfo
	if info and Safe(info, id) == nil then
		local F = ns.Filters
		if F then F.loading = true end
		return nil
	end
	return false
end

local function Done(q)
	local f = (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) or rawget(_G, "IsQuestFlaggedCompleted")
	return f ~= nil and Safe(f, q) == true
end
local function InLog(q)
	local f = C_QuestLog and C_QuestLog.GetLogIndexForQuestID
	return f ~= nil and Num(Safe(f, q)) ~= nil
end

--- One quest's say about the item: "log" (in your log), "repeat" (repeatable or daily), "todo" (still to do),
--- "done" (turned in), "notyours" (not for your race, class or side), "shut" (can't be taken any more).
function QI.QuestState(q, memo)
	if InLog(q) then return "log" end
	-- (a daily or repeatable before "done": the game counts a daily done until the reset, review 1.10.6)
	local QR = ns.QuestRewards
	local r = QR and QR.Requires and QR.Requires(q)
	if r and (r.repeatable or r.daily) then return "repeat" end
	if Done(q) then return "done" end
	if QR and QR.ForYou and not QR.ForYou(q) then return "notyours" end
	local QA = ns.QuestAccess
	if QA and QA.Reasons then
		for _, why in ipairs(QA.Reasons(q, nil, memo)) do
			if QI.FOR_GOOD[why.what] then return "shut" end
		end
	end
	return "todo"
end
QI.NEEDED = { log = true, ["repeat"] = true, todo = true }

--- The verdict on an item you hold: { quests = { { id, state } }, needed = true | false }, or nil when Terminal can't
--- judge it (not a quest item, Questie's data not there, or no quest known for it).
function QI.Judge(id, e)
	if type(id) ~= "number" then return nil end
	local db = DB()
	if not (db and db.QueryItemSingle) then
		if QI.Loading() then local F = ns.Filters if F then F.loading = true end end -- (searched again once it's in)
		return nil
	end
	if keptFrom ~= db then kept, keptFrom, notQuest, starts = {}, db, {}, {} end
	if notQuest[id] then return nil end
	local v = kept[id]
	if v ~= nil then return v or nil end
	local related = Safe(db.QueryItemSingle, id, "relatedQuests")
	local start = QI.Starts(id)
	local ids, seen = {}, {}
	if start then ids[1] = start; seen[start] = true end
	for _, q in ipairs(type(related) == "table" and related or {}) do
		q = Num(q)
		if q and q > 0 and not seen[q] then seen[q] = true; ids[#ids + 1] = q end
	end
	if #ids == 0 then kept[id] = false return nil end -- (no quest known for it: until Questie's data changes)
	local isQuest = QI.IsQuestItem(id, e)
	if isQuest == nil then return nil end -- (the item not loaded yet: judged once it is)
	if not isQuest then
		notQuest[id] = true
		return nil
	end
	local memo, quests, needed = {}, {}, false
	for _, q in ipairs(ids) do
		local s = QI.QuestState(q, memo)
		quests[#quests + 1] = { id = q, state = s }
		if QI.NEEDED[s] then needed = true end
	end
	v = { quests = quests, needed = needed }
	kept[id] = v
	return v
end

local function ItemOf(e)
	local F = ns.Filters
	local id = F and F.ItemOf and F.ItemOf(e) or e.itemID
	if not id and e.kind == "bank" then id = rawget(e, "key") end
	return type(id) == "number" and id or nil
end
--- Yours: a bag row (@item) or your bank's (@bank); your alts' and the loot tables' aren't judged.
local MINE = { items = true, gear = true, consumables = true, mats = true, bank = true }
function QI.Unneeded(e)
	if not MINE[e.kind or ""] then return false end
	if rawget(e, "questID") then return false end -- (the game ties it to a quest in your log)
	local v = QI.Judge(ItemOf(e), e)
	return v ~= nil and not v.needed
end
function QI.Needed(e)
	if not MINE[e.kind or ""] then return false end
	if rawget(e, "questID") then return true end
	local v = QI.Judge(ItemOf(e), e)
	return v ~= nil and v.needed
end

local function QuestName(q)
	local db = DB()
	return (db and Str(Safe(db.QueryQuestSingle, q, "name"))) or ("#" .. tostring(q))
end
QI.SAY = { log = L["in your quest log"], ["repeat"] = L["repeatable"], todo = L["still to do"], done = L["done"],
	notyours = L["not for you"], shut = L["can't be taken any more"] }

--- The quests as a line: "Wanted: Hogger (done), The Collector (not for you)", at most four, then how many more.
function QI.QuestsSaid(v)
	local parts = {}
	for i, x in ipairs(v.quests) do
		if i > 4 then parts[#parts + 1] = L["and %d more"]:format(#v.quests - 4) break end
		parts[#parts + 1] = L["%s (%s)"]:format(QuestName(x.id), QI.SAY[x.state] or x.state)
	end
	return table.concat(parts, ", ")
end

--- A line under the tooltip of an item you hold (UI/Tooltip.lua): no longer needed, or still needed, and its quests.
function QI.TipLine(e, t)
	if not MINE[e.kind or ""] then return end
	if rawget(e, "questID") then return end -- (its quest in your log: the row says it already)
	local id = ItemOf(e)
	local v = id and QI.Judge(id, e)
	if not v then return end
	t:AddLine(" ")
	if v.needed then
		t:AddLine(L["Still needed: %s"]:format(QI.QuestsSaid(v)), 1, 0.82, 0, true)
	else
		t:AddLine(L["No longer needed: %s"]:format(QI.QuestsSaid(v)), 0.4, 1, 0.4, true)
	end
end

----------------------------------------------------------------------
-- "quest items i no longer need", "useless quest items", "quest items to delete", "my quest items"
----------------------------------------------------------------------

local QUEST = { quest = true, quests = true }
local ITEM = { item = true, items = true, stuff = true, junk = true }
local GONE = { dont = "gone", no = "gone", longer = "gone", useless = "gone", unneeded = "gone", unnecessary = "gone",
	old = "gone", finished = "gone", completed = "gone", done = "gone", leftover = "gone", leftovers = "gone",
	obsolete = "gone", delete = "gone", destroy = "gone", throw = "gone", toss = "gone", clean = "gone", cleanup = "gone",
	trash = "gone", away = "gone", rid = "gone", dead = "gone", outdated = "gone",
	still = "needed", needed = "needed", keep = "needed", need = "needed", needs = "needed", ["not"] = "gone" }
-- ("no longer", "do not need": its own words, not the search's "not": ns.QuestionText's allow)
local ALLOW = { no = true, ["not"] = true }
local ASK = { i = true, im = true, ["do"] = true, the = true, a = true, an = true, to = true, where = true, are = true,
	is = true, what = true, which = true, show = true, list = true, me = true, of = true, ["for"] = true, ["in"] = true,
	at = true, can = true, all = true, my = true, any = true, from = true, bags = true, bag = true,
	bank = true, inventory = true, get = true, up = true, that = true, these = true, those = true, have = true, ive = true,
	got = true, should = true, could = true, out = true, use = true, using = true, anymore = true, more = true }

--- The question: { gone (no longer needed) | needed }, or nil. Every word must be one of its own.
function QI.Question(text)
	local t = ns.QuestionText(text, ALLOW)
	if not t then return nil end
	local quest, item, q = false, false, {}
	for w in t:gmatch("%S+") do
		if QUEST[w] then quest = true
		elseif ITEM[w] then item = true
		elseif GONE[w] then q[GONE[w]] = true
		elseif not ASK[w] then return nil end
	end
	if not (quest and item) then return nil end
	if q.needed and not q.gone then q.needed = true else q.needed = nil end
	-- ("my quest items": every quest item judged, both kinds; "useless quest items": the ones you don't need)
	if not q.gone and not q.needed then q.all = true end
	return q
end

local function Kinds() return ns.providers.bank and "@item @bank" or "@item" end

function QI.Line(q)
	q = q or {}
	if q.all then return Kinds() .. " is:quest sort:name " end
	return Kinds() .. (q.needed and " is:needed" or " is:unneeded") .. " sort:name "
end
QI.ToAdvanced = QI.Line

local function Items(n) return (n == 1 and L["%d item"] or L["%d items"]):format(n) end
function QI.Footer(q, rows)
	if not DB() then return NoData() end
	local n = #(rows or {})
	local title = (q and q.all and L["Your quest items"]) or (q and q.needed and L["Quest items still needed"])
		or L["Quest items no longer needed: every quest they're for is done or shut to you"]
	-- (none: the None row says why, no "0 items" beside it; QuestDrop.lua's footer words its own)
	if n == 0 then return title end
	return title .. ns.DETAIL_SEP .. Items(n)
end

function QI.None(q)
	if not DB() then return { ns.NoteRow(NoData()) } end
	if q and q.needed then return { ns.NoteRow(L["No quest item you hold is still needed"]) } end
	return { ns.NoteRow(L["No quest item you hold is left over: each is still needed, or Terminal can't tell"]) }
end
