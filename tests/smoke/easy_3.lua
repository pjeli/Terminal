-- Easy mode, part 3 (split from easy_2.lua in 1.15.12: it had reached its 20M-instruction test budget): the row menu,
-- sending to chat, one mode. The helpers are easy.lua's, copied.
local T = ...
local ns, UI, check, key, FlushAll, log, logHas, S = T.ns, T.UI, T.check, T.key, T.FlushAll, T.log, T.logHas, T.S
local E = ns.Easy

local saved = { providers = ns.providers, order = ns.providerOrder }
local function Use(defs)
	ns.providers, ns.providerOrder = {}, {}
	for _, d in ipairs(defs) do ns:RegisterProvider(d[1], d[2]) end
	UI.lastScan = nil
end
local function Restore()
	ns.providers, ns.providerOrder = saved.providers, saved.order
	ns:AliasesChanged()
	UI.lastScan = nil
end
local function Rows(list)
	return function()
		local out = {}
		for i, r in ipairs(list) do
			local e = {}
			for k, v in pairs(r) do e[k] = v end
			e.key = e.key or i
			out[i] = e
		end
		return out
	end
end
local function BigList(label, alias, names)
	return { label = label, hintLabel = label, aliases = { alias }, explicit = true, collect = Rows((function()
			local t = {}
			for i, n in ipairs(names) do t[i] = { name = n } end
			return t
		end)()),
		hintFind = function(_, tokens)
			local first, count, ids = nil, 0, {}
			for i, n in ipairs(names) do
				local ln, all = n:lower(), true
				for _, tk in ipairs(tokens) do if not ln:find(tk, 1, true) then all = false end end
				if all then
					count = count + 1; first = first or n
					if #ids < 3 then ids[#ids + 1] = i end
				end
			end
			return first, count, ids
		end,
		hintRow = function(_, id) return { name = names[id], key = id, kind = alias } end }
end
local function Has(res, name)
	for i, e in ipairs(res) do if e.name == name then return i end end
end
local function Kinds(res)
	local t = {}
	for _, e in ipairs(res) do t[e.kind or "?"] = true end
	return t
end
local function Show(res)
	local t = {}
	for i = 1, math.min(#res, 8) do t[i] = tostring(res[i].completion or res[i].name) end
	return table.concat(t, " | ")
end
local function Run(title, fn)
	io.write("[easy: " .. title .. "]\n")
	local ok, err = pcall(fn)
	Restore()
	UI.category = nil
	ns.db.easyMode = false
	UI:EasyChanged()
	UI:Hide(); FlushAll()
	if not ok then check(false, title .. ": " .. tostring(err)) end
end

local function Lists()
	Use({
		{ "items", { label = "Item", aliases = { "item" }, collect = Rows({
			{ name = "Rare Sword", quality = 1, itemID = 1 },
			{ name = "Blade of Ages", quality = 3, itemID = 2 },
			{ name = "Shiny Sword", quality = 3, itemID = 3 },
			{ name = "Rusty Sword", quality = 0, itemID = 4 },
		}) } },
		{ "spells", { label = "Spell", aliases = { "spell" }, collect = Rows({ { name = "Sword Specialization" }, { name = "Fireball" } }) } },
		{ "quests", { label = "Quest", aliases = { "questlog" }, collect = Rows({ { name = "The Sword of Kings", questID = 9 } }) } },
		{ "keybinds", { label = "Keybinding", aliases = { "keybind" }, collect = Rows({ { name = "Sheathe Sword" } }) } },
		{ "loot", { label = "Loot", aliases = { "loot" }, collect = Rows({ { name = "Sword of Omen", itemID = 50 }, { name = "Thunderfury" } }) } },
		{ "npc", BigList("Questie's NPCs", "npc", { "Sword Master Thorn", "Swordsmith Ivan", "Old Sword Guy", "Sword Dummy" }) },
		{ "questie", BigList("Questie's quests", "questie", { "The Sword of Kings", "Sword Practice" }) },
		{ "slash", { label = "Slash", aliases = { "slash" }, explicit = true, collect = Rows({
			{ name = "/dance", emote = "DANCE", text = "emote dance" }, { name = "/swordplay", text = "swordplay" },
			{ name = "/reload", text = "reload" } }) } },
		{ "cvars", { label = "CVar", aliases = { "cvar" }, explicit = true, collect = Rows({ { name = "cameraDistanceMaxZoomFactor" } }) } },
	})
end
-- typed, then the category picked from the rows (as a player does it)
local function In(cat, query)
	UI:Open(query)
	UI:SetCategory(cat)
	return UI.Results()
end


local function Fire(e) return function() log[#log + 1] = "RAN " .. e end end
local function ActionLists()
	Use({
		{ "items", { label = "Item", aliases = { "item" }, collect = Rows({
			{ name = "Hearthstone", itemID = 6948, secure = { binding = "OPENALLBAGS" }, activate = Fire("bags"),
				secondary = Fire("use"), secondarySecure = { macro = "/use item:6948" }, link = "|cffffffff|Hitem:6948|h[Hearthstone]|h|r" },
			{ name = "Shiny Sword", quality = 3, itemID = 3 } }) } },
		{ "spells", { label = "Spell", aliases = { "spell" }, collect = Rows({
			{ name = "Frost Nova", activate = Fire("book"), secondary = Fire("cast"), secondarySecure = { macro = "/cast Frost Nova" } },
			{ name = "Summon Voidwalker", activate = Fire("book"), secondary = Fire("cast"),
				secondarySecure = { macro = "/cast Summon Voidwalker" } } }) } },
		{ "mounts", { label = "Mount", aliases = { "mount" }, collect = Rows({ { name = "Swift Raptor", activate = Fire("summon") } }) } },
		{ "npc", { label = "NPC", aliases = { "npc" }, explicit = true, collect = Rows({
			{ name = "Innkeeper Farley", key = 295, npcID = 295, activate = Fire("map"), secondary = Fire("target"), secondarySecure = { macro = "/targetexact Innkeeper Farley" } },
			{ name = "Innkeeper Allison", key = 6740, npcID = 6740, activate = Fire("map") },
			{ name = "Innkeeper Far Away", key = 9999, npcID = 9999, activate = Fire("map") },
			{ name = "Hogger", key = 448, npcID = 448, activate = Fire("map") },
			{ name = "Bernie Heisten", key = 3546, npcID = 3546, activate = Fire("map") },
			{ name = "Grimtak", key = 3881, npcID = 3881, activate = Fire("map") } }) } },
	})
end

Run("right-click menu", function()
	E.Set(true)
	ActionLists()
	UI:Open("hearthstone")
	check(UI.Results()[1] and UI.Results()[1].name == "Hearthstone", "(found)")
	UI.rows[1].scripts.OnClick(UI.rows[1], "RightButton")
	local m = _G.TerminalRowMenu
	check(m and m:IsShown() and UI:IsShown(), "right-click: the menu, the terminal stays")
	local labels = {}
	for _, b in ipairs(m.lines) do if b:IsShown() then labels[#labels + 1] = b.fs:GetText() end end
	local all = table.concat(labels, ",")
	check(all == "Show in bags,Use,Link in chat,Say in chat,Copy as text,Why is this here?,Report a problem with this result,Cancel", "its actions in words (0.55.12: copied as text here, not from the send button): " .. all)
	local use = m.lines[2]
	check(use.attrs.type1 == "macro" and use.attrs.macrotext1 == "/use item:6948", "Use: the game runs /use on the click: " .. tostring(use.attrs.macrotext1))
	use.scripts.PostClick(use, "LeftButton"); FlushAll()
	check(not m:IsShown() and not UI:IsShown(), "after it: menu and terminal gone")
	UI:Open("hearthstone")
	UI:ShowRowMenu(1)
	m.lines[6].scripts.PostClick(m.lines[6], "LeftButton")
	check(not m:IsShown() and UI:IsShown(), "Cancel: only the menu goes")
	-- (review, 0.53.6) a chat line with nothing to send: said so, the terminal stays (nothing was pressed)
	do
		local lineWas, printWas, said = ns.Share.ChatLine, ns.Print, nil
		ns.Share.ChatLine = function() return nil end
		ns.Print = function(_, msg) said = msg end
		UI:ShowRowMenu(1)
		local sayLine = m.lines[4]
		sayLine.scripts.PreClick(sayLine, "LeftButton")
		sayLine.scripts.PostClick(sayLine, "LeftButton")
		check(UI:IsShown() and said and said:find("Hearthstone", 1, true), "nothing to send: said, the terminal stays: " .. tostring(said))
		ns.Share.ChatLine, ns.Print = lineWas, printWas
	end
	UI:ShowRowMenu(1)
	key("DOWN")
	check(not m:IsShown(), "a key closes it")
	-- Shift+Right in Simple mode: the menu, by the row, driven by the keyboard (never Advanced syntax in the prompt)
	local F = _G.TerminalFrame
	local function shiftRight()
		_G.IsShiftKeyDown = function() return true end
		F.scripts.OnKeyDown(F, "RIGHT")
		_G.IsShiftKeyDown = function() return false end
	end
	UI:UpdateTooltip()
	local tipWas = _G.TerminalTooltip and _G.TerminalTooltip:IsShown()
	shiftRight()
	check(m:IsShown() and UI.edit:GetText() == "hearthstone", "Simple: Shift+Right opens the menu, the prompt untouched: " .. UI.edit:GetText())
	check(m.lastPoint and (m.lastPoint[2] == UIParent or m.lastPoint[2] == nil),
		"the menu is placed against UIParent, never anchored to Terminal's row (a secure frame anchored to it made it protected: Enter stopped reaching the game)")
	check(tipWas and not _G.TerminalTooltip:IsShown(), "the row's tooltip goes while the menu is up (both sit beside the terminal)")
	UI:UpdateTooltip()
	check(not _G.TerminalTooltip:IsShown(), "and stays away (hovering a row asks for it again)")
	check(m.lines[1].hl:IsShown() and not m.lines[2].hl:IsShown(), "its first line picked")
	key("DOWN")
	check(m:IsShown() and m.lines[2].hl:IsShown() and not m.lines[1].hl:IsShown(), "Down: the next line, the menu stays")
	key("UP"); key("UP")
	check(m.lines[8].hl:IsShown(), "Up from the first: round to the last (Cancel)")
	key("ESCAPE")
	check(not m:IsShown() and UI:IsShown(), "Esc: only the menu goes")
	check(_G.TerminalTooltip:IsShown(), "and the tooltip comes back")
	-- Enter: armed for this very press, as Terminal's own Enter is, with the press let through ONCE (in the game,
	-- binding ahead of the press never fired, and a false-then-true propagate seemed to lose it)
	local function enter()
		local calls = {}
		local was = F.SetPropagateKeyboardInput
		F.SetPropagateKeyboardInput = function(_, v) calls[#calls + 1] = v end
		ns.Secure.Disarm()
		key("ENTER")
		F.SetPropagateKeyboardInput = was
		local px = ns.Secure.armed == "MACROUP" and _G.TerminalMacroProxyUp or _G.TerminalMacroProxy
		ns.ranMacro = (ns.Secure.armed == "MACRO" or ns.Secure.armed == "MACROUP") and px and px.attrs.macrotext or nil
		ns.ranOn = ns.Secure.armed
		return calls
	end
	shiftRight(); key("DOWN")
	local calls = enter()
	check(#calls == 1 and calls[1] == true and ns.ranMacro == "/use item:6948" and not m:IsShown(),
		"Enter on Use: armed for the press, let through once, menu gone: " .. tostring(ns.ranMacro) .. " " .. #calls)
	UI:Hide(); FlushAll()
	-- the list rebuilt while the menu is open (friends' Battle.net updates come every few seconds): still runs
	UI:Open("hearthstone")
	shiftRight(); key("DOWN")
	local before = UI.Results()[1]
	ns.providers.items._dirty = true
	UI.searchedText = nil
	UI:Refresh(); FlushAll()
	check(UI.Results()[1] ~= before and UI.Results()[1].name == "Hearthstone" and m:IsShown(), "(the row is a new table now, the menu still up)")
	enter()
	check(ns.ranMacro == "/use item:6948", "Enter still runs the line on the rebuilt list")
	UI:Hide(); FlushAll()
	UI:Open("hearthstone")
	shiftRight(); key("DOWN"); key("DOWN"); key("DOWN")
	calls = enter()
	check(m.lines[4].fs:GetText() == "Say in chat" and tostring(ns.ranMacro):match("^/s ") and tostring(ns.ranMacro):find("|Hitem:6948", 1, true)
		and #calls == 1 and calls[1] == true and ns.ranOn == "MACRO", "Enter on Say in chat: the game sends it on this press, as the click does: " .. tostring(ns.ranMacro))
	UI:Hide(); FlushAll()
	-- "Link in chat": the game opens the chat box with it a moment later (Terminal's own call tainted the chat box,
	-- and macros the game ran afterwards stopped working), from the keyboard and from a click
	UI:Open("hearthstone")
	shiftRight(); key("DOWN"); key("DOWN")
	calls = enter()
	check(m.lines[3].fs:GetText() == "Link in chat" and tostring(ns.ranMacro):find("ChatFrame_OpenChat", 1, true)
		and tostring(ns.ranMacro):find("\\124Hitem:6948", 1, true) and #calls == 1, "Link in chat from the keyboard: a line the game runs: " .. tostring(ns.ranMacro))
	UI:Hide(); FlushAll()
	UI:Open("hearthstone")
	UI:ShowRowMenu(1)
	local link = m.lines[3]
	link.scripts.PreClick(link, "LeftButton")
	check(link.attrs.type1 == "macro" and tostring(link.attrs.macrotext1):find("ChatFrame_OpenChat", 1, true), "Link in chat by click: the game runs it too: " .. tostring(link.attrs.macrotext1))
	local lic, used = ns.LinkInChat, false
	ns.LinkInChat = function() used = true end
	link.scripts.PostClick(link, "LeftButton"); FlushAll()
	ns.LinkInChat = lic
	check(not used and not UI:IsShown(), "and Terminal's code never opens the chat box itself")
	UI:Open("hearthstone")
	shiftRight(); key("UP"); calls = enter()
	check(not m:IsShown() and UI:IsShown() and #calls == 1 and calls[1] == false, "Enter on Cancel: only the menu goes")
	shiftRight(); key("a")
	check(not m:IsShown() and UI:IsShown(), "any other key closes it")
	UI:Hide()
	-- Advanced mode: write into the prompt too
	ns.db.easyMode = false; UI:EasyChanged()
	UI:Open("hearthstone")
	UI:ShowRowMenu(1)
	labels = {}
	for _, b in ipairs(m.lines) do if b:IsShown() then labels[#labels + 1] = b.fs:GetText() end end
	check(table.concat(labels, ","):find("Write into the prompt", 1, true), "Advanced: Write into the prompt: " .. table.concat(labels, ","))
	UI:HideRowMenu()
end)

Run("right-click: send to chat (Simple mode too)", function()
	E.Set(true)
	ActionLists()
	local saved = { _G.IsInGroup, _G.IsInRaid, _G.IsInGuild, _G.UnitIsPlayer, _G.UnitIsUnit, _G.UnitName, _G.LE_PARTY_CATEGORY_INSTANCE, _G.LE_PARTY_CATEGORY_HOME }
	_G.LE_PARTY_CATEGORY_HOME, _G.LE_PARTY_CATEGORY_INSTANCE = 1, 2
	_G.IsInGroup = function(c) return c ~= 2 end
	_G.IsInRaid = function() return false end
	_G.IsInGuild = function() return true end
	_G.UnitIsPlayer = function(u) return u == "target" end
	_G.UnitIsUnit = function() return false end
	-- (0.56.3, the player: "/w %t" whispered no one on WoW Forever, and "Whisper Fatherless" read as a friend's name)
	-- by name, the surname joined the game's way
	local rune, constsWas = _G.RegionalUniqueNamesEnabled, _G.Constants
	_G.RegionalUniqueNamesEnabled = function() return true end
	_G.Constants = setmetatable({ CharacterNameSeparatorConsts = { CHARACTERNAME_SURNAME_SEPARATOR = " " } }, { __index = constsWas })
	_G.UnitName = function(u) if u == "target" then return "Fatherless", "Behavior" end return "Me" end
	UI:Open("hearthstone")
	local textWas, baseWas, texts = ns.Share.Text, ns.Share.BaseText, 0
	ns.Share.Text = function(...) texts = texts + 1 return textWas(...) end
	ns.Share.BaseText = function(...) texts = texts + 1 return baseWas(...) end
	UI:ShowRowMenu(1)
	ns.Share.Text, ns.Share.BaseText = textWas, baseWas
	check(texts == 0, "opening the menu works out no chat text (an NPC's would move your map pin): " .. texts)
	local m = _G.TerminalRowMenu
	local byLabel, labels = {}, {}
	for _, b in ipairs(m.lines) do if b:IsShown() then byLabel[b.fs:GetText()] = b; labels[#labels + 1] = b.fs:GetText() end end
	local all = table.concat(labels, ",")
	local wl = ns.L["Whisper to target (%s)"]:format("Fatherless Behavior")
	check(all == "Show in bags,Use,Link in chat,Say in chat,Send to party,Send to guild," .. wl .. ",Copy as text,Why is this here?,Report a problem with this result,Cancel", "the channels you're in: " .. all)
	local g, w = byLabel["Send to guild"], byLabel[wl]
	check(g and (g.attrs.macrotext1 or "") == "", "nothing worked out (no waypoint moved) until a line is clicked")
	if g then g.scripts.PreClick(g, "LeftButton") end
	if w then w.scripts.PreClick(w, "LeftButton") end
	check(g and g.attrs.type1 == "macro" and g.attrs.macrotext1:match("^/g ") and g.attrs.macrotext1:find("|Hitem:6948", 1, true), "guild: the game presses /g with the link: " .. tostring(g and g.attrs.macrotext1))
	check(w and w.attrs.macrotext1:match("^/w Fatherless Behavior |"), "whisper: to the target by name and surname: " .. tostring(w and w.attrs.macrotext1))
	_G.RegionalUniqueNamesEnabled, _G.Constants = rune, constsWas
	local mark = #log
	g.scripts.PostClick(g, "LeftButton"); FlushAll()
	check(not m:IsShown() and not UI:IsShown(), "sent: menu and terminal gone")
	check(not logHas("CHAT", mark + 1), "Terminal's code sent nothing itself")
	-- solo, no guild, no target: say only
	_G.IsInGroup = function() return false end
	_G.IsInGuild = function() return false end
	_G.UnitIsPlayer = function() return false end
	check(#ns.Share.MenuChannels() == 1 and ns.Share.MenuChannels()[1].cmd == "/s", "solo: say only")
	_G.IsInRaid = function() return true end
	_G.IsInGroup = function() return true end
	local chs = ns.Share.MenuChannels()
	check(chs[2] and chs[2].cmd == "/raid" and chs[3] and chs[3].cmd == "/i", "raid replaces party; instance group too: " .. tostring(chs[2] and chs[2].cmd))
	-- context from a Simple search: "nearest innkeeper" reads as the Advanced line would
	local line = ns.Share.Line({ npcID = 1, name = "Innkeeper Allison" }, E.ToAdvanced("nearest innkeeper"))
	check(line and line:match("^Nearby innkeeper: Innkeeper Allison"), "Simple context: " .. tostring(line))
	_G.IsInGroup, _G.IsInRaid, _G.IsInGuild, _G.UnitIsPlayer, _G.UnitIsUnit, _G.UnitName, _G.LE_PARTY_CATEGORY_INSTANCE, _G.LE_PARTY_CATEGORY_HOME = unpack(saved, 1, 8)
	UI:Hide(); FlushAll()
end)

-- (0.54.1, the player's call: "we don't need .simple and .advanced anymore; we just start simple and have it switch to
-- advanced when syntax used") one mode: no .advanced, .simple or their other names; Advanced for good, saved from
-- before, dropped at load; .help in plain sentences, .help advanced the commands and the syntax
Run("one mode: no .advanced or .simple", function()
	E.Set(true)
	for _, name in ipairs({ "advanced", "hardmode", "hard", "simple", "easymode", "easy" }) do
		check(ns:FindCommand(name) == nil, "no ." .. name)
	end
	-- a saved Advanced-for-good from before: dropped as the addon loads
	local db = ns.db
	TerminalDB = { easyMode = false, advancedAsked = true }
	local ef = T.ef
	ef:GetScript("OnEvent")(ef, "ADDON_LOADED", "Terminal")
	check(TerminalDB.easyMode == nil and TerminalDB.advancedAsked == nil and E.On(), "Advanced for good, from before: Simple now")
	TerminalDB = db
	ns.db = db
	-- .help: plain sentences (no ">"), .help advanced the commands and the syntax
	local help = ns.commands.help.run("", ns)
	check(help[1]:find("type the name of anything", 1, true) and not table.concat(help, " "):find("lvl:", 1, true)
		and not table.concat(help, " "):find(">", 1, true), ".help: plain sentences")
	help = ns.commands.help.run("advanced", ns)
	check(help[1] == "Terminal commands:" and table.concat(help, " "):find("lvl:", 1, true), ".help advanced: the commands and the syntax")
end)
