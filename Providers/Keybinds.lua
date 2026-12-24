local ns = select(2, ...)
local L = ns.L

-- Keybindings: every action the game lets you bind (Move Forward, Toggle World Map, Action Button 3,
-- addons' own...), with its keys. Enter opens Options > Keybindings scrolled to the action's section,
-- unfolds the section, and points at the action's row, where its key is set. "Quick Keybind Mode" is a
-- result too: Enter points at its button, Shift+Enter starts it (hover a button, press a key).
--
-- The Keybindings page is opened by the game itself, as a macro line on the secure macro button, and the
-- section is unfolded by the game's own click (NAV below); Quick Keybind Mode is started by the page's own
-- button, clicked the same way (QUICK_NAV; QuickKeybindFrame is protected: Terminal's code never shows it).
-- Terminal's code only reads the page and points at the row, as GameOptions.lua's HighlightSetting does for a
-- setting.
--
-- The keybinding helper (1.13.4, the player's pick): what's on each action button shown on the row ("Action Button 3 ·
-- Fireball", read off Blizzard's own buttons: each has its slot, `action`, and its binding, `bindingAction`); the keys
-- nothing is bound to as rows (is:free; Enter starts Quick Keybind Mode); bind:ctrl-f, what a key does (bind:f: with
-- any modifier); is:unbound, actions with no key; @spell is:nokey, spells on your bars with no key.
--   "free keys", "free ctrl keys", "what's on f", "what does ctrl-2 do", "spells on my bars without a key"  (K.Question)
-- Copying keybinds between characters (1.13.9, the player's pick): each character's keybinds are kept (saved data,
-- group "keybinds") when you log in and whenever they change; "copy keybinds from <name>" lists what differs, each row
-- copying that one, a row on top copying them all (yours kept first: "undo keybind copy" puts them back).

local K = {}
ns.Keybinds = K

local Str = ns.Str -- (Util.lua)

--- The keys bound to it, as the game writes them ("Ctrl-M, F5"), or nil.
local function KeysText(k1, k2)
	local parts = {}
	for _, k in ipairs({ k1, k2 }) do
		k = Str(k)
		if k then
			local ok, t = pcall(GetBindingText, k, "KEY_")
			parts[#parts + 1] = (ok and Str(t)) or k
		end
	end
	return #parts > 0 and table.concat(parts, ", ") or nil
end

-- Opening Options > Keybindings: the game's own call on the secure macro button (Secure.SettingsMacro), answered by the
-- window's own code. Nothing is typed into its search box any more: until 0.46.2 the line also did SetText on it, so an
-- action's row showed inside a closed section, but a /run line runs tainted and the list it rebuilt held it. Now the
-- row is pointed at once it shows, and an action in a closed section says which one to open.
function K.OpenMacro()
	local St = _G.Settings
	return ns.Secure.SettingsMacro(St and St.KEYBINDINGS_CATEGORY_ID)
end
--- Options > Keybindings is the page showing (then only the row is pointed at).
local function PageOpen()
	local sp = _G.SettingsPanel
	if not (sp and sp.IsVisible and sp:IsVisible()) then return false end
	local id = Settings and Settings.KEYBINDINGS_CATEGORY_ID
	local ok, cat = pcall(function() return sp:GetCurrentCategory() end)
	if ok and type(cat) == "table" and id then
		local ok2, cid = pcall(cat.GetID, cat)
		return ok2 and cid == id or false
	end
	return false
end

-- The action's section, scrolled to and unfolded by the game's own clicks (0.46.18, Secure.lua's "Turning a window"):
-- the press opens the page scrolled to the section's header (C_SettingsUtil.OpenSettingsPanel's own scrolling, by the
-- section's name), then a step clicks the header when it's folded, which the page answers by unfolding it (its own
-- code, untainted). Read only: the list's frames. The row is then pointed at when it shows; one further down the
-- section than the list shows says to scroll to it (scrolling the list would be Terminal writing into it).

--- The settings list's frame whose data has `value` at `key` (a section's "name", a button's "buttonText"), and its data;
--- nil when it isn't on screen.
local function ListFrame(key, value)
	local sp = _G.SettingsPanel
	local ok, list = pcall(function() return sp:GetSettingsList() end)
	local box = ok and type(list) == "table" and rawget(list, "ScrollBox")
	-- (its frames live on its view: ScrollBoxBaseMixin:GetFrames = self:GetView:GetFrames, read only. 0.46.18 read a
	-- field on the box itself, which the client doesn't have: the section was never found, so never unfolded)
	local okF, frames = false, nil
	if box and type(box.GetFrames) == "function" then okF, frames = pcall(box.GetFrames, box) end
	if not okF or type(frames) ~= "table" then return nil end
	for _, f in ipairs(frames) do
		local okD, init = pcall(function() return f:GetElementData() end)
		local data = okD and type(init) == "table" and rawget(init, "data")
		if type(data) == "table" and value ~= nil and rawget(data, key) == value then return f, data end
	end
end
--- The section named `name`.
local function SectionFrame(name) return ListFrame("name", name) end

--- One step toward the action's row: its section's header when folded; nil when it's unfolded (or not on screen).
local function NavStep(e)
	if not e.category then return nil, "no section" end
	if not PageOpen() then return nil, "Keybindings isn't showing" end
	local f, data = SectionFrame(e.category)
	if not f then return nil, "the " .. e.category .. " section isn't on screen" end
	if rawget(data, "expanded") then return nil, "its section is open" end
	return rawget(f, "Button"), "unfold " .. e.category
end

K.NavStep = NavStep -- (tests)

local NAV = {
	route = "keybinds", step = NavStep,
	-- what the clicks write, read after the press: the section's folded/unfolded state
	watch = { function(e)
		local _, data = SectionFrame(e.category)
		return data, "expanded"
	end },
	watchName = function() return L["the Keybindings section's state"] end,
}

function K.NavMacro(e)
	local St = _G.Settings
	local id = St and St.KEYBINDINGS_CATEGORY_ID
	if not (e and e.category) or not ns.Secure.NavOn("keybinds") then return K.OpenMacro() end
	local open = ns.Secure.SettingsMacro(id, e.category) -- (the page, scrolled to the section's header by its name)
	if not open then return K.OpenMacro() end
	return (ns.Secure.NavMacro(NAV, e, open)) or K.OpenMacro()
end
local OPEN_SPEC = { macro = K.NavMacro, opensWindow = true }

-- Quick Keybind Mode: the Keybindings page's own "Quick Keybind Mode" button (KeybindingsOverrides.lua), clicked for
-- the game by a step as the sections' headers are: the press opens the page at its top (scrolled to its first row, the
-- character-bindings checkbox), and the button's own code closes the options window (applying what you changed, as a
-- click of yours does) and shows the protected QuickKeybindFrame. (until then a /run line did both: HideUIPanel skipped
-- the window's own closing, so unapplied settings were lost, and the frame's OnShow ran tainted, so the action bars'
-- empty slots, shown only for the game's own code (ActionButton.lua's SetShowGrid), never showed.)
local function QuickText() return Str(_G.SETTINGS_QUICK_KEYBIND_BUTTON) or Str(_G.QUICK_KEYBIND_MODE) or L["Quick Keybind Mode"] end
local function QuickOn()
	local f = _G.QuickKeybindFrame
	return f and f.IsShown and f:IsShown() or false
end

--- The step: the page's Quick Keybind Mode button, until the mode is on.
local function QuickStep()
	if QuickOn() then return nil, "Quick Keybind Mode is on" end
	if not PageOpen() then return nil, "Keybindings isn't showing" end
	local f = ListFrame("buttonText", QuickText())
	if not f then return nil, "its button isn't on screen" end
	return rawget(f, "Button"), "start Quick Keybind Mode"
end
K.QuickStep = QuickStep -- (tests)

local QUICK_NAV = {
	route = "keybinds", step = QuickStep,
	-- what the click writes, read after the press: the main bar's "every slot shown" (Quick Keybind Mode's OnShow)
	watch = { function() return _G.MainActionBar, "showAllButtons" end },
	watchName = function() return L["the action bars' empty slots"] end,
}

--- The press: the page, then the steps; the page alone when the route is off (the button is then pointed at).
--- K.QUICK_MACRO keeps the last one worked out (.debug, tests).
function K.QuickMacro(e)
	local St = _G.Settings
	local open = ns.Secure.SettingsMacro(St and St.KEYBINDINGS_CATEGORY_ID, Str(_G.CHARACTER_SPECIFIC_KEYBINDINGS))
	local text = open and ns.Secure.NavMacro(QUICK_NAV, e, open) or K.OpenMacro()
	K.QUICK_MACRO = text
	return text
end
local QUICK_SPEC = { macro = K.QuickMacro, opensWindow = true }

--- The page showing and nothing for the press to do: the Quick Keybind row, or the route turned off.
local function IsOpen(e) return PageOpen() and not (e.category and ns.Secure.NavOn("keybinds")) end

local function PointAtRow(e)
	ns:Trace("keybinds: pointing at " .. tostring(e.rowText or e.name))
	local G = ns.GameOptions
	local hint
	if e.category then
		local _, data = SectionFrame(e.category)
		if data and rawget(data, "expanded") then
			hint = L["%s is further down in the %s section: scroll to it, and Terminal points at the row."]:format(tostring(e.name), e.category)
		else
			hint = L["%s is in the %s section of Keybindings: open it, and Terminal points at the row."]:format(tostring(e.name), e.category)
		end
	end
	if G and G.HighlightSetting then G.HighlightSetting(e.rowText or e.name, hint) end
end

-- the fallback without the secure route (Terminal's own code): open, then point
local function OpenDirect(e)
	if InCombatLockdown() then return end
	local St = _G.Settings
	if St and type(St.KEYBINDINGS_CATEGORY_ID) == "number" and ns.Secure.OpenSettings(St.KEYBINDINGS_CATEGORY_ID) then
		C_Timer.After(0.1, function() PointAtRow(e) end)
	end
end

local NeverOpen = ns.Never -- (Quick Keybind Mode: always pressed)
local function QuickInCombat(e) ns:Print(L["In combat: Quick Keybind Mode can't be started now."]) end
local function QuickStarted(e)
	if QuickOn() then ns:Trace("keybinds: the game started Quick Keybind Mode") return end
	-- (the route off, or the button not reached: the page is open, its button pointed at)
	ns:Trace("keybinds: Quick Keybind Mode didn't start; pointing at its button")
	PointAtRow(e)
end

local ICON = "Interface\\Icons\\INV_Misc_Key_03"

----------------------------------------------------------------------
-- The action buttons: what each holds, the key that presses it
----------------------------------------------------------------------

-- Blizzard's bars: the buttons' name prefix, their binding's, the bar frame that hides them, the slots they hold when
-- the button can't say (the main bar's first page; the side and bottom bars' pages: ActionButtonUtil's)
K.BARS = {
	{ "ActionButton", "ACTIONBUTTON", nil, 0 },
	{ "MultiBarBottomLeftButton", "MULTIACTIONBAR1BUTTON", "MultiBarBottomLeft", 60 },
	{ "MultiBarBottomRightButton", "MULTIACTIONBAR2BUTTON", "MultiBarBottomRight", 48 },
	{ "MultiBarRightButton", "MULTIACTIONBAR3BUTTON", "MultiBarRight", 24 },
	{ "MultiBarLeftButton", "MULTIACTIONBAR4BUTTON", "MultiBarLeft", 36 },
	{ "MultiBar5Button", "MULTIACTIONBAR5BUTTON", "MultiBar5", 144 },
	{ "MultiBar6Button", "MULTIACTIONBAR6BUTTON", "MultiBar6", 156 },
	{ "MultiBar7Button", "MULTIACTIONBAR7BUTTON", "MultiBar7", 168 },
}
K.KEEP = 2 -- (s the buttons' read is kept: a bar changed shows by the next search)
local buttons, buttonsAt -- the read: { { name, command, slot, shown, key } }, and when

--- Every action button of the bars you have: its name, its binding command, the slot it holds now, whether its bar
--- shows, and its key text (nil: none). Read only: the buttons' own fields, as their hotkey text reads them.
function K.Buttons()
	local now = GetTime()
	if buttons and now - (buttonsAt or 0) < K.KEEP then return buttons end
	local out = {}
	for _, bar in ipairs(K.BARS) do
		local frame = bar[3] and _G[bar[3]]
		local barShown = not bar[3] or not (frame and frame.IsShown) or frame:IsShown() == true
		for i = 1, 12 do
			local name = bar[1] .. i
			local b = _G[name]
			local slot = type(b) == "table" and ns.Num(rawget(b, "action")) or (bar[4] + i)
			local command = type(b) == "table" and Str(rawget(b, "bindingAction")) or (bar[2] .. i)
			local k1 = ns.Safe(GetBindingKey, command)
			if not Str(k1) and type(b) == "table" then k1 = ns.Safe(GetBindingKey, "CLICK " .. name .. ":LeftButton") end
			out[#out + 1] = { name = name, command = command, slot = slot, shown = barShown, key = KeysText(k1) }
		end
	end
	buttons, buttonsAt = out, now
	return out
end

local function SpellNameOf(id) return type(id) == "number" and ns.SpellName(id) or nil end -- (Util.lua's)

--- What an action slot holds, by name (a spell, an item, a macro's name), or nil when empty.
function K.SlotWhat(slot)
	if not (slot and ns.Safe(HasAction, slot)) then return nil end
	local kind, id = ns.Safe(GetActionInfo, slot)
	if ns.Secret(kind) or ns.Secret(id) then return nil end
	if kind == "spell" then return SpellNameOf(id) end
	if kind == "item" then return ns.ItemName(id) end
	return Str(ns.Safe(GetActionText, slot)) -- (a macro's name; a mount's, a flyout's)
end

--- The spells on your bars by name (lowercase): true when a key presses one of their buttons, false when none does.
--- A macro counts for every spell it casts.
local spellKeys, spellKeysOf -- (made once per read of the buttons: is:nokey asks for every spell row; review 1.13.11)
function K.SpellKeys()
	local list = K.Buttons()
	if spellKeysOf == list then return spellKeys end
	local into = {}
	local SP = ns.Spells
	for _, b in ipairs(list) do
		if b.shown and b.slot and ns.Safe(HasAction, b.slot) then
			local kind, id, sub = ns.Safe(GetActionInfo, b.slot)
			if ns.Secret(kind) or ns.Secret(id) or ns.Secret(sub) then kind = nil end
			local names = {}
			if kind == "spell" then
				local n = SpellNameOf(id)
				if n then names[ns.Lower(n)] = true end
			elseif kind == "macro" then
				if sub == "spell" then
					local n = SpellNameOf(id)
					if n then names[ns.Lower(n)] = true end
				end
				local text = Str(ns.Safe(GetActionText, b.slot))
				local index = text and ns.Num(ns.Safe(GetMacroIndexByName, text))
				if index and index > 0 and SP and SP.MacroSpellNames then SP.MacroSpellNames(ns.Safe(GetMacroBody, index), names) end
			end
			for n in pairs(names) do into[n] = into[n] or (b.key ~= nil) end
		end
	end
	spellKeys, spellKeysOf = into, list
	return into
end

--- A spell on your bars that no key presses (is:nokey): not on any keyed button, nor bound itself ("SPELL <name>").
function K.NoKey(e)
	if e.kind ~= "spells" or e.passive or type(e.name) ~= "string" then return false end
	if K.SpellKeys()[ns.Lower(e.name)] ~= false then return false end
	return not Str(ns.Safe(GetBindingKey, "SPELL " .. e.name))
end

local bars = CreateFrame("Frame")
for _, ev in ipairs({ "UPDATE_BINDINGS", "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR",
	"PLAYER_ENTERING_WORLD", "UPDATE_MACROS" }) do
	pcall(bars.RegisterEvent, bars, ev)
end
bars:SetScript("OnEvent", function() buttons = nil end)
K.barEvents = bars -- (tests)

----------------------------------------------------------------------
-- Keys: free ones, and what a key does (bind:)
----------------------------------------------------------------------

-- the keys offered when free: letters, digits, F1-F12 and the punctuation keys, alone and with one modifier
K.MODS = { "", "SHIFT-", "CTRL-", "ALT-" }
K.KEYS = {}
for c in ("ABCDEFGHIJKLMNOPQRSTUVWXYZ"):gmatch(".") do K.KEYS[#K.KEYS + 1] = c end
for d = 1, 9 do K.KEYS[#K.KEYS + 1] = tostring(d) end
K.KEYS[#K.KEYS + 1] = "0"
for f = 1, 12 do K.KEYS[#K.KEYS + 1] = "F" .. f end
for _, c in ipairs({ "-", "=", "[", "]", ";", "'", ",", ".", "/" }) do K.KEYS[#K.KEYS + 1] = c end

--- A key as its parts: the modifiers set ({ CTRL = true }) and the key itself, upper case ("CTRL-SHIFT-F" -> F).
function K.Parts(key)
	local mods, base = {}, tostring(key or ""):upper()
	while true do
		local m, rest = base:match("^(%u+)%-(.+)$")
		if m and (m == "CTRL" or m == "SHIFT" or m == "ALT" or m == "META") then mods[m] = true; base = rest else break end
	end
	return mods, base
end

--- Does a key ("CTRL-F") answer what was asked ("ctrl-f": exactly; "f": with any modifier)?
function K.KeyIs(key, asked)
	local am, ab = K.Parts(asked)
	local km, kb = K.Parts(key)
	if kb ~= ab then return false end
	if not next(am) then return true end
	for _, m in ipairs({ "CTRL", "SHIFT", "ALT", "META" }) do
		if (am[m] or false) ~= (km[m] or false) then return false end
	end
	return true
end

--- Nothing bound to this key (the game's own answer, GetBindingAction)?
function K.Free(key)
	local a = ns.Safe(GetBindingAction, key)
	return ns.Secret(a) or a == nil or a == ""
end

local function FreeTip() return L["Nothing is bound to this key. Enter starts Quick Keybind Mode: hover an action button, spell or macro and press it."] end

-- the rows kept over a bar change (ACTIONBAR_SLOT_CHANGED fires in fights): only the action buttons that hold something
-- else are made again, not every binding of the game. Forgotten when a binding changes
local kept -- { rows, n = the bindings there were }
local slotsOnly = false -- (nothing but what the buttons hold changed since the list was made)
local freeRows -- (the free keys' rows, until a binding changes)

--- Terminal's own Enter, bound a moment for a press: UPDATE_BINDINGS, and none of your bindings changed.
local function OwnPress()
	local at = ns.Secure and ns.Secure.boundAt
	return at ~= nil and GetTime() - at < 0.5
end

local function RowText(keys, category, what)
	return "keybind binding hotkey " .. (keys or "unbound") .. " " .. (category or "") .. " " .. ns.Lower(what or "")
end
local function RowDetail(keys, category, what) return ns.Detail(keys or L["not bound"], category, what) end

--- What each action button's binding presses now: binding -> name.
local function Holds()
	local holds = {}
	for _, b in ipairs(K.Buttons()) do
		local what = b.shown and K.SlotWhat(b.slot)
		if what then holds[b.command] = what end
	end
	return holds
end

--- The kept rows with what the buttons hold now: a button holding something else gets a new row (the old one may be on
--- screen, and is compared with).
local function SlotsAgain()
	local holds, out = Holds(), {}
	for i, e in ipairs(kept.rows) do
		local what = holds[e.key]
		if e.what ~= what then
			local new = {}
			for k, v in pairs(e) do new[k] = v end
			new.what = what
			new.detail, new.text = RowDetail(new.keys, new.category, what), RowText(new.keys, new.category, what)
			e = new
		end
		out[i] = e
	end
	kept.rows = out
	return out
end

--- The keys nothing is bound to (is:free): Enter starts Quick Keybind Mode. Made only when the list is named.
local function FreeRows()
	if freeRows then return freeRows end
	if not (GetNumBindings and GetBinding) then return {} end
	local out, free = {}, L["free"]
	for _, mod in ipairs(K.MODS) do
		for _, k in ipairs(K.KEYS) do
			local key = mod .. k
			if K.Free(key) then
				local shown = KeysText(key) or key
				out[#out + 1] = {
					key = "free:" .. key, name = shown, icon = ICON, free = true, rawKeys = { key },
					detail = free,
					text = "keybind binding hotkey key keys free unbound unused " .. ns.Lower(shown),
					tip = FreeTip(), rowText = QuickText(),
					secure = QUICK_SPEC, isOpen = NeverOpen, after = QuickStarted, activate = QuickInCombat,
				}
			end
		end
	end
	freeRows = out
	return out
end

ns:RegisterProvider("keybinds", {
	label = L["Keybind"],
	color = "ffffb2bf", -- (apart from @stored's lavender)
	aliases = { "keybind", "keybinds", "binding", "bindings", "hotkey", "hotkeys", "key" },
	noCombat = true, -- opening windows is protected in combat
	lazy = true, -- hundreds of actions: only offered once you type something
	-- (and what the action buttons hold: their rows say it)
	-- (not a page or stance switch: a druid's forms in a fight made the whole list again, review 1.13.11; the main
	-- bar's row then says what its first page holds until something is placed)
	events = { "UPDATE_BINDINGS", "ACTIONBAR_SLOT_CHANGED", "UPDATE_MACROS" },
	guard = 1,
	-- (Terminal binds Enter itself for each press it sets up, and lets it go after: UPDATE_BINDINGS then, none of your
	-- bindings changed)
	ignoreEvent = function(event) return event == "UPDATE_BINDINGS" and OwnPress() end,
	onEvent = function(event)
		if event ~= "UPDATE_BINDINGS" then
			local p = ns.providers.keybinds
			if kept and not p._dirty then slotsOnly = true end -- (already to be made again for more: in full)
		elseif not OwnPress() then
			kept, freeRows, slotsOnly = nil, nil, false
		end
	end,
	collect = function()
		local again = slotsOnly and kept and kept.n == (GetNumBindings and GetNumBindings())
		slotsOnly = false
		if again then return SlotsAgain() end
		kept, freeRows = nil, nil
		local out = {}
		-- Quick Keybind Mode: Enter points at its button, Shift+Enter starts it
		local quick = Str(_G.QUICK_KEYBIND_MODE) or QuickText()
		out[1] = {
			key = "quickkeybind", name = quick, icon = ICON,
			detail = L["Shift+Enter: start it"],
			text = "keybind keybinding binding hotkey bind keys quick mode",
			tip = L["Hover an action button, spell or macro and press a key to bind it."],
			rowText = QuickText(), -- (the button's own text, as QuickStep finds it)
			secure = OPEN_SPEC, isOpen = IsOpen, after = PointAtRow, activate = OpenDirect,
			secondary = QuickInCombat, secondarySecure = QUICK_SPEC, secondaryIsOpen = NeverOpen, secondaryAfter = QuickStarted,
		}
		if not (GetNumBindings and GetBinding) then return out end
		-- (an action button's binding: what its button holds now, on the row and in its words)
		local holds = Holds()
		local category
		local n = GetNumBindings()
		for i = 1, n do
			local ok, command, cat, k1, k2 = pcall(GetBinding, i)
			command = ok and Str(command)
			if command and not command:find("^HEADER_") then
				local name = Str(_G["BINDING_NAME_" .. command])
				if not name and GetBindingName then
					local okn, n = pcall(GetBindingName, command)
					name = okn and Str(n) or nil
				end
				if name and name ~= command then
					-- (the game's own section: an action with no category of its own is under "Other", as the page lists it)
					category = Str(cat) and (Str(_G[cat]) or cat) or Str(_G.BINDING_HEADER_OTHER) or category
					local keys = KeysText(k1, k2)
					local what = holds[command]
					out[#out + 1] = {
						key = command, name = name, icon = ICON,
						detail = RowDetail(keys, category, what), text = RowText(keys, category, what), keys = keys, what = what,
						rowText = name, category = category, rawKeys = { Str(k1), Str(k2) }, unbound = not keys,
						-- (always pressed while the section is unfolded by a click; the route off and the page open: pointed at only)
						secure = OPEN_SPEC, isOpen = IsOpen, after = PointAtRow, activate = OpenDirect,
					}
				end
			end
		end
		kept = { rows = out, n = n }
		return out
	end,
	-- (a plain search: the actions only; the free keys, `more`, are made when asked for, is:free or @keybind)
	plain = function(p) return p._entries end,
	more = FreeRows,
})

----------------------------------------------------------------------
-- "free keys", "what's on f", "spells on my bars without a key"
----------------------------------------------------------------------

local KEY_WORD = { key = true, keys = true, keybind = true, keybinds = true, keybinding = true, keybindings = true,
	bind = true, binds = true, binding = true, bindings = true, hotkey = true, hotkeys = true }
-- (not "open": "open keybinds" opens them; review 1.13.11)
local FREE_WORD = { free = true, unbound = true, unused = true, available = true, spare = true }
local MOD_WORD = { ctrl = "CTRL", control = "CTRL", shift = "SHIFT", alt = "ALT" }
local ASK = { what = true, whats = true, which = true, are = true, is = true, my = true, i = true, can = true, ["do"] = true,
	show = true, list = true, me = true, the = true, any = true, still = true, left = true, to = true, ["for"] = true,
	use = true, there = true, have = true, a = true, all = true, with = true, ["on"] = true, keyboard = true }
local SPELL_WORD = { spell = true, spells = true, ability = true, abilities = true }
local BAR_WORD = { bar = true, bars = true, action = true, actionbar = true, actionbars = true, button = true, buttons = true }

--- A key as typed ("f", "2", "f5", ";"), upper case as the game names it; nil when it isn't one.
local function BaseKey(w)
	if not w then return nil end
	if w:match("^%a$") or w:match("^%d$") then return w:upper() end
	local f = w:match("^f(%d%d?)$")
	if f and tonumber(f) >= 1 and tonumber(f) <= 12 then return "F" .. f end
	return nil
end

--- The question: { free = mods } ("free ctrl keys"), { on = "CTRL-F" } ("what's on ctrl-f"), { nokey = words }
--- ("spells on my bars without a key"); nil when the line isn't about keys.
function K.Question(text, raw)
	local t = ns.QuestionText(text, { without = true, no = true })
	if not t then return nil end
	local words = {}
	for w in t:gmatch("%S+") do words[#words + 1] = w end
	local has = {}
	for _, w in ipairs(words) do has[w] = true end
	-- spells with no key
	local spell, keyWord, noWord = false, false, false
	for _, w in ipairs(words) do
		if SPELL_WORD[w] then spell = true end
		if KEY_WORD[w] then keyWord = true end
		if w == "without" or w == "no" or w == "unbound" or w == "unkeyed" or w == "keyless" or w == "nokey" then noWord = true end
	end
	if spell and noWord and (keyWord or has.unbound or has.unkeyed or has.keyless or has.nokey) then
		local rest = {}
		for _, w in ipairs(words) do
			if not (SPELL_WORD[w] or KEY_WORD[w] or BAR_WORD[w] or ASK[w] or w == "without" or w == "no" or w == "unbound"
				or w == "unkeyed" or w == "keyless" or w == "nokey" or w == "that" or w == "dont" or w == "arent") then
				rest[#rest + 1] = w
			end
		end
		return { nokey = rest }
	end
	if has.no or has.without then return nil end
	-- free keys
	local free = false
	for _, w in ipairs(words) do if FREE_WORD[w] then free = true end end
	-- ("unbound keybinds", "unbound actions": the actions with no key, is:unbound; free keys are keys)
	if has.unbound and not (has.key or has.keys) and (keyWord or has.actions or has.action) then
		for _, w in ipairs(words) do
			if not (KEY_WORD[w] or ASK[w] or w == "unbound" or w == "actions" or w == "action") then return nil end
		end
		return { unbound = true }
	end
	if free and keyWord then
		local mods = {}
		for _, w in ipairs(words) do
			if MOD_WORD[w] then mods[#mods + 1] = MOD_WORD[w]
			elseif not (FREE_WORD[w] or KEY_WORD[w] or ASK[w] or w == "i" or w == "could") then return nil end
		end
		return { free = mods }
	end
	-- what a key does: "whats on f", "what is on ctrl f", "whats bound to shift 2", "what does alt q do", "what is f bound to"
	if not (has.what or has.whats) then return nil end
	if not (has["on"] or has.bound or (has.does and has["do"])) then return nil end
	local mods, base, other = {}, nil, false
	for i, w in ipairs(words) do
		-- ("a" and "i" are keys only where a key goes: last, or after "on", "to" or a modifier)
		local little = w == "a" or w == "i"
		local prev = words[i - 1]
		if MOD_WORD[w] then mods[#mods + 1] = MOD_WORD[w]
		elseif not base and BaseKey(w) and (not little or i == #words or prev == "on" or prev == "to" or MOD_WORD[prev]) then base = BaseKey(w)
		elseif not (w == "what" or w == "whats" or w == "is" or w == "on" or w == "does" or w == "do" or w == "bound"
			or w == "to" or w == "my" or w == "key" or w == "the" or w == "button") then other = true end
	end
	if not base or other then return nil end
	table.sort(mods)
	local key = ""
	for _, m in ipairs({ "CTRL", "SHIFT", "ALT" }) do
		for _, x in ipairs(mods) do if x == m then key = key .. m .. "-" break end end
	end
	return { on = key .. base }
end

--- The question as Advanced syntax: its answer and its Alt+` (a search question).
function K.Line(q)
	q = q or {}
	if q.nokey then
		local parts = { "@spell", "is:nokey" }
		for _, w in ipairs(q.nokey) do parts[#parts + 1] = w end
		parts[#parts + 1] = "sort:list"
		return table.concat(parts, " ") .. " "
	end
	if q.on then return "@keybind bind:" .. q.on:lower() .. " " end
	if q.unbound then return "@keybind is:unbound sort:list " end
	local parts = { "@keybind", "is:free" }
	for _, m in ipairs(q.free or {}) do parts[#parts + 1] = m:lower() end
	parts[#parts + 1] = "sort:list"
	return table.concat(parts, " ") .. " "
end
K.ToAdvanced = K.Line

--- A key as the game writes it ("Ctrl-F").
function K.KeyText(key) return KeysText(key) or key end

function K.Footer(q, rows)
	q = q or {}
	if q.nokey then return L["Spells on your bars that no key presses"] end
	if q.on then return L["What %s does"]:format(K.KeyText(q.on)) end
	if q.unbound then return L["Actions with no key"] end
	return L["Keys nothing is bound to: Enter starts Quick Keybind Mode"]
end

function K.None(q)
	q = q or {}
	if q.nokey then return { ns.NoteRow(L["Every spell on your bars has a key"]) } end
	if q.on then return { ns.NoteRow(L["Nothing is bound to %s"]:format(K.KeyText(q.on))) } end
	if q.unbound then return { ns.NoteRow(L["Every action like that has a key"]) } end
	return { ns.NoteRow(L["Every key like that is bound"]) }
end

----------------------------------------------------------------------
-- Copying keybinds between characters: "copy keybinds from <name>", "undo keybind copy" (1.13.9)
----------------------------------------------------------------------

local KC = {}
ns.KeybindCopy = KC
local SEP = ns.DETAIL_SEP
KC.RECORD_DELAY = 1 -- (s after the bindings change before they're kept: several changes at once kept once)

--- Your keybinds now, as the game lists them: { [command] = { key, ... } } and the commands in the list's order.
local current, currentOrder -- (kept until the bindings change: the answer is made again on every keystroke)
local function Keys(ok, command, cat, ...)
	local keys = {}
	for j = 1, select("#", ...) do local k = Str((select(j, ...))) if k then keys[#keys + 1] = k end end
	return ok and Str(command) or nil, keys
end
function KC.Current()
	if current then return current, currentOrder end
	local map, order = {}, {}
	if not (GetNumBindings and GetBinding) then return map, order end
	for i = 1, ns.Num(ns.Safe(GetNumBindings)) or 0 do
		local command, keys = Keys(pcall(GetBinding, i))
		if command and not command:find("^HEADER_") then
			order[#order + 1] = command
			map[command] = keys
		end
	end
	current, currentOrder = map, order
	return map, order
end
function KC.ForgetCurrent() current, currentOrder = nil, nil end

local function Packed(keys) return #keys > 0 and table.concat(keys, "\t") or nil end
local function Unpacked(s)
	local out = {}
	for k in tostring(s or ""):gmatch("[^\t]+") do out[#out + 1] = k end
	return out
end

--- Keeps this character's keybinds (those bound), with its name and when.
function KC.Record()
	local guid = ns.PlayerGUID()
	local all = guid and ns.DbTable("keybindsByChar")
	if not all then return end
	local map = KC.Current()
	-- (every action this character has, "" for one with no key: an action it lacks, an addon not loaded there, is
	-- left alone when copying; review 1.13.11)
	local b, bound = {}, 0
	for command, keys in pairs(map) do
		b[command] = Packed(keys) or ""
		if #keys > 0 then bound = bound + 1 end
	end
	if bound == 0 then return end -- (read before the bindings loaded: nothing kept)
	-- (the same as kept: not written again; override bindings fire UPDATE_BINDINGS on every fight)
	local old = all[guid]
	if type(old) == "table" and type(old.b) == "table" then
		local same = true
		for c, v in pairs(b) do if old.b[c] ~= v then same = false break end end
		if same then for c in pairs(old.b) do if b[c] == nil then same = false break end end end
		if same then return end
	end
	all[guid] = { name = ns.CharacterName(), at = ns.Now(), set = ns.Num(ns.Safe(GetCurrentBindingSet)), b = b }
end

local recordSoon = false
local recorder = CreateFrame("Frame")
pcall(recorder.RegisterEvent, recorder, "PLAYER_LOGIN")
pcall(recorder.RegisterEvent, recorder, "UPDATE_BINDINGS")
recorder:SetScript("OnEvent", function(_, event)
	if event == "UPDATE_BINDINGS" then KC.ForgetCurrent() end
	-- (Terminal's own Enter, bound a moment for a press, isn't a change of yours)
	local at = ns.Secure and ns.Secure.boundAt
	if event == "UPDATE_BINDINGS" and at and GetTime() - at < 0.5 then return end
	if recordSoon then return end
	recordSoon = true
	C_Timer.After(KC.RECORD_DELAY, function() recordSoon = false KC.Record() end)
end)
KC.recorder = recorder -- (tests)

--- Your other characters with keybinds kept: { { guid, name, record } }, by name.
function KC.Others()
	local me = ns.PlayerGUID()
	local out = {}
	for guid, r in pairs(ns.DbTable("keybindsByChar") or {}) do
		if guid ~= me and type(r) == "table" and type(r.b) == "table" and type(r.name) == "string" and next(r.b) then out[#out + 1] = { guid, r.name, r } end
	end
	table.sort(out, function(a, b) return a[2] < b[2] end)
	return out
end

--- The characters a typed name means: the one named so, else those whose name starts with it or has it as a word.
function KC.Named(typed)
	local exact, near = {}, {}
	for _, o in ipairs(KC.Others()) do
		local n = ns.QuestionName(o[2])
		if n == typed then exact[#exact + 1] = o
		elseif n:sub(1, #typed) == typed or (" " .. n .. " "):find(" " .. typed .. " ", 1, true) then near[#near + 1] = o end
	end
	return #exact > 0 and exact or near
end

local function Same(a, b)
	if #a ~= #b then return false end
	local x, y = {}, {}
	for i, k in ipairs(a) do x[i] = k end
	for i, k in ipairs(b) do y[i] = k end
	table.sort(x) table.sort(y)
	for i = 1, #x do if x[i] ~= y[i] then return false end end
	return true
end

--- What differs between a character's kept keybinds and yours: { { command, theirs = keys, mine = keys } } in the
--- game's order, and how many of theirs are for actions this character doesn't have (an addon not here).
function KC.Diffs(record)
	local mine, order = KC.Current()
	local theirs = record.b or {}
	local out, missing = {}, 0
	for _, command in ipairs(order) do
		-- (an action they don't have, an addon not loaded there: left as yours)
		if theirs[command] ~= nil then
			local t, m = Unpacked(theirs[command]), mine[command] or {}
			if not Same(t, m) then out[#out + 1] = { command = command, theirs = t, mine = m } end
		end
	end
	for command in pairs(theirs) do if mine[command] == nil then missing = missing + 1 end end
	return out, missing
end

--- The action a key does now, or nil.
local function ActionOf(k)
	local a = Str(ns.Safe(GetBindingAction, k))
	return a ~= "" and a or nil
end
--- Lets go of an action's keys, only those still on it (an earlier change may have given one to another action:
--- review 1.13.11, a copy lost keys so).
local function Release(command)
	for _, k in ipairs({ ns.Safe(GetBindingKey, command) }) do
		k = Str(k)
		if k and ActionOf(k) == command then ns.Safe(SetBinding, k) end
	end
end
--- Gives an action these keys; how many the game refused, and the actions keys were taken from.
local function Bind(command, keys, taken)
	local refused = 0
	for _, k in ipairs(keys) do
		local was = ActionOf(k)
		if was and was ~= command and taken then taken[#taken + 1] = was end
		if not ns.Safe(SetBinding, k, command) then refused = refused + 1 end
	end
	return refused
end
--- Several actions at once: every old key let go first, then the new ones given (one after another lost keys an
--- earlier one had just been given). How many keys the game refused.
local function ApplyAll(list)
	for _, d in ipairs(list) do Release(d.command) end
	local refused = 0
	for _, d in ipairs(list) do refused = refused + Bind(d.command, d.theirs) end
	return refused
end
local function Save() ns.Safe(SaveBindings, ns.Num(ns.Safe(GetCurrentBindingSet)) or 1) KC.ForgetCurrent() end

--- Keeps your keybinds before a copy (what "undo keybind copy" puts back).
-- (a backup is this session's: one from an earlier session would undo every change made by hand since; review 1.13.11)
KC.SESSION = (_G.time and _G.time()) or 0
function KC.Backup()
	local guid = ns.PlayerGUID()
	local all = guid and ns.DbTable("keybindsBackup")
	if not all then return end
	local map = KC.Current()
	local b = {}
	for command, keys in pairs(map) do b[command] = Packed(keys) or "" end
	all[guid] = { at = ns.Now(), session = KC.SESSION, b = b }
end
function KC.BackupOf()
	local guid = ns.PlayerGUID()
	local all = guid and ns.DbTable("keybindsBackup")
	local r = all and all[guid]
	if type(r) == "table" and r.session ~= KC.SESSION then all[guid] = nil return nil end
	return type(r) == "table" and type(r.b) == "table" and r or nil
end

local function InCombat() return InCombatLockdown and InCombatLockdown() end
local function Said(msg) ns:Print(msg) end

--- Copies every difference (yours kept first). Returns how many.
function KC.CopyAll(record)
	if InCombat() then Said(L["Keybinds can't be changed in combat."]) return 0 end
	-- (yours from before the first change kept: a row copied one, then all; undo goes back past both)
	if not KC.BackupOf() then KC.Backup() end
	local diffs = KC.Diffs(record)
	local refused = ApplyAll(diffs)
	Save()
	KC.Record()
	Said(L["Copied %d keybinds from %s (\"undo keybind copy\" puts yours back)."]:format(#diffs, tostring(record.name)))
	if refused > 0 then Said(L["The game refused %d of the keys."]:format(refused)) end
	return #diffs
end

--- Puts back the keybinds kept before the last copy.
function KC.Undo()
	local r = KC.BackupOf()
	if not r then Said(L["No keybind copy to undo."]) return false end
	if InCombat() then Said(L["Keybinds can't be changed in combat."]) return false end
	local mine, order = KC.Current()
	local list = {}
	for _, command in ipairs(order) do
		if r.b[command] ~= nil then
			local keys = Unpacked(r.b[command])
			if not Same(keys, mine[command] or {}) then list[#list + 1] = { command = command, theirs = keys } end
		end
	end
	ApplyAll(list)
	Save()
	local all = ns.DbTable("keybindsBackup")
	if all then all[ns.PlayerGUID()] = nil end
	KC.Record()
	Said(L["Your keybinds are as they were before the copy."])
	return true
end

local function KeysOf(keys)
	if #keys == 0 then return L["not bound"] end
	local t = {}
	for _, k in ipairs(keys) do t[#t + 1] = KeysText(k) or k end
	return table.concat(t, ", ")
end
local function NameOf(command)
	local n = Str(_G["BINDING_NAME_" .. command])
	if not n and GetBindingName then local ok, x = pcall(GetBindingName, command) n = ok and Str(x) or nil end
	return n or command
end

-- the rows' Enter
local function CopyOne(e)
	if InCombat() then Said(L["Keybinds can't be changed in combat."]) return end
	if not KC.BackupOf() then KC.Backup() end -- (the first change of a copy keeps yours: undo puts them back)
	-- (the keys it has now, not those the list was made with: rows copied one after another; review 1.13.11)
	Release(e.copyCommand)
	local taken = {}
	Bind(e.copyCommand, e.copyKeys, taken)
	Save()
	KC.Record()
	local msg = L["%s: %s, as %s has it."]:format(tostring(e.name), KeysOf(e.copyKeys), tostring(e.copyFrom))
	if #taken > 0 then
		local names = {}
		for i, c in ipairs(taken) do names[i] = NameOf(c) end
		msg = msg .. " " .. L["(taken from %s)"]:format(table.concat(names, ", "))
	end
	Said(msg)
end
local function CopyEvery(e) KC.CopyAll(e.copyRecord) end
local function UndoRow() KC.Undo() end
local function WriteName(e)
	local UI = ns.UI
	local line = "copy keybinds from " .. e.pickName
	if UI and UI.WalkTo then UI:WalkTo(line) elseif UI and UI.SetQuery then UI:SetQuery(line, #line) end
end

local function Row(t)
	t.kind, t.kindLabel, t.raw, t.icon = "keybinds", ns:KindLabel(ns.providers.keybinds), true, ICON
	t.noCombat = true
	return t
end

--- "copy keybinds from <name>", "compare keybinds with <name>", "keybinds from <name>": { name = typed };
--- "undo keybind copy": { undo = true }; nil otherwise.
function KC.Question(text)
	local t = ns.QuestionText(text)
	if not t then return nil end
	local words = {}
	for w in t:gmatch("%S+") do words[#words + 1] = w end
	local key, undo = false, false
	for _, w in ipairs(words) do
		if KEY_WORD[w] then key = true end
		if w == "undo" or w == "revert" or w == "restore" then undo = true end
	end
	if not key then return nil end
	if undo then
		for _, w in ipairs(words) do
			if not (KEY_WORD[w] or w == "undo" or w == "revert" or w == "restore" or w == "copy" or w == "the" or w == "my"
				or w == "last" or w == "copied") then return nil end
		end
		return { undo = true }
	end
	-- the name: what follows "from" / "with" / "of" / "like"
	for i, w in ipairs(words) do
		if w == "from" or w == "with" or w == "of" or w == "like" then
			local before = {}
			for j = 1, i - 1 do before[#before + 1] = words[j] end
			for _, b in ipairs(before) do
				if not (KEY_WORD[b] or b == "copy" or b == "compare" or b == "import" or b == "take" or b == "use" or b == "my"
					or b == "the" or b == "same" or b == "get") then return nil end
			end
			local rest = {}
			for j = i + 1, #words do if not (words[j] == "my" and j == i + 1) then rest[#rest + 1] = words[j] end end
			if #rest == 0 or #rest > 3 then return nil end
			local name = table.concat(rest, " ")
			-- (a copy said, or a character of yours named: "the key of karazhan", "keybinds with shift" aren't; review
			-- 1.13.11)
			local verb = false
			for _, b in ipairs(before) do if b == "copy" or b == "compare" or b == "import" then verb = true end end
			if not verb and #KC.Named(name) == 0 then return nil end
			return { name = name }
		end
	end
	return nil
end

--- Its rows: what differs from that character, a row copying all of it on top; the footer.
function KC.Answer(q)
	q = q or {}
	local rows = {}
	local backup = KC.BackupOf()
	if q.undo then
		if not backup then return { ns.NoteRow(L["No keybind copy to undo."]) }, L["Keybinds"] end
		rows[1] = Row({ key = "keycopy:undo", name = L["Put back your keybinds from before the copy"], detail = ns.Ago(ns.Now() - (backup.at or ns.Now())),
			activate = UndoRow, actionVerb = L["undo"], _score = 100 })
		return rows, L["Keybinds"]
	end
	local found = KC.Named(q.name or "")
	if #found == 0 then
		local names = {}
		for _, o in ipairs(KC.Others()) do names[#names + 1] = o[2] end
		local say = #names > 0 and L["Keybinds kept for: %s (each when it last logged in)"]:format(table.concat(names, ", "))
			or L["No other character's keybinds kept yet: log in on it once."]
		return { ns.NoteRow(L["No keybinds kept for %s"]:format(q.name or "?"), say) }, L["Keybinds"]
	end
	if #found > 1 then
		for i, o in ipairs(found) do
			rows[i] = Row({ key = "keycopy:pick:" .. o[1], name = o[2], detail = L["Enter: compare with this one"], pickName = ns.QuestionName(o[2]),
				activate = WriteName, staysOpen = true, actionVerb = L["compare"], _score = 100 - i })
		end
		return rows, L["Which character?"]
	end
	local o = found[1]
	local r = o[3]
	local diffs, missing = KC.Diffs(r)
	if #diffs == 0 then
		rows[1] = ns.NoteRow(L["Your keybinds are the same as %s's"]:format(o[2]))
	else
		rows[1] = Row({ key = "keycopy:all", name = L["Copy all %d from %s"]:format(#diffs, o[2]),
			detail = L["yours kept first: \"undo keybind copy\" puts them back"], copyRecord = r, copyAll = true,
			activate = CopyEvery, actionVerb = L["copy all"], _score = 1000 })
		for i, d in ipairs(diffs) do
			local name = NameOf(d.command)
			rows[#rows + 1] = Row({ key = "keycopy:" .. d.command, name = name,
				detail = ns.Detail(L["%s: %s"]:format(o[2], KeysOf(d.theirs)), L["yours: %s"]:format(KeysOf(d.mine))),
				copyCommand = d.command, copyKeys = d.theirs, copyMine = d.mine, copyFrom = o[2], copyOne = true,
				activate = CopyOne, actionVerb = L["copy it"], _score = 999 - i })
		end
	end
	if backup then
		rows[#rows + 1] = Row({ key = "keycopy:undo", name = L["Put back your keybinds from before the copy"], detail = ns.Ago(ns.Now() - (backup.at or ns.Now())),
			activate = UndoRow, actionVerb = L["undo"], _score = 1 })
	end
	local note = L["%s's keybinds, kept %s"]:format(o[2], ns.Ago(ns.Now() - (r.at or ns.Now())))
	if missing > 0 then note = note .. SEP .. L["%d for addons not here, left out"]:format(missing) end
	if (ns.Num(ns.Safe(GetCurrentBindingSet)) or 2) == 1 then note = note .. SEP .. L["yours are account-wide: a copy changes them for every character using them"] end
	return rows, note
end
