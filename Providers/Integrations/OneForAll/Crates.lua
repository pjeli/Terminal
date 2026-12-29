local ns = select(2, ...)
local L = ns.L
local OA = ns.OneForAll

-- @crate: the Waylaid Crates the Merchant's Favor is earned with (1.10.3, the player's pick from the 2026-12-01 addon
-- survey). A crate is bought, filled with any one of its bundles of materials and handed in for its Favor. OneForAll's
-- table (its Data/FavorCrates.lua: each crate's tier, gathered or crafted, the Favor players report it gives, and its
-- bundles as Wowhead's WoW Forever tooltips show them) is read while it's installed, never copied; its planner
-- (FavorCalc.Plan: the cheapest crates for an amount of Favor, from its own auction house scan or Auctionator) answers
-- "plan for 1000 favor". The crates' and materials' names are the game's; prices are Terminal's own (TSM first, then
-- Auctionator: ns.Auctionator); what you hold is your bags and bank.
--   Enter: what fills it (its bundles: "<crate> > bundles", each material with how many you have and its price);
--   Shift+Enter: its link in the chat box. is:fillable: one of its bundles is in your bags and bank now.
--   "waylaid crates", "crates i can fill", "cheapest crate for favor", "plan for 1000 favor"   (CR.Question)

local CR = {}
OA.Crates = CR
ns.Crates = CR
local Lower, Num, Safe = ns.Lower, ns.Num, ns.Safe
local SEP = ns.DETAIL_SEP

CR.CURRENCY = 3402 -- (the client's CurrencyTypes: "Merchant's Favor")
CR.TIERS = { L["Apprentice"], L["Journeyman"], L["Expert"], L["Artisan"] }
CR.KIND = { g = L["gathered"], c = L["crafted"] }

--- Its crates, checked: { { id, tier, kind ("g" | "c"), favor, bundles = { { item, count } } } }, or nil.
function CR.Crates()
	return OA.Part("crates", "FAVOR_CRATES", L["Its Waylaid Crates (@crate) are unavailable."], function(raw)
		local out = {}
		for _, c in ipairs(raw) do
			local id = type(c) == "table" and Num(c.id)
			local bundles = {}
			for _, b in ipairs(id and type(c.bundles) == "table" and c.bundles or {}) do
				local item, n = type(b) == "table" and Num(b[1]), type(b) == "table" and Num(b[2])
				if item and n and n > 0 then bundles[#bundles + 1] = { item, n } end
			end
			if id and Num(c.favor) and #bundles > 0 then
				out[#out + 1] = { id = id, tier = Num(c.tier), kind = (c.kind == "g" or c.kind == "c") and c.kind or nil,
					favor = Num(c.favor), bundles = bundles }
			end
		end
		if #out == 0 then return nil, "OneForAll.FAVOR_CRATES: no crate in the shape expected" end
		return out
	end, true)
end

--- Its planner, when it has one: OneForAll's FavorCalc (Plan, Compare), or nil.
function CR.Calc()
	local lib = OA.Lib()
	local fc = lib and type(lib.FavorCalc) == "table" and lib.FavorCalc
	return fc and type(fc.Plan) == "function" and fc or nil
end

--- Your Merchant's Favor, as the game counts it; nil when it doesn't say.
function CR.Favor()
	local C = _G.C_CurrencyInfo
	local info = C and C.GetCurrencyInfo and Safe(C.GetCurrencyInfo, CR.CURRENCY)
	return type(info) == "table" and Num(info.quantity) or nil
end

local function Have(id)
	local f = (C_Item and C_Item.GetItemCount) or _G.GetItemCount
	return (f and Num(Safe(f, id, true))) or 0 -- (bags and bank)
end
local function Price(id)
	local AN = ns.Auctionator
	return AN and AN.Price and AN.Price(id) or nil
end

--- A crate weighed now: { held (crates in bags and bank), fill (a bundle you have all of, or nil), best (the bundle the
--- auction house fills cheapest), bestCost, cratePrice, total (crate + best bundle bought), per (copper a Favor), and
--- each bundle { item, count, have, price, cost } }.
function CR.Judge(c)
	local j = { held = Have(c.id), bundles = {}, cratePrice = Price(c.id) }
	for _, b in ipairs(c.bundles) do
		local have, price = Have(b[1]), Price(b[1])
		local x = { item = b[1], count = b[2], have = have, price = price, cost = price and price * b[2] or nil }
		j.bundles[#j.bundles + 1] = x
		if have >= b[2] and not j.fill then j.fill = x end
		if x.cost and (not j.bestCost or x.cost < j.bestCost) then j.best, j.bestCost = x, x.cost end
	end
	if j.bestCost and j.cratePrice then
		j.total = j.cratePrice + j.bestCost
		j.per = c.favor > 0 and j.total / c.favor or nil
	end
	return j
end

local nameWait = ns.NameWait("crate")
local function NameOf(id) return nameWait.Name(id) end

local function LinkOf(e) return (ns.ItemLink and ns.ItemLink(e.itemID)) or e.name end
local CHATBOX, ToChat = ns.ChatBoxPair(LinkOf)

--- What fills it: "what fills <crate>" in Simple mode, the chain "<crate> > bundles" in Advanced (P.Phrase).
local function Bundles(e)
	local P = ns.Pipes
	OA.Walk(P and P.Phrase and P.Phrase(tostring(e.name), "bundles") or (tostring(e.name) .. " > bundles"), e)
end

local function Tooltip(e, t)
	local c, j = e.crate, CR.Judge(e.crate)
	t:AddLine(" ")
	t:AddLine(L["+%d Merchant's Favor"]:format(c.favor), 1, 0.82, 0)
	local tier = CR.TIERS[c.tier or 0]
	local kind = CR.KIND[c.kind or ""]
	if tier or kind then t:AddLine(ns.Join(", ", tier, kind), 0.8, 0.8, 0.8) end
	t:AddLine(L["Filled with any one of:"], 1, 1, 1)
	for _, b in ipairs(j.bundles) do
		local name = NameOf(b.item) or L["item %s"]:format(b.item)
		local line = L["%d x %s"]:format(b.count, name)
		local more = {}
		more[#more + 1] = L["you have %d"]:format(b.have)
		if b.cost then more[#more + 1] = ns.Money(b.cost) end
		local ok = b.have >= b.count
		t:AddDoubleLine("  " .. line, table.concat(more, SEP), ok and 0.4 or 0.9, ok and 1 or 0.9, ok and 0.4 or 0.9, 0.7, 0.7, 0.7)
	end
	if j.cratePrice then t:AddLine(L["The crate itself: %s"]:format(ns.Money(j.cratePrice)), 0.8, 0.8, 0.8) end
	if j.per then t:AddLine(L["%s a Favor, bought on the auction house"]:format(ns.Money(math.floor(j.per + 0.5))), 0.8, 0.8, 0.8) end
	if j.held > 0 then -- (as @lockbox's tooltip says them)
		local f = (C_Item and C_Item.GetItemCount) or _G.GetItemCount
		local bags = (f and Num(Safe(f, c.id))) or 0
		local have = {}
		if bags > 0 then have[#have + 1] = L["%d in your bags"]:format(bags) end
		if j.held > bags then have[#have + 1] = L["%d in your bank"]:format(j.held - bags) end
		t:AddLine(table.concat(have, ", "), 0.4, 1, 0.4)
	end
	t:AddLine(L["Crates from OneForAll"], 0.5, 0.5, 0.5)
end

--- The row's detail: its Favor, tier and kind, then what you can do with it now.
local function Detail(c, j)
	local d = { L["+%d Favor"]:format(c.favor) }
	local tier, kind = CR.TIERS[c.tier or 0], CR.KIND[c.kind or ""]
	if tier or kind then d[#d + 1] = ns.Join(", ", tier, kind) end
	if j.fill then d[#d + 1] = L["you can fill it"] end
	if j.held > 0 then d[#d + 1] = "x" .. j.held end
	if j.per then d[#d + 1] = L["%s a Favor"]:format(ns.Money(math.floor(j.per + 0.5))) end
	return table.concat(d, SEP)
end

--- @crate's rows: a crate each, in OneForAll's order (gathered then crafted, by tier).
function CR.Rows()
	local out = {}
	local getIcon = C_Item and C_Item.GetItemIconByID
	for i, c in ipairs(CR.Crates() or {}) do
		local name = nameWait.Known(c.id)
		if name then
			local j = CR.Judge(c)
			out[#out + 1] = {
				key = c.id, kind = "crate", name = name, _lname = Lower(name), itemID = c.id, link = "item:" .. c.id,
				icon = (getIcon and Safe(getIcon, c.id)) or "Interface\\Icons\\INV_Crate_01", order = i, crate = c,
				favor = c.favor, fillable = j.fill ~= nil, held = j.held, per = j.per,
				detail = Detail(c, j),
				text = Lower(table.concat({ "waylaid crate merchants favor", L["crate"], CR.TIERS[c.tier or 0] or "", CR.KIND[c.kind or ""] or "" }, " ")),
				tipMore = Tooltip, activate = Bundles, staysOpen = true,
				secondary = ToChat, secondarySecure = CHATBOX, secondaryIsOpen = ns.Never,
			}
		end
	end
	return out
end

--- A crate's bundles as item rows (the chain "> bundles"): each material, how many it takes, how many you have, its price.
function CR.BundleRows(e)
	local out = {}
	local P = ns.Pipes
	local j = CR.Judge(e.crate)
	for i, b in ipairs(j.bundles) do
		local d = { L["%d for one crate"]:format(b.count), L["you have %d"]:format(b.have) }
		if b.cost then d[#d + 1] = ns.Money(b.cost) end
		if b == j.fill then d[#d + 1] = L["enough"] elseif b == j.best then d[#d + 1] = L["cheapest"] end
		local r = P and P.ItemRow and P.ItemRow(b.item, table.concat(d, SEP), L["Bundles"])
		if r then
			r._score = 1e6 - i
			out[#out + 1] = r
		end
	end
	return out
end

OA.AddSetup(function()
	if not CR.Crates() or ns.providers.crate then return end
	ns:RegisterProvider("crate", {
		label = L["Waylaid Crate"], color = "fff8c088",
		aliases = { "crate", "crates", "waylaid" }, -- (not "favor": "favor recipes" is World.lua's question)
		namesOnly = true, -- (a search that doesn't name it: by the crates' names only, Scan.NameMode)
		lazy = true, refreshOnOpen = 60, -- (auction prices come in with no event: made again when older than a minute)
		-- (materials gathered, bought, banked; a crate handed in)
		events = { "BAG_UPDATE_DELAYED", "BANKFRAME_CLOSED", "CURRENCY_DISPLAY_UPDATE" }, guard = 1,
		busy = nameWait.Busy,
		collect = CR.Rows,
	})
	ns:RegisterRelation("bundles", {
		aliases = { "bundle", "fills", "fill" },
		desc = L["what fills a Waylaid Crate: any one of its bundles, with how many you have (OneForAll)"],
		available = function() return ns.providers.crate ~= nil end, addon = "OneForAllCrates",
		seedKinds = { "crate" },
		applies = function(e) return e.kind == "crate" and e.crate ~= nil end,
		run = function(rows)
			local out = {}
			for _, e in ipairs(rows) do
				for _, r in ipairs(CR.BundleRows(e)) do out[#out + 1] = r end
			end
			return out
		end,
	})
	local P = ns.Pipes
	if P and not P.SIMPLE.bundles then
		P.LABELS.bundles = "bundles"
		-- (Simple mode's words for it, as Attunements.lua's "steps for": said and read)
		P.SIMPLE.bundles = "what fills %s"
		P.SIMPLE_LABEL.bundles = L["What fills %s"]
		P.SIMPLE_NONE.bundles = L["No Waylaid Crate is named %s"]
		for _, ph in ipairs({ { "^what fills (.+)$", "bundles" }, { "^bundles for (.+)$", "bundles" }, { "^(.+) bundles$", "bundles" } }) do
			table.insert(P.PHRASES, 1, ph)
			local f = ph[1]:match("^%^(%a[%a']*)")
			if f then P.FIRST[f] = true end
			local l = ph[1]:match("(%a+)%$$")
			if l then P.LAST[l] = true end
		end
	end
end)
OA.AddStatus(function()
	local c = CR.Crates()
	return c and L["%d Waylaid Crates (@crate)"]:format(#c) or nil
end)

----------------------------------------------------------------------
-- "waylaid crates", "crates i can fill", "cheapest crate for favor", "plan for 1000 favor"
----------------------------------------------------------------------

local CRATE = { crate = true, crates = true, waylaid = true }
local FAVOR = { favor = true, favour = true }
local CUE = { fill = "fill", filled = "fill", fillable = "fill", can = "fill", cheapest = "cheap", cheap = "cheap",
	best = "cheap", cheaper = "cheap", efficient = "cheap", plan = "plan", way = "plan", get = "plan", earn = "plan",
	reach = "plan", need = "plan", farm = "plan" }
local ASK = { i = true, im = true, ["do"] = true, the = true, a = true, an = true, to = true, where = true, are = true,
	is = true, what = true, which = true, show = true, list = true, me = true, of = true, ["for"] = true, ["in"] = true,
	at = true, all = true, my = true, merchants = true, merchant = true, how = true, with = true, now = true, any = true,
	some = true, more = true, gold = true, per = true, most = true, buy = true, hand = true }

--- The question: { fill, cheap, plan (an amount of Favor), words (a crate's name) }, or nil.
function CR.Question(text)
	if not ns.providers.crate then return nil end
	local t = ns.QuestionText(text)
	if not t then return nil end
	local crate, favor, q = false, false, { words = {} }
	for w in t:gmatch("%S+") do
		local n = tonumber(w)
		if CRATE[w] then crate = true
		elseif FAVOR[w] then favor = true
		elseif n and n > 0 and n <= 6000 and math.floor(n) == n then q.amount = n
		elseif CUE[w] then q[CUE[w]] = true
		elseif not ASK[w] then q.words[#q.words + 1] = w end
	end
	-- (about the crates, or the Favor with a crate's cue: "cheapest favor", "plan for 1000 favor"; "favor recipes" is
	-- OneForAll's world's)
	if not (crate or (favor and (q.cheap or q.plan or q.amount))) then return nil end
	if q.amount then q.plan = true end
	if q.plan and not q.amount then q.plan = nil end -- (a plan needs an amount: "how do i get crates" is the list)
	if q.plan and not CR.Calc() then q.plan = nil; q.cheap = true end -- (no planner: the cheapest crates instead)
	if #q.words > 0 then
		local any = false
		for _, e in ipairs(ns:GetEntries(ns.providers.crate)) do
			if OA.Has(e, q.words) then any = true break end
		end
		if not any then return nil end
	end
	return q
end

--- A search question's line: the crates, or the ones you can fill. (The cheapest and the plan are the answer's own.)
function CR.Line(q)
	q = q or {}
	if q.cheap or q.plan then return nil end
	local parts = { "@crate" }
	if q.fill then parts[#parts + 1] = "is:fillable" end
	for _, w in ipairs(q.words or {}) do parts[#parts + 1] = w end
	parts[#parts + 1] = "sort:list"
	return table.concat(parts, " ") .. " "
end

local function FavorSaid()
	local f = CR.Favor()
	return f and L["you have %s Merchant's Favor"]:format(ns.Thousands and ns.Thousands(f) or tostring(f)) or nil
end

function CR.Footer(q, rows)
	local fill = 0
	for _, e in ipairs(rows or {}) do if rawget(e, "fillable") then fill = fill + 1 end end
	return ns.Join(SEP, L["Waylaid Crates"], L["%d you can fill now"]:format(fill), FavorSaid())
end

function CR.None(q)
	if q and q.fill then return { ns.NoteRow(L["None you can fill from your bags and bank yet"]) } end
	return { ns.NoteRow(L["OneForAll has no crate like that"]) }
end

--- The cheapest crates for Favor (gold a Favor, the crate and its cheapest bundle bought), and a plan for an amount
--- (OneForAll's planner): an answer of its own.
function CR.Answer(q)
	q = q or {}
	local all = ns:GetEntries(ns.providers.crate)
	if q.plan and q.amount then return CR.PlanRows(q.amount) end
	local rows, unpriced = {}, {}
	for _, e in ipairs(all) do
		if OA.Has(e, q.words) then
			if rawget(e, "per") then rows[#rows + 1] = e else unpriced[#unpriced + 1] = e end
		end
	end
	table.sort(rows, function(a, b) return a.per < b.per end)
	local title = ns.Join(SEP, L["Waylaid Crates by gold a Favor"], FavorSaid())
	if #rows == 0 then
		local AN = ns.Auctionator
		return { ns.NoteRow(AN and AN.On and AN.On() and AN.NoPrices() or L["Prices need TSM or Auctionator"]) }, title
	end
	for _, e in ipairs(unpriced) do rows[#rows + 1] = e end
	ns.ScoreInOrder(rows) -- (in this order, whatever an earlier search left on them: World.lua, Books.lua)
	local AN = ns.Auctionator
	return rows, title .. ((AN and AN.Said) and (SEP .. L["prices: %s"]:format(AN.Said())) or "")
end

--- OneForAll's plan for `want` Favor, as rows: each crate and the bundle to fill it with, then what to buy.
local lastPlan = {} -- (the plan for an amount kept 30 s: the answer is read again on a redo, a retry; review 1.10.6)
function CR.PlanRows(want)
	local now = GetTime and GetTime() or 0
	if lastPlan.want == want and lastPlan.at and now - lastPlan.at < 30 then return lastPlan.rows, lastPlan.note end
	local rows, note = CR.MakePlan(want)
	lastPlan = { want = want, at = now, rows = rows, note = note }
	return rows, note
end
function CR.ForgetPlan() lastPlan = {} end -- (tests)
function CR.MakePlan(want)
	local fc = CR.Calc()
	local ok, plan = false, nil
	-- (the first crate ever handed in brings the Shipping Label's 50 more, as OneForAll's own calculator counts it)
	local label = fc and type(fc.LabelOpen) == "function" and Safe(fc.LabelOpen) or nil
	if fc then ok, plan = pcall(fc.Plan, want, { label = label or nil }) end
	local title = L["Plan for %d Merchant's Favor"]:format(want)
	if not (ok and type(plan) == "table" and type(plan.crates) == "table") then
		return { ns.NoteRow(L["OneForAll's planner didn't answer"]) }, title
	end
	if #plan.crates == 0 then
		return { ns.NoteRow(L["OneForAll's planner found no prices: scan the auction house with OneForAll or Auctionator"]) }, title
	end
	local rows = {}
	local P = ns.Pipes
	-- (each crate's row is its @crate row seen with the plan's words: Enter, the tooltip and the link its own)
	local entry = {}
	for _, e in ipairs(ns.providers.crate and ns:GetEntries(ns.providers.crate) or {}) do entry[rawget(e, "itemID") or 0] = e end
	for _, x in ipairs(plan.crates) do
		local c, b = type(x.crate) == "table" and x.crate, type(x.bundle) == "table" and x.bundle
		local n = Num(x.n) or 0
		if c and b and n > 0 then
			local crate = NameOf(Num(c.id)) or L["item %s"]:format(tostring(c.id))
			local mat = NameOf(Num(b[1])) or L["item %s"]:format(tostring(b[1]))
			local d = { L["%d x %s each"]:format(Num(b[2]) or 0, mat) }
			if (Num(x.own) or 0) > 0 then d[#d + 1] = L["%d of them yours"]:format(x.own) end
			d[#d + 1] = ns.Money((Num(x.cost) or 0) + (Num(x.mats) or 0))
			local name, detail = L["%d x %s"]:format(n, crate), table.concat(d, SEP)
			local own = entry[Num(c.id) or 0]
			local r = own and setmetatable({ name = name, _lname = Lower(name), detail = detail }, { __index = own })
				or ns.NoteRow(name, detail)
			if not own then r.icon = C_Item and C_Item.GetItemIconByID and Safe(C_Item.GetItemIconByID, Num(c.id)) or nil end
			rows[#rows + 1] = r
		end
	end
	local buy = {}
	for id, b in pairs(type(plan.buy) == "table" and plan.buy or {}) do
		if Num(id) and type(b) == "table" and Num(b.n) then buy[#buy + 1] = { id = Num(id), n = Num(b.n), cost = Num(b.cost) } end
	end
	table.sort(buy, function(a, b) return (a.cost or 0) > (b.cost or 0) end)
	for _, b in ipairs(buy) do
		local r = P and P.ItemRow and P.ItemRow(b.id, ns.Join(SEP, L["buy %d"]:format(b.n), b.cost and ns.Money(b.cost) or nil), L["Shopping"])
		if r then rows[#rows + 1] = r end
	end
	local got = Num(plan.favor) or 0
	local note = ns.Join(SEP, title, L["%d Favor for %s"]:format(got, ns.Money(Num(plan.cost) or 0)),
		plan.short and L["the auction house ran out before"] or nil, plan.label and L["with the Shipping Label's 50"] or nil,
		L["OneForAll's planner and its prices"]) -- (not Terminal's: "cheapest crate" says whose it used)
	ns.ScoreInOrder(rows)
	return rows, note
end

function CR.ToAdvanced(q)
	q = q or {}
	if q.plan or q.cheap then return nil end
	return CR.Line(q)
end
