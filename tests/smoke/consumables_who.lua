-- The best consumables: a quest's and a holiday's, the overview, other classes, without Questie, and which lines ask for
-- them (consumables.lua's second half: one file went over the tests' 20M instructions, 1.16.11).
local T = ...
local ns, UI, check = T.ns, T.UI, T.check
local CN, BC, L = ns.Consumables, ns.BestConsumables, ns.L
io.write("[the best consumables: other classes, and what asks for them]\n")

local env, Restore = assert(loadfile("Terminal/tests/lib/consumables_game.lua"))(T)
setfenv(1, env)

local ok, err = pcall(function()
	ns.db.easyMode = false; UI:EasyChanged()
	CN.Forget()
	mine = w
	-- a quest's: from its level; a holiday's only while you have it
	given[8410], level = { 4 }, 45
	CN.Forget()
	local function Has(id) return (" " .. Ids("@supply is:best") .. " "):find(" " .. id .. " ", 1, true) ~= nil end
	check(Has(8410), "R.O.I.D.S. at 45, its quest takes 40: " .. Best("otherbuff"))
	level = 39
	check(not Has(8410), "at 39: not yet: " .. Best("otherbuff"))
	held[8410] = 1
	check(Has(8410), "at 39, one in your bags: yes")
	-- a standing only a closed raid gives: nobody's (Spirit of Zanza)
	level, closed[7], given[20079] = 60, true, { 7 }
	CN.Forget()
	check(not Ids("@supply purpose:otherbuff"):find("20079", 1, true), "Spirit of Zanza wants the Zandalar Tribe: not listed")
	closed[7] = nil
	CN.Forget()
	check(Ids("@supply purpose:otherbuff"):find("20079", 1, true) ~= nil, "it's that standing that hides it")
	given[20079] = nil
	held[8410], given[8410], given[21812] = nil, nil, { 9 }
	CN.Forget()
	level, w = 45, { int = 1, spi = 1, heal = 1 }
	check(not Has(22239) and Ids("@supply purpose:otherbuff"):find("22239", 1, true) ~= nil, "a holiday's sweet is listed, not named: " .. Best("otherbuff"))
	held[22239] = 1
	check(Has(22239), "named while you have it: " .. Best("otherbuff"))
	held[22239] = nil
	w, level = mine, 45
	-- First Aid, and a standing
	check(First("best bandage") == "14529", "First Aid 210: a Runecloth Bandage, not the heavy one: " .. Ids("best bandage"))
	sold[13724] = true
	CN.Forget()
	check(not Ids("@supply purpose:food is:usable"):find("13724", 1, true), "neutral with the Argent Dawn: not usable")
	reaction = 5
	check(Ids("@supply purpose:food is:usable"):find("13724", 1, true) ~= nil, "friendly: usable")
	-- the overview
	local rows, by = nil, {}
	ns:Changed("supply")
	rows = UI:SearchText("best consumables")
	for _, e in ipairs(rows) do by[e.purpose] = (by[e.purpose] or 0) + 1 end
	check(by.weapon == 1 and by.fed == 1 and by.boost == 1 and by.elixir >= 3 and not by.heal and not by.food and not by.bandage and not by.drink and not by.mana and not by.lure,
		"best consumables: what a warrior is prepared with, elixirs together, nothing that only mends: " .. Ids("best consumables"))
	check(UI.answerNote and UI.answerNote:find("Arms", 1, true) ~= nil, "the footer says what they're judged for: " .. tostring(UI.answerNote))
	-- a mage's
	me = { "Mage", "MAGE", 8 }; w = { int = 0.8, sp = 1, spi = 0.3, sta = 0.2 }; level = 60; weapon = 10
	check(First("best drink") == "8079", "a mage: conjured water: " .. First("best drink", 2))
	check(First("best flask") == "13512", "Flask of Supreme Power: " .. First("best flask", 2))
	check(First("best weapon oil") == "20750", "Wizard Oil (the Brilliant one's formula is Zul'Gurub's): " .. First("best weapon oil", 2))
	check(First("best fire protection potion") == "13457", "Greater Fire Protection Potion: " .. First("best fire protection potion", 2))
	-- a rogue's poisons, one of each kind
	me = { "Rogue", "ROGUE", 4 }
	by = {}
	ns:Changed("supply")
	for _, e in ipairs(UI:SearchText("@supply is:best purpose:poison")) do by[#by + 1] = e.itemID end
	table.sort(by)
	check(table.concat(by, " ") == "8928 8985", "a rogue's poisons for damage, one of each: " .. table.concat(by, " "))
	-- without Questie: listed, and said
	known = false; CN.Forget()
	local all = Ids("@supply purpose:food is:usable sort:strongest")
	check(all:find("8952", 1, true) ~= nil and BC.Footer():find(L["without Questie, some may be impossible to get"], 1, true) ~= nil, "without Questie: listed, the footer says so: " .. tostring(BC.Footer()) .. " " .. all)
	-- what isn't this question
	for _, line in ipairs({ "best upgrades", "best weapon", "best agility", "best stone", "best protection warrior", "healing potion", "best food for my pet", "best buffs" }) do
		check(BC.Question(line) == nil, "not this question: " .. line)
	end
	check(BC.Line(BC.Question("best agility food")) == "@supply purpose:bufffood purpose:agility is:usable sort:strongest ", "Alt+`: " .. BC.Line(BC.Question("best agility food")))
	check(BC.Line(BC.Question("what consumables should i use")) == "@supply is:best sort:strongest ", "the overview's line")
	-- only asked for
	ns.db.easyMode = true; UI:EasyChanged()
	for _, e in ipairs(UI:SearchText("thing 13446")) do check(e.kind ~= "supply", "a plain search doesn't list them") end
	check(#UI:SearchText("best consumables") > 5, "Simple mode answers too")
end)
Restore()
check(ok, "consumables, other classes: " .. tostring(err))
