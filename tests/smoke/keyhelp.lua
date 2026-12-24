-- The keybinding helper (1.13.4, the player's pick): what each action button holds on its binding's row, the keys
-- nothing is bound to (is:free), what a key does (bind:), actions with no key (is:unbound), spells on your bars no key
-- presses (@spell is:nokey); "free keys", "what's on f", "spells on my bars without a key" (Providers/Keybinds.lua).
local T = ...
local ns, check = T.ns, T.check
local K, L, F = ns.Keybinds, ns.L, ns.Filters

io.write("[keyhelp: free keys, what a key does, spells with no key]\n")

-- the game as the tests have it: F and Ctrl-F bound (the world map, a button), Action Button 1 on 1 holding Fireball,
-- Action Button 2 holding Frostbolt with no key, a bottom-left button holding a macro casting Blink
local BOUND = { F = "TOGGLEWORLDMAP", ["CTRL-F"] = "ACTIONBUTTON1", ["1"] = "ACTIONBUTTON1" }
local BINDS = {
	{ "TOGGLEWORLDMAP", "BINDING_HEADER_INTERFACE", "F" },
	{ "ACTIONBUTTON1", "BINDING_HEADER_ACTIONBAR", "CTRL-F", "1" },
	{ "ACTIONBUTTON2", "BINDING_HEADER_ACTIONBAR" },
	{ "MULTIACTIONBAR1BUTTON1", "BINDING_HEADER_MULTIACTIONBAR" },
}
local SLOTS = { [1] = { "spell", 133 }, [2] = { "spell", 116 }, [61] = { "macro", 0 } }
local NAMES = { [133] = "Fireball", [116] = "Frostbolt", [1953] = "Blink", [10] = "Blizzard" }
local was, NAMES_KEPT = {}, {}
for _, k in ipairs({ "GetBindingKey", "GetBindingAction", "GetNumBindings", "GetBinding", "GetBindingText", "HasAction",
	"GetActionInfo", "GetActionText", "GetMacroIndexByName", "GetMacroBody", "ActionButton1", "ActionButton2",
	"MultiBarBottomLeftButton1", "MultiBarBottomLeft", "BINDING_NAME_TOGGLEWORLDMAP", "BINDING_NAME_ACTIONBUTTON1",
	"BINDING_NAME_ACTIONBUTTON2", "BINDING_NAME_MULTIACTIONBAR1BUTTON1", "BINDING_HEADER_INTERFACE", "BINDING_HEADER_ACTIONBAR",
	"BINDING_HEADER_MULTIACTIONBAR" }) do
	was[k] = rawget(_G, k)
	NAMES_KEPT[#NAMES_KEPT + 1] = k -- (put back after, nil ones too)
end
was.gsn = C_Spell.GetSpellName
_G.GetBindingKey = function(cmd)
	local keys = {}
	for k, v in pairs(BOUND) do if v == cmd then keys[#keys + 1] = k end end
	table.sort(keys)
	return keys[1], keys[2]
end
_G.GetBindingAction = function(key) return BOUND[key] or "" end
_G.GetNumBindings = function() return #BINDS end
_G.GetBinding = function(i) local b = BINDS[i]; return b[1], b[2], b[3], b[4] end
_G.GetBindingText = function(k)
	local mods, base = K.Parts(k)
	return (mods.CTRL and "Ctrl-" or "") .. (mods.SHIFT and "Shift-" or "") .. (mods.ALT and "Alt-" or "") .. base
end
_G.BINDING_NAME_TOGGLEWORLDMAP, _G.BINDING_NAME_ACTIONBUTTON1 = "Toggle World Map", "Action Button 1"
_G.BINDING_NAME_ACTIONBUTTON2, _G.BINDING_NAME_MULTIACTIONBAR1BUTTON1 = "Action Button 2", "Bottom Left Action Button 1"
_G.BINDING_HEADER_INTERFACE, _G.BINDING_HEADER_ACTIONBAR, _G.BINDING_HEADER_MULTIACTIONBAR = "Interface", "Action Bar", "Multi-Action Bar"
_G.HasAction = function(slot) return SLOTS[slot] ~= nil end
_G.GetActionInfo = function(slot) local s = SLOTS[slot] if s then return s[1], s[2], s[1] == "macro" and "spell" or nil end end
_G.GetActionText = function(slot) if slot == 61 then return "Blinky" end end
_G.GetMacroIndexByName = function(n) return n == "Blinky" and 3 or 0 end
_G.GetMacroBody = function(i) return i == 3 and "/cast [mod:shift] Blizzard\n/cast Blink" or nil end
C_Spell.GetSpellName = function(id) return NAMES[id] or was.gsn(id) end
_G.ActionButton1 = { action = 1, bindingAction = "ACTIONBUTTON1" }
_G.ActionButton2 = { action = 2, bindingAction = "ACTIONBUTTON2" }
_G.MultiBarBottomLeftButton1 = { action = 61, bindingAction = "MULTIACTIONBAR1BUTTON1" }
local barShown = true
_G.MultiBarBottomLeft = { IsShown = function() return barShown end }

local function Fresh()
	T.Fire("UPDATE_BINDINGS")
	ns:Changed("keybinds")
end
local function Rows()
	Fresh()
	local out = {}
	for _, e in ipairs(ns:GetEntries(ns.providers.keybinds)) do out[e.key] = e end
	return out
end
local function Names(rows)
	local out = {}
	for _, e in ipairs(rows) do out[#out + 1] = tostring(e.name) end
	return table.concat(out, ", ")
end

local ok, err = pcall(function()
	do -- keys as their parts
		check(K.KeyIs("CTRL-F", "f") and K.KeyIs("F", "f") and K.KeyIs("CTRL-F", "ctrl-f") and not K.KeyIs("F", "ctrl-f")
			and not K.KeyIs("CTRL-SHIFT-F", "ctrl-f") and K.KeyIs("CTRL-G", "g"), "bind:f any modifier; bind:ctrl-f exactly")
	end

	do -- an action button's row says what its button holds
		local r = Rows()
		local b1, b2, bl = r.ACTIONBUTTON1, r.ACTIONBUTTON2, r.MULTIACTIONBAR1BUTTON1
		check(b1 and b1.detail:find("Fireball", 1, true) and b1.detail:find("Ctrl-F", 1, true), "Action Button 1: its keys and Fireball: " .. tostring(b1 and b1.detail))
		check(b2 and b2.detail:find("Frostbolt", 1, true) and b2.unbound and not b1.unbound, "Action Button 2: no key, Frostbolt: " .. tostring(b2 and b2.detail))
		check(bl and bl.detail:find("Blinky", 1, true), "a macro's name: " .. tostring(bl and bl.detail))
		check(T.UI:Search("@keybind fireball")[1].key == "ACTIONBUTTON1", "found by what its button holds")
	end

	do -- the free keys
		local r = Rows()
		check(r["free:Q"] and r["free:CTRL-Q"] and r["free:F1"] and not r["free:F"] and not r["free:CTRL-F"] and not r["free:1"],
			"free keys listed, bound ones not")
		check(r["free:CTRL-Q"].name == "Ctrl-Q" and r["free:CTRL-Q"].detail == L["free"], "named as the game writes it: " .. r["free:CTRL-Q"].name)
		local plain = ns.providers.keybinds.plain(ns.providers.keybinds, ns:GetEntries(ns.providers.keybinds))
		local anyFree = false
		for _, e in ipairs(plain) do if e.free then anyFree = true end end
		check(not anyFree and #plain >= 5, "plain searches: the actions only")
		local enter, shift = ns.Easy.Verbs(r["free:Q"])
		check(enter == L["quick keybind mode"] and shift == nil, "a free key's Enter: Quick Keybind Mode")
		check(r["free:Q"].secure ~= nil and r["free:Q"].isOpen(r["free:Q"]) == false, "always pressed")
		local free = T.UI:Search("@keybind is:free ctrl")
		local allCtrl = #free > 10
		for _, e in ipairs(free) do if not e.free or not e.name:find("^Ctrl%-") then allCtrl = false end end
		check(allCtrl, "@keybind is:free ctrl: the free Ctrl keys: " .. #free)
	end

	do -- a plain search and the warm-up never make the free keys; naming the list does, at once
		local p, freeWas, asks = ns.providers.keybinds, K.Free, 0
		K.Free = function(k) asks = asks + 1 return freeWas(k) end
		local easy = ns.db.easyMode
		ns.db.easyMode = false
		Fresh()
		local world = T.UI:Search("world map")
		check(Names(world):find("Toggle World Map", 1, true) and asks == 0, "a plain search: the actions, no key looked at: " .. asks)
		check(#T.UI:Search("@keybind is:free ctrl") > 10 and asks == #K.MODS * #K.KEYS, "@keybind is:free right after: found: " .. asks)
		T.UI:Search("@keybind is:free shift")
		check(asks == #K.MODS * #K.KEYS, "made once: " .. asks)
		check(Names(T.UI:Search("@keybind bind:q")):find("Ctrl-Q", 1, true) ~= nil, "bind:q: its free keys")
		-- (a key bound since: gone from them)
		BOUND["CTRL-Q"] = "TOGGLEWORLDMAP"
		Fresh()
		local onQ = Names(T.UI:Search("@keybind is:free q"))
		check(onQ:find("Shift-Q", 1, true) and not onQ:find("Ctrl-Q", 1, true), "a key bound since isn't free: " .. onQ)
		BOUND["CTRL-Q"] = nil
		Fresh()
		ns.db.easyMode = easy
		K.Free = freeWas
	end

	do -- a bar changed: only the buttons' rows are made again, no binding read again
		Fresh()
		ns:GetEntries(ns.providers.keybinds)
		local reads, get = 0, _G.GetBinding
		_G.GetBinding = function(i) reads = reads + 1 return get(i) end
		local before = {}
		for _, e in ipairs(ns:GetEntries(ns.providers.keybinds)) do before[e.key] = e end
		local slotWas = SLOTS[2]
		SLOTS[2] = { "spell", 1953 }
		ns.providers.keybinds._collectedAt = -100 -- (past the list's guard)
		T.Fire("ACTIONBAR_SLOT_CHANGED", 2)
		local after = {}
		for _, e in ipairs(ns:GetEntries(ns.providers.keybinds)) do after[e.key] = e end
		check(reads == 0 and after.ACTIONBUTTON2 ~= before.ACTIONBUTTON2 and after.ACTIONBUTTON2.detail:find("Blink", 1, true)
			and before.ACTIONBUTTON2.detail:find("Frostbolt", 1, true) and after.ACTIONBUTTON1 == before.ACTIONBUTTON1,
			"a slot changed: its button's row alone: " .. reads .. " / " .. tostring(after.ACTIONBUTTON2.detail))
		check(T.UI:Search("@keybind blink")[1].key == "ACTIONBUTTON2" and #T.UI:Search("@keybind frostbolt is:unbound") == 0,
			"found by what it holds now, not by what it held")
		-- a binding changed: read again
		SLOTS[2] = slotWas
		BINDS[3][3] = "K"
		Fresh()
		local r = Rows()
		check(reads > 0 and r.ACTIONBUTTON2.detail:find("K", 1, true) and not r.ACTIONBUTTON2.unbound, "a key changed: read again: " .. r.ACTIONBUTTON2.detail)
		BINDS[3][3] = nil
		_G.GetBinding = get
		Fresh()
	end

	do -- bind: and is:unbound
		Fresh()
		-- (and which of F's other keys are still free: "what's on f" says Shift-F and Alt-F are)
		local onF = Names(T.UI:Search("@keybind bind:f"))
		check(onF:find("Toggle World Map", 1, true) and onF:find("Action Button 1", 1, true) and onF:find("Shift-F", 1, true)
			and onF:find("Alt-F", 1, true) and not onF:find("Ctrl-Q", 1, true), "bind:f: F and Ctrl-F, Shift-F and Alt-F free: " .. onF)
		check(Names(T.UI:Search("@keybind bind:ctrl-f")) == "Action Button 1", "bind:ctrl-f: exactly")
		local un = T.UI:Search("@keybind is:unbound")
		local names = Names(un)
		check(names:find("Action Button 2", 1, true) and not names:find("Toggle World Map", 1, true) and not names:find("Ctrl-Q", 1, true),
			"is:unbound: actions with no key (not free keys): " .. names)
	end

	do -- spells on your bars no key presses
		Fresh()
		local function Spell(n) return { kind = "spells", name = n } end
		check(K.NoKey(Spell("Frostbolt")) and not K.NoKey(Spell("Fireball")), "Frostbolt on an unkeyed button; Fireball keyed")
		check(K.NoKey(Spell("Blink")) and K.NoKey(Spell("Blizzard")), "a macro's spells count: every one it casts")
		check(not K.NoKey(Spell("Arcane Missiles")), "a spell on no bar isn't one (is:unplaced says that)")
		check(not K.NoKey({ kind = "spells", name = "Frostbolt", passive = true }), "never a passive")
		BOUND["SHIFT-2"] = "SPELL Frostbolt"
		Fresh()
		check(not K.NoKey(Spell("Frostbolt")), "bound itself: has a key")
		BOUND["SHIFT-2"] = nil
		BOUND["CTRL-1"] = "MULTIACTIONBAR1BUTTON1"
		Fresh()
		check(not K.NoKey(Spell("Blink")), "its macro's button keyed: has a key")
		BOUND["CTRL-1"] = nil
		barShown = false
		Fresh()
		check(not K.NoKey(Spell("Blink")), "a bar switched off doesn't count")
		barShown = true
		Fresh()
		check(F.Pass(Spell("Frostbolt"), { F.Parse("is:nokey") }) and not F.Pass(Spell("Fireball"), { F.Parse("is:nokey") }), "is:nokey")
		-- (review 1.13.11) the buttons read once for every spell row asked, not once a row
		local asks, has = 0, _G.HasAction
		_G.HasAction = function(slot) asks = asks + 1 return has(slot) end
		Fresh()
		for _ = 1, 20 do K.NoKey(Spell("Frostbolt")) end
		_G.HasAction = has
		check(asks > 0 and asks <= #K.BARS * 12, "is:nokey over 20 rows: the bars read once: " .. asks)
	end

	do -- the questions
		local function Line(text) local q = K.Question(text) return q and K.Line(q) end
		check(Line("free keys") == "@keybind is:free sort:list " and Line("free ctrl keys") == "@keybind is:free ctrl sort:list "
			and Line("which keys are free") == "@keybind is:free sort:list ", "free keys: " .. tostring(Line("free ctrl keys")))
		check(Line("whats on f") == "@keybind bind:f " and Line("what's on ctrl-f") == "@keybind bind:ctrl-f "
			and Line("what does shift 2 do") == "@keybind bind:shift-2 " and Line("what is bound to alt f5") == "@keybind bind:alt-f5 "
			and Line("whats on a") == "@keybind bind:a ", "what a key does: " .. tostring(Line("what's on ctrl-f")))
		check(Line("spells on my bars without a key") == "@spell is:nokey sort:list " and Line("spells with no keybind") == "@spell is:nokey sort:list "
			and Line("frost spells without a hotkey") == "@spell is:nokey frost sort:list ", "spells with no key: " .. tostring(Line("frost spells without a hotkey")))
		check(K.Question("open keybinds") == nil and K.Question("open my keybindings") == nil, "(review 1.13.11) open keybinds: not free keys")
		check(Line("unbound keybinds") == "@keybind is:unbound sort:list " and Line("unbound actions") == "@keybind is:unbound sort:list "
			and Line("unbound keys") == "@keybind is:free sort:list ", "unbound actions: is:unbound; unbound keys: free ones")
		check(K.Question("what does shift enter do") == nil and K.Question("whats on sale") == nil and K.Question("free stuff") == nil
			and K.Question("spells not on my bars") == nil, "not its questions: Terminal's own keys, other words")
		local top = ns.Questions.Ranked("what does ctrl 2 do")[1]
		check(top and top.a.id == "Keybinds", "a game key: this question, over the how-to help: " .. tostring(top and top.a.id))
		top = ns.Questions.Ranked("what does shift enter do")[1]
		check(top and top.a.id == "HowTo", "Terminal's own key: the how-to help's: " .. tostring(top and top.a.id))
		check(K.Footer({ on = "CTRL-F" }) == L["What %s does"]:format("Ctrl-F") and K.None({ free = {} })[1].name == L["Every key like that is bound"],
			"footer and none")
	end
end)

for _, k in ipairs(NAMES_KEPT) do _G[k] = was[k] end
C_Spell.GetSpellName = was.gsn
Fresh()
check(ok, "keyhelp tests ran: " .. tostring(err))
