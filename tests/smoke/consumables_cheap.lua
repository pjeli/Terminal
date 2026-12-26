-- What could take each pick's place, and "cheap consumables" (1.15.16): each job of the best set, by what gives most for
-- its price (TradeSkillMaster's or Auctionator's), at least half as strong.
local T = ...
local ns, UI, check = T.ns, T.UI, T.check
local CN, F, L, AN = ns.Consumables, ns.Filters, ns.L, ns.Auctionator
io.write("[cheap consumables, and what could take each one's place]\n")

local env, Restore = assert(loadfile("Terminal/tests/lib/consumables_game.lua"))(T)
setfenv(1, env)
function BCLine(text) local q = ns.BestConsumables.Question(text) return q and ns.BestConsumables.Line(q) or "none" end
local save = { tsm = rawget(_G, "TSM_API"), atr = rawget(_G, "Auctionator"), loading = F.loading }

local ok, err = pcall(function()
	ns.db.easyMode = false; UI:EasyChanged()
	_G.TSM_API, _G.Auctionator = nil, nil
	w, level = F.ROLES.WARRIOR[2][2], 60
	given[12451], given[12460], given[8410] = { 4 }, { 4 }, { 4 }
	CN.Forget(); AN.Forget()
	local function Row(query, id) ns:Changed("supply") for _, e in ipairs(UI:SearchText(query)) do if e.itemID == id then return e end end end
	local function Instead(id)
		local e, t = Row("@supply is:best", id), {}
		for i, o in ipairs(e and e.instead or {}) do t[i] = o.itemID end
		return table.concat(t, " ")
	end

	-- beside each pick, one or two that do the same for you
	check(Instead(13452) == "9224 9187" or Instead(13452):find("9187", 1, true) ~= nil, "the Mongoose: or Greater Agility: " .. Instead(13452))
	check(Instead(18262):find("^12404") ~= nil, "the Elemental stone: or the Dense one: " .. Instead(18262))
	local e = Row("@supply is:best", 13452)
	check(e.detail:find(L["or %s"]:format("Thing "), 1, true) ~= nil and not e.detail:find(L["Lv %d"]:format(e.level), 1, true), "its row says so, in its level's place: " .. e.detail)
	local lines = {}
	e.tipMore(e, { AddLine = function(_, s) lines[#lines + 1] = s end })
	check(#lines == #e.instead and lines[1]:find(CN.Says(e.instead[1].it), 1, true) ~= nil, "its tooltip: what each gives: " .. tostring(lines[1]))
	for _, x in ipairs(UI:SearchText("@supply is:best")) do
		for _, o in ipairs(x.instead or {}) do
			check(not o.best and o.usableNow, "what takes its place isn't a pick itself: " .. o.itemID)
			check((o.gives.int or 0) <= 0 and (o.gives.spi or 0) <= 0, "a warrior's isn't a caster's: " .. x.itemID .. ": " .. o.itemID)
		end
		check(#(x.instead or {}) <= 2, "two at most")
	end
	me, w = { "Hunter", "HUNTER", 3 }, F.ROLES.HUNTER[1][2]
	for _, o in ipairs(Row("@supply is:best", 13452).instead or {}) do check((o.gives.agi or 0) + (o.gives.str or 0) > 0, "a hunter's Mongoose isn't the Owl: " .. o.itemID) end
	me, w = { "Priest", "PRIEST", 5 }, F.ROLES.PRIEST[2][2]
	check(not Instead(20747):find("18262", 1, true), "a healer's oil isn't a sharpening stone: " .. Instead(20747))
	me, w = { "Warrior", "WARRIOR", 1 }, F.ROLES.WARRIOR[2][2]

	-- no prices: said, nothing guessed
	local res = UI:SearchText("cheap consumables")
	check(#res == 1 and res[1].name == L["Needs TradeSkillMaster or Auctionator: they know the auction house's prices"], "no price addon: said: " .. tostring(res[1] and res[1].name))
	check(Ids("@supply is:cheap") == "", "and none is called cheap")

	-- (the flask 100g, the Mongoose 8g, Greater Agility 50s, the Elemental stone 5g, the Dense one 20s)
	local PRICE = { [13510] = 1000000, [13452] = 80000, [9187] = 5000, [18262] = 50000, [12404] = 2000, [13442] = 9000, [20452] = 8000,
		[247755] = 7000, [12451] = 30000, [10310] = 100, [929] = 300, [13446] = 1200, [118] = 5 }
	_G.TSM_API = { ToItemString = function(x) return "i:" .. tostring(x):match("%d+") end,
		GetCustomPriceValue = function(k, s) return k == "DBMinBuyout" and PRICE[tonumber(s:match("%d+"))] or nil end }
	AN.Forget()
	local got = " " .. Ids("@supply is:cheap sort:buycost") .. " "
	check(got:find(" 9187 ", 1, true) and not got:find(" 13452 ", 1, true), "Greater Agility, not the Mongoose at sixteen times the price: " .. got)
	check(got:find(" 12404 ", 1, true) and not got:find(" 18262 ", 1, true), "the Dense stone: " .. got)
	check(not got:find(" 13510 ", 1, true), "no flask that costs more than all the rest: " .. got)
	check(got:find(" 10310 ", 1, true) or not got:find(" 929 ", 1, true), "only what does the job")
	for id in got:gmatch("%d+") do check(PRICE[tonumber(id)] ~= nil, "none without a price: " .. id) end
	local set = CN.Cheap()
	local sum = 0
	for _, x in pairs(set.by) do sum = sum + x.cost end
	check(sum == set.total and sum > 0 and set.dear[1] and set.dear[1].e.itemID == 13510 and #set.unpriced > 0, "what they come to, what was left out")
	check(CN.Cheap() == set, "worked out once while neither list nor prices change")
	AN.Forget()
	check(CN.Cheap() ~= set, "again once the prices may have changed")
	res = UI:SearchText("cheap consumables")
	local note = UI.answerNote or ""
	check(note:find(L["one of each for %s"]:format(ns.Money(sum)), 1, true) and note:find("Thing 13510", 1, true) and note:find("TSM", 1, true), "the footer: the sum, the flask left out, whose prices: " .. note)
	local prev, said = 0, false
	for _, x in ipairs(res) do
		local c = AN.CostOf(x.itemID)
		check(c >= prev, "the cheapest first")
		prev = c
		if x.itemID == 9187 then said = x.detail:find(ns.Money(5000), 1, true) and x.detail:find(L["instead of %s"]:format("Thing 13452 (" .. ns.Money(80000) .. ")"), 1, true) end
	end
	check(said, "the row: its price, and what it's instead of")
	-- the Mongoose cheaper than what it's worth more: itself
	PRICE[13452] = 5200
	AN.Forget()
	check((" " .. Ids("@supply is:cheap") .. " "):find(" 13452 ", 1, true) ~= nil, "as cheap as the lesser one: the Mongoose itself (prices changed: worked out again)")
	PRICE[13452] = 80000
	-- the Grizzly in the Mongoose's place gives more Strength than the scroll in Juju Power's
	PRICE[250351], PRICE[10310], sold[10310] = 4000, 100, true
	CN.Forget(); AN.Forget()
	got = " " .. Ids("@supply is:cheap") .. " "
	check(got:find(" 250351 ", 1, true) and not got:find(" 10310 ", 1, true), "a scroll the elixir makes needless isn't bought: " .. got)
	PRICE[250351], PRICE[10310], sold[10310] = nil, nil, nil
	CN.Forget()
	-- one you have costs nothing more, its price unknown or not
	AN.Forget(); held[13454] = nil; held[8410] = 3
	check((" " .. Ids("@supply is:cheap") .. " "):find(" 8410 ", 1, true) ~= nil, "no price, but three in your bags: listed")
	held[8410] = nil

	-- one kind: the good ones, the cheapest first
	check(BCLine("cheap healing potion") == "@supply purpose:healing is:usable strong:you buycost:>0 sort:buycost ", BCLine("cheap healing potion"))
	sold[929], sold[13446], sold[118] = true, true, true
	CN.Forget()
	check(Ids("cheap healing potion") == "13446", "not the Minor one, the cheapest of all: " .. Ids("cheap healing potion"))
	check(BCLine("cheap agility elixir") == "@supply purpose:elixir purpose:agility is:usable strong:agility buycost:>0 sort:buycost ", BCLine("cheap agility elixir"))
	check(Ids("cheap agility elixir") == "9187 13452", "by the Agility they give: " .. Ids("cheap agility elixir"))
	check(BCLine("budget consumes") == "@supply is:cheap sort:buycost " and BCLine("cheap but good consumables") == BCLine("budget consumes"), "said other ways")
	check(BCLine("cheap") == "none" and BCLine("cheapest mount") == "none", "nothing else cheap is this")
	check(ns.CraftProfit.Question("cheap consumables") == nil, "nor a craft's")
	check(Ids("@supply buycost:<30s purpose:weapon") == "12404", "buycost: as a filter")
	for _, k in ipairs({ "buycost", "strong", "purpose" }) do check((F.APPLIES[k]["*"] or {})[1] == "supply", k .. ": is this list's") end
	check(F._.KEYS.strong("bogus") == nil, "strong: takes you, or a stat")
end)
_G.TSM_API, _G.Auctionator, F.loading = save.tsm, save.atr, save.loading
AN.Forget()
Restore()
check(ok, "cheap consumables: " .. tostring(err))
