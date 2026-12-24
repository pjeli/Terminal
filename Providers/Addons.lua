local ns = select(2, ...)
local L = ns.L

-- Installed addons. Enter does what clicking the addon's minimap button does, or opens its
-- own options panel (Game Menu > Options > AddOns) when it has no button. An addon with both
-- gets a second row, "<addon> options", for its panel. Addons with neither open the AddOn list.
-- Shift+Enter turns the addon on or off (for the next /reload). Minimap buttons that don't belong
-- to a listed addon are listed too.
--
-- Options panels are matched to addons by name. Minimap buttons are found through
-- LibDBIcon / LibDataBroker (what most addons use for them), or a minimap button whose
-- name contains the addon's name.

local Plain, Norm = ns.Plain, ns.Norm -- Norm keeps letters of every language (Locale.lua)

----------------------------------------------------------------------
-- Options panels
----------------------------------------------------------------------

local function IdOf(cat) return cat:GetID() end -- (one function for every category, not a closure each)

local function SettingsCategories()
	local out = {}
	if SettingsPanel and SettingsPanel.GetAllCategories then
		local ok, list = pcall(SettingsPanel.GetAllCategories, SettingsPanel)
		if ok and type(list) == "table" then
			for _, cat in ipairs(list) do
				local name = ns.FrameName(cat)
				local okI, id = pcall(IdOf, cat)
				if name and name ~= "" then
					out[#out + 1] = { name = name, id = okI and id or nil, cat = cat }
				end
			end
		end
	end
	if #out == 0 and type(INTERFACEOPTIONS_ADDONCATEGORIES) == "table" then -- older clients
		for _, panel in ipairs(INTERFACEOPTIONS_ADDONCATEGORIES) do
			if type(panel.name) == "string" then out[#out + 1] = { name = panel.name, panel = panel } end
		end
	end
	return out
end

-- (the game's C call, fine from here)
local function OpenCategory(c) return ns.Secure.OpenSettings(c.id or c.name) end

----------------------------------------------------------------------
-- Minimap buttons
----------------------------------------------------------------------

local function Lib(name)
	local LS = _G.LibStub
	if not LS then return nil end
	local ok, lib = pcall(LS, name, true)
	return ok and lib or nil
end
ns.LibStubLib = Lib -- (MinimapButtons.lua: LibDBIcon)

--- LibDataBroker launchers and other clickable data objects: { name, obj }
local function Brokers()
	local out = {}
	local ldb = Lib("LibDataBroker-1.1")
	if ldb and ldb.DataObjectIterator then
		for name, obj in ldb:DataObjectIterator() do
			if type(obj) == "table" and type(obj.OnClick) == "function" then
				out[#out + 1] = { name = name, obj = obj, icon = obj.icon }
			end
		end
	end
	return out
end

--- The named clickable frames on the minimap (Minimap, its backdrop, its cluster): { { name, button } }. One walk for
--- the addons' launchers here and @minimap (MinimapButtons.lua).
local function MinimapButtons()
	local out = {}
	local seen = {}
	for _, parent in ipairs({ _G.Minimap, _G.MinimapBackdrop, _G.MinimapCluster }) do
		if parent and parent.GetChildren then
			for _, child in ipairs({ parent:GetChildren() }) do
				local name = ns.FrameName(child)
				if name and child.Click and not seen[child] then
					seen[child] = true
					out[#out + 1] = { name = name, button = child }
				end
			end
		end
	end
	return out
end

ns.MinimapChildren = MinimapButtons

local function ClickBroker(b)
	local icon = Lib("LibDBIcon-1.0")
	local frame = icon and icon.GetMinimapButton and icon:GetMinimapButton(b.name)
	pcall(b.obj.OnClick, frame or UIParent, "LeftButton")
end

local function Launch(t)
	if t.obj then ClickBroker(t) elseif t.button then pcall(t.button.Click, t.button, "LeftButton") end
end

local function AddonList()
	ns:Print(L["Open %s from its button or key (opening it from Terminal's own code would taint it)."]:format(L["AddOn List"]))
end

----------------------------------------------------------------------
-- Provider
----------------------------------------------------------------------

--- The minimap button of the addon `n1` (its folder's name, normalised) among `buttons` ({ base, owner, button }: its name
--- as LibDBIcon was given it, the addon that made it, normalised (nil: not known), and whether its name calls it a
--- button: a map pin's doesn't), or nil. `names`: every installed addon's. The one it made, or one named exactly so; else one whose name has the addon's in it, unless that
--- is another's: made by an addon that isn't one of its own modules, or fitting another's name better ("AtlasLoot" is
--- AtlasLootClassic's, though Atlas is in it: Atlas's Enter opened AtlasLoot).
local function ButtonOf(n1, buttons, names)
	if n1 == "" then return nil end
	for i, b in ipairs(buttons) do
		if b.base == n1 or (b.owner == n1 and b.button) then return i end
	end
	if #n1 < 4 then return nil end
	for i, b in ipairs(buttons) do
		if b.base:find(n1, 1, true) and (not b.owner or b.owner:sub(1, #n1) == n1) then
			local other = false
			for _, n in ipairs(names) do
				if #n > #n1 and (b.base:find(n, 1, true) or n:sub(1, #b.base) == b.base) then other = true break end
			end
			if not other then return i end
		end
	end
	return nil
end

--- normalised name -> index of the first item with it ("" never matches)
local function ByName(list)
	local m = {}
	for i, x in ipairs(list) do
		local k = Norm(x.name)
		if k ~= "" and not m[k] then m[k] = i end
	end
	return m
end

--- The first item (lowest index) named either way, and its index.
local function First(list, by, k1, k2)
	local a, b = by[k1], by[k2]
	local i = (a and b) and math.min(a, b) or a or b
	return i and list[i], i
end

-- Blizzard's windows (an options page, the AddOn list) are opened by the game: a /run line on the secure
-- macro button (as the Keybindings page is), never Settings.OpenToCategory / ShowUIPanel from Terminal's
-- code, which taints them. A minimap button is another addon's own frame: clicked from here.
local ADDONLIST_MACRO = ns.ADDONLIST_MACRO -- (Panels.lua)
-- (an options page: the game's own call, answered by the settings window's code: Secure.SettingsMacro)
local function CategoryMacro(c)
	if c.panel and not c.id then return nil end -- (an old client's panel object: no line can name it)
	return ns.Secure.SettingsMacro(c.id or c.name)
end
local function AddonMacro(e)
	if e.launch then return nil end -- (its minimap button: Terminal clicks that itself)
	if e.opt then return CategoryMacro(e.opt) end
	return ADDONLIST_MACRO
end
local function OptionsMacro(e) return CategoryMacro(e.opt) end
local ADDON_SPEC, OPTIONS_SPEC = { macro = AddonMacro, opensWindow = true }, { macro = OptionsMacro, opensWindow = true }
local NeverOpen = ns.Never -- (always pressed: the window may show another page)
local function Opened(e) ns:Trace("addons: the game opened the window for " .. tostring(e.name)) end

-- shared by every row (they carry what they open); the fallbacks without the secure route
local function AddonActivate(e)
	if e.launch then return Launch(e.launch) end
	if e.opt and OpenCategory(e.opt) then return end
	AddonList()
end
local function OpenOptions(e)
	if not OpenCategory(e.opt) then AddonList() end
end

----------------------------------------------------------------------
-- On / off (Shift+Enter)
--
-- For this character, as the AddOn List does with this character picked (its default): the
-- character's name goes with the call, as the list passes it. (nil would mean every character,
-- and the player keeps addons on for some characters only.) Turning an addon on or off is a plain
-- C call, not a window: no game press needed. It takes effect at the next /reload (.reload).
----------------------------------------------------------------------

local function Character() return ns.CharacterName() end -- (with the surname where characters have one: Util.lua)

--- Whether the addon is turned on for the character named `who` (nil: the client doesn't say). The list asks for every
--- addon with the name worked out once (Character), not once per addon.
local function EnabledFor(name, who)
	local get = C_AddOns.GetAddOnEnableState
	local st = get and ns.Num(ns.Safe(get, name, who))
	if st == nil then return nil end
	return st > 0 -- (0 off, 1 on for some characters, 2 on)
end

--- Whether the addon is turned on for this character (nil: the client doesn't say).
local function Enabled(name) return EnabledFor(name, Character()) end

local function Detail(e)
	local state
	if e.enabled == nil then -- (the client doesn't say: what it does, else whether it's loaded)
		if e.does then return e.does end
		state = e.loaded and L["Loaded"] or L["Not loaded"]
	else
		state = e.enabled and L["enabled"] or L["disabled"]
		-- (on and not loaded: a load-on-demand addon, or one the game wouldn't load, says why as the AddOn list does; a
		-- reload changes neither. Review)
		if e.enabled and not e.loaded and e.why then state = state .. ns.DETAIL_SEP .. e.why
		elseif e.enabled ~= e.loaded then state = L["%s (.reload to apply)"]:format(state) end
	end
	return e.does and (e.does .. ns.DETAIL_SEP .. state) or state
end

local function ToggleAddon(e)
	if e.key == ns.name then
		ns:Print(L["%s can't turn itself off from here: use the AddOn list."]:format(ns.name))
		return
	end
	local on = Enabled(e.key)
	if on == nil then on = e.loaded end
	local fn = on and C_AddOns.DisableAddOn or C_AddOns.EnableAddOn
	if not (fn and pcall(fn, e.key, Character())) then
		ns:Print((on and L["Couldn't turn %s off."] or L["Couldn't turn %s on."]):format(tostring(e.name)))
		return
	end
	-- the change is only in memory until it's saved: the AddOn list's Okay button saves it (SaveAddOns);
	-- without that, the reload that should apply it threw it away and the addon stayed as it was
	local save = C_AddOns.SaveAddOns or _G.SaveAddOns
	if save then pcall(save) end
	local now = Enabled(e.key)
	ns:Trace(("addons: %s %s for %s; the game now says %s"):format(tostring(e.key), on and "disabled" or "enabled",
		tostring(Character()), tostring(now)))
	if now == on then
		-- the game didn't take it (the character name it was given isn't how it knows this character?)
		ns:Print((on and L["The game didn't turn %s off (asked for %s). Try the AddOn list."] or L["The game didn't turn %s on (asked for %s). Try the AddOn list."]):format(tostring(e.name), tostring(Character())))
		return
	end
	if now == nil then now = not on end
	e.enabled = now
	e.detail = Detail(e) -- (shown at once; the list is read again next time too)
	ns.entriesGen = ns.entriesGen + 1
	ns:Changed("addons")
	ns:Print((now and L["%s enabled: .reload to apply"] or L["%s disabled: .reload to apply"]):format(tostring(e.name)))
	local UI = ns.UI
	if UI and UI.IsShown and UI:IsShown() and UI.Refresh then UI:Refresh() end
end
local function BrokerActivate(e) ClickBroker(e.launch) end

ns:RegisterProvider("addons", {
	label = L["AddOn"],
	color = "ffb0b0b0",
	aliases = { "addon", "addons", "plugin" },
	noCombat = true, -- opening windows is protected in combat
	-- options panels and minimap buttons appear as addons load: read again then, and on an open a minute on
	refreshOnOpen = 60,
	events = { "ADDON_LOADED", "PLAYER_ENTERING_WORLD" },
	collect = function()
		local out = {}
		local cats = SettingsCategories()
		local brokers = Brokers()
		local buttons = MinimapButtons()
		local usedBroker = {}
		-- names normalised once, not once per addon (this runs on every open)
		local catBy, brokerBy = ByName(cats), ByName(brokers)
		local MB = ns.MinimapButtons
		local buttonKeys, addonNames = {}, {}
		for i, mb in ipairs(buttons) do
			-- (LibDBIcon's buttons are made by whichever addon's copy of it loaded: their name says whose they are)
			local lib = mb.name:match("^LibDBIcon10_(.+)$")
			local owner = not lib and MB and MB.OwnerOf and MB.OwnerOf(mb.name) or nil
			buttonKeys[i] = { base = Norm(lib or mb.name), owner = owner and Norm(owner) or nil,
				button = ns.Lower(mb.name):find("button", 1, true) ~= nil }
		end
		for i = 1, C_AddOns.GetNumAddOns() do
			local name = C_AddOns.GetAddOnInfo(i)
			if name then addonNames[#addonNames + 1] = Norm(name) end
		end
		local who = Character() -- (this character's name, as the AddOn list knows it: once, not per addon)

		for i = 1, C_AddOns.GetNumAddOns() do
			local name, title, notes, loadable, reason = C_AddOns.GetAddOnInfo(i)
			if name then
				local label = Plain(title or name)
				if label == "" then label = name end
				local n1, n2 = Norm(name), Norm(label)
				local opt = First(cats, catBy, n1, n2)
				local launch, bi = First(brokers, brokerBy, n1, n2)
				if launch then usedBroker[bi] = true end
				if not launch then launch = buttons[ButtonOf(n1, buttonKeys, addonNames)] end
				local loaded = C_AddOns.IsAddOnLoaded(name) and true or false
				-- why it isn't loaded, in the game's words (the AddOn list's _G["ADDON_" .. reason]): load on demand, or
				-- what kept it from loading; not "disabled" (that's the on/off state itself)
				local why
				reason = ns.Str(reason)
				local lod = C_AddOns.IsAddOnLoadOnDemand and ns.Safe(C_AddOns.IsAddOnLoadOnDemand, name) == true
				if not loaded and (reason == "DEMAND_LOADED" or reason == "DEP_DEMAND_LOADED" or (lod and loadable)) then
					why = ns.GameText("ADDON_DEMAND_LOADED", L["loads when needed"])
				elseif not loaded and reason and not loadable and reason ~= "DISABLED" then
					why = ns.GameText("ADDON_" .. reason, (reason:lower():gsub("_", " ")))
				end
				local does = launch and L["Minimap button"] or (opt and L["Options"]) or nil
				local plainNotes = notes and Plain(notes) or nil
				local e = {
					key = name,
					name = label,
					icon = (launch and launch.icon) or "Interface\\Icons\\INV_Misc_Gear_01",
					text = name .. " " .. (plainNotes or ""),
					tip = plainNotes,
					launch = launch, opt = opt,
					does = does, loaded = loaded, enabled = EnabledFor(name, who), why = why,
					secure = ADDON_SPEC, isOpen = NeverOpen, after = Opened,
					activate = AddonActivate,
					secondary = ToggleAddon, -- Shift+Enter: on / off
				}
				e.detail = Detail(e)
				out[#out + 1] = e
				if opt and launch then
					-- Enter is its minimap button: its options panel is a row of its own (it was Shift+Enter)
					out[#out + 1] = {
						key = "options:" .. name,
						name = L["%s options"]:format(label),
						icon = "Interface\\Icons\\INV_Misc_Gear_01",
						detail = L["Options"],
						text = name .. " options settings",
						opt = opt,
						secure = OPTIONS_SPEC, isOpen = NeverOpen, after = Opened,
						activate = OpenOptions,
					}
				end
			end
		end

		-- minimap buttons that aren't any listed addon's
		for bi, b in ipairs(brokers) do
			if not usedBroker[bi] then
				out[#out + 1] = {
					key = "broker:" .. b.name,
					name = Plain(b.obj.label or b.name),
					icon = b.icon or "Interface\\Icons\\INV_Misc_Gear_01",
					detail = L["Minimap button"],
					text = b.name .. " minimap button",
					launch = b,
					activate = BrokerActivate,
				}
			end
		end
		return out
	end,
})
