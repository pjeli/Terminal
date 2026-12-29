-- What a token or a currency buys (Search/Questions/Tokens.lua's ns.BuyWith, 1.16.5): the question, buywith:, sort:buywith,
-- each row with its price; the prices themselves are AtlasLoot's, kept by its index (lootindex.lua).
local T = ...
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local I, BW, L = ns.Integrations, ns.BuyWith, ns.L
local loot = I.loot

io.write("[buywith: what undermine reals buy]\n")
local back = T.KeepLists()
local was = { prices = loot.prices, name = C_Item.GetItemNameByID, count = C_Item.GetItemCount, cur = rawget(_G, "C_CurrencyInfo"),
	side = _G.UnitFactionGroup, easy = ns.db.easyMode }
local ok, err = pcall(function()
	local NAMES = { [226404] = "Tarnished Undermine Real", [19182] = "Darkmoon Faire Prize Ticket", [22523] = "Insignia of the Dawn",
		[1] = "Arcanoweave Cloak", [2] = "Magician's Cord", [3] = "Adaptive Combat Assistant", [4] = "Packmule Treat", [5] = "Horde Treat",
		[6] = "Orb of the Darkmoon", [7] = "Hogger's Trousers" }
	C_Item.GetItemNameByID = function(id) return NAMES[id] end
	C_Item.GetItemCount = function(id) return id == 226404 and 80 or 0 end
	_G.C_CurrencyInfo = setmetatable({ GetCurrencyInfo = function(id) return id == 3402 and { name = "Merchant's Favor", quantity = 1500 } or nil end },
		{ __index = was.cur or {} })
	_G.UnitFactionGroup = function() return "Alliance" end
	local REAL, ALLY, HORDE = "Tarnished Undermine Real  Tarnished Undermine Reals", "Rewards  Azeroth Commerce Authority (Alliance)",
		"Rewards  Durotar Supply and Logistics (Horde)"
	local rows = { { 3, REAL, 226404, 125 }, { 1, REAL, 226404, 75 }, { 2, REAL, 226404, 100 }, { 4, ALLY, 12219, 1500 }, { 5, HORDE, 12219, 1500 },
		{ 6, "Prizes  Darkmoon Faire", 19182, 1200 }, { 7, "Hogger  Elwynn Forest" } }
	loot.prices = {}
	local list = {}
	for _, r in ipairs(rows) do
		local key = "al:" .. r[1]
		list[#list + 1] = { key = key, name = NAMES[r[1]], itemID = r[1], detail = r[2], kind = "loot" }
		if r[3] then loot.prices[key] = { r[3], r[4] } end
	end
	ns:RegisterProvider("loot", { label = "Loot", aliases = { "loot" }, collect = function() return list end })
	ns:AliasesChanged()
	local function Names(res) local t = {} for _, e in ipairs(res) do t[#t + 1] = tostring(e.name) end return table.concat(t, ", ") end

	for _, easy in ipairs({ false, true }) do
		ns.db.easyMode = easy; UI:EasyChanged()
		local mode = easy and "Simple: " or "Advanced: "
		for _, said in ipairs({ "what can i buy with undermine reals", "what do undermine reals buy", "What can I buy with my Tarnished Undermine Reals?",
			"what does an undermine real buy", "what to spend reals on" }) do
			local res = UI:SearchText(said)
			check(Names(res) == "Arcanoweave Cloak, Magician's Cord, Adaptive Combat Assistant" and res[1].detail == "75 Tarnished Undermine Real",
				mode .. said .. ": the cheapest first, each with its price: " .. Names(res) .. " / " .. tostring(res[1] and res[1].detail))
		end
		check(Names(UI:SearchText("what can i buy with 100 reals")) == "Arcanoweave Cloak, Magician's Cord", mode .. "100 of them: what they're enough for")
		local fav = UI:SearchText("what can i buy with merchant's favor")
		check(Names(fav) == "Packmule Treat" and fav[1].detail:find("1,500 Merchant's Favor", 1, true) and fav[1].detail:find("Rewards", 1, true),
			mode .. "Merchant's Favor: your faction's, with the page: " .. Names(fav) .. " / " .. tostring(fav[1] and fav[1].detail))
		check(Names(UI:SearchText("what do prize tickets buy")) == "Orb of the Darkmoon", mode .. "prize tickets")
		local none = UI:SearchText("what can i buy with 10 reals")
		check(#none == 1 and none[1].name == L["Nothing AtlasLoot lists costs that little"], mode .. "too few: said: " .. Names(none))
	end
	ns.db.easyMode = false; UI:EasyChanged()
	local q = BW.Question("what can i buy with undermine reals")
	check(q and BW.Line(q) == "@loot buywith:undermine_reals sort:buywith " and BW.Footer(q):find("you have 80", 1, true)
		and BW.Footer(BW.Question("what does favor buy")):find("you have 1,500", 1, true), "its line, and how many you have: " .. tostring(q and BW.Footer(q)))
	for _, said in ipairs({ "darkmoon rewards", "dawn rewards", "what can i buy with honor", "what can i buy", "favor recipes", "undermine reals",
		"what do i do", "what can i buy at honored" }) do
		check(BW.Question(said) == nil, said .. ": not a currency's")
	end
	check(Names(UI:SearchText("@loot buywith:reals:75")) == "Arcanoweave Cloak" and #UI:SearchText("@loot buywith:gold") == 0, "buywith: in Advanced mode")
	-- (1.16.7, the player's screenshot) a plain search: the cost on the row as it's drawn, and Sort offers it, either way
	ns.providers.loot = nil
	for i = #ns.providerOrder, 1, -1 do if ns.providerOrder[i] == "loot" then table.remove(ns.providerOrder, i) end end
	local wasOn, wasMeta, wasRows, AL, loaded = loot.on, loot.meta, loot.rows, _G.AtlasLoot, C_AddOns.IsAddOnLoaded
	local after, wasStarted, wasUnnamed, wasFrame, wasListening = C_Timer.After, loot.startedAt, loot.unnamed, loot.nameFrame, loot.listening
	C_Timer.After = function() end -- (its index isn't read here)
	_G.AtlasLoot, C_AddOns.IsAddOnLoaded = { ItemDB = { Storage = {} }, Loader = {} }, function(n) return n == "AtlasLootClassic" end
	loot.on = false
	I._.SetupAtlasLoot()
	C_Timer.After = after
	loot.rows = {}
	for i, e in ipairs(list) do
		loot.rows[i] = setmetatable({ _compact = true, key = e.key, name = e.name, _lname = ns.Lower(e.name), itemID = e.itemID, detail = e.detail, _ltext = ns.Lower(e.detail) }, loot.meta)
	end
	ns:Changed("loot"); ns:AliasesChanged()
	local function Drawn()
		local t = {}
		for i = 1, math.min(#UI.results, UI.MAX_ROWS) do if UI.rows[i]:IsShown() then t[#t + 1] = tostring(UI.rows[i].detail:GetText()) end end
		return table.concat(t, " | ")
	end
	for _, easy in ipairs({ false, true }) do
		ns.db.easyMode = easy; UI:EasyChanged()
		local mode, B = easy and "Simple: " or "Advanced: ", ns.Bar
		UI:Open(""); UI:SetQuery(easy and "undermine reals" or "@loot undermine reals"); FlushAll()
		local d = Drawn()
		check(#UI.results == 3 and d:find("75 Tarnished Undermine Real", 1, true) and d:find("100 Tarnished", 1, true) and d:find("125 Tarnished", 1, true)
			and not d:find("Reals", 1, true), mode .. "a plain search: each row's cost, not the page's name twice: " .. d)
		if easy then -- (the bar; Advanced types it)
			-- (after the question, sorted by it already: the plain search picked still starts with the cheapest)
			UI:SetQuery("what can i buy with undermine reals"); FlushAll()
			UI:SetQuery("undermine reals"); FlushAll()
			local offered
			for _, o in ipairs(B.Options("sort")) do if o.id == "buywith" then offered = o.label end end
			check(offered == L["What it costs"], mode .. "Sort offers it: " .. tostring(offered))
			B.Pick("sort", "buywith"); FlushAll()
		else UI:SetQuery("@loot undermine reals sort:buywith "); FlushAll() end
		check(Drawn() == "75 Tarnished Undermine Real | 100 Tarnished Undermine Real | 125 Tarnished Undermine Real", mode .. "sorted, the cheapest first: " .. Drawn())
		if easy then B.Pick("sort", "buywith"); FlushAll() else UI:SetQuery("@loot undermine reals sort:-buywith "); FlushAll() end
		check(Drawn() == "125 Tarnished Undermine Real | 100 Tarnished Undermine Real | 75 Tarnished Undermine Real", mode .. "the other way round: the dearest first: " .. Drawn())
		B.Reset(); FlushAll()
		check(Names(UI:SearchText("undermine reals cheapest first")) == "Arcanoweave Cloak, Magician's Cord, Adaptive Combat Assistant", mode .. "said in words")
		UI:SetQuery(easy and "hogger" or "@loot hogger"); FlushAll()
		check(Drawn():find("Hogger  Elwynn Forest", 1, true), mode .. "one with no price: where it's from: " .. Drawn())
	end
	UI:Hide(); FlushAll()
	loot.on, loot.meta, loot.rows, _G.AtlasLoot, C_AddOns.IsAddOnLoaded = wasOn, wasMeta, wasRows, AL, loaded
	loot.startedAt, loot.unnamed, loot.nameFrame, loot.listening = wasStarted, wasUnnamed, wasFrame, wasListening
	ns.db.easyMode = false; UI:EasyChanged()
	loot.prices = {}
	check(BW.Question("what can i buy with undermine reals") == nil, "without AtlasLoot's prices: a search")
end)
loot.prices, C_Item.GetItemNameByID, C_Item.GetItemCount, _G.C_CurrencyInfo = was.prices, was.name, was.count, was.cur
_G.UnitFactionGroup, ns.db.easyMode = was.side, was.easy
back(); ns:AliasesChanged(); UI:EasyChanged(); UI:Hide(); FlushAll()
if not ok then check(false, "buywith: " .. tostring(err)) end
