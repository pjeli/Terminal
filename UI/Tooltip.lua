local ns = select(2, ...)

-- The selected row's tooltip (TerminalTooltip) beside the terminal: the entry's own drawing, its link or its tip
-- text; an item or spell the client hasn't loaded yet is drawn again once its data comes. Split out of UI.lua.

local UI = ns.UI
local Theme = ns.Theme
local L = ns.L

-- The terminal's own tooltip. GameTooltip would also pop up the game's "Equipped"
-- comparison tooltips for gear, and those land on top of the terminal (an upgrade's comparison is in this one:
-- Compare, below).
local tip
local function Tip()
	if not tip then
		tip = CreateFrame("GameTooltip", "TerminalTooltip", UIParent, "GameTooltipTemplate")
		tip.supportsItemComparison = false -- a finder shows the thing, not "if you replace this..."
		tip:SetFrameStrata("TOOLTIP")
		if ns.Zen then ns.Zen.Made(tip) end -- (made while .zen has the interface faded: kept up, Zen.lua)
	end
	return tip
end

-- the game's comparison tooltips: the tooltip's own list, else the global pair
local SHOPPING = { "ShoppingTooltip1", "ShoppingTooltip2" }
local function Shopping(t, i)
	local own = t.shoppingTooltips
	return own and own[i] or _G[SHOPPING[i]]
end
-- (only one shown for Terminal's tooltip: the global pair is GameTooltip's too, the comparison it shows for gear
-- hovered in your bags; hiding those hid it, and ran their OnHide from Terminal's code)
local function HideComparisons(t)
	for i = 1, 2 do
		local s = Shopping(t, i)
		if s and s.Hide and s.GetOwner and s.IsShown and s:IsShown() then
			local ok, owner = pcall(s.GetOwner, s)
			if ok and not ns.Secret(owner) and owner == t then s:Hide() end
		end
	end
end

-- An upgrade's comparison: what the game would compare the item with (C_TooltipComparison.GetItemComparisonInfo: the
-- piece you wear there; both rings, both trinkets; both hands for a two-hander) and its stat changes as the game words
-- them (GetItemComparisonDelta: "+5 Strength", "-4 Agility"), a part for each piece, named. Whether it's an upgrade at
-- all stays Terminal's (Upgrades.lua: your class's stats weighed). Neither call is kept from addons, in combat or out,
-- and nothing of the game's interface is shown.
local function ItemName(item)
	local key = item.guid or item.hyperlink
	local ok, name = pcall(C_Item.GetItemNameByID, key)
	if not ok or type(name) ~= "string" or ns.Secret(name) or name == "" then return nil end
	local okQ, q = pcall(C_Item.GetItemQualityByID, key)
	local hex = okQ and type(q) == "number" and ns.QualityHex and ns.QualityHex(q)
	return hex and ("|c" .. hex:gsub("^|c", "") .. name .. "|r") or name
end
--- The game's comparison of the item with what you wear, added to the tooltip (true), or nothing to add (false: the
--- calls missing, the item not one the game compares, nothing worn there).
local function Compare(t, link)
	local TC = C_TooltipComparison
	if not (TC and TC.GetItemComparisonInfo and TC.GetItemComparisonDelta) or type(link) ~= "string" then return false end
	local item = { hyperlink = link }
	local ok, info = pcall(TC.GetItemComparisonInfo, item)
	if not ok then return false end
	if type(info) ~= "table" or type(info.item) ~= "table" then return false, "nothing" end -- (nothing worn there)
	local M = Enum and Enum.TooltipComparisonMethod or {}
	local method = info.method or M.Single or 0
	local single = method == (M.Single or 0)
	local paired = method == (M.WithBagMainHandItem or 2) or method == (M.WithBagOffHandItem or 3)
	local more = type(info.additionalItems) == "table" and info.additionalItems[1] or nil
	-- (one piece; or two to choose from, each its own part: the rings; or a pair taken together: both hands)
	local pieces = { info.item }
	if single and more then pieces[2] = more end
	local any = false
	for _, worn in ipairs(pieces) do
		local okD, lines = pcall(TC.GetItemComparisonDelta, item, worn, (not single) and more or nil, paired)
		if okD and type(lines) == "table" and #lines > 0 then
			local name = ItemName(worn)
			local head = (not single and method == (M.WithBothHands or 1) and _G.ITEM_DELTA_MULTIPLE_COMPARISON_DESCRIPTION)
				or (name and L["Over %s:"]:format(name)) or _G.ITEM_DELTA_DESCRIPTION or "?"
			t:AddLine(" ")
			t:AddLine(head, 1, 0.82, 0, true)
			for _, l in ipairs(lines) do
				if type(l) == "string" and not ns.Secret(l) then t:AddLine(l, 1, 1, 1, true) end
			end
			any = true
		end
	end
	return any
end

--- Is the item something worn (gear: its slot type, by the client's own item data)?
local function Wearable(id)
	id = tonumber(id)
	if not (id and C_Item and C_Item.GetItemInfoInstant) then return false end
	local ok, _, _, _, loc = pcall(C_Item.GetItemInfoInstant, id)
	return ok and type(loc) == "string" and loc ~= "" and loc ~= "INVTYPE_NON_EQUIP" and loc ~= "INVTYPE_NON_EQUIP_IGNORE"
end

--- An item's link as the game names it, else "item:<id>" (the game takes either).
local function ItemLink(id) return ns.ItemLink(id) or ("item:" .. id) end

-- What a recipe makes, in a second tooltip under the row's (1.11.3, the player: "if I am looking up a recipe I don't
-- have, I should be able to see a side tooltip of the item it would craft ... in a 2nd tooltip popout below the one here
-- with requirements and recipe source"): a recipe you know or don't, a recipe item (Plans: ...), and every row of
-- "where to learn <it>" (its chain's pipeMade, ChainRun.lua). The item drawn by the game, waited for when not loaded.
local made
local function MadeTip()
	if not made then
		made = CreateFrame("GameTooltip", "TerminalTooltipMade", UIParent, "GameTooltipTemplate")
		made.supportsItemComparison = false
		made:SetFrameStrata("TOOLTIP")
		if ns.Zen then ns.Zen.Made(made) end
	end
	return made
end
UI.MadeTip = MadeTip -- (tests)
local RECIPE_CLASS = 9 -- (Enum.ItemClass.Recipe)

--- The item the row's recipe makes, or nil: its chain's, a recipe's, a recipe item's.
function UI.MadeItemOf(e)
	if type(e) ~= "table" or e.noActivate then return nil end
	local m = tonumber(e.pipeMade)
	if m then return m end
	local P = ns.Pipes
	if not (P and P.MadeItem) then return nil end
	if e.kind == "missing" or e.kind == "recipes" then return tonumber((P.MadeItem(e))) end
	-- (a recipe item: its class, read without loading it, before asking AtlasLoot)
	local id = tonumber(e.itemID)
	if id and C_Item and C_Item.GetItemInfoInstant then
		local ok, _, _, _, _, _, class = pcall(C_Item.GetItemInfoInstant, id)
		if ok and class == RECIPE_CLASS then return tonumber((P.MadeItem(e))) end
	end
	return nil
end

function UI.HideMadeTip()
	if made then made:Hide(); made.forID, made.entry = nil, nil end
end

UI.MADE_RETRY, UI.MADE_TRIES = 0.5, 8

-- Match the terminal: same background and border (light themes keep the game's dark tooltip,
-- since item text is drawn for a dark background).
local function StyleTip(t)
	local th = Theme.Get()
	local r, g, b, a = 0.06, 0.06, 0.1, 0.95
	local br, bg, bb = Theme.RGB(th.border)
	if not Theme.IsLight() then
		r, g, b = Theme.RGB(th.bg)
		a = math.max(0.92, th.bgAlpha)
	end
	local nine = t.NineSlice
	if type(nine) == "table" and nine.SetCenterColor then
		pcall(nine.SetCenterColor, nine, r, g, b, a)
		pcall(nine.SetBorderColor, nine, br, bg, bb, 1)
	elseif t.SetBackdropColor then
		pcall(t.SetBackdropColor, t, r, g, b, a)
		pcall(t.SetBackdropBorderColor, t, br, bg, bb, 1)
	end
end

--- Is there room for the tooltip right of the terminal? (Errors while the frame isn't placed yet: PlaceTip's pcall.)
local function RoomRight()
	local frame = UI.frame
	local scale = frame:GetEffectiveScale()
	local right = frame:GetRight() * scale
	local screen = UIParent:GetRight() * UIParent:GetEffectiveScale()
	return screen - right > 330 * UIParent:GetEffectiveScale()
end

-- Beside the terminal, on whichever side has room.
local function PlaceTip(t)
	local frame = UI.frame
	t:ClearAllPoints()
	local ok, roomRight = pcall(RoomRight)
	if ok and roomRight == false then
		t:SetPoint("TOPRIGHT", frame, "TOPLEFT", -6, 0)
	else
		t:SetPoint("TOPLEFT", frame, "TOPRIGHT", 6, 0)
	end
end

UI.PlaceTip = PlaceTip -- (a prompt badge's pop-out takes this same place: Prompt.lua)

--- Whether tooltip `t` has item `id` in it already, below its first line: a recipe item's, which the game may draw with
--- the item it makes inside (1.11.4, release review: not twice). By its name on a line of its own.
local function TipHasItem(t, id)
	local ok, name = pcall(C_Item.GetItemNameByID, id)
	if not ok or type(name) ~= "string" or name == "" or ns.Secret(name) then return false end
	local base, n = t:GetName(), t:NumLines()
	if type(base) ~= "string" or type(n) ~= "number" then return false end
	for i = 2, n do
		local fs = _G[base .. "TextLeft" .. i]
		local s = fs and fs:GetText()
		if type(s) == "string" and not ns.Secret(s) and s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") == name then return true end
	end
	return false
end
UI.TipHasItem = TipHasItem -- (tests)

--- The second tooltip for `e`, under `t` (the row's, shown): the item its recipe makes, unless `t` shows that item already.
--- `alone`: the row has no tooltip of its own (a chest a recipe is found in): it takes the first one's place.
local function ShowMade(t, e, shownID, alone)
	local id = UI.MadeItemOf(e)
	if not id or id == shownID or (not alone and TipHasItem(t, id)) then UI.HideMadeTip() return end
	local m = MadeTip()
	m:SetOwner(UI.frame, "ANCHOR_NONE")
	m:ClearAllPoints()
	if alone then PlaceTip(m) else m:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -4) end
	if not pcall(m.SetHyperlink, m, ItemLink(id)) then UI.HideMadeTip() return end
	m:AddLine(" ")
	m:AddLine(L["What the recipe makes"], 0.6, 0.6, 0.6)
	m.forID, m.entry = id, e
	m:Show()
	-- (no room under the row's, near the bottom of the screen: beside it, away from the terminal; 1.11.4)
	local bottom, h = t:GetBottom(), m:GetHeight()
	if not alone and type(bottom) == "number" and type(h) == "number" and bottom - 4 - h < 0 then
		m:ClearAllPoints()
		local ok, roomRight = pcall(RoomRight)
		if ok and roomRight == false then m:SetPoint("TOPRIGHT", t, "TOPLEFT", -4, 0)
		else m:SetPoint("TOPLEFT", t, "TOPRIGHT", 4, 0) end
	end
	StyleTip(m)
	-- (not loaded yet: "Retrieving item information" until it is; drawn again then, while it's the row's)
	if UI.ItemCached and not UI.ItemCached(id) then
		if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
		local tries = 0
		local function Again()
			if not (made and made.entry == e and made.forID == id and made:IsShown()) then return end
			tries = tries + 1
			if UI.ItemCached(id) then ShowMade(t, e, shownID, alone) return end
			if tries < UI.MADE_TRIES then C_Timer.After(UI.MADE_RETRY, Again) end
		end
		C_Timer.After(UI.MADE_RETRY, Again)
	end
end

function UI:UpdateTooltip()
	local frame = UI.frame
	local t = Tip()
	local e = UI:IsShown() and UI.results[UI.sel] or nil
	-- the row menu is up: no tooltip (both sit beside the terminal, on top of each other); nor while the pointer is on
	-- the bar's send button, whose own says what it does (Bar.lua)
	if UI:MenuShown() or (ns.Bar and ns.Bar.tipUp) or UI.badgeTipUp then e = nil end
	-- the same row still selected and its tooltip still up: nothing to redraw (only kept beside the
	-- terminal, which may have been dragged)
	if e and t.entry == e and t:IsShown() then PlaceTip(t) return end
	-- (the same row with nothing to show: worked out once, not on every keystroke and every frame of a spread search.
	-- Redraw and ForgetTooltip clear it. What its recipe makes, shown alone in its place, stays: 1.11.4, it went at the
	-- next redraw)
	if e and t.noneFor == e then return end
	UI.HideMadeTip()
	t.noneFor = nil
	t:Hide()
	HideComparisons(t)
	t.entry = nil
	UI.StopTipWait(t) -- (another row, or none: the last one's item isn't waited on)
	if not e or e.noActivate then t.noneFor = e return end
	-- entries may supply a link directly, or a function that builds it only when selected
	local link = e.link
	if not link and e.getLink then
		local ok, l = pcall(e.getLink, e)
		link = ok and l or nil
	end
	-- never a profession ("trade") link: showing one opens that profession's window, as clicking it does
	if type(link) == "string" and link:find("|Htrade:", 1, true) then link = nil end
	UI.PrefetchTips() -- (the spells of the rows on screen asked for now: their tooltips are ready when you get to them)
	if not (link or e.tip or e.tooltip) then
		-- asked for, and drawn once it's in
		UI.WaitForTipData(t, e, nil)
		t.noneFor = e -- (nothing yet: its data arriving draws it, Redraw)
		ShowMade(t, e, nil, true) -- (a recipe's source with nothing of its own to show: what the recipe makes, alone)
		return
	end
	t:SetOwner(frame, "ANCHOR_NONE")
	PlaceTip(t)
	local shown = false
	if e.tooltip then -- the entry draws its own (stored items: who has how many)
		shown = pcall(e.tooltip, e, t)
	end
	local drawnByRow = shown -- (the row's own drawing: a missing recipe's needs and sources)
	if link and not shown then
		shown = pcall(t.SetHyperlink, t, link)
	end
	if not shown and e.tip then
		t:SetText(e.name, 1, 1, 1)
		t:AddLine(e.tip, 0.8, 0.8, 0.8, true)
		shown = true
	end
	if shown then
		-- an upgrade the search weighed: said so, and the game's comparison beside it (Compare, above); a quest's: the
		-- reward that is one, compared. The item not loaded yet: waited for, then drawn again with it.
		local F = ns.Filters
		local cmpID, rewardName
		if F and F.UpgradeItem then cmpID, rewardName = F.UpgradeItem(e) end -- (both: "a and f" keeps only the first)
		-- (a row of a search that weighed upgrades whose verdict a background search has since dropped (it judged the
		-- same row again: the item let go meanwhile, or found otherwise), still on screen till F5: compared all the
		-- same)
		if not cmpID and F and F.fitMade and not e.slotId and Wearable(e.itemID) then cmpID = tonumber(e.itemID) end
		local cmpLink
		if cmpID then
			cmpLink = (rewardName and ItemLink(cmpID)) or (type(link) == "string" and link:find("item:", 1, true) and link) or ItemLink(cmpID)
			-- (no "an upgrade" line: the list is of upgrades already. A quest: which reward it is)
			if rewardName then
				t:AddLine(" ")
				t:AddLine(ItemName({ hyperlink = cmpLink }) or rewardName, 1, 0.82, 0, true)
			end
			if not UI.ItemReady(cmpID) then
				-- (waited for as long as the tooltip waits: then not said any more, nothing being waited for; release review)
				if not (UI.TipGaveUp and UI.TipGaveUp(cmpID)) then
					if not rewardName then t:AddLine(" ") end
					t:AddLine(L["Comparing once the game has the item..."], 0.6, 0.6, 0.6, true)
				end
			else
				local done, why = Compare(t, cmpLink)
				-- (nothing worn in its slot: the game has nothing to compare with; said, not left blank)
				if not done and why == "nothing" then
					t:AddLine(" ")
					t:AddLine(L["Nothing worn there to compare with"], 0.6, 0.6, 0.6, true)
				end
			end
		end
		-- the role it's an upgrade for (.weights: several picked; or Pawn's scale, when Pawn's judge: release review)
		local g = F and F.fitMade and F.GainOf and F.GainOf(e)
		if g and g.role and ((F.MyRoles and F.MyRoles()) or (F.PawnJudges and F.PawnJudges())) then
			t:AddLine(L["An upgrade for: %s"]:format(F.ROLE_SAY[g.role] or g.role), 0.25, 1, 0.25)
		end
		-- (its hit past your cap counted for nothing: said, as the game's comparison shows it all)
		if g and g.capped then
			t:AddLine(L["Hit past your cap counts for nothing here"], 0.6, 0.6, 0.6, true)
		end
		-- (judged by item level, one of them having no stats to weigh or not loaded: said, as the stats shown don't
		-- decide it)
		if g and (g.byLevel or (g.vs and g.vs[1] and g.vs[1].byLevel)) then
			t:AddLine(L["Judged by item level: one of them has no stats to compare, or they aren't loaded yet"], 0.6, 0.6, 0.6, true)
		end
		-- a spell's id: spells, talents, What's Training's spells
		local sid = ns.SpellIds and ns.SpellIds.Of(e)
		if sid then t:AddLine(L["Spell ID: %d"]:format(sid), 0.6, 0.6, 0.6) end
		-- (a list's own lines after the game's: a loot row's boss, Loot.lua's I.LootTipMore)
		if e.tipMore then pcall(e.tipMore, e, t) end
		-- (a quest item you hold: still needed, or no longer: Search/Questions/QuestItems.lua, 1.10.4)
		if ns.QuestItems then pcall(ns.QuestItems.TipLine, e, t) end
		t.entry = e
		t:Show()
		HideComparisons(t)
		StyleTip(t)
		UI.WaitForTipData(t, e, link, cmpID)
		-- (the item its recipe makes, under it; not when the row's tooltip is that item already)
		local shownID = not drawnByRow and type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
		ShowMade(t, e, shownID)
	end
end

-- An item the client hasn't loaded yet shows "Retrieving item information" and the tooltip never redraws itself (it
-- stayed so until you moved away and back). Its data arriving (GET_ITEM_INFO_RECEIVED / ITEM_DATA_LOAD_RESULT for that
-- id) redraws it; the server may drop an ask, so it's asked again every TIP_RETRY s, TIP_TRIES times. An item the
-- server says it doesn't have isn't asked for again for TIP_FAILED s (it answered at once, and every answer redrew and
-- asked again: an ask a few times a second while the row stayed selected). A spell is the same: its data or its text
-- not in yet (C_Spell.IsSpellDataCached false, or an empty C_Spell.GetSpellDescription) is asked for
-- (RequestLoadSpellData) and the tooltip drawn again once it is (SPELL_DATA_LOAD_RESULT / SPELL_TEXT_UPDATE for that
-- spell, or the same retries).
UI.TIP_RETRY, UI.TIP_TRIES, UI.TIP_FAILED = 0.6, 8, 60
do
	local waiter, waitGen, listening = nil, 0, nil
	local failed, failedN = {}, 0 -- "kind:id" -> when the server said it has no such item or spell
	-- (these events fire for everything in the game: heard only while a tooltip waits on one, and only its kind's)
	local EVENTS = {
		item = { "GET_ITEM_INFO_RECEIVED", "ITEM_DATA_LOAD_RESULT" },
		spell = { "SPELL_DATA_LOAD_RESULT", "SPELL_TEXT_UPDATE" },
	}
	local KIND_OF = {}
	for kind, list in pairs(EVENTS) do for _, ev in ipairs(list) do KIND_OF[ev] = kind end end
	local function Listen(kind) -- (nil: none)
		if not waiter or listening == kind then return end
		if listening then for _, ev in ipairs(EVENTS[listening]) do pcall(waiter.UnregisterEvent, waiter, ev) end end
		listening = kind
		if kind then for _, ev in ipairs(EVENTS[kind]) do pcall(waiter.RegisterEvent, waiter, ev) end end
	end
	--- What the tooltip shows that may still be loading: "item", id or "spell", id; nil for anything else. No link at
	--- all (a spell the client hasn't loaded gives none): the row's own spell.
	local function DataOfTip(e, link)
		local id = tonumber(e.itemID)
		if not id and type(link) == "string" then id = tonumber(link:match("item:(%d+)")) end
		if id then return "item", id end
		if type(link) == "string" then
			id = tonumber(link:match("spell:(%d+)"))
			if id then return "spell", id end
		elseif link == nil then
			id = tonumber(e.spellID)
			if id then return "spell", id end
		end
	end
	local ItemCached = UI.ItemCached
	local function SpellLoaded(id)
		local S = C_Spell
		if not S then return true end
		if S.IsSpellDataCached then
			local ok, yes = pcall(S.IsSpellDataCached, id)
			if ok and yes == false then return false end
		end
		if S.GetSpellDescription then
			local ok, d = pcall(S.GetSpellDescription, id)
			if ok and not ns.Secret(d) and d == "" then return false end -- (its text: asked for along with its data)
		end
		return true
	end
	local function Loaded(kind, id) if kind == "spell" then return SpellLoaded(id) end return ItemCached(id) end
	local function Ask(kind, id)
		if kind == "spell" then
			if C_Spell and C_Spell.RequestLoadSpellData then pcall(C_Spell.RequestLoadSpellData, id) end
		elseif C_Item and C_Item.RequestLoadItemDataByID then
			pcall(C_Item.RequestLoadItemDataByID, id)
		end
	end
	--- The tooltip drawn again for `e`: shown for it, or waited for with nothing to show yet (no link), while it's the
	--- row selected.
	local function Redraw(t, e)
		if not e then return false end
		if not (t.entry == e and t:IsShown()) and not (UI:IsShown() and UI.results[UI.sel] == e) then return false end
		t.entry, t.noneFor = nil, nil -- (the "same row, nothing to redraw" shortcuts must not skip it)
		UI:UpdateTooltip()
		return true
	end
	local function Now() return GetTime and GetTime() or 0 end
	--- No tooltip waits on anything any more (the tooltip hidden): nothing heard.
	function UI.StopTipWait(t)
		if t then t.waitID, t.waitKind, t.waitFor = nil, nil, nil end
		Listen(nil)
	end

	local function OnEvent(_, event, got, ok)
		local tt = Tip()
		local kind = KIND_OF[event]
		local e = tt.waitFor
		if not (kind and got and tt.waitKind == kind and tt.waitID == got and e) then return end
		if ok == false then -- (the server has no such item or spell: nothing more to wait for)
			if failedN > 500 then failed, failedN = {}, 0 end
			local k = kind .. ":" .. got
			if not failed[k] then failedN = failedN + 1 end
			failed[k] = Now()
			UI.StopTipWait(tt)
			return
		end
		if not Loaded(kind, got) then return end -- (not in yet: the timer keeps watching)
		UI.StopTipWait(tt)
		Redraw(tt, e)
	end

	--- (the item an upgrade's comparison needs: loaded?)
	function UI.ItemReady(id) return ItemCached(id) end

	local gaveUp = {} -- item id -> asked TIP_TRIES times this session without an answer
	--- Has the tooltip stopped waiting for this item (asked as often as it asks, or the server said it has none)?
	function UI.TipGaveUp(id)
		id = tonumber(id)
		if not id then return false end
		if gaveUp[id] then return true end
		local at = failed["item:" .. id]
		return at ~= nil and Now() - at < UI.TIP_FAILED
	end
	function UI.WaitForTipData(t, e, link, compareID)
		waitGen = waitGen + 1
		UI.StopTipWait(t)
		local kind, id = DataOfTip(e, link)
		-- (the row's own loaded, the item its comparison needs not: that one waited for)
		if (not id or Loaded(kind, id)) and compareID and not ItemCached(compareID) then kind, id = "item", compareID end
		if not id or Loaded(kind, id) then return end
		if failed[kind .. ":" .. id] and Now() - failed[kind .. ":" .. id] < UI.TIP_FAILED then return end
		t.waitID, t.waitKind, t.waitFor = id, kind, e
		if not waiter then
			waiter = CreateFrame("Frame")
			UI.tipWaiter = waiter -- (tests)
			waiter:SetScript("OnEvent", OnEvent)
		end
		Listen(kind)
		Ask(kind, id)
		local gen, tries = waitGen, 0
		local function Again()
			if gen ~= waitGen or t.waitID ~= id then return end
			tries = tries + 1
			if Loaded(kind, id) then UI.StopTipWait(t) Redraw(t, e) return end
			if tries >= UI.TIP_TRIES then
				-- (given up: drawn again without "Comparing once the game has the item...")
				if kind == "item" then gaveUp[id] = true; Redraw(t, e) end
				return
			end
			Ask(kind, id)
			C_Timer.After(UI.TIP_RETRY, Again)
		end
		C_Timer.After(UI.TIP_RETRY, Again)
	end
end

-- The rows on screen with a spell (spells, talents, other classes' too): each spell the client hasn't loaded is asked
-- for once, so its tooltip (link and text) is there by the time the row is selected.
UI.PREFETCH_MAX = 2000 -- spells asked for, remembered (then forgotten and asked again if still not loaded)
do
	local asked, n = {}, 0
	function UI.PrefetchTips()
		local S = C_Spell
		if not (S and S.IsSpellDataCached and S.RequestLoadSpellData) then return 0 end
		local rows = UI.results or {}
		local from = (UI.offset or 0) + 1
		local to = math.min(#rows, from + ((UI.layout and UI.layout.ROWS) or 10) - 1)
		local sent = 0
		for i = from, to do
			local e = rows[i]
			local id = type(e) == "table" and tonumber(e.spellID)
			if id and not asked[id] then
				if n >= UI.PREFETCH_MAX then asked, n = {}, 0 end
				asked[id], n = true, n + 1
				local ok, cached = pcall(S.IsSpellDataCached, id)
				if ok and cached == false then
					pcall(S.RequestLoadSpellData, id)
					sent = sent + 1
				end
			end
		end
		return sent
	end
end

--- The tooltip put away with the terminal (Hide, the frame's OnHide): hidden, nothing kept as shown.
function UI:HideTooltip()
	-- (noneFor too: a row whose data hadn't come yet stayed "nothing to show" after a close and reopen)
	if tip then tip:Hide(); tip.entry, tip.noneFor = nil, nil; HideComparisons(tip) end
	UI.StopTipWait(tip)
	UI.HideMadeTip()
end

--- The tooltip drawn again the next time it's asked for (ApplyTheme: its colours changed).
--- The row's tooltip drawn again when it's the one up (a boat's time counting down, List.lua's LiveTick).
function UI:RefreshTooltipFor(e)
	if tip and e and tip.entry == e and tip:IsShown() then
		tip.entry = nil
		self:UpdateTooltip()
	end
end

function UI:ForgetTooltip()
	if tip then tip.entry, tip.noneFor = nil, nil end
end
