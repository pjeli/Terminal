-- @writ (1.16.8, the player's pick from the 2026-12-28 addon survey): Forever's Craftsman's Writs from the client's tables
-- (tests/gen_data.py writs), each with the cheapest way for you to have what it asks for; how many it asks for from the
-- game's own quest data; is:todo, is:carried, is:fillable, is:learned, sort:buycost; "writs i can craft", "cheapest
-- writs" (Providers/Writs.lua).
local T = ...
local ns, check = T.ns, T.check
local WR, F, L, AN = ns.Writs, ns.Filters, ns.L, ns.Auctionator

io.write("[writs: what each asks for, and the cheapest way to have it]\n")

do -- the data
	local levels, quests, n = {}, {}, 0
	for _, w in ipairs(WR.DATA) do
		n = n + 1
		levels[w[6]] = (levels[w[6]] or 0) + 1
		quests[w[2]] = (quests[w[2]] or 0) + 1
	end
	local once = true
	for _, k in pairs(quests) do if k > 1 then once = false end end
	check(n == 150 and levels[10] == 45 and levels[20] == 60 and levels[35] == 45 and once and WR.TIERS[10] and WR.TIERS[35],
		"150 Writs, a quest each, of three tiers: " .. n)
end

-- four Writs: Catseye Draught (a recipe of yours, mats 2s, 9s bought), Wizardweave Turban (bought only, 50s), Ebon Shiv
-- (in your bags), Lesser Mana Potion (done; it asks for five)
local CAT, TURBAN, SHIV, MANA = 10592, 14130, 7947, 3385
local by = {}
for _, w in ipairs(WR.DATA) do by[w[3]] = w end
check(by[CAT] and by[TURBAN] and by[SHIV] and by[MANA], "the four Writs are listed")
local NAMES = { [CAT] = "Catseye Draught", [TURBAN] = "Wizardweave Turban", [SHIV] = "Ebon Shiv", [MANA] = "Lesser Mana Potion" }
local PRICE = { [CAT] = 900, [TURBAN] = 5000, [SHIV] = 700, [MANA] = 100, [501] = 100, [by[CAT][1]] = 1234 }
local CQ = C_QuestLog
local was = { name = C_Item.GetItemNameByID, count = C_Item.GetItemCount, on = AN.On, cost = AN.CostOf, price = AN.Price, said = AN.Said,
	obj = CQ.GetQuestObjectives, load = CQ.RequestLoadQuestByID, flag = CQ.IsQuestFlaggedCompleted, recipes = ns.providers.recipes,
	after = C_Timer.After, made = ns.Pipes.MadeCount, taker = WR.Taker, ts = rawget(_G, "C_TradeSkillUI"), easy = ns.db.easyMode,
	money = ns.QuestTip.Money }
local need, count, asked, done = {}, { [SHIV] = 1, [by[TURBAN][1]] = 1 }, {}, { [by[MANA][2]] = true }
C_Item.GetItemNameByID = function(id) return NAMES[id] end
C_Item.GetItemCount = function(id) return count[id] or 0 end
AN.On = function() return true end
AN.CostOf = function(id) return PRICE[id], false end
AN.Price = function(id) return PRICE[id] end
AN.Said = function() return "TSM" end
CQ.GetQuestObjectives = function(q) if need[q] then return { { text = "", type = "item", numRequired = need[q], numFulfilled = 0 } } end return {} end
CQ.RequestLoadQuestByID = function(q) asked[#asked + 1] = q end
CQ.IsQuestFlaggedCompleted = function(q) return done[q] == true end
ns.Pipes.MadeCount = function() return 1 end
ns.QuestTip.Money = function() return nil end
_G.C_TradeSkillUI = setmetatable({ GetTradeSkillDisplayName = function(l) return ({ [171] = "Alchemy", [164] = "Blacksmithing", [197] = "Tailoring" })[l] end }, { __index = was.ts })
ns.providers.recipes = { id = "recipes", _entries = { { kind = "recipes", name = "Catseye Draught", recipeID = by[CAT][4], reagents = { { 501, 2 } } } } }
local later = {}
C_Timer.After = function(_, f) later[#later + 1] = f end
local function Run() local n = 0 while later[1] and n < 1000 do n = n + 1; table.remove(later, 1)() end end

local function Rows()
	ns:Changed("writ")
	local out, list = {}, {}
	for _, e in ipairs(ns:GetEntries(ns.providers.writ)) do out[e.itemID] = e; list[#list + 1] = e end
	return out, list
end
local function Pass(r, word)
	local f, out = F.Parse(word), {}
	for _, id in ipairs({ CAT, TURBAN, SHIV, MANA }) do if f and F.Pass(r[id], { f }) then out[#out + 1] = NAMES[id]:sub(1, 3) end end
	return table.concat(out, ",")
end

do -- the rows
	WR.ForgetAsked()
	local r, list = Rows()
	check(#list == 4 and list[1].itemID == TURBAN and list[4].itemID == MANA, "the Writ you have first, what's done last")
	check(r[CAT].fillCost == 200 and r[CAT].detail:find(L["mats %s"]:format(ns.Money(200)), 1, true) and r[CAT].detail:find("Alchemy", 1, true),
		"a recipe of yours, its mats cheaper than buying: " .. r[CAT].detail)
	check(r[TURBAN].fillCost == 5000 and r[TURBAN].detail:find(L["AH %s"]:format(ns.Money(5000)), 1, true) and r[TURBAN].detail:find(L["you have the Writ"], 1, true),
		"no recipe: what one costs; the Writ in your bags is said: " .. r[TURBAN].detail)
	check(r[SHIV].fillCost == 0 and r[SHIV].detail:find(L["in your bags"], 1, true), "what it asks for already yours: " .. r[SHIV].detail)
	check(r[MANA].isDone and r[MANA].detail:find(L["done"], 1, true) == 1, "done, by the game's record of its quest: " .. r[MANA].detail)
	PRICE[CAT] = 150
	r = Rows()
	check(r[CAT].fillCost == 150 and r[CAT].detail:find(L["AH %s"]:format(ns.Money(150)), 1, true), "buying it is cheaper than its mats: that's said: " .. r[CAT].detail)
	PRICE[CAT] = 900
	r = Rows()
	check(Pass(r, "is:todo") == "Cat,Wiz,Ebo" and Pass(r, "is:done") == "Les" and Pass(r, "is:carried") == "Wiz" and Pass(r, "is:fillable") == "Ebo"
		and Pass(r, "is:learned") == "Cat" and Pass(r, "is:unlearned") == "Wiz,Ebo,Les" and Pass(r, "prof:alchemy") == "Cat,Les"
		and Pass(r, "buycost:<1s") == "Ebo", "its filters: " .. Pass(r, "is:todo") .. " / " .. Pass(r, "is:fillable") .. " / " .. Pass(r, "is:learned"))
	check(Pass(r, "is:craftable") == "", "its mats not in your bags: not craftable")
	count[501] = 2
	check(Pass(Rows(), "is:craftable") == "Cat", "its mats in your bags: craftable")
	count[501] = nil
end

do -- how many it asks for: the game's own answer, each quest asked once a session
	WR.ForgetAsked()
	asked = {}
	later = {}
	Rows()
	need[by[MANA][2]], need[by[TURBAN][2]], need[by[CAT][2]] = 5, 1, 3
	Run()
	local one = {}
	for _, q in ipairs(asked) do one[q] = (one[q] or 0) + 1 end
	check(#asked == 150 and one[by[CAT][2]] == 1, "every Writ's quest asked for, once: " .. #asked)
	local r = Rows()
	Run()
	check(#asked == 150, "not again: " .. #asked)
	check(r[CAT].fillCost == 600 and r[CAT].detail:find(L["asks for %d"]:format(3), 1, true) == 1, "three asked for: three's mats, and the row says so: " .. r[CAT].detail)
	check(not r[TURBAN].detail:find(L["asks for %d"]:format(1), 1, true), "one asked for: not said")
	count[CAT] = 2
	r = Rows()
	check(r[CAT].fillCost == 200 and not r[CAT].fillable, "two of the three yours: what the last one costs: " .. tostring(r[CAT].fillCost))
	check(r[CAT].detail:find("2/3", 1, true) == 1, "...and the row says 2/3: " .. r[CAT].detail)
	check(r[CAT].secure == ns.Bags.SECURE and not r[CAT].staysOpen and r[TURBAN].secure == nil and r[TURBAN].staysOpen, "Enter: what's in your bags by the game's press, else where to get it")
	count[CAT] = nil
end

do -- the tooltip
	local function Tip(e)
		local t = { lines = {} }
		function t:AddLine(s) self.lines[#self.lines + 1] = s end
		e.tipMore(e, t)
		return table.concat(t.lines, "\n")
	end
	WR.Taker = function() return { name = "Muggol Breezebeard", detail = "Arathi Highlands" } end
	local r = Rows()
	local s = Tip(r[CAT])
	check(s:find(L["Asks for %s"]:format(L["%d x %s"]:format(3, "Catseye Draught")), 1, true) and s:find("Muggol Breezebeard", 1, true)
		and s:find(L["The Writ itself: %s"]:format(ns.Money(1234)), 1, true) and s:find(L["you can craft it yourself"], 1, true)
		and not s:find(L["Rewards"], 1, true), "how many, both costs, the Writ's own price, who takes it; no money said when the game says none: " .. s)
	ns.QuestTip.Money = function() return 25000 end
	need[by[SHIV][2]] = nil
	s = Tip(r[SHIV])
	check(s:find(ns.Money(25000), 1, true) and s:find(L["(the game hasn't said how many yet: one counted)"], 1, true), "money when the game says it; how many not known: said so: " .. s)
	ns.QuestTip.Money = function() return nil end
	local went
	WR.Taker = function() return { name = "x", activate = function() went = true end } end
	r[CAT].secondary(r[CAT])
	check(went, "Shift+Enter: who takes it")
	local e, after = r[CAT], nil
	WR.Taker = function() return { name = "x", mapTarget = 1417, after = function() after = true end } end
	check(e.secondarySecure.macro(e) == ns.Maps.SECURE.macro({ mapTarget = 1417 }), "...the map opened by the game's press")
	e.secondaryAfter(e)
	WR.Taker = function() return nil end
	check(after and e.secondarySecure.macro(e) == ns.ChatBoxMacro(ns.ItemLink and ns.ItemLink(CAT) or e.name) and e.secondaryIsOpen(e) == false, "nobody known: its link in the chat box")
	WR.Taker = was.taker
end

do -- in plain words
	local function Line(s) local q = WR.Question(s) return q and WR.Line(q) or "nil" end
	for s, want in pairs({
		["craftsman's writs"] = "@writ is:todo sort:buycost ", ["craftsmans writs"] = "@writ is:todo sort:buycost ",
		["writs i can craft"] = "@writ is:todo is:learned sort:buycost ", ["cheapest writs"] = "@writ is:todo sort:buycost ",
		["alchemy writs"] = "@writ is:todo prof:alchemy sort:buycost ", ["my writs"] = "@writ is:todo is:carried sort:buycost ",
		["writs i havent done"] = "@writ is:todo sort:buycost ", ["writs i have done"] = "@writ is:done sort:buycost ",
		["which writs can i turn in"] = "@writ is:todo is:fillable sort:buycost ", ["writs i have mats for"] = "@writ is:todo is:craftable sort:buycost ",
		["how many does the catseye draught writ need"] = "@writ catseye draught sort:buycost ", ["expert writs"] = "@writ expert sort:buycost ",
		["journeyman writs"] = "@writ journeyman sort:buycost ", ["purple elephant writ"] = "nil", ["catseye draught"] = "nil",
		["writ quests"] = "@writ is:todo sort:buycost " }) do
		check(Line(s) == want, s .. " -> " .. Line(s))
	end
end

C_Item.GetItemNameByID, C_Item.GetItemCount, AN.On, AN.CostOf, AN.Price, AN.Said = was.name, was.count, was.on, was.cost, was.price, was.said
CQ.GetQuestObjectives, CQ.RequestLoadQuestByID, CQ.IsQuestFlaggedCompleted = was.obj, was.load, was.flag
ns.providers.recipes, C_Timer.After, ns.Pipes.MadeCount, _G.C_TradeSkillUI = was.recipes, was.after, was.made, was.ts
ns.QuestTip.Money, WR.Taker = was.money, was.taker
WR.ForgetAsked()
ns:Changed("writ")
