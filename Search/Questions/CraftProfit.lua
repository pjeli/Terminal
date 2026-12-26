local ns = select(2, ...)
local L = ns.L

-- What a craft costs and brings (1.15.12), at the auction house's prices (AuctionValues.lua: TradeSkillMaster's,
-- Auctionator's): "what can i craft for profit", "cheapest boots enchant", "cheapest way to level tailoring".
--   craftcost    a recipe's or an enchant's mats, bought: sort:craftcost the cheapest first, craftcost:<1g
--   profit       what it sells for on the auction house, less its cut and the mats: sort:profit, profit:>50s; each row
--                saying the sum. None for what binds when picked up, or makes no item
-- A mat with no price: one vendors everywhere sell (Questie: CP.MANY of them) is named beside the sum, not in it
-- (thread, vials: Auctionator has no price for what nobody auctions); any other, and the craft has no cost to say: never a sum that leaves a mat out
-- without saying so. A price is what's asked, not what sells: the footer says whose it is.

local CP = {}
ns.CraftProfit = CP
local AN, SEP, Lower = ns.Auctionator, ns.DETAIL_SEP, ns.Lower
local Money = ns.Money

CP.CUT = 0.05 -- (the auction house's share of a sale)
-- (a vendor's mat: thread, dye, vials and flux have 23 vendors or more in Questie's data; Strange Dust, sold a few at a
-- time, 11, leather 1)
CP.MANY = 20
CP.KINDS = { recipes = true, missing = true, altrecipe = true, enchant = true }

--- What a row's mats cost (copper) and the vendor's mats that sum leaves out (names, or nil); nil when a mat's price
--- isn't known.
function CP.Cost(e)
	local P, I = ns.Pipes, ns.Integrations
	if not (AN.On() and CP.KINDS[e.kind] and P and P.Reagents) then return nil end
	local sum, priced, without = 0, false, nil
	for _, rg in ipairs(P.Reagents(e) or {}) do
		local each = type(rg[1]) == "number" and AN.CostOf(rg[1])
		if each then
			sum, priced = sum + each * (tonumber(rg[2]) or 1), true
		else
			local sold = I and I.ItemField and I.ItemField(rg[1], "vendors")
			local n = 0
			for _ in pairs(type(sold) == "table" and sold or {}) do n = n + 1 end
			if n < CP.MANY then return nil end
			without = without or {}
			without[#without + 1] = rg[1]
		end
	end
	if not priced then return nil end
	return sum, without
end

--- What crafting one brings (copper, less than 0: a loss), what it sells for, how many it makes, the mats' cost and
--- those left out of it; nil when that can't be said.
function CP.Profit(e)
	if not CP.KINDS[e.kind] then return nil end
	local F = ns.Filters
	local id = F and F.ItemOf and F.ItemOf(e)
	local price = type(id) == "number" and AN.Price(id)
	if not price then return nil end
	local info = F._ and F._.ItemInfo and F._.ItemInfo(id)
	if not info then F.loading = true return nil end -- (does it bind? asked again once the item is in)
	if AN.BindsOnPickup(e) then return nil end
	local cost, without = CP.Cost(e)
	if not cost then return nil end
	local n = ns.Pipes.MadeCount(e.recipeID)
	return math.floor(price * n * (1 - CP.CUT)) - cost, price, n, cost, without
end

local function Without(ids)
	if not ids then return nil end
	local names = {}
	for _, id in ipairs(ids) do names[#names + 1] = ns.ItemName(id) or L["a vendor's mat"] end
	return L["and %s (vendor)"]:format(table.concat(names, ", "))
end
function CP.CostNote(e)
	local cost, without = CP.Cost(e)
	return cost and ns.Join(" ", L["mats %s"]:format(Money(cost)), Without(without)) or nil
end
function CP.ProfitNote(e)
	local got, price, n, cost, without = CP.Profit(e)
	if not got then return nil end
	return ns.Join(SEP, got >= 0 and L["brings %s"]:format(Money(got)) or L["loses %s"]:format(Money(-got)),
		n > 1 and L["AH %s each, makes %d"]:format(Money(price), n) or L["AH %s"]:format(Money(price)),
		ns.Join(" ", L["mats %s"]:format(Money(cost)), Without(without)))
end

do
	local A, F, B = ns.Aggregate, ns.Filters, ns.Bar
	A.FIELDS.craftcost = { label = L["mats' cost"], money = true, num = function(e) return (CP.Cost(e)) end }
	A.FIELDS.profit = { label = L["craft profit"], money = true, num = function(e) return (CP.Profit(e)) end }
	F.SORTS.craftcost, F.SORTS.matcost, F.SORTS.profit = "craftcost", "craftcost", "profit"
	F.VALUES.sort[#F.VALUES.sort + 1] = "craftcost"
	F.VALUES.sort[#F.VALUES.sort + 1] = "profit"
	local CRAFTS = { "recipes", "missing", "altrecipe", "enchant" }
	local SELLS = { "recipes", "missing", "altrecipe" }
	F.APPLIES.sort.craftcost, F.APPLIES.sort.profit = CRAFTS, SELLS
	F.APPLIES.craftcost, F.APPLIES.profit = { ["*"] = CRAFTS }, { ["*"] = SELLS }
	local function Key(of)
		return function(v)
			local r = F.MoneyRange(v)
			return r and function(e) local n = of(e) return n ~= nil and r(n) or false end
		end
	end
	F._.KEYS.craftcost, F._.KEYS.profit = Key(CP.Cost), Key(CP.Profit)
	if B and B.SORTS then
		B.SORTS[#B.SORTS + 1] = { id = "craftcost", label = L["Mats' cost"], field = "craftcost", asc = true, note = CP.CostNote }
		B.SORTS[#B.SORTS + 1] = { id = "profit", label = L["Craft profit"], field = "profit", note = CP.ProfitNote }
	end
end

----------------------------------------------------------------------
-- In plain words
----------------------------------------------------------------------

local CRAFT = { craft = true, crafts = true, crafting = true, crafted = true, craftable = true, craftables = true, recipe = true, recipes = true }
local PROFIT = { profit = true, profits = true, profitable = true, profitably = true }
local MONEY = { money = true, gold = true }
local MONEY_AFTER = { ["for"] = true, make = true, makes = true, making = true, earn = true, earns = true, more = true, most = true }
local CHEAP = { cheap = true, cheapest = true, cheaper = true }
local ENCHANT = { enchant = true, enchants = true, enchantment = true, enchantments = true }
local SKILL = { skillup = true, skillups = true, level = true, leveling = true, levelling = true, skill = true, skilling = true }
local ALT = { alt = true, alts = true, characters = true }
local FILL = {}
for w in ([[what whats what's which is are the a an my me i can could should do does for to at on in of best most more make makes
	making that with sell sells selling ah auction house good worth earn earns get way ways up it how show list all some any and
	thing things stuff item items now right currently]]):gmatch("%S+") do FILL[w] = true end
-- (an enchant's slot as its name says it)
local SLOT = { bracers = "bracer", wrist = "bracer", wrists = "bracer", boot = "boots", feet = "boots", glove = "gloves", hands = "gloves",
	weapons = "weapon", cloaks = "cloak", back = "cloak", shields = "shield", chests = "chest" }

--- The question: { by = "profit" | "craftcost", kind = the list, profs, words, skillup }, or nil.
function CP.Question(text)
	local t = ns.QuestionText(text)
	if not t then return nil end
	local P, AR = ns.Professions, ns.AltRecipes
	local mine = {}
	for _, pr in ipairs(P and P.PlayerProfessions and P.PlayerProfessions() or {}) do
		-- (a name of two words, First Aid, as one: prof:first_aid)
		local name = Lower(pr.name)
		local one = name:gsub(" ", "_")
		if one ~= name then t = (" " .. t .. " "):gsub(" " .. ns.EscapePattern(name) .. " ", " " .. one .. " "):match("^ (.*) $") end
		mine[one] = true
	end
	local list = {}
	for w in t:gmatch("%S+") do list[#list + 1] = w end
	-- "what can plamen warr make for profit": one of your characters
	local who = AR and AR.Named and (t:match("^what can (.-) craft ") or t:match("^what can (.-) make "))
	who = who and AR.Named(who)
	local q = { profs = {}, words = {} }
	local craft, make, profit, money, sell, cheap, enchant, skill, alt = false, false, false, false, false, false, false, false, false
	for i, w in ipairs(list) do
		local prev, nx = list[i - 1] or "", list[i + 1] or ""
		if CRAFT[w] then craft = true
		elseif PROFIT[w] then profit = true
		elseif MONEY[w] and MONEY_AFTER[prev] then money = true
		elseif CHEAP[w] then cheap = true
		elseif ENCHANT[w] then enchant = true
		elseif SKILL[w] then skill = true
		elseif ALT[w] then alt = true
		elseif mine[w] then q.profs[#q.profs + 1] = w
		else
			if w == "make" then make = true end
			if (w == "sell" and prev == "to") or (w == "sells" and nx == "best") then sell = true end
			if not FILL[w] then q.words[#q.words + 1] = SLOT[w] or w end
		end
	end
	local named = craft or #q.profs > 0
	q.kind = (alt or who) and "altrecipe" or "recipe"
	if (profit and (named or make)) or ((money or sell) and craft) then
		if cheap or enchant or skill then return nil end
		q.by = "profit"
		return q
	end
	if not cheap or profit then return nil end
	q.by = "craftcost"
	if enchant then
		q.kind = (ns.providers.enchant and not alt) and "enchant" or q.kind
	elseif skill and named and not alt then
		q.skillup = true
	elseif not craft then return nil end
	return q
end

--- (docs/QUESTIONS.md 4.1: the line is the answer and its Alt+`)
function CP.Line(q)
	local parts = { "@" .. q.kind }
	if q.skillup then parts[#parts + 1] = "is:skillup" end
	if #q.profs > 0 and q.kind ~= "enchant" then parts[#parts + 1] = "prof:" .. table.concat(q.profs, "|") end
	for _, w in ipairs(q.words) do parts[#parts + 1] = w end
	parts[#parts + 1] = q.by == "profit" and "profit:>0 sort:profit" or "craftcost:>0 sort:craftcost"
	return table.concat(parts, " ") .. " "
end
function CP.Footer(q)
	if not AN.On() then return nil end
	return ns.Join(SEP, q.by == "profit" and L["What crafting one brings: the AH price less its cut and the mats"]
		or q.skillup and L["What still raises your skill, the cheapest mats first"] or L["The cheapest mats first"], L["prices: %s"]:format(AN.Said()))
end
function CP.None(q)
	if not AN.On() then return { ns.NoteRow(L["Needs TradeSkillMaster or Auctionator: they know the auction house's prices"]) } end
	-- (no recipe to price at all: what to do about that, not about the prices)
	local p, any = ns.providers[q.kind == "recipe" and "recipes" or q.kind], false
	for _, e in ipairs(p and ns:GetEntries(p) or {}) do if e.recipeID or e.spell then any = true break end end
	if not any and q.kind == "altrecipe" then return ns.AltRecipes.None({ words = {} }) end
	if not any and q.kind == "recipe" then return { ns.NoteRow(L["No recipes known yet: open your professions once"]) } end
	if not AN.AnyPrice() then return { ns.NoteRow(AN.NoPrices()) } end
	return { ns.NoteRow(q.by == "profit" and L["Nothing there sells for more than its mats cost now"] or L["Nothing there whose mats all have a price"]) }
end
