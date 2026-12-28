-- What to cook for profit (1.16.1): the Legacy Tree's Master Chef and Bartering counted, a vendor's own prices for the
-- mats, what sells in a day (sort:daily), and the advice on top. TSM, the tree and the recipes are mocked.
local T = ...
local RestoreLists = T.KeepLists()
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local CP, AN, P, L, LG = ns.CraftProfit, ns.Auctionator, ns.Pipes, ns.L, ns.Legacy
local function Names(rows)
	local t = {}
	for i, e in ipairs(rows) do t[i] = tostring(e.name) end
	return table.concat(t, " | ")
end
local function Has(s, w) return tostring(s):find(w, 1, true) ~= nil end
io.write("[what to cook for profit]\n")
do
	-- (2589: Linen Cloth, what tells that TSM has its region's sales at all)
	local MIN = { [1] = 100, [2] = 300, [11] = 1000, [12] = 9000, [13] = 5000, [14] = 100, [16] = 400, [2589] = 5 }
	local MARKET = { [11] = 1200, [12] = 2000 }
	local SOLD = { [11] = 500, [12] = 100, [13] = 2.2, [2589] = 900 }
	local PAYS = { [14] = 300 }
	local RANK = { [110289] = 2, [110286] = 0 }
	local save = { tsm = rawget(_G, "TSM_API"), atr = rawget(_G, "Auctionator"), info = C_Item.GetItemInfo, name = C_Item.GetItemNameByID, easy = ns.db.easyMode,
		field = ns.Integrations.ItemField, sch = C_TradeSkillUI.GetRecipeSchematic, profs = ns.Professions.PlayerProfessions, loading = ns.Filters.loading,
		traits = _G.C_Traits, sold = ns.db.vendorItems, spell = C_Spell.GetSpellName }
	_G.TSM_API = { ToItemString = function(x) return "i:" .. tostring(x):match("%d+") end,
		GetCustomPriceValue = function(key, s)
			local id = tonumber(s:match("%d+"))
			if key == "DBMinBuyout" then return MIN[id] elseif key == "DBMarket" then return MARKET[id] end
			if key == "DBRegionSoldPerDay * 1000 + 1" then return SOLD[id] and SOLD[id] * 1000 + 1 end
		end }
	_G.Auctionator = nil
	_G.C_Traits = { GetConfigIDByTreeID = function(t) return t == LG.TREES[1] and 900 or nil end,
		GetTreeCurrencyInfo = function() return { { traitCurrencyID = LG.POINTS_CURRENCY, quantity = 3 } } end,
		GetNodeInfo = function(c, n) if c == 900 and RANK[n] then return { maxRanks = n == 110289 and 5 or 2, activeRank = RANK[n] } end end }
	C_Spell.GetSpellName = function(id) return id == 1225457 and "Master Chef" or id == 1225459 and "Bartering" or save.spell(id) end
	C_Item.GetItemNameByID = function(id) return "Thing " .. id end
	C_Item.GetItemInfo = function(id)
		id = tonumber(id) or tonumber(tostring(id):match("item:(%d+)"))
		return "Thing " .. id, "|cffffffff|Hitem:" .. id .. "|h[x]|h|r", 1, 1, 1, "Consumable", "Food", 20, "", 1, PAYS[id] or 1, 0, 5, 0
	end
	ns.Integrations.ItemField = function() return nil end -- (no Questie: the spices' price is Terminal's own)
	C_TradeSkillUI.GetRecipeSchematic = function(id) return { quantityMin = id == 603 and 2 or 1, reagentSlotSchematics = {} } end
	ns.Professions.PlayerProfessions = function() return { { name = "Cooking", skillLine = 185, rank = 300, max = 300 }, { name = "Tailoring", skillLine = 197, rank = 300, max = 300 } }, true end
	ns.db.vendorItems = {}
	local function R(id, name, item, reagents, tailor)
		return { key = id, name = name, recipeID = id, makesItem = item, reagents = reagents, kind = "recipes", profName = tailor and "Tailoring" or "Cooking", profID = tailor and 197 or 185, difficulty = 1 }
	end
	local chops, wings, soup, bread, belt = R(601, "Chops", 11, { { 1, 1 }, { 2692, 2 } }), R(602, "Wings", 12, { { 2, 1 } }), R(603, "Soup", 13, { { 1, 1 } }),
		R(604, "Bread", 14, { { 1, 1 } }), R(605, "Belt", 16, { { 1, 1 } }, true)
	local rows = { chops, wings, soup, bread, belt }
	local rp = ns.providers.recipes
	local keep = { e = rp._entries, d = rp._dirty, c = rp.collect }
	rp.collect = function() return rows end
	rp._dirty = true; ns:Changed("recipes")
	local function Again() LG.ForgetPerks(); AN.Forget(); P.ClearCrafts(); P.ClearSteps(); ns.Filters.ClearCache() end
	Again()
	local ok, err = pcall(function()
		-- the tree's ranks
		local rank, max, pct, most = LG.Perk("chef")
		check(rank == 2 and max == 5 and pct == 20 and most == 50, "[chef] Master Chef 2/5: 20%, 50% at most: " .. tostring(rank) .. "/" .. tostring(max) .. " " .. tostring(pct))
		-- the vendor's price of Hot Spices (40 copper), and Bartering's 10% off
		check(AN.VendorBuy(2692) == 40 and CP.Cost(chops) == 180, "[chef] spices at the vendor's price, no addon asked: " .. tostring(CP.Cost(chops)))
		RANK[110286] = 2; Again()
		check(AN.VendorBuy(2692) == 36 and CP.Cost(chops) == 172, "[chef] Bartering 2/2: 10% off them: " .. tostring(AN.VendorBuy(2692)))
		ns.db.vendorItems[2692] = 30; ns.db.vendorItems[99] = 70; ns.db.vendorItems[98] = true
		check(AN.VendorBuy(2692) == 30 and AN.VendorBuy(99) == 70 and AN.VendorBuy(98) == nil, "[chef] what a vendor asked you for one, when that's less")
		ns.db.vendorItems, RANK[110286] = {}, 0; Again()
		-- one more dish at 20%: 1000 * 1.2 * 0.95 - 180; a craft that makes two makes 2.2; a belt is no dish
		check(CP.Profit(chops) == 960, "[chef] the chance of one more counted: " .. tostring(CP.Profit(chops)))
		check(math.abs(CP.Figures(soup).made - 2.2) < 1e-9 and CP.Figures(belt).made == 1, "[chef] one more, not twice as many; only what's cooked: " .. tostring(CP.Figures(soup).made))
		local alt = R(601, "Chops", 11, { { 1, 1 }, { 2692, 2 } }); alt.kind = "altrecipe"
		check(CP.Figures(alt).made == 1, "[chef] an alt's dish: your ranks aren't theirs")
		-- one up far above what it usually sells for: the usual price (2000 * 1.2 * 0.95 - 300)
		check(CP.Profit(wings) == 1980 and Has(CP.ProfitNote(wings), L["AH usually %s"]:format(ns.Money(2000))), "[chef] an overpriced auction isn't what it brings: " .. tostring(CP.ProfitNote(wings)))
		-- the auction house's cut, 5% of what's sold (2000 * 1.2), said on the row (the player's ask)
		check(CP.Figures(wings).cut == 120 and Has(CP.ProfitNote(wings), L["AH cut %s"]:format(ns.Money(120))) and not Has(CP.ProfitNote(bread), L["AH cut %s"]:format("")), "[chef] the cut taken off, and said: " .. tostring(CP.ProfitNote(wings)))
		-- a vendor pays more than the auction house (300 * 1.2 - 100)
		local got, _, toVendor = CP.Profit(bread)
		check(got == 260 and toVendor == true and Has(CP.ProfitNote(bread), L["a vendor pays %s"]:format(ns.Money(300))), "[chef] sold to a vendor when that's more: " .. tostring(got))
		-- a day: 20 crafts, or as many as sell (2.2 a day, 2.2 a craft: one); a vendor takes any number
		local day, crafts = CP.Daily(soup)
		check(CP.Profit(soup) == 10350 and math.abs(crafts - 1) < 1e-9 and math.abs(day - 10350) < 1e-6 and CP.Daily(wings) == 1980 * 20 and CP.Daily(bread) == 260 * 20,
			"[chef] what a day brings: as many as sell: " .. tostring(day) .. " / " .. tostring(crafts))
		check(AN.SoldPerDay(14) == 0 and AN.SoldPerDay(13) == 2.2, "[chef] never sold, while others' sales are known: none")
		-- the question, both modes: soup brings the most each, wings the most in a day; the advice on top
		for _, easy in ipairs({ true, false }) do
			ns.db.easyMode = easy; UI:EasyChanged()
			local res = UI:SearchText("what should i cook for profit")
			check(Names(res) == L["Cook %s"]:format("Wings") .. " | Master Chef 2/5 | Wings | Chops | Soup | Bread", "[chef] what to cook, the best on top: " .. Names(res))
			check(Has(res[1].detail, ns.Money(1980)) and Has(res[1].detail, ns.Money(1980 * 20)) and Has(res[1].detail, L["after the mats and the AH's %d%% cut"]:format(5)), "[chef] what it brings each, and twenty of them: " .. tostring(res[1].detail))
			-- (at 5/5: 2000 * 1.5 * 0.95 - 300)
			check(Has(res[2].detail, L["%d%% chance of one more dish, counted"]:format(20)) and Has(res[2].detail, L["at %d/%d, %s would bring %s"]:format(5, 5, "Wings", ns.Money(2550)))
				and Has(res[2].detail, L["Legacy Points to spend: %d"]:format(3)), "[chef] the ranks counted, what the rest would bring: " .. tostring(res[2].detail))
			check(Has(res[5].detail, L["sold a day: %s"]:format("2")) and Has(res[5].detail, L["makes %s on average"]:format("2.2")), "[chef] a row's sum: " .. tostring(res[5].detail))
		end
		check(Names(UI:SearchText("@recipe profit:>0 sort:profit")) == "Soup | Wings | Chops | Belt | Bread", "[chef] sort:profit: by what one brings: " .. Names(UI:SearchText("@recipe profit:>0 sort:profit")))
		-- opened: the dish is picked, not the advice; the bar's own sort doesn't change what's advised
		ns.db.easyMode = true; UI:EasyChanged()
		UI:Open("what should i cook for profit"); FlushAll()
		local on = UI.results[UI.sel]
		check(on and on.name == L["Cook %s"]:format("Wings") and on.recipeID == 602 and not on.noActivate and UI.results[2].noActivate, "[chef] Enter is the best dish's: " .. tostring(on and on.name))
		UI:Hide(); FlushAll()
		check(CP.Lead({ cook = true }, { bread, chops, wings })[1].name == L["Cook %s"]:format("Wings"), "[chef] the best of the rows, whatever their order")
		-- every rank taken; none; not read
		RANK[110289] = 5; Again()
		local lead = CP.Lead({ cook = true }, { wings })
		check(#lead == 2 and lead[2].name == "Master Chef 5/5" and lead[2].detail == L["%d%% chance of one more dish, counted"]:format(50), "[chef] every rank taken: nothing to advise: " .. tostring(lead[2].detail))
		RANK[110289], RANK[110286] = 0, 1; Again()
		lead = CP.Lead({ cook = true }, { wings })
		check(Has(lead[2].detail, L["not taken"]) and Has(lead[2].detail, L["%s %d/%d: vendors' mats %d%% cheaper"]:format("Bartering", 1, 2, 5)) and CP.Profit(wings) == 1600 and not Has(CP.ProfitNote(wings), "average"), "[chef] none taken: said, not counted: " .. tostring(lead[2].detail))
		RANK[110289], RANK[110286] = nil, nil; Again()
		lead = CP.Lead({ cook = true }, { wings })
		check(LG.Perk("chef") == nil and lead[2].name == L["%s: not read, so not counted"]:format("Master Chef") and CP.Profit(wings) == 1600, "[chef] the tree not read: said: " .. tostring(lead[2].name))
		-- Auctionator alone: no sales known, twenty of each
		check(CP.Daily(soup) == nil or select(2, CP.Daily(soup)) < 20, "[chef] (TSM: as many as sell)")
		_G.TSM_API = nil
		_G.Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function(_, id) return MIN[id] end } } }
		Again()
		check(AN.SoldPerDay(13) == nil and select(2, CP.Daily(soup)) == CP.BATCH and AN.VendorBuy(2692) == 40, "[chef] Auctionator alone: nothing says how many sell")
		-- how it's asked
		local COOK = "@recipe prof:cooking profit:>0 sort:daily "
		local function Line(q) local x = CP.Question(q) return x and CP.Line(x) or "none" end
		for q, a in pairs({ ["what should i cook for profit"] = COOK, ["chef profit"] = COOK, ["master chef profit"] = COOK, ["most profitable food"] = COOK, ["cooking profit"] = COOK,
			["best cooking recipe for max profit"] = COOK, ["what can i cook to sell"] = COOK, ["what should i cook for gold"] = COOK, ["what food sells best"] = COOK, ["most profitable cooking recipes"] = COOK,
			["what fish should i cook for profit"] = "@recipe prof:cooking fish profit:>0 sort:daily ", ["what can my alts cook for profit"] = "@altrecipe prof:cooking profit:>0 sort:profit ",
			["cheapest way to level cooking"] = "@recipe is:skillup prof:cooking craftcost:>0 sort:craftcost ", ["cheapest food recipes"] = "@recipe food craftcost:>0 sort:craftcost ",
			["what can i craft for profit"] = "@recipe profit:>0 sort:profit ", ["most profitable tailoring recipes"] = "@recipe prof:tailoring profit:>0 sort:profit ",
			["what can i cook"] = "none", ["best food"] = "none", ["cooking recipes"] = "none", ["how to cook crispy bat wing"] = "none" }) do
			check(Line(q) == a, "[chef] " .. q .. ": " .. a .. " (" .. Line(q) .. ")")
		end
		check(Has(ns.Easy.Explain("@recipe sort:daily"), L["the most profit a day first"]), "[chef] the sort in words: " .. tostring(ns.Easy.Explain("@recipe sort:daily")))
		-- no dish known, other recipes are
		rows = { belt }
		rp._dirty = true; ns:Changed("recipes")
		check(CP.None({ kind = "recipe", by = "profit", cook = true })[1].name == L["No cooking recipes known yet: open your Cooking window once"], "[chef] no cooking recipes: what to do")
	end)
	check(ok, "[chef] ran: " .. tostring(err))
	_G.TSM_API, _G.Auctionator, _G.C_Traits, C_Spell.GetSpellName = save.tsm, save.atr, save.traits, save.spell
	C_Item.GetItemInfo, C_Item.GetItemNameByID, ns.Integrations.ItemField, C_TradeSkillUI.GetRecipeSchematic = save.info, save.name, save.field, save.sch
	ns.Professions.PlayerProfessions, ns.Filters.loading, ns.db.vendorItems = save.profs, save.loading, save.sold
	rp.collect, rp._entries, rp._dirty = keep.c, keep.e, keep.d
	Again()
	ns.db.easyMode = save.easy; UI:EasyChanged()
	UI:Hide(); FlushAll()
	RestoreLists()
end
