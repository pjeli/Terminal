-- @itemset without OneForAll (1.4.9, Providers/Integrations/OneForAll/Armory.lua): AtlasLoot's public set data
-- (AtlasLoot.Data.ItemSet, Data.Requirements), read while it's installed. It gives no list of its sets, so they're the
-- sets of the items in its loot list; a set's name is the game's, where a piece comes from is its loot rows' boss and
-- place, its classes those AtlasLoot lets wear its first piece. OneForAll's list comes first whenever it's there.
local T = ...
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local L, I, OA = ns.L, ns.Integrations, ns.OneForAll
local A = ns.Armory

local function Names(rows)
	local t = {}
	for i, e in ipairs(rows or {}) do t[i] = tostring(e.name) end
	return table.concat(t, " | ")
end

io.write("[item sets from AtlasLoot, without OneForAll]\n")
do
	local save = { providers = ns.providers, order = ns.providerOrder, print = ns.Print, lib = rawget(_G, "OneForAll"), on = OA.on,
		failed = I.failed, atlas = rawget(_G, "AtlasLoot"), loaded = OA.Loaded, class = _G.UnitClass, side = _G.UnitFactionGroup,
		count = _G.GetItemCount, eq = _G.IsEquippedItem, citem = C_Item and C_Item.GetItemCount, ceq = C_Item and C_Item.IsEquippedItem,
		inst = C_Item and C_Item.GetItemInfoInstant, name = C_Item and C_Item.GetItemNameByID, unknown = rawget(_G, "UNKNOWN"),
		head = rawget(_G, "INVTYPE_HEAD"), chest = rawget(_G, "INVTYPE_CHEST"), waist = rawget(_G, "INVTYPE_WAIST"),
		clock = _G.debugprofilestop, walk = UI.WalkTo, bg = ns.background, setRows = I.LootSetRows, rawRows = I.LootRowsRaw }
	local ok, err = pcall(function()
		_G.OneForAll = nil
		OA.Loaded = function() return type(rawget(_G, "OneForAll")) == "table" end
		I.LootRowsRaw = function() return nil end -- (no AtlasLoot index here: @loot's list, the stand-in below)
		_G.UnitClass = function() return "Warrior", "WARRIOR" end
		_G.UnitFactionGroup = function() return "Alliance" end
		_G.UNKNOWN, _G.INVTYPE_HEAD, _G.INVTYPE_CHEST, _G.INVTYPE_WAIST = "Unknown", "Head", "Chest", "Waist"
		-- the game: the Helm of Might worn, its belt in the bank
		local HAVE, WORN = { [16864] = 1 }, { [16866] = true }
		local function Count(id) return HAVE[id] or 0 end
		local function Worn(id) return WORN[id] == true end
		_G.GetItemCount, _G.IsEquippedItem = Count, Worn
		C_Item.GetItemCount, C_Item.IsEquippedItem = Count, Worn
		local INFO = { [16866] = { "Plate", "INVTYPE_HEAD", 101, 4, 4 }, [16865] = { "Plate", "INVTYPE_CHEST", 102, 4, 4 },
			[16707] = { "Leather", "INVTYPE_HEAD", 401, 4, 2 },
			[16864] = { "Plate", "INVTYPE_WAIST", 103, 4, 4 }, [16813] = { "Cloth", "INVTYPE_HEAD", 201, 4, 1 },
			[16815] = { "Cloth", "INVTYPE_ROBE", 202, 4, 1 }, [12940] = { "One-Handed Swords", "INVTYPE_WEAPON", 301, 2, 7 } }
		C_Item.GetItemInfoInstant = function(id)
			local x = INFO[id]
			if x then return id, "Armor", x[1], x[2], x[3], x[4], x[5] end
		end
		C_Item.GetItemNameByID = function(id) return id == 16864 and "Belt of Might" or nil end
		-- AtlasLoot's set data: Might (a warrior's), Prophecy (a priest's), Dal'Rend's Arms (anyone's), and a set number the
		-- game doesn't know here
		local SETS = { [209] = { 16866, 16865, 16864 }, [210] = { 16813, 16815 }, [41] = { 12940 }, [999] = { 5555 }, [184] = { 16707 } }
		local OF = { [16866] = 209, [16865] = 209, [16813] = 210, [16815] = 210, [12940] = 41, [5555] = 999, [16707] = 184 }
		local NAME = { [209] = "Battlegear of Might", [210] = "Vestments of Prophecy", [41] = "Dal'Rend's Arms", [184] = "Shadowcraft Armor" }
		-- (1.4.11) AtlasLoot's set pages: the tier sets, each class in its column (900-908: marked with their class by
		-- AtlasLoot's data, so its icon is their class's); the dungeon sets laid in the same nine columns, marked with none
		-- (Shadowcraft, 184, in the Rogue's); a dungeon's own page with one set (Dal'Rend's Arms in the Warlock's place)
		local COLUMNS = { { 1, "warlock" }, { 3, "priest" }, { 16, "mage" }, { 5, "rogue" }, { 20, "druid" }, { 7, "hunter" },
			{ 9, "warrior" }, { 22, "shaman" }, { 24, "paladin" } }
		local SET_ROWS, TIER_CLASS = {}, {}
		for i, c in ipairs(COLUMNS) do
			TIER_CLASS[899 + i] = c[2]
			SET_ROWS[#SET_ROWS + 1] = { id = 899 + i, addon = "C", content = "TierSets", boss = 1, diff = 1, pos = c[1], page = 0 }
		end
		for i, c in ipairs(COLUMNS) do
			SET_ROWS[#SET_ROWS + 1] = { id = c[2] == "rogue" and 184 or (799 + i), addon = "C", content = "DungeonSets", boss = 1, diff = 1, pos = c[1], page = 0 }
		end
		SET_ROWS[#SET_ROWS + 1] = { id = 41, addon = "D", content = "UBRS", boss = 9, diff = 1, pos = 1, page = 0 }
		-- (a Misc Sets page, as AtlasLoot's: unmarked sets, and a Rogue's at the Mage's place: it teaches no column)
		TIER_CLASS[950] = "rogue"
		for i, p in ipairs({ 1, 2, 3, 16 }) do
			SET_ROWS[#SET_ROWS + 1] = { id = p == 16 and 950 or (949 - i), addon = "C", content = "MiscSets", boss = 2, diff = 1, pos = p, page = 0 }
		end
		I.LootSetRows = function() return SET_ROWS end
		local asked, bonusIn = 0, false
		_G.AtlasLoot = { Data = {
			ItemSet = {
				GetSetIDforItemID = function(id) asked = asked + 1 return OF[id] end,
				GetSetItems = function(set) return SETS[set] end,
				GetSetName = function(set) return NAME[set] or UNKNOWN end,
				-- (a set of one class: its class's icon, as AtlasLoot's own data says; else its first piece's)
				GetSetIcon = function(set, classIcon)
					if classIcon and set == 209 then return "Interface\\AddOns\\AtlasLootClassic\\Images\\Icons\\classicon_warrior" end
					if classIcon and set == 210 then return "Interface\\AddOns\\AtlasLootClassic\\Images\\Icons\\classicon_priest" end
					if classIcon and TIER_CLASS[set] then return "Interface\\AddOns\\AtlasLootClassic\\Images\\Icons\\classicon_" .. TIER_CLASS[set] end
					return 134400
				end,
				GetSetBonusString = function(set)
					if set == 209 then return "(3) Set: |cffffffffIncreases the block value of your shield by 30.|r\n(5) Set: |cffffffffGain 5 Rage when you parry.|r\n" end
					if set == 210 and bonusIn then return "(3) Set: |cffffffff-0.1 sec to the casting time of your Flash Heal.|r\n" end
					return false -- (the game hasn't sent the bonus's text yet)
				end,
			},
			-- (1.4.10, seen in game: its requirements table answers nothing on WoW Forever; the set icon tells instead)
			Requirements = {
				HasRequirements = function() return false end,
				ClassCanUseItem = function(class, id) return (OF[id] == 209 and class == "WARRIOR") or (OF[id] == 210 and class == "PRIEST") end,
			},
		} }
		local LOOT = {
			{ name = "Helm of Might", itemID = 16866, detail = "Garr  Molten Core" },
			{ name = "Some Ring", itemID = 4001, detail = "Garr  Molten Core" },
			{ name = "Breastplate of Might", itemID = 16865, detail = "Golemagg the Incinerator  Molten Core" },
			{ name = "Circlet of Prophecy", itemID = 16813, detail = "Garr  Molten Core" },
			{ name = "Robes of Prophecy", itemID = 16815, detail = "Golemagg the Incinerator  Molten Core" },
			{ name = "Helm of Might", itemID = 16866, detail = "Trash  Molten Core" }, -- (twice in its lists: once a set)
			{ name = "Dal'Rend's Sacred Charge", itemID = 12940, detail = "Warchief Rend Blackhand  Upper Blackrock Spire" },
			{ name = "Odd Thing", itemID = 5555, detail = "Nobody  Nowhere" },
			{ name = "Shadowcraft Cap", itemID = 16707, detail = "Darkmaster Gandling  Scholomance" },
		}
		local function Lists()
			ns.providers, ns.providerOrder = {}, {}
			for _, id in ipairs(save.order) do
				if id ~= "itemset" and id ~= "loot" and id ~= "book" then ns.providers[id] = save.providers[id]; ns.providerOrder[#ns.providerOrder + 1] = id end
			end
			ns:RegisterProvider("loot", { label = "Loot", aliases = { "loot" }, collect = function()
				local out = {}
				for i, r in ipairs(LOOT) do local e = {} for k, v in pairs(r) do e[k] = v end e.key = i out[i] = e end
				return out
			end })
		end
		local function Fresh()
			Lists()
			I.failed, OA.on = {}, nil
			OA.Forget(); A.ForgetAtlasSets()
			I._.SetupOneForAll(); I._.SetupItemSets()
			ns:AliasesChanged()
			if ns.Pipes and ns.Pipes.ClearSteps then ns.Pipes.ClearSteps() end
			UI.lastScan, UI.lastExtra = nil, nil
		end

		Fresh()
		local p = ns.providers.itemset
		check(p ~= nil and ns:ResolveProvider("itemsets") == p and p.follows == "loot", "without OneForAll: @itemset from AtlasLoot, made again with its loot list")
		local rows = p and ns:GetEntries(p) or {}
		check(Names(rows) == "Battlegear of Might | Vestments of Prophecy | Dal'Rend's Arms | Shadowcraft Armor",
			"the sets of its loot's items, as its lists meet them, each once; a set the game doesn't know left out: " .. Names(rows))
		local by = {}
		for _, e in ipairs(rows) do by[e.name] = e end
		local might, proph, rend = by["Battlegear of Might"], by["Vestments of Prophecy"], by["Dal'Rend's Arms"]
		check(might and might.total == 3 and might.owned == 2 and might.setID == 209 and might.source == "AtlasLoot",
			"a set: its pieces, those you have (worn, in the bank): " .. tostring(might and might.owned) .. "/" .. tostring(might and might.total))
		check(might and might.classFile == "WARRIOR" and not might.anyClass and might.armor == "Plate" and might.sub == "Molten Core" and might.icon == 102,
			"whose it is (AtlasLoot's requirements), its armour (the game's word), where it drops, its chest's icon: "
				.. tostring(might and might.classFile) .. " / " .. tostring(might and might.armor) .. " / " .. tostring(might and might.sub) .. " / " .. tostring(might and might.icon))
		check(might and might.detail == ns.Detail("Molten Core", L["%d of %d pieces"]:format(2, 3), "Plate", "Warrior"), "its line: " .. tostring(might and might.detail))
		check(might and #might.bonuses == 2 and might.bonuses[1].pieces == 3 and might.bonuses[2].text == "Gain 5 Rage when you parry.",
			"its bonuses, read back from AtlasLoot's words: " .. tostring(might and #might.bonuses))
		check(rend and rend.anyClass == true and rend.classFiles == nil and rend.armor == nil and rend.sub == "Upper Blackrock Spire",
			"a set anyone may wear (no requirement): any class; a weapon set has no armour: " .. tostring(rend and rend.detail))
		check(rend and rend.detail == ns.Detail("Upper Blackrock Spire", L["%d of %d pieces"]:format(0, 1), L["any class"]), "(no empty part in its line): " .. tostring(rend and rend.detail))
		-- (1.4.11, the player's screenshot of "my class sets": every dungeon set said "any class") a set AtlasLoot's data
		-- marks with no class takes its column's on a page laid out in the class columns; not on a dungeon's own page
		local shadow = by["Shadowcraft Armor"]
		check(shadow and shadow.classFile == "ROGUE" and not shadow.anyClass, "a dungeon set: its column's class (the Rogue's): " .. tostring(shadow and shadow.classFile))
		check(rend and rend.anyClass and rend.classFile == nil, "a set on a dungeon's own page: not taken for a column, any class still")
		local grid = A.ClassGrid(_G.AtlasLoot.Data.ItemSet)
		check(grid[184] == "ROGUE" and grid[800] == "WARLOCK" and grid[808] == "PALADIN" and grid[41] == nil, "the columns: learned from the tier sets")
		-- (1.4.13, the release review) each row given three times, as AtlasLoot's difficulties gave them in game: the same
		local once = {}
		for i, r in ipairs(SET_ROWS) do once[i] = r end
		for _, r in ipairs(once) do SET_ROWS[#SET_ROWS + 1] = r; SET_ROWS[#SET_ROWS + 1] = r end
		grid = A.ClassGrid(_G.AtlasLoot.Data.ItemSet)
		check(grid[184] == "ROGUE" and grid[808] == "PALADIN", "every row given three times: the columns still learned: " .. tostring(grid[184]))
		for i = #SET_ROWS, #once + 1, -1 do SET_ROWS[i] = nil end
		check(grid[950] == nil and grid[948] == nil, "the Misc Sets page: no column learned from it, none given on it")
		table.remove(SET_ROWS, 1) -- (the Warlock's tier set gone: eight columns told apart, the Dungeon Sets page has nine)
		grid = A.ClassGrid(_G.AtlasLoot.Data.ItemSet)
		check(grid[184] == nil and grid[800] == nil, "a page with a column no tier set tells: not taken for a grid, nothing guessed")
		table.insert(SET_ROWS, 1, { id = 900, addon = "C", content = "TierSets", boss = 1, diff = 1, pos = 1, page = 0 })
		SET_ROWS[#SET_ROWS + 1] = { id = 909, addon = "C", content = "TierSets", boss = 2, diff = 1, pos = 3, page = 0 }
		TIER_CLASS[909] = "mage" -- (a second tier page with another class in the Priest's column: no column there)
		grid = A.ClassGrid(_G.AtlasLoot.Data.ItemSet)
		check(grid[184] == nil and grid[801] == nil, "two classes in one column: no grid either: " .. tostring(grid[184]))
		SET_ROWS[#SET_ROWS], TIER_CLASS[909] = nil, nil

		-- (1.4.10, the player: Enter "is not opening Atlasloot ... to show the actual itemset") Enter opens AtlasLoot on the
		-- page that lists the set; Shift+Enter its pieces; a set listed on no page read: its pieces
		local openWas, placeWas, walked, opened = I.OpenLootSet, I.LootSetPlace, nil, nil
		local PLACES = { [209] = { addon = "AtlasLootClassic_Collections", content = "TierSets", boss = 1, diff = 1, page = 0 } }
		I.LootSetPlace = function(id) return PLACES[id] end
		I.OpenLootSet = function(id) if PLACES[id] then opened = id return true end return false end
		UI.WalkTo = function(_, text) walked = text end
		might.activate(might)
		check(opened == 209 and walked == nil, "Enter on a set AtlasLoot lists: its window on it: " .. tostring(opened))
		might.secondary(might)
		check(walked ~= nil and walked:lower():find("battlegear of might", 1, true), "Shift+Enter: its pieces: " .. tostring(walked))
		walked, opened = nil, nil
		rend.activate(rend)
		check(opened == nil and walked ~= nil and walked:lower():find("dal'rend's arms", 1, true), "a set on no page read: Enter lists its pieces: " .. tostring(walked))
		local v1, v2 = ns.Easy.Verbs(might)
		check(v1 == L["show in AtlasLoot"] and v2 == L["its pieces"], "the footer says so: " .. tostring(v1) .. " / " .. tostring(v2))
		v1 = ns.Easy.Verbs(rend)
		check(v1 == L["its pieces"], "and for a set on no page: " .. tostring(v1))

		-- its tooltip; bonuses the game hadn't sent are asked for again when shown
		local function Tip(e)
			local tip = { lines = {} }
			function tip:SetText(t) self.lines[#self.lines + 1] = t end
			function tip:AddLine(t) self.lines[#self.lines + 1] = t end
			function tip:SetHyperlink(l) self.lines[#self.lines + 1] = l end
			e.tooltip(e, tip)
			return table.concat(tip.lines, "\n")
		end
		local all = Tip(might)
		check(all:find(L["Item sets from AtlasLoot"], 1, true) and not all:find("OneForAll", 1, true)
			and all:find(L["(%d) Set: %s"]:format(3, "Increases the block value of your shield by 30."), 1, true)
			and all:find("Belt of Might", 1, true), "a set's tooltip: whose list, its bonuses, its pieces (one not in the loot named by the game): " .. all)
		check(all:find(L["Enter: show in AtlasLoot    Shift+Enter: its pieces"], 1, true) ~= nil, "and its tooltip: " .. all)
		I.OpenLootSet, I.LootSetPlace = openWas, placeWas
		check(proph and #proph.bonuses == 0 and not Tip(proph):find("Flash Heal", 1, true), "bonuses not sent yet: none said")
		bonusIn = true
		check(Tip(proph):find("Flash Heal", 1, true) ~= nil, "shown again once they're in: asked for anew")

		-- its pieces: where each comes from is its loot rows'
		local pieces = A.PieceRows(209)
		check(#pieces == 3 and pieces[1].name == "Helm of Might" and pieces[1].slot == "Head" and pieces[1].have == "equipped"
			and pieces[1].sources[1] == "Garr, Molten Core" and pieces[1].sources[2] == "Trash, Molten Core" and pieces[1].source == "AtlasLoot",
			"a set's pieces: the slot as the game says it, the boss and place of each loot row: " .. Names(pieces) .. " / " .. tostring(pieces[1] and pieces[1].sources[1]))
		check(pieces[3] and pieces[3].name == "Belt of Might" and #pieces[3].sources == 0
			and Tip(pieces[3]):find(L["AtlasLoot lists it in no boss's loot"], 1, true), "a piece in no loot list: said in AtlasLoot's name")
		local res = UI:Search("battlegear of might > pieces")
		check(#res == 3 and res[1].setPiece and res[1].name == "Helm of Might", "<set> > pieces: " .. Names(res))

		-- searched and asked as OneForAll's are
		local function Has(list, name) for _, e in ipairs(list) do if e.name == name then return true end end return false end
		res = UI:Search("@itemset class:mine")
		check(#res == 2 and Has(res, "Battlegear of Might") and Has(res, "Dal'Rend's Arms") and not Has(res, "Shadowcraft Armor"),
			"@itemset class:mine: a warrior's and anyone's, not a rogue's dungeon set: " .. Names(res))
		res = UI:Search("@itemset class:rogue")
		check(#res == 2 and Has(res, "Shadowcraft Armor") and Has(res, "Dal'Rend's Arms"), "@itemset class:rogue: " .. Names(res))
		res = UI:Search("@itemset class:priest")
		check(#res == 2 and Has(res, "Vestments of Prophecy") and not Has(res, "Battlegear of Might"), "@itemset class:priest: " .. Names(res))
		res = UI:Search("@itemset golemagg")
		check(#res == 2, "@itemset golemagg: the sets with a piece of his: " .. Names(res))
		check(A.Question("my class sets") ~= nil and A.Question("pieces of battlegear of might") ~= nil and A.Question("item sets") ~= nil, "the questions, as with OneForAll")
		local lines = table.concat(ns.commands.integrations.run(""), "\n")
		check(lines:find("  " .. L["Item sets:"] .. " " .. L["%d from %s (%s)"]:format(4, "AtlasLoot", "@itemset"), 1, true), ".integrations says whose they are: " .. lines)

		-- every loot row is looked at once; the idle warm-up reads them ahead a slice a frame
		local was = asked
		check(A.AtlasSets() ~= nil and asked == was, "asked again: AtlasLoot isn't asked about its items twice: " .. (asked - was))
		A.ForgetAtlasSets()
		local t = 0
		_G.debugprofilestop = function() t = t + 10 return t end -- (every look at the clock: a slice has gone by)
		asked, ns.background = 0, 0
		local list = ns:GetEntries(ns.providers.loot)
		A.WarmAtlasSets(list)
		check(asked == 1, "the warm-up's first slice: one loot row, the rest left for later frames: " .. asked)
		FlushAll()
		check(asked == 8, "later frames read the rest (eight items in nine rows): " .. asked)
		check(#A.AtlasSets() == 4 and asked == 8, "asked then: all there, nothing read again: " .. asked)
		local hooked = false
		for _, fn in ipairs(ns.afterWarm.loot or {}) do if fn == A.WarmAtlasSets then hooked = true end end
		check(hooked, "it runs after the warm-up builds the loot list")
		-- (1.4.14, the release review) worked out once per AtlasLoot index: the @loot list made again as names come in
		-- (a new table every time) doesn't read the loot again or make the sets again
		local RAW = ns:GetEntries(ns.providers.loot)
		I.LootRowsRaw = function() return RAW end
		A.ForgetAtlasSets(); asked = 0
		local first = A.AtlasSets()
		check(asked == 8 and first and #first == 4, "from the index's own rows: " .. asked)
		ns.providers.loot._dirty = true
		local again = ns:GetEntries(ns.providers.loot)
		check(again ~= RAW and A.AtlasSets() == first and asked == 8, "@loot made again (names in): nothing read again, the same sets: " .. asked)
		RAW[#RAW + 1] = { name = "New Thing", itemID = 4002, detail = "Garr  Molten Core" }
		check(A.AtlasSets() ~= first and asked == 9, "the index grown (a module read): only its new row read: " .. asked)
		table.remove(RAW)
		-- a piece's name asked for when shown: one the server hadn't sent when the sets were made, named once it's come
		local belt
		for _, p in ipairs(A.PieceRows(209)) do if p.itemID == 16864 then belt = p end end
		local nameWas = C_Item.GetItemNameByID
		C_Item.GetItemNameByID = function() return nil end
		A.ForgetAtlasSets()
		local unnamed
		for _, p in ipairs(A.PieceRows(209)) do if p.itemID == 16864 then unnamed = p end end
		check(belt and belt.name == "Belt of Might" and unnamed and unnamed.name == L["item %s"]:format(16864), "a piece not named yet: its number for now")
		C_Item.GetItemNameByID = nameWas
		local named
		for _, p in ipairs(A.PieceRows(209)) do if p.itemID == 16864 then named = p end end
		check(named and named.name == "Belt of Might", "named once the game has it, the sets not made again: " .. tostring(named and named.name))
		I.LootRowsRaw = function() return nil end
		_G.debugprofilestop = save.clock

		-- OneForAll's sets come first, and AtlasLoot isn't asked for them
		_G.OneForAll = { ARMORY_SETS = { { id = 1, n = "Its Own Set", i = { { 16866, "Helm of Might", "Head", 4, 0, { "Garr" } } } } } }
		asked = 0
		Fresh()
		local sets, source = A.Sets()
		check(source == "OneForAll" and sets and sets[1].name == "Its Own Set" and asked == 0 and ns.providers.itemset and ns.providers.itemset.follows == nil,
			"with OneForAll: its sets, AtlasLoot's not read: " .. tostring(source) .. " / " .. asked)
		A.WarmAtlasSets(ns:GetEntries(ns.providers.loot)); FlushAll()
		check(asked == 0, "nor read ahead")
		-- (1.12.12) .sources itemsets atlasloot: AtlasLoot's first once it has any, @itemset following its loot list
		ns.commands.sources.run("sets atlasloot")
		sets, source = A.Sets()
		check(source == "AtlasLoot" and sets and #sets > 0 and asked > 0 and ns.providers.itemset.follows == "loot",
			".sources itemsets atlasloot: AtlasLoot's, following its loot list: " .. tostring(source))
		local atlasSets = A.AtlasSets
		A.AtlasSets = function() return {} end
		sets, source = A.Sets()
		check(source == "OneForAll", "AtlasLoot first but no sets from it yet: OneForAll's meanwhile: " .. tostring(source))
		A.AtlasSets = atlasSets
		ns.commands.sources.run("itemsets reset")
		sets, source = A.Sets()
		check(source == "OneForAll" and ns.providers.itemset.follows == nil and ns.db.sourceOrder == nil, "reset: OneForAll's first again")
		A.ForgetAtlasSets()
		lines = table.concat(ns.commands.integrations.run(""), "\n")
		check(lines:find("  " .. L["Item sets:"] .. " " .. L["%d from %s (%s)"]:format(1, "OneForAll", "@itemset"), 1, true),
			".integrations: its own line, naming OneForAll then (1.4.16): " .. lines)
		_G.OneForAll = nil

		-- (1.4.10) the window on a set: the page listing it, its button pointed at, its items shown as a click on it shows them
		do
			local picked, shownWith, pointed = {}, nil, nil
			local function Picker(what) return { SetSelected = function(_, v) picked[#picked + 1] = what .. "=" .. tostring(v) end } end
			local setBtn = T.Obj("Button"); setBtn.shown = true; setBtn.SetID = 209; setBtn.ExtraFrameData = { "set209", 0, 16866 }
			local itemBtn = T.Obj("Button"); itemBtn.shown = true -- (no ItemID: never taken for the set's)
			local frame = T.Obj("Frame")
			frame.moduleSelect, frame.subCatSelect, frame.boss, frame.difficulty = Picker("module"), Picker("content"), Picker("boss"), Picker("diff")
			_G.AtlasLoot.GUI = { frame = frame, ItemFrame = { frame = { ItemButtons = { itemBtn, setBtn } }, Refresh = function() end } }
			_G.AtlasLoot.db = { GUI = { selected = { "", "", 1, 1, 0 } } }
			_G.AtlasLoot.ItemDB = { Storage = { AtlasLootClassic_Collections = {} } }
			_G.AtlasLoot.Button = { ExtraItemFrame_GetFrame = function(_, b, data) shownWith = { b, data } end }
			local H = ns.Highlight
			local showWas = H.Show
			H.Show = function(_, b) pointed = b end
			I._.ForgetSets()
			check(I.OpenLootSet(209) == false, "a set no page lists: nothing opened")
			I._.NoteSet(209, "AtlasLootClassic_Collections", "TierSets", 1, 1, 9)
			I._.NoteSet(209, "AtlasLootClassic_DungeonsAndRaids", "Somewhere", 3, 1, 1) -- (the first page met is kept)
			check(I.OpenLootSet(209) == true, "a set a page lists: opened")
			FlushAll()
			check(table.concat(picked, ","):find("module=AtlasLootClassic_Collections,content=TierSets,boss=1", 1, true),
				"its window on the page that lists it: " .. table.concat(picked, ","))
			check(pointed == setBtn and shownWith and shownWith[1] == setBtn and shownWith[2] == setBtn.ExtraFrameData and setBtn.ExtraFrameShown,
				"the set's button pointed at, its items shown as a click on it shows them")
			local text = I.SetPlacesText()
			I._.ForgetSets()
			I._.ReadSetPlaces(text .. "\n" .. text) -- (1.4.13: an older saved index held each row three or four times)
			local back = select(2, I.SetPlacesText():gsub("[^\n]+", ""))
			check(back == 2, "read back, each row once: " .. back)
			local p = I.LootSetPlace(209)
			check(p and p.addon == "AtlasLootClassic_Collections" and p.content == "TierSets" and p.boss == 1, "kept with the saved index and read back: " .. text)
			H.Show = showWas
			I._.ForgetSets()
		end

		-- an AtlasLoot with no set data, or none at all: no @itemset
		_G.AtlasLoot.Data.ItemSet = nil
		Fresh()
		check(not ns.providers.itemset and A.Sets() == nil, "an AtlasLoot with no set data: no @itemset")
		local miss = I.MissingFor and I.MissingFor("@itemset")
		check(miss and (miss.label or miss.name) == "OneForAll" and miss.also == "AtlasLoot", "reaching for @itemset then: OneForAll or AtlasLoot named")
		_G.AtlasLoot = nil
		Fresh()
		check(not ns.providers.itemset, "no AtlasLoot: none either")
	end)
	_G.OneForAll, _G.AtlasLoot = save.lib, save.atlas
	OA.Loaded = save.loaded
	ns.providers, ns.providerOrder = save.providers, save.order
	ns:AliasesChanged()
	ns.Print, ns.background, UI.WalkTo = save.print, save.bg, save.walk
	_G.UnitClass, _G.UnitFactionGroup, _G.GetItemCount, _G.IsEquippedItem = save.class, save.side, save.count, save.eq
	C_Item.GetItemCount, C_Item.IsEquippedItem, C_Item.GetItemInfoInstant, C_Item.GetItemNameByID = save.citem, save.ceq, save.inst, save.name
	_G.UNKNOWN, _G.INVTYPE_HEAD, _G.INVTYPE_CHEST, _G.INVTYPE_WAIST = save.unknown, save.head, save.chest, save.waist
	_G.debugprofilestop, I.LootSetRows, I.LootRowsRaw = save.clock, save.setRows, save.rawRows
	I.failed, OA.on = save.failed, save.on
	OA.Forget(); A.ForgetAtlasSets()
	if ns.Pipes and ns.Pipes.ClearSteps then ns.Pipes.ClearSteps() end
	if I.ForgetHint then I.ForgetHint() end
	UI.lastScan, UI.lastExtra = nil, nil
	check(ok, "item sets from AtlasLoot: " .. tostring(err))
end

do -- (1.4.15, the release review) each part of OneForAll has an install hint of its own: "> pieces" with no item sets
	-- names OneForAll or AtlasLoot (one name for several parts kept only the last one, the boats': OneForAll alone)
	local I = T.ns.Integrations
	local P = T.ns.Pipes
	local def = P and P.relations and P.relations.pieces and P.relations.pieces[1]
	T.check(def and def.addon == "OneForAllSets", "the pieces link asks for the item sets' entry: " .. tostring(def and def.addon))
	local seen = {}
	for _, a in ipairs(I.ADDONS) do
		T.check(not seen[a.name], "an install hint's name used once: " .. tostring(a.name))
		seen[a.name] = true
	end
end
