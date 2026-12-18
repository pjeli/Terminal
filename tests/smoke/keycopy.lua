-- Copying keybinds between characters (1.13.9, the player's pick): each character's keybinds kept when they change;
-- "copy keybinds from <name>" lists what differs, Enter copies one, the top row all of them (yours kept first);
-- "undo keybind copy" puts yours back (Providers/Keybinds.lua's ns.KeybindCopy).
local T = ...
local ns, check = T.ns, T.check
local KC, L = ns.KeybindCopy, ns.L

io.write("[keycopy: keybinds copied from another character]\n")

-- the game as the tests have it: three actions, yours bound W / M, the map none; your binding set the character's
local ORDER = { "MOVEFORWARD", "TOGGLEWORLDMAP", "TOGGLEMOUNTJOURNAL" }
local KEYS = { MOVEFORWARD = { "W" }, TOGGLEWORLDMAP = { "M" }, TOGGLEMOUNTJOURNAL = {} }
local saved, combat = 0, false
local NAMES = { "GetNumBindings", "GetBinding", "SetBinding", "GetBindingKey", "GetBindingAction", "SaveBindings", "GetCurrentBindingSet", "UnitGUID", "UnitName",
	"InCombatLockdown", "BINDING_NAME_MOVEFORWARD", "BINDING_NAME_TOGGLEWORLDMAP", "BINDING_NAME_TOGGLEMOUNTJOURNAL" }
local was = {}
for _, k in ipairs(NAMES) do was[k] = rawget(_G, k) end
was.byChar, was.backup, was.print, was.boundAt = ns.db.keybindsByChar, ns.db.keybindsBackup, ns.Print, ns.Secure.boundAt
ns.Secure.boundAt = nil -- (Terminal's own Enter, bound a moment for a press: an earlier file's)
_G.GetNumBindings = function() return #ORDER end
_G.GetBinding = function(i) local c = ORDER[i] return c, "BINDING_HEADER_X", unpack(KEYS[c]) end
_G.SetBinding = function(key, command)
	for _, c in ipairs(ORDER) do
		for j = #KEYS[c], 1, -1 do if KEYS[c][j] == key then table.remove(KEYS[c], j) end end
	end
	if command then table.insert(KEYS[command], key) end
	return true
end
_G.SaveBindings = function() saved = saved + 1 end
_G.GetBindingKey = function(command) return unpack(KEYS[command] or {}) end
_G.GetBindingAction = function(key)
	for _, c in ipairs(ORDER) do for _, k in ipairs(KEYS[c]) do if k == key then return c end end end
	return ""
end
local function Bindings() -- (what the keys do now: "MOVEFORWARD=W TOGGLEWORLDMAP=M ...")
	local t = {}
	for _, c in ipairs(ORDER) do t[#t + 1] = c .. "=" .. table.concat(KEYS[c], ",") end
	return table.concat(t, " ")
end
_G.GetCurrentBindingSet = function() return 2 end
_G.UnitGUID = function() return "Player-1-0000MINE" end
_G.UnitName = function() return "Plamen", "Warr" end
_G.InCombatLockdown = function() return combat end
_G.BINDING_NAME_MOVEFORWARD, _G.BINDING_NAME_TOGGLEWORLDMAP, _G.BINDING_NAME_TOGGLEMOUNTJOURNAL = "Move Forward", "Toggle World Map", "Mount Journal"
ns.db.keybindsByChar, ns.db.keybindsBackup = {}, nil
local said = {}
ns.Print = function(_, m) said[#said + 1] = m end

local ok, err = pcall(function()
	do -- kept when they change (several changes kept once)
		T.Fire("UPDATE_BINDINGS")
		T.Fire("UPDATE_BINDINGS")
		T.FlushAll()
		local r = ns.db.keybindsByChar["Player-1-0000MINE"]
		check(r and r.name and r.b.MOVEFORWARD == "W" and r.b.TOGGLEWORLDMAP == "M" and r.b.TOGGLEMOUNTJOURNAL == "" and r.set == 2,
			"this character's keybinds kept, by name: " .. tostring(r and r.name))
	end

	-- another character's: W and Up for moving, the map on Ctrl-M, the mount journal on J, an addon's action on F7
	ns.db.keybindsByChar["Player-1-0000ALT"] = { name = "Lilo Pally", at = ns.Now() - 7200,
		b = { MOVEFORWARD = "W\tUP", TOGGLEWORLDMAP = "CTRL-M", TOGGLEMOUNTJOURNAL = "J", SOMEADDON_THING = "F7" } }
	ns.db.keybindsByChar["Player-1-0000ALT2"] = { name = "Lilo Druid", at = ns.Now(), b = { MOVEFORWARD = "W" } }
	ns.db.keybindsByChar["Player-1-0000EMPTY"] = { name = "Lilo Empty", at = ns.Now(), b = {} } -- (read before its bindings loaded)

	do -- the questions
		local function Q(text) return KC.Question(text) end
		check(Q("copy keybinds from lilo pally").name == "lilo pally" and Q("compare keybinds with lilo").name == "lilo"
			and Q("keybinds from lilo pally").name == "lilo pally" and Q("use the same keybinds as lilo") == nil, "who: what follows from/with")
		check(Q("undo keybind copy").undo and Q("restore my keybinds").undo, "undo")
		check(Q("free keys") == nil and Q("keybinds") == nil and Q("copy items from lilo") == nil, "not its own")
		check(Q("the key of karazhan") == nil and Q("key from scholomance") == nil and Q("keybinds with shift") == nil
			and Q("keybinds from lilo pally").name == "lilo pally" and Q("copy keybinds from my lilo").name == "lilo",
			"(review 1.13.11) no copy said and no character named: not its own")
		check(ns.Questions.Ranked("copy keybinds from lilo pally")[1].a.id == "KeybindCopy", "the registry gives it the line")
	end

	do -- who: one, several, none
		local rows = KC.Answer({ name = "lilo" })
		check(#rows == 2 and rows[1].pickName and rows[2].pickName, "two match: pick one")
		rows = KC.Answer({ name = "nobody" })
		check(rows[1].name == L["No keybinds kept for %s"]:format("nobody") and rows[1].detail:find("Lilo Pally", 1, true), "none: says who has some")
	end

	do -- what differs, each row copying one
		local rows, note = KC.Answer({ name = "lilo pally" })
		check(rows[1].copyAll and rows[1].name == L["Copy all %d from %s"]:format(3, "Lilo Pally"), "on top: copy all 3: " .. tostring(rows[1].name))
		local map = rows[3]
		check(map.name == "Toggle World Map" and map.detail == ns.Detail(L["%s: %s"]:format("Lilo Pally", "CTRL-M"), L["yours: %s"]:format("M")),
			"each says theirs and yours: " .. tostring(map.detail))
		check(note:find(L["%d for addons not here, left out"]:format(1), 1, true), "an addon's action not here: left out: " .. note)
		local verb = ns.Easy.Verbs(map)
		check(verb == L["copy it"] and ns.Easy.Verbs(rows[1]) == L["copy all"], "verbs")
		combat = true
		map.activate(map)
		check(KEYS.TOGGLEWORLDMAP[1] == "M" and said[#said] == L["Keybinds can't be changed in combat."], "in combat: nothing changed")
		combat = false
		local before = saved
		map.activate(map)
		check(KEYS.TOGGLEWORLDMAP[1] == "CTRL-M" and #KEYS.TOGGLEWORLDMAP == 1 and saved == before + 1, "copied: the game's binding set and saved")
		check(KC.BackupOf() and KC.BackupOf().b.TOGGLEWORLDMAP == "M", "yours kept first")
	end

	do -- (review 1.13.11) keys moved between actions aren't lost: all old keys let go first, only those still theirs
		local save = { KEYS.MOVEFORWARD, KEYS.TOGGLEWORLDMAP, KEYS.TOGGLEMOUNTJOURNAL }
		local backup = ns.db.keybindsBackup
		ns.db.keybindsBackup = nil
		-- yours: map on X; theirs: forward on X, map on Y (forward comes first in the game's order)
		KEYS.MOVEFORWARD, KEYS.TOGGLEWORLDMAP, KEYS.TOGGLEMOUNTJOURNAL = {}, { "X" }, {}
		KC.ForgetCurrent()
		local rec = { name = "Swap", b = { MOVEFORWARD = "X", TOGGLEWORLDMAP = "Y", TOGGLEMOUNTJOURNAL = "" } }
		KC.CopyAll(rec)
		check(Bindings() == "MOVEFORWARD=X TOGGLEWORLDMAP=Y TOGGLEMOUNTJOURNAL=", "copy all: X moved, not lost: " .. Bindings())
		check(KC.Undo() and Bindings() == "MOVEFORWARD= TOGGLEWORLDMAP=X TOGGLEMOUNTJOURNAL=", "undo: X back on the map: " .. Bindings())
		-- rows copied one after another from the same list (each row's "yours" out of date by then)
		local rows = KC.Answer({ name = "lilo pally" })
		KEYS.MOVEFORWARD, KEYS.TOGGLEWORLDMAP, KEYS.TOGGLEMOUNTJOURNAL = { "J" }, { "M" }, {}
		KC.ForgetCurrent()
		rows = KC.Answer({ name = "lilo pally" })
		local journal, forward
		for _, e in ipairs(rows) do
			if e.copyCommand == "TOGGLEMOUNTJOURNAL" then journal = e elseif e.copyCommand == "MOVEFORWARD" then forward = e end
		end
		journal.activate(journal) -- (J taken from forward)
		check(said[#said]:find(L["(taken from %s)"]:format("Move Forward"), 1, true), "says whose key it took: " .. tostring(said[#said]))
		forward.activate(forward) -- (its old J now the journal's: kept)
		check(Bindings() == "MOVEFORWARD=W,UP TOGGLEWORLDMAP=M TOGGLEMOUNTJOURNAL=J", "row after row: nothing lost: " .. Bindings())
		-- an action they lack (an addon not loaded there) isn't let go
		local actions = KC.Diffs({ name = "x", b = { MOVEFORWARD = "W\tUP" } })
		check(#actions == 0, "an action they don't have: yours kept")
		KC.Undo()
		KEYS.MOVEFORWARD, KEYS.TOGGLEWORLDMAP, KEYS.TOGGLEMOUNTJOURNAL = save[1], save[2], save[3]
		KC.ForgetCurrent()
		ns.db.keybindsBackup = backup
	end

	do -- (review 1.13.11) a backup from an earlier session isn't undone to
		local session, kept = KC.SESSION, ns.db.keybindsBackup
		ns.db.keybindsBackup = nil
		KC.Backup()
		KC.SESSION = session + 1
		check(KC.BackupOf() == nil, "an earlier session's backup: dropped")
		KC.SESSION = session
		ns.db.keybindsBackup = kept
	end

	do -- all of them, then undo
		local rows = KC.Answer({ name = "lilo pally" })
		check(rows[1].name == L["Copy all %d from %s"]:format(2, "Lilo Pally") and rows[#rows].key == "keycopy:undo", "two left, an undo row")
		rows[1].activate(rows[1])
		check(table.concat(KEYS.MOVEFORWARD, ",") == "W,UP" and KEYS.TOGGLEMOUNTJOURNAL[1] == "J" and KEYS.TOGGLEWORLDMAP[1] == "CTRL-M",
			"all copied")
		rows = KC.Answer({ name = "lilo pally" })
		check(rows[1].name == L["Your keybinds are the same as %s's"]:format("Lilo Pally"), "now the same")
		check(KC.Undo() and table.concat(KEYS.MOVEFORWARD, ",") == "W" and KEYS.TOGGLEWORLDMAP[1] == "M" and #KEYS.TOGGLEMOUNTJOURNAL == 0,
			"undo: yours back: " .. table.concat(KEYS.MOVEFORWARD, ","))
		check(KC.BackupOf() == nil and not KC.Undo() and said[#said] == L["No keybind copy to undo."], "undone once")
		local u = KC.Answer({ undo = true })
		check(u[1].name == L["No keybind copy to undo."], "nothing to undo: said")
	end
end)

for _, k in ipairs(NAMES) do _G[k] = was[k] end
ns.db.keybindsByChar, ns.db.keybindsBackup, ns.Print, ns.Secure.boundAt = was.byChar, was.backup, was.print, was.boundAt
check(ok, "keycopy tests ran: " .. tostring(err))
