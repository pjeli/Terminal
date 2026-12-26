local ns = select(2, ...)
local L = ns.L

-- Quest items you no longer need (1.10.4, the player's pick from the 2026-12-01 addon survey: "quest items i no longer
-- need would be huge"). A quest item in your bags or bank is judged by every quest QuestieDB ties it to: the quests
-- that need it (its item's relatedQuests, and every quest that asks for it: QI.Asking) and the one it starts (startQuest).
-- It's no longer needed when each of them is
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
-- Any item's quests (1.15.7, "what quest needs wool cloth"): the `quests` link of the chains, at the end of this file.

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
	f:SetScript("OnEvent", function()
		kept = {}
		-- (a chain's quests say where you stand on each: made again while Terminal stays open)
		if ns.Pipes and ns.Pipes.ClearSteps then ns.Pipes.ClearSteps() end
	end)
	QI._frame = f -- (tests)
end

-- Which quests ask for each item (1.15.7): an item's own list of them, relatedQuests, has only a few of them (Wool Cloth's
-- has 2 of its 10; of 4,600 ties 4,000 are missing), so every quest's objectives and the items it has you gather are read
-- once, a slice a frame, when Questie's quests are in: item -> its quests.
local asking -- { list = the quests read, by = { [item] = { quest ids } }, busy }
function QI.WarmAsking(list)
	local I, db = ns.Integrations, DB()
	if not (I and I.RunSliced and db and db.QueryQuestSingle and type(list) == "table") then return end
	if asking and asking.list == list then return end
	local a = { list = list, by = {}, busy = true }
	asking = a
	local function Put(item, q)
		item = Num(item)
		if not item then return end
		local t = a.by[item]
		if not t then t = {}; a.by[item] = t end
		if t[#t] ~= q then t[#t + 1] = q end
	end
	I.RunSliced("quests: the items they ask for", #list, function(i)
		local q = asking == a and rawget(list[i], "key")
		if not q then return end
		-- (objectives: creatures, objects, items { { id, text } ... }, ...)
		local objs = Safe(db.QueryQuestSingle, q, "objectives")
		for _, it in ipairs(type(objs) == "table" and type(objs[3]) == "table" and objs[3] or {}) do Put(type(it) == "table" and it[1] or it, q) end
		local src = Safe(db.QueryQuestSingle, q, "requiredSourceItems")
		for _, it in ipairs(type(src) == "table" and src or {}) do Put(it, q) end
	end, function()
		if asking ~= a then return end
		a.busy = nil
		kept = {} -- (judged without it)
		if ns.UI and ns.UI:IsShown() and ns.UI.RetryWhenLoaded and ns.UI.edit then ns.UI:RetryWhenLoaded(ns.UI.edit:GetText()) end
	end)
end
ns:AfterWarm("questie", QI.WarmAsking)
function QI.ForgetAsking() asking = nil end -- (tests)
--- The quests asking for an item (quest ids, {} none), and whether they're still being read (nil, true: asked again once
--- they are). Without Questie's quests: {}.
function QI.Asking(id)
	local I = ns.Integrations
	local list = I and I.qdb and I.qdb.list
	-- (Questie there, its quests not in yet: they come after its NPCs, a while after login; the item's own list alone has
	-- too few, and called items no longer needed: review 1.15.19)
	if not list then
		if ns.providers.questie then return nil, true end
		return {}, false
	end
	if not asking or asking.list ~= list then QI.WarmAsking(list) end
	if not asking then return {}, false end
	if asking.busy then return nil, true end
	return asking.by[id] or {}, false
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

--- Every quest Questie ties an item to: their ids, the one it starts first; that one (or nil); true when the rest are
--- still being read.
function QI.QuestsOf(id)
	local db = DB()
	if not (db and db.QueryItemSingle) then return {}, nil, QI.Loading() end
	local start = QI.Starts(id)
	local ids, seen = {}, {}
	if start then ids[1] = start; seen[start] = true end
	local ask, reading = QI.Asking(id)
	for _, list in ipairs({ Safe(db.QueryItemSingle, id, "relatedQuests") or false, ask or false }) do
		for _, q in ipairs(type(list) == "table" and list or {}) do
			q = Num(q)
			if q and q > 0 and not seen[q] then seen[q] = true; ids[#ids + 1] = q end
		end
	end
	return ids, start, reading
end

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
	local ids, _, reading = QI.QuestsOf(id)
	-- (some of its quests alone could call it no longer needed: judged once they're all in)
	if reading then local F = ns.Filters if F then F.loading = true end return nil end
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

----------------------------------------------------------------------
-- An item's quests (1.15.7): "what quest needs wool cloth", "wool cloth > quests": those that ask for it and the one it
-- starts, those in your log first, then those you can still do; each says where you stand. "what uses wool cloth" lists
-- the ones asking for it after the crafts. An NPC's (1.15.8): "what quests does marshal dughan give".
----------------------------------------------------------------------

local P = ns.Pipes
QI.ORDER = { log = 1, todo = 2, ["repeat"] = 2, done = 3, shut = 4, notyours = 5 }
-- (said beside the row's own "in log", "done")
local STATE_SAID = { ["repeat"] = true, notyours = true, shut = true }

local function Loading() -- (still being read: the search made again once they're in)
	P.loading = true
	if ns.Filters then ns.Filters.loading = true end
end

-- quests ({ quest id, what it is to the thing asked about }) as rows, the ones to do first
local function Rows(quests)
	local I = ns.Integrations
	local memo, list = {}, {}
	for i, x in ipairs(quests) do
		local row = I and I.QuestRow and I.QuestRow(x[1])
		if row then
			local s = QI.QuestState(x[1], memo)
			local d = row.detail
			list[#list + 1] = { i = i, o = QI.ORDER[s] or 2, row = P.View(row, ns.Join(ns.DETAIL_SEP, x[2], STATE_SAID[s] and QI.SAY[s],
				d ~= "" and d or nil)) }
		end
	end
	table.sort(list, function(a, b) if a.o ~= b.o then return a.o < b.o end return a.i < b.i end)
	local out = {}
	for k, x in ipairs(list) do out[k] = x.row end
	return out
end
--- An item's quests as rows: how each stands to it (`asked`: only those asking for it).
function QI.QuestRows(id, asked)
	local ids, start, reading = QI.QuestsOf(id)
	if reading then Loading() end
	local quests = {}
	for _, q in ipairs(ids) do
		if q ~= start then quests[#quests + 1] = { q, L["A quest needs it"] }
		elseif not asked then quests[#quests + 1] = { q, L["It starts this quest"] } end
	end
	return Rows(quests)
end
--- An NPC's quests ("what quests does marshal dughan give", 1.15.8): { quest id, ... } he gives, and those only turned
--- in to him.
function QI.QuestsOfNpc(id)
	local db = DB()
	local function Of(field)
		local list = type(id) == "number" and db and db.QueryNPCSingle and Safe(db.QueryNPCSingle, id, field)
		return type(list) == "table" and list or {}
	end
	local gives, takes, mine = Of("questStarts"), {}, {}
	for _, q in ipairs(gives) do mine[q] = true end
	for _, q in ipairs(Of("questEnds")) do if not mine[q] then takes[#takes + 1] = q end end
	return gives, takes
end
function QI.NpcQuestRows(id)
	local quests = {}
	local gives, takes = QI.QuestsOfNpc(id)
	for _, q in ipairs(gives) do quests[#quests + 1] = { q, L["Gives it"] } end
	for _, q in ipairs(takes) do quests[#quests + 1] = { q, L["Turned in here"] } end
	return Rows(quests)
end

local function On() return ns.providers.questie ~= nil end
local function RowsOf(rows, asked)
	local out = {}
	for _, e in ipairs(rows) do
		for _, r in ipairs(QI.QuestRows(P.ItemOf(e), asked)) do
			if #out >= P.MAX_OUT then return out end
			out[#out + 1] = r
		end
	end
	return out
end
if P and ns.RegisterRelation then
	--- Do these (lowercase) words name an item, whole, that a quest needs or that starts one? (the phrases': "quests that
	--- need a raid", "quests from stormwind" name none and stay what they are)
	function P.QuestItemNamed(what)
		local F = ns.Filters
		if not (On() and F and F.QuestieItemIds) then return false end
		-- (the phrase took a leading article off, a name may begin with one: "An Unsent Letter")
		for _, article in ipairs({ "", unpack(P.ARTICLES) }) do
			for _, id in ipairs(F.QuestieItemIds(article .. what)) do
				local ids, _, reading = QI.QuestsOf(id)
				if reading then F.loading = true end
				if #ids > 0 then return true end
			end
		end
		return false
	end
	ns:RegisterRelation("quests", {
		aliases = { "quest", "neededby", "neededfor" },
		desc = L["the quests that need an item, and the one it starts (Questie)"],
		available = On, addon = "Questie",
		applies = function(e)
			local id = P.ItemOf(e)
			if not id then return false end
			local ids, _, reading = QI.QuestsOf(id)
			if reading then Loading() end
			return reading or #ids > 0
		end,
		run = function(rows) return RowsOf(rows) end,
	})
	-- an NPC's: "what quests does marshal dughan give", "marshal dughan > quests" (1.15.8)
	local function NpcOf(e) return e.kind == "npc" and (e.npcID or rawget(e, "key")) or nil end
	-- (every NPC of the name: Forever has several Muln Earthfurys, the first of them with no quest: review 1.15.19)
	local function GiversNamed(what)
		local I, ids = ns.Integrations, {}
		for _, id in ipairs(On() and I and I.NpcIdsNamed and I.NpcIdsNamed(what) or {}) do
			local gives, takes = QI.QuestsOfNpc(id)
			if #gives > 0 or #takes > 0 then ids[#ids + 1] = id end
		end
		return ids
	end
	--- Do these (lowercase) words name an NPC, whole, who gives or takes a quest?
	function P.QuestGiverNamed(what) return #GiversNamed(what) > 0 end
	ns:RegisterRelation("quests", {
		aliases = {}, desc = L["the quests an NPC gives and takes (Questie)"], available = On, addon = "Questie",
		-- (his whole name, before any item that has it in its own; no NPC list built for it)
		seedExact = function(name)
			local out = {}
			for _, id in ipairs(GiversNamed(name)) do out[#out + 1] = ns.Integrations.NpcRow and ns.Integrations.NpcRow(id) or nil end
			return out[1] and out or nil
		end,
		applies = function(e)
			local id = NpcOf(e)
			if not id then return false end
			local gives, takes = QI.QuestsOfNpc(id)
			return #gives > 0 or #takes > 0
		end,
		run = function(rows)
			local out, seen = {}, {}
			for _, e in ipairs(rows) do
				for _, r in ipairs(QI.NpcQuestRows(NpcOf(e))) do
					if #out >= P.MAX_OUT then return out end
					if not seen[r.key] then seen[r.key] = true; out[#out + 1] = r end -- (two of one name share some)
				end
			end
			return out
		end,
	})
	-- "what uses wool cloth": the quests asking for it too, after what's made of it
	ns:RegisterRelation("uses", {
		aliases = {}, desc = L["what it goes into"], available = On, addon = "Questie",
		applies = function(e) return P.ItemOf(e) ~= nil end,
		run = function(rows) return RowsOf(rows, true) end,
	})
end
