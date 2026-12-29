-- Experience (Experience.lua, 0.43.21): @experience / @exp / @xp: your experience and rested experience live, your alts'
-- from Terminal's own note of them, their rested filling while away.
local T = ...
local ns, UI, check = T.ns, T.UI, T.check
local L = ns.L

io.write("[experience]\n")
do
	local X, P = ns.Experience, ns.providers.experience
	local save = { lvl = _G.UnitLevel, xp = _G.UnitXP, xpm = _G.UnitXPMax, ex = _G.GetXPExhaustion, rest = _G.IsResting,
		guid = _G.UnitGUID, cls = _G.UnitClass, realm = _G.GetRealmName, max = _G.GetMaxLevelForPlayerExpansion,
		time = _G.time, chars = ns.db.xpChars, out = ns.Output, easy = ns.db.easyMode }
	check(P and ns:ResolveProvider("experience") == P and ns:ResolveProvider("exp") == P and ns:ResolveProvider("xp") == P,
		"@experience, @exp and @xp")
	local now = 1000000
	_G.time = function() return now end
	local level, xp, rested, resting = 23, 4500, 6300, false
	_G.UnitLevel = function() return level end
	_G.UnitXP = function() return xp end
	_G.UnitXPMax = function() return 11000 end
	_G.GetXPExhaustion = function() return rested end
	_G.IsResting = function() return resting end
	_G.UnitGUID = function() return "Player-1-AAA" end
	_G.UnitClass = function() return "Warrior", "WARRIOR" end
	_G.GetRealmName = function() return "Forever" end
	_G.GetMaxLevelForPlayerExpansion = function() return 60 end
	ns.db.xpChars = {}
	ns.db.easyMode = false

	-- you, live
	P._dirty = true
	local res = UI:Search("@xp")
	check(#res == 1 and res[1].mine and res[1].level == 23 and res[1].detail:find("Lv 23, 41%", 1, true)
		and res[1].detail:find("rested 57%", 1, true), "you: level, %, rested %: " .. tostring(res[1] and res[1].detail))
	check(ns.Share.Line(res[1]):find(": level 23, 41% (rested 57%)", 1, true), "sent: " .. tostring(ns.Share.Line(res[1])))

	-- an alt, noted when last played (logged out resting): its rested filled while away, capped at a level and a half
	ns.db.xpChars["Player-1-BBB"] = { name = "Alt Pally", realm = "Forever", class = "PALADIN", level = 40, xp = 1000,
		max = 50000, rested = 0, resting = true, t = now - 8 * 3600 }
	ns.db.xpChars["Player-1-CCC"] = { name = "Old Mage", realm = "Other", class = "MAGE", level = 12, xp = 10, max = 5000,
		rested = 100, resting = false, t = now - 3600 * 24 * 365 }
	ns.db.xpChars["Player-1-DDD"] = { name = "Maxed Rogue", realm = "Forever", class = "ROGUE", level = 60, maxed = true, rested = 0, t = now }
	P._dirty = true
	res = UI:Search("@xp")
	local by = {}
	for _, e in ipairs(res) do by[e.who] = e end
	check(#res == 4 and res[1].mine and res[2].who == "Maxed Rogue" and res[3].who == "Alt Pally", "you first, then the highest level: "
		.. tostring(res[2] and res[2].who))
	local pally = by["Alt Pally"]
	check(pally and pally.rested == 2500 and pally.estimated and pally.detail:find("~rested 5%", 1, true),
		"8 h resting = 5% of a level, marked as an estimate: " .. tostring(pally and pally.detail))
	-- (1.8.4) a realm kept from before isn't put after the name: names are unique across Forever's realms
	local mage = by["Old Mage"]
	check(mage and mage.rested == 7500, "an alt by its name alone; rested caps at a level and a half: " .. tostring(mage and mage.rested))
	check(by["Maxed Rogue"].detail:find("Lv 60 (max)", 1, true), "max level says so")
	check(#UI:Search("@xp lvl:30-50") == 1, "lvl: works on them")

	-- alts your bag addon knows of (as @stored reads them) with no note yet: listed, last, saying to log in on them once;
	-- one noted already (by its first name and realm: the bag addons keep the first name) not twice
	local G = ns.Gold
	local saveAlts = G.Alts
	G.Alts = function()
		return { { who = "Alt", class = "PALADIN" }, { who = "Bank Toon", class = "WARRIOR" }, { who = "Old-Other", class = "MAGE" },
			{ who = "Far Toon-Other", class = "PRIEST" } }
	end
	P._dirty = true
	res = UI:Search("@xp")
	local names = {}
	for _, e in ipairs(res) do names[#names + 1] = e.who end
	check(#res == 6 and res[5].who == "Bank Toon" and res[5].unknown and res[6].who == "Far Toon-Other",
		"alts known only from the bag addon: last, each once: " .. table.concat(names, ", "))
	check(res[5].detail:find(L["not noted yet: log in on it once"], 1, true), "...saying to log in on it once: " .. res[5].detail)
	check(#UI:Search("@xp lvl:30-50") == 1, "...and no level to filter by: not in lvl:")
	G.Alts = saveAlts
	P._dirty = true

	-- the note follows you: an experience change rewrites it; logging out keeps where the estimate starts
	xp, resting = 9000, true
	X.Record()
	check(ns.db.xpChars["Player-1-AAA"].xp == 9000 and ns.db.xpChars["Player-1-AAA"].resting == true, "your note follows your experience")
	-- the game answers 0 / 0 at logout (and a moment into a login): the note keeps the last real numbers (0.43.23)
	_G.UnitXPMax, _G.UnitXP = function() return 0 end, function() return 0 end
	now = now + 60
	X.Record()
	local note = ns.db.xpChars["Player-1-AAA"]
	check(note.xp == 9000 and note.max == 11000 and note.t == now, "a 0 / 0 reading keeps the experience, moves the time on: "
		.. tostring(note.xp) .. "/" .. tostring(note.max))
	P._dirty = true
	res = UI:Search("@xp")
	check(res[1].mine and res[1].detail:find("Lv 23, 82%", 1, true), "your row still shows it: " .. tostring(res[1].detail))
	level = 24 -- (a new level with no numbers yet: the old ones don't belong to it)
	X.Record()
	check(ns.db.xpChars["Player-1-AAA"].level == 24 and ns.db.xpChars["Player-1-AAA"].max == nil, "a new level drops the old numbers")
	level = 23
	_G.UnitXPMax, _G.UnitXP = function() return 11000 end, function() return xp end
	X.Record()
	-- a note written by 0.43.21 at logout (0 / 0): shown as just its level, not "0%"
	ns.db.xpChars["Player-1-EEE"] = { name = "Zero Warr", realm = "Forever", class = "WARRIOR", level = 30, xp = 0, max = 0, rested = 0, t = now }
	P._dirty = true
	res = UI:Search("@xp zero")
	check(res[1] and res[1].who == "Zero Warr" and not res[1].detail:find("0%", 1, true), "a 0 / 0 note shows only its level: " .. tostring(res[1] and res[1].detail))
	ns.db.xpChars["Player-1-EEE"] = nil
	-- your row with rested known but no experience yet (early in a login): no "rested 0%" (0.43.27)
	local keptNote = ns.db.xpChars["Player-1-AAA"]
	ns.db.xpChars["Player-1-AAA"] = nil -- (a first login: no note to keep numbers from)
	_G.UnitXPMax = function() return 0 end
	P._dirty = true
	res = UI:Search("@xp")
	check(res[1].mine and not res[1].detail:find("rested", 1, true), "no experience read yet: no rested %: " .. tostring(res[1].detail))
	_G.UnitXPMax = function() return 11000 end
	ns.db.xpChars["Player-1-AAA"] = keptNote
	-- .forget <name> (0.65.12: was .xp forget)
	local out = ns:FindCommand("forget").run("old mage")
	check(ns.db.xpChars["Player-1-CCC"] == nil and out[1]:find("Forgot", 1, true), ".forget <name>: its experience")
	-- (review, 0.51.25) forgotten: not back as "not noted yet" while the bag addon still knows it; a realm with a space
	-- is the bag addon's without one
	ns.db.xpChars["Player-1-FFF"] = { name = "Spaced Rogue", realm = "Argent Dawn", class = "ROGUE", level = 20, xp = 5, max = 100, rested = 0, t = now }
	G.Alts = function() return { { who = "Old-Other", class = "MAGE" }, { who = "Spaced-ArgentDawn", class = "ROGUE" } } end
	P._dirty = true
	res = UI:Search("@xp")
	local unknown = {}
	for _, e in ipairs(res) do if e.unknown then unknown[#unknown + 1] = e.who end end
	check(#unknown == 0, "a forgotten alt and one on a realm with a space: neither listed as not noted: " .. table.concat(unknown, ", "))
	-- a note with no realm (yours, then): forgotten as the bag addon names it
	ns.db.xpChars["Player-1-GGG"] = { name = "Norealm", class = "MAGE", level = 9, xp = 1, max = 100, rested = 0, t = now }
	ns:FindCommand("forget").run("norealm")
	G.Alts = function() return { { who = "Norealm", class = "MAGE" } } end
	P._dirty = true
	res = UI:Search("@xp")
	unknown = {}
	for _, e in ipairs(res) do if e.unknown then unknown[#unknown + 1] = e.who end end
	check(#unknown == 0, "forgotten, its note with no realm: not back either: " .. table.concat(unknown, ", "))
	-- (1.8.4) since WoW Forever's November 20, 2026 hotfix the game names no realm: the bag addon's alts, kept with one,
	-- are the notes Terminal has of them by name, and one forgotten before as "name|realm" stays forgotten
	_G.GetRealmName = function() return "" end
	ns.db.xpChars["Player-1-HHH"] = { name = "Blank Hunter", class = "HUNTER", level = 15, xp = 1, max = 100, rested = 0, t = now }
	ns.db.xpForgotten = { ["zed|forever"] = true }
	G.Alts = function() return { { who = "Blank-Forever", class = "HUNTER" }, { who = "Zed-Forever", class = "MAGE" } } end
	P._dirty = true
	res = UI:Search("@xp")
	unknown = {}
	for _, e in ipairs(res) do if e.unknown then unknown[#unknown + 1] = e.who end end
	-- (1.8.7, review) the forgotten list moved over: @xp still lists (a key added while walking the table broke it)
	check(#res >= 2, "@xp lists its rows after moving the forgotten list: " .. #res)
	check(#unknown == 0, "no realm named: the bag addon's alts with one are the notes by name; one forgotten before too: "
		.. table.concat(unknown, ", "))
	check(ns.db.xpForgotten.zed == true and ns.db.xpForgotten["zed|forever"] == nil, "a forgotten name|realm kept as the name")
	ns.db.xpForgotten = { ["a|x"] = true, ["b|y"] = true, ["c|z"] = true }
	P._dirty = true
	res = UI:Search("@xp")
	check(#res >= 2 and ns.db.xpForgotten.a and ns.db.xpForgotten.b and ns.db.xpForgotten.c, "three old ones moved at once: " .. #res)
	ns.db.xpForgotten = {}
	ns.db.xpChars["Player-1-HHH"] = nil
	-- (1.8.7, review) alts by their whole name: two of one first name are two; a bag addon's first name alone is the note's
	ns.db.xpChars["Player-1-III"] = { name = "Plamen Warr", class = "WARRIOR", level = 10, xp = 1, max = 100, rested = 0, t = now }
	G.Alts = function() return { { who = "Plamen Warr-PvP", class = "WARRIOR" }, { who = "Plamen Mage-PvP", class = "MAGE" } } end
	P._dirty = true
	res = UI:Search("@xp")
	unknown = {}
	for _, e in ipairs(res) do if e.unknown then unknown[#unknown + 1] = e.who end end
	check(table.concat(unknown, ", ") == "Plamen Mage-PvP", "Plamen Warr noted, Plamen Mage not: Mage listed: " .. table.concat(unknown, ", "))
	ns:FindCommand("forget").run("plamen warr")
	G.Alts = function() return { { who = "Plamen Mage-PvP", class = "MAGE" }, { who = "Plamen Warr-PvP", class = "WARRIOR" } } end
	P._dirty = true
	res = UI:Search("@xp")
	unknown = {}
	for _, e in ipairs(res) do if e.unknown then unknown[#unknown + 1] = e.who end end
	check(table.concat(unknown, ", ") == "Plamen Mage-PvP", ".forget plamen warr hides Warr, not Mage: " .. table.concat(unknown, ", "))
	ns.db.xpForgotten = {}
	ns.db.xpChars["Player-1-JJJ"] = { name = "Solo Hunter", class = "HUNTER", level = 10, xp = 1, max = 100, rested = 0, t = now }
	G.Alts = function() return { { who = "Solo", class = "HUNTER" } } end
	P._dirty = true
	res = UI:Search("@xp")
	unknown = {}
	for _, e in ipairs(res) do if e.unknown then unknown[#unknown + 1] = e.who end end
	check(#unknown == 0, "a bag addon's first name alone: the note with the surname: " .. table.concat(unknown, ", "))
	ns.db.xpChars["Player-1-III"], ns.db.xpChars["Player-1-JJJ"] = nil, nil
	_G.GetRealmName = function() return "Forever" end
	G.Alts = saveAlts
	ns.db.xpChars["Player-1-FFF"], ns.db.xpForgotten = nil, nil
	P._dirty = true
	out = ns:FindCommand("forget").run("Nobody")
	check(out[1]:find("No alt", 1, true), ".forget an unknown name says so")

	-- (1.16.9) your alts asked for in plain words: "my alts", "which alt has the most rested xp", "my highest level alt"
	do
		ns.db.xpChars["Player-1-CCC"] = { name = "Old Mage", class = "MAGE", level = 12, xp = 10, max = 5000, rested = 7000, resting = false, t = now }
		local function Whos(line)
			local w = {}
			for _, e in ipairs(UI:Search(line)) do w[#w + 1] = e.who or e.name end
			return table.concat(w, ", ")
		end
		for _, easy in ipairs({ true, false }) do
			ns.db.easyMode = easy
			P._dirty = true
			local mine, all = Whos("my alts"), Whos("my characters")
			check(mine:find("Alt Pally", 1, true) and mine:find("Old Mage", 1, true) and not mine:find(X.ReadMe().name, 1, true), "my alts: them, not you: " .. mine)
			check(all:find(X.ReadMe().name, 1, true) and all:find("Alt Pally", 1, true), "my characters: you too: " .. all)
			local most = Whos("which alt has the most rested xp")
			check(most:find("Old Mage", 1, true) == 1, "the most rested first (a share of its level, not a number): " .. most)
			local least = Whos("which alt has the lowest rested xp")
			check(least:find("Old Mage", 1, true) ~= 1 and least:find("Old Mage", 1, true), "the least rested: not the most first: " .. least)
			check(Whos("which character has the most rested xp"):find("Old Mage", 1, true) == 1, "a character: " .. Whos("which character has the most rested xp"))
			check(Whos("my highest level alt"):find("Maxed Rogue", 1, true) == 1 and Whos("lowest level alt"):find("Old Mage", 1, true) == 1,
				"by level: " .. Whos("my highest level alt") .. " / " .. Whos("lowest level alt"))
		end
		for _, other in ipairs({ "what can my alts craft", "how many alts do i have", "linen on my alts", "character", "my character", "what is on my alts", "what do my alts have" }) do
			check(ns.AltsXp.Question(other) == nil, other .. ": not theirs")
		end
		ns.db.xpChars["Player-1-CCC"] = nil
		ns.db.easyMode = false
		P._dirty = true
	end

	-- Simple mode: under Character
	ns.db.easyMode = true
	local cat
	for _, c in ipairs(ns.Easy.CATEGORIES) do for _, k in ipairs(c.kinds) do if k == "experience" then cat = c.id end end end
	check(cat == "character", "Simple mode: experience is under Character")

	-- (0.49.2, review) the cap as the game works it out: the lower of the expansion's and the player's
	do
		local hadP = _G.GetMaxPlayerLevel
		_G.GetMaxLevelForPlayerExpansion, _G.GetMaxPlayerLevel = function() return 80 end, function() return 60 end
		level = 60
		local me = X.ReadMe()
		check(me and me.maxed, "level 60 under a 60 cap (the expansion's 80) is max")
		_G.GetMaxPlayerLevel = hadP
	end
	_G.UnitLevel, _G.UnitXP, _G.UnitXPMax, _G.GetXPExhaustion, _G.IsResting = save.lvl, save.xp, save.xpm, save.ex, save.rest
	_G.UnitGUID, _G.UnitClass, _G.GetRealmName, _G.GetMaxLevelForPlayerExpansion = save.guid, save.cls, save.realm, save.max
	_G.time, ns.db.xpChars, ns.db.easyMode = save.time, save.chars, save.easy
	P._dirty = true
end
