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
		equipped = C_Item.IsEquippedItem, count = C_Item.GetItemCount, tree = F.TalentTree, roles = F.MyRoles, easy = ns.db.easyMode }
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
		I._.SetupOneForAll()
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

		-- your spec: your talents', is:bis
		check(Ids(UI:Search("@bis is:bis sort:list")) == Ids(fury), "is:bis: your talents' spec (Fury): " .. Ids(UI:Search("@bis is:bis sort:list")))
		check(Ids(UI:Search("@bis is:bis is:todo sort:list")) == "200 203 300 301 101 202 204", "is:todo: the ones you don't have: " .. Ids(UI:Search("@bis is:bis is:todo sort:list")))
		check(Ids(UI:Search("@bis spec:prot sort:list")) == "120 600 601", "spec:prot: another of your specs")
		check(Ids(UI:Search("@bis is:bis slot:trinket sort:list")) == "300 301", "slot:trinket: the list's own slot")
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
		check(lines:find(ns.L["pre-raid BiS lists of %d specs (@bis)"]:format(7), 1, true), ".integrations: " .. lines)

		-- without the API: none
		_G.OneForAll_API = nil
		Fresh()
		check(not ns.providers.bis and B.Question("my bis") == nil and not B.Filter()({ itemID = 300 }), "without OneForAll's API: no @bis")
	end)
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
