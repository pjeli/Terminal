local ns = select(2, ...)
local L = ns.L

-- What a craft costs and brings (1.15.12), at the auction house's prices (AuctionValues.lua: TradeSkillMaster's,
-- Auctionator's): "what can i craft for profit", "cheapest boots enchant", "cheapest way to level tailoring", "what should
-- i cook for profit".
--   craftcost    a recipe's or an enchant's mats, bought: sort:craftcost the cheapest first, craftcost:<1g
--   profit       what it sells for on the auction house, less its cut and the mats, or to a vendor when that's more:
--                sort:profit, profit:>50s; each row saying it, its tooltip the sum. None for what makes no item
--   sort:daily   what a day of making it brings: CP.BATCH crafts, or as many as sell in a day (TSM's word for its region;
--                without it, all of them): a smoothie bringing 18s that sells six a day after a pasta that brings 3s and
--                sells by the hundred
-- The Legacy Tree's perks are counted (1.16.1, the player's ask; Legacy.lua's LG.Perk, this character's ranks): Master
-- Chef's chance of one more on what you cook, Bartering on what vendors ask for the mats. "Create an extra result": one
-- more dish, also of a craft that makes several (whether it's the whole craft again isn't said anywhere: the less).
-- A mat with no price: one vendors everywhere sell (Questie: CP.MANY of them) is named beside the sum, not in it
-- (thread, vials: Auctionator has no price for what nobody auctions); any other, and the craft has no cost to say: never a sum that leaves a mat out
-- without saying so. A price is what's asked, not what sells: the footer says whose it is.

local CP = {}
ns.CraftProfit = CP
local AN, SEP, Lower = ns.Auctionator, ns.DETAIL_SEP, ns.Lower
local Money = ns.Money
local BEST_HEX = "|cffffd200"

CP.CUT = 0.05 -- (the auction house's share of a sale: the client's AuctionHouse table, ConsignmentRate, 5 in every one of your
-- faction's; the goblins' neutral one takes 15. The deposit comes back with a sale)
CP.BATCH = 20 -- (crafts a day sort:daily counts at most: a stack)
CP.COOKING = 185 -- (its skill line)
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

--- Cooking as this client names it ("Kochkunst").
function CP.CookingName()
	local P = ns.Professions
	for _, pr in ipairs(P and P.PlayerProfessions and P.PlayerProfessions() or {}) do
		if pr.skillLine == CP.COOKING then return pr.name end
	end
	return ns.SpellName(2550) or "Cooking"
end
--- How many more a craft makes on average: Master Chef's chance, for what this character cooks (or could). `best`: as
--- with every rank taken.
function CP.Extra(e, best)
	if e.kind ~= "recipes" and e.kind ~= "missing" then return 0 end
	local line = ns.Num(e.profID) or ns.Num(e.profLine)
	if line and line ~= CP.COOKING or not line and e.profName ~= CP.CookingName() then return 0 end
	local LG = ns.Legacy
	if not (LG and LG.Perk) then return 0 end
	local _, _, pct, most = LG.Perk("chef")
	return ((best and most or pct) or 0) / 100
end

--- What crafting one comes to, or nil when that can't be said: { cost, without (CP.Cost's), made (how many, on average),
--- ah and vendor (what one craft brings sold there, less the auction house's cut (`cut`) and the mats; nil: can't be), price, usual (AN.SellPrice's), pays (a
--- vendor), id }. `best` as CP.Extra's.
function CP.Figures(e, best)
	if not CP.KINDS[e.kind] then return nil end
	local F = ns.Filters
	local id = F and F.ItemOf and F.ItemOf(e)
	if type(id) ~= "number" then return nil end
	local cost, without = CP.Cost(e)
	if not cost then return nil end
	local info = F._ and F._.ItemInfo and F._.ItemInfo(id)
	if not info then F.loading = true return nil end -- (does it bind? asked again once the item is in)
	local f = { id = id, cost = cost, without = without, made = ns.Pipes.MadeCount(e.recipeID) + CP.Extra(e, best) }
	f.price, f.usual = AN.SellPrice(id)
	if f.price and not AN.BindsOnPickup(e) then 
		f.cut = f.price * f.made * CP.CUT
		f.ah = math.floor(f.price * f.made - f.cut) - cost
	end
	f.pays = ns.Num(info.sell)
	if f.pays and f.pays > 0 then f.vendor = math.floor(f.pays * f.made) - cost end
	return (f.ah or f.vendor) and f or nil
end
--- What crafting one brings (copper, less than 0: a loss), sold where it brings the most; its figures; true: to a vendor.
function CP.Profit(e, best)
	local f = CP.Figures(e, best)
	if not f then return nil end
	if f.vendor and (not f.ah or f.vendor > f.ah) then return f.vendor, f, true end
	return f.ah, f, false
end
--- What a day of it brings (CP.BATCH crafts, or as many as sell), how many crafts that is, the figures, true: to a vendor
--- (which takes any number), and how many sell in a day (nil: nothing says).
function CP.Daily(e, best)
	local f = CP.Figures(e, best)
	if not f then return nil end
	local sold = f.ah and AN.SoldPerDay(f.id)
	local crafts = sold and math.min(CP.BATCH, sold / f.made) or CP.BATCH
	local ah, vendor = f.ah and f.ah * crafts, f.vendor and f.vendor * CP.BATCH
	if vendor and (not ah or vendor > ah) then return vendor, CP.BATCH, f, true, sold end
	return ah, crafts, f, false, sold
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
-- (1.16.2, the player's screenshot: "it's not very easy to tell what the answer is", rows cut off) a row says what's in it
-- for you and no more, "1s 95c profit, 39s for 20"; the sum behind it is its tooltip's
local function Profit(got) return got >= 0 and L["%s profit"]:format(Money(got)) or L["loses %s"]:format(Money(-got)) end
function CP.ProfitNote(e)
	local got, _, toVendor = CP.Profit(e)
	return got and ns.Join(SEP, Profit(got), toVendor and L["to a vendor"] or nil) or nil
end
--- (true: instead of the row's own detail, which for a dish of yours is only "Cooking")
function CP.DailyNote(e)
	local day, crafts, f, toVendor = CP.Daily(e)
	if not day then return nil end
	local each = toVendor and f.vendor or f.ah
	return ns.Join(SEP, Profit(each), each > 0 and (crafts >= CP.BATCH and L["%s for %d"]:format(Money(day), crafts) or L["%s a day: few sell"]:format(Money(day))) or nil,
		toVendor and L["to a vendor"] or nil), e.kind == "recipes" and e.profName == CP.CookingName()
end

--- What the Legacy Tree does for cooking, in the best dish's tooltip: the ranks counted, what the rest would bring, the
--- points to spend, Bartering.
local function ChefTip(t)
	local LG = ns.Legacy
	local chef = ns.SpellName(LG.PERKS.chef.spell) or "Master Chef"
	local rank, max, pct = LG.Perk("chef")
	t:AddLine(" ")
	if not rank then t:AddLine(L["%s: not read, so not counted"]:format(chef), 0.6, 0.6, 0.6, true) return end
	t:AddLine(("%s %d/%d"):format(chef, rank, max), 1, 0.82, 0)
	t:AddLine(pct > 0 and L["%d%% chance of one more dish, counted"]:format(pct) or L["not taken"], 1, 1, 1, true)
	if rank < max then
		-- (with every rank: the best then, maybe another dish; one that loses now may be)
		local best, bestGot
		for _, e in ipairs(ns:GetEntries(ns.providers.recipes)) do
			local g = e.recipeID and CP.Extra(e, true) > 0 and CP.Daily(e, true)
			if g and (not bestGot or g > bestGot) then best, bestGot = e, g end
		end
		if best and bestGot > 0 then
			local _, _, b, v = CP.Daily(best, true)
			t:AddLine(L["At %d/%d the best is %s: %s profit"]:format(max, max, tostring(best.name), Money(v and b.vendor or b.ah)), 1, 1, 1, true)
		end
		local unspent = LG.Unspent()
		if unspent and unspent > 0 then t:AddLine(L["Legacy Points to spend: %d"]:format(unspent), 0.25, 1, 0.25, true) end
	end
	local br, bmax, off = LG.Perk("barter")
	if br and br > 0 then t:AddLine(L["%s %d/%d: vendors' mats %d%% cheaper"]:format(ns.SpellName(LG.PERKS.barter.spell) or "Bartering", br, bmax, off), 1, 1, 1, true) end
end
--- The sum behind a row's profit, line by line, in its tooltip (Bar.lua's B.NoteRows: a sort's `tip`).
local function Sum(e, t, f, toVendor, sold)
	local net = toVendor and f.vendor or f.ah
	local all = math.floor((toVendor and f.pays or f.price) * f.made) -- (before the cut and the mats: the lines add up)
	local each = Money(toVendor and f.pays or f.price)
	local made = f.made % 1 ~= 0 and ("%.1f"):format(f.made) or tostring(f.made)
	t:AddLine(" ")
	t:AddLine(L["What one craft brings"], 1, 0.82, 0)
	t:AddDoubleLine((toVendor and L["A vendor pays"] or L["Sells for"]) .. (f.made ~= 1 and (" (%s x %s)"):format(made, each) or ""), Money(all), 1, 1, 1, 1, 1, 1)
	if not toVendor then t:AddDoubleLine(L["The AH's %d%% cut"]:format(CP.CUT * 100), "-" .. Money(all - net - f.cost), 1, 1, 1, 1, 1, 1) end
	t:AddDoubleLine(L["Mats"], "-" .. Money(f.cost), 1, 1, 1, 1, 1, 1)
	if f.without then t:AddLine(Without(f.without), 0.6, 0.6, 0.6, true) end
	local good = net >= 0
	t:AddDoubleLine(good and L["Profit"] or L["Loss"], Money(math.abs(net)), 1, 0.82, 0, good and 0.25 or 1, good and 1 or 0.25, 0.25)
	if not toVendor and f.usual then t:AddLine(L["At its usual price: the ones listed now ask far more"], 0.6, 0.6, 0.6, true) end
	if sold and not toVendor then t:AddLine(ns.UpperFirst(sold >= 1 and L["sold a day: %s"]:format(ns.Thousands(math.floor(sold))) or L["hardly sells"]), 0.6, 0.6, 0.6) end
	if rawget(e, "bestCook") then ChefTip(t) end
end
function CP.ProfitTip(e, t)
	local got, f, toVendor = CP.Profit(e)
	if got then Sum(e, t, f, toVendor, f.ah and AN.SoldPerDay(f.id)) end
end
function CP.DailyTip(e, t)
	local got, _, f, toVendor, sold = CP.Daily(e)
	if got then Sum(e, t, f, toVendor, sold) end
end

do
	local A, F, B = ns.Aggregate, ns.Filters, ns.Bar
	A.FIELDS.craftcost = { label = L["mats' cost"], money = true, num = function(e) return (CP.Cost(e)) end }
	A.FIELDS.profit = { label = L["craft profit"], money = true, num = function(e) return (CP.Profit(e)) end }
	A.FIELDS.daily = { label = L["profit a day"], money = true, num = function(e) return (CP.Daily(e)) end }
	F.SORTS.craftcost, F.SORTS.matcost, F.SORTS.profit, F.SORTS.daily = "craftcost", "craftcost", "profit", "daily"
	F.VALUES.sort[#F.VALUES.sort + 1] = "craftcost"
	F.VALUES.sort[#F.VALUES.sort + 1] = "profit"
	F.VALUES.sort[#F.VALUES.sort + 1] = "daily"
	local CRAFTS = { "recipes", "missing", "altrecipe", "enchant" }
	local SELLS = { "recipes", "missing", "altrecipe" }
	F.APPLIES.sort.craftcost, F.APPLIES.sort.profit, F.APPLIES.sort.daily = CRAFTS, SELLS, SELLS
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
		B.SORTS[#B.SORTS + 1] = { id = "profit", label = L["Craft profit"], field = "profit", note = CP.ProfitNote, tip = CP.ProfitTip }
		B.SORTS[#B.SORTS + 1] = { id = "daily", label = L["Profit a day"], field = "daily", note = CP.DailyNote, tip = CP.DailyTip }
	end
end

----------------------------------------------------------------------
-- In plain words
----------------------------------------------------------------------

local CRAFT = { craft = true, crafts = true, crafting = true, crafted = true, craftable = true, craftables = true, recipe = true, recipes = true }
local PROFIT = { profit = true, profits = true, profitable = true, profitably = true }
local MONEY = { money = true, gold = true }
local MONEY_AFTER = { ["for"] = true, max = true, maximum = true, make = true, makes = true, making = true, earn = true, earns = true, more = true, most = true }
local CHEAP = { cheap = true, cheapest = true, cheaper = true }
local ENCHANT = { enchant = true, enchants = true, enchantment = true, enchantments = true }
local SKILL = { skillup = true, skillups = true, level = true, leveling = true, levelling = true, skill = true, skilling = true }
-- (cooking, however it's said; food only when the line is about what it brings)
local COOK = { cook = true, cooks = true, cooking = true, cooked = true, chef = true, chefs = true }
local FOOD = { food = true, foods = true, dish = true, dishes = true, meal = true, meals = true }
local CHEF = { master = true, legacy = true, talent = true, talents = true, perk = true, perks = true, points = true, specialization = true, spec = true }
local ALT = { alt = true, alts = true, characters = true }
local FILL = {}
for w in ([[what whats what's which is are the a an my me i can could should do does for to at on in of best most more make makes
	making that with sell sells selling ah auction house good worth earn earns get way ways up it how show list all some any and
	thing things stuff item items now right currently max maximum maximize recommend recommended recommendation today]]):gmatch("%S+") do FILL[w] = true end
-- (an enchant's slot as its name says it)
local SLOT = { bracers = "bracer", wrist = "bracer", wrists = "bracer", boot = "boots", feet = "boots", glove = "gloves", hands = "gloves",
	weapons = "weapon", cloaks = "cloak", back = "cloak", shields = "shield", chests = "chest" }

--- The question: { by = "profit" | "craftcost", kind = the list, profs, words, skillup }, or nil.
function CP.Question(text)
	local t = ns.QuestionText(text)
	if not t then return nil end
	local P, AR = ns.Professions, ns.AltRecipes
	local mine, cooking = {}, nil
	for _, pr in ipairs(P and P.PlayerProfessions and P.PlayerProfessions() or {}) do
		-- (a name of two words, First Aid, as one: prof:first_aid)
		local name = Lower(pr.name)
		local one = name:gsub(" ", "_")
		if one ~= name then t = (" " .. t .. " "):gsub(" " .. ns.EscapePattern(name) .. " ", " " .. one .. " "):match("^ (.*) $") end
		mine[one] = true
		if pr.skillLine == CP.COOKING then cooking = name end
	end
	local list = {}
	for w in t:gmatch("%S+") do list[#list + 1] = w end
	-- "what can plamen warr make for profit": one of your characters
	local who = AR and AR.Named and (t:match("^what can (.-) craft ") or t:match("^what can (.-) make "))
	who = who and AR.Named(who)
	local q = { profs = {}, words = {} }
	local craft, make, profit, money, sell, cheap, enchant, skill, alt, cook, food = false, false, false, false, false, false, false, false, false, false, false
	for _, w in ipairs(list) do
		if COOK[w] or w == cooking then cook = true elseif FOOD[w] then food = true end
	end
	for i, w in ipairs(list) do
		local prev, nx = list[i - 1] or "", list[i + 1] or ""
		if CRAFT[w] then craft = true
		elseif PROFIT[w] then profit = true
		elseif MONEY[w] and MONEY_AFTER[prev] then money = true
		elseif CHEAP[w] then cheap = true
		elseif ENCHANT[w] then enchant = true
		elseif SKILL[w] then skill = true
		elseif ALT[w] then alt = true
		elseif COOK[w] or w == cooking or (cook and CHEF[w]) then craft = true
		elseif mine[w] then q.profs[#q.profs + 1] = w
		else
			if w == "make" then make = true end
			if (w == "sell" and prev == "to") or (w == "sells" and nx == "best") then sell = true end
			if not FILL[w] then q.words[#q.words + 1] = SLOT[w] or w end
		end
	end
	-- (cooking asked about what it brings: its own order and advice; "cheapest way to level cooking" is every profession's)
	food = food and (profit or money or sell)
	if cook or food then
		craft = true
		table.insert(q.profs, 1, ((cooking or Lower(CP.CookingName())):gsub(" ", "_")))
		for i = #q.words, 1, -1 do if FOOD[q.words[i]] and (profit or money or sell) then table.remove(q.words, i) end end
	end
	local named = craft or #q.profs > 0
	q.kind = (alt or who) and "altrecipe" or "recipe"
	if (profit and (named or make)) or ((money or sell) and craft) then
		if cheap or enchant or skill then return nil end
		q.by = "profit"
		q.cook = (cook or food) and #q.profs == 1 and q.kind == "recipe" or nil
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
	parts[#parts + 1] = q.cook and "profit:>0 sort:daily" or q.by == "profit" and "profit:>0 sort:profit" or "craftcost:>0 sort:craftcost"
	return table.concat(parts, " ") .. " "
end
--- The answer among the rows: "Best: Barbecued Buzzard Wing" in gold, on the row of the most profit, however the bar sorts
--- them. Still that row (Enter, sending it, its name), drawn otherwise.
function CP.Mark(q, rows)
	if q.by ~= "profit" then return end
	local of = q.cook and CP.Daily or CP.Profit
	local top, most
	for _, e in ipairs(rows) do
		if rawget(e, "_note") then -- (a view of this search's own: B.NoteRows)
			e.shownName, e.color, e.bestCook = nil, nil, nil
			local g = of(e)
			if g and (not most or g > most) then top, most = e, g end
		end
	end
	if top then top.shownName, top.color, top.bestCook = L["Best: %s"]:format(tostring(top.name)), BEST_HEX, q.cook end
end
function CP.Footer(q)
	if not AN.On() then return nil end
	local chef
	if q.cook then
		local rank, max = ns.Legacy.Perk("chef")
		local name = ns.SpellName(ns.Legacy.PERKS.chef.spell) or "Master Chef"
		chef = not rank and L["%s: not read, so not counted"]:format(name) or rank > 0 and L["%s %d/%d counted"]:format(name, rank, max) or nil
	end
	return ns.Join(SEP, q.by == "profit" and L["After the mats and the AH's %d%% cut"]:format(CP.CUT * 100)
		or q.skillup and L["What still raises your skill, the cheapest mats first"] or L["The cheapest mats first"], chef, L["prices: %s"]:format(AN.Said()))
end
function CP.None(q)
	if not AN.On() then return { ns.NoteRow(L["Needs TradeSkillMaster or Auctionator: they know the auction house's prices"]) } end
	-- (no recipe to price at all: what to do about that, not about the prices)
	local p, any = ns.providers[q.kind == "recipe" and "recipes" or q.kind], false
	local cooking = q.cook and CP.CookingName()
	for _, e in ipairs(p and ns:GetEntries(p) or {}) do
		if (e.recipeID or e.spell) and (not cooking or e.profName == cooking) then any = true break end
	end
	if not any and cooking then return { ns.NoteRow(L["No cooking recipes known yet: open your Cooking window once"]) } end
	if not any and q.kind == "altrecipe" then return ns.AltRecipes.None({ words = {} }) end
	if not any and q.kind == "recipe" then return { ns.NoteRow(L["No recipes known yet: open your professions once"]) } end
	if not AN.AnyPrice() then return { ns.NoteRow(AN.NoPrices()) } end
	return { ns.NoteRow(q.by == "profit" and L["Nothing there sells for more than its mats cost now"] or L["Nothing there whose mats all have a price"]) }
end
