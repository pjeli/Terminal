-- What an enchant takes (1.15.4, the player: "when searching an enchant, I should be able to search for the materials the
-- enchant takes; as if I am searching for materials a crafted weapon takes"): "mats for enchant boots agility", the row
-- menu's Find mats, the tooltip; the game's reagents first, then AtlasLoot's, then OneForAll's.
local T = ...
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local I, OA, L, P = ns.Integrations, ns.OneForAll, ns.L, ns.Pipes
local EN = ns.Enchants

io.write("[what an enchant takes]\n")
do
	local save = { providers = ns.providers, order = ns.providerOrder, al = rawget(_G, "AtlasLoot"), lib = rawget(_G, "OneForAll"),
		name = C_Spell.GetSpellName, desc = C_Spell.GetSpellDescription, item = C_Item.GetItemNameByID, count = C_Item.GetItemCount,
		sch = C_TradeSkillUI.GetRecipeSchematic, core = I.LoadedCore, on = OA.on, failed = I.failed, easy = ns.db.easyMode,
		addons = _G.C_AddOns, learn = EN.learnRelation, verbs = ns.Easy.VERBS.enchant, spell = rawget(_G, "IsPlayerSpell") }
	local ITEMS = { [11175] = "Greater Nether Essence", [16203] = "Greater Eternal Essence", [10940] = "Strange Dust", [2304] = "Light Armor Kit" }
	C_Item.GetItemNameByID = function(id) return ITEMS[id] end
	C_Item.GetItemCount = function(id) return id == 10940 and 5 or 0 end
	local NAMES = { [13935] = "Enchant Boots - Agility", [20023] = "Enchant Boots - Greater Agility", [7779] = "Enchant Bracer - Minor Agility" }
	C_Spell.GetSpellName = function(id) return NAMES[id] end
	C_Spell.GetSpellDescription = function() return "Permanently enchant something." end
	-- AtlasLoot: the count it has at first, before its Forever ones are put in
	local DATA = { [13935] = { nil, 10, 235, 255, 295, { 11175 }, { 2 } }, [20023] = { nil, 10, 295, 315, 355, { 16203 }, { 8 } },
		[7779] = { nil, 10, 80, 115, 155, { 10940 }, { 7 } } }
	_G.AtlasLoot = { Data = { Profession = { GetProfessionData = function(id) return DATA[id] end, GetCraftSpellForCreatedItem = function() end } } }
	local GAME = {} -- (what the game says a craft takes: nothing yet)
	C_TradeSkillUI.GetRecipeSchematic = function(id)
		local r = GAME[id]
		return { reagentSlotSchematics = r and { { quantityRequired = r[2], reagents = { { itemID = r[1] } } } } or {} }
	end
	_G.IsPlayerSpell = function() return false end
	local ok, err = pcall(function()
		ns.providers, ns.providerOrder = {}, {}
		for _, id in ipairs({ "items", "loot", "stored", "missing" }) do ns:RegisterProvider(id, { label = id, aliases = { id }, collect = function() return {} end }) end
		-- (you know the bracer's: a recipe's row and @enchant's)
		ns:RegisterProvider("recipes", { label = "Recipe", aliases = { "recipe" }, collect = function() return { { key = 7779, name = NAMES[7779], recipeID = 7779,
			reagents = { { 10940, 3 } }, activate = function() end } } end })
		_G.OneForAll, OA.on, I.failed = nil, nil, {}
		OA.Forget()
		I._.ForgetEnchants()
		for id in pairs(DATA) do I._.NoteEnchant(id, _G.AtlasLoot) end
		I.LoadedCore = function() return _G.AtlasLoot end
		EN.Setup()
		I.LoadedCore = save.core
		ns:AliasesChanged()
		P.ClearCrafts(); P.ClearSteps()
		local function Mats(q)
			P.ClearSteps()
			local out = {}
			for _, r in ipairs(UI:SearchText(q)) do out[#out + 1] = r.itemID and (r.name .. " " .. tostring(r.need)) or r.name end
			return table.concat(out, " | "), UI.Results()
		end
		for _, easy in ipairs({ true, false }) do
			ns.db.easyMode = easy; UI:EasyChanged()
			P.ClearCrafts()
			-- the name without its dash is that enchant, not a pick among it and its Greater
			check(Mats("mats for enchant boots agility") == "Greater Nether Essence 2", "mats for enchant boots agility: " .. Mats("mats for enchant boots agility"))
			check(Mats("mats for Enchant Boots - Agility") == "Greater Nether Essence 2", "its name as it's written: " .. Mats("mats for Enchant Boots - Agility"))
			-- several: which one
			local said = Mats("mats for enchant agility")
			check(said:find(L["%d names have \"%s\": pick one"]:format(3, "enchant agility"), 1, true) and said:find("Greater Agility", 1, true),
				"mats for enchant agility: the three to pick from: " .. said)
		end
		DATA[13262], NAMES[13262] = { nil, 10, 1, 20, 60, {}, {} }, "Disenchant"
		I._.NoteEnchant(13262, _G.AtlasLoot)
		local listed = 0
		for _, o in ipairs(EN.Data()) do listed = listed + 1; check(o.name ~= "Disenchant", "Disenchant isn't an enchant") end
		check(listed == 3, "the three enchants listed: " .. listed)
		-- one you know is in two lists: one craft, its mats once
		check(Mats("mats for enchant bracer minor agility") == "Strange Dust 3", "one you know: not counted twice: " .. Mats("mats for enchant bracer minor agility"))
		-- (1.15.5, the player: yes) "what uses strange dust": the enchants taking it too, each once: the one you know as your
		-- recipe, an armor kit (OneForAll's option, AtlasLoot's crafted item) as the item
		do
			local ofaWas, craftWas = EN.OFAData, _G.AtlasLoot.Data.Profession.GetCraftSpellForCreatedItem
			DATA[13378], NAMES[13378] = { nil, 10, 105, 130, 170, { 10940 }, { 1 } }, "Enchant Shield - Minor Stamina"
			DATA[2152] = { 2304, 6, 1, 30, 60, { 10940 }, { 1 } }
			I._.NoteEnchant(13378, _G.AtlasLoot)
			_G.AtlasLoot.Data.Profession.GetCraftSpellForCreatedItem = function(id) return id == 2304 and 2152 or nil end
			EN.OFAData = function() return { { name = "Light Armor Kit", prof = "Leatherworking", spell = 2152, c = 4, t = 1952, m = 0, stats = {}, order = 1 } } end
			ns.providers.loot.collect = function() return { { key = 2304, name = "Light Armor Kit", itemID = 2304, detail = "Leatherworking  Crafting" } } end
			ns.providers.loot._dirty, ns.providers.enchant._dirty = true, true
			P.ClearCrafts(); P.ClearSteps()
			local by, n, shield = {}, 0, nil
			for _, r in ipairs(UI:SearchText("what uses strange dust")) do
				if r.name == "Enchant Shield - Minor Stamina" then shield = r end
				n = n + 1; by[r.name] = (by[r.name] and by[r.name] .. "+" or "") .. r.kind
			end
			check(by["Enchant Shield - Minor Stamina"] == "enchant", "an enchant you don't know is listed: " .. tostring(by["Enchant Shield - Minor Stamina"]))
			check(by["Enchant Bracer - Minor Agility"] == "recipes" and by["Light Armor Kit"] == "loot" and n == 3,
				"the one you know once, the armor kit once, none that take something else: " .. n .. " " .. tostring(by["Enchant Bracer - Minor Agility"]) .. " " .. tostring(by["Light Armor Kit"]))
			check(shield and shield.pipeNext == "mats", "Enter on it: its mats")
			EN.OFAData, _G.AtlasLoot.Data.Profession.GetCraftSpellForCreatedItem = ofaWas, craftWas
			ns.providers.loot.collect = function() return {} end
			ns.providers.loot._dirty, ns.providers.enchant._dirty = true, true
		end
		-- (1.17.1, the player: a shield spike's mats came twice over) an armor kit is an enchant and an item, here in a bag and
		-- on an alt too: one craft; several names together still add up, each craft once; one name two recipes share: one
		do
			local ofaWas, craftWas, lines = EN.OFAData, _G.AtlasLoot.Data.Profession.GetCraftSpellForCreatedItem, ITEMS[2318]
			local function Held(id, name) return function() return { { key = id, name = name, itemID = id, activate = function() end } } end end
			local function Fresh() for _, id in ipairs({ "items", "stored", "loot", "enchant" }) do ns.providers[id]._dirty = true end P.ClearCrafts() end
			ITEMS[2318], ITEMS[2319], ITEMS[2315], ITEMS[252425] = "Light Leather", "Medium Leather", "Dark Leather Boots", "Dark Leather Boots"
			DATA[2152] = { 2304, 6, 1, 30, 60, { 2318 }, { 4 } }
			DATA[2167] = { 2315, 6, 1, 30, 60, { 2319 }, { 4 } }
			DATA[1255145] = { 252425, 6, 1, 30, 60, { 2318 }, { 24 } }
			local MADE = { [2304] = 2152, [2315] = 2167, [252425] = 1255145 }
			_G.AtlasLoot.Data.Profession.GetCraftSpellForCreatedItem = function(id) return MADE[id] end
			EN.OFAData = function() return { { name = "Light Armor Kit", prof = "Leatherworking", spell = 2152, c = 4, t = 1952, m = 0, stats = {}, order = 1 } } end
			ns.providers.items.collect, ns.providers.stored.collect = Held(2304, "Light Armor Kit"), Held(2304, "Light Armor Kit")
			Fresh()
			check(Mats("mats for light armor kit") == "Light Leather 4", "an enchant that's an item you hold: its mats once: " .. Mats("mats for light armor kit"))
			check(Mats("mats for 5 light armor kit") == "Light Leather 20", "five of it: " .. Mats("mats for 5 light armor kit"))
			ns.providers.loot.collect = function() return { { key = 2315, name = "Dark Leather Boots", itemID = 2315 }, { key = 252425, name = "Dark Leather Boots", itemID = 252425 } } end
			Fresh()
			check(Mats("mats for dark leather boots") == "Medium Leather 4", "two recipes of one name: not added together: " .. Mats("mats for dark leather boots"))
			local kit, boots
			for _, e in ipairs(ns:GetEntries(ns.providers.enchant)) do if e.spell == 2152 then kit = e end end
			boots = ns:GetEntries(ns.providers.loot)[1]
			local by = {}
			for _, r in ipairs(P.Run("mats", { kit, ns:GetEntries(ns.providers.items)[1], boots })) do by[r.itemID] = r.need end
			check(kit and by[2318] == 4 and by[2319] == 4, "several names: each craft's mats, once: " .. tostring(by[2318]) .. " " .. tostring(by[2319]))
			for _, id in ipairs({ "items", "stored", "loot" }) do ns.providers[id].collect = function() return {} end end
			EN.OFAData, _G.AtlasLoot.Data.Profession.GetCraftSpellForCreatedItem = ofaWas, craftWas
			ITEMS[2318], ITEMS[2319], ITEMS[2315], ITEMS[252425] = lines, nil, nil, nil
			Fresh()
		end
		-- the game's own first
		P.ClearCrafts()
		GAME[13935] = { 11175, 1 }
		check(Mats("mats for enchant boots agility") == "Greater Nether Essence 1", "the game says 1, AtlasLoot 2: the game's: " .. Mats("mats for enchant boots agility"))
		GAME[13935] = nil
		-- the row: its menu, its tooltip
		local row
		for _, e in ipairs(ns:GetEntries(ns.providers.enchant)) do if e.spell == 13935 then row = e end end
		local function Tip()
			local said = {}
			local function Put(_, a) said[#said + 1] = tostring(a) end
			row.tooltip(row, { SetText = Put, AddLine = Put })
			return table.concat(said, " / ")
		end
		check(Tip():find(L["Reagents: %s"]:format("1x Greater Nether Essence"), 1, true), "the tooltip says what it takes: " .. Tip())
		ITEMS[11175] = nil
		check(not Tip():find("Reagents", 1, true), "a name not in yet: no line, not a part of one: " .. Tip())
		ITEMS[11175] = "Greater Nether Essence"
		check(UI.MatsLine(row) == "Enchant Boots - Agility > mats", "Find mats: " .. tostring(UI.MatsLine(row)))
		ns.db.easyMode = true; UI:EasyChanged()
		check(UI.MatsLine(row) == "mats for Enchant Boots - Agility", "in Simple words: " .. tostring(UI.MatsLine(row)))
		check(UI.MatsLine({ kind = "items", name = "Light Armor Kit", itemID = 2304 }) == nil and UI.MatsLine({ kind = "enchant", name = "X", spell = 5 }) == nil,
			"none for your own items, nor where the mats aren't known")
		UI:Open("enchant boots agility"); FlushAll()
		local at
		for i, r in ipairs(UI.Results()) do if r.kind == "enchant" and r.name == NAMES[13935] then at = i end end
		check(at ~= nil, "the enchant is listed")
		if at then
			UI.sel = at; UI:ShowRowMenu(at)
			local line
			for i = 1, 30 do
				local b = _G["TerminalRowMenuLine" .. i]
				if b and b.shown ~= false and b.fs:GetText() == L["Find mats"] then line = b end
			end
			check(line ~= nil, "its menu has Find mats")
			if line then
				UI:MenuPicked(line); FlushAll()
				local r = UI.Results()[1]
				check(T.query() == "mats for Enchant Boots - Agility" and r and r.itemID == 11175, "picked: its mats: " .. T.query())
			end
		end
		UI:HideRowMenu(); UI:Hide(); FlushAll()
		-- no AtlasLoot, nothing from the game: OneForAll's recipe lists
		_G.AtlasLoot = nil
		_G.OneForAll = { PROFESSION_RECIPES = { Enchanting = { { s = 13935, r = { { 11175, 4, "Greater Nether Essence" } } }, { s = 5 }, "odd" } } }
		OA.on = nil; OA.Forget(); P.ClearCrafts()
		local got = P.SpellReagents(13935)
		check(got and #got == 1 and got[1][1] == 11175 and got[1][2] == 4, "OneForAll's, when neither says")
		check(P.SpellReagents(5) == nil, "one none of them has: none")
		-- AtlasLoot's Forever counts are in its table only once its crafting pages are loaded: OneForAll's until then
		_G.AtlasLoot = { Data = { Profession = { GetProfessionData = function(id) return DATA[id] end, GetCraftSpellForCreatedItem = function(id) return id == 2304 and 13935 or nil end } } }
		local pages = false
		_G.C_AddOns = setmetatable({ IsAddOnLoaded = function(a) if a == P.AL_CRAFTING then return pages end return save.addons.IsAddOnLoaded(a) end }, { __index = save.addons })
		check(P.SpellReagents(13935)[1][2] == 4, "AtlasLoot's pages not loaded: OneForAll's 4, not its old 2: " .. P.SpellReagents(13935)[1][2])
		pages = true
		check(P.SpellReagents(13935)[1][2] == 2, "loaded: AtlasLoot's first: " .. P.SpellReagents(13935)[1][2])
		-- a crafted item: the game's own counts for the spell that makes it
		GAME[13935] = { 11175, 9 }
		local kit = P.Reagents({ kind = "loot", name = "Light Armor Kit", itemID = 2304 })
		check(kit and kit[1][2] == 9, "a crafted item you have no recipe for: the game's count too: " .. tostring(kit and kit[1][2]))
		GAME[13935] = nil
		_G.C_AddOns, _G.AtlasLoot = save.addons, nil
		_G.OneForAll = nil
		OA.on = nil; OA.Forget(); P.ClearCrafts()
		check(P.SpellReagents(13935) == nil, "none of them there: none")
	end)
	_G.AtlasLoot, _G.OneForAll = save.al, save.lib
	C_Spell.GetSpellName, C_Spell.GetSpellDescription = save.name, save.desc
	C_Item.GetItemNameByID, C_Item.GetItemCount, C_TradeSkillUI.GetRecipeSchematic = save.item, save.count, save.sch
	_G.C_AddOns = save.addons
	_G.IsPlayerSpell, I.LoadedCore, OA.on, I.failed = save.spell, save.core, save.on, save.failed
	ns.providers, ns.providerOrder = save.providers, save.order
	I._.ForgetEnchants(); EN.ForgetTexts(); OA.Forget()
	if not save.learn then
		local defs = P.relations.learn or {}
		for i = #defs, 1, -1 do if defs[i].seedAlso and defs[i].seedAlso[1] == "enchant" then table.remove(defs, i) end end
	end
	EN.learnRelation, ns.Easy.VERBS.enchant = save.learn, save.verbs
	ns:AliasesChanged()
	if ns.Easy.ForgetKinds then ns.Easy.ForgetKinds() end
	P.ClearCrafts(); P.ClearSteps()
	ns.db.easyMode = save.easy; UI:EasyChanged()
	UI:Hide(); FlushAll()
	if not ok then check(false, "enchant_mats: " .. tostring(err)) end
end
