local ns = select(2, ...)
local L = ns.L
local Fuzzy = ns.Fuzzy
local Theme = ns.Theme

local UI = {}
ns.UI = UI

local FOOTER_H = 26 -- one line: the result count on the left, key hints on the right
UI.FOOTER_H = FOOTER_H
local ONCE_LABEL = L["Advanced"] -- (Alt+`: this run is Advanced, Simple again once it closes)
UI.ONCE_LABEL = ONCE_LABEL
local function EasyOn() return ns.Easy ~= nil and ns.Easy.On() end
UI.EasyOn = EasyOn
local MAX_ROWS = 20
UI.MAX_ROWS = MAX_ROWS
local SLICE_MS = 6 -- a search's share of one frame; a longer one goes on in the next frames
local SLICE_CHECK = 64 -- rows scored between looks at the clock
UI.SLICE_CHECK = SLICE_CHECK
UI.SLICE_MS = SLICE_MS

-- layout, recomputed from the theme (only ApplyTheme writes it; read through LY when needed, never copied at load)
UI.layout = { ROWS = 10, ROW_H = 26, HEADER_H = 50, LINE_H = 19, DETAIL_W = 192, NAV_SLOT = 22, DIST_W = 52 }
local LY = UI.layout

local TAB_LATE = 1.0 -- (opened by the toggle key this long ago, nothing typed since: Tab let go = it was Tab+`)
UI.TAB_LATE = TAB_LATE
local BUSY_DOTS = 8 -- the loading spinner's dots (BuildPromptParts makes them, SpinBusy turns them)
UI.BUSY_DOTS = BUSY_DOTS

local frame, edit, status, hints, promptFS, caret, measure, divider, promptBg, ghost, selBar, selEdge, footLine, selText, caretFrame, caretChar, hit, busy, syntax
local rows = {}
UI.rows = rows
local motion = CreateFrame("Frame") -- drives every animation (Motion.lua)
-- motion timings come from the animation style (Theme.ANIMATIONS)
local function Style() return Theme.Animation() or Theme.ANIMATIONS.smooth end
motion:Hide()
UI.motion = motion
-- something starts moving: the loop runs every frame again (resting, it only blinks the cursor)
local function Wake()
	UI.blinkOnly = false
	motion:Show()
end
UI.Style, UI.Wake = Style, Wake
UI.results = {}
function UI.Results() return UI.results end
UI.sel, UI.offset = 1, 0
function UI.Selected() return UI.sel end -- (tests)
UI.args = nil
UI.keys = false   -- true while the terminal reads keystrokes itself (Keys.lua)
UI.noChar = false -- set if this client never sends typed characters to frames
UI.cursor = 0     -- byte position of the caret in the query

--- The last search forgotten: nothing to narrow from, no completion kept for its rows. `looks`: the footer's key
--- hints are measured and the prompt's colours drawn again too (another mode).
local function Forget(self, looks)
	self.lastScan, self.lastExtra = nil, nil
	self:ForgetCompletion()
	if looks then self.hintsRoom, self.syntaxKey = nil, nil end
end
UI.Forget = Forget

local function IsCont(b) return b and b >= 0x80 and b < 0xC0 end

local function PrevPos(s, c) -- caret position one UTF-8 character to the left of c
	if c <= 0 then return 0 end
	local i = c
	while i > 1 and IsCont(s:byte(i)) do i = i - 1 end
	return i - 1
end

local function NextPos(s, c) -- one character to the right
	if c >= #s then return #s end
	local i = c + 1
	while i < #s and IsCont(s:byte(i + 1)) do i = i + 1 end
	return i
end
UI.PrevPos, UI.NextPos = PrevPos, NextPos

function UI:Animated() return Theme.Animation() ~= nil end

----------------------------------------------------------------------
-- Frame construction
----------------------------------------------------------------------

--- Let go of the keyboard (the next key already reaches the game) and put the drawn prompt's cursor away.
local function LetGo()
	UI.keys = false
	UI.StopRepeat()
	frame:EnableKeyboard(false)
	if caret then caret:Hide(); caretChar:Hide() end
	if hit then hit:Hide() end
	UI.dragging = false
end

-- (a block: Build's parts are its own)
local Build
do
	--- The terminal's frame: dragged by its body, keys read while the prompt is drawn, closed with Esc.
	local function BuildFrame()
		frame = CreateFrame("Frame", "TerminalFrame", UIParent, "BackdropTemplate")
		UI.frame = frame
		-- (hidden before its scripts are set: this first hide isn't a close. Its OnHide ended Alt+`'s one run, so the
		-- first Alt+` after a /reload opened in Simple mode)
		frame:Hide()
		frame:SetFrameStrata("DIALOG")
		frame:SetClampedToScreen(true)
		frame:SetBackdrop({
			bgFile = "Interface\\Buttons\\WHITE8X8",
			edgeFile = "Interface\\Buttons\\WHITE8X8",
			edgeSize = 1,
		})
		-- (1.6.14) the classic frame's depth: the game's stone grain tiled over the colour, faint, a shade toward the bottom
		-- (ApplyFrameStyle: shown with the classic frame only)
		local grain = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
		grain:SetTexture(UI.GRAIN_TEXTURE, "REPEAT", "REPEAT")
		if grain.SetHorizTile then grain:SetHorizTile(true); grain:SetVertTile(true) end
		grain:Hide()
		UI.grain = grain
		local shade = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
		shade:SetColorTexture(1, 1, 1, 1)
		shade:Hide()
		UI.shade = shade
		frame:SetMovable(true)
		if frame.SetClipsChildren then frame:SetClipsChildren(true) end -- rows are cut off as it shrinks
		frame:EnableMouse(true)
		frame:EnableMouseWheel(true)
		frame:EnableKeyboard(false)
		frame:RegisterForDrag("LeftButton")
		-- (dragged by Terminal itself: it snaps to a grid, lines show the screen's middles; UI:DragStart below)
		frame:SetScript("OnDragStart", function(self) UI:DragStart(self) end)
		frame:SetScript("OnDragStop", function(self) UI:DragStop(self) end)
		frame:SetScript("OnMouseWheel", function(_, delta) UI:Scroll(delta) end)
		frame:SetScript("OnHide", function(self)
			if UI.drag then UI:DragStop(self) end -- (closed while dragged: the lines go, the place it had is kept)
			-- (closed by the game, not by UI:Hide, which kept it already, before Alt+`'s or Tab+`'s run ended)
			if not UI.searchKept then UI:KeepLastSearch() end
			UI.searchKept = nil
			-- (the tab shown kept as it is: closed by the game, not by UI:Hide, which kept it before its run's mode ended)
			if not UI.tabKept and ns.Tabs then ns.Tabs.SaveCurrent() end
			UI.tabKept = nil
			UI.histSearch = nil -- (Ctrl+R ends with it, closed by the game too)
			UI.blurred = nil -- (out of focus ends with it: Keys.lua's UI:Blur)
			UI:UnwrapStatus() -- (a wrapped footer one line again, once it's gone from sight: 1.2.9 review)
			UI:EndAdvancedOnce()
			UI:EndFuzzy()
			if ns.Bar then ns.Bar.Reset() end -- (closed by the game: the bar's picks and its menu go too, as UI:Hide does)
			-- (a line's "| group by", ">> party": read again from the line when it's searched; kept, a search made
			-- while closed, UI:Search from a tab kept up to date or another addon, summed its rows up)
			UI.aggregate, UI.sendTo, UI.typedGroup, UI.barGroupIgnored, UI.ungrouped = nil, nil, nil, nil, nil
			UI.openedByToggle, UI.tabHeld = nil, nil
			if ns.Tour then ns.Tour.Stop() end -- (hidden by the game, Esc's game menu: the tour and its card go too)
			if ns.Pipes and ns.Pipes.ClearSteps then ns.Pipes.ClearSteps() end -- (a chain's rows: not kept while closed)
			UI:MotionReset()
			UI:HideTooltip()
			UI:Disarm()
			LetGo()
			if ns.Zen then ns.Zen.Closed() end -- (.zen: the interface comes back, unless one of Terminal's apps took its place)
			UI.dock = nil -- (docked for that run only: the next opens where it rests, UI.FitDock)
			-- closed by the game (a window it opened, Esc): the click catcher and the row menu go too, a frame later (a
			-- click on either may be what's closing it, and its PostClick still needs its entry to finish)
			C_Timer.After(0, function()
				if not UI:IsShown() then
					UI:HideCatcher()
					UI:HideRowMenu()
				end
			end)
			-- (hidden with the interface, UIParent hidden by a cinematic: the frame still says it's shown, but the
			-- keyboard went above; closed for real, or it came back drawn without taking keys)
			if self:IsShown() then self:Hide() end
		end)
		frame:SetScript("OnKeyDown", function(self, key)
			if UI.keys then return UI.KeysDown(self, key) end
			if UI.legacyArm then return UI.LegacyDown(self, key) end
			if not InCombatLockdown() then self:SetPropagateKeyboardInput(true) end
		end)
		frame:SetScript("OnChar", function(_, text) UI:OnChar(text) end)
		frame:SetScript("OnKeyUp", function(_, key)
			if UI._repeat.key == key then UI.StopRepeat() end
			if key == "LEFT" then UI.backHeld = nil end
			if key == "TAB" then UI:TabReleased() end
		end)

		local pt = ns.db.point
		if pt then
			frame:SetPoint(pt[1], UIParent, pt[2], pt[3], pt[4])
		else
			frame:SetPoint("TOP", UIParent, "TOP", 0, -140)
		end
		tinsert(UISpecialFrames, "TerminalFrame")
	end

	--- The query's text changed (typed, pasted or set): searched again, the caret placed (`self`: the edit box).
	local function EditTextChanged(self)
		-- the key that opened the terminal (` or ~) must not end up typed into the box
		local t = self:GetText()
		local stripped = t:find("^[`~]") and t:gsub("^[`~]+", "") or t
		-- (or the key the terminal's bound to alone, ^ on a German keyboard: 0.65.1)
		for _, k in ipairs(ns.ToggleBindings()) do
			if k ~= "`" and ns.PlainSymbolKey(k) then
				while stripped:sub(1, #k) == k do stripped = stripped:sub(#k + 1) end
			end
		end
		if stripped ~= t then
			UI.cursor = math.max(0, (UI.cursor or 0) - (#t - #stripped))
			self:SetText(stripped)
			return
		end
		if not UI._histSet and t ~= UI.histText then UI.histIdx = nil end
		if not UI.keys and UI.NoteBoxText then UI:NoteBoxText(t) end -- (a paste, typing in combat: undone by Ctrl+Z; 0.66.x review)
		if UI.hit and UI.hit.tip and UI.ExplainTipAgain then UI.ExplainTipAgain() end
		if not UI.keys then
			local cp = self:GetCursorPosition()
			if type(cp) == "number" then UI.cursor = cp end
			-- typed or pasted into the real text box (Ctrl+V hands over to it: the clipboard is only
			-- there): back to Terminal's own prompt next frame, coloured, Enter opening in one press
			-- (only text changes: Ctrl+C or a selection to copy keeps the real box)
			if not UI.backToKeys and UI:IsShown() and not InCombatLockdown() and not UI.noChar then
				UI.backToKeys = true
				C_Timer.After(0, function()
					UI.backToKeys = nil
					if UI:IsShown() and not UI.keys and not InCombatLockdown() then
						local p = edit:GetCursorPosition()
						if type(p) == "number" then UI.cursor = p end
						UI:EnterKeys()
					end
				end)
			end
		end
		UI.cursor = math.min(UI.cursor or #t, #t)
		-- the game can report a change without one (the box resized, say): searching again
		-- then restarted a search spread over frames forever, and reset the scroll each time
		if t ~= UI.searchedText then UI:Refresh() end
		-- (the prompt's badges go once something's typed, back when it's empty: Prompt.lua)
		if (t ~= "") ~= (UI.badgesTyped or false) then UI:PlaceBadges() end
		UI:UpdateCaret()
	end

	--- The prompt's label and the game's own text box (clipboard, combat; a click into it hands over to it).
	local function BuildEdit()
		promptFS = frame:CreateFontString(nil, "OVERLAY")
		promptFS:SetFontObject(Theme.fonts.input)
		UI.promptFS = promptFS

		edit = CreateFrame("EditBox", nil, frame)
		edit:SetFontObject(Theme.fonts.input)
		edit:SetAutoFocus(false)
		edit:SetAltArrowKeyMode(false)
		edit:SetMaxLetters(256)
		UI.edit = edit
		edit:SetScript("OnTextChanged", EditTextChanged)
		edit:SetScript("OnEditFocusGained", function()
			-- clicked into the box: plain text editing (clipboard, selection) until reopened
			if UI.keys then
				UI.keys = false
				UI.anchor = nil
				frame:EnableKeyboard(false)
				UI:UpdateCaret()
			end
		end)
		-- (.tour's keys here too: clicked into the box, or in combat, Enter went to the row)
		edit:SetScript("OnEnterPressed", function()
			if ns.Tour and ns.Tour.Key("ENTER", IsShiftKeyDown()) then return end
			UI:Activate(nil, { keepOpen = IsControlKeyDown(), secondary = IsShiftKeyDown() })
		end)
		edit:SetScript("OnEscapePressed", function()
			if ns.Tour and ns.Tour.Key("ESCAPE") then return end
			UI:Dismiss()
		end)
		edit:SetScript("OnArrowPressed", function(_, key)
			if key == "UP" then UI:Up() elseif key == "DOWN" then UI:Down() end
		end)
		-- (Tab here does what it does in the drawn prompt: Simple mode's categories, Advanced's pick lists, completion)
		edit:SetScript("OnTabPressed", function()
			if IsControlKeyDown() and ns.Tabs and ns.Tabs.On() then return end -- (Ctrl+Tab: the next tab, OnKeyDown's)
			UI.TabKey(IsShiftKeyDown())
		end)
		edit:SetScript("OnKeyUp", function(_, key)
			if key == "TAB" then UI.tabHeld = nil end
			if key == "LEFT" then UI.backHeld = nil end
		end)
		edit:SetScript("OnKeyDown", function(_, key)
			-- the reminder after Ctrl+V / Ctrl+C goes with the next key (the paste or copy itself)
			if UI.clipHint and key ~= "LCTRL" and key ~= "RCTRL" then
				UI.clipHint = nil
				C_Timer.After(0, function() UI:SetStatus(); UI:UpdateGhost() end)
			end
			if key == "TAB" then UI.tabHeld = GetTime() end
			-- (typing ends the tour; Enter and Esc are OnEnterPressed's and OnEscapePressed's)
			-- (not Shift+Left: the box moves its own caret with it, so the tour's back step is the drawn prompt's)
			if ns.Tour and key ~= "ENTER" and key ~= "ESCAPE" and key ~= "NUMPADENTER" and key ~= "LEFT" then
				ns.Tour.Key(key, IsShiftKeyDown())
			end
			-- Shift+Left goes back here too, as the footer says (combat, the clipboard: the player, "the footer would
			-- say shift+left: back but nothing would happen"). A frame later: the box moves its own caret with the key
			-- first, then the search a step left replaces its text. Its held repeats go nowhere, as the drawn prompt's.
			if key == "LEFT" and IsShiftKeyDown() and not IsControlKeyDown() and UI:CanGoBack() then
				if not (UI.backHeld and GetTime() - UI.backHeld < UI.BACK_HOLD) then
					UI.backHeld = GetTime()
					C_Timer.After(0, function() if UI:IsShown() then UI:GoBack() end end)
				end
				return
			end
			if ns.IsTickKey(key) then
				UI.TickKey(key) -- (bindings don't fire while the box has focus, so the toggle key closes it here)
			elseif IsControlKeyDown() and not IsAltKeyDown() and ns.Tabs and ns.Tabs.Key(key, IsShiftKeyDown()) then
				return -- (tabs: Tabs.lua)
			else
				UI.ListKey(key, IsControlKeyDown() and not IsAltKeyDown()) -- (Ctrl with Alt: AltGr, typing)
			end
		end)
	end

	--- The text measurer, the cursor's frame above the text box, the click area over the prompt. Gives the box's
	--- frame level (the spinner goes above it).
	local function BuildCaretParts()
		measure = frame:CreateFontString(nil, "OVERLAY")
		measure:SetFontObject(Theme.fonts.input)
		measure:SetAlpha(0)
		UI.measure = measure

		-- the cursor lives in a frame above the text box, so a box cursor can cover the letter under it
		-- (which is then drawn again on top, in a colour that reads on the box)
		caretFrame = CreateFrame("Frame", nil, frame)
		caretFrame:SetAllPoints(edit)
		local lvl = edit:GetFrameLevel()
		caretFrame:SetFrameLevel((type(lvl) == "number" and lvl or 1) + 2)
		-- clicks and drags on the prompt move Terminal's own cursor (the real text box stays for Ctrl+C/V)
		hit = CreateFrame("Frame", nil, frame)
		hit:SetAllPoints(edit)
		hit:SetFrameLevel((type(lvl) == "number" and lvl or 1) + 1)
		hit:EnableMouse(true)
		hit:Hide()
		hit:SetScript("OnMouseDown", function(_, button) if button == nil or button == "LeftButton" then UI:PressPrompt() end end)
		hit:SetScript("OnMouseUp", function() UI:ReleasePrompt() end)
		-- (the pointer on a line of Advanced syntax: it said in plain words)
		local function ExplainTip(self)
			local text = edit and edit:GetText() or ""
			local E = ns.Easy
			if not (E and E.Explain and UI.LooksAdvanced and UI.LooksAdvanced(text)) then return end
			local said = E.Explain(text)
			local t = said and UI.BusyTip and UI.BusyTip()
			if not t then return end
			t:SetOwner(self, "ANCHOR_BOTTOMLEFT")
			t:SetText(L["In plain words"], 1, 1, 1)
			t:AddLine(said, 0.8, 0.8, 0.8, true)
			self.tip = t
			t:Show()
		end
		hit:SetScript("OnEnter", ExplainTip)
		-- (the line changed with the pointer still on it: said again, or gone when it isn't Advanced now; review)
		UI.ExplainTipAgain = function()
			local t = hit.tip
			if not t then return end
			hit.tip = nil
			t:Hide()
			ExplainTip(hit)
		end
		hit:SetScript("OnLeave", function(self)
			local t = self.tip
			self.tip = nil
			if t then t:Hide() end
		end)
		UI.hit = hit
		return lvl
	end

	--- The spinner at the end of the prompt.
	local function BuildBusy(lvl)
		-- a ring of dots at the end of the prompt while something is still loading; mouse-over says what
		busy = CreateFrame("Frame", nil, frame)
		busy:SetSize(22, 22)
		busy:SetFrameLevel((type(lvl) == "number" and lvl or 1) + 3)
		busy:EnableMouse(true)
		busy:Hide()
		busy.dots = {}
		for i = 1, BUSY_DOTS do
			local d = busy:CreateTexture(nil, "OVERLAY")
			local a = (i - 1) / BUSY_DOTS * 2 * math.pi
			d:SetSize(4, 4)
			d:SetPoint("CENTER", busy, "CENTER", math.cos(a) * 7, math.sin(a) * 7)
			busy.dots[i] = d
		end
		-- what's still loading, on mouse-over: the game's tooltip, but while .zen fades the interface (GameTooltip with
		-- it: nothing showed) a tooltip of Terminal's own, which .zen keeps up (Z.OWN)
		local tip
		local function Tip()
			if not (ns.Zen and ns.Zen.active) then return GameTooltip end
			if not tip then
				tip = CreateFrame("GameTooltip", "TerminalBusyTip", UIParent, "GameTooltipTemplate")
				tip:SetFrameStrata("TOOLTIP")
				if ns.Zen then ns.Zen.Made(tip) end -- (made while .zen has the interface faded: kept up)
			end
			return tip
		end
		UI.BusyTip = Tip -- (the prompt's "in plain words" too)
		busy:SetScript("OnUpdate", function(self, elapsed)
			UI:SpinBusy(elapsed) -- (it draws the game's tooltip again when what's loading changed)
			-- (Terminal's own, the pointer resting on it: drawn again too, UpdateBusy's new lines)
			if tip and self.tip == tip and tip:IsShown() and self.tipLines ~= self.lines then self:GetScript("OnEnter")(self) end
		end)
		busy:SetScript("OnEnter", function(self)
			local t = Tip()
			if not t then return end
			t:SetOwner(self, "ANCHOR_BOTTOMLEFT")
			t:SetText(L["Still loading"], 1, 1, 1)
			for _, l in ipairs(self.lines or {}) do t:AddLine(l, 0.8, 0.8, 0.8, true) end
			self.tip, self.tipLines = t, self.lines -- (on the spinner: nothing is written on the game's tooltip)
			t:Show()
		end)
		busy:SetScript("OnLeave", function(self)
			local t = self.tip
			self.tip = nil
			if t then t:Hide() end
		end)
		UI.busy = busy
	end

	--- The cursor and its letter, the coloured copy of the text, the selection, the faint suggestion.
	local function BuildPromptText()
		caret = caretFrame:CreateTexture(nil, "ARTWORK")
		caret:SetWidth(2)
		caret:Hide()
		caretChar = caretFrame:CreateFontString(nil, "OVERLAY")
		caretChar:SetFontObject(Theme.fonts.input)
		caretChar:SetJustifyH("LEFT")
		caretChar:SetWordWrap(false)
		caretChar:Hide()
		UI.caret = caret
		UI.caretChar = caretChar
		-- what's typed, coloured by what it is (UI:Highlighted), over the text box's own text (made
		-- invisible while this shows). It lives in the click frame, which shows only while the prompt is
		-- drawn by Terminal: above the box's text and the selection band, below the cursor.
		syntax = hit:CreateFontString(nil, "ARTWORK")
		syntax:SetFontObject(Theme.fonts.input)
		syntax:SetJustifyH("LEFT")
		syntax:SetWordWrap(false)
		syntax:SetPoint("LEFT", edit, "LEFT", 0, 0)
		syntax:Hide()
		UI.syntax = syntax
		-- the selected part of the query, behind the (child frame's) text
		selText = frame:CreateTexture(nil, "BORDER", nil, 1)
		selText:Hide()
		UI.selText = selText

		-- the rest of the suggested completion, faint, right after what's typed (Tab takes it)
		ghost = frame:CreateFontString(nil, "OVERLAY")
		ghost:SetFontObject(Theme.fonts.input)
		ghost:SetJustifyH("LEFT")
		ghost:SetWordWrap(false)
		ghost:Hide()
		UI.ghost = ghost
	end

	--- The selection band, the divider, the prompt's background.
	local function BuildListParts()
		-- the selected row: a soft band with a bright edge that glides between rows
		selBar = frame:CreateTexture(nil, "BORDER", nil, 2)
		selEdge = frame:CreateTexture(nil, "ARTWORK")
		selEdge:SetWidth(2)
		selBar:Hide(); selEdge:Hide()
		UI.selBar = selBar
		UI.selEdge = selEdge

		divider = frame:CreateTexture(nil, "ARTWORK")
		divider:SetHeight(1)
		UI.divider = divider
		-- the prompt's own background, behind the query box (Theme promptBg)
		promptBg = frame:CreateTexture(nil, "BORDER")
		UI.promptBg = promptBg
	end

	--- What Terminal draws over and around the prompt: the cursor, the click area, the spinner, the coloured
	--- copy of the text, the selection, the faint suggestion, the selection band, the divider, the prompt's background.
	local function BuildPromptParts()
		local lvl = BuildCaretParts()
		BuildBusy(lvl)
		BuildPromptText()
		BuildListParts()
	end

	--- The result rows.
	local function BuildRows()
		for i = 1, MAX_ROWS do
			local b = CreateFrame("Button", nil, frame)
			b.icon = b:CreateTexture(nil, "ARTWORK")
			b.icon:SetPoint("LEFT", 6, 0)
			-- (1.6.10: a thin frame round a game icon, in its item's quality colour: List.lua's SetIcon)
			b.iconBorder = b:CreateTexture(nil, "BACKGROUND")
			b.iconBorder:SetPoint("TOPLEFT", b.icon, "TOPLEFT", -1, 1)
			b.iconBorder:SetPoint("BOTTOMRIGHT", b.icon, "BOTTOMRIGHT", 1, -1)
			b.iconBorder:Hide()
			b.kind = b:CreateFontString(nil, "OVERLAY")
			b.kind:SetFontObject(Theme.fonts.small)
			b.kind:SetPoint("RIGHT", -8, 0)
			b.kind:SetWidth(UI.KIND_W)
			b.kind:SetJustifyH("RIGHT")
			b.kind:SetWordWrap(false) -- (1.6.16: "Recipe to Learn" wrapped onto two lines in its 80)
			-- (1.6.12: the kind's own colour, as a dot before its name: List.lua's SetKind)
			b.kindDot = b:CreateTexture(nil, "OVERLAY")
			b.kindDot:SetTexture(UI.KIND_DOT)
			b.kindDot:SetSize(UI.KIND_DOT_SIZE, UI.KIND_DOT_SIZE)
			b.kindDot:Hide()
			b.detail = b:CreateFontString(nil, "OVERLAY")
			b.detail:SetFontObject(Theme.fonts.small)
			b.detail:SetPoint("RIGHT", b.kind, "LEFT", -8, 0)
			b.detail:SetJustifyH("RIGHT")
			b.detail:SetWordWrap(false)
			-- a row that says how far ("133 yd  Teaches it"): the distance in a column of its own at the detail's left,
			-- after a slot for the selected row's arrow (List.lua FillRow, NavTick: every row's lines up)
			b.dist = b:CreateFontString(nil, "OVERLAY")
			b.dist:SetFontObject(Theme.fonts.small)
			b.dist:SetJustifyH("LEFT")
			b.dist:SetWordWrap(false)
			b.dist:Hide()
			b.label = b:CreateFontString(nil, "OVERLAY")
			b.label:SetFontObject(Theme.fonts.row)
			b.label:SetPoint("LEFT", b.icon, "RIGHT", 8, 0)
			b.label:SetPoint("RIGHT", b.detail, "LEFT", -8, 0)
			b.label:SetJustifyH("LEFT")
			b.label:SetWordWrap(false)
			if b.RegisterForClicks then b:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
			b:SetScript("OnClick", function(_, button)
				if UI.closing then return end -- fading out: already done
				UI.sel = UI.offset + i
				if button == "RightButton" then return UI:ShowRowMenu(UI.sel) end
				UI:Activate(UI.sel, { keepOpen = IsControlKeyDown(), secondary = IsShiftKeyDown() })
			end)
			b:SetScript("OnEnter", function()
				if UI.closing then return end
				-- (only a pointer that moves onto a row picks it: the list drawn under a resting one doesn't, or Enter
				-- took the row under it, not the first: CurseForge report, 1.10.13. List.lua's UI.PointerStill)
				if UI.results[UI.offset + i] and UI.sel ~= UI.offset + i then
					if UI.PointerStill() then UI.WatchPointer() else UI.PointAt(i) end
				end
				UI:PlaceCatcher(i)
			end)
			b:Hide()
			rows[i] = b
		end
	end

	--- The footer: a faint rule, the result count on the left, key hints on the right, both centred on one line.
	local function BuildFooter()
		footLine = frame:CreateTexture(nil, "ARTWORK")
		footLine:SetHeight(1)
		UI.footLine = footLine
		status = frame:CreateFontString(nil, "OVERLAY")
		status:SetFontObject(Theme.fonts.small)
		status:SetJustifyH("LEFT")
		status:SetWordWrap(false)
		UI.status = status
		hints = frame:CreateFontString(nil, "OVERLAY")
		hints:SetFontObject(Theme.fonts.small)
		hints:SetJustifyH("RIGHT")
		hints:SetWordWrap(false)
		UI.hints = hints
		-- (an extra line under them, only while it has something to say: an addon to install, List.lua's SetStatus)
		local extra = frame:CreateFontString(nil, "OVERLAY")
		extra:SetFontObject(Theme.fonts.small)
		extra:SetJustifyH("LEFT")
		extra:SetWordWrap(false)
		extra:Hide()
		UI.footExtra = extra
	end

	Build = function()
		if frame then return end
		BuildFrame()
		BuildEdit()
		BuildPromptParts()
		BuildRows()
		BuildFooter()
		UI:ApplyTheme()
	end
end

----------------------------------------------------------------------
-- Theme
----------------------------------------------------------------------

----------------------------------------------------------------------
-- Docked (1.12.2): the terminal inside another window's page, OneForAll's plugin page (Providers/Integrations/
-- OneForAll/Page.lua). UI.dock is that page's frame for one run: set before UI:Open, gone when the terminal closes
-- (its OnHide). While docked the frame is the page's child (raised and hidden with its window), as wide as the page
-- less its margins, its rows as many as fit; it isn't dragged and .zen leaves the interface as it is.
----------------------------------------------------------------------

UI.DOCK_PAD = 12 -- the page's margin round the terminal

local function DockScale(t)
	local s = t and t.scale
	return (type(s) == "number" and s > 0) and s or 1
end

--- The frame's width: the theme's, or docked the page's less its margins (in the frame's own scale).
function UI.FrameWidth(t)
	local d = UI.dock
	local w = d and d:GetWidth()
	if type(w) == "number" and w > 0 then return math.max(200, (w - 2 * UI.DOCK_PAD) / DockScale(t)) end
	return t.width
end

--- Docked: how many rows fit in the page (its height less the margins, the prompt, the footer and room for the tabs'
--- strip and the bar); nil when not docked.
function UI.DockRows(t)
	local d = UI.dock
	local h = d and d:GetHeight()
	if type(h) ~= "number" or h <= 0 then return nil end
	local room = (h - 2 * UI.DOCK_PAD) / DockScale(t) - LY.HEADER_H - FOOTER_H - 60
	return math.floor(room / LY.ROW_H)
end

--- The layout numbers, from the theme (every file reads them through UI.layout).
local function ApplyLayout(t)
	LY.ROWS = math.max(1, math.min(MAX_ROWS, t.rows))
	LY.ROW_H = math.max(22, t.fontSize + 12)
	LY.HEADER_H = math.max(50, t.fontSize + 36)
	LY.LINE_H = t.fontSize + 6
	local fit = UI.DockRows(t)
	if fit then LY.ROWS = math.max(1, math.min(LY.ROWS, fit)) end
	UI.linesKey = nil -- (fonts changed: the prompt's lines are measured again)
end

--- The footer's line, the result count and the key hints, placed for the font size.
local function ApplyFooterLayout(t)
	-- footer: one line (hints that don't fit are left out, see FitHints); a second under it while UI.footExtra shows
	-- (and a line more for each the count's text wraps onto, too long for one: UI:FitStatus, 1.2.6)
	local baseH = math.max(FOOTER_H, t.fontSize + 12)
	local lineH = t.fontSize + 8
	local more = (math.max(1, UI.statusLines or 1) - 1) * (t.fontSize + 2)
	local footerH, statusY = baseH + more, (baseH + more) / 2
	local extra = UI.footExtra
	if extra then
		extra:ClearAllPoints()
		extra:SetPoint("LEFT", frame, "BOTTOMLEFT", 14, lineH / 2 + 3)
		extra:SetPoint("RIGHT", frame, "BOTTOMRIGHT", -14, lineH / 2 + 3)
		if UI.footExtraOn then footerH, statusY = baseH + more + lineH, lineH + (baseH + more) / 2 - 2 end
	end
	UI.footerH = footerH
	local classicInset = t.frame == "classic" and 5 or 1
	footLine:ClearAllPoints()
	footLine:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", classicInset + 6, footerH)
	footLine:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -classicInset - 6, footerH)
	status:ClearAllPoints()
	status:SetPoint("LEFT", frame, "BOTTOMLEFT", 14, statusY)
	hints:ClearAllPoints()
	hints:SetPoint("RIGHT", frame, "BOTTOMRIGHT", -14, statusY)
end

UI.ApplyFooterLayout = function() if frame then ApplyFooterLayout(Theme.Get()) end end -- (List.lua's FitStatus)

--- The footer's extra line: shown with this text (nil: hidden), the footer one line taller while it shows.
function UI:SetFooterExtra(text)
	local extra = UI.footExtra
	if not extra then return end
	local on = text ~= nil
	if on then extra:SetText(Theme.FixColors(text)) end
	if on == (self.footExtraOn or false) then return end
	self.footExtraOn = on
	extra:SetShown(on)
	ApplyFooterLayout(Theme.Get())
	self:FitHeight()
end

--- (1.6.14) The classic frame's depth: the stone grain, faint, over the background in a lighter shade of it (the colour still rules:
--- it's faint), and a shade darkening toward the bottom. The flat frame stays flat.
UI.GRAIN_TEXTURE = "Interface\\FrameGeneral\\UI-Background-Rock" -- (one of the game's own backgrounds, tiled)
UI.GRAIN_LIGHTEN, UI.GRAIN_ALPHA, UI.SHADE_ALPHA = 1.5, 0.35, 0.3
function UI.ApplyDepth(t, classic)
	local grain, shade = UI.grain, UI.shade
	if not (grain and shade) then return end
	grain:SetShown(classic)
	shade:SetShown(classic)
	if not classic then return end
	for _, tex in ipairs({ grain, shade }) do
		tex:ClearAllPoints()
		tex:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -4)
		tex:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -4, 4)
	end
	local gr, gg, gb = Theme.RGB(Theme.Darken(t.bg, UI.GRAIN_LIGHTEN))
	local a = UI.GRAIN_ALPHA * (t.bgAlpha or 1)
	grain:SetVertexColor(gr, gg, gb, a)
	UI.grainColor = { gr, gg, gb, a } -- (tests)
	-- (bottom dark, top clear; an older client's SetGradient took other arguments: then no shade)
	local ok = CreateColor and shade.SetGradient
		and pcall(shade.SetGradient, shade, "VERTICAL", CreateColor(0, 0, 0, UI.SHADE_ALPHA * (t.bgAlpha or 1)), CreateColor(0, 0, 0, 0))
	if not ok then shade:Hide() end
end

--- The frame's border and colours, the divider, the prompt's background, the fuzzy-finding glow.
local function ApplyFrameStyle(t)
	-- the frame: the game's own tooltip border (tinted, e.g. bronze) or a thin flat line
	local classic = t.frame == "classic"
	if frame._frameStyle ~= t.frame then
		frame._frameStyle = t.frame
		frame:SetBackdrop(classic and {
			bgFile = "Interface\\Buttons\\WHITE8X8",
			edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
			edgeSize = 16,
			insets = { left = 4, right = 4, top = 4, bottom = 4 },
		} or {
			bgFile = "Interface\\Buttons\\WHITE8X8",
			edgeFile = "Interface\\Buttons\\WHITE8X8",
			edgeSize = 1,
		})
	end
	local r, g, b = Theme.RGB(t.bg)
	frame:SetBackdropColor(r, g, b, t.bgAlpha)
	UI.ApplyDepth(t, classic)
	r, g, b = Theme.RGB(t.border)
	frame:SetBackdropBorderColor(r, g, b, 1)
	divider:SetColorTexture(r, g, b, 1)
	local pr, pg, pb = Theme.RGB(t.promptBg or t.bg)
	promptBg:SetColorTexture(pr, pg, pb, t.bgAlpha)
	if UI.fzf then UI:ShowGlow(true) else UI:ColorGlow() end -- (a glow style or colour changed while it shows)
end

--- The prompt's label and the query box after it, the spinner, the typed text's colours.
local function ApplyPromptTheme(t)
	-- prompt, then the query box right after it
	local mid = -(UI.tabsH or 0) - (LY.HEADER_H - 4) / 2 -- (under the tabs' strip while it shows: Tabs.lua)
	promptFS:SetText("|cff" .. t.prompt .. t.promptText:gsub("|", "||") .. "|r")
	promptFS:ClearAllPoints()
	promptFS:SetPoint("LEFT", frame, "TOPLEFT", 14, mid)
	local pw = promptFS:GetStringWidth() or 10
	UI.editLeft, UI.editMid = 14 + pw + 8, mid
	UI:PlaceEdit()
	UI:PlaceBadges() -- (Terminal: Share's connection and any other addon's: Prompt.lua)
	edit:SetHeight(t.fontSize + 14)
	busy:ClearAllPoints()
	busy:SetPoint("RIGHT", frame, "TOPRIGHT", -12, mid)
	for _, d in ipairs(busy.dots) do d:SetColorTexture(Theme.RGB(t.accent)) end
	local tr, tg, tb = Theme.RGB(t.text)
	edit:SetTextColor(tr, tg, tb)
	UI.syntaxKey, UI.syntaxOn = nil, nil -- (colours changed: drawn again)
	UI:UpdateSyntax()
end

--- The caret, the selection in the prompt, the selection band, the faint suggestion.
local function ApplyCaretTheme(self, t)
	local ar, ag, ab = Theme.RGB(t.accent)
	caret:SetColorTexture(ar, ag, ab, 1)
	caret:SetHeight(t.fontSize + 5)
	UI.onAccent = Theme.OnColor(t.accent, t.bg)
	if UI.keys then UI:UpdateCaret() end
	selText:SetColorTexture(ar, ag, ab, 0.38)
	for _, band in ipairs(UI.selBands) do band:SetColorTexture(ar, ag, ab, 0.38) end
	selBar:SetColorTexture(ar, ag, ab, 0.16)
	selEdge:SetColorTexture(ar, ag, ab, 0.9)
	local gr, gg, gb = Theme.RGB(t.dim)
	ghost:SetTextColor(gr, gg, gb, 0.75)
	self.selY = nil -- re-place the selection band for the new layout
end

--- The rows (sizes, colours, places), the footer's colours and key hints.
local function ApplyRowsTheme(self, t)
	local tr, tg, tb = Theme.RGB(t.text)
	local dr, dg, db = Theme.RGB(t.dim)
	-- the detail's room, and in it for a row with a distance: the arrow's slot, the distance's column (as wide as the
	-- widest distance a continent has, in this font), the rest
	LY.DETAIL_W = math.floor(t.width * 0.3)
	-- (the name's and the detail's room together: the row less its icon, the kind's column and the gaps; a detail longer
	-- than DETAIL_W takes what the name doesn't need, List.lua's FitDetail; 0.62.1, the player at 800 wide)
	-- (less the kind's column and its gaps: List.lua's LayoutKinds, the column as wide as the widest kind's name)
	LY.SPAN_BASE = t.width - 12 - 6 - (LY.ROW_H - 6) - 8
	LY.NAV_SLOT = UI.NAV_SIZE + 2
	local probe, w = rows[1] and rows[1].dist, nil
	if probe then
		probe:SetText(L["%d yd"]:format(88888))
		w = probe:GetStringWidth()
		probe:SetText("")
	end
	LY.DIST_W = math.ceil((type(w) == "number" and w > 0) and w + 4 or 52)
	for i = 1, MAX_ROWS do
		local row = rows[i]
		row:SetHeight(LY.ROW_H)
		row.slide = nil
		row.icon:SetSize(LY.ROW_H - 6, LY.ROW_H - 6)
		row.detail:SetWidth(LY.DETAIL_W)
		row.detailW = LY.DETAIL_W
		row.fitName, row.fitDetail = nil, nil -- (List.lua's FitDetail measures again in the new layout)
		-- (the name, the detail and the distance beside the kind's column: List.lua's LayoutKinds, below)
		row.dist:SetWidth(LY.DIST_W)
		row.label:SetTextColor(tr, tg, tb)
		row.detail:SetTextColor(dr, dg, db)
		row.kind:SetTextColor(dr, dg, db) -- (1.6.12: kinds in the details' colour, the selected row's its own)
		row.kindKey = nil
		row.dist:SetTextColor(dr, dg, db)
		if i > LY.ROWS then row:Hide() end
	end
	UI.MeasureKinds()
	UI.LayoutKinds(LY.kindShown ~= false)
	self:LayoutHeader() -- (the divider, the prompt's background, the rows' places, the click area)
	status:SetTextColor(dr, dg, db)
	hints:SetTextColor(dr, dg, db)
	if UI.footExtra then UI.footExtra:SetTextColor(dr, dg, db) end -- (was the font's own yellow: 0.50.6)
	local lr, lg, lb = Theme.RGB(t.border)
	footLine:SetColorTexture(lr, lg, lb, 0.35)
	self.hintsRoom = nil -- fonts and colours may have changed: measure the hints again
	self:FitHints()
end

function UI:ApplyTheme()
	if not frame then return end
	local t = Theme.Get()
	Theme.ApplyFonts()

	ApplyLayout(t)
	ApplyFooterLayout(t)
	frame:SetWidth(UI.FrameWidth(t))
	self.snapNext = true -- a new layout: no growing into it
	self:FitHeight()
	frame:SetScale(t.scale)

	ApplyFrameStyle(t)
	ApplyPromptTheme(t)
	ApplyCaretTheme(self, t)
	ApplyRowsTheme(self, t)

	Fuzzy.matchColor = "|cff" .. t.match
	UI.offset = math.max(0, math.min(UI.offset, #UI.results - LY.ROWS))
	self:ForgetTooltip() -- (its colours changed too: drawn again)
	self:Render()
	self.snapNext = false
	self:UpdateCaret()
	if ns.Tabs then ns.Tabs.Draw() end -- (the tabs' strip: the new width and colours)
end

----------------------------------------------------------------------
-- Public
----------------------------------------------------------------------

--- Open (closing counts as closed: the fade-out is only for the eye).
function UI:IsShown() return frame and frame:IsShown() and not self.closing or false end

--- The search to bring back with Down on the next open (only a search: not a .command or /slash). From UI:Hide, and
--- from the frame's OnHide: a window the game opened can close the terminal first. What the prompt says, and its caret:
--- in Ctrl+R's history search, what it said before (the search is a step of its own).
function UI:PromptNow()
	local hs = self.histSearch
	if hs then return hs.saved or "", hs.cursor or #(hs.saved or "") end
	local text = edit and edit:GetText() or ""
	local cursor = self.cursor
	if not self.keys and edit and edit.GetCursorPosition then cursor = edit:GetCursorPosition() or cursor end
	return text, cursor
end

function UI:KeepLastSearch()
	local typed = self:PromptNow()
	if typed:find("%S") and self.mode == "search" and not self.fzf then
		self.lastQuery = typed
		local hs = self.histSearch
		if hs then self.lastCategory = hs.category else self.lastCategory = not self.categoryAuto and self.category or nil end
	end
end

-- Closed and opened again within UI.REOPEN_KEEP s: what was typed is back, the caret where it was. Not after something
-- was run (Enter: UI.ran), only after closing it (the key, a click elsewhere): Esc (UI:Dismiss) closes it and lets go
-- of the text too.
UI.REOPEN_KEEP = 5
function UI:Hide()
	-- (closed on "Nothing has that": what was typed is kept for .missed; DidYouMean.lua)
	if ns.DidYouMean and frame and frame:IsShown() then ns.DidYouMean.NoteClosed(UI.results) end
	self:HideRowMenu()
	if ns.Bar then ns.Bar.Reset() end -- (Simple mode's bar: what it picked lasts while the terminal is open)
	-- (what the line's "| group by" and ">> party" said: read again when it's searched next)
	self.aggregate, self.sendTo, self.typedGroup, self.barGroupIgnored, self.ungrouped = nil, nil, nil, nil, nil
	self:HideCatcher() -- (also when the game closed the terminal first: no catcher left over an empty spot)
	UI.HideNav()
	self.clipHint = nil -- (the Ctrl+V / Ctrl+C reminder doesn't outlive the terminal)
	if not frame or not frame:IsShown() or self.closing then self.histSearch = nil return end
	self:Disarm()
	self:HideTooltip()
	edit:ClearFocus()
	self:KeepLastSearch()
	self.searchKept = true -- (OnHide doesn't keep it again)
	do
		-- (the caret where it was: the drawn prompt's, else the game's text box's own; and the mode it was in: Advanced
		-- for this run (Alt+`) comes back as Advanced. Ctrl+R: what was typed before it)
		local typed, cursor = self:PromptNow()
		local ran = self.ran and GetTime() - self.ran < 2
		local E = ns.Easy
		-- (nor the tour's step, nor its Simple mode: release review)
		local touring = ns.Tour and ns.Tour.Active and ns.Tour.Active()
		self.closedText = (typed:find("%S") and not ran and not self.fzf and not touring) and { text = typed, at = GetTime(), cursor = cursor,
			temp = E and E.temp, tempSimple = E and E.tempSimple } or nil
		self.ran = nil
	end
	if ns.Tabs then ns.Tabs.SaveCurrent(); self.tabKept = true end -- (the tab shown, with its run's mode: before that ends)
	self.histSearch = nil -- (Ctrl+R ends with the terminal; what was typed before it was kept, above)
	self:EndAdvancedOnce()
	self:EndFuzzy()
	if ns.Tour then ns.Tour.Stop() end -- (closed: the tour is over)
	self.openedByToggle, self.tabHeld = nil, nil -- (closed, Tab's key-up isn't seen: it isn't trusted as held after)
	self.histIdx = nil
	Forget(self) -- (rows kept only for the next keystroke)
	-- let go of the keyboard at once, so the next key already reaches the game
	LetGo()
	if busy and busy:IsShown() then busy:Hide() end
	ghost:Hide()
	if self:Animated() then
		self:StartClose()
	else
		frame:Hide()
	end
end

--- Esc: closed, and what was typed let go (a quick reopen starts empty).
function UI:Dismiss()
	if self.histSearch and self:IsShown() then return self:EndHistorySearch() end -- (Esc in Ctrl+R: back to what was typed)
	self:Hide()
	self.closedText = nil
end

--- Gone at once, without the closing animation (something else takes its place: .atop).
function UI:HideNow()
	self:Hide()
	if frame and frame:IsShown() then
		self.phase, self.closing = nil, false
		frame:Hide()
		self:MotionReset()
	end
end

----------------------------------------------------------------------
-- Moving the terminal: dragged, it snaps to a grid and lines show the screen's middles (the one it sits on lights up);
-- Shift held: no snapping. Saved by its top-left corner (it grows downward).
----------------------------------------------------------------------
UI.GRID = 16 -- the grid's step (the terminal's own units), its lines running through the screen's middles
UI.GRID_DRAWN = 4 -- every 4th line drawn (faint): every step of the grid would be a mesh
UI.SNAP_MIDDLE = 16 -- how near the screen's middle its own middle comes to sit exactly on it

--- Where a terminal `w` wide, `h` tall dragged to (left, top) settles on a screen `sw` x `sh` (all in its units): its
--- middle on the screen's middle when near, else its left edge on the grid; its top on the grid; kept on the screen.
--- Also whether it sits on the vertical / the horizontal middle line. `free` (Shift): where it was dragged, on screen.
function UI.SnapPosition(left, top, w, h, sw, sh, free)
	local cx, cy = sw / 2, sh / 2
	if not free then
		local g = UI.GRID
		if math.abs(left + w / 2 - cx) <= UI.SNAP_MIDDLE then
			left = cx - w / 2
		else
			left = cx + math.floor((left - cx) / g + 0.5) * g
		end
		top = cy + math.floor((top - cy) / g + 0.5) * g
	end
	-- (on the screen, as SetClampedToScreen keeps it when the game moves it)
	left = math.max(0, math.min(left, sw - w))
	top = math.min(sh, math.max(top, math.min(h, sh)))
	return left, top, math.abs(left + w / 2 - cx) < 0.5, math.abs(top - cy) < 0.5
end

do
	local guides -- the lines over the screen while dragging (made on the first drag)

	-- the screen in the terminal's units (its scale is the theme's, under UIParent's)
	local function ScreenSize(f)
		local fs, us = f:GetEffectiveScale(), UIParent:GetEffectiveScale()
		local r = (type(fs) == "number" and fs > 0 and type(us) == "number") and us / fs or 1
		return (UIParent:GetWidth() or 0) * r, (UIParent:GetHeight() or 0) * r
	end

	-- line i of the guides: made once, then re-placed
	local function Line(g, i, x, y, w, h, a, r, gg, b)
		local t = g.lines[i]
		if not t then t = g:CreateTexture(nil, "OVERLAY"); g.lines[i] = t end
		t:ClearAllPoints()
		t:SetColorTexture(r, gg, b, a)
		t:SetPoint("BOTTOMLEFT", g, "BOTTOMLEFT", x, y)
		t:SetSize(w, h)
		t:Show()
		return t
	end

	-- the lines for a screen sw x sh at the terminal's scale, in the theme's accent: faint grid lines, the middles
	local function Guides(f, sw, sh)
		local accent = Theme.Get().accent
		local key = ("%d:%d:%s:%s"):format(sw, sh, tostring(f:GetScale()), tostring(accent))
		if guides and guides.key == key then return guides end
		if not guides then
			guides = CreateFrame("Frame", "TerminalDragGuides", UIParent)
			guides:SetFrameStrata("HIGH") -- (under the terminal, DIALOG)
			guides:SetFrameLevel(20) -- (over .zen's dimming, HIGH too)
			if ns.Zen and ns.Zen.Keep then ns.Zen.Keep(guides) end -- (up while .zen fades the interface: 0.46.11, the player)
			guides.lines = {}
		end
		guides:SetScale(f:GetScale() or 1) -- (its units: the terminal's)
		guides:SetAllPoints(UIParent)
		guides.key = key
		local r, gg, b = Theme.RGB(accent)
		local step, cx, cy = UI.GRID * UI.GRID_DRAWN, sw / 2, sh / 2
		local n = 0
		for x = cx % step, sw, step do if math.abs(x - cx) > 1 then n = n + 1; Line(guides, n, x, 0, 1, sh, 0.08, r, gg, b) end end
		for y = cy % step, sh, step do if math.abs(y - cy) > 1 then n = n + 1; Line(guides, n, 0, y, sw, 1, 0.08, r, gg, b) end end
		guides.midX = Line(guides, n + 1, cx - 1, 0, 2, sh, 0.35, r, gg, b) -- (the vertical middle)
		guides.midY = Line(guides, n + 2, 0, cy - 1, sw, 2, 0.35, r, gg, b) -- (the horizontal middle)
		for i = n + 3, #guides.lines do guides.lines[i]:Hide() end -- (a smaller screen's: fewer lines)
		guides:Hide()
		UI.guides = guides -- (tests)
		return guides
	end

	--- The drag goes on: where the pointer has taken it, snapped (Shift: not), the middle it sits on lit up.
	function UI:DragTick()
		local d, f = self.drag, UI.frame
		if not (d and f and GetCursorPosition) then return end
		local s = f:GetEffectiveScale()
		s = (type(s) == "number" and s > 0) and s or 1
		local px, py = GetCursorPosition()
		local sw, sh = ScreenSize(f)
		local free = IsShiftKeyDown and IsShiftKeyDown()
		local left, top, onX, onY = UI.SnapPosition(d.left + px / s - d.x, d.top + py / s - d.y, f:GetWidth() or 0,
			f:GetHeight() or 0, sw, sh, free)
		if left ~= d.l or top ~= d.t then
			d.l, d.t = left, top
			f:ClearAllPoints()
			f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
		end
		local g = d.guides
		if g then
			g.midX:SetAlpha(onX and not free and 1 or 0.35)
			g.midY:SetAlpha(onY and not free and 1 or 0.35)
		end
	end

	function UI:DragStart(f)
		if self.dock then return end -- (docked in a page: it stays there)
		local left, top = f:GetLeft(), f:GetTop()
		if type(left) ~= "number" or type(top) ~= "number" or not GetCursorPosition then
			f:StartMoving() -- (no position to work from: the game moves it, unsnapped)
			self.drag = { plain = true }
			return
		end
		local s = f:GetEffectiveScale()
		s = (type(s) == "number" and s > 0) and s or 1
		local px, py = GetCursorPosition()
		local sw, sh = ScreenSize(f)
		self.drag = { x = px / s, y = py / s, left = left, top = top, guides = Guides(f, sw, sh) }
		self.drag.guides:Show()
		self.drag.guides:SetScript("OnUpdate", function() UI:DragTick() end)
		self:DragTick()
	end

	function UI:DragStop(f)
		local d = self.drag
		if self.dock and not d then return end -- (docked: never dragged, the page's spot isn't kept as its own)
		if d and not d.plain then self:DragTick() end
		self.drag = nil
		if d and d.guides then
			d.guides:SetScript("OnUpdate", nil)
			d.guides:Hide()
		end
		if d and d.plain then f:StopMovingOrSizing() end
		-- saved by its top-left corner, so the terminal grows and shrinks downward
		if d and d.l then
			ns.db.point = { "TOPLEFT", "BOTTOMLEFT", d.l, d.t }
			return
		end
		local left, top = f:GetLeft(), f:GetTop()
		if type(left) == "number" and type(top) == "number" then
			ns.db.point = { "TOPLEFT", "BOTTOMLEFT", left, top }
		else
			local p, _, rp, x, y = f:GetPoint()
			ns.db.point = { p, rp, x, y }
		end
	end
end

--- Opens the terminal on `text` (nil: as you left it, the tab you were on with tabs). `opts`: the category to open in
--- (`category`), whether this run is foreign to the tabs (`foreign`: RestoreState's, kept by SaveState).
--- Parent, layer and size as UI.dock says (docked in a page, or back where it rests): from UI:Open, before it shows.
function UI.FitDock()
	local d = UI.dock
	if not frame then return end
	if d then
		if UI.dockedIn ~= d then frame:SetParent(d) end
		UI.dockedIn = d -- (the page it's the child of, until it rests on the screen again)
		local ok, strata = pcall(d.GetFrameStrata, d)
		frame:SetFrameStrata(ok and type(strata) == "string" and strata or "DIALOG")
		local lvl = d:GetFrameLevel()
		frame:SetFrameLevel((type(lvl) == "number" and lvl or 1) + 10)
		UI:ApplyTheme() -- (the page's width, the rows that fit: it may have been resized since)
	elseif UI.dockedIn then
		UI.dockedIn = nil
		frame:SetParent(UIParent)
		frame:SetFrameStrata("DIALOG")
		UI:ApplyTheme()
	end
end

function UI:Open(text, opts)
	Build()
	self.tabKept, self.searchKept = nil, nil
	self.histSearch = nil -- (never carried into a new run)
	-- (tabs: opened with no text of its own (nil: the key, the options' button; "" is an empty prompt asked for, Alt+`,
	-- Tab+`, the tour), the tab you were on comes back, in its mode; Tabs.lua. Opened with a text of its own (a chat
	-- link, /term words), the run is "foreign": it shows that text, and the tab stays as it was.)
	local tab = text == nil and ns.Tabs and ns.Tabs.ForOpen() or nil
	if tab then text, opts = tab.text, tab end
	if opts and opts.foreign ~= nil then self.tabForeign = opts.foreign or nil
	else self.tabForeign = (not tab and text ~= nil and ns.Tabs and ns.Tabs.Keeping()) or nil end
	-- one of Terminal's apps up (.atop, .changelog, F1's keys, the games): it goes, as the terminal goes when an app
	-- opens (Panel.Opening). Opened over one (/term, its own key, a chat link, the options' button), both took the
	-- keyboard and Esc closed only one. (F1's Esc closes its window before bringing the terminal back: K.Back.)
	if ns.Panel and ns.Panel.Registered then
		-- (an app in a .console pane isn't closed: the console steps out, hiding it until .console brings it back)
		local keeps = ns.Panel.Keeps
		for _, app in ipairs(ns.Panel.Registered()) do
			if type(app.IsShown) == "function" and app.IsShown() and type(app.Close) == "function"
				and not (keeps and app ~= ns.Console and keeps(app)) then app.Close() end
		end
	end
	self.combatState = nil -- (opened: nothing to bring back when the fight is over; UI:ComeBack takes it out first)
	self.closedText = nil -- (opened another way meanwhile: what was kept is over; Toggle reads it before it opens)
	self:Disarm()
	self.histIdx = nil
	self.backHeld = nil -- (a Shift+Left that went back, held as the terminal closed: its key-up went elsewhere)
	for _, id in ipairs(ns.providerOrder) do
		local p = ns.providers[id]
		-- (a number: only when the list is older than that many seconds; the loot and combat logs' "5 min ago")
		local r = p.refreshOnOpen
		if r == true or (type(r) == "number" and GetTime() - (p._collectedAt or -1e9) >= r) then p._dirty = true end
	end
	ns.Highlight:Clear()
	local reopening = self.closing
	self.closing = false
	-- (each time it opens: no category yet, nothing listed; one asked for (a tab's, F1's or combat's way back) is set
	-- before its one search, not searched again after it)
	self.category, self.categoryAuto = opts and UI.CategoryId(opts.category) or nil, nil
	if ns.Easy then ns.Easy.NextExample() end -- (another example in the empty prompt each time)
	self.showRecent, self.recalled = nil, nil
	self.popTarget = nil -- (a row to select from a search stopped by closing: not this one's)
	-- the last search's rows are gone before the frame shows: it opened at their height and only
	-- then collapsed to the bare prompt, seen for a moment on every reopen (and reopened while
	-- still fading out, the fading rows go at once too)
	UI.results, UI.sel, UI.offset = {}, 1, 0
	self.searchJob, self.mode, self.sendTo = nil, "search", nil
	UI.FitDock() -- (docked in a page or back on the screen: before it shows, the last rows gone)
	self.snapNext = true
	self:FitHeight(text or "")
	frame:Show()
	self:PlaceBadges() -- (what they show may have changed while it was closed)
	for _, d in ipairs(UI.badges) do UI.WakeBadge(d.id) end -- (seen as it opens, then faded)
	if ns.Zen then ns.Zen.Opened() end -- (.zen: the rest of the interface fades, the screen dims)
	self:StartOpen(reopening)
	self.snapNext = true -- opens at the right size; it grows and shrinks from there
	self.opening = true -- (the rows still come in with the style)
	-- SetText searches (OnTextChanged) only if the text changed, and the game may report that
	-- change a frame later (by then not snapping: the glide was the flash): search now unless it
	-- already happened (a second search in the same frame would be queued for the next one)
	local want = text or ""
	local before = self.refreshCount
	if edit:GetText() ~= want then edit:SetText(want) end
	if self.refreshCount == before then self:Research() end
	self.cursor = #edit:GetText()
	self:ResetUndo() -- (a new run: nothing to undo from the last one)
	self.snapNext, self.opening = false, false
	self.blurred = nil -- (opened: in focus, Keys.lua's UI:Blur)
	if not self:EnterKeys() then
		-- plain text box: focus next frame so the opening keypress isn't typed into it
		C_Timer.After(0, function()
			if UI:IsShown() and not UI.keys then edit:SetFocus() end
		end)
	end
	self:UpdateCaret()
	if tab then self:ApplyState(tab) end -- (its row selected again, its caret)
	if ns.Tabs then ns.Tabs.Opened(tab) end
end

--- What was typed before the terminal closed a moment ago (UI.REOPEN_KEEP), to open with; nil when there's none.
function UI:RecentText()
	local c = self.closedText
	self.closedText = nil
	if c and GetTime() - c.at <= UI.REOPEN_KEEP then return c.text, c.cursor, c end
end

-- In combat only Ctrl+` opens Terminal (0.57.0, the author's ask): open, it reads the keyboard, and a ` hit by accident
-- in a fight took the next keys from your spells. A plain ` says so in chat (once every UI.COMBAT_SAY seconds, not on
-- every press). /term typed opens it as ever (`typed`).
UI.COMBAT_SAY = 3
--- May the key open Terminal now? Out of combat yes; in combat only with Ctrl held.
function UI:CombatOpenOk()
	if not InCombatLockdown() then return true end
	if IsControlKeyDown and IsControlKeyDown() then return true end
	local now = GetTime()
	if not (self.combatSaid and now - self.combatSaid < UI.COMBAT_SAY) then
		self.combatSaid = now
		ns:Print(ns.KeyHint(L["In combat, Ctrl+` opens Terminal."]))
	end
	return false
end

function UI:Toggle(typed)
	-- (out of focus, a click away from it: its key gives it the keyboard back, a second press closes it)
	if self:IsShown() and self.blurred then
		self:Focus()
		-- (the key's ` can still come as a typed character after this press, the keyboard Terminal's again: not typed;
		-- 1.1.19, review)
		if self.DropTick then self.DropTick(edit:GetText()) end
		return
	end
	if self:IsShown() then return self:Hide() end
	-- Tab+` (the game sees the toggle key; Tab held): opens in pure fuzzy finding
	if self:TabDown() then return self:FuzzyOnce() end -- (in combat too: not a key hit by accident)
	-- (Alt+` only switches Simple and Advanced, in an open terminal; it never opens it: 0.57.0, the author's call. The game
	-- hands ` its binding with Alt held when Alt+` has none)
	-- (an Alt chord bound to it, Alt+Q: that opens it; 0.65.x review)
	if not typed and IsAltKeyDown and IsAltKeyDown() and not ns.AltBound() then return end
	if not typed and not self:CombatOpenOk() then return end
	-- closed by combat starting: opened by hand before it came back, as it was then
	if not (self.combatState and self:ComeBack("opened by hand")) then
		local text, cursor, kept
		-- (tabs, or your session kept: Open brings it back)
		if ns.Tabs and ns.Tabs.Keeping() then self.closedText = nil else text, cursor, kept = self:RecentText() end
		-- (Advanced for that run, or Simple for it from fuzzy finding: the same again, with its text)
		-- (only over the mode you're in for good: switched to it since, nothing to bring back)
		if kept and ns.Easy then
			local simple = not (ns.db and ns.db.easyMode == false)
			ns.Easy.temp, ns.Easy.tempSimple = simple and kept.temp or nil, not simple and kept.tempSimple or nil
		end
		self:Open(text)
		if text and type(cursor) == "number" then self.cursor = math.min(cursor, #text); self:UpdateCaret() end
		-- the toggle key's ` can still come as a typed character after the press that opened it: not typed
		if self.DropTick then self.DropTick(edit:GetText()) end
	end
	self.openedByToggle = GetTime() -- (Tab let go just after, nothing typed: it was Tab+`, TabReleased)
end
