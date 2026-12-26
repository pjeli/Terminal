local ns = select(2, ...)
local L = ns.L

-- The row menu (TerminalRowMenu): right-click a row, or Shift+Right at the end of a Simple prompt, for everything it
-- can do. Its lines are secure buttons the game presses, so the menu is placed against UIParent by screen position,
-- never anchored to the terminal (that made the terminal's frame protected). Split out of UI.lua.

local UI = ns.UI
local Theme = ns.Theme
local EasyOn, SecureView, ClickFor, FinishClicked, rows = UI.EasyOn, UI.SecureView, UI.ClickFor, UI.FinishClicked, UI.rows
local NeverOpen = ns.Never -- (a chat line: always pressed)

----------------------------------------------------------------------
-- The row menu (right-click): everything a row can do, in words
----------------------------------------------------------------------

local ChatBoxMacro = ns.ChatBoxMacro -- (Core.lua)

local menu -- TerminalRowMenu: a small list by the pointer, its lines secure buttons (the game presses windows open)
local MENU_W, MENU_LINE = 190, 22

local Cap = ns.UpperFirst

-- (where the menu's row is now: lists rebuild under an open menu, friends' Battle.net updates every few seconds)
local function MenuRowIndex(e, idx) return UI.FindRow(e, idx) end

--- The line the row menu's "Find sources" writes for row `e` ("Thorium Bar > sources"; Simple mode: "where to get
--- Thorium Bar"), or nil: only a loot row (AtlasLoot's: its boss is always one source; the player's ask), not a row
--- already in a sources chain.
function UI.SourcesLine(e)
	local P = ns.Pipes
	if not (P and P.ItemOf and P.Phrase and P.Available and P.Available("sources")) then return nil end
	if e.kind ~= "loot" or e.recipeID or e.pipeNext == "sources" then return nil end
	if e.syntaxRow or e.catId or e.raw or e.completion or e.lead or e.noActivate then return nil end
	if not P.ItemOf(e) then return nil end
	local name = type(e.name) == "string" and e.name:gsub("%s+x%d+$", "") or ""
	if name == "" or (ns.Secret and ns.Secret(name)) then return nil end
	return P.Phrase(name, "sources")
end

-- (the rows that are a craft; your own items stay as they are: Enter and the bags are what they're for)
local CRAFTS = { enchant = true, recipes = true, missing = true, loot = true }
--- The line "Find mats" writes for row `e` ("mats for Enchant Boots - Agility"), or nil: only a craft whose mats are
--- known, not a row already in a mats chain (1.15.4).
function UI.MatsLine(e)
	local P = ns.Pipes
	if not (P and P.Reagents and P.Phrase) or not CRAFTS[e.kind or ""] or e.pipeNext == "mats" then return nil end
	if e.syntaxRow or e.catId or e.raw or e.completion or e.lead or e.noActivate or not P.Reagents(e) then return nil end
	local name = type(e.name) == "string" and e.name:gsub("%s+x%d+$", "") or ""
	if name == "" or (ns.Secret and ns.Secret(name)) then return nil end
	return P.Phrase(name, "mats")
end

local function MenuLine(i)
	local b = menu.lines[i]
	if b then return b end
	b = CreateFrame("Button", "TerminalRowMenuLine" .. i, menu, "SecureActionButtonTemplate")
	b:SetSize(MENU_W - 8, MENU_LINE)
	b:SetPoint("TOPLEFT", 4, -4 - (i - 1) * MENU_LINE)
	b:RegisterForClicks("LeftButtonUp")
	b:SetAttribute("useOnKeyDown", false)
	b.fs = b:CreateFontString(nil, "OVERLAY")
	b.fs:SetFontObject(Theme.fonts.small)
	b.fs:SetPoint("LEFT", 8, 0)
	b.fs:SetPoint("RIGHT", -8, 0)
	b.fs:SetJustifyH("LEFT")
	b.hl = b:CreateTexture(nil, "BACKGROUND")
	b.hl:SetAllPoints()
	b.hl:Hide()
	b:SetScript("OnEnter", function() b.hl:Show() end)
	b:SetScript("OnLeave", function() b.hl:Hide() end)
	-- a chat line: what's sent is worked out on the click (out of combat: the menu never shows in combat)
	b:SetScript("PreClick", function()
		local it, SH = b.item, ns.Share
		if it and it.chatTo and SH and menu and menu.entry and not InCombatLockdown() then
			it.chat = SH.ChatLine(menu.entry, it.chatTo) or ""
			b:SetAttribute("macrotext1", it.chat)
		elseif it and it.boxLine and not InCombatLockdown() then
			it.chat = ChatBoxMacro(it.boxLine()) or ""
			b:SetAttribute("macrotext1", it.chat)
		end
	end)
	b:HookScript("PostClick", function() UI:MenuPicked(b) end)
	menu.lines[i] = b
	return b
end

function UI:HideRowMenu()
	if menu and menu:IsShown() and not InCombatLockdown() then
		menu.keys = nil
		menu:Hide()
		self:UpdateTooltip() -- (the selected row's tooltip back)
	end
end

-- (a block: ShowRowMenu's parts are its own)
do
	--- TerminalRowMenu, made the first time it's asked for.
	local function MenuFrame()
		if menu then return end
		menu = CreateFrame("Frame", "TerminalRowMenu", UIParent, "BackdropTemplate")
		if ns.Zen then ns.Zen.Made(menu) end -- (made while .zen has the interface faded: kept up, Zen.lua)
		menu:SetFrameStrata("TOOLTIP")
		menu:SetClampedToScreen(true)
		menu:EnableMouse(true)
		menu.lines = {}
		-- a click anywhere else closes it
		pcall(menu.RegisterEvent, menu, "GLOBAL_MOUSE_DOWN")
		-- combat: its lines are secure buttons, so it can't be hidden once the lockdown is on: it goes as combat
		-- starts (the event comes just before), and once it's over should that ever have been too late
		pcall(menu.RegisterEvent, menu, "PLAYER_REGEN_DISABLED")
		pcall(menu.RegisterEvent, menu, "PLAYER_REGEN_ENABLED")
		menu:SetScript("OnHide", function() menu.keys = nil; ns.Secure.UnpinNav() end)
		menu:SetScript("OnEvent", function(_, event)
			if not menu:IsShown() then return end
			if event == "PLAYER_REGEN_DISABLED" then
				menu.keys = nil
				menu:Hide()
				return
			end
			if event == "PLAYER_REGEN_ENABLED" or not (menu.IsMouseOver and menu:IsMouseOver()) then UI:HideRowMenu() end
		end)
	end

	-- "All 8 to party"; one result: "It to party" reads oddly, "The result to party"
	local function AllTo(n, to) return (n == 1 and L["The result to %s"] or L["All %s to %s"]):format(n == 1 and to or n, n == 1 and nil or to) end

	--- The menu's lines for row `e`, in order: { label, and secondary (Enter's / Shift+Enter's verb), boxLine (the chat
	--- box), chatTo (a channel) or run (Terminal's own) }.
	local function MenuItems(self, e, share)
		local edit = UI.edit
		local items = {}
		local enter, shift
		if ns.Easy then enter, shift = ns.Easy.Verbs(e) end
		if share then
			-- (the bar's horn, Bar.lua: sending and copying only)
		elseif self.fzf then
			-- fuzzy finding runs nothing: its first lines do what its Enter and Shift+Enter do (they said "Use",
			-- "Cast"... and then took the row to Simple mode)
			items[#items + 1] = { label = L["To Simple mode"], run = function() UI:FuzzyPop(e, false) end }
			items[#items + 1] = { label = L["With its list named"], run = function() UI:FuzzyPop(e, true) end }
		else
			items[#items + 1] = { label = Cap(enter or L["open"]), secondary = false }
			-- (Shift+Enter's line only when the verbs name one: an action word's row, worn gear, a passive spell have none)
			if (e.secondary or e.secondarySecure) and (shift or not ns.Easy) then
				items[#items + 1] = { label = Cap(shift or L["more"]), secondary = true }
			end
			-- a loot row: where to get it, the prompt walked on to its sources chain
			local walk = not self.histSearch and UI.SourcesLine(e)
			if walk then
				items[#items + 1] = { label = L["Find sources"], run = function()
					UI:WalkTo(walk, e) -- (the search before kept: Shift+Left goes back to it)
				end }
			end
			local mats = not self.histSearch and UI.MatsLine(e)
			if mats then
				items[#items + 1] = { label = L["Find mats"], run = function() UI:WalkTo(mats, e) end }
			end
			-- (1.5.3) DungeonJournal's page for it: an item it lists, a quest, a dungeon
			local DJ = ns.DungeonJournal
			local page = DJ and not self.histSearch and DJ.Target(e)
			if page then
				items[#items + 1] = { label = L["Show in Dungeon Journal"], run = function()
					UI:Hide()
					DJ.Open(page)
				end }
			end
		end
		-- a quest to drop among others: all of them together, after Terminal's confirmation names them (QuestDrop.lua)
		local QD = ns.QuestDrop
		if QD and e.kind == "quests" and e.drop and not share then
			local drops = QD.GroupRows(UI.results)
			if #drops >= 2 then
				items[#items + 1] = { label = L["Drop all %d quests"]:format(#drops), run = function()
					UI:Hide()
					QD.Confirm(drops)
				end }
			end
		end
		-- to chat (both modes; Simple mode has no ">>"): the chat box with it, then a line per channel you're in, each
		-- a chat line the game presses (Terminal's code never sends chat)
		local SH = ns.Share
		-- (@who's "Ask the server" asks something: it isn't a result to send) (Ctrl+R's lines are what you typed, not
		-- results: nothing to send)
		if SH and SH.Line and not self.histSearch and not (e.syntaxRow or e.catId or e.raw or e.completion or e.lead) then
			local query = SH.Split(edit:GetText() or "")
			local searched = SH.Searched(query) -- (nothing typed: the list is your recent picks: no "All N to ..." lines)
			if EasyOn() and ns.Easy and ns.Easy.ToAdvanced then query = ns.Easy.ToAdvanced(query, self.category) end
			-- (what's sent is worked out only when a line is picked: an NPC's or a spot's text sets the map pin it links,
			-- and opening the menu, then Cancel, mustn't move your waypoint)
			local linked = e.npcID or (e.ui and e.px) or e.getLink or e.link or e.shareLink or e.itemID or e.questID or e.qid
			-- a row's menu sends or copies that row; the bar's send button (share) every result at once
			local channels = SH.MenuChannels()
			if not share then
				-- (the game opens the box with it: see ChatBoxMacro; not when Enter or Shift+Enter, just above, already does that)
				local boxed = { [L["link in chat"]] = true, [L["put in the chat box"]] = true }
				if self.fzf or (not boxed[shift or ""] and not boxed[enter or ""]) then -- (fuzzy finding's lines above don't)
					items[#items + 1] = { label = linked and L["Link in chat"] or L["Put in the chat box"], boxLine = function() return SH.Line(e, query) end }
				end
				for _, ch in ipairs(channels) do
					items[#items + 1] = { label = ch.label, chatTo = { cmd = ch.cmd, query = query } }
				end
			else
				-- every result at once ("All 8 to party"): Terminal sends them on the click or Enter (Share.SendAll); the
				-- search finished first if it's still going (all of its results, not its first frame's), else none yet
				local group = searched and self:FinishSearch(UI.SEND_FINISH_MS) and SH.GroupRows(UI.results) or {}
				local n = #group
				if n >= 1 then
					SH.Prefetch(group, true)
					for _, ch in ipairs(channels) do
						if ch.chat and SH.Restricted(ch) then
							-- (say, yell: one line the game presses, every result counted in it; Terminal's code can't send there)
							items[#items + 1] = { label = AllTo(n, ch.short), chatTo = { cmd = ch.cmd, chat = ch.chat, query = query, all = true } }
						elseif ch.chat then
							local to = { chat = ch.chat, label = ch.short, target = ch.target } -- (a whisper's: whom to)
							items[#items + 1] = { label = AllTo(n, ch.short), toChat = true, run = function()
								if not UI:FinishSearch(UI.SEND_FINISH_MS) then ns:Print(UI.STILL_SEARCHING) return end
								local sent, why = SH.SendAll(UI.results, to, query)
								if not sent then ns:Print(why) return end
								UI:Hide()
							end }
						end
					end
				end
			end
		end
		-- copied out (Activate.lua's CopyOut, as "linen to csv" does): the row from its menu, every result from the send
		-- button
		local summed = share and e.kind == "aggregate" -- (the send button over groups or a sum: copied out, as >>> csv does)
		if not (self.fzf or self.histSearch) and UI.CopyOut and ns.Share and ns.Share.Channel and (summed or not (e.syntaxRow or e.catId or e.raw or e.completion or e.lead)) then
			local query = ns.Share.Split(edit:GetText() or "")
			local function Copy(how, all)
				return function()
					local to = ns.Share.Channel(how)
					to.query, to.all = query, all
					UI.CopyOut(UI, e, to)
				end
			end
			if share then
				items[#items + 1] = { label = L["Copy all as text"], run = Copy("text", true) }
				items[#items + 1] = { label = L["Copy all as CSV"], run = Copy("csv", true) }
			else
				items[#items + 1] = { label = L["Copy as text"], run = Copy("text", false) }
			end
		end
		if not EasyOn() and not share and self:ResultText(e) then
			-- (the menu's own row, wherever the list has put it since: not whichever row is selected now)
			items[#items + 1] = { label = L["Write into the prompt"], run = function()
				-- (found as the menu's other lines find it: the same kind and key when the list was rebuilt since)
				local i = MenuRowIndex(e, UI.sel)
				if not i then return end
				UI.sel = i
				UI:FillFromResult()
			end }
		end
		-- why the search listed it: said in chat, the terminal staying open
		if not (share or self.fzf or self.histSearch or e.syntaxRow or e.catId or e.raw or e.completion or e.lead or e.noActivate)
			and UI.WhyHere then
			items[#items + 1] = { label = L["Why is this here?"], run = function() UI:WhyHere(e) end }
		end
		-- a problem with this result: .report about it
		if ns.Report and not (share or self.fzf or self.histSearch or e.syntaxRow or e.catId or e.completion or e.lead or e.noActivate) then
			items[#items + 1] = { label = L["Report a problem with this result"], run = function()
				self:Hide()
				local said = ns.Report.Open({ row = e, search = UI.lastQuery })
				if said and ns.Output then ns:Output(said) end
			end }
		end
		-- (`run` lines are Terminal's own and keep it open: writing into the prompt, Cancel)
		items[#items + 1] = { label = L["Cancel"], run = function() end }
		return items
	end

	--- Where the menu goes: by the pointer, or (from the keyboard) beside row `idx` with its first line picked.
	local function PlaceMenu(self, idx, fromKeys)
		local frame = UI.frame
		local x, y
		if GetCursorPosition then x, y = GetCursorPosition() end
		local s = menu:GetEffectiveScale()
		local row = fromKeys and rows[idx - UI.offset]
		if fromKeys then
			-- from the keyboard (Shift+Right): beside the row, its first line picked (Up/Down, Enter, Esc/Left). Placed
			-- by screen position against UIParent, never anchored to the row: the menu holds secure buttons, and a
			-- secure frame anchored to Terminal's frame made it protected, so SetPropagateKeyboardInput stopped working
			-- and no Enter press reached the game again until a /reload
			local at = (row and row:IsShown()) and row or frame
			local right, top, as = at:GetRight(), at:GetTop(), at:GetEffectiveScale()
			if type(right) == "number" and type(top) == "number" and type(as) == "number" and type(s) == "number" and s > 0 then
				menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", right * as / s + 4, top * as / s)
			else
				menu:SetPoint("CENTER", UIParent, "CENTER")
			end
			self:MenuSelect(1)
		elseif type(x) == "number" and type(s) == "number" and s > 0 then
			menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / s, y / s)
		else
			menu:SetPoint("CENTER", UIParent, "CENTER")
		end
	end

	--- Right-click on row `idx`: its actions (Enter's, Shift+Enter's, Link in chat; Advanced: write it into the prompt).
	--- Window-opening ones are macros the game runs when the line is clicked, as the click catcher's are.
	function UI:ShowRowMenu(idx, fromKeys, share)
		local frame = UI.frame
		local e = UI.results[idx]
		if not e or e.noActivate or not frame then return end
		if InCombatLockdown() then ns:Print(L["In combat: right-click again once it's over."]) return end
		MenuFrame()
		local t = Theme.Get()
		local items = MenuItems(self, e, share)
		menu.entry, menu.idx = e, idx
		for i, it in ipairs(items) do
			local b = MenuLine(i)
			b.item = it
			b.fs:SetText(it.label)
			b.fs:SetTextColor(Theme.RGB(it.label == L["Cancel"] and t.dim or t.text))
			b.hl:SetColorTexture(Theme.RGB(t.accent))
			b.hl:SetAlpha(0.25)
			-- a window to open: the game runs the macro on the click (as the catcher does); else Terminal's own action
			local macro, view
			if it.secondary ~= nil then macro, view = ClickFor(e, it.secondary, true, true) end -- (the row's own, ">>" or not)
			if it.chatTo or it.boxLine then macro = "" end -- (the chat line: set in PreClick, see MenuLine)
			it.view = view
			b:SetAttribute("type1", macro and "macro" or "")
			b:SetAttribute("macrotext1", macro)
			it.macro = macro
			ns.Secure.PinNav(macro) -- (its turning plan kept while the menu's up)
			b:Show()
		end
		for i = #items + 1, #menu.lines do menu.lines[i]:Hide() end
		menu:SetSize(MENU_W, #items * MENU_LINE + 8)
		ns.Panel.Flat(menu)
		local r, g, b = Theme.RGB(t.bg)
		menu:SetBackdropColor(r, g, b, 0.97)
		menu:SetBackdropBorderColor(Theme.RGB(t.border))
		menu:SetScale(t.scale or 1)
		menu:ClearAllPoints()
		if fromKeys then self:Disarm() end -- (Enter belongs to the menu's line now)
		menu.keys, menu.n = fromKeys and true or nil, #items
		for i = 1, #items do menu.lines[i].hl:Hide() end
		PlaceMenu(self, idx, fromKeys)
		menu:Show()
		self:UpdateTooltip() -- (hidden while the menu is up: it would sit under it)
	end
end

--- The keyboard's line in a menu opened from the keyboard.
function UI:MenuSelect(i)
	if not (menu and menu.n and menu.n > 0) then return end
	i = (i - 1) % menu.n + 1
	if menu.keySel and menu.lines[menu.keySel] then menu.lines[menu.keySel].hl:Hide() end
	menu.keySel = i
	menu.lines[i].hl:Show()
end
function UI:MenuShown() return menu ~= nil and menu:IsShown() end


--- A chat line picked from the keyboard: the view whose press has the game send it (Share.Macro) or open the chat box
--- with it a moment after the press (ChatBoxMacro). nil and the line when there's nothing the game can run.
local function MenuChatView(it, e)
	local SH = ns.Share
	local run, m
	if it.boxLine then
		m = it.boxLine()
		run = m and ChatBoxMacro(m)
	else
		m = SH and SH.ChatLine(e, it.chatTo)
		run = m ~= "" and m or nil
	end
	if run then return setmetatable({ secure = { macro = run }, isOpen = NeverOpen, after = false }, { __index = e }) end
	return nil, m
end

--- A key while the row menu opened from the keyboard is up: Up/Down/Tab pick a line, Enter runs it (as the line's
--- click would: windows and chat lines are pressed by the game, through Enter's own binding), Esc/Left close it.
--- True when the key was the menu's.
function UI:MenuKey(f, key)
	local edit = UI.edit
	if not (menu and menu.keys and menu:IsShown()) then return false end
	if key == "UP" or (key == "TAB" and IsShiftKeyDown()) then
		f:SetPropagateKeyboardInput(false); self:MenuSelect((menu.keySel or 1) - 1) return true
	elseif key == "DOWN" or key == "TAB" then
		f:SetPropagateKeyboardInput(false); self:MenuSelect((menu.keySel or 0) + 1) return true
	elseif key == "ESCAPE" or key == "LEFT" or ns.IsTickKey(key) then
		if key ~= "ESCAPE" and key ~= "LEFT" then UI.swallowTick = GetTime() end -- (its character not typed after it)
		f:SetPropagateKeyboardInput(false); self:HideRowMenu() return true
	elseif key == "RIGHT" then
		-- (the Shift+Right that opened it, repeated by a client that repeats keys itself: nothing, not closed and
		-- opened again)
		f:SetPropagateKeyboardInput(false) return true
	elseif key ~= "ENTER" and key ~= "NUMPADENTER" then
		return false -- (anything else closes it and does what it does)
	end
	-- Enter runs the line the way Terminal's own Enter runs a row (which works in the game): the line's action is armed
	-- on Enter during this press and the press goes on to the game, SetPropagateKeyboardInput called ONCE (true).
	-- Binding Enter to a menu line or a proxy ahead of the press never fired in the game.
	local b = menu.lines[menu.keySel or 1]
	local it, e, idx = b and b.item, menu.entry, menu.idx
	-- (a line to someone reads "Whisper to target (Name)": said as what it is, never who)
	ns:Trace("menu: Enter on line " .. tostring(menu.keySel) .. " (" .. (it and (it.chatTo or it.toChat) and "a line to chat" or tostring(b and b.fs:GetText())) .. ")")
	if not (it and e) then self:HideRowMenu() f:SetPropagateKeyboardInput(false) return true end
	if it.run then
		f:SetPropagateKeyboardInput(false)
		self:HideRowMenu()
		it.run()
		return true
	end
	-- (the row the menu was opened on: its own entry, wherever the list has put it since)
	local found = MenuRowIndex(e, idx)
	UI.sel = found or UI.sel
	local se
	if it.chatTo or it.boxLine then
		-- a chat line: sent by the game on this press, as the click sends it (Share.Macro); "Put in the chat box": the
		-- game opens the box with it a moment after the press (ChatBoxMacro)
		local m
		se, m = MenuChatView(it, e)
		if not se then
			f:SetPropagateKeyboardInput(false)
			self:HideRowMenu()
			-- (only that: the mouse menu's way with a line this long is Terminal's own code opening the chat box, which
			-- taints it)
			if m and m ~= "" then ns:Print(L["Too long to put in the chat box."])
			elseif it.chatTo then ns:Print(L["Couldn't send %s."]:format(tostring(e.name))) end -- (nothing to send)
			return true
		end
	else
		se = SecureView(e, it.secondary, true)
	end
	if se and self:ArmForPress(se) then
		f:SetPropagateKeyboardInput(true) -- this same press reaches the game's binding
		ns:Trace("menu: armed Enter for the press (" .. tostring(ns.Secure.armed) .. ")")
		-- (a press that asks for more, @who's "ask the server", stays open and isn't a line run: as Enter)
		if not (it.chatTo or it.boxLine or se.staysOpen) then ns:RecordHistory(edit:GetText()) end
		self:FinishSoon(se)
		self:HideRowMenu()
		return true
	end
	f:SetPropagateKeyboardInput(false)
	self:HideRowMenu()
	if not (it.chatTo or it.boxLine) and found then self:Activate(found, { secondary = it.secondary, own = true }) end
	return true
end

--- A menu line was clicked (after the game ran its macro, if it had one).
function UI:MenuPicked(b)
	local it, e, idx = b.item, menu and menu.entry, menu and menu.idx
	if not (it and e) then return end
	self:HideRowMenu()
	if it.run then
		it.run()
		return
	end
	if it.boxLine and (it.chat or "") == "" then -- (too long for a line the game runs: Terminal's own, as before)
		local line = it.boxLine()
		if line then ns.LinkInChat(line) end
		self:Hide()
		return
	end
	if it.chatTo and (it.chat or "") == "" then -- (no line to send: nothing was pressed, said so)
		ns:Print(L["Couldn't send %s."]:format(tostring(e.name)))
		return
	end
	if it.chatTo or it.boxLine then -- the game sent it to chat / opens the chat box with it
		ns:Trace("menu: sent to chat: " .. tostring(it.chat):sub(1, 3))
		ns.Secure.NotePress(it.chat, "menu", true) -- (a line sent to chat: someone's, maybe a whisper)
		self:Hide()
		return
	end
	local now = MenuRowIndex(e, idx)
	if not now and not it.macro then return end
	UI.sel = now or UI.sel
	if it.macro then -- the game opened it: finish as after Enter
		ns.Secure.NotePress(it.macro, "menu", UI.IsPerson(e))
		FinishClicked(e, it.view or e)
		return
	end
	self:Activate(now, { secondary = it.secondary, own = true })
end
