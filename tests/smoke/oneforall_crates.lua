-- @crate (1.10.3, the player's pick from the 2026-12-01 addon survey; Providers/Integrations/OneForAll/Crates.lua):
-- OneForAll's Waylaid Crates for the Merchant's Favor, what fills each ("> bundles", with how many you have and the
-- price), is:fillable, "crates i can fill", "cheapest crate for favor" (gold a Favor), "plan for 1000 favor" (OneForAll's
-- planner); its table changed or OneForAll missing: none, said.
local T = ...
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local I, OA, L, F = ns.Integrations, ns.OneForAll, ns.L, ns.Filters
local CR = ns.Crates

local function Names(rows)
	local t = {}
	for i, e in ipairs(rows) do t[i] = tostring(e.name) end
	return table.concat(t, " | ")
end

io.write("[oneforall: Waylaid Crates for the Merchant's Favor]\n")
do
	local KINDS = { "crate" }
	local AN = ns.Auctionator
	local save = { providers = ns.providers, order = ns.providerOrder, print = ns.Print, lib = rawget(_G, "OneForAll"),
		failed = I.failed, on = OA.on, name = C_Item.GetItemNameByID, count = C_Item.GetItemCount, price = AN.Price,
		said = AN.Said, anOn = AN.On, cur = rawget(_G, "C_CurrencyInfo"), rel = ns.Pipes.relations.bundles }
	local relOrder = #ns.Pipes.order
	local said = {}
	ns.Print = function(_, m) said[#said + 1] = m end
	local function Said(s) for _, m in ipairs(said) do if m:find(s, 1, true) then return m end end end
	local function Fresh()
		for _, id in ipairs(KINDS) do
			ns.providers[id] = nil
			for i = #ns.providerOrder, 1, -1 do if ns.providerOrder[i] == id then table.remove(ns.providerOrder, i) end end
		end
		I.failed, OA.on = {}, nil
		OA.Forget()
		I._.SetupOneForAll()
		ns:AliasesChanged()
	end
	local ok, err = pcall(function()
		ns.providers, ns.providerOrder = {}, {}
		for _, id in ipairs(save.order) do
			if id ~= "crate" then ns.providers[id] = save.providers[id]; ns.providerOrder[#ns.providerOrder + 1] = id end
		end
		local NAMES = { [248682] = "Waylaid Crate: Apprentice Herbs", [248703] = "Waylaid Crate: Apprentice Ingots",
			[2447] = "Peacebloom", [765] = "Silverleaf", [2840] = "Copper Bar", [3576] = "Tin Bar" }
		C_Item.GetItemNameByID = function(id) return NAMES[id] end
		-- you hold one Herbs crate and 25 Peacebloom; 5 Copper Bars
		local HAVE = { [248682] = 1, [2447] = 25, [2840] = 5 }
		C_Item.GetItemCount = function(id) return HAVE[id] or 0 end
		-- (copper each) the Herbs crate 50s, Peacebloom 10c, Silverleaf 5c; the Ingots crate 1g, Copper Bar 30c, Tin Bar 50c
		local PRICE = { [248682] = 5000, [2447] = 10, [765] = 5, [248703] = 10000, [2840] = 30, [3576] = 50 }
		AN.Price = function(id) return PRICE[id] end
		AN.Said = function() return "Auctionator" end
		AN.On = function() return true end
		_G.C_CurrencyInfo = { GetCurrencyInfo = function(id) if id == 3402 then return { quantity = 1250 } end end }
		local planned, planLabel
		_G.OneForAll = {
			FAVOR_CRATES = {
				{ id = 248682, tier = 1, kind = "g", favor = 5, bundles = { { 2447, 20 }, { 765, 20 } } },
				{ id = 248703, tier = 1, kind = "c", favor = 10, bundles = { { 2840, 20 }, { 3576, 20 } } },
				{ id = "bad", favor = 1, bundles = { { 1, 1 } } },
			},
			FavorCalc = { LabelOpen = function() return true end, Plan = function(want, opts)
				planned = want
				planLabel = opts and opts.label
				return { favor = 1000, cost = 123456, short = false, label = true,
					crates = { { crate = { id = 248703 }, bundle = { 2840, 20 }, n = 99, own = 0, cost = 990000, mats = 59400 } },
					buy = { [2840] = { n = 1980, cost = 59400, max = 30 } } }
			end },
		}
		Fresh()
		check(ns.providers.crate and not Said(L["Its Waylaid Crates (@crate) are unavailable."]), "its table as expected: @crate")
		local rows = ns:GetEntries(ns.providers.crate)
		local herbs, ingots = rows[1], rows[2]
		check(#rows == 2 and herbs.name == "Waylaid Crate: Apprentice Herbs" and herbs.favor == 5, "the crates the game names (the bad one left out): " .. Names(rows))
		check(herbs.fillable and herbs.held == 1 and herbs.detail:find(L["you can fill it"], 1, true) and herbs.detail:find(L["+%d Favor"]:format(5), 1, true),
			"Herbs: 25 Peacebloom fill it, one held: " .. herbs.detail)
		-- Herbs: 50s + Silverleaf's 1s (cheaper than Peacebloom's 2s) = 51s for 5 Favor; Ingots: 1g + 6s = 1g 6s for 10
		check(herbs.per == 1020 and ingots.per == 1060 and not ingots.fillable, "gold a Favor: the crate and its cheapest bundle: " .. tostring(herbs.per) .. " " .. tostring(ingots.per))
		local f = F.Parse("is:fillable")
		check(F.Pass(herbs, { f }) and not F.Pass(ingots, { f }), "is:fillable")
		local e1, e2 = ns.Easy.Verbs(herbs)
		check(e1 == L["what fills it"] and e2 == L["link in chat"], "verbs")

		-- (1.10.8) Simple mode's words for it, read and written
		check(ns.Pipes.Canonical("what fills waylaid crate apprentice herbs") == "waylaid crate apprentice herbs > bundles",
			"\"what fills <crate>\" is the chain: " .. tostring(ns.Pipes.Canonical("what fills waylaid crate apprentice herbs")))
		local walked
		local walk = UI.WalkTo
		UI.WalkTo = function(_, text) walked = text end
		local easy = ns.db.easyMode
		ns.db.easyMode = true
		herbs.activate(herbs)
		ns.db.easyMode, UI.WalkTo = easy, walk
		check(walked == "what fills Waylaid Crate: Apprentice Herbs", "Enter in Simple mode: its words: " .. tostring(walked))
		-- the chain: what fills it
		local res = UI:Search("waylaid crate apprentice herbs > bundles")
		local names = Names(res)
		check(#res == 2 and names:find("Peacebloom", 1, true) and names:find("Silverleaf", 1, true)
			and (res[1].detail or ""):find(L["you have %d"]:format(25), 1, true), "> bundles: each material, how many you have: " .. names)

		-- the questions
		local Q = CR.Question
		check(Q("waylaid crates") and Q("which crates can i fill") and Q("favor crates"), "the lines are read (not a nil question's line)")
		check(CR.Line(Q("waylaid crates")) == "@crate sort:list ", "waylaid crates: " .. tostring(CR.Line(Q("waylaid crates"))))
		check(CR.Line(Q("which crates can i fill")) == "@crate is:fillable sort:list ", "crates i can fill")
		check(Q("favor recipes") == nil and Q("favor recipes i dont know") == nil, "\"favor recipes\": World.lua's, not this")
		local q = Q("cheapest crate for favor")
		check(q and q.cheap and CR.Line(q) == nil, "cheapest crate for favor: its own answer")
		local ans, note = CR.Answer(q)
		check(ans[1] == herbs and ans[2] == ingots and note:find("1,250", 1, true), "the cheapest a Favor first, your Favor said: " .. Names(ans) .. " / " .. note)
		q = Q("plan for 1000 favor")
		check(q and q.plan and q.amount == 1000, "plan for 1000 favor")
		ans, note = CR.Answer(q)
		check(ans[1].activate == ingots.activate and ans[1].tipMore == ingots.tipMore and ans[1].itemID == 248703,
			"a plan's crate row is its @crate row (Enter, tooltip), with the plan's words")
		check(note:find(L["OneForAll's planner and its prices"], 1, true), "whose prices the plan used: said")
		check(planLabel == true, "the Shipping Label still open: counted, as OneForAll's calculator does")
		planned = nil
		CR.Answer(q)
		check(planned == nil, "the same plan asked again at once: kept, not worked out again")
		CR.ForgetPlan()
		check(true and ans[1].name == L["%d x %s"]:format(99, "Waylaid Crate: Apprentice Ingots") and Names(ans):find("Copper Bar", 1, true)
			and note:find(L["with the Shipping Label's 50"], 1, true), "OneForAll's plan: the crates, then what to buy: " .. Names(ans) .. " / " .. note)
		check(Q("plan for crates") and not Q("plan for crates").plan, "no amount: the list")
		check(Q("crates for my bank alt") == nil, "words naming no crate: not this question")
		check(CR.Footer({}, rows):find(L["%d you can fill now"]:format(1), 1, true), "the footer: " .. CR.Footer({}, rows))
		local tip = { lines = {} }
		function tip:AddLine(s) self.lines[#self.lines + 1] = s end
		function tip:AddDoubleLine(a, b) self.lines[#self.lines + 1] = a .. " | " .. b end
		herbs.tipMore(herbs, tip)
		local text = table.concat(tip.lines, "\n")
		check(text:find(L["%d x %s"]:format(20, "Peacebloom"), 1, true) and text:find(L["you have %d"]:format(25), 1, true)
			and text:find(L["Crates from OneForAll"], 1, true), "its tooltip: the bundles, what you have, the source: " .. text)
		local lines = table.concat(ns.commands.integrations.run(""), "\n")
		check(lines:find(L["%d Waylaid Crates (@crate)"]:format(2), 1, true), ".integrations: " .. lines)

		-- no planner: the cheapest instead; its table changed: said; without OneForAll: none
		OneForAll.FavorCalc = nil
		q = Q("plan for 1000 favor")
		check(q and q.cheap and not q.plan, "no planner: the cheapest crates")
		said = {}
		OneForAll.FAVOR_CRATES = "moved"
		Fresh()
		check(Said(L["Its Waylaid Crates (@crate) are unavailable."]) and not ns.providers.crate, "its table changed: said, no @crate")
		_G.OneForAll = nil
		Fresh()
		check(not ns.providers.crate and CR.Question("waylaid crates") == nil, "without OneForAll: none")
	end)
	_G.OneForAll = save.lib
	ns.providers, ns.providerOrder = save.providers, save.order
	ns:AliasesChanged()
	ns.Print, I.failed, OA.on = save.print, save.failed, save.on
	C_Item.GetItemNameByID, C_Item.GetItemCount = save.name, save.count
	AN.Price, AN.Said, AN.On, _G.C_CurrencyInfo = save.price, save.said, save.anOn, save.cur
	-- (the chain's relation goes with the list it served)
	ns.Pipes.relations.bundles = save.rel
	while #ns.Pipes.order > relOrder do table.remove(ns.Pipes.order) end
	if not save.rel then ns.Pipes.LABELS.bundles = nil end
	if AN.Forget then AN.Forget() end
	OA.Forget()
	UI:Hide(); FlushAll()
	if not ok then check(false, "oneforall_crates: " .. tostring(err)) end
end
