local ns = select(2, ...)
local L = ns.L

-- What a token turns into, and what an item comes from: AtlasLoot's token data (AtlasLootClassic/Data/Token.lua: its
-- public AtlasLoot.Data.Token.GetTokenData and GetClassItemsForToken), read in the game, never copied. A token's data is
-- a list of items ({ id, count } or an id; 0 starts a new group; "CLASS_WARRIOR" starts a class's group) and a type
-- that says what the list is: what it's turned in for (Dire Maul's books, Zul'Gurub's and Ahn'Qiraj's pieces, the
-- tier tokens, a Libram's arcanum), what it holds (a sack of gems), a quest's rewards (Head of Onyxia). Only the first
-- group is what it gives, unless the groups are classes' (each class its own) or the list is what it holds (every
-- group); a list of what it's bought with, or the crafts it's a reagent for, gives nothing.
--
--   libram of focus > rewards        "what does libram of focus give": what you get for it (your class's first)
--   black pearl > sources            "where to find black pearl": ... and "Blue Sack of Gems  Contains it"
--
-- "rewards" is a quest's (Rewards.lua) and a faction's (OneForAll's Armory.lua) too: this definition is the tokens'.
-- The tokens looked at are the items of AtlasLoot's loot list (@loot): the reverse ("what gives it") is made once per
-- list.

local TK = {}
ns.Tokens = TK
local Safe, Str, Lower = ns.Safe, ns.Str, ns.Lower
local SEP = ns.DETAIL_SEP

-- the types whose every group is what it gives (possible items, quest rewards, loot, contents); those giving nothing:
-- a reagent for crafts, bought with, achievements
local ALL_GROUPS = { [2] = true, [3] = true, [9] = true, [11] = true }
local NONE = { [5] = true, [7] = true, [10] = true }
local HOLDS = { [2] = true, [11] = true } -- (said "Contains it", not "Gives it")
TK.DUMMY = 900000 -- (AtlasLoot's numbers from here up stand for no item)

local function Token()
	local AL = rawget(_G, "AtlasLoot")
	local D = type(AL) == "table" and AL.Data
	local T = type(D) == "table" and D.Token
	return type(T) == "table" and type(T.GetTokenData) == "function" and T or nil
end
TK.Api = Token

-- what each token gives, kept (its data never changes): id -> list or false
local gives, givesCount = {}, 0

--- What a token gives: { { id, count (a number or AtlasLoot's "1-3"), class ("WARRIOR") } }, or nil (not a token,
--- or nothing it gives).
function TK.Gives(token)
	if type(token) ~= "number" then return nil end
	local got = gives[token]
	if got ~= nil then return got or nil end
	local T = Token()
	if not T then return nil end -- (not kept: AtlasLoot may come later)
	local data = Safe(T.GetTokenData, token)
	if type(data) == "number" then data = Safe(T.GetTokenData, data) end -- (a card names its deck: read before AtlasLoot's init)
	local out
	if type(data) == "table" and not NONE[data.type] then
		local all = ALL_GROUPS[data.type] or false
		local class = type(data.type) == "string" and data.type:match("^%u+$") or nil -- (a Dire Maul book: its class's)
		local byClass = false
		out = {}
		for _, v in ipairs(data) do
			if v == 0 then
				if byClass then class = nil elseif not all then break end
			elseif type(v) == "string" then
				local c = v:match("^CLASS_(%u+)$") -- ("prof1234": a craft, not an item)
				if c then class, byClass = c, true end
			else
				local id, count = v, nil
				if type(v) == "table" then id, count = v[1], v[2] end
				if type(id) == "number" and id > 0 and id < TK.DUMMY and id ~= token and (class or not byClass) then
					out[#out + 1] = { id = id, count = count, class = class }
				end
			end
		end
		if #out == 0 then out = nil end
	end
	-- (every loot item is asked once: most are no token, kept as false)
	if givesCount > 40000 then gives, givesCount = {}, 0 end
	gives[token], givesCount = out or false, givesCount + 1
	return out
end
TK.Forget = function() gives, givesCount = {}, 0; TK.index = nil end -- (tests)

--- Does it give what it holds ("Contains it": a sack, a bag) rather than what it's turned in for?
function TK.Holds(token)
	local T = Token()
	local data = T and Safe(T.GetTokenData, token)
	return type(data) == "table" and HOLDS[data.type] == true
end

-- the loot list's tokens, made once per list: { list, ids (token ids), from (an item -> the tokens giving it), names
-- (lowercase name -> token id), whole (every token's name was in), at (the next loot row to look at) }. Every loot row is
-- looked at, so the idle warm-up reads them ahead, a slice a frame (TK.Warm, 1.4.4); asked for before that's done,
-- what's left is read at once.
local DONE = math.huge
local function Fresh(list)
	return { list = list, ids = {}, from = {}, names = {}, whole = false, seen = {}, at = Token() and 1 or DONE }
end
local function One(x, i)
	local l = x.list[i]
	local id = l and l.itemID
	if type(id) == "number" and not x.seen[id] then
		x.seen[id] = true
		local g = TK.Gives(id)
		if g then
			x.ids[#x.ids + 1] = id
			for _, it in ipairs(g) do
				local f = x.from[it.id]
				if not f then f = {}; x.from[it.id] = f end
				f[#f + 1] = { token = id, class = it.class }
			end
		end
	end
end
local function Index()
	local p = ns.providers.loot
	local list = p and ns:GetEntries(p) or {}
	local x = TK.index
	if not (x and x.list == list) then
		x = Fresh(list)
		TK.index = x
	end
	if x.at ~= DONE then
		for i = x.at, #list do One(x, i) end
		x.at, x.seen = DONE, nil
	end
	-- (names: the game's, as they come in; looked at again only while some are missing, once a second at most: an item
	-- the client never names would have had every keystroke read them all, 1.3.13, review)
	local now = GetTime and GetTime() or 0
	if not x.whole and (not x.namesAt or now - x.namesAt >= 1) then
		x.namesAt = now
		local all = true
		local get = C_Item and C_Item.GetItemNameByID
		for _, id in ipairs(x.ids) do
			local n = get and Str(Safe(get, id))
			if n then x.names[Lower(n)] = id else all = false end
		end
		x.whole = all
	end
	return x
end
TK.Index = Index
--- The read-ahead: the loot list's rows a slice a frame (Core's warm-up runs it once the loot list is built).
function TK.Warm(list)
	local I = ns.Integrations
	if type(list) ~= "table" or not Token() or not (I and I.RunSliced) then return end
	if TK.index and TK.index.list == list then return end -- (asked for already)
	local x = Fresh(list)
	TK.index = x
	I.RunSliced("tokens: among the loot", #list, function(i)
		if TK.index == x and x.at ~= DONE and i >= x.at then One(x, i); x.at = i + 1 end
	end, function()
		if TK.index == x and x.at ~= DONE then x.at, x.seen = DONE, nil end
	end)
end
ns:AfterWarm("loot", TK.Warm)

--- Do these (lowercase) words name a token AtlasLoot knows (exactly, or but for a leading article)? (Chains.lua's
--- phrases: "what does libram of focus give")
function TK.Named(what)
	if type(what) ~= "string" or what == "" or not Token() then return false end
	local names = Index().names
	if names[what] then return true end
	for _, a in ipairs(ns.Pipes and ns.Pipes.ARTICLES or {}) do if names[a .. what] then return true end end
	return false
end

-- your class as the token data names it ("WARRIOR"), and a class's name in the game's words
local MyClass = ns.ClassToken
local function ClassName(c)
	local names = rawget(_G, "LOCALIZED_CLASS_NAMES_MALE")
	return type(names) == "table" and Str(names[c]) or (c:sub(1, 1) .. Lower(c:sub(2)))
end
TK.ClassName = ClassName

local function Count(c)
	if type(c) == "number" and c > 1 then return "x" .. c end
	if type(c) == "string" and c ~= "" and c ~= "1" then return "x" .. c end
end

local P = ns.Pipes
if ns.RegisterRelation and P then
	P.TokenNamed = TK.Named
	-- "libram of focus > rewards", "what does libram of focus give": what it's turned in for (your class's first, then
	-- the other classes', each said)
	ns:RegisterRelation("rewards", {
		aliases = { "turnsinto", "contains", "token" },
		desc = L["what a token or a bag turns into (AtlasLoot)"],
		available = function() return Token() ~= nil end, addon = "AtlasLoot",
		applies = function(e) return TK.Gives(P.ItemOf(e)) ~= nil end,
		run = function(rows)
			local out, seen = {}, {}
			local T, me = Token(), MyClass()
			for _, e in ipairs(rows) do
				local token = P.ItemOf(e)
				local name = Str(e.name) or tostring(token)
				local list = TK.Gives(token) or {}
				-- (AtlasLoot's own pick for your class, when it has one: first)
				local mine = {}
				local yours = me and T and T.GetClassItemsForToken and Safe(T.GetClassItemsForToken, token, me)
				for _, v in ipairs(type(yours) == "table" and yours or {}) do
					local id = type(v) == "table" and v[1] or v
					if type(id) == "number" then mine[id] = true end
				end
				local first, rest = {}, {}
				for _, it in ipairs(list) do
					if mine[it.id] or (it.class and it.class == me) then first[#first + 1] = it else rest[#rest + 1] = it end
				end
				for _, group in ipairs({ first, rest }) do
					for _, it in ipairs(group) do
						if #out >= P.MAX_OUT then break end
						if not seen[it.id] then
							local r = P.ItemRow(it.id, ns.Detail(it.class and ClassName(it.class), Count(it.count), L["From %s"]:format(name)))
							if r then seen[it.id] = true; out[#out + 1] = r end
						end
					end
				end
			end
			return out
		end,
	})
	-- "where to get <item>": the tokens it comes from ("Libram of Focus  Gives it"; Enter: where to get the token)
	ns:RegisterRelation("sources", {
		aliases = {},
		desc = L["where to get it"],
		available = function() return Token() ~= nil end, addon = "AtlasLoot",
		applies = function(e) return P.ItemOf(e) ~= nil and Token() ~= nil end,
		run = function(rows)
			local out = {}
			local x = Index()
			for _, e in ipairs(rows) do
				for k, f in ipairs(x.from[P.ItemOf(e)] or {}) do
					if k > 15 then break end
					local holds = TK.Holds(f.token)
					local r = P.ItemRow(f.token, ns.Detail(holds and L["Contains it"] or L["Gives it"], f.class and ClassName(f.class)),
						holds and L["found in"] or L["from"])
					if r then out[#out + 1] = r end
				end
			end
			return out
		end,
	})
end

----------------------------------------------------------------------
-- "what can i buy with undermine reals", "what do prize tickets buy", "what can i buy with 500 merchant's favor": what a
-- token or a currency buys (1.16.5), from AtlasLoot's pages that say what an item costs (Loot.lua's I.LootPrice), the
-- cheapest first, each row with its price: "@loot buywith:undermine_reals sort:buywith".
----------------------------------------------------------------------

local BW = {}
ns.BuyWith = BW
-- what AtlasLoot's pages are paid with, as a player says it; its Merchant's Favor is written as an item with that icon
-- (12219, its own note says), the currency being the game's. One not here goes by its item's name.
BW.ENGLISH = { [226404] = "tarnished undermine reals", [12219] = "merchants favor favour", [19182] = "darkmoon faire prize tickets",
	[22523] = "insignia insignias of the dawn", [22524] = "insignia insignias of the crusade" }
BW.CURRENCY = { [12219] = ns.Crates and ns.Crates.CURRENCY or 3402 }

local function CurrencyInfo(id)
	local C = _G.C_CurrencyInfo
	local info = BW.CURRENCY[id] and C and C.GetCurrencyInfo and Safe(C.GetCurrencyInfo, BW.CURRENCY[id])
	return type(info) == "table" and info or nil
end
--- What it's paid with, by name (the game's), or nil until the client has it.
function BW.Name(id)
	if BW.CURRENCY[id] then
		local info = CurrencyInfo(id)
		return info and Str(info.name) or "Merchant's Favor"
	end
	local name = ns.ItemName(id)
	if not name and C_Item and C_Item.RequestLoadItemDataByID then Safe(C_Item.RequestLoadItemDataByID, id) end
	return name
end
--- How many of it you have (bags and bank), or nil when the game doesn't say.
function BW.Have(id)
	if BW.CURRENCY[id] then
		local info = CurrencyInfo(id)
		return info and ns.Num(info.quantity) or nil
	end
	local f = C_Item and C_Item.GetItemCount or _G.GetItemCount
	return f and ns.Num(Safe(f, id, true)) or nil
end
--- A loot row's price as it's said, "125 Tarnished Undermine Real", or nil when it isn't bought with a token.
function BW.Said(e)
	local I = ns.Integrations
	local id, n = I.LootPrice(e)
	if not id then return nil end
	return ns.Thousands(n) .. " " .. (BW.Name(id) or L["tokens"])
end

-- (a word and it without its plural's s: "reals" is Real, "tickets" Ticket)
local function Same(a, b) return a == b or a == b .. "s" or b == a .. "s" end
-- the word that says it's the currency ("darkmoon rewards", "dawn items" are searches); the last of a name not here
local NOUNS = { reals = true, favor = true, favour = true, tickets = true, insignia = true, insignias = true }
local known = {} -- a name's words, by currency: made once
local function WordsOf(id)
	local name = BW.Name(id)
	local k = known[id]
	if not (k and k.name == name) then
		k = { name = name }
		local own = name and ns.QuestionName(name) or ""
		for w in (own .. " " .. (BW.ENGLISH[id] or "")):gmatch("%S+") do k[#k + 1] = w end
		k.last = own:match("(%S+)$")
		known[id] = k
	end
	return k
end
--- Which of AtlasLoot's currencies these words name, each word one of its name's: { [id] = true }, or nil.
function BW.Named(words)
	if #words == 0 then return nil end
	local seen, out = {}, nil
	for _, p in pairs(ns.Integrations.loot.prices) do
		local id = p[1]
		if seen[id] == nil then
			seen[id] = true
			local fits, said, k = true, false, WordsOf(id)
			for _, w in ipairs(words) do
				local any = false
				for _, n in ipairs(k) do if Same(w, n) then any = true break end end
				if not any then fits = false break end
				if NOUNS[w] or NOUNS[w .. "s"] or (k.last and Same(w, k.last)) then said = true end
			end
			if fits and said then out = out or {}; out[id] = true end
		end
	end
	return out
end

local ownPage = {} -- a page's name -> is it the currency's own ("Tarnished Undermine Reals"): asked once a page
--- A loot row's detail with what it costs in front, in every search (1.16.7, the player's screenshot of "undermine reals":
--- the page's name twice, the price only in the tooltip): "125 Tarnished Undermine Real" alone when its page is named so
--- too; else with the page: "1,500 Merchant's Favor  ·  Alchemy". Nil when it isn't bought with a token.
function BW.Detail(e)
	local id = ns.Integrations.LootPrice(e)
	if not id then return nil end
	local said, page = BW.Said(e), ns.Integrations.LootSplit(e.detail)
	if not page then return said end
	local key = id .. ":" .. page
	local own = ownPage[key]
	if own == nil then
		local w = {}
		for x in ns.QuestionName(page):gmatch("%S+") do w[#w + 1] = x end
		local named = BW.Named(w)
		own = named ~= nil and named[id] == true
		if own or BW.Name(id) then ownPage[key] = own end -- (its name not in yet: asked again)
	end
	return own and said or ns.Detail(said, page)
end

do
	local A, F, B = ns.Aggregate, ns.Filters, ns.Bar
	local ON = { "loot" }
	-- (a page of the other faction's: AtlasLoot says so in its name, "Durotar Supply and Logistics (Horde)")
	local OTHER = { A = "(Horde)", H = "(Alliance)" }
	local function Price(e) return e.kind == "loot" and select(2, ns.Integrations.LootPrice(e)) or nil end
	-- buywith:undermine_reals, buywith:reals:100 (100 of them, or fewer)
	F._.KEYS.buywith = function(v)
		local what, most = v:match("^(.-):(%d+)$")
		most = tonumber(most)
		local words = {}
		for w in ns.QuestionName((what or v):gsub("[_%-]", " ")):gmatch("%S+") do words[#words + 1] = w end
		if #words == 0 then return nil end
		local ids
		local side = OTHER[ns.OneForAll and ns.OneForAll.Side() or ""]
		return function(e)
			if e.kind ~= "loot" then return false end
			local id, n = ns.Integrations.LootPrice(e)
			if not id then return false end
			ids = ids or BW.Named(words) or {}
			if not ids[id] or (most and n > most) then return false end
			local d = side and e.detail
			return not (type(d) == "string" and d:find(side, 1, true))
		end
	end
	F.VALUES.buywith, F.APPLIES.buywith = { "undermine_reals", "merchants_favor", "prize_tickets" }, { ["*"] = ON }
	F.HELP[#F.HELP + 1] = { "buywith:undermine_reals", L["@loot, what a token or a currency buys, as AtlasLoot lists it (buywith:reals:100: for 100 or fewer); sort:buywith the cheapest first, each with its price"] }
	A.FIELDS.buywith = { label = L["What it costs"], num = Price }
	F.SORTS.buywith = "buywith"
	F.VALUES.sort[#F.VALUES.sort + 1], F.APPLIES.sort.buywith = "buywith", ON
	B.SORTS[#B.SORTS + 1] = { id = "buywith", label = L["What it costs"], field = "buywith", asc = true, note = function(e)
		local said = BW.Detail(e)
		if said then return said, true end
	end }
	B.LOW_FIRST.buywith = true -- (picked on the bar: the cheapest first, as a price is asked for)
end

local BUY_SAID = { "^what can i buy with (.+)$", "^what can i buy for (.+)$", "^what can i get with (.+)$", "^what can i get for (.+)$",
	"^what can you buy with (.+)$", "^what can i purchase with (.+)$", "^what can i spend (.+) on$", "^what do (.+) buy$",
	"^what does (.+) buy$", "^what to buy with (.+)$", "^what to spend (.+) on$", "^things to buy with (.+)$",
	"^items i can buy with (.+)$", "^gear i can buy with (.+)$", "^items bought with (.+)$", "^what is sold for (.+)$",
	"^what are (.+) for$", "^what are (.+) used for$", "^where to spend (.+)$", "^where do i spend (.+)$", "^spend (.+)$",
	"^(.+) rewards$", "^(.+) prices$", "^cheapest (.+)$", "^(.+) cheapest first$", "^(.+) cheapest$", "^(.+) by cost$", "^(.+) by price$" }

--- The question: { words = the currency's, ids, most = how many you'd spend }, or nil when the words name none.
function BW.Question(text)
	if not ns.providers.loot or not next(ns.Integrations.loot.prices) then return nil end
	local t = ns.QuestionText(text)
	if not t then return nil end
	t = t:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
	for _, pat in ipairs(BUY_SAID) do
		local what = t:match(pat)
		if what then
			local q = { words = {} }
			for w in what:gmatch("%S+") do
				if tonumber(w) and not q.most then q.most = tonumber(w)
				elseif w ~= "my" and w ~= "the" and w ~= "a" and w ~= "an" and w ~= "of" then q.words[#q.words + 1] = w end
			end
			q.ids = BW.Named(q.words)
			if q.ids then return q end
		end
	end
	return nil
end
function BW.Line(q)
	return ("@loot buywith:%s%s sort:buywith "):format(table.concat(q.words, "_"), q.most and (":%d"):format(q.most) or "")
end
--- The footer: what it's paid with and how many you have.
function BW.Footer(q)
	local id = next(q.ids or {})
	if not id or next(q.ids, id) then return nil end
	local have = BW.Have(id)
	return ns.Detail(BW.Name(id), have and L["you have %s"]:format(ns.Thousands(have)) or nil)
end
function BW.None(q)
	return { ns.NoteRow(q.most and L["Nothing AtlasLoot lists costs that little"] or L["AtlasLoot lists nothing bought with it"]) }
end
