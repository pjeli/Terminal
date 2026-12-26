-- The best consumables' 1.16.0 review: how often other addons are asked, a warlock's healthstones, more health apart from
-- healing power, oils by what a hit does, and what makes the list again.
local T = ...
local ns, UI, check = T.ns, T.UI, T.check
local CN, F, L, AN, BC, I = ns.Consumables, ns.Filters, ns.L, ns.Auctionator, ns.BestConsumables, ns.Integrations
io.write("[the best consumables: kept, asked for in other words]\n")

local env, Restore = assert(loadfile("Terminal/tests/lib/consumables_game.lua"))(T)
setfenv(1, env)
function Line(text) local q = BC.Question(text) return q and BC.Line(q) or "none" end
local save = { tsm = rawget(_G, "TSM_API"), atr = rawget(_G, "Auctionator"), loading = F.loading, unpriced = AN.CostOf, info = C_Item.GetItemInfo, load = C_Item.RequestLoadItemDataByID }
local p = ns.providers.supply

local ok, err = pcall(function()
	ns.db.easyMode = false; UI:EasyChanged()
	_G.TSM_API, _G.Auctionator = nil, nil
	level, aid = 60, 300
	CN.Forget(); AN.Forget()
	do -- Questie asked once for where each is from, not again at each bag change
		local field, asked = I.ItemField, 0
		I.ItemField = function(...) asked = asked + 1 return field(...) end
		ns:Changed("supply"); ns:GetEntries(p)
		local first = asked
		asked = 0
		ns:Changed("supply"); ns:GetEntries(p)
		check(first > 100 and asked < first / 10, "the list made again: what Questie said is kept: " .. first .. ", then " .. asked)
		I.ItemField = field
	end
	do -- a warlock's healthstones: theirs, no one else's
		check(not Ids("@supply purpose:healthstone is:usable"):find("9421", 1, true), "a warrior carrying none: no Major Healthstone")
		me = { "Warlock", "WARLOCK", 9 }
		check(First("best healthstone") == "9421", "a warlock makes it: " .. First("best healthstone", 3))
		check(not Ids("@supply is:usable"):find("8079", 1, true), "but no mage's water")
		me = { "Mage", "MAGE", 8 }
		check(not Ids("@supply purpose:healthstone is:usable"):find("9421", 1, true), "nor a mage the stone")
		me = { "Warrior", "WARRIOR", 1 }
	end
	do -- health is more health; healing, healing power; a bandage heals anyway
		check(Line("best healing bandage") == Line("best bandage"), "a healing bandage is a bandage: " .. Line("best healing bandage"))
		check(Ids("best healing bandage") ~= "" and Ids("best healing bandage") == Ids("best bandage"), "and lists them: " .. Ids("best healing bandage"))
		local e = Ids("best health elixir")
		check(Line("best health elixir"):find("purpose:health|stamina", 1, true) and #e > 0, "health elixir: " .. Line("best health elixir") .. " " .. e)
		for _, x in ipairs(UI:SearchText("best health elixir")) do check(x.gives and (x.gives.maxhp or x.gives.sta), "each gives health: " .. tostring(x.name)) end
		check(Line("best healing elixir"):find("purpose:healingpower", 1, true) ~= nil, "a healing elixir is a healer's: " .. Line("best healing elixir"))
		check(Line("best health potion") == Line("best healing potion"), "a health potion still heals")
	end
	do -- a school's oil: what a hit does
		check(Ids("best shadow oil") == "3824" and Ids("best frost oil") == "3829", "Shadow Oil, Frost Oil: " .. Ids("best shadow oil") .. " / " .. Ids("best frost oil"))
		check(CN.Strong(ns:GetEntries(p)[1], "shadow") ~= nil, "strong:shadow answers")
	end
	do -- what they're judged by changed: made again
		local rows = ns:GetEntries(p)
		check(#rows > 0 and not p._dirty, "read")
		F.SetCustomWeights(nil)
		check(p._dirty, ".weights clear: made again")
		ns:GetEntries(p)
		T.Fire("TRAIT_CONFIG_UPDATED", 1)
		T.FlushAll()
		check(p._dirty or ns:GetEntries(p) ~= rows, "talents changed: made again")
		ns:GetEntries(p)
		p.onDrop()
		check(CN.jobs == nil, "dropped when idle: nothing else holds its rows")
		ns:Changed("supply")
	end
	do -- without Questie, names on their way: said to be loading
		known = false
		CN.Forget()
		local name = C_Item.GetItemNameByID
		C_Item.GetItemNameByID = function() return nil end
		C_Item.RequestLoadItemDataByID = function() end
		ns:Changed("supply"); ns:GetEntries(p)
		check(p.busy() == L["Loading item names..."], "names awaited: said: " .. tostring(p.busy()))
		C_Item.GetItemNameByID, C_Item.RequestLoadItemDataByID = name, save.load
		C_Timer.After(ns.NAME_GIVE_UP + 1, function() end)
		T.FlushAll()
		check(p.busy() == nil, "none awaited any more: nothing said")
		known = true
		CN.Forget(); ns:Changed("supply")
	end
	do -- the cheap set: its rows' other choices in the tooltip, Enter's word, a price nobody knows named
		local PRICE = { [13452] = 80000, [9187] = 5000, [18262] = 50000, [12404] = 2000, [13442] = 9000 }
		_G.TSM_API = { ToItemString = function(x) return "i:" .. tostring(x):match("%d+") end,
			GetCustomPriceValue = function(k, s) return k == "DBMinBuyout" and PRICE[tonumber(s:match("%d+"))] or nil end }
		AN.Forget()
		w = F.ROLES.WARRIOR[2][2]
		held[9187] = 2
		ns:Changed("supply")
		local seen
		for _, e in ipairs(UI:SearchText("cheap consumables")) do
			local lines = {}
			if e.tipMore then e.tipMore(e, { AddLine = function(_, s) lines[#lines + 1] = s end }) end
			check(#lines >= #(e.instead or {}), "each other choice in the tooltip: " .. tostring(e.name) .. " " .. #lines)
			if #(e.instead or {}) > 0 then seen = true end
			if e.itemID == 9187 then check((ns.Easy.Verbs(e)) == L["show in bags"], "one you carry: Enter shows it: " .. tostring((ns.Easy.Verbs(e)))) end
		end
		check(seen, "some have another choice")
		held[9187] = nil
		-- a vendor's, its price unknown: in the set at nothing, so named
		sold[8410], sold[12460], sold[12451] = true, true, true
		CN.Forget(); AN.Forget(); ns:Changed("supply")
		ns:GetEntries(p)
		local set = CN.Cheap()
		check(set and #set.vendor > 0, "a vendor sells it, for how much isn't known: kept apart: " .. tostring(set and #set.vendor))
		check(set and set.vendor[1] and BC.CheapFooter(BC.Question("cheap consumables")):find(set.vendor[1].name, 1, true) ~= nil, "and named beside the sum: " .. tostring(BC.CheapFooter(BC.Question("cheap consumables"))))
		-- while the game still loads items: worked out once a search, not once a row
		local cost, n = AN.CostOf, 0
		AN.CostOf = function(...) n = n + 1 F.loading = true return cost(...) end
		AN.Forget(); ns:Changed("supply"); ns:GetEntries(p)
		F.loading = nil
		CN.Cheap()
		local once = n
		F.loading = nil
		for _ = 1, 20 do CN.Cheap() end
		check(once > 0 and n == once and F.loading == true, "items loading: worked out once: " .. once .. ", then " .. n)
		AN.CostOf = cost
	end
end)
_G.TSM_API, _G.Auctionator, F.loading, AN.CostOf, C_Item.GetItemInfo, C_Item.RequestLoadItemDataByID = save.tsm, save.atr, save.loading, save.unpriced, save.info, save.load
AN.Forget()
Restore()
check(ok, "consumables, kept: " .. tostring(err))
