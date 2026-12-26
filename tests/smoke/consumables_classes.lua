-- "Best consumables" as a set, for the other classes (consumables_set.lua has the warriors'): healers, casters, a rogue, a
-- paladin, a hunter (1.15.15).
local T = ...
local ns, UI, check = T.ns, T.UI, T.check
local CN, F = ns.Consumables, ns.Filters
io.write("[the best consumables of the other classes]\n")

local env, Restore = assert(loadfile("Terminal/tests/lib/consumables_game.lua"))(T)
setfenv(1, env)

local ok, err = pcall(function()
	ns.db.easyMode = false; UI:EasyChanged()
	level = 60
	CN.Forget()
	-- healers and casters
	given[21812], given[12451], given[12460] = { 9 }, { 4 }, { 4 } -- (Valentine's sweets are a holiday's; Juju can be had)
	CN.Forget()
	me, w = { "Priest", "PRIEST", 5 }, F.ROLES.PRIEST[2][2]
	check(Best("weapon") == "20747", "a healer's oil: Lesser Mana Oil: " .. Best("weapon"))
	check(#(Best("elixir"):gsub("%d", "")) == 2 and Best("elixir"):find("250333", 1, true) and Best("elixir"):find("250341", 1, true), "three: healing, mana, crit; no health: " .. Best("elixir"))
	me, w, weapon = { "Mage", "MAGE", 8 }, F.ROLES.MAGE[3][2], 10 -- (a staff: the scroll is for no other weapon)
	check(Best("weapon") == "20750 277501", "Wizard Oil, and a frost mage's own scroll beside it: " .. Best("weapon"))
	check(Best("scroll") == "", "Intellect is Arcane Intellect's: no scroll for it: " .. Best("scroll"))
	w, sold[277486] = F.ROLES.MAGE[1][2], true
	CN.Forget()
	check(Ids("@supply purpose:weapon is:usable"):find("277486", 1, true) ~= nil, "a scroll for blows can be had")
	check(Best("weapon") == "20750", "an arcane mage: no scroll for blows: " .. Best("weapon"))
	me, w, weapon = { "Rogue", "ROGUE", 4 }, F.ROLES.ROGUE[2][2], 7
	check(Set("@supply is:best purpose:flask") == "13510 274275", "a rogue's flask for Hyjal: Natural Precision: " .. Best("flask"))
	me, w = { "Paladin", "PALADIN", 2 }, F.ROLES.PALADIN[3][2]
	check(Best("elixir"):find("13452", 1, true) and Best("elixir"):find("21546", 1, true) and Best("elixir"):find("13454", 1, true) and not Best("elixir"):find("250328", 1, true),
		"retribution: Mongoose, Holy Power, Greater Arcane; one Mongoose, not two for the same: " .. Best("elixir"))
	me = { "Warrior", "WARRIOR", 1 }
	-- a hunter: attack power counted once, a melee stone's crit not at all
	me, w = { "Hunter", "HUNTER", 3 }, F.ROLES.HUNTER[1][2]
	check(Best("bufffood") == "250069" or Best("bufffood") == "250072", "a hunter's Agility food: " .. Best("bufffood"))
	check(Best("weapon") ~= "18262" and Best("statpotion") == "250943", "no melee crit for a bow; Major Frenzy Potion: " .. Best("weapon") .. " " .. Best("statpotion"))
	me = { "Warrior", "WARRIOR", 1 }
end)
Restore()
check(ok, "consumables: " .. tostring(err))
