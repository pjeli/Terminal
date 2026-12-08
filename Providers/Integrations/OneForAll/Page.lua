local ns = select(2, ...)
local L = ns.L
local OA = ns.OneForAll

-- Terminal's page in OneForAll's window (1.12.2, the player's ask): its "3rd party plugins" tab (the jigsaw at the right
-- of its tabs) gets a page "Terminal" through OneForAll's public API (the global OneForAll_API, version 1: RegisterPanel;
-- its API.md). Shown, the page holds Terminal's own window, docked (UI.dock, UI.lua: the page's child, as wide as the
-- page, as many rows as fit); under it a bar to click that opens it again once it closed (Enter on a row, Esc), and
-- in combat, where it isn't opened by itself (it takes the keyboard). Its window closed or another tab picked, the
-- terminal goes with it, and the next run opens where it rests. Nothing of OneForAll's own is touched for it; without
-- OneForAll, or one without the API, there's no page.

OA.PAGE_KEY = "terminal"
local ICON = "Interface\\Icons\\INV_Misc_Spyglass_03" -- (Terminal's own, its TOC's IconTexture)
local DESC = "Search everything with Terminal: items, quests, spells, NPCs, places, recipes and OneForAll's own lists."

--- OneForAll's public API (version 1 or later), or nil.
function OA.API()
	local api = rawget(_G, "OneForAll_API")
	if type(api) ~= "table" then return nil end
	local v = rawget(api, "version")
	if type(v) ~= "number" or v < 1 then return nil end
	return api
end

local page -- the page's frame (OneForAll's panel), once it was made

--- Terminal opened docked in the page, when the page is in sight. True when it is (opened now, or already).
function OA.OpenInPage()
	local UI = ns.UI
	if not (page and UI and page:IsVisible()) then return false end
	if UI:IsShown() then
		if UI.dock == page then return true end
		UI:HideNow() -- (open where it rests: it moves into the page)
	end
	UI.dock = page
	UI:Open(nil)
	return UI.dock == page
end

--- The page's contents (OneForAll calls it once, the first time the page is opened).
function OA.BuildPage(panel)
	page = panel
	OA.page = panel -- (tests)
	local pad = ns.UI.DOCK_PAD
	local bar = CreateFrame("Button", nil, panel, "BackdropTemplate")
	bar:SetPoint("TOPLEFT", panel, "TOPLEFT", pad, -pad)
	bar:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -pad, -pad)
	bar:SetHeight(44)
	if bar.SetBackdrop then
		bar:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
		bar:SetBackdropColor(0, 0, 0, 0.55)
		bar:SetBackdropBorderColor(1, 0.82, 0.2, 0.45)
	end
	local icon = bar:CreateTexture(nil, "ARTWORK")
	icon:SetSize(26, 26)
	icon:SetPoint("LEFT", bar, "LEFT", 10, 0)
	icon:SetTexture(ICON)
	local label = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	label:SetPoint("LEFT", icon, "RIGHT", 10, 0)
	label:SetPoint("RIGHT", bar, "RIGHT", -10, 0)
	label:SetJustifyH("LEFT")
	label:SetText(L["Click to search with Terminal"])
	bar:SetScript("OnClick", function() OA.OpenInPage() end)
	bar:SetScript("OnEnter", function(self) if self.SetBackdropBorderColor then self:SetBackdropBorderColor(1, 0.82, 0.2, 0.9) end end)
	bar:SetScript("OnLeave", function(self) if self.SetBackdropBorderColor then self:SetBackdropBorderColor(1, 0.82, 0.2, 0.45) end end)
	local hint = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	hint:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 2, -10)
	hint:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", -2, -10)
	hint:SetJustifyH("LEFT")
	hint:SetText(L["What you type is searched as you type: items, quests, spells, NPCs, places, recipes, OneForAll's Library Books, pets, crates and more. Enter opens a result, Esc closes the search."])
	OA.pageBar = bar
	-- shown: the terminal opens in it (not in combat: the bar's click does it there); resized: it fits again
	panel:SetScript("OnShow", function()
		if not (InCombatLockdown and InCombatLockdown()) then OA.OpenInPage() end
	end)
	panel:SetScript("OnSizeChanged", function()
		local UI = ns.UI
		if UI and UI.dock == panel and UI:IsShown() then UI:ApplyTheme() end
	end)
	-- (the page may already be in sight as it's made: opened a frame later, once it's laid out)
	C_Timer.After(0, function()
		if panel:IsVisible() and not (InCombatLockdown and InCombatLockdown()) then OA.OpenInPage() end
	end)
end

OA.AddSetup(function()
	local api = OA.API()
	if not api or OA.pageAdded or type(rawget(api, "RegisterPanel")) ~= "function" then return end
	local desc = L[DESC]
	if #desc > 120 then desc = DESC end -- (its limit; a translation longer than that would refuse the page)
	local ok, added, why = pcall(api.RegisterPanel, { addon = "Terminal", key = OA.PAGE_KEY, label = "Terminal",
		desc = desc, icon = ICON, create = OA.BuildPage })
	if ok and added then
		OA.pageAdded = true
	else
		ns:Trace("oneforall: its plugin page wasn't added: " .. tostring(ok and why or added))
	end
end)
OA.AddStatus(function() return OA.pageAdded and L["Terminal's page in its window (its plugins tab)"] or nil end)
