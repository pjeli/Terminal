local ns = select(2, ...)
local L = ns.L
local T = ns.Theme

-- Options panel (Game Menu > Options > AddOns > Terminal) and the .options command.
-- Every control writes through Theme.Set / Theme.ApplyPreset, so changes show live in the
-- preview and the terminal, and the same settings stay reachable from  .set  in any client.

local O = {}
ns.Options = O
O.widgets = {}

local panel = CreateFrame("Frame", "TerminalOptionsPanel")
panel.name = "Terminal"
panel:Hide()
O.panel = panel

local function Label(text, template, x, y, parent)
	local fs = (parent or panel):CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
	fs:SetPoint("TOPLEFT", x, y)
	fs:SetText(text)
	return fs
end

local WHITE = "Interface\\Buttons\\WHITE8X8"
local FLAT = ns.Panel.FLAT -- (a white backdrop with a 1 px edge, coloured by each user)

----------------------------------------------------------------------
-- Controls
----------------------------------------------------------------------

local function Slider(key, x, y)
	local f = T.FIELDS[key]
	Label(f.label, "GameFontHighlight", x, y)
	local s = CreateFrame("Slider", nil, panel, "BackdropTemplate")
	s:SetOrientation("HORIZONTAL")
	s:SetSize(190, 14)
	s:SetPoint("TOPLEFT", x + 110, y - 1)
	s:SetBackdrop(FLAT)
	s:SetBackdropColor(0, 0, 0, 0.5)
	s:SetBackdropBorderColor(0.4, 0.4, 0.4, 1)
	s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
	s:SetMinMaxValues(f.min, f.max)
	s:SetValueStep(f.step)
	if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
	s:EnableMouseWheel(true)
	local value = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	value:SetPoint("LEFT", s, "RIGHT", 8, 0)
	s:SetScript("OnValueChanged", function(_, v)
		value:SetText(T.Format(key, v))
		if not O.syncing then T.Set(key, v) end
	end)
	s:SetScript("OnMouseWheel", function(self, delta)
		self:SetValue(self:GetValue() + delta * f.step)
	end)
	s.valueText = value
	O.widgets[key] = s
end

local function PickColor(key)
	local prev = T.Get()[key]
	local r, g, b = T.RGB(prev or T.Get().accent) -- (fzfColor unset: the selection colour)
	if ColorPickerFrame and ColorPickerFrame.SetupColorPickerAndShow then
		local function apply()
			local nr, ng, nb = ColorPickerFrame:GetColorRGB()
			T.Set(key, ("%02x%02x%02x"):format(math.floor(nr * 255 + 0.5), math.floor(ng * 255 + 0.5), math.floor(nb * 255 + 0.5)))
		end
		ColorPickerFrame:SetupColorPickerAndShow({
			r = r, g = g, b = b, hasOpacity = false,
			swatchFunc = apply,
			cancelFunc = function() T.Set(key, prev) end,
		})
	else
		ns:Print(L["Set it from the terminal instead:  .set %s rrggbb"]:format(key))
	end
end

local function Swatch(key, x, y)
	local b = CreateFrame("Button", nil, panel, "BackdropTemplate")
	b:SetSize(18, 18)
	b:SetPoint("TOPLEFT", x, y)
	b:SetBackdrop(FLAT)
	b:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
	if T.FIELDS[key].optional and b.RegisterForClicks then
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp") -- (right-click: back to the theme's own colour)
	end
	b:SetScript("OnClick", function(_, button)
		if button == "RightButton" and T.FIELDS[key].optional then T.Set(key, "accent") return end
		PickColor(key)
	end)
	local l = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	l:SetPoint("LEFT", b, "RIGHT", 6, 0)
	l:SetText(T.FIELDS[key].label .. (T.FIELDS[key].optional and ("  |cff8a8a8a" .. L["(right-click: selection colour)"] .. "|r") or ""))
	O.widgets[key] = b
end

----------------------------------------------------------------------
-- Colour example: a small sample beside the theme buttons, drawn with the current colours
----------------------------------------------------------------------

-- (in the player's language: a few letters of each word of the name, as one would type them)
O.SAMPLE_QUERY, O.SAMPLE_NAME, O.SAMPLE_KIND = L["hvy ban"], L["Heavy Linen Bandage"], L["First Aid"]

--- The sample name's letters the sample search matches (Colorize's set): each word's, as the terminal marks them.
function O.SampleLetters()
	local set, name = {}, O.SAMPLE_NAME
	local lname = ns.Lower and ns.Lower(name) or name:lower()
	for word in O.SAMPLE_QUERY:gmatch("%S+") do
		local _, pos = ns.Fuzzy.match(ns.Lower and ns.Lower(word) or word:lower(), name, lname)
		for _, k in ipairs(pos or {}) do set[k] = true end
	end
	return set
end

local pv = CreateFrame("Frame", nil, panel, "BackdropTemplate")
pv:SetSize(196, 52)
pv:SetPoint("TOPLEFT", 440, -84)
pv:SetBackdrop(FLAT)
if pv.SetClipsChildren then pv:SetClipsChildren(true) end
Label(L["Example"], "GameFontNormal", 440, -66)
O.preview = pv

pv.prompt = pv:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
pv.prompt:SetPoint("TOPLEFT", 8, -7)
pv.query = pv:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
pv.query:SetPoint("LEFT", pv.prompt, "RIGHT", 5, 0)
pv.caret = pv:CreateTexture(nil, "OVERLAY")
pv.caret:SetSize(2, 13)
pv.caret:SetPoint("LEFT", pv.query, "RIGHT", 1, 0)
pv.band = pv:CreateTexture(nil, "BACKGROUND", nil, 1)
pv.band:SetPoint("TOPLEFT", 3, -27)
pv.band:SetPoint("TOPRIGHT", -3, -27)
pv.band:SetHeight(20)
pv.label = pv:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
pv.label:SetPoint("LEFT", pv.band, "LEFT", 6, 0)
pv.detail = pv:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
pv.detail:SetPoint("RIGHT", pv.band, "RIGHT", -6, 0)

local function PaintPreview()
	local t = T.Get()
	local r, g, b = T.RGB(t.bg)
	pv:SetBackdropColor(r, g, b, t.bgAlpha)
	pv:SetBackdropBorderColor(T.RGB(t.border))
	pv.prompt:SetText("|cff" .. t.prompt .. t.promptText:gsub("|", "||") .. "|r")
	pv.query:SetText("hvy ban")
	pv.query:SetTextColor(T.RGB(t.text))
	pv.caret:SetColorTexture(T.RGB(t.accent))
	local box = t.cursor == "blinking-box" or t.cursor == "solid-box"
	pv.caret:SetSize(box and 8 or 2, 13)
	pv.caret:SetAlpha(box and 0.85 or 1)
	local ar, ag, ab = T.RGB(t.accent)
	pv.band:SetColorTexture(ar, ag, ab, 0.18)
	ns.Fuzzy.matchColor = "|cff" .. t.match
	pv.label:SetText(ns.Fuzzy.Colorize(O.SAMPLE_NAME, O.SampleLetters()))
	pv.label:SetTextColor(T.RGB(t.text))
	pv.detail:SetText(O.SAMPLE_KIND)
	pv.detail:SetTextColor(T.RGB(t.dim))
end

-- The example plays on a loop, the way the terminal moves with the chosen animation and cursor:
-- it opens, the query is typed, the result comes in, the cursor blinks while idle, then it closes.
local QUERY = O.SAMPLE_QUERY
local TYPE_AT, TYPE_STEP, IDLE, GAP = 0.15, 0.11, 2.4, 0.5
local demo = { t = 0 }
O.demo = demo

local Ease, Move = T.Ease, T.Move
local STEP = 1 / 30 -- the example redraws 30 times a second, and only what changed

-- each setter touches the frame only when the value changed
local function Alpha(f, a)
	a = math.floor(a * 50 + 0.5) / 50
	if f._a ~= a then f._a = a; f:SetAlpha(a) end
end
local function PreviewAt(y) -- the example moved y pixels from its place (opening, closing)
	y = math.floor((y or 0) + 0.5)
	if pv._y == y then return end
	pv._y = y
	pv:ClearAllPoints()
	pv:SetPoint("TOPLEFT", 440, -84 + y)
end
local function LabelAt(dx)
	dx = math.floor(dx + 0.5)
	if pv.label._dx == dx then return end
	pv.label._dx = dx
	pv.label:ClearAllPoints()
	pv.label:SetPoint("LEFT", pv.band, "LEFT", 6 + dx, 0)
end

function O.AnimatePreview(elapsed)
	demo.t = demo.t + (elapsed or 0)
	demo.acc = (demo.acc or 0) + (elapsed or 0)
	if demo.acc < STEP and elapsed and elapsed > 0 and elapsed < STEP then return end
	demo.acc = 0
	local t = T.Get()
	local A = T.Animation(t) -- nil: animations off
	local open = A and A.open or 0
	local close = A and A.close or 0
	local typed = open + TYPE_AT + #QUERY * TYPE_STEP
	local rowFade = A and A.rowFade or 0
	local closeAt = typed + rowFade + IDLE
	local cycle = closeAt + close + GAP
	local c = demo.t % cycle
	demo.phase = c
	-- opening and closing: fade, and the style's drift (scaled to the example's size)
	local alpha, y = 1, 0
	if A and c < open then
		alpha, y = Ease(c / (A.fade or open)), -A.drift * 0.4 * (1 - Move(A, c / open))
	elseif c >= closeAt then
		local k = A and close > 0 and Ease((c - closeAt) / close) or 1
		alpha, y = 1 - k, A and -A.closeDrift * 0.4 * k or 0
	end
	Alpha(pv, alpha)
	PreviewAt(-y)
	-- typing, a letter at a time
	local n = math.max(0, math.min(#QUERY, math.floor((c - open - TYPE_AT) / TYPE_STEP) + 1))
	if c < open + TYPE_AT then n = 0 end
	if demo.typed ~= n then demo.typed = n; pv.query:SetText(QUERY:sub(1, n)) end
	-- the result comes in once typed, as rows do (fade; cascade swings it in from the left and,
	-- closing, back out)
	local k, dx = 0, 0
	local slide = A and A.slide or 0
	if c >= typed then
		local x = rowFade > 0 and (c - typed) / rowFade or 1
		k = Ease(x)
		dx = -slide * (1 - Move(A, x))
	end
	if A and A.foldOut and c >= closeAt then dx = -slide * Ease((c - closeAt) / close) end
	Alpha(pv.band, k)
	Alpha(pv.label, k)
	Alpha(pv.detail, k)
	LabelAt(dx)
	-- the cursor: solid while typing, then blinking (or not) as set, at the set speed
	local box = t.cursor == "blinking-box" or t.cursor == "solid-box"
	local blink = t.cursor == "blinking-line" or t.cursor == "blinking-box" or not T.CURSOR_LABELS[t.cursor]
	local a = 1
	local idle = c - typed - 0.45
	if blink and idle > 0 then
		local wave = math.cos(idle * math.pi * 2 * (t.blinkRate or 0.8))
		a = box and math.max(0, math.min(1, 0.5 + 1.4 * wave)) or (0.55 + 0.45 * wave)
	end
	Alpha(pv.caret, a * (box and 0.85 or 1))
end
pv:SetScript("OnUpdate", function(_, elapsed) O.AnimatePreview(elapsed) end)

----------------------------------------------------------------------
-- Layout
----------------------------------------------------------------------

-- (the heading a few pixels higher, 1.1.11, the player's screenshot: room between the notice and the Theme / Example
-- labels at -66; nothing below can move down, the panel reaching its frame's edge)
Label("Terminal", "GameFontNormalLarge", 16, -13)
Label(L["Theme and layout of the terminal. Everything here can also be set from the terminal, e.g.  .set accent ff79c6"], "GameFontHighlightSmall", 16, -35)
-- (1.1.10, the player: a little notice that there are more settings in Terminal itself: Keep your session and the
-- mail warning have no control here, the panel being full to its frame's edge)
O.widgets.moreNote = Label("|cff8ab4f8" .. L["More settings in Terminal itself: type  terminal settings  (or .set) to list and change every one."] .. "|r",
	"GameFontHighlightSmall", 16, -48)

-- Dropdowns: a button that opens a list of choices (themes, cursor styles)
local openLists = {}
local function Dropdown(x, y, w, ids, labelOf, onPick)
	local menu = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	menu:SetSize(w, 22)
	menu:SetPoint("TOPLEFT", x, y)
	local arrow = menu:CreateTexture(nil, "OVERLAY")
	arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
	arrow:SetSize(12, 12)
	arrow:SetPoint("RIGHT", -8, 0)
	arrow:SetRotation(-math.pi / 2) -- pointing down

	local list = CreateFrame("Frame", nil, panel, "BackdropTemplate")
	list:SetPoint("TOPLEFT", menu, "BOTTOMLEFT", 0, -2)
	list:SetSize(w, #ids * 20 + 8)
	list:SetFrameStrata("DIALOG")
	list:SetBackdrop({ bgFile = WHITE, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
	list:SetBackdropColor(0.05, 0.04, 0.03, 0.97)
	list:SetBackdropBorderColor(0.69, 0.5, 0.25, 1)
	list:Hide()
	openLists[#openLists + 1] = list
	local items = {}
	for i, id in ipairs(ids) do
		local item = CreateFrame("Button", nil, list)
		item:SetSize(w - 8, 20)
		item:SetPoint("TOPLEFT", 4, -4 - (i - 1) * 20)
		local hl = item:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetColorTexture(1, 0.82, 0, 0.18)
		item.text = item:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
		item.text:SetPoint("LEFT", 8, 0)
		item.text:SetText(labelOf(id))
		item:SetScript("OnClick", function()
			list:Hide()
			onPick(id)
		end)
		items[id] = item
	end
	menu:SetScript("OnClick", function()
		local show = not list:IsShown()
		for _, l in ipairs(openLists) do l:Hide() end
		list:SetShown(show)
	end)
	panel:HookScript("OnHide", function() list:Hide() end)
	return menu, list, items
end

-- marks the current choice in a dropdown's list in gold
local function MarkChoice(items, current, labelOf)
	for id, item in pairs(items) do
		local label = labelOf(id)
		item.text:SetText(id == current and ("|cffffd100" .. label .. "|r") or label)
	end
end

-- Themes
Label(L["Theme"], "GameFontNormal", 16, -66)
local function ThemeLabel(id) return T.PRESETS[id].label end
O.widgets.themeMenu, O.widgets.themeList, O.themeItems = Dropdown(16, -84, 200, T.PRESET_ORDER, ThemeLabel, function(id) T.ApplyPreset(id) end)

-- Prompt character: type anything, up to 3 characters
Label(L["Prompt character"], "GameFontNormal", 16, -124)
local promptBox = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
promptBox:SetSize(46, 20)
promptBox:SetPoint("TOPLEFT", 22, -142)
promptBox:SetAutoFocus(false)
promptBox:SetMaxLetters(3)
local function SavePrompt(self)
	local ok = T.Set("promptText", self:GetText())
	if not ok then self:SetText(T.Get().promptText) end
	self:ClearFocus()
end
promptBox:SetScript("OnEnterPressed", SavePrompt)
promptBox:SetScript("OnEditFocusLost", function(self)
	if self:GetText() ~= T.Get().promptText then SavePrompt(self) end
end)
promptBox:SetScript("OnEscapePressed", function(self)
	self:SetText(T.Get().promptText)
	self:ClearFocus()
end)
O.widgets.promptText = promptBox

-- Cursor style: a dropdown beside the prompt box
Label(L["Cursor"], "GameFontNormal", 130, -124)
local function CursorLabel(id) return T.CURSOR_LABELS[id] end
O.widgets.cursor, O.widgets.cursorList, O.cursorItems = Dropdown(130, -142, 140, T.CURSOR_ORDER, CursorLabel, function(id) T.Set("cursor", id) end)

-- Animation style: a dropdown beside the cursor's (the example above plays it)
Label(L["Animation"], "GameFontNormal", 284, -124)
local function AnimLabel(id) return T.ANIMATION_LABELS[id] end
O.widgets.animations, O.widgets.animationList, O.animationItems = Dropdown(284, -142, 140, T.ANIMATION_ORDER, AnimLabel, function(id)
	T.Set("animations", id)
	demo.t, demo.acc = 0, 1 -- the example plays the new style from the start
end)

-- Colours
Label(L["Colours"], "GameFontNormal", 16, -176)
local colourKeys = { "prompt", "accent", "match", "text", "dim", "bg", "promptBg", "border", "fzfColor" }
for i, key in ipairs(colourKeys) do
	Swatch(key, 16 + ((i - 1) % 3) * 140, -196 - math.floor((i - 1) / 3) * 24)
end

-- Layout
Label(L["Layout"], "GameFontNormal", 16, -276)
Slider("bgAlpha", 16, -298)
Slider("fontSize", 16, -320)
Slider("rows", 16, -342)
Slider("width", 16, -364)
Slider("scale", 16, -386)
Slider("blinkRate", 16, -408)
Slider("zenDim", 16, -430) -- (.zen: how dark the screen gets behind the terminal)

local fontButton = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
fontButton:SetSize(150, 22)
fontButton:SetPoint("TOPLEFT", 440, -296) -- (beside the sliders)
fontButton:SetScript("OnClick", function()
	local cur, list = T.Get().font, T.FONT_ORDER
	local nextIdx = 1
	for i, f in ipairs(list) do
		if f == cur then nextIdx = i % #list + 1 end
	end
	T.Set("font", list[nextIdx])
end)
O.widgets.font = fontButton

local frameButton = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
frameButton:SetSize(150, 22)
frameButton:SetPoint("TOPLEFT", 440, -324)
frameButton:SetScript("OnClick", function()
	T.Set("frame", T.Get().frame == "classic" and "flat" or "classic")
end)
O.widgets.frame = frameButton

-- fuzzy finding's glow (Tab+`): its style, a click steps through them (its colour is the last swatch)
local glowButton = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
glowButton:SetSize(150, 22)
glowButton:SetPoint("TOPLEFT", 440, -352)
glowButton:SetScript("OnClick", function()
	local cur, list = T.Get().fzfGlow, T.FZF_GLOW_ORDER
	local nextIdx = 1
	for i, g in ipairs(list) do
		if g == cur then nextIdx = i % #list + 1 end
	end
	T.Set("fzfGlow", list[nextIdx])
end)
O.widgets.fzfGlowButton = glowButton

-- where waypoints go (TomTom's arrow, the map pin, both): shown only while TomTom (or an addon taking its calls) is there
local wayButton = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
wayButton:SetSize(190, 22)
wayButton:SetPoint("TOPLEFT", 440, -380)
wayButton:SetScript("OnClick", function()
	local cur, list = T.Get().waypoints, T.WAYPOINT_ORDER
	local nextIdx = 1
	for i, w in ipairs(list) do
		if w == cur then nextIdx = i % #list + 1 end
	end
	T.Set("waypoints", list[nextIdx])
end)
O.widgets.waypointsButton = wayButton

-- an on/off setting: a checkbox at x, y, its label beside it (`note` greyed after the label)
local function Check(key, x, y, note)
	local c = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
	c:SetSize(24, 24)
	c:SetPoint("TOPLEFT", x, y)
	c:SetScript("OnClick", function(self) T.Set(key, self:GetChecked() and "on" or "off") end)
	local label = T.FIELDS[key].label .. (note and ("  |cff8a8a8a" .. note .. "|r") or "")
	O.widgets[key] = c
	return Label(label, "GameFontHighlight", x + 26, y - 5)
end
-- (moves a checkbox and its label: Open on / takes the place of the profession indexing that WoW Forever hides)
local function PlaceCheck(key, labelKey, x, y)
	local c, l = O.widgets[key], O.widgets[labelKey]
	c:ClearAllPoints(); c:SetPoint("TOPLEFT", x, y)
	if l then l:ClearAllPoints(); l:SetPoint("TOPLEFT", x + 26, y - 5) end
end
-- (the long labels on the left, the short ones on the right)
Check("syntax", 16, -456, L["(@kinds, filters, .commands)"])
Check("hints", 440, -456)
Check("suggest", 16, -480, L["(\"try: ...\")"])
O.widgets.autoScanLabel = Check("autoScan", 440, -480)
O.widgets.slashKeyLabel = Check("slashKey", 440, -480, L["(slash commands)"])
-- (1.7.1, the player: Keep your session's checkbox too) above Key hints, a checkbox row higher in the right column:
-- under the style buttons (the waypoints one ends at -402), nothing below it moves
Check("keepSession", 440, -432)

-- the panel's own actions, on a row of their own below everything else (O.Refresh moves the row under the
-- last row of settings shown)
O.actionRow = O.actionRow or {}
O.ACTION_Y = -514 -- (under the checkboxes: the panel's last row)
local function Action(x, w, text, onClick)
	local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	b:SetSize(w, 22)
	b:SetPoint("TOPLEFT", x, O.ACTION_Y)
	O.actionRow[#O.actionRow + 1] = { b, x }
	b:SetText(text)
	b:SetScript("OnClick", onClick)
	return b
end
-- (already open: left as it is. clicking again where the button was opened a fresh terminal each time, what was typed
-- gone)
Action(16, 130, L["Open Terminal"], function() if not ns.UI:IsShown() then ns.UI:Open() end end)
-- (every setting, not the look alone as .theme reset does: asked for twice)
local resetAsked
O.resetButton = Action(156, 130, L["Reset to defaults"], function(self)
	if resetAsked then
		resetAsked = nil
		self:SetText(L["Reset to defaults"])
		T.Reset()
		ns:Print(L["Every setting on this panel is back to its default."])
		return
	end
	resetAsked = {}
	local asked = resetAsked
	self:SetText(L["Reset all settings?"])
	C_Timer.After(5, function()
		if resetAsked == asked then resetAsked = nil; self:SetText(L["Reset to defaults"]) end
	end)
end)
-- Sharing the look: Export opens the style string in a copy window (Ctrl+C); Import takes a pasted one
Action(296, 110, L["Export style"], function() ns:ShowText(L["Terminal style: paste it to a friend"], T.Export(), { compact = true }) end)

local importDialog -- built on first use
local function BuildImportDialog()
	if importDialog then return importDialog end
	local d = CreateFrame("Frame", "TerminalStyleImport", UIParent, "BackdropTemplate")
	if ns.Zen then ns.Zen.Made(d) end
	d:SetSize(520, 140)
	d:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
	d:SetFrameStrata("DIALOG")
	d:SetClampedToScreen(true)
	d:SetBackdrop(FLAT)
	d:SetBackdropColor(0.06, 0.06, 0.08, 0.96)
	d:SetBackdropBorderColor(0.4, 0.4, 0.45, 1)
	d:Hide()
	tinsert(UISpecialFrames, "TerminalStyleImport") -- Esc closes it

	-- (its title, hint and what Apply does: a style's, or a Pawn scale's for .weights; O.PasteDialog)
	local title = d:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	title:SetPoint("TOPLEFT", 14, -12)
	d.title = title
	local hint = d:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	hint:SetPoint("TOPLEFT", 14, -30)
	d.hint = hint

	local box = CreateFrame("EditBox", nil, d, "InputBoxTemplate")
	box:SetSize(492, 22)
	box:SetPoint("TOPLEFT", 20, -50)
	box:SetAutoFocus(false)
	box:SetMaxLetters(0)
	d.box = box

	-- (two lines under the box: a Pawn scale's reply names its stats; 0.65.x review: cut off at one line)
	local status = d:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	status:SetPoint("TOPLEFT", box, "BOTTOMLEFT", -6, -6)
	status:SetPoint("RIGHT", d, "RIGHT", -14, 0)
	status:SetJustifyH("LEFT")
	status:SetJustifyV("TOP")
	status:SetHeight(28)
	status:SetWordWrap(true)
	d.status = status

	local function Apply()
		local ok, msg = (d.onApply or T.Import)(box:GetText())
		status:SetText(msg)
		status:SetTextColor(ok and 0.4 or 1, ok and 1 or 0.4, 0.4)
		if ok then
			box:ClearFocus()
			local shown = d.shownAt
			C_Timer.After(0.8, function() if d:IsShown() and d.shownAt == shown then d:Hide() end end) -- (not one opened since)
		end
	end
	d.Apply = Apply
	box:SetScript("OnEnterPressed", Apply)
	box:SetScript("OnEscapePressed", function() d:Hide() end)

	local apply = CreateFrame("Button", nil, d, "UIPanelButtonTemplate")
	apply:SetSize(90, 22)
	apply:SetPoint("BOTTOMRIGHT", -108, 8)
	apply:SetText(L["Apply"])
	apply:SetScript("OnClick", Apply)
	local cancel = CreateFrame("Button", nil, d, "UIPanelButtonTemplate")
	cancel:SetSize(90, 22)
	cancel:SetPoint("BOTTOMRIGHT", -12, 8)
	cancel:SetText(L["Cancel"])
	cancel:SetScript("OnClick", function() d:Hide() end)
	importDialog = d
	return d
end

--- Opens a paste dialog (empty, focused): `title`, `hint`, and `apply(text)` -> ok, the line to say.
function O.PasteDialog(title, hint, apply)
	local d = BuildImportDialog()
	d.title:SetText(title)
	d.hint:SetText(hint)
	d.onApply = apply
	d.box:SetText("")
	d.status:SetText("")
	d.shownAt = (d.shownAt or 0) + 1
	d:Show()
	C_Timer.After(0.05, function() if d:IsShown() then d.box:SetFocus() end end)
	return d
end
--- Opens the style's paste dialog (empty, focused).
function O.ImportDialog()
	return O.PasteDialog(L["Import a Terminal style"], L["Paste a style string (Ctrl+V): it starts with %s"]:format(T.STYLE_MARK), T.Import)
end

Action(416, 110, L["Import style"], function() O.ImportDialog() end)

----------------------------------------------------------------------
-- Sync controls with the stored theme
----------------------------------------------------------------------

function O.Refresh()
	local t = T.Get()
	O.syncing = true
	for key, w in pairs(O.widgets) do
		local f = T.FIELDS[key]
		if f and f.kind == "number" then
			w:SetValue(t[key])
			w.valueText:SetText(T.Format(key, t[key]))
		elseif f and f.kind == "color" then
			w:SetBackdropColor(T.RGB(t[key] or t.accent))
		end
	end
	O.widgets.font:SetText(L["Font: %s"]:format(t.font:sub(1, 1):upper() .. t.font:sub(2)))
	local cur = T.CURSOR_LABELS[t.cursor] and t.cursor or "blinking-line"
	O.widgets.cursor:SetText(CursorLabel(cur))
	MarkChoice(O.cursorItems, cur, CursorLabel)
	O.widgets.frame:SetText(L["Frame: %s"]:format(t.frame == "classic" and L["Classic"] or L["Flat"]))
	O.widgets.fzfGlowButton:SetText(L["Fuzzy glow: %s"]:format(T.FZF_GLOW_LABELS[t.fzfGlow] or L["Breathing"]))
	O.widgets.waypointsButton:SetText(L["Waypoints: %s"]:format(T.WAYPOINT_LABELS[t.waypoints] or "TomTom"))
	O.widgets.waypointsButton:SetShown(ns.Maps and ns.Maps.TomTom and ns.Maps.TomTom() ~= nil or false)
	if not O.widgets.promptText:HasFocus() then O.widgets.promptText:SetText(t.promptText) end
	O.widgets.hints:SetChecked(t.hints and true or false)
	O.widgets.autoScan:SetChecked(t.autoScan and true or false)
	O.widgets.syntax:SetChecked(t.syntax and true or false)
	O.widgets.suggest:SetChecked(t.suggest ~= false)
	-- only where the game lets addons open profession windows: WoW Forever doesn't (db.noDirectOpen),
	-- so there each profession is indexed when you open it, and the option would do nothing
	local canScan = ns.db and ns.db.noDirectOpen == false
	O.widgets.autoScan:SetShown(canScan)
	O.widgets.autoScanLabel:SetShown(canScan)
	O.widgets.slashKey:SetChecked(t.slashKey == true)
	O.widgets.keepSession:SetChecked(t.keepSession ~= false)
	-- (beside Suggestions where the profession indexing is hidden; else under it, the panel's buttons a row lower)
	if O.slashPlaced ~= canScan then
		O.slashPlaced = canScan
		if canScan then PlaceCheck("slashKey", "slashKeyLabel", 16, -504) else PlaceCheck("slashKey", "slashKeyLabel", 440, -480) end
		for _, row in ipairs(O.actionRow) do
			row[1]:ClearAllPoints()
			row[1]:SetPoint("TOPLEFT", row[2], O.ACTION_Y - (canScan and 32 or 0))
		end
	end
	-- (the panel's buttons stay under the checkboxes: autoScan's is beside another one now, not a row of its own)
	local anim = T.ANIMATION_LABELS[t.animations] and t.animations or (t.animations == false and "off" or "smooth")
	O.widgets.animations:SetText(AnimLabel(anim))
	MarkChoice(O.animationItems, anim, AnimLabel)
	local preset = T.PRESETS[t.preset]
	O.widgets.themeMenu:SetText(preset and preset.label or L["Custom"])
	MarkChoice(O.themeItems, t.preset, ThemeLabel)
	PaintPreview()
	O.syncing = false
end

panel:SetScript("OnShow", O.Refresh)

----------------------------------------------------------------------
-- Registration and opening
----------------------------------------------------------------------

local function Register()
	if O.category or O.legacy then return true end
	if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
		local ok, cat = pcall(Settings.RegisterCanvasLayoutCategory, panel, "Terminal")
		if ok and cat then
			pcall(Settings.RegisterAddOnCategory, cat)
			O.category = cat
			return true
		end
	elseif InterfaceOptions_AddCategory then
		InterfaceOptions_AddCategory(panel)
		O.legacy = true
		return true
	end
	return false
end

if not Register() then
	local f = CreateFrame("Frame")
	f:RegisterEvent("PLAYER_LOGIN")
	f:SetScript("OnEvent", function() Register() end)
end

function O.Open()
	Register()
	local U = _G.C_SettingsUtil
	if O.category and U and U.OpenSettingsPanel then
		-- (the game's own call: the settings window's code opens itself; Blizzard's Settings.OpenToCategory only calls it)
		local id = (O.category.GetID and O.category:GetID()) or O.category.ID
		if not ns.Secure.OpenSettings(id) then ns.Secure.OpenSettings("Terminal") end
		return true
	elseif O.legacy and InterfaceOptionsFrame_OpenToCategory then
		InterfaceOptionsFrame_OpenToCategory(panel)
		return true
	end
	return false
end

ns:RegisterCommand("options", {
	desc = L["Open the Terminal options panel"],
	aliases = { "settings", "prefs" },
	run = function()
		if not O.Open() then
			return { L["The options panel isn't available in this client. Use .theme and .set instead."] }
		end
	end,
})

----------------------------------------------------------------------
-- Searchable: type a theme's name, or "options"
----------------------------------------------------------------------

local function ReopenOnThemes() ns.UI:Open("theme ") end
--- A "Theme: x" row picked: its preset (the row's presetId) applied, then the terminal reopened on the
--- theme list so the new look can be compared straight away. One function for every row.
local function ApplyPresetRow(e)
	T.ApplyPreset(e.presetId)
	C_Timer.After(0, ReopenOnThemes)
end

-- the Terminal Options row: the game opens the settings on Terminal's page (C_SettingsUtil.OpenSettingsPanel on the
-- secure button, as the game options rows do: Secure.SettingsMacro), not Terminal's code; .options (a command can't
-- carry a press) still opens it itself
local function OptionsMacro()
	Register()
	local c = O.category
	local id = c and ((c.GetID and c:GetID()) or c.ID)
	if type(id) ~= "number" then return nil end
	return ns.Secure.SettingsMacro(id)
end
local OPTIONS_SPEC = { macro = OptionsMacro, opensWindow = true }

----------------------------------------------------------------------
-- Terminal's own settings as rows ("terminal settings", "cursor", "bigger font", "zen dimming"; .set alone opens
-- them): each says its value; Enter turns an on/off one on or off, or lists the values to pick (.set's own list, the
-- prompt written as ".set cursor "); Shift+Enter puts back the default. They stay open, so several can be changed.
----------------------------------------------------------------------

-- (a colour's row names what it colours: its label alone, "Text", "Details", says too little in a list)
local SET_NAME = {
	promptText = L["Prompt character"], accent = L["Selection colour"], match = L["Match highlight colour"],
	text = L["Text colour"], dim = L["Details colour"], bg = L["Background colour"], border = L["Border colour"],
	fzfColor = L["Fuzzy glow colour"],
	mailWarn = L["Mail expiry warning"], -- (short: a long name's letters matched "loot", "map", "mailbox")
}
-- what each does, for its tooltip
local SET_DESC = {
	promptText = L["The characters before what you type (up to 3)."],
	prompt = L["The colour of what you type."],
	accent = L["The colour of the selected row and the cursor."],
	match = L["The colour of the letters your search matched."],
	text = L["The colour of the results' names."],
	dim = L["The colour of the details beside each result."],
	bg = L["The window's background colour."],
	promptBg = L["The background behind the prompt."],
	border = L["The colour of the window's edge."],
	bgAlpha = L["How solid the window is: lower lets the game show through."],
	frame = L["Classic: the game's tooltip frame. Flat: a thin line."],
	font = L["The font of the whole window."],
	fontSize = L["Bigger or smaller text."],
	width = L["How wide the window is."],
	rows = L["How many results show at once."],
	scale = L["Everything in the window bigger or smaller."],
	hints = L["The keys for the selected row, in the footer."],
	syntax = L["Colour what you type: @kinds, filters, .commands."],
	suggest = L["A faint example in the empty prompt."],
	keepSession = L["The search you left, with its results, and your tabs come back when Terminal opens again, and after a /reload or a new login. Off: it opens on an empty prompt (two or more tabs still last until a /reload)."],
	slashKey = L["The / key opens Terminal on a slash command (out of combat)."],
	animations = L["How the window opens, closes and moves."],
	cursor = L["The text cursor: a line or a box, blinking or solid."],
	blinkRate = L["How fast the cursor blinks."],
	zenDim = L["How dark .zen makes the screen behind Terminal."],
	autoScan = L["Read your professions quietly after login."],
	mailWarn = L["Say at login when mail with something in it runs out soon."],
	thankBuffs = L["Do a /thank to a player outside your group who buffs you (a buff that lasts over a minute), each at most once in 10 minutes, never in combat or a boss fight. With OneForAll's own \"Thank players who buff you\" on, Terminal leaves it to OneForAll."],
	minimapHide = L["Hide every addon's minimap button after each login, as .minimap hide does (.minimap hide always turns it on, .minimap show off)."],
	fzfGlow = L["The glow round the prompt while fuzzy finding (Tab+`)."],
	fzfColor = L["The fuzzy finding glow's colour."],
	waypoints = L["Where Enter's waypoints go: TomTom's arrow, the map pin, or both."],
}
-- the words that find each besides its name (English, as every language's search takes it too)
local SET_WORDS = {
	promptText = "prompt character symbol sign",
	prompt = "prompt colour color typed", accent = "selection selected highlight cursor colour color",
	match = "match matched highlight letters colour color", text = "text names colour color",
	dim = "details dim colour color", bg = "background colour color", promptBg = "prompt background colour color",
	border = "border edge colour color", bgAlpha = "opacity transparency transparent alpha see through",
	frame = "frame border style classic flat", font = "font typeface letters",
	fontSize = "font size text size bigger smaller larger", width = "width wider narrower size",
	rows = "rows results lines how many max", scale = "scale size bigger smaller zoom",
	hints = "key hints footer keys help", syntax = "colour color syntax highlight typing",
	suggest = "suggestions suggest examples try empty prompt", slashKey = "slash key open chat",
	keepSession = "session sessions restore preserve keep tabs search login relog remember last",
	animations = "animation animations motion effects open close", cursor = "cursor caret",
	blinkRate = "blink speed cursor", zenDim = "zen dimming dim dark screen",
	autoScan = "professions index login scan", mailWarn = "mail expire expiring warning login",
	thankBuffs = "thank thanks buff buffs buffed emote auto automatic social",
	minimapHide = "minimap buttons icons hide hidden clutter declutter login always startup",
	fzfGlow = "fuzzy glow fzf", fzfColor = "fuzzy glow fzf colour color", waypoints = "waypoints waypoint tomtom map pin arrow",
}
O.SET_NAME, O.SET_DESC, O.SET_WORDS = SET_NAME, SET_DESC, SET_WORDS -- (tests: every setting has a description and words)

local function IsDefault(key)
	local d = T.DefaultOf(key)
	local v = T.Get()[key]
	return v == d or (v == false and d == nil) or (v == nil and d == false)
end

--- A setting's value as its row and tooltip say it: on in green, off in red, a colour in itself, a choice by name.
local function ValueText(key, v)
	local f = T.FIELDS[key]
	if f.kind == "bool" then return v and ("|cff40ff40" .. L["on"] .. "|r") or ("|cffff6060" .. L["off"] .. "|r") end
	if f.kind == "color" then
		if not v then return L["the theme's selection colour"] end
		return "|cff" .. v .. v .. "|r"
	end
	if f.kind == "text" then return tostring(v) end
	return T.ValueLabel(key, v)
end

local function Redraw()
	local U = ns.UI
	if U and U.IsShown and U:IsShown() and U.Render then pcall(U.Render, U) end
end

-- Enter: an on/off one turned on or off; any other, its values listed to pick (or type one)
local function SettingEnter(e)
	local key = e.setKey
	if T.FIELDS[key].kind == "bool" then
		local ok, v = T.Set(key, T.Get()[key] and "off" or "on")
		if ok then ns:Print(L["%s: %s"]:format(e.name, v and L["on"] or L["off"])) end
		Redraw()
		return
	end
	local line = ".set " .. key .. " "
	ns.UI:SetQuery(line, #line)
end
-- Shift+Enter: the default back
local function SettingReset(e)
	local key = e.setKey
	-- (at its default already: said, nothing changed; Shift+Enter there fell back to Enter's step, which flipped an on/off
	-- one: 1.1.17, review. The footer and the menu offer no reset there)
	if IsDefault(key) then
		ns:Print(L["%s: already the default (%s)"]:format(e.name, ValueText(key, T.Get()[key])))
		return
	end
	local ok, v = T.Set(key, T.RawOf(key, T.DefaultOf(key)))
	if ok then ns:Print(L["%s: back to %s"]:format(e.name, ValueText(key, v))) end
	Redraw()
end

local function SettingTooltip(e, t)
	local key = e.setKey
	local v = T.Get()[key]
	t:SetText(e.name, 1, 0.82, 0)
	if SET_DESC[key] then t:AddLine(SET_DESC[key], 1, 1, 1, true) end
	t:AddDoubleLine(L["Now"], ValueText(key, v), 1, 1, 1, 1, 1, 1)
	if not IsDefault(key) then t:AddDoubleLine(L["Default"], ValueText(key, T.DefaultOf(key)), 0.8, 0.8, 0.8, 0.8, 0.8, 0.8) end
	t:AddLine(".set " .. key .. " " .. T.RawOf(key, v), 0.6, 0.6, 0.6, true)
	-- (Shift+Enter only once it has been changed: as the footer and the row menu offer it; 1.1.16, review)
	local bool, changed = T.FIELDS[key].kind == "bool", not IsDefault(key)
	ns.KeyHints(t, (bool and (changed and L["Enter: turn it on or off    Shift+Enter: reset to default"] or L["Enter: turn it on or off"]))
		or (changed and L["Enter: pick a value    Shift+Enter: reset to default"] or L["Enter: pick a value"]), 0.6, 0.6, 0.6, true)
end

local SETTING = { icon = "Interface\\Icons\\INV_Misc_Gear_08", activate = SettingEnter, secondary = SettingReset, staysOpen = true,
	tooltip = SettingTooltip }
local SETTING_LAZY = {
	-- (read when drawn: a change shows at once)
	detail = function(e)
		local key = e.setKey
		local v = T.Get()[key]
		return ns.Detail(ValueText(key, v), not IsDefault(key) and (L["default %s"]):format(ValueText(key, T.DefaultOf(key))) or nil)
	end,
}
local settingMeta

--- Enter's and Shift+Enter's verbs on a setting's row (Simple.lua's footer and the row menu).
function O.SettingVerbs(e)
	local key = e.setKey
	local enter = T.FIELDS[key].kind == "bool" and (T.Get()[key] and L["turn off"] or L["turn on"]) or L["pick a value"]
	return enter, not IsDefault(key) and L["reset to default"] or nil -- (at its default: nothing to put back, none offered)
end

--- The settings shown: every one, but those that do nothing here (the profession indexing WoW Forever doesn't allow,
--- waypoints with no TomTom).
local function SettingShown(key)
	if key == "autoScan" then return ns.db and ns.db.noDirectOpen == false end
	if key == "waypoints" then return ns.Maps and ns.Maps.TomTom and ns.Maps.TomTom() ~= nil end
	return true
end

local function SettingRows(p, out)
	settingMeta = settingMeta or ns:CompactMeta(p, SETTING, SETTING_LAZY)
	for _, key in ipairs(T.ORDER) do
		local f = T.FIELDS[key]
		if f and SettingShown(key) then
			local name = SET_NAME[key] or f.label
			out[#out + 1] = setmetatable({ _compact = true, key = "set:" .. key, setKey = key, name = name,
				text = table.concat({ ns.Lower(name), key:lower(), SET_WORDS[key] or "", "terminal setting settings option options set config" }, " ") },
				settingMeta)
		end
	end
end

ns:RegisterProvider("terminal", {
	label = "Terminal",
	color = "ffd1ffb2", -- (not the slash commands' green)
	aliases = { "terminal", "theme", "themes" },
	collect = function(p)
		local out = {
			{
				key = "options",
				name = L["Terminal Options"],
				icon = "Interface\\Icons\\INV_Misc_Gear_01",
				text = "terminal settings setting preferences theme colours colors font layout customize prompt options",
				secure = OPTIONS_SPEC, isOpen = ns.Never,
				activate = function() O.Open() end,
			},
		}
		SettingRows(p or ns.providers.terminal, out)
		for _, id in ipairs(T.PRESET_ORDER) do
			out[#out + 1] = {
				key = "theme:" .. id,
				name = L["Theme: %s"]:format(T.PRESETS[id].label),
				icon = "Interface\\Icons\\INV_Misc_Gem_Variety_01",
				text = "theme colours colors look skin",
				presetId = id,
				activate = ApplyPresetRow,
			}
		end
		return ns.RankInOrder(out, 0.05) -- (among equal matches: the options, the settings in .set's order, the themes; a nudge only)
	end,
})
