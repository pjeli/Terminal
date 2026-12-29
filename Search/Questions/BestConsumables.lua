local ns = select(2, ...)
local L = ns.L

-- "best consumables", "best healing potion", "best food", "best agility elixir", "best sharpening stone", "best
-- bandage": Providers/Consumables.lua's list (@supply, 1.15.13), asked in plain words, and its filters:
--   is:best          the set to be prepared with: what gives you stats and counts together, the strongest you can use now
--   purpose:         what it's for (healing, food, elixir, weapon...) or what it gives (purpose:agility): purpose:a|b either
--   sort:strongest   by purpose, the strongest for you first
-- and the cheap ones (1.15.16: "cheap consumables", "cheap healing potion"), by TradeSkillMaster's or Auctionator's prices:
--   is:cheap         the set again, for each pick what gives most for its price, at least half as strong (CN.Cheap)
--   strong:you       at least half as strong as the strongest of its purpose; strong:agility: by the Agility it gives
--   sort:buycost     what one costs, the cheapest first, each row saying it

local AN = ns.Auctionator
local CN, SEP = ns.Consumables, ns.DETAIL_SEP
local BC = {}
ns.BestConsumables = BC

-- a purpose's words, as purpose: and the questions take them; the first is the one offered
BC.PURPOSE = {
	heal = { "healing" }, mana = { "mana" }, stone = { "healthstone", "healthstones" }, gem = { "managem" },
	bandage = { "bandage", "bandages" }, food = { "food" }, drink = { "drink", "drinks", "water" }, fed = { "bufffood", "wellfed" },
	flask = { "flask", "flasks" }, elixir = { "elixir", "elixirs" }, scroll = { "scroll", "scrolls" }, boost = { "statpotion" },
	buff = { "otherbuff" }, weapon = { "weapon" }, sharpen = { "sharpening", "weightstone", "weightstones", "whetstone", "whetstones" }, oil = { "oil", "oils" },
	poison = { "poison", "poisons" }, protect = { "protection" }, lure = { "lure", "lures", "bait", "baits" },
}
BC.STAT = {
	str = { "strength" }, agi = { "agility" }, sta = { "stamina" }, int = { "intellect" }, spi = { "spirit" },
	maxhp = { "health" }, ap = { "attackpower" }, sp = { "spellpower", "spelldamage" }, heal = { "healingpower" }, crit = { "crit", "critical" },
	armor = { "armor", "armour" }, mp5 = { "manaregen" }, fish = { "fishing" }, fire = { "fire" }, frost = { "frost" },
	shadow = { "shadow" }, holy = { "holy" }, nature = { "nature" }, arcane = { "arcane" },
}
local purposeOf, statOf = {}, {}
for id, words in pairs(BC.PURPOSE) do for _, w in ipairs(words) do purposeOf[w] = id end end
for id, words in pairs(BC.STAT) do for _, w in ipairs(words) do statOf[w] = id end end

do
	local A, F, B = ns.Aggregate, ns.Filters, ns.Bar
	local ON = { "supply" }
	F._.KEYS.purpose = function(v)
		local want, stats, any = {}, {}, false
		for w in v:gmatch("[^|]+") do
			if purposeOf[w] then want[purposeOf[w]], any = true, true end
			if statOf[w] then stats[#stats + 1], any = statOf[w], true end
		end
		return any and function(e)
			local gives = rawget(e, "purpose") and rawget(e, "gives")
			if not gives then return false end
			-- (a weapon's: a stone or an oil)
			if want[e.purpose] or want[rawget(e, "onWeapon")] then return true end
			for _, s in ipairs(stats) do
				-- (a school's: its damage, a hit's too, or what's absorbed of it; attack power, a bow's too)
				if gives[s] or gives["abs" .. s] or gives["hit" .. s] or (s == "ap" and gives.rap) then return true end
			end
			return false
		end or nil
	end
	F._.KEYS.strong = function(v)
		local stats = {}
		for word in v:gmatch("[^|]+") do
			if word ~= "you" and not statOf[word] then return nil end
			stats[#stats + 1] = statOf[word] or false
		end
		return #stats > 0 and function(e)
			if e.kind ~= "supply" then return false end
			for _, s in ipairs(stats) do if CN.Strong(e, s or nil) then return true end end
			return false
		end or nil
	end
	F._.IS.cheap = function(e)
		if e.kind ~= "supply" then return false end
		local set = CN.Cheap()
		return set ~= nil and set.by[e.key] ~= nil
	end
	local function BuyCost(e)
		if e.kind == "writ" then return ns.Writs.Cost(e) end -- (what it takes to fill one: Writs.lua, 1.16.8)
		return e.kind == "supply" and AN.On() and AN.CostOf(e.itemID) or nil
	end
	F._.KEYS.buycost = function(v)
		local r = F.MoneyRange(v)
		return r and function(e) local n = BuyCost(e) return n ~= nil and r(n) or false end
	end
	F.APPLIES.buycost = { ["*"] = { "supply", "writ" } }
	--- "1g 20s, instead of Elixir of the Mongoose (6g 10s)"
	local function CostNote(e)
		if e.kind == "writ" then return nil end -- (its row says it)
		local cost, set = BuyCost(e), CN.Cheap()
		local x = set and set.by[e.key]
		local pick = x and x.pick.key ~= e.key and x.pick
		local dear = pick and BuyCost(pick)
		return ns.Join(SEP, cost and ns.Money(cost) or nil, pick and L["instead of %s"]:format(pick.name .. (dear and " (" .. ns.Money(dear) .. ")" or "")) or nil)
	end
	F._.IS.best = function(e) return rawget(e, "best") == true and e.kind == "supply" end
	local offered = {}
	for _, words in pairs(BC.PURPOSE) do offered[#offered + 1] = words[1] end
	for _, words in pairs(BC.STAT) do offered[#offered + 1] = words[1] end
	table.sort(offered)
	F.VALUES.purpose, F.APPLIES.purpose = offered, { ["*"] = ON }
	F.VALUES.is[#F.VALUES.is + 1], F.APPLIES.is.best = "best", ON
	F.VALUES.is[#F.VALUES.is + 1], F.APPLIES.is.cheap = "cheap", ON
	F.VALUES.strong, F.APPLIES.strong = { "you", "strength", "agility", "stamina", "intellect", "spirit" }, { ["*"] = ON }
	A.FIELDS.buycost = { label = L["What it costs"], money = true, num = BuyCost }
	F.SORTS.buycost = "buycost"
	F.VALUES.sort[#F.VALUES.sort + 1], F.APPLIES.sort.buycost = "buycost", { "supply", "writ" }
	A.FIELDS.strongest = { label = L["Strongest"], num = function(e) return rawget(e, "strongest") end }
	F.SORTS.strongest = "strongest"
	F.VALUES.sort[#F.VALUES.sort + 1], F.APPLIES.sort.strongest = "strongest", ON
	if B and B.SORTS then B.SORTS[#B.SORTS + 1] = { id = "strongest", label = L["Strongest"], field = "strongest", asc = true }
		B.SORTS[#B.SORTS + 1] = { id = "buycost", label = L["What it costs"], field = "buycost", asc = true, note = CostNote } end
end

----------------------------------------------------------------------
-- In plain words
----------------------------------------------------------------------

local CUE = { best = true, strongest = true, top = true, highest = true, greatest = true, should = true }
local CHEAP = { cheap = true, cheapest = true, cheaper = true, budget = true, affordable = true, inexpensive = true }
local ALL = { consumable = true, consumables = true, consumes = true, supply = true, supplies = true }
local POTION = { potion = true, potions = true, pot = true, pots = true }
local HEALING = { healing = true, health = true, heal = true }
local MENDS = { healing = true, bandage = true, healthstone = true } -- (purposes that heal anyway: "best healing bandage")
local BUFF = { buff = true, buffs = true }
local STONE = { stone = true, stones = true }
local FILL = {}
for w in ([[what whats which is are the a an my me i can could do does use using for to at on in of now right currently level class
	spec available get bring take eat have need raid raids raiding dungeon dungeons leveling levelling list show all some any and or
	good but decent alternative alternatives with their most well fed enhancement temporary]]):gmatch("%S+") do FILL[w] = true end

--- The question: { purposes = { purpose: words }, stats = { purpose: words } }, both empty for "best consumables"; or nil.
function BC.Question(text)
	local t = ns.QuestionText(text)
	if not t then return nil end
	t = (" " .. t .. " "):gsub(" attack power ", " attackpower "):gsub(" spell power ", " spellpower "):gsub(" spell damage ", " spellpower ")
		:gsub(" health ?stone", " healthstone"):gsub(" mana gem ", " managem ")
	local class = ns.ClassToken()
	class = class and ns.Lower(class)
	local health = false -- ("health elixir": more health, not healing power)
	local cue, all, potion, healing, mana, buff, stone, protect, food, weapon = false, false, false, false, false, false, false, false, false, false
	local q = { purposes = {}, stats = {} }
	local function Add(list, w) for _, o in ipairs(list) do if o == w then return end end list[#list + 1] = w end
	for w in t:gmatch("%S+") do
		if CUE[w] then cue = true
		elseif CHEAP[w] then cue, q.cheap = true, true
		elseif ALL[w] then all = true
		elseif POTION[w] then potion = true
		elseif HEALING[w] then healing, health = true, health or w == "health"
		elseif w == "mana" then mana = true
		elseif BUFF[w] then buff = true
		elseif STONE[w] then stone = true
		elseif w == "protection" then protect = true
		elseif w == "weapon" then weapon = true
		elseif w == "food" or w == "foods" then food = true
		elseif purposeOf[w] then Add(q.purposes, BC.PURPOSE[purposeOf[w]][1])
		elseif statOf[w] then Add(q.stats, BC.STAT[statOf[w]][1])
		elseif not FILL[w] and w ~= class then return nil end
	end
	if not cue then return nil end
	if protect then
		-- ("fire protection potion"; "protection" alone is a warrior's talents)
		if not (potion or #q.stats > 0) then return nil end
		q.purposes = { "protection" }
		return q
	end
	if stone and not weapon and not q.purposes[1] then return nil end -- ("best stone": which?)
	if weapon and (stone or buff) then Add(q.purposes, "weapon") elseif weapon and not q.purposes[1] then return nil end
	if food then Add(q.purposes, "bufffood") end -- (1.15.15, the player: not what only fills you)
	if potion then
		if healing or mana then
			if healing then Add(q.purposes, "healing") end
			if mana then Add(q.purposes, "mana") end
		elseif #q.stats > 0 then Add(q.purposes, "statpotion")
		else Add(q.purposes, "healing"); if CN.Me().mana then Add(q.purposes, "mana") end end
	elseif healing and MENDS[q.purposes[1]] then healing = false
	elseif health then Add(q.stats, "health"); Add(q.stats, "stamina")
	elseif healing then Add(q.stats, "healingpower")
	elseif mana then Add(q.stats, "manaregen") end
	if #q.purposes > 0 then return q end
	-- (stats alone: "best agility buff", "best consumables for agility"; a stat's gear, "best agility", isn't this)
	if all or (buff and #q.stats > 0) then return q end
	return nil
end

--- (docs/QUESTIONS.md 4.1: the line is the answer and its Alt+`)
function BC.Line(q)
	local parts = { "@supply" }
	if #q.purposes > 0 then parts[#parts + 1] = "purpose:" .. table.concat(q.purposes, "|") end
	if #q.stats > 0 then parts[#parts + 1] = "purpose:" .. table.concat(q.stats, "|") end
	local kinds = (#q.purposes + #q.stats) > 0
	if q.cheap then
		-- (one kind: those still good, the cheapest first; no price, no telling)
		parts[#parts + 1] = kinds and "is:usable strong:" .. (#q.stats > 0 and table.concat(q.stats, "|") or "you") .. " buycost:>0" or "is:cheap"
	else parts[#parts + 1] = kinds and "is:usable" or "is:best" end
	parts[#parts + 1] = q.cheap and "sort:buycost" or "sort:strongest"
	return table.concat(parts, " ") .. " "
end

local function Names(list, of)
	local names = {}
	for i, x in ipairs(list) do if i <= 3 then names[i] = of(x) end end
	return table.concat(names, ", ") .. (#list > 3 and "..." or "")
end
--- "one of each for 14g 30s, the most for the money, left out for the price: Flask of the Titans (120g), no price known:
--- R.O.I.D.S., prices: TSM"
function BC.CheapFooter(q)
	if not AN.On() then return nil end
	local set = #q.purposes + #q.stats == 0 and CN.Cheap()
	return ns.Join(SEP, set and set.total > 0 and ns.Join(" ", L["one of each for %s"]:format(ns.Money(set.total)),
			#set.vendor > 0 and L["and %s (vendor)"]:format(Names(set.vendor, function(e) return e.name end)) or nil) or nil,
		set and L["the most for the money"] or L["at least half as strong as the best"],
		set and #set.dear > 0 and L["left out for the price: %s"]:format(Names(set.dear, function(x) return x.e.name .. " (" .. ns.Money(x.cost) .. ")" end)) or nil,
		set and #set.unpriced > 0 and L["no price known: %s"]:format(Names(set.unpriced, function(e) return e.name end)) or nil,
		L["prices: %s"]:format(AN.Said()))
end

function BC.Footer(q)
	if q and q.cheap then return BC.CheapFooter(q) end
	local F = ns.Filters
	local _, role = nil, (F.MyWeightSets()[1] or {})[2]
	return ns.Join(SEP, q and #q.purposes + #q.stats == 0 and L["all of these count together, one flask at a time"] or nil, role and L["The strongest you can use now, stats judged for %s (.weights)"]:format(F.ROLE_SAY[role] or role)
		or L["The strongest you can use now, stats judged by .weights"], not CN.Sure() and L["without Questie, some may be impossible to get"] or nil)
end
function BC.None(q)
	if q and q.cheap then
		if not AN.On() then return { ns.NoteRow(L["Needs TradeSkillMaster or Auctionator: they know the auction house's prices"]) } end
		if not AN.AnyPrice() then return { ns.NoteRow(AN.NoPrices()) } end
	end
	return { ns.NoteRow(L["None you can use now"]) }
end
