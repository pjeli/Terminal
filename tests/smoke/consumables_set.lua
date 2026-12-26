-- "Best consumables" as a set (1.15.15): elixirs, Juju and scrolls all count together, one for each thing they give, as
-- Wowhead's guides of each specialization have it, and nothing that gives no stats.
local T = ...
local ns, UI, check = T.ns, T.UI, T.check
local CN, F, L = ns.Consumables, ns.Filters, ns.L
io.write("[the best consumables, as a set]\n")

local env, Restore = assert(loadfile("Terminal/tests/lib/consumables_game.lua"))(T)
setfenv(1, env)

local ok, err = pcall(function()
	ns.db.easyMode = false; UI:EasyChanged()
	CN.Forget()
	-- a fighter's list at 60, by Terminal's own weights: what the guides name (1.15.14)
	w, level = F.ROLES.WARRIOR[2][2], 60
	check(Best("weapon") == "18262", "fury, 60: the Elemental Sharpening Stone: " .. Best("weapon"))
	-- (1.15.15, the player: elixirs stack; Wowhead's Fury guide: one for each thing they give, Juju among them)
	given[12451], given[12460], given[8410], given[8412] = { 4 }, { 4 }, { 4 }, { 4 }
	CN.Forget()
	check(Set("@supply is:best purpose:elixir") == "13452 247755 250329", "Mongoose, Phalanx, Minor Force: Strength is Juju's, attack power too: " .. Set("@supply is:best purpose:elixir"))
	check(Set("@supply is:best purpose:otherbuff") == "8410 12217 12451 12460 21151", "Juju Power and Might, R.O.I.D.S. (one of the Blasted Lands'), the chili, the rum: " .. Set("@supply is:best purpose:otherbuff"))
	check(Best("scroll") == "", "a scroll gives less of the same: " .. Best("scroll"))
	given[12451], given[12460], given[8410], given[8412] = nil, nil, nil, nil
	CN.Forget()
	check(Set("@supply is:best purpose:elixir") == "13452 246948 247755 250329 250351" or Set("@supply is:best purpose:elixir") == "9206 13452 246948 247755 250329",
		"no Juju to be had: a Strength elixir and Firewater in their place: " .. Set("@supply is:best purpose:elixir"))
	-- nothing without stats
	for _, e in ipairs(UI:SearchText("best consumables")) do
		check(not ({ heal = 1, mana = 1, food = 1, drink = 1, bandage = 1, stone = 1, gem = 1 })[e.purpose], "only what gives stats: " .. e.name)
	end
	for _, e in ipairs(UI:SearchText("best food")) do check(e.purpose == "fed", "best food: what buffs you: " .. e.name) end
	check(#UI:SearchText("best bandage") > 0 and #UI:SearchText("best healing potion") > 0, "asked for by name: still answered")
	ns:Changed("supply"); UI:SearchText("best consumables")
	check(UI.answerNote and UI.answerNote:find(L["all of these count together, one flask at a time"], 1, true) ~= nil, "the footer says they stack: " .. tostring(UI.answerNote))
	UI:SearchText("best elixir")
	check(not (UI.answerNote or ""):find(L["all of these count together, one flask at a time"], 1, true), "a list of one kind isn't a set")
	check(Best("bufffood") == "20452" or Best("bufffood") == "250071", "as much attack power either way: the Strength food: " .. Best("bufffood"))
	check(Best("statpotion") == "13442", "Mighty Rage Potion: " .. Best("statpotion"))
	check(Set("@supply is:best purpose:flask") == "13510 274274", "Flask of the Titans, and Natural Aggression for Hyjal's raids: " .. Best("flask"))
	local at = {}
	ns:Changed("supply")
	for i, e in ipairs(UI:SearchText("best consumables")) do at[e.purpose] = at[e.purpose] or i end
	check(at.flask == 1 and at.weapon <= 5 and at.weapon < at.elixir and at.elixir < at.buff, "the stone is among the first, not below what the window shows: " .. tostring(at.weapon))
	level = 45
	check(Best("weapon") == "12404", "45: the Dense one")
	w, level = F.ROLES.WARRIOR[3][2], 60
	check(Best("elixir"):find("^250329") ~= nil and Best("statpotion") == "13455", "protection: Phalanx first, Greater Stoneshield: " .. Best("elixir"))
	check(Best("elixir"):find("9088", 1, true) and Best("elixir"):find("13452", 1, true) and not Best("elixir"):find("20004", 1, true), "Gift of Arthas and the Mongoose; no troll's blood of a closed raid: " .. Best("elixir"))
	check(Best("bufffood") == "250068" or Best("bufffood") == "250081", "a tank's food: Turtle Stew or Clam Linguine: " .. Best("bufffood"))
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
