-- What a craft costs and brings (1.15.12): sort:profit, sort:craftcost and their questions, with a mocked TSM.
local T = ...
local RestoreLists = T.KeepLists()
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local CP, AN, P, L = ns.CraftProfit, ns.Auctionator, ns.Pipes, ns.L
local function Names(rows)
	local t = {}
	for i, e in ipairs(rows) do t[i] = tostring(e.name) end
	return table.concat(t, " | ")
end
local function Has(s, w) return tostring(s):find(w, 1, true) ~= nil end
io.write("[what a craft costs and brings]\n")
do
	local PRICE = { [1] = 100, [2] = 50, [11] = 2000, [12] = 300, [13] = 9000, [14] = 40, [15] = 5000 }
	local save = { tsm = rawget(_G, "TSM_API"), atr = rawget(_G, "Auctionator"), info = C_Item.GetItemInfo, name = C_Item.GetItemNameByID, easy = ns.db.easyMode,
		field = ns.Integrations.ItemField, sch = C_TradeSkillUI.GetRecipeSchematic, profs = ns.Professions.PlayerProfessions, loading = ns.Filters.loading, order = ns.Sources.Order }
	_G.TSM_API = { ToItemString = function(x) return "i:" .. tostring(x):match("%d+") end,
		GetCustomPriceValue = function(key, s) return key == "DBMinBuyout" and PRICE[tonumber(s:match("%d+"))] or nil end }
	C_Item.GetItemNameByID = function(id) return "Thing " .. id end
	C_Item.GetItemInfo = function(id)
		id = tonumber(id) or tonumber(tostring(id):match("item:(%d+)"))
		return "Thing " .. id, "|cffffffff|Hitem:" .. id .. "|h[x]|h|r", 1, 1, 1, "Trade Goods", "Trade Goods", 20, "", 1, 1, 7, 0, id == 13 and 1 or 0
	end
	local many = {}
	for i = 1, CP.MANY do many[i] = i end
	ns.Integrations.ItemField = function(id, f) return f == "vendors" and (id == 3 and many or id == 4 and { 77 }) or nil end -- (4: one vendor has a few)
	C_TradeSkillUI.GetRecipeSchematic = function(id) return { quantityMin = id == 504 and 10 or 1, reagentSlotSchematics = {} } end
	ns.Professions.PlayerProfessions = function() return { { name = "Tailoring", skillLine = 197, rank = 50, max = 75 } }, true end
	local function R(id, name, item, reagents) return { key = id, name = name, recipeID = id, makesItem = item, reagents = reagents, kind = "recipes", profName = "Tailoring", difficulty = 1 } end
	local rows = {
		R(501, "Runed Belt", 11, { { 1, 5 } }), -- 2000 * 0.95 - 500 = 1400
		R(502, "Runed Vest", 12, { { 1, 4 } }), -- 285 - 400: a loss
		R(503, "Runed Crown", 13, { { 1, 1 } }), -- (binds when picked up)
		R(504, "Runed Darts", 14, { { 2, 2 }, { 3, 1 } }), -- 40 * 10 * 0.95 - 100 = 280, and a vendor's mat
		R(505, "Runed Robe", 15, { { 1, 1 }, { 4, 1 } }), -- (a mat nobody knows a price of)
	}
	local rp = ns.providers.recipes
	local keep = { e = rp._entries, d = rp._dirty, c = rp.collect }
	rp.collect = function() return rows end
	rp._dirty = true; ns:Changed("recipes")
	AN.Forget(); P.ClearCrafts(); P.ClearSteps()
	local ok, err = pcall(function()
		check(CP.Profit(rows[1]) == 1400 and CP.Cost(rows[1]) == 500, "[profit] what it brings: " .. tostring(CP.Profit(rows[1])))
		check(CP.Profit(rows[2]) == -115 and CP.Profit(rows[3]) == nil and CP.Profit(rows[5]) == nil and CP.Cost(rows[5]) == nil,
			"[profit] a loss is one; what binds, a mat with no price: nothing said: " .. tostring(CP.Profit(rows[2])))
		check(CP.Profit(rows[4]) == 280 and Has(CP.ProfitNote(rows[4]), "Thing 3"), "[profit] ten at a time; the vendor's mat named: " .. tostring(CP.ProfitNote(rows[4])))
		for _, easy in ipairs({ true, false }) do
			ns.db.easyMode = easy; UI:EasyChanged()
			local q = easy and "what can i craft for profit" or "@recipe profit:>0 sort:profit"
			local res = UI:SearchText(q)
			check(Names(res) == "Runed Belt | Runed Darts" and Has(res[1].detail, L["brings %s"]:format(ns.Money(1400))), "[profit] " .. q .. ": " .. Names(res) .. " / " .. tostring(res[1] and res[1].detail))
		end
		check(Names(UI:SearchText("@recipe sort:craftcost craftcost:>0")) == "Runed Crown | Runed Darts | Runed Vest | Runed Belt", "[profit] cheapest mats first: " .. Names(UI:SearchText("@recipe sort:craftcost craftcost:>0")))
		check(Names(UI:SearchText("@recipe craftcost:<2s sort:name")) == "Runed Crown | Runed Darts", "[profit] craftcost: a range")
		local function Line(q) local x = CP.Question(q) return x and CP.Line(x) or "none" end
		for q, a in pairs({ ["what should i craft for gold"] = "@recipe profit:>0 sort:profit ", ["most profitable tailoring recipes"] = "@recipe prof:tailoring profit:>0 sort:profit ",
			["what can i make for profit"] = "@recipe profit:>0 sort:profit ", ["best crafts to sell"] = "@recipe profit:>0 sort:profit ",
			["what can my alts craft for profit"] = "@altrecipe profit:>0 sort:profit ", ["cheapest way to level tailoring"] = "@recipe is:skillup prof:tailoring craftcost:>0 sort:craftcost ",
			["cheapest recipes"] = "@recipe craftcost:>0 sort:craftcost ",
			["how to make gold bar"] = "none", ["gold recipes"] = "none", ["cheapest mount"] = "none", ["cheapest upgrades on the ah"] = "none", ["what can i craft"] = "none", ["cheap"] = "none",
			["craft gold bar"] = "none", ["my recipes"] = "none" }) do
			check(Line(q) == a, "[profit] " .. q .. ": " .. a .. " (" .. Line(q) .. ")")
		end
		local ench = ns.providers.enchant
		ns.providers.enchant = ench or {}
		check(Line("cheapest boots enchant") == "@enchant boots craftcost:>0 sort:craftcost " and Line("cheap enchant for bracers") == "@enchant bracer craftcost:>0 sort:craftcost ",
			"[profit] cheapest boots enchant: " .. Line("cheapest boots enchant") .. " / " .. Line("cheap enchant for bracers"))
		ns.providers.enchant = ench
		-- none: why
		PRICE[11], PRICE[14] = 10, 1
		AN.Forget()
		ns.db.easyMode = true; UI:EasyChanged()
		local res = UI:SearchText("what can i craft for profit")
		check(#res == 1 and res[1].name == L["Nothing there sells for more than its mats cost now"], "[profit] none pays: said: " .. Names(res))
		_G.TSM_API, _G.Auctionator = nil, nil
		AN.Forget()
		check(CP.None({ by = "profit" })[1].name:find("TradeSkillMaster", 1, true) ~= nil and CP.Cost(rows[1]) == nil, "[profit] no price addon: said")
	end)
	check(ok, "[profit] ran: " .. tostring(err))
	_G.TSM_API, _G.Auctionator = save.tsm, save.atr
	C_Item.GetItemInfo, C_Item.GetItemNameByID, ns.Integrations.ItemField, C_TradeSkillUI.GetRecipeSchematic = save.info, save.name, save.field, save.sch
	ns.Professions.PlayerProfessions, ns.Filters.loading = save.profs, save.loading
	rp.collect, rp._entries, rp._dirty = keep.c, keep.e, keep.d
	AN.Forget(); P.ClearCrafts(); P.ClearSteps(); ns.Filters.ClearCache()
	ns.db.easyMode = save.easy; UI:EasyChanged()
	UI:Hide(); FlushAll()
	RestoreLists()
end
