-- (the 1.14.0 review of Core, UI and Apps) .theme reset, .bind, errors kept for .report, names in traces, blocked calls,
-- the first keys per character, .help in a window, .forget <alt>
local T = ...
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local L, D, SV = ns.L, ns.Debug, ns.Saved

local function Traced(text)
	for i = 1, #D.trace do if D.trace[i].msg:find(text, 1, true) then return D.trace[i].msg end end
end
local function Empty(t) for i = #t, 1, -1 do t[i] = nil end end

io.write("[core-ui: .theme reset keeps what isn't the look; the panel's button asks]\n")
do
	local Th, O = ns.Theme, ns.Options
	local was = ns.db.theme
	local behaviour = { hints = false, mailWarn = false, thankBuffs = true, minimapHide = false, syntax = false, suggest = false, keepSession = true,
		waypoints = "pin", zenDim = 0.3 }
	local function Set()
		ns.db.theme = nil
		local t = Th.Get()
		for k, v in pairs(behaviour) do t[k] = v end
		Th.ApplyPreset("dracula")
		Th.Set("width", 800); Th.Set("rows", 14); Th.Set("font", "arial"); Th.Set("fzfGlow", "off")
	end
	Set()
	ns:FindCommand("theme").run("reset")
	local t = Th.Get()
	check(t.preset == "forever" and t.bg == Th.DEFAULTS.bg and t.font == Th.DEFAULTS.font and t.width == 640 and t.rows == 10
		and t.fzfGlow == Th.DEFAULTS.fzfGlow, ".theme reset: the look is the default's")
	check(Th.MatchPreset(t) == "forever", "...every colour of it")
	local lost = {}
	for k, v in pairs(behaviour) do if t[k] ~= v then lost[#lost + 1] = k end end
	check(#lost == 0, "...and what Terminal does stays as set: " .. table.concat(lost, ", "))
	-- the options panel's button is every setting's: a first click only asks
	Set()
	local said, realPrint = nil, ns.Print
	ns.Print = function(_, s) said = s end
	local click = O.resetButton.scripts.OnClick
	click(O.resetButton)
	check(Th.Get().preset == "dracula" and O.resetButton:GetText() == L["Reset all settings?"] and not said, "the button asks first")
	FlushAll() -- (left alone: not asked any more)
	check(O.resetButton:GetText() == L["Reset to defaults"], "...a few seconds later it's itself again")
	click(O.resetButton)
	check(Th.Get().preset == "dracula", "...and asks again")
	click(O.resetButton)
	check(Th.Get().preset == "forever" and Th.Get().hints == true and said, "clicked twice: everything reset, and said")
	FlushAll()
	ns.Print = realPrint
	ns.db.theme = was
	Th.Changed()
end

io.write("[core-ui: .bind says what it would take]\n")
do
	local was = { set = _G.SetBinding, act = _G.GetBindingAction, key = _G.GetBindingKey, name = _G.BINDING_NAME_MOVEFORWARD }
	local keys = { W = "MOVEFORWARD", ["`"] = "TERMINAL_TOGGLE" }
	_G.BINDING_NAME_MOVEFORWARD = "Move Forward"
	_G.SetBinding = function(k, a) keys[k] = a return true end
	_G.GetBindingAction = function(k) return keys[k] or "" end
	_G.GetBindingKey = function(a)
		local out = {}
		for k, v in pairs(keys) do if v == a then out[#out + 1] = k end end
		table.sort(out)
		return unpack(out)
	end
	local bind = ns:FindCommand("bind").run
	local out = table.concat(bind("w"), "\n")
	check(keys.W == "MOVEFORWARD" and out:find("Move Forward", 1, true) and out:find(".bind W", 1, true), "a key in use: what would lose it, nothing taken: " .. out)
	out = table.concat(bind("e"), "\n")
	check(keys.E == nil and out:find("type with", 1, true), "a letter alone: said, not taken: " .. out)
	bind("w")
	check(keys.W == "MOVEFORWARD", "another key asked about meanwhile: asked again")
	out = table.concat(bind("W"), "\n")
	check(keys.W == "TERMINAL_TOGGLE" and out:find("bound to W", 1, true), "the same line again binds it")
	check(out:find("`", 1, true), "...and says which key still opens it too: " .. out)
	bind("space")
	check(keys.SPACE == nil, "Space alone: asked")
	bind("shift-5")
	check(keys["SHIFT-5"] == nil, "Shift with a digit types too: asked")
	bind("shift+ctrl+f")
	check(keys["CTRL-SHIFT-F"] == "TERMINAL_TOGGLE", "ctrl+shift+f, any order, + or -: the game's CTRL-SHIFT-F")
	bind("ctrl-+")
	check(keys["CTRL-+"] == "TERMINAL_TOGGLE", "Ctrl with the + key")
	bind("f9")
	check(keys.F9 == "TERMINAL_TOGGLE", "a free key that types nothing: bound at once")
	_G.SetBinding, _G.GetBindingAction, _G.GetBindingKey, _G.BINDING_NAME_MOVEFORWARD = was.set, was.act, was.key, was.name
end

io.write("[core-ui: the first keys, for a character with its own key bindings too]\n")
do
	local was = { set = _G.SetBinding, act = _G.GetBindingAction, key = _G.GetBindingKey, cur = _G.GetCurrentBindingSet, guid = _G.UnitGUID,
		t = ns.db.bindingTerminal, a = ns.db.bindingAdvancedOnce, chars = ns.db.bindingChars, print = ns.Print }
	local keys, set, guid, said = {}, 1, "Player-9-ONE", {}
	_G.SetBinding = function(k, a) keys[k] = a return true end
	_G.GetBindingAction = function(k) return keys[k] or "" end
	_G.GetBindingKey = function(a) for k, v in pairs(keys) do if v == a then return k end end end
	_G.GetCurrentBindingSet = function() return set end
	_G.UnitGUID = function() return guid end
	ns.Print = function(_, s) said[#said + 1] = s end
	ns.db.bindingTerminal, ns.db.bindingAdvancedOnce, ns.db.bindingChars = nil, nil, nil
	ns.FirstBindings()
	check(keys["`"] == "TERMINAL_TOGGLE" and keys["ALT-`"] == "TERMINAL_ADVANCED_ONCE" and #said == 1, "the account's keys: bound once, said")
	-- a second character, on its own key bindings, which Terminal never touched
	keys, set, guid, said = {}, 2, "Player-9-TWO", {}
	ns.FirstBindings()
	check(keys["`"] == "TERMINAL_TOGGLE" and keys["ALT-`"] == "TERMINAL_ADVANCED_ONCE" and #said == 1, "a character with its own key bindings gets them too")
	-- it lets go of the key: not bound again, said once that none opens it
	keys, said = {}, {}
	ns.FirstBindings()
	check(next(keys) == nil and #said == 0, "its key let go: not bound again, and nothing more said")
	-- a character on the account's keys with none for Terminal (let go there): said once, nothing bound
	set, guid = 1, "Player-9-SIX"
	ns.FirstBindings(); ns.FirstBindings()
	check(next(keys) == nil and #said == 1 and said[1]:find("/term .bind", 1, true), "no key opens it: said once a character: " .. #said)
	-- first met on a character with its own keys: the account's still to do
	ns.db.bindingTerminal, ns.db.bindingAdvancedOnce, ns.db.bindingChars = nil, nil, nil
	keys, set, guid = {}, 2, "Player-9-TWO"
	ns.FirstBindings()
	keys, set, guid = {}, 1, "Player-9-ONE"
	ns.FirstBindings()
	check(keys["`"] == "TERMINAL_TOGGLE", "a character with its own first: the account's keys are still bound on the next")
	_G.SetBinding, _G.GetBindingAction, _G.GetBindingKey, _G.GetCurrentBindingSet, _G.UnitGUID = was.set, was.act, was.key, was.cur, was.guid
	ns.db.bindingTerminal, ns.db.bindingAdvancedOnce, ns.db.bindingChars, ns.Print = was.t, was.a, was.chars, was.print
end

io.write("[core-ui: Terminal's own errors, for .report]\n")
do
	local said, nudged, wasNudge, wasPrint, wasShow = {}, 0, ns.Report.Nudge, ns.Print, ns.ShowText
	ns.Print = function(_, s) said[#said + 1] = tostring(s) end
	ns.Report.Nudge = function() nudged = nudged + 1 end
	Empty(D.errors)
	local cmd = { name = "zzfail", run = function() error("zz broke") end }
	ns.commands.zzfail = cmd
	local results = UI.results
	UI.results = { { name = ".zzfail", kind = "zz", staysOpen = true, activate = function() error("zz row broke") end } }
	UI:Activate(1)
	UI.results = results
	check(said[1] and said[1]:find("zz row broke", 1, true) and #D.errors == 1 and nudged == 1, "a row's action failing: said, kept, pointed to .report")
	check(type(D.errors[1].stack) == "string", "...with where it came from")
	local job = { ms = 0, co = coroutine.create(function() error("zz search broke") end) }
	local stop = rawget(_G, "debugprofilestop")
	_G.debugprofilestop = stop or function() return 0 end
	UI:StepSearch(job)
	_G.debugprofilestop = stop
	check(#D.errors == 2 and D.errors[2].msg:find("zz search broke", 1, true) and said[2]:find("Search error", 1, true), "a search failing: too")
	-- an alias running a command that fails
	local aliases = ns.db.aliases
	ns.commands.alias.run("zzal .zzfail")
	local out = ns:FindCommand("zzal").run("")
	check(type(out) == "table" and #out == 0 and #D.errors == 3 and said[#said]:find("zz broke", 1, true), "an alias's command failing: said once, kept")
	ns.commands.unalias.run("zzal")
	ns.db.aliases = aliases
	ns:Caught(L["Error: %s"], D.errors[1].msg)
	check(#D.errors == 3 and D.errors[3].msg:find("zz row broke", 1, true) and D.errors[3].times == 2, "the same again: counted, the newest")
	for i = 1, 9 do ns:Caught(L["Error: %s"], "zz " .. i) end
	check(#D.errors == 5, "the last few only")
	ns:Caught(L["Error: %s"], "zz last", "UI/Activate.lua:1: in function\nline 2")
	local text = table.concat(ns.Report.Lines({}), "\n")
	check(text:find("Errors Terminal caught, newest first:\n  zz last\n    UI/Activate.lua:1: in function\n    line 2\n  zz 9", 1, true), ".report holds them: " .. text)
	check(table.concat(D.Report(), "\n"):find("  zz last\n", 1, true), ".debug log too")
	ns:FindCommand("debug").run("clear")
	check(#D.errors == 0, ".debug clear forgets them")
	ns.commands.zzfail = nil
	ns.Report.Nudge, ns.Print, ns.ShowText = wasNudge, wasPrint, wasShow
end

io.write("[core-ui: nobody's name in a trace]\n")
do
	Empty(D.trace)
	local SO, SH = ns.Social, ns.Share
	local was = { tell = rawget(_G, "ChatFrame_SendTell"), party = rawget(_G, "C_PartyInfo"), send = rawget(_G, "SendChatMessage"), to = UI.sendTo }
	_G.ChatFrame_SendTell = function() end
	_G.C_PartyInfo = { InviteUnit = function() end }
	local friend = { kind = "friends", name = "Zzfriend Smith", whisperTo = "Zzfriend Smith" }
	SO.Whisper(friend); SO.Invite(friend)
	-- a search result sent to someone: the row's named, never who
	UI.sendTo = { chat = "WHISPER", target = "Zztarget", label = "whisper Zztarget" }
	-- (the spec's step after the game's press)
	local spec
	for i = 1, 60 do
		local n, v = debug.getupvalue(UI.Activate, i)
		if not n then break end
		if n == "SecureView" then spec = v end
	end
	check(spec ~= nil, "(the send's step found)")
	local after
	for i = 1, 60 do
		local n, v = debug.getupvalue(spec or function() end, i)
		if not n then break end
		if n == "SentAfter" then after = v end
	end
	if after then after({ kind = "items", name = "Linen Cloth" }); after(friend) end
	check(after and Traced("share: the game sent Linen Cloth to WHISPER") and Traced("share: the game sent (a person) to WHISPER"), "a line sent: the row and the channel's kind")
	UI.sendTo = was.to
	-- fuzzy finding's hand-off
	UI:Open("")
	UI:FuzzyPop(friend, true)
	check(Traced("fuzzy find: (a person)"), "a person picked in fuzzy finding")
	UI.popTarget = nil
	UI:Hide(); FlushAll()
	-- the row menu's line to someone, and every result sent to them
	UI:Open("hearth"); FlushAll()
	UI:ShowRowMenu(1, true)
	local menu
	for i = 1, 60 do
		local n, v = debug.getupvalue(UI.MenuKey, i)
		if n == "menu" then menu = v end
	end
	check(menu and menu.lines and menu.lines[1], "(the menu's lines found)")
	local line = menu.lines[1]
	line.item = { label = "Whisper to target (Zztarget)", toChat = true, run = function() end }
	line.fs:SetText(line.item.label)
	menu.keySel = 1
	UI:MenuKey(_G.TerminalFrame, "ENTER")
	check(Traced("menu: Enter on line 1 (a line to chat)"), "the row menu's line to someone: said as one")
	UI:Hide(); FlushAll()
	_G.SendChatMessage = function() end
	SH.SendAll({ { kind = "items", key = 1, name = "Linen Cloth" } }, { chat = "WHISPER", target = "Zztarget", label = "whisper Zztarget" }, "linen")
	FlushAll()
	check(Traced("lines to WHISPER"), "every result sent: the channel's kind")
	-- a filter failing on their row
	ns.Filters.Parse("lvl:20")
	ns.Filters.Pass(friend, { function() error("boom") end })
	check(Traced("(row (a person))"), "a filter failing on a person's row")
	-- /who, mail, a reply about a shared quest
	local row = SO.WhoAskRow("zzwhoname")
	row.after(row)
	local pending = ns.Mail.OnSend
	pending("Zzmailto", "Hi"); ns.Mail.SendConfirming(); ns.Mail.SendCancelled()
	FlushAll()
	local bad = {}
	for _, l in ipairs(D.trace) do if ns.Lower(l.msg):find("zz[ftwm]") then bad[#bad + 1] = l.msg end end
	check(#D.trace > 5 and #bad == 0, "nobody's name in the trace: " .. table.concat(bad, " / "))
	_G.ChatFrame_SendTell, _G.C_PartyInfo, _G.SendChatMessage = was.tell, was.party, was.send
	Empty(D.trace)
end

io.write("[core-ui: blocked calls: Terminal's own kept, and named in .report]\n")
do
	local realPrint, nudge, count, others = ns.Print, ns.Report.Nudge, D.count, D.others
	ns.Print, ns.Report.Nudge = function() end, function() end
	Empty(D.events)
	local function Fire(addon, fn) D.frame.scripts.OnEvent(D.frame, "ADDON_ACTION_BLOCKED", addon, fn) end
	Fire("Terminal", "ZzOurs()")
	for i = 1, 40 do Fire("SomeoneElse" .. i, "Theirs" .. i .. "()") end
	check(D.Newest() and D.Newest().func == "ZzOurs()", "40 of other addons' after it: Terminal's own still there")
	check(#D.events == 30, "...the list no longer than it was: " .. #D.events)
	check(table.concat(ns.Report.Lines({}), "\n"):find("(newest: ZzOurs())", 1, true), ".report names Terminal's own, not the last addon's")
	Fire("Terminal", "ZzOurs()")
	check(D.Newest().times == 2, "the same again with another's in between: counted on its record")
	Empty(D.events)
	D.count, D.others, ns.Print, ns.Report.Nudge = count, others, realPrint, nudge
end

io.write("[core-ui: .help advanced and .filters in a window]\n")
do
	local CB, said, chat, combat = ns.CopyBox, {}, _G.DEFAULT_CHAT_FRAME, _G.InCombatLockdown
	_G.DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) said[#said + 1] = m end }
	_G.InCombatLockdown = function() return true end -- (it opens in a fight too: nothing secure in it)
	for _, c in ipairs({ { "help", "advanced", "Terminal commands:" }, { "filters", "", "Search filters (" } }) do
		said = {}
		ns:Output(ns:FindCommand(c[1]).run(c[2]))
		check(#said == 1 and said[1]:find("window", 1, true) and CB.frame:IsShown() and CB.Text():find(c[3], 1, true) == 1,
			"." .. c[1] .. ": the window, one line in chat: " .. #said)
		CB.edit.focused = nil
		FlushAll()
		check(not CB.edit.focused, "...the keys left to the game")
		CB.Hide()
	end
	_G.InCombatLockdown = combat
	-- Simple mode's few sentences stay in chat
	local easy = ns.db.easyMode
	ns.db.easyMode = true
	said = {}
	ns:Output(ns:FindCommand("help").run(""))
	check(#said > 3 and not CB.frame:IsShown(), "Simple mode's .help stays in chat")
	ns.db.easyMode = easy
	_G.DEFAULT_CHAT_FRAME = chat
end

io.write("[core-ui: .forget <alt>: every record of that character, never yours]\n")
do
	local guid, was = _G.UnitGUID, {}
	_G.UnitGUID = function() return "Player-9-ME" end
	for _, k in ipairs(SV.BY_CHARACTER) do was[k] = ns.db[k] end
	was.xpForgotten = ns.db.xpForgotten
	ns.db.xpForgotten = nil
	-- (every group's per-character keys are in the list: a store told by GUIDs, as each is written)
	for _, k in ipairs(SV.BY_CHARACTER) do check(SV.KEY[k] ~= nil, "a cache key: " .. k) end
	local function Fill()
		for _, k in ipairs(SV.BY_CHARACTER) do
			ns.db[k] = {}
			for _, g in ipairs({ "ME", "WARR", "MAGE" }) do ns.db[k]["Player-9-" .. g] = { v = 2, b = { X = "Y" }, mails = {}, nodes = {} } end
		end
		local names = { ME = "Plamen Me", WARR = "Plamen Warr", MAGE = "Plamen Mage" }
		-- (named by one store only: no mailbox opened there, so none of its auctions was found before)
		for g, n in pairs(names) do ns.db.keybindsByChar["Player-9-" .. g].name = n end
	end
	local function Left(g)
		local n = 0
		for _, k in ipairs(SV.BY_CHARACTER) do if ns.db[k]["Player-9-" .. g] then n = n + 1 end end
		return n
	end
	Fill()
	local all, forget = #SV.BY_CHARACTER, ns:FindCommand("forget")
	local out = forget.run("plamen me")
	check(Left("ME") == all and out[1]:find("No alt", 1, true), "your own name: nothing dropped, said why")
	out = forget.run("plamen")
	check(Left("WARR") == all and Left("MAGE") == all and out[1]:find("No alt", 1, true), "a first name two alts share: neither dropped")
	out = forget.run("Plamen Warr")
	check(Left("WARR") == 0 and out[1]:find("Forgot", 1, true), "an alt named by one record alone: every record gone, " .. Left("WARR") .. " left")
	check(Left("MAGE") == all and Left("ME") == all, "...and nobody else's")
	check(ns.db.xpForgotten and ns.db.xpForgotten["plamen warr"], "...nor listed again as one to log in on")
	ns.db.lockouts["Player-9-MAGE"].name, ns.db.lockouts["Player-9-MAGE"].realm = "Plamen Mage", "Forever"
	local names = SV.AltNames()
	check(#names == 1 and names[1] == "Plamen Mage", "the choices: each alt once, never you: " .. table.concat(names, ", "))
	_G.UnitGUID = function() return nil end
	forget.run("plamen mage")
	check(Left("MAGE") == all, "the game not saying who you are: nothing dropped")
	_G.UnitGUID = function() return "Player-9-ME" end
	forget.run("plamen mage-forever")
	check(Left("MAGE") == 0, "by name-realm")
	for _, k in ipairs(SV.BY_CHARACTER) do ns.db[k] = was[k] end
	ns.db.xpForgotten = was.xpForgotten
	_G.UnitGUID = guid
	for _, id in ipairs({ "experience", "lockouts", "flight", "mail", "auctions", "recipes", "missing", "professions", "durability" }) do ns:Changed(id) end
end
