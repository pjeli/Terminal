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
--- A row's tooltip after the game's lines: "Mats / -3s", one line each.
local function TipOf(e)
	local out = {}
	e.tipMore(e, { AddLine = function(_, a) out[#out + 1] = tostring(a) end, AddDoubleLine = function(_, a, b) out[#out + 1] = a .. " / " .. b end })
	return table.concat(out, "\n")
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
		return { key = id, name = name, recipeID = id, makesItem = item, reagents = reagents, kind = "recipes", detail = tailor and "Tailoring" or "Cooking", profName = tailor and "Tailoring" or "Cooking", profID = tailor and 197 or 185, difficulty = 1 }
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
	local function Tip(e) return TipOf(ns.Bar.NoteRows({ e }, "profit")[1]) end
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
		check(CP.Profit(wings) == 1980 and Has(Tip(wings), L["Sells for"] .. " (1.2 x " .. ns.Money(2000) .. ") / " .. ns.Money(2400)) and Has(Tip(wings), L["At its usual price: the ones listed now ask far more"]), "[chef] an overpriced auction isn't what it brings: " .. tostring(CP.ProfitNote(wings)))
		-- the auction house's cut, 5% of what's sold (2000 * 1.2), said in the row's tooltip (the player's ask; 1.16.2)
		check(CP.Figures(wings).cut == 120 and Has(Tip(wings), L["The AH's %d%% cut"]:format(5) .. " / -" .. ns.Money(120)) and Has(Tip(wings), L["Mats"] .. " / -" .. ns.Money(300)) and Has(Tip(wings), L["Profit"] .. " / " .. ns.Money(1980)) and not Has(Tip(bread), L["The AH's %d%% cut"]:format(5)), "[chef] the cut taken off, and the sum said in the tooltip: " .. Tip(wings))
		-- a vendor pays more than the auction house (300 * 1.2 - 100)
		local got, _, toVendor = CP.Profit(bread)
		check(got == 260 and toVendor == true and CP.ProfitNote(bread) == L["%s profit"]:format(ns.Money(260)) .. ns.DETAIL_SEP .. L["to a vendor"] and Has(Tip(bread), L["A vendor pays"]), "[chef] sold to a vendor when that's more: " .. tostring(got))
		-- a day: 20 crafts, or as many as sell (2.2 a day, 2.2 a craft: one); a vendor takes any number
		local day, crafts = CP.Daily(soup)
		check(CP.Profit(soup) == 10350 and math.abs(crafts - 1) < 1e-9 and math.abs(day - 10350) < 1e-6 and CP.Daily(wings) == 1980 * 20 and CP.Daily(bread) == 260 * 20,
			"[chef] what a day brings: as many as sell: " .. tostring(day) .. " / " .. tostring(crafts))
		check(AN.SoldPerDay(14) == 0 and AN.SoldPerDay(13) == 2.2, "[chef] never sold, while others' sales are known: none")
		-- the question, both modes: soup brings the most each, wings the most in a day. The answer says so on its own row, once,
		-- and a row says only what's in it for you: its sum is the tooltip's (1.16.2, the player's screenshot: rows cut off)
		local GOLD = "|cffffd200"
		for _, easy in ipairs({ true, false }) do
			ns.db.easyMode = easy; UI:EasyChanged()
			local res = UI:SearchText("what should i cook for profit")
			check(Names(res) == "Wings | Chops | Soup | Bread", "[chef] what to cook, each dish once, the best on top: " .. Names(res))
			check(rawget(res[1], "shownName") == L["Best: %s"]:format("Wings") and res[1].color == GOLD and ns.Bar.Real(res[1]) and res[1].recipeID == 602
				and not rawget(res[2], "shownName") and res[2].color ~= GOLD, "[chef] the answer in gold, still the dish: " .. tostring(rawget(res[1], "shownName")))
			check(res[1].detail == L["%s profit"]:format(ns.Money(1980)) .. ns.DETAIL_SEP .. L["%s for %d"]:format(ns.Money(1980 * 20), 20), "[chef] one's profit and twenty's, nothing else: " .. tostring(res[1].detail))
			check(Has(res[3].detail, L["%s a day: few sell"]:format(ns.Money(10350))) and Has(res[4].detail, L["to a vendor"]), "[chef] few sell; to a vendor: " .. tostring(res[3].detail) .. " / " .. tostring(res[4].detail))
			for _, e in ipairs(res) do
				local plain = e.detail:gsub("|T.-|t", "s")
				check(#plain <= 50, "[chef] short enough not to be cut off: " .. plain)
			end
			-- (at 5/5: 2000 * 1.5 * 0.95 - 300)
			local tip = TipOf(res[1])
			check(Has(tip, "Master Chef 2/5") and Has(tip, L["%d%% chance of one more dish, counted"]:format(20)) and Has(tip, L["At %d/%d the best is %s: %s profit"]:format(5, 5, "Wings", ns.Money(2550)))
				and Has(tip, L["Legacy Points to spend: %d"]:format(3)), "[chef] the ranks counted, what the rest would bring: " .. tip)
			check(Has(TipOf(res[3]), ns.UpperFirst(L["sold a day: %s"]:format("2"))) and Has(TipOf(res[3]), "(2.2 x ") and not Has(TipOf(res[3]), "Master Chef"), "[chef] a row's sum: " .. TipOf(res[3]))
		end
		check(Names(UI:SearchText("@recipe profit:>0 sort:profit")) == "Soup | Wings | Chops | Belt | Bread", "[chef] sort:profit: by what one brings: " .. Names(UI:SearchText("@recipe profit:>0 sort:profit")))
		local any = UI:SearchText("what can i craft for profit")
		check(rawget(any[1], "shownName") == L["Best: %s"]:format("Soup") and Has(any[4].detail, "Tailoring") and not Has(TipOf(any[1]), "Master Chef"), "[chef] every profession: the best said there too: " .. tostring(rawget(any[1], "shownName")))
		-- opened: Enter is the best dish's; the footer says what's counted; the bar's own sort doesn't change what's advised
		ns.db.easyMode = true; UI:EasyChanged()
		UI:Open("what should i cook for profit"); FlushAll()
		local on = UI.results[UI.sel]
		check(on and on.name == "Wings" and Has(UI.rows[1].label:GetText(), L["Best: %s"]:format("Wings")) and Has(UI.answerNote, L["%s %d/%d counted"]:format("Master Chef", 2, 5)), "[chef] opened, the answer first: " .. tostring(UI.rows[1].label:GetText()) .. " / " .. tostring(UI.answerNote))
		UI:Hide(); FlushAll()
		local views = ns.Bar.NoteRows({ bread, chops, wings }, "daily")
		CP.Mark({ by = "profit", cook = true }, views)
		check(rawget(views[3], "shownName") and not rawget(views[1], "shownName"), "[chef] the best of the rows, whatever their order")
		MIN[12], MARKET[12] = 320, 320; Again()
		CP.Mark({ by = "profit", cook = true }, views)
		check(rawget(views[2], "shownName") and not rawget(views[3], "shownName"), "[chef] marked again: only the best now")
		MIN[12], MARKET[12] = 9000, 2000
		-- every rank taken; none; not read
		local function Best()
			Again()
			local v = ns.Bar.NoteRows({ wings }, "daily")
			CP.Mark({ by = "profit", cook = true }, v)
			return TipOf(v[1]), CP.Footer({ by = "profit", cook = true })
		end
		RANK[110289] = 5
		local tip, foot = Best()
		check(Has(tip, "Master Chef 5/5") and Has(tip, L["%d%% chance of one more dish, counted"]:format(50)) and not Has(tip, "5/5 the best"), "[chef] every rank taken: nothing to advise: " .. tip)
		RANK[110289], RANK[110286] = 0, 1
		tip, foot = Best()
		check(Has(tip, L["not taken"]) and Has(tip, L["%s %d/%d: vendors' mats %d%% cheaper"]:format("Bartering", 1, 2, 5)) and CP.Profit(wings) == 1600 and Has(tip, L["Sells for"] .. " / ") and not Has(foot, "Master Chef"), "[chef] none taken: said, not counted: " .. tip)
		RANK[110289], RANK[110286] = nil, nil
		tip, foot = Best()
		check(LG.Perk("chef") == nil and Has(tip, L["%s: not read, so not counted"]:format("Master Chef")) and Has(foot, L["%s: not read, so not counted"]:format("Master Chef")) and CP.Profit(wings) == 1600, "[chef] the tree not read: said: " .. foot)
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
