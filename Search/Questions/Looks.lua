-- Looks (appearances) you don't have yet (1.16.13, the player's pick from the 2026-12-29 addon survey). WoW Forever keeps
-- the looks you collect (Collections, Appearances) but its own window shows only those you have (Blizzard_Collections'
-- Camelot files: "In Camelot we dont want to show uncollected appearances"), so nothing says what a dungeon still has for
-- you.
--   is:newlook   an item whose look you don't have and your class can collect: loot, your bags and bank, rewards...
--   "looks i'm missing from scarlet monastery", "uncollected appearances in my bags", "missing transmog",
--   "which dungeon has the most looks i'm missing"   (LK.Question)
-- Only the game's own answers (C_TransmogCollection), asked at runtime: another item of the same look counts as having it.

local ns = select(2, ...)
local L = ns.L
local F = ns.Filters
local Safe, Num, Bool, Readable = ns.Safe, ns.Num, ns.Bool, ns.Readable

local LK = {}
ns.Looks = LK

--- Can the game be asked (this client has the collection)?
function LK.On()
	local T = _G.C_TransmogCollection
	return T ~= nil and T.GetItemInfo ~= nil and (T.GetAppearanceInfoBySource ~= nil or T.PlayerHasTransmogItemModifiedAppearance ~= nil)
end

-- what has no look of its own to collect
local NONE = { INVTYPE_NECK = true, INVTYPE_FINGER = true, INVTYPE_TRINKET = true, INVTYPE_BAG = true, INVTYPE_AMMO = true, INVTYPE_QUIVER = true,
	INVTYPE_RELIC = true, INVTYPE_NON_EQUIP = true, INVTYPE_NON_EQUIP_IGNORE = true, [""] = true }

--- Do you have a look, by the source (item) it was asked of?
local function Have(T, visual, source, info)
	if info then return Bool(info.appearanceIsCollected) end
	local has = T.PlayerHasTransmogItemModifiedAppearance
	if not has then return false end
	if Bool(Safe(has, source)) then return true end
	-- (another item of the same look)
	for _, other in ipairs(Readable(T.GetAllAppearanceSources and Safe(T.GetAllAppearanceSources, visual)) or {}) do
		if Num(other) and Bool(Safe(has, other)) then return true end
	end
	return false
end

local looks = {} -- [item] = is its look one you don't have
local early = {} -- [item] = shown before the item was in (your class isn't known to be able to collect it yet)
-- (an item not in: asked for, F.ITEM_ASK a search, which runs again once it is; true: may be judged now)
local function In(id)
	local was = F.loading
	F.loading = nil
	local may = F.MayAsk(id)
	local waits = F.loading
	F.loading = was or waits
	if may and waits then Safe(C_Item and C_Item.RequestLoadItemDataByID, id) end
	return not waits
end
--- Is this item's look one you don't have, and your class can collect? nil when it can't be told yet (F.loading then: the
--- search runs again once the item is in).
function LK.New(id)
	if type(id) ~= "number" or not LK.On() then return false end
	local was = looks[id]
	if was ~= nil then return was end
	if early[id] then
		if not In(id) then return true end -- (not asked of the collection again on every key)
		early[id] = nil
	end
	local T = _G.C_TransmogCollection
	local instant = C_Item and C_Item.GetItemInfoInstant
	local iid, _, _, loc, _, class = Safe(instant, id)
	if iid == id and (NONE[loc] or (Num(class) and class ~= 2 and class ~= 4)) then looks[id] = false return false end
	local visual, source = Safe(T.GetItemInfo, id)
	if not (Num(visual) and Num(source)) then
		if not In(id) then return nil end
		looks[id] = false -- (the item is in, and has no look)
		return false
	end
	local info = Readable(T.GetAppearanceInfoBySource and Safe(T.GetAppearanceInfoBySource, source))
	if Have(T, visual, source, info) then looks[id] = false return false end
	-- a class's own: another's armor isn't yours to collect
	if info and info.isAnySourceValidForPlayer ~= nil and not Bool(info.isAnySourceValidForPlayer) then looks[id] = false return false end
	if T.PlayerCanCollectSource then
		local known, can = Safe(T.PlayerCanCollectSource, source)
		if Bool(known) then looks[id] = Bool(can) return looks[id] end
		-- (the item isn't loaded: some item of this look is your class's, so it's shown meanwhile; with nothing said at all
		-- it's waited for)
		In(id)
		if not info then return nil end
		early[id] = true
	end
	return true
end
function LK.Forget() looks, early = {}, {} end

local watch = CreateFrame("Frame")
for _, ev in ipairs({ "TRANSMOG_COLLECTION_UPDATED", "TRANSMOG_COLLECTION_SOURCE_ADDED", "TRANSMOG_COLLECTION_SOURCE_REMOVED" }) do
	pcall(watch.RegisterEvent, watch, ev)
end
watch:SetScript("OnEvent", function()
	if next(looks) == nil and next(early) == nil then return end
	LK.Forget()
	ns.entriesGen = ns.entriesGen + 1 -- (a search narrowed from the last one judged by the old answers)
end)
LK.watch = watch -- (tests)

do
	local ON = { "loot", "items", "gear", "bank", "stored", "lootlog", "reputation", "bis", "itemset", "auctions", "buyback", "recipes" }
	F._.IS.newlook = function(e)
		local id = F.ItemOf(e)
		return id ~= nil and LK.New(id) == true
	end
	F.VALUES.is[#F.VALUES.is + 1], F.APPLIES.is.newlook = "newlook", ON
	F.HELP[#F.HELP + 1] = { "is:newlook", L["@loot and the lists of items: gear whose look (appearance) you don't have yet and your class can collect; @loot is:newlook | group by dungeon: how many each dungeon has"] }
end

----------------------------------------------------------------------
-- In plain words
----------------------------------------------------------------------

local function Words(s) local t = {} for w in s:gmatch("%S+") do t[w] = true end return t end
local LOOK = Words("transmog transmogs tmog mog mogs xmog appearance appearances looks")
local ONE = Words("look skin skins") -- (one of these right after a word of LACK, "missing look"; "i need to look at my quests" isn't)
local LACK = Words("missing miss lack lacking uncollected new need unlearned dont havent didnt without uncollect unowned unknown")
local FILL = Words([[what whats which is are am i im ive me my do does did the a an of in inside at on for to that this these can could be have has had got get
	getting not collect collected collecting learned learnt learn unlocked yet still items item gear drops drop dropped loot any all show list find
	where how many with there theres it its their whose from left some you your see count by per each every]])
local MOST = Words("most")
local BY = { dungeon = "dungeon", dungeons = "dungeon", raid = "raid", raids = "raid", instance = "instance", instances = "instance", boss = "boss", bosses = "boss" }
local MINE = { bags = "@item in:bags", bag = "@item in:bags", inventory = "@item in:bags", bank = "@bank" }

--- The question: { by = "dungeon", mine = "@item in:bags", rest = "scarlet monastery" }, or nil.
function LK.Question(text)
	local t = ns.QuestionText(text)
	if not t then return nil end
	local look, lack, most, by, q = false, false, false, nil, {}
	local rest, before = {}, nil
	-- ("by boss", "which boss in ... has the most": counted by it, in a place too)
	local each = (" " .. t):find(" by ") or (" " .. t):find(" per ") or (" " .. t):find(" each ") or (" " .. t):find(" which ")
	for w in t:gmatch("%S+") do
		if LOOK[w] or (ONE[w] and LACK[before or ""]) then look = true
		elseif LACK[w] then lack = true
		elseif MOST[w] then most = true
		elseif BY[w] then by = BY[w]
		elseif MINE[w] then q.mine = MINE[w]
		elseif not FILL[w] then rest[#rest + 1] = w end
		before = w
	end
	lack = lack or t:find("left to %a+") ~= nil -- ("transmogs left to collect in scholomance")
	if not (look and lack) then return nil end
	-- ("a new look for my bars", "look for new mail": a look, or a skin, of something else)
	if (" " .. t .. " "):find(" look for ", 1, true) or (" " .. t .. " "):find(" new skins? ") then return nil end
	q.by = by or (most and "dungeon") or nil
	q.each = (each or most) and q.by or nil
	q.rest = table.concat(rest, " ")
	return q
end
function LK.Line(q)
	if q.mine then return q.mine .. " is:newlook " .. (q.rest ~= "" and q.rest .. " " or "") end
	if q.rest ~= "" then
		-- (the place, the boss, the kind of item, as "loot from ..." reads them)
		local line = ns.QueryToAdvanced("loot from " .. q.rest)
		local each = q.each and "| group by " .. q.each .. " " or ""
		if type(line) == "string" and line:find("^@loot%s") and not line:find("|", 1, true) then return line:gsub("%s*$", "") .. " is:newlook " .. each end
		return "@loot " .. q.rest .. " is:newlook " .. each
	end
	return "@loot is:newlook | group by " .. (q.by or "dungeon") .. " "
end
function LK.Footer() return L["Looks you don't have yet, of those your class can collect"] end
function LK.None()
	return { ns.NoteRow(not LK.On() and L["The game doesn't say which looks you have"] or L["No look you're missing there"]) }
end
