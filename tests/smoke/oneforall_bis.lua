-- @bis (1.12.6, the player: "check against AtlasLoot and OFA and see if you can find their BiS lists"; Providers/
-- Integrations/OneForAll/Bis.lua): OneForAll's pre-raid BiS lists through its public API (GetBisSpecs, GetBisList),
-- your class's specs as rows (the rings and trinkets one slot each), your spec from .weights or your talents (is:bis),
-- what you have (is:done / is:todo), the questions; another class's lists as their own answer; without the API: none.
local T = ...
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local I, OA = ns.Integrations, ns.OneForAll
local B, F = ns.Bis, ns.Filters

local function Ids(rows)
	local t = {}
	for i, e in ipairs(rows) do t[i] = tostring(e.itemID or e.name) end
	return table.concat(t, " ")
end

io.write("[oneforall: BiS lists]\n")
do
	local save = { providers = ns.providers, order = ns.providerOrder, print = ns.Print, api = rawget(_G, "OneForAll_API"),
		lib = rawget(_G, "OneForAll"), failed = I.failed, on = OA.on, class = _G.UnitClass, name = C_Item.GetItemNameByID,
		equipped = C_Item.IsEquippedItem, count = C_Item.GetItemCount, tree = F.TalentTree, roles = F.MyRoles, easy = ns.db.easyMode,
		atlas = rawget(_G, "AtlasLoot"), instant = C_Item.GetItemInfoInstant, combat = _G.InCombatLockdown }
	ns.Print = function() end
	local LISTS = {
		WARRIOR = {
			Arms = { head = { 110, 111 }, weapon = { 500 } },
			Fury = { head = { 100, 101 }, finger1 = { 200, 201, 202 }, finger2 = { 203, 201, 204 }, trinket1 = { 300 }, trinket2 = { 301, 300 } },
			Protection = { head = { 120 }, offhand = { 600, 601 } },
		},
		DRUID = { ["Feral DPS"] = { head = { 700 } }, ["Feral Tank"] = { head = { 701 } } },
		MAGE = { Fire = { head = { 800, 801 } }, Frost = { head = { 810 } } },
	}
	local asked = 0
	local API = { version = 1,
		GetBisSpecs = function(c)
			local t = LISTS[c] if not t then return nil end
			local out = {} for s in pairs(t) do out[#out + 1] = s end table.sort(out) return out
		end,
		GetBisList = function(c, s)
			asked = asked + 1
			local l = LISTS[c] and LISTS[c][s] if not l then return nil end
			local out = {} for k, v in pairs(l) do local x = {} for i, id in ipairs(v) do x[i] = id end out[k] = x end return out
		end,
	}
	local class = "WARRIOR"
	local tree, roles = "fury", nil
	local function Fresh()
		ns.providers.bis = nil
		for i = #ns.providerOrder, 1, -1 do if ns.providerOrder[i] == "bis" then table.remove(ns.providerOrder, i) end end
		I.failed, OA.on = {}, nil
		OA.Forget()
		B.Forget()
		B.AtlasLoot.Forget()
		I._.SetupOneForAll()
		I._.SetupBis()
		ns:AliasesChanged()
	end
	local ok, err = pcall(function()
		ns.providers, ns.providerOrder = {}, {}
		for _, id in ipairs(save.order) do
			if id ~= "bis" then ns.providers[id] = save.providers[id]; ns.providerOrder[#ns.providerOrder + 1] = id end
		end
		_G.UnitClass = function() return class, class end
		C_Item.GetItemNameByID = function(id) return "Item " .. id end
		C_Item.IsEquippedItem = function(id) return id == 100 end
		C_Item.GetItemCount = function(id) return id == 201 and 1 or 0 end
		F.TalentTree = function() return tree end
		F.MyRoles = function() return roles and { roles } or nil end
		_G.OneForAll = _G.OneForAll or {}
		_G.OneForAll_API = API
		Fresh()
		local p = ns.providers.bis
		check(p and ns:ResolveProvider("bis") == p and ns:ResolveProvider("bestinslot") == p, "OneForAll's API has the lists: @bis")
		local rows = ns:GetEntries(p)
		check(#rows == 15, "the warrior's three specs, every item a row: " .. #rows)
		local fury = {}
		for _, e in ipairs(rows) do if e.bisSpec == "Fury" then fury[#fury + 1] = e end end
		-- (1.12.8, the player: "sort them in order by their alternatives rankings, bis > alt1 > alt2") every BiS pick
		-- first, then the first alternatives, then the second, the slots in order within each; a pair's alternatives once
		check(Ids(fury) == "100 200 203 300 301 101 201 202 204", "BiS, then alternative 1, then 2, slots in order: " .. Ids(fury))
		local ranks = {}
		for _, e in ipairs(rows) do if e.bisSpec == "Fury" then ranks[#ranks + 1] = e.bisRank end end
		check(table.concat(ranks, " ") == "1 1 1 1 1 2 2 3 3", "ranks in order: " .. table.concat(ranks, " "))
		check(Ids(rows):find("^110 500 111 ") ~= nil, "each spec kept together, Arms first: " .. Ids(rows))
		local byId = {}
		for _, e in ipairs(fury) do byId[e.itemID] = e end
		check(byId[200].bisRank == 1 and byId[203].bisRank == 1 and byId[201].bisRank == 2 and byId[200].bisSlot == "finger",
			"both rings' picks rank 1 (one slot, Ring)")
		check(byId[100].have == "equipped" and byId[100].isDone and byId[100].detail:find(ns.L["worn"], 1, true) and byId[201].have == "bags"
			and not byId[101].isDone, "what you wear and carry: " .. byId[100].detail)
		check(byId[100].detail:find("Fury", 1, true) and byId[100].detail:find(ns.L["BiS"], 1, true) and byId[101].detail:find(ns.L["alternative %d"]:format(1), 1, true),
			"its spec and rank said: " .. byId[101].detail)
		-- (review) where an item comes from: @loot's detail, its list walked for the lists' items once, not every time
		-- @bis is made again
		do
			local lootWas, LD, walked = ns.providers.loot, I.LootDetail, 0
			I.LootDetail = function(dd) walked = walked + 1 return LD(dd) end
			ns:RegisterProvider("loot", { label = "Loot", aliases = { "loot" }, collect = function()
				local out = { { name = "Item 100", itemID = 100, key = "l100", detail = "Boss  Place" } }
				for i = 1, 50 do out[#out + 1] = { name = "Other " .. i, itemID = 5000 + i, key = "o" .. i, detail = "Someone  Somewhere" } end
				return out
			end })
			ns:Changed("bis")
			local where
			for _, e in ipairs(ns:GetEntries(ns.providers.bis)) do if e.itemID == 100 then where = e.where end end
			local first = walked
			walked = 0
			ns:Changed("bis")
			ns:GetEntries(ns.providers.bis)
			I.LootDetail = LD
			if lootWas then ns.providers.loot = lootWas else
				ns.providers.loot = nil
				for i = #ns.providerOrder, 1, -1 do if ns.providerOrder[i] == "loot" then table.remove(ns.providerOrder, i) end end
			end
			ns:AliasesChanged()
			ns:Changed("bis")
			check(where == "Boss  Place" and first == 1 and walked == 0, "where it comes from: @loot's; its list read for the lists' items once: "
				.. tostring(where) .. " / " .. first .. " / " .. walked)
		end

		-- your spec: your talents', is:bis
		check(Ids(UI:Search("@bis is:bis sort:list")) == Ids(fury), "is:bis: your talents' spec (Fury): " .. Ids(UI:Search("@bis is:bis sort:list")))
		check(Ids(UI:Search("@bis is:bis is:todo sort:list")) == "200 203 300 301 101 202 204", "is:todo: the ones you don't have: " .. Ids(UI:Search("@bis is:bis is:todo sort:list")))
		check(Ids(UI:Search("@bis spec:prot sort:list")) == "120 600 601", "spec:prot: another of your specs")
		check(Ids(UI:Search("@bis is:bis slot:trinket sort:list")) == "300 301", "slot:trinket: the list's own slot")
		-- (review) slot: takes the words it takes on items: slot:2h, slot:boot, slot:gauntlets... (the lists keep every
		-- weapon in one slot)
		check(Ids(UI:Search("@bis spec:arms slot:2h sort:list")) == "500" and Ids(UI:Search("@bis spec:arms slot:1h sort:list")) == "500",
			"slot:2h, slot:1h: the weapon's list: " .. Ids(UI:Search("@bis spec:arms slot:2h sort:list")))
		local Fits = B.SlotFits
		check(Fits({ bisSlot = "feet" }, "boot") and Fits({ bisSlot = "hands" }, "gauntlets") and Fits({ bisSlot = "legs" }, "leg")
			and Fits({ bisSlot = "waist" }, "girdle") and Fits({ bisSlot = "shoulder" }, "pauldrons") and Fits({ bisSlot = "weapon" }, "two-hand")
			and Fits({ bisSlot = "offhand" }, "off hand") and not Fits({ bisSlot = "head" }, "boot") and Fits({}, "boot") == nil,
			"slot:'s words for items on the lists' slots")
		local f = B.Filter()
		check(f({ itemID = 300 }) and f({ itemID = 202 }) and not f({ itemID = 110 }) and not f({ itemID = 999 }), "is:bis on any item: your spec's list")
		tree = nil
		check(B.Filter()({ itemID = 110 }) and #UI:Search("@bis is:bis") == 15, "no spec known: your class's lists")
		roles, tree = "arms", "fury"
		check(B.MySpec() == "Arms" and B.Filter()({ itemID = 500 }) and not B.Filter()({ itemID = 300 }), "a tree picked in .weights wins")
		roles = nil
		check(B.SpecOfTree("bear", { "Balance", "Feral DPS", "Feral Tank" }) == "Feral Tank" and B.SpecOfTree("feral", { "Feral DPS", "Feral Tank" }) == "Feral DPS"
			and B.SpecOfTree("beastmastery", { "Beast Mastery" }) == "Beast Mastery" and B.SpecOfTree("fury", { "Fury" }) == "Fury", "trees to OneForAll's spec names")

		-- the questions
		local Q = B.Question
		check(B.Line(Q("my bis")) == "@bis is:bis sort:list ", "my bis: " .. tostring(B.Line(Q("my bis"))))
		check(B.Line(Q("bis for my spec")) == "@bis is:bis sort:list ", "bis for my spec")
		check(B.Line(Q("bis i'm missing")) == "@bis is:bis is:todo sort:list ", "bis i'm missing: " .. tostring(B.Line(Q("bis i'm missing"))))
		check(B.Line(Q("bis trinkets")) == "@bis is:bis slot:trinket sort:list " and B.Line(Q("best in slot rings")) == "@bis is:bis slot:finger sort:list ",
			"a slot: " .. tostring(B.Line(Q("best in slot rings"))))
		check(B.Line(Q("bis for arms")) == "@bis spec:arms sort:list " and B.Line(Q("fury warrior bis")) == "@bis spec:fury sort:list ",
			"a spec of yours: " .. tostring(B.Line(Q("fury warrior bis"))))
		check(Q("bis for my mount") == nil and Q("arms trainer") == nil, "not about the lists, or a word it doesn't know: not this question")
		local q = Q("bis for fire mage")
		check(q and q.class == "MAGE" and q.spec == "Fire" and B.Line(q) == nil, "another class's spec: its own answer")
		local got, note = B.Answer(q)
		check(Ids(got) == "800 801" and note:find("Fire", 1, true), "another class's list: " .. Ids(got) .. " / " .. tostring(note))
		got = B.Answer(Q("bis for mages"))
		check(Ids(got) == "800 801 810", "a class alone: every spec of it: " .. Ids(got))
		q = Q("feral tank bis")
		check(q and q.class == "DRUID" and q.spec == "Feral Tank", "two words of a spec: " .. tostring(q and q.spec))
		local rs, said = ns.Questions.Answer("bis i'm missing")
		check(#rs == 7 and tostring(said):find(ns.L["your talents"], 1, true), "the answer and its footer: " .. #rs .. " / " .. tostring(said))

		-- its tooltip, .integrations
		local tip = { lines = {} }
		function tip:SetHyperlink() error("no") end
		function tip:SetText(s) self.lines[#self.lines + 1] = s end
		function tip:AddLine(s) self.lines[#self.lines + 1] = s end
		fury[1].tooltip(fury[1], tip)
		local text = table.concat(tip.lines, "\n")
		check(text:find(ns.L["You're wearing it"], 1, true) and text:find("Fury", 1, true), "its tooltip: " .. text)
		local lines = table.concat(ns.commands.integrations.run(""), "\n")
		check(lines:find(ns.L["BiS lists:"] .. " " .. ns.L["%d from %s (%s)"]:format(7, "OneForAll", "@bis"), 1, true), ".integrations: " .. lines)
		check(text:find(ns.L["Pre-raid BiS lists from OneForAll (wowtbc.gg)"], 1, true) and B.Footer({}, fury):find(ns.L["from %s"]:format("OneForAll"), 1, true),
			"whose lists, said: " .. B.Footer({}, fury))

		-- without the API: none
		_G.OneForAll_API = nil
		Fresh()
		check(not ns.providers.bis and B.Question("my bis") == nil and not B.Filter()({ itemID = 300 }), "without OneForAll's API: no @bis")

		-- (1.12.11, the player: "Atlasloot now has BiS lists; use it as a fallback if OFA is not installed") AtlasLoot's
		-- BestInSlot module: its lists by name ("<Class> <Spec> BiS (Phase N)"), else by key; a table a slot, the position
		-- the rank; the latest phase of a spec; loaded when first asked, out of combat
		local loads, storage = {}, {}
		local function Content(name, slots, tables)
			return { items = tables, GetName = function() return name end, GetNameForItemTable = function(_, i) return slots[i] end }
		end
		local BIS = {
			WarriorFury = Content("Warrior Fury BiS (Phase 0)", { "Head", "Rings", "Twohand", "Main Hand" },
				{ { { 1, 100 }, { 2, 101 } }, { { 1, 200 }, { 2, 203 }, { 3, 201 } }, { { 1, 500 } }, { { 1, 510 }, { 2, 511 } } }),
			WarriorProtection = Content("Warrior Tank BiS (Phase 0)", { "Head", "Off Hand" }, { { { 1, 120 } }, { { 1, 600 }, { 2, 601 } } }),
			WarriorArms = Content("Warrior Arms BiS (Phase 0)", { "Head" }, { { { 1, 110 } } }),
			WarriorArmsP1 = Content("Warrior Arms BiS (Phase 1)", { "Head" }, { { { 1, 111 } } }),
			DruidBear = Content("Druid Tank BiS (Phase 0)", { "Head" }, { { { 1, 701 } } }),
			-- (a name it can't read, a slot it doesn't know: the key, the item's own slot)
			MageArc = Content("Mago Arcano", { "Cabeza" }, { { { 1, 820 } } }),
			GetDifficultys = function() return {} end,
		}
		_G.AtlasLoot = {
			Loader = { GetLootModuleList = function() return { module = { { addonName = "AtlasLootClassic_DungeonsAndRaids" } },
					custom = { { addonName = "AtlasLootClassic_BiS" } } } end,
				LoadModule = function(_, a) loads[#loads + 1] = a; storage[a] = BIS end },
			ItemDB = { Storage = storage, GetItemTable = function(_, addon, key, i) return storage[addon][key].items[i] end },
		}
		C_Item.GetItemInfoInstant = function(id) return id, "Armor", "Cloth", id == 820 and "INVTYPE_HEAD" or "INVTYPE_CHEST" end
		_G.InCombatLockdown = function() return true end
		Fresh()
		p = ns.providers.bis
		check(p and B.Source() == B.AtlasLoot and #loads == 0, "AtlasLoot's module there: @bis, not read yet")
		check(B.Specs("WARRIOR") == nil and #loads == 0 and p.busy(p) == ns.L["AtlasLoot's BiS lists load after combat"],
			"in combat: its module isn't loaded, and says so")
		-- (review) @bis made in combat (nothing to read yet) is made again when combat ends; is:bis's items for a
		-- character whose spec isn't known aren't kept empty
		tree = nil
		check(#ns:GetEntries(p) == 0 and next(B.MyIds() or {}) == nil, "(in combat: nothing yet)")
		_G.InCombatLockdown = save.combat
		check(B.MyIds() and B.MyIds()[100] ~= nil, "out of combat, no spec known: your class's lists read, not kept empty")
		check(#ns:GetEntries(p) == 0, "(@bis as made in combat, until it ends)")
		T.Fire("PLAYER_REGEN_ENABLED")
		check(#ns:GetEntries(p) > 0, "combat over: @bis made again with AtlasLoot's lists: " .. #ns:GetEntries(p))
		tree = "fury"
		_G.InCombatLockdown = save.combat
		check(table.concat(B.Specs("WARRIOR") or {}, ",") == "Arms,Fury,Protection" and #loads == 1 and loads[1] == "AtlasLootClassic_BiS"
			and p.busy(p) == nil, "out of combat: loaded once, its specs: " .. table.concat(B.Specs("WARRIOR") or {}, ","))
		check(table.concat(B.Specs("DRUID") or {}, ",") == "Feral Tank" and table.concat(B.Specs("MAGE") or {}, ",") == "Arcane",
			"a druid's tank list is Feral Tank; a key read when the name says nothing (MageArc: Arcane)")
		check((B.List("MAGE", "Arcane") or {}).head ~= nil, "a slot it doesn't name: its item's own slot")
		rows = ns:GetEntries(p)
		fury = {}
		for _, e in ipairs(rows) do if e.bisSpec == "Fury" then fury[#fury + 1] = e end end
		check(Ids(fury) == "100 200 500 510 101 203 511 201", "the position is the rank, rings too; the weapon tables one slot: " .. Ids(fury))
		local arms = {}
		for _, e in ipairs(rows) do if e.bisSpec == "Arms" then arms[#arms + 1] = e end end
		check(Ids(arms) == "111", "the latest phase of a spec: " .. Ids(arms))
		check(Ids(UI:Search("@bis is:bis sort:list")) == Ids(fury), "is:bis: your talents' spec from AtlasLoot's lists")
		tip.lines = {}
		fury[1].tooltip(fury[1], tip)
		text = table.concat(tip.lines, "\n")
		check(text:find(ns.L["BiS lists from AtlasLoot's BestInSlot module (Phase %d)"]:format(0), 1, true), "its tooltip names AtlasLoot: " .. text)
		check(B.Footer({}, fury):find(ns.L["from %s"]:format("AtlasLoot"), 1, true), "the footer too: " .. B.Footer({}, fury))
		lines = table.concat(ns.commands.integrations.run(""), "\n")
		check(lines:find(ns.L["BiS lists:"] .. " " .. ns.L["%d from %s (%s)"]:format(5, "AtlasLoot", "@bis"), 1, true), ".integrations: " .. lines)
		check(#loads == 1, "read once: " .. #loads)
		-- OneForAll's API there too: its lists (OneForAll first)
		_G.OneForAll_API = API
		Fresh()
		check(B.Source() == B.OneForAll and #ns:GetEntries(ns.providers.bis) == 15, "both: OneForAll's lists")
		-- (review) the first source with lists for your class: OneForAll's API without them, AtlasLoot's
		do
			local war = LISTS.WARRIOR
			LISTS.WARRIOR = nil
			Fresh()
			local pb = ns.providers.bis
			check(pb and B.Source() == B.AtlasLoot and #ns:GetEntries(pb) > 0, "OneForAll without your class's lists: AtlasLoot's: "
				.. tostring(pb and #ns:GetEntries(pb)))
			LISTS.WARRIOR = war
			Fresh()
		end
		-- (1.12.12, the player: "allow users to specify which sources they prefer for priority in Terminal; can be a dot
		-- setting") .sources bis atlasloot: AtlasLoot's lists first; the order said; reset
		local src = ns.commands.sources
		local said = table.concat(src.run("bis atlasloot"), "\n")
		local has510 = false
		for _, e in ipairs(ns:GetEntries(ns.providers.bis)) do if e.itemID == 510 then has510 = true end end
		check(B.Source() == B.AtlasLoot and has510 and said:find(ns.L["%s: %s, now %s"]:format("bis (@bis)", "AtlasLoot > OneForAll", "AtlasLoot"), 1, true),
			".sources bis atlasloot: AtlasLoot's lists: " .. said)
		-- (review) AtlasLoot first, nothing in it for your class: OneForAll's
		do
			LISTS.PRIEST = { Holy = { head = { 900 } } }
			class = "PRIEST"
			ns:Changed("bis")
			check(B.Source() == B.OneForAll and Ids(ns:GetEntries(ns.providers.bis)) == "900", "AtlasLoot first without your class's lists: OneForAll's: "
				.. Ids(ns:GetEntries(ns.providers.bis)))
			class, LISTS.PRIEST = "WARRIOR", nil
			B.Forget()
			ns:Changed("bis")
		end
		-- (what's kept: only the topic's own sources, once each; any left out after them)
		ns.db.sourceOrder = { bis = { "tsm", "atlasloot", "atlasloot" } }
		check(table.concat(ns.Sources.Order("bis"), ",") == "atlasloot,oneforall", "a kept order read safely: " .. table.concat(ns.Sources.Order("bis"), ","))
		-- (review) worked out once while the saved order stands (AN.Price asks on every price not kept); a saved order put
		-- in its place read again
		check(ns.Sources.Order("bis") == ns.Sources.Order("bis"), "the order worked out once while it stands")
		ns.db.sourceOrder = { bis = { "oneforall" } }
		check(table.concat(ns.Sources.Order("bis"), ",") == "oneforall,atlasloot", "a saved order put in its place: read again: "
			.. table.concat(ns.Sources.Order("bis"), ","))
		ns.Sources.Set("bis", "atlasloot")
		check(table.concat(ns.Sources.Order("bis"), ",") == "atlasloot,oneforall", ".sources: the new order")
		check(src.run("bis tsm")[1] == ns.L["Not one of these: %s"]:format("oneforall, atlasloot"), "an addon that isn't one of its: said")
		check(src.run("mounts ofa")[1] == ns.L["Not one of these: %s"]:format(table.concat(ns.Sources.list, ", ")) and #ns.Sources.list == 5,
			"a topic there isn't: said, naming the five: " .. src.run("mounts ofa")[1])
		local all = table.concat(src.run(""), "\n")
		check(all:find("bis (@bis)", 1, true) and all:find("prices (ahprice)", 1, true) and all:find("upgrades (is:upgrade)", 1, true)
			and all:find("itemsets (@itemset)", 1, true) and all:find("books (@book)", 1, true), ".sources lists every topic: " .. all)
		src.run("reset")
		check(ns.db.sourceOrder == nil and B.Source() == B.OneForAll, "reset: OneForAll's first again")
		-- (and @loot leaves the module out: its lists aren't where items drop)
		check(table.concat(I.LootModules(_G.AtlasLoot.Loader.GetLootModuleList()), ",") == "AtlasLootClassic_DungeonsAndRaids",
			"@loot indexes every loot module but the BiS lists: " .. table.concat(I.LootModules(_G.AtlasLoot.Loader.GetLootModuleList()), ","))
		-- its module not installed: no lists from it
		_G.OneForAll_API = nil
		_G.AtlasLoot.Loader.GetLootModuleList = function() return { module = { { addonName = "AtlasLootClassic_DungeonsAndRaids" } }, custom = {} } end
		storage.AtlasLootClassic_BiS = nil
		Fresh()
		check(not ns.providers.bis, "AtlasLoot without its BiS module: no @bis")
	end)
	_G.AtlasLoot, C_Item.GetItemInfoInstant, _G.InCombatLockdown = save.atlas, save.instant, save.combat
	B.AtlasLoot.Forget()
	_G.OneForAll, _G.OneForAll_API = save.lib, save.api
	ns.providers, ns.providerOrder = save.providers, save.order
	ns:AliasesChanged()
	ns.Print, I.failed, OA.on, _G.UnitClass = save.print, save.failed, save.on, save.class
	C_Item.GetItemNameByID, C_Item.IsEquippedItem, C_Item.GetItemCount = save.name, save.equipped, save.count
	F.TalentTree, F.MyRoles, ns.db.easyMode = save.tree, save.roles, save.easy
	OA.Forget()
	B.Forget()
	UI:Hide(); FlushAll()
	if not ok then check(false, "oneforall_bis: " .. tostring(err)) end
end
