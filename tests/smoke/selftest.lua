-- .selftest (Apps/SelfTest.lua, 1.14.2): what Terminal needs from the game, asked of the game: a check that fails or
-- breaks is said first, one that can't be told now isn't a failure; never in a fight; .report carries the failures; no
-- name of a person in it.
local T = ...
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local SE = ns.SelfTest

io.write("[selftest: what Terminal needs from the game]\n")
local was = { checks = SE.CHECKS, show = ns.ShowText, print = ns.Print, order = ns.providerOrder, last = SE.last, combat = _G.InCombatLockdown }
local shown, said = nil, {}
ns.ShowText = function(_, title, lines) shown = { title = title, text = table.concat(lines, "\n") } end
ns.Print = function(_, m) said[#said + 1] = m end

local ok, err = pcall(function()
	do -- the lines: failed first, then the others as they ran; an error inside a check is a failure
		SE.CHECKS = { { name = "good", run = function() return true, "fine" end }, { name = "later", run = function() return nil, "no pet out" end },
			{ name = "bad", run = function() return false, "gone" end }, { name = "broken", run = function() error("boom") end } }
		ns.providerOrder = {}
		local out = SE.Start()
		check(type(out) == "table" and SE.running and SE.Start()[1] ~= out[1], "it says it's running; a second one waits")
		FlushAll()
		check(not SE.running and shown and shown.text:find("4 checks: 2 failed, 1 couldn't be told now", 1, true), "counted: " .. tostring(shown and shown.text))
		local b, g = shown.text:find("FAILED  bad: gone", 1, true), shown.text:find("good: fine", 1, true)
		check(b and g and b < g and shown.text:find("broken: error: ", 1, true) and shown.text:find("boom", 1, true), "what failed first, an error's text with it")
		check(#said == 1 and said[1]:find("2 of 4", 1, true), "chat: how many failed: " .. tostring(said[1]))
		local r = table.concat(SE.ForReport(), "\n")
		check(r:find("4 checks, 2 failed", 1, true) and r:find("bad: gone", 1, true) and not r:find("good", 1, true), "for .report: the failures alone: " .. r)
		local rep = table.concat(ns.Report.Lines({}), "\n")
		check(rep:find("Self-test this session: 4 checks, 2 failed", 1, true) and rep:find("bad: gone", 1, true), ".report has them")
	end
	do -- a fight: not started; one begun meanwhile: the rest after it
		_G.InCombatLockdown = function() return true end
		check(SE.Start()[1]:find("combat", 1, true) and not SE.running, "not in a fight")
		local fight, ran = false, 0
		_G.InCombatLockdown = function() return fight end
		SE.CHECKS = { { name = "one", run = function() fight = true ran = ran + 1 return true end }, { name = "two", run = function() ran = ran + 1 return not fight, "after" end } }
		C_Timer.After(1, function() fight = false end)
		shown = nil
		SE.Start() FlushAll()
		check(ran == 2 and shown and shown.text:find("0 failed", 1, true), "a fight begun meanwhile: the rest once it's over: " .. tostring(ran))
		_G.InCombatLockdown = was.combat
	end
	do -- the lists: rows counted, one that can't be read and a window without a button fail
		SE.CHECKS = {}
		ns.providerOrder = { "stfine", "stbroken", "stnopress" }
		ns.providers.stfine = { id = "stfine", label = "Fine", aliases = { "stfine" }, _dirty = true, collect = function() return { { name = "a", key = 1 } } end }
		ns.providers.stbroken = { id = "stbroken", label = "Broken", aliases = { "stbroken" }, _dirty = true, collect = function() error("no such call") end }
		ns.providers.stnopress = { id = "stnopress", label = "No press", aliases = { "stnopress" }, _dirty = true,
			collect = function() return { { name = "b", key = 1, secure = { binding = "NOSUCHBINDING", buttons = { "NoSuchButton" } } } } end }
		shown = nil
		SE.Start() FlushAll()
		local t = shown and shown.text or ""
		check(t:find("ok      list @stfine: 1 rows", 1, true), "a list read: its rows counted: " .. t)
		check(t:find("FAILED  list @stbroken: couldn't be read: ", 1, true) and t:find("no such call", 1, true), "a list that breaks: said, with its error")
		check(t:find("FAILED  list @stnopress: 1 rows; Enter has nothing to press (NOSUCHBINDING)", 1, true), "a window with no key or button here: said")
		ns.providers.stfine, ns.providers.stbroken, ns.providers.stnopress = nil, nil, nil
	end
	do -- a list still being read (1.15.1, the player's self-test: "FAILED QuestieDB: 0 NPCs", with 15,608 listed a moment
		-- later): asked again until it's whole; one that never is ends, said as it stands
		local QD, wasNpc = ns.QuestieData, ns.providers.npc
		local db, src, zones, ref = QD.DB, QD.Source, QD.Zones, QD.Refused
		QD.DB, QD.Source, QD.Zones, QD.Refused = function() return {} end, function() return "QuestieDB" end, function() return {} end, function() end
		local reads, whole = 0, 3
		ns.providers.npc = { id = "npc", label = "NPC", aliases = { "npc" }, _dirty = true, busy = function() return reads < whole and "reading" or nil end,
			collect = function() reads = reads + 1 return reads >= whole and { { name = "a", key = 1 }, { name = "b", key = 2 } } or {} end }
		local get = ns.GetEntries
		ns.GetEntries = function(self, p, ...) if p == ns.providers.npc then p._dirty = true end return get(self, p, ...) end
		SE.CHECKS = {}
		for _, c in ipairs(was.checks) do if c.name == "QuestieDB" then SE.CHECKS[1] = c end end
		ns.providerOrder, shown = {}, nil
		SE.Start() FlushAll()
		local t = shown and shown.text or ""
		check(#SE.CHECKS == 1 and t:find("1 checks: 0 failed, 0 couldn't", 1, true) and t:find("ok      QuestieDB: QuestieDB, 2 NPCs", 1, true), "asked again once the NPCs are in: " .. t)
		SE.CHECKS, ns.providerOrder, shown, reads = {}, { "npc" }, nil, 0
		SE.Start() FlushAll()
		t = shown and shown.text or ""
		check(t:find("ok      list @npc: 2 rows", 1, true) and not t:find("still loading", 1, true), "a list too: its rows counted when it's whole: " .. t)
		for _, c in ipairs(was.checks) do if c.name == "QuestieDB" then SE.CHECKS[1] = c end end
		reads, whole, shown = 0, 1e9, nil
		SE.Start() FlushAll()
		t = shown and shown.text or ""
		check(not SE.running and t:find("0 failed, 1 couldn't", 1, true) and t:find("still being read", 1, true) and t:find("still loading", 1, true) and reads < 3 * SE.TRIES,
			"one never whole: it ends, not a failure: " .. reads .. " " .. t)
		ns.GetEntries = get
		ns.providers.npc, QD.DB, QD.Source, QD.Zones, QD.Refused = wasNpc, db, src, zones, ref
	end
	do -- the enchants while AtlasLoot is read: waited for (review 1.15.18)
		local en = ns.providers.enchant
		ns.providers.enchant = { id = "enchant", label = "E", aliases = { "enchant" }, _dirty = true, busy = function() return "reading" end, collect = function() return {} end }
		for _, c in ipairs(was.checks) do if c.name == "enchants: what they take" then
			local r = SE.Run(c)
			check(r.ok == nil and r.waiting == true, "enchants still being read: asked again: " .. r.said)
		end end
		ns.providers.enchant = en
	end
	do -- its own checks against the tests' game: none breaks
		SE.CHECKS, ns.providerOrder = was.checks, was.order
		for _, c in ipairs(SE.CHECKS) do
			local r = SE.Run(c)
			check(not r.said:find("^error: "), "the check runs: " .. r.name .. ": " .. r.said)
		end
	end
end)
if not ok then check(false, "selftest.lua: " .. tostring(err)) end
SE.CHECKS, ns.ShowText, ns.Print, ns.providerOrder, SE.last, _G.InCombatLockdown, SE.running = was.checks, was.show, was.print, was.order, was.last, was.combat, nil
