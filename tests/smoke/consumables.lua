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
	for id, words in pairs(BC.PURPOSE) do check(CN.LABEL[id] or id == "sharpen" or id == "oil", "purpose:" .. words[1] .. " is a purpose") end
end

-- the game as the tests have it: a level 45 warrior with a sword, First Aid 210
local was = { class = _G.UnitClass, level = _G.UnitLevel, inv = _G.GetInventoryItemID, instant = C_Item.GetItemInfoInstant, name = C_Item.GetItemNameByID,
	count = C_Item.GetItemCount, profs = ns.Professions.PlayerProfessions, field = I.ItemField, weights = F.MyWeights, sets = F.MyWeightSets,
	rep = rawget(_G, "C_Reputation"), easy = ns.db.easyMode, db = ns.QuestieData.DB }
local me = { "Warrior", "WARRIOR", 1 }
local level, weapon, off, aid, reaction, held = 45, 7, nil, 210, 4, {}
local w = { str = 1, agi = 0.5, ap = 0.5, crit = 6, dps = 7, sta = 0.4, armor = 0.01 }
_G.UnitClass = function() return me[1], me[2], me[3] end
_G.UnitLevel = function() return level end
_G.GetInventoryItemID = function(_, slot) return slot == 16 and weapon and 990001 or slot == 17 and off and 990002 or nil end
C_Item.GetItemInfoInstant = function(id) if id == 990001 then return id, "Weapon", "", "", "", 2, weapon elseif id == 990002 then return id, "Weapon", "", "", "", 2, off end return was.instant and was.instant(id) end
C_Item.GetItemNameByID = function(id) return not (_G.CONS_NAMELESS and id == 12404) and "Thing " .. id or nil end
C_Item.GetItemCount = function(id) return held[id] or 0 end
ns.Professions.PlayerProfessions = function() return { { name = "First Aid", skillLine = 129, rank = aid } } end
F.MyWeights = function() return w end
F.MyWeightSets = function() return { { w, "arms" } } end
_G.C_Reputation = { GetFactionDataByID = function(id) return { name = "Argent Dawn", reaction = reaction } end }
local sold, known, given, nameless = { [159] = true }, true, {}, {}
ns.QuestieData.DB = function() return { QueryQuestSingle = function(q, field) return field == "zoneOrSort" and (q == 9 and -22 or 1377) or field == "requiredLevel" and q * 10 or nil end } end
I.ItemField = function(id, field)
	if not known then return nil end
	if field == "vendors" and sold[id] then return { 1 } end
	if field == "npcDrops" and (id == 12820 or id == 289087 or id == 288896) then return { 2 } end
	if field == "questRewards" then return given[id] end
	if field == "itemDrops" and id == 22239 then return { 21812 } end
	if field == "name" and nameless[id] then return "Questie " .. id end
	return nil
end

local function Ids(query)
	ns:Changed("supply")
	local t = {}
	for i, e in ipairs(UI:SearchText(query)) do t[i] = tostring(e.itemID or e.name) end
	return table.concat(t, " ")
end
local function First(query, n) local t = {} for id in Ids(query):gmatch("%S+") do t[#t + 1] = id if #t == (n or 1) then break end end return table.concat(t, " ") end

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
	-- a fighter's list at 60, by Terminal's own weights: what the guides name (1.15.14)
	local function Best(purpose) local t = Ids("@supply is:best purpose:" .. purpose .. " sort:strongest") return t end
	local mine = w
	w, level = F.ROLES.WARRIOR[2][2], 60
	check(Best("weapon") == "18262", "fury, 60: the Elemental Sharpening Stone: " .. Best("weapon"))
	check(Best("elixir") == "250351 246948" or Best("elixir") == "250351 12820", "Grizzly and Firewater: no second elixir of the same crit, no tank's: " .. Best("elixir"))
	check(Best("bufffood") == "20452" or Best("bufffood") == "250071", "as much attack power either way: the Strength food: " .. Best("bufffood"))
	check(Best("statpotion") == "13442", "Mighty Rage Potion: " .. Best("statpotion"))
	check(Best("flask") == "13510", "Flask of the Titans: " .. Best("flask"))
	local at = {}
	ns:Changed("supply")
	for i, e in ipairs(UI:SearchText("best consumables")) do at[e.purpose] = at[e.purpose] or i end
	check(at.flask == 1 and at.weapon <= 5 and at.weapon < at.heal and at.heal < at.food, "the stone is among the first, not below what the window shows: " .. tostring(at.weapon))
	level = 45
	check(Best("weapon") == "12404", "45: the Dense one")
	w, level = F.ROLES.WARRIOR[3][2], 60
	check(Best("elixir"):find("^250329") ~= nil and Best("statpotion") == "13455", "protection: Phalanx first, Greater Stoneshield: " .. Best("elixir"))
	-- a hunter: attack power counted once, a melee stone's crit not at all
	me, w = { "Hunter", "HUNTER", 3 }, F.ROLES.HUNTER[1][2]
	check(Best("bufffood") == "250069" or Best("bufffood") == "250072", "a hunter's Agility food: " .. Best("bufffood"))
	check(Best("weapon") ~= "18262" and Best("statpotion") == "250943", "no melee crit for a bow; Major Frenzy Potion: " .. Best("weapon") .. " " .. Best("statpotion"))
	me = { "Warrior", "WARRIOR", 1 }
	w = mine
	-- a quest's: from its level; a holiday's only while you have it
	given[8410], level = { 4 }, 45
	CN.Forget()
	check(Best("otherbuff") == "8410", "R.O.I.D.S. at 45, its quest takes 40: " .. Best("otherbuff"))
	level = 39
	check(Best("otherbuff") == "", "at 39: not yet: " .. Best("otherbuff"))
	held[8410] = 1
	check(Best("otherbuff") == "8410", "at 39, one in your bags: yes")
	held[8410], given[8410], given[21812] = nil, nil, { 9 }
	CN.Forget()
	level, w = 45, { int = 1, spi = 1, heal = 1 }
	check(Best("otherbuff") == "" and Ids("@supply purpose:otherbuff"):find("22239", 1, true) ~= nil, "a holiday's sweet is listed, not named: " .. Best("otherbuff"))
	held[22239] = 1
	check(Best("otherbuff") == "22239", "named while you have it: " .. Best("otherbuff"))
	held[22239] = nil
	w, level = mine, 45
	-- First Aid, and a standing
	check(First("best bandage") == "14529", "First Aid 210: a Runecloth Bandage, not the heavy one: " .. Ids("best bandage"))
	sold[13724] = true
	CN.Forget()
	check(not Ids("best food"):find("13724", 1, true), "neutral with the Argent Dawn: not usable")
	reaction = 5
	check(Ids("best food"):find("13724", 1, true) ~= nil, "friendly: usable")
	-- the overview: one a purpose, elixirs by stat
	local rows, by = nil, {}
	ns:Changed("supply")
	rows = UI:SearchText("best consumables")
	for _, e in ipairs(rows) do by[e.purpose] = (by[e.purpose] or 0) + 1 end
	check(by.heal == 1 and by.food == 1 and by.bandage == 1 and by.weapon == 1 and by.elixir == CN.MANY and not by.drink and not by.mana and not by.lure,
		"best consumables: one of each a warrior wants, three elixirs, no water: " .. Ids("best consumables"))
	check(UI.answerNote and UI.answerNote:find("Arms", 1, true) ~= nil, "the footer says what they're judged for: " .. tostring(UI.answerNote))
	-- a mage's
	me = { "Mage", "MAGE", 8 }; w = { int = 0.8, sp = 1, spi = 0.3, sta = 0.2 }; level = 60; weapon = 10
	check(First("best drink") == "8079", "a mage: conjured water: " .. First("best drink", 2))
	check(First("best flask") == "13512", "Flask of Supreme Power: " .. First("best flask", 2))
	check(First("best weapon oil") == "20749", "Brilliant Wizard Oil: " .. First("best weapon oil", 2))
	check(First("best fire protection potion") == "13457", "Greater Fire Protection Potion: " .. First("best fire protection potion", 2))
	-- a rogue's poisons, one of each kind
	me = { "Rogue", "ROGUE", 4 }
	by = {}
	ns:Changed("supply")
	for _, e in ipairs(UI:SearchText("@supply is:best purpose:poison")) do by[#by + 1] = e.itemID end
	table.sort(by)
	check(table.concat(by, " ") == "3776 8928 9186 10922 20844", "a rogue's best poisons, one of each kind: " .. table.concat(by, " "))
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

_G.UnitClass, _G.UnitLevel, _G.GetInventoryItemID, C_Item.GetItemInfoInstant, C_Item.GetItemNameByID = was.class, was.level, was.inv, was.instant, was.name
C_Item.GetItemCount, ns.Professions.PlayerProfessions, I.ItemField, F.MyWeights, F.MyWeightSets = was.count, was.profs, was.field, was.weights, was.sets
_G.C_Reputation, ns.db.easyMode, ns.QuestieData.DB, _G.CONS_NAMELESS = was.rep, was.easy, was.db, nil
UI:EasyChanged(); CN.Forget(); ns:Changed("supply"); UI:SearchText("")
check(ok, "consumables: " .. tostring(err))
