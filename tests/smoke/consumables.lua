-- The best consumables (@supply, 1.15.13): the client's own numbers, the strongest you can use now by your weights, only
-- what can be had; "best consumables", "best healing potion"... (Providers/Consumables.lua, Search/Questions/
-- BestConsumables.lua).
local T = ...
local ns, UI, check = T.ns, T.UI, T.check
local CN, BC, F, L, I = ns.Consumables, ns.BestConsumables, ns.Filters, ns.L, ns.Integrations
io.write("[the best consumables]\n")

do -- the data: every purpose has its label, every item its numbers
	local by, bad, item = {}, {}, {}
	for _, it in ipairs(CN.Items()) do
		by[it.purpose] = (by[it.purpose] or 0) + 1
		item[it.id .. it.purpose] = it
		if not CN.LABEL[it.purpose] or not next(it.gives) or not it.level or CN.Says(it) == "" and it.purpose ~= "poison" then bad[#bad + 1] = it.id end
	end
	check(#bad == 0, "each has a purpose, a level and what it does in words: " .. table.concat(bad, " "))
	check((by.heal or 0) > 15 and (by.fed or 0) > 80 and (by.flask or 0) >= 5 and (by.elixir or 0) > 40 and (by.lure or 0) > 5, "every purpose has its items")
	for _, id in ipairs({ "17348heal", "17349heal", "19060food", "20062food" }) do check(not item[id], "a battleground's own is left out: " .. id) end
	check(item["13446heal"].gives.hp == 1750 and item["13446heal"].crafted, "Major Healing Potion: 1750, crafted")
	check(item["247242heal"].gives.back == 1500, "a discolored potion: what it takes back")
	check(item["5342buff"].gives.sta == -5, "Raptor Punch takes Stamina")
	check(item["6662boost"] and not item["6662elixir"], "Elixir of Giant Growth lasts two minutes: a potion for a fight")
	check(item["14529bandage"].skill == 129 and item["14529bandage"].rank == 200, "a bandage needs First Aid, by the line you see")
	check(item["13724food"].faction == 529 and item["241650heal"].season, "Argent Dawn's biscuits need a standing; another season's are marked")
	-- (1.15.14, the player: "it has beta items in it")
	for _, id in ipairs({ "289087elixir", "289082elixir", "288896heal", "288897mana", "287980weapon", "23684bandage" }) do
		check(item[id] and item[id].never and CN.From(item[id]) == false, "a test character's, or made of a removed item: nobody's " .. id)
	end
	check(not item["18262weapon"].never and not item["14530bandage"].never and not item["291005lure"].never, "the real ones stay")
	check(item["250943boost"] and item["250943boost"].gives.ap == 80 and item["250937boost"].gives.sp == 47 and item["250949boost"].gives.heal == 88,
		"the half minute potions: Major Frenzy, Spellblasting, Mender's")
	-- (1.15.15, checked against Wowhead's guides: what they name and the list hadn't, and what only a closed raid gives)
	check(item["20747weapon"].gives.mp5 == 10 and item["20746weapon"].gives.sp == 16, "Lesser Mana and Lesser Wizard Oil, filed as trade goods")
	check(item["247755elixir"].gives.hit == 1 and item["9088elixir"].gives.foe == 8, "Elixir of Minor Force, Gift of Arthas")
	check(item["3824weapon"].gives.hitshadow == 52 and item["3824weapon"].gives.pct == 15 and CN.Says(item["12217buff"]):find("^5%%: 65 ") ~= nil,
		"what a hit sets off, with its chance: " .. CN.Says(item["12217buff"]))
	check(item["8410buff"].group == "blasted" and item["21151buff"].group == "drink" and item["12217buff"].group == "proc" and not item["12451buff"].group,
		"what counts beside the elixirs, one of each")
	check(item["274274flask"].there[1] == "crit" and CN.Says(item["274274flask"]):find("+2%% ") ~= nil, "a Hyjal flask says what it gives there: " .. CN.Says(item["274274flask"]))
	for _, id in ipairs({ "20748weapon", "20749weapon", "20004elixir", "20844poison", "21023fed" }) do check(item[id].never, "only a closed raid gives it: " .. id) end
	check(not item["20750weapon"].never and not item["250329elixir"].never and item["21151buff"].known, "the rest stay; Rumsey Rum is known though Questie has no source")
	for id, words in pairs(BC.PURPOSE) do check(CN.LABEL[id] or id == "sharpen" or id == "oil", "purpose:" .. words[1] .. " is a purpose") end
end

local env, Restore = assert(loadfile("Terminal/tests/lib/consumables_game.lua"))(T)
setfenv(1, env)

local ok, err = pcall(function()
	ns.db.easyMode = false; UI:EasyChanged()
	CN.Forget()
	-- the strongest you can use now
	check(First("best healing potion") == "13446", "level 45: Major Healing Potion, not the discolored one's 2000: " .. First("best healing potion", 4))
	level = 40
	check(First("best healing potion") == "3928", "level 40: Superior Healing Potion: " .. First("best healing potion", 3))
	level = 45
	-- a tie: the one you carry
	sold[8932], sold[8950], held[8950] = true, true, 3
	CN.Forget()
	check(First("@supply purpose:food is:usable sort:strongest", 2) == "8950 8932", "as filling, the one you carry first: " .. First("@supply purpose:food is:usable sort:strongest", 3))
	-- what can be had
	check(not Ids("@supply purpose:food"):find("12763", 1, true), "a food nobody can get isn't listed")
	held[12763] = 1
	check(Ids("@supply purpose:food"):find("12763", 1, true) ~= nil, "unless you have it")
	check(not Ids("@supply purpose:drink"):find("8079", 1, true), "a mage's water is no warrior's")
	check(not Ids("@supply purpose:healing"):find("241650", 1, true), "another season's potion nothing gives here")
	-- by your weights, and what you hold
	check(First("best elixir") == "13453", "a warrior's: Strength and Stamina: " .. First("best elixir", 3))
	check(First("best agility elixir") == "9187", "best agility elixir: " .. First("best agility elixir", 3))
	check(First("best sharpening stone") == "12404" and not Ids("best sharpening stone"):find("12643", 1, true), "a sword's stones, no weightstone: " .. Ids("best sharpening stone"))
	weapon = 4 -- (a mace)
	check(First("best weightstone") == "12643", "a mace's: " .. Ids("best weightstone"))
	-- (1.15.14: nothing in hand, or a fishing pole: a list without a stone reads as if there were none)
	for _, hand in ipairs({ false, 20 }) do
		weapon = hand or nil
		check(Ids("best sharpening stone"):find("12404", 1, true) and Ids("best consumables"):find("12[46][04][43]") ~= nil, "no weapon to sharpen in hand: stones all the same: " .. tostring(hand))
	end
	-- a weapon in each hand: a stone for each
	weapon, off = 7, 4
	local two = Ids("@supply is:best purpose:weapon")
	check(two == "12404 12643" or two == "12643 12404", "a sword and a mace: a stone and a weightstone: " .. two)
	off = 7
	check(Ids("@supply is:best purpose:weapon") == "12404", "two swords: one row: " .. Ids("@supply is:best purpose:weapon"))
	off = nil
	-- a name the game hasn't loaded: Questie's, not a missing row
	_G.CONS_NAMELESS, nameless[12404] = true, true
	check(Ids("best sharpening stone"):find("12404", 1, true) ~= nil, "a stone whose name isn't loaded is listed: " .. Ids("best sharpening stone"))
	_G.CONS_NAMELESS = nil
end)
Restore()
check(ok, "consumables: " .. tostring(err))
