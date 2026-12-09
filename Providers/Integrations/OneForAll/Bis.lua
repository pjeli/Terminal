local ns = select(2, ...)
local L = ns.L
local OA = ns.OneForAll

-- @bis: the best-in-slot lists OneForAll ships (1.12.6, the player: "check against AtlasLoot and OFA and see if you can
-- find their BiS lists"; AtlasLoot's BiS add-on, AtlasBIStooltips, holds no items). Read through OneForAll's public
-- API only (OneForAll_API: GetBisSpecs, GetBisList; 6.10+), never copied: its answer is a fresh table each call, its
-- lists are wowtbc.gg's pre-raid lists for WoW Forever, the first item of a slot its pick, the rest alternatives in the
-- site's order. @bis lists your class's specs, a row per item: its spec, slot, rank, where it comes from (@loot's
-- detail: AtlasLoot's boss or OneForAll's planner), and whether you have it (is:done / is:todo). Enter links it in chat.
-- Your spec: the tree picked in .weights (bear: Feral Tank, feral: Feral DPS), else your talents'; is:bis on any item
-- list keeps those on your spec's list (your class's when it isn't known).
--   "my bis", "bis for my spec", "bis i'm missing", "bis trinkets", "bis for fury warrior"   (B.Question)

local B = {}
OA.Bis = B
ns.Bis = B
local Lower, Num, Str = ns.Lower, ns.Num, ns.Str
local SEP = ns.DETAIL_SEP

B.CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }

-- its slots (API.md), in the character window's order; the two rings and the two trinkets are one slot each here: both
-- picks first, then the alternatives once
B.SLOTS = { "head", "neck", "shoulder", "back", "chest", "wrist", "hands", "waist", "legs", "feet", "finger", "trinket",
	"weapon", "offhand", "ranged" }
local PAIRS = { finger = { "finger1", "finger2" }, trinket = { "trinket1", "trinket2" } }
B.SLOT_SAY = { head = L["Head"], neck = L["Neck"], shoulder = L["Shoulder"], back = L["Back"], chest = L["Chest"],
	wrist = L["Wrist"], hands = L["Hands"], waist = L["Waist"], legs = L["Legs"], feet = L["Feet"], finger = L["Ring"],
	trinket = L["Trinket"], weapon = L["Weapon"], offhand = L["Off hand"], ranged = L["Ranged"] }
-- the words a slot may be said as ("bis trinkets", "best in slot boots")
B.SLOT_WORDS = {
	head = "head helm helmet hat", neck = "neck necklace amulet", shoulder = "shoulder shoulders", back = "back cloak cape",
	chest = "chest robe", wrist = "wrist wrists bracer bracers", hands = "hands hand gloves", waist = "waist belt",
	legs = "legs leggings pants", feet = "feet boots", finger = "ring rings finger fingers", trinket = "trinket trinkets",
	weapon = "weapon weapons mainhand", offhand = "offhand shield", ranged = "ranged wand bow gun crossbow relic idol libram totem",
}
local SLOT_OF = {}
for slot, words in pairs(B.SLOT_WORDS) do for w in words:gmatch("%S+") do SLOT_OF[w] = slot end end

----------------------------------------------------------------------
-- OneForAll's answers, checked
----------------------------------------------------------------------

--- Are its lists there (its API's two calls)?
function B.Available()
	return OA.ApiFn("GetBisSpecs") ~= nil and OA.ApiFn("GetBisList") ~= nil
end

--- A class's spec names (its order: sorted), or nil.
function B.Specs(class)
	local f = OA.ApiFn("GetBisSpecs")
	local t = f and type(class) == "string" and OA.Call(f, class)
	if type(t) ~= "table" then return nil end
	local out = {}
	for _, s in ipairs(t) do if Str(s) then out[#out + 1] = s end end
	return #out > 0 and out or nil
end

--- A spec's list as Terminal's slots: { slot = { { id, rank } ... } } (both picks of a pair rank 1), or nil.
function B.List(class, spec)
	local f = OA.ApiFn("GetBisList")
	local raw = f and OA.Call(f, class, spec)
	if type(raw) ~= "table" then return nil end
	local function Ids(slot)
		local out = {}
		for _, id in ipairs(type(raw[slot]) == "table" and raw[slot] or {}) do
			id = Num(id)
			if id and id > 0 then out[#out + 1] = id end
		end
		return out
	end
	local out, any = {}, false
	for _, slot in ipairs(B.SLOTS) do
		local list, seen = {}, {}
		local function Add(id, rank)
			if not seen[id] then seen[id] = true; list[#list + 1] = { id, rank } end
		end
		local pair = PAIRS[slot]
		if pair then
			local a, b = Ids(pair[1]), Ids(pair[2])
			if a[1] then Add(a[1], 1) end
			if b[1] then Add(b[1], 1) end
			for i = 2, math.max(#a, #b) do
				if a[i] then Add(a[i], i) end
				if b[i] then Add(b[i], i) end
			end
		else
			for i, id in ipairs(Ids(slot)) do Add(id, i) end
		end
		if #list > 0 then out[slot], any = list, true end
	end
	return any and out or nil
end

----------------------------------------------------------------------
-- your spec
----------------------------------------------------------------------

-- a talent tree's id (Search/Filters/Upgrades.lua's roles) -> its spec's name in OneForAll's lists, where the two differ
local TREE_SPEC = { feral = "Feral DPS", bear = "Feral Tank", beastmastery = "Beast Mastery" }
local function Squash(s) return (Lower(tostring(s or "")):gsub("[%s_%-']", "")) end

--- The spec of a class's lists a talent tree (its id) is, or nil.
function B.SpecOfTree(tree, specs)
	if not tree then return nil end
	local want = TREE_SPEC[tree]
	for _, s in ipairs(specs or {}) do
		if s == want or Squash(s) == tree then return s end
	end
	return nil
end

--- Your spec in the lists: its name, how it's known ("picked": .weights, "talents"), your class; nil (and your class)
--- when neither says.
function B.MySpec()
	local class = ns.ClassToken()
	local specs = class and B.Specs(class)
	if not specs then return nil, nil, class end
	local F = ns.Filters
	local roles = F and F.MyRoles and F.MyRoles()
	local s = roles and B.SpecOfTree(roles[1], specs)
	if s then return s, "picked", class end
	s = F and F.TalentTree and B.SpecOfTree(F.TalentTree(class), specs)
	if s then return s, "talents", class end
	return nil, nil, class
end

-- the items on your spec's list (your class's, the spec not known): id -> best rank; kept per class and spec
local mine = { key = nil, ids = nil }
function B.MyIds()
	local spec, _, class = B.MySpec()
	if not class then return nil end
	local key = class .. ":" .. tostring(spec)
	if mine.key == key then return mine.ids end
	local ids = {}
	for _, s in ipairs(spec and { spec } or B.Specs(class) or {}) do
		for _, list in pairs(B.List(class, s) or {}) do
			for _, x in ipairs(list) do
				if not ids[x[1]] or x[2] < ids[x[1]] then ids[x[1]] = x[2] end
			end
		end
	end
	mine.key, mine.ids = key, ids
	return ids
end
function B.Forget() mine.key, mine.ids = nil, nil end

--- is:bis's test, made once a search (your spec read once): an item on your spec's list (your class's when the spec
--- isn't known); @bis's rows: your spec's.
function B.Filter()
	if not B.Available() then return function() return false end end
	local spec, _, class = B.MySpec()
	local ids = B.MyIds() or {}
	return function(e)
		if e.kind == "bis" then return e.bisClass == class and (spec == nil or e.bisSpec == spec) end
		local id = rawget(e, "itemID")
		if id == nil and not rawget(e, "_compact") then id = e.itemID end
		id = Num(id)
		return id ~= nil and ids[id] ~= nil
	end
end

--- spec:<name>: @bis's rows of that spec (its start will do: spec:feral is both Feral lists; _ for a space).
function B.SpecFilter(v)
	local want = Squash((v or ""):gsub("_", " "))
	if want == "" then return nil end
	return function(e)
		local s = rawget(e, "bisSpec")
		return type(s) == "string" and Squash(s):sub(1, #want) == want
	end
end

--- slot: on @bis's rows: the list's own slot by any of its words (slot:trinket, slot:ring, slot:offhand); nil for any
--- other row (slot: judges it by the item).
function B.SlotFits(e, v)
	local s = rawget(e, "bisSlot")
	if not s then return nil end
	local want = SLOT_OF[Lower(v or ""):gsub("[%s_%-]", "")] or SLOT_OF[Lower(v or "")]
	return want == s
end

----------------------------------------------------------------------
-- the rows
----------------------------------------------------------------------

local function ClassName(file)
	local t = rawget(_G, "LOCALIZED_CLASS_NAMES_MALE")
	return type(t) == "table" and Str(t[file]) or (file:sub(1, 1) .. Lower(file:sub(2)))
end
B.ClassName = ClassName

--- A rank as a row says it: "BiS", "alternative 2" (the second choice after it).
function B.RankSay(rank) return rank == 1 and L["BiS"] or L["alternative %d"]:format(rank - 1) end

-- (@loot's detail without a drop chance: Loot.lua's)
local function LootDetail(d)
	local I = ns.Integrations
	if type(d) ~= "string" or d == "" then return nil end
	return I and I.LootDetail and I.LootDetail(d) or d
end

-- where an item comes from: @loot's detail (AtlasLoot's "<boss>  <instance>", OneForAll's planner's), made once a list
local function WhereIndex()
	local out = {}
	local p = ns.providers.loot
	for _, r in ipairs(p and ns:GetEntries(p) or {}) do
		local id = rawget(r, "itemID")
		if id == nil and not rawget(r, "_compact") then id = r.itemID end
		if type(id) == "number" and out[id] == nil then
			local d = rawget(r, "detail")
			if d == nil and not rawget(r, "_compact") then d = r.detail end
			d = LootDetail(d)
			if d then out[id] = d end
		end
	end
	return out
end

local function LinkText(e)
	return (ns.Share and ns.Share.Text(e)) or select(2, ns.Safe(C_Item and C_Item.GetItemInfo, e.itemID)) or e.name
end
local function LinkIt(e) ns.LinkInChat(LinkText(e)) end
local LINK_CHATBOX = ns.ChatBoxSpec(LinkText)

local function Tooltip(e, t)
	if not pcall(t.SetHyperlink, t, "item:" .. e.itemID) then t:SetText(e.name, 1, 1, 1) end
	t:AddLine(" ")
	t:AddLine(L["%s %s: %s, %s"]:format(e.bisSpec, ClassName(e.bisClass), B.SLOT_SAY[e.bisSlot] or e.bisSlot, B.RankSay(e.bisRank)), 1, 0.82, 0)
	if e.where then t:AddLine(e.where, 0.8, 0.8, 0.8, true) end
	if e.have then t:AddLine(e.have == "equipped" and L["You're wearing it"] or L["You have it"], 0.4, 1, 0.4) end
	t:AddLine(L["Pre-raid BiS lists from OneForAll (wowtbc.gg)"], 0.5, 0.5, 0.5)
end

local wait
local function Owned(id)
	local A = OA.Armory
	return A and A.Owned and A.Owned(id) or nil
end

--- A class's rows (every spec): each spec's BiS picks first, then its first alternatives, its second... (1.12.8, the
--- player: "sort them in order by their alternatives rankings, bis > alt1 > alt2"), the slots in order within each.
function B.Rows(class)
	local out = {}
	if not class then return out end
	wait = wait or ns.NameWait("bis")
	local where = WhereIndex()
	local C = rawget(_G, "C_Item")
	local cname = ClassName(class)
	for si, spec in ipairs(B.Specs(class) or {}) do
		local list = B.List(class, spec) or {}
		for oi, slot in ipairs(B.SLOTS) do
			for k, x in ipairs(list[slot] or {}) do
				local id, rank = x[1], x[2]
				local name = wait.Name(id) or L["item %s"]:format(id)
				local have = Owned(id)
				local from = where[id]
				local say = B.SLOT_SAY[slot]
				out[#out + 1] = {
					key = class .. ":" .. spec .. ":" .. slot .. ":" .. id, kind = "bis", name = name, _lname = Lower(name),
					itemID = id, icon = C and C.GetItemIconByID and ns.Safe(C.GetItemIconByID, id) or nil, quality = ns.ItemQuality(id),
					bisClass = class, bisSpec = spec, bisSlot = slot, bisRank = rank, where = from, have = have, isDone = have ~= nil,
					classFiles = { [class] = true }, order = si * 1000000 + rank * 10000 + oi * 100 + k, tooltip = Tooltip, generic = false,
					secure = LINK_CHATBOX, isOpen = ns.ChatBoxNeverOpen, activate = LinkIt,
					detail = ns.Detail(spec, say, B.RankSay(rank), from, have and (have == "equipped" and L["worn"] or L["yours"])),
					text = Lower(table.concat({ L["best in slot"], "bis best in slot", spec, cname, class, say, B.SLOT_WORDS[slot],
						rank == 1 and (L["BiS"] .. " pick") or L["alternative"], from or "" }, " ")),
				}
			end
		end
	end
	table.sort(out, function(a, b) return a.order < b.order end)
	return out
end

local function Collect() return B.Rows(ns.ClassToken()) end

OA.AddSetup(function()
	if ns.providers.bis or not B.Available() or not B.Specs(ns.ClassToken() or "WARRIOR") then return end
	B.Forget()
	ns:RegisterProvider("bis", {
		label = L["BiS"], color = "ffff8000",
		aliases = { "bis", "bestinslot", "prebis", "preraidbis" },
		explicit = true, -- (only asked for: a search for an item's name finds the item, not its place on six lists)
		lazy = true, collect = Collect, follows = "loot",
		events = { "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "BANKFRAME_CLOSED" },
	})
end)
OA.AddStatus(function()
	if not ns.providers.bis then return nil end
	local n = 0
	for _, c in ipairs(B.CLASSES) do n = n + #(B.Specs(c) or {}) end
	return L["pre-raid BiS lists of %d specs (@bis)"]:format(n)
end)

----------------------------------------------------------------------
-- "my bis", "bis for my spec", "bis i'm missing", "bis trinkets", "bis for fury warrior", "feral tank bis"
----------------------------------------------------------------------

local CUE = { bis = true, prebis = true, bestinslot = true }
local MISSING = { missing = true, need = true, needed = true, lack = true, dont = true, havent = true, without = true }
local ASK = { i = true, im = true, ["do"] = true, the = true, a = true, an = true, to = true, what = true, which = true,
	show = true, list = true, me = true, of = true, ["for"] = true, ["in"] = true, is = true, are = true, my = true,
	mine = true, spec = true, specs = true, gear = true, items = true, item = true, still = true, yet = true, have = true,
	got = true, own = true, preraid = true, pre = true, raid = true, lists = true, whats = true, get = true, where = true,
	all = true, slot = true, slots = true, class = true, as = true }
-- (a class said: its token; plurals too)
local CLASS_OF = {}
for _, c in ipairs(B.CLASSES) do
	local w = Lower(c)
	CLASS_OF[w], CLASS_OF[w .. "s"] = c, c
	local said = Squash(ClassName(c))
	if said ~= "" then CLASS_OF[said] = c end
end
CLASS_OF.warlocks, CLASS_OF.lock, CLASS_OF.pally, CLASS_OF.pala, CLASS_OF.sham = "WARLOCK", "WARLOCK", "PALADIN", "PALADIN", "SHAMAN"

-- a spec named in the words from position i: its name and how many words it took, for the class (or any class, nil)
local function SpecAt(words, i, class)
	local best, bestN, bestClass
	for _, c in ipairs(class and { class } or B.CLASSES) do
		for _, s in ipairs(B.Specs(c) or {}) do
			local sw = {}
			for x in Lower(s):gmatch("%S+") do sw[#sw + 1] = x end
			local n = 0
			while sw[n + 1] and words[i + n] == sw[n + 1] do n = n + 1 end
			-- (its whole name; or its first word, the rest of it unsaid: "feral" is Feral DPS, the first of the two)
			if n > 0 and (n == #sw or not words[i + n] or not sw[n + 1]) and (not best or n > bestN) then best, bestN, bestClass = s, n, c end
		end
		if best then break end
	end
	if best then return best, bestN, bestClass end
	-- (a tree's short word: "prot", "resto", "bm", "cat", "bear", "boomkin")
	local F = ns.Filters
	local tree = F and F.ROLE_WORDS and F.ROLE_WORDS[words[i] or ""]
	if tree then
		for _, c in ipairs(class and { class } or B.CLASSES) do
			local s = B.SpecOfTree(tree, B.Specs(c))
			if s then return s, 1, c end
		end
	end
	return nil
end

--- The question: { class (nil: yours), spec (nil: yours, or every spec of another class), slot, missing }, or nil.
function B.Question(text)
	if not ns.providers.bis then return nil end
	local t = ns.QuestionText(text)
	if not t then return nil end
	local words = {}
	for w in t:gsub("[%p]", " "):gmatch("%S+") do words[#words + 1] = w end
	local about = false
	local skip = {}
	for i, w in ipairs(words) do
		if CUE[w] then about, skip[i] = true, true end
		-- ("best in slot", "pre bis")
		if w == "best" and words[i + 1] == "in" and words[i + 2] == "slot" then about, skip[i], skip[i + 1], skip[i + 2] = true, true, true, true end
	end
	if not about then return nil end
	local q = { }
	local mineClass = ns.ClassToken()
	-- a class first ("fire mage", "bis for mages"): the spec is looked for among its own
	for i, w in ipairs(words) do
		if not skip[i] and CLASS_OF[w] then q.class, skip[i] = CLASS_OF[w], true end
	end
	local i = 1
	while i <= #words do
		local w = words[i]
		if skip[i] then i = i + 1
		else
			local s, n, c = SpecAt(words, i, q.class or nil)
			-- (your class's spec of that name before another's: "holy" is a paladin's holy for a paladin)
			if s and not q.class and mineClass and c ~= mineClass then
				local s2, n2 = SpecAt(words, i, mineClass)
				if s2 and n2 >= n then s, n, c = s2, n2, mineClass end
			end
			if s and not q.spec then
				q.spec, q.class = s, q.class or c
				i = i + n
			elseif SLOT_OF[w] then q.slot = SLOT_OF[w]; i = i + 1
			elseif MISSING[w] then q.missing = true; i = i + 1
			elseif w == "not" and (words[i + 1] == "have" or words[i + 1] == "got") then q.missing = true; i = i + 2
			elseif ASK[w] then i = i + 1
			else return nil end
		end
	end
	if q.class == mineClass then q.class = nil end
	if q.class and not B.Specs(q.class) then return nil end
	return q
end

-- a spec as the spec: filter takes it (_ for a space)
local function SpecValue(spec) return (Lower(spec):gsub("%s+", "_")) end

--- The question as Advanced syntax (its answer and its Alt+`): @bis with your spec's (is:bis) or the one named, the slot,
--- the ones you don't have; another class's lists are its own answer (B.Answer).
function B.Line(q)
	q = q or {}
	if q.class then return nil end
	local parts = { "@bis" }
	parts[#parts + 1] = q.spec and ("spec:" .. SpecValue(q.spec)) or "is:bis"
	if q.slot then parts[#parts + 1] = "slot:" .. q.slot end
	if q.missing then parts[#parts + 1] = "is:todo" end
	parts[#parts + 1] = "sort:list"
	return table.concat(parts, " ") .. " "
end

--- Another class's lists (not in @bis, your class's): its rows, filtered as asked.
function B.Answer(q)
	q = q or {}
	if not q.class then return nil end
	local rows = {}
	for _, e in ipairs(B.Rows(q.class)) do
		if (not q.spec or e.bisSpec == q.spec) and (not q.slot or e.bisSlot == q.slot) and (not q.missing or not e.have) then
			rows[#rows + 1] = e
		end
	end
	local p = ns.providers.bis
	local label = p and ns:KindLabel(p) or nil
	for _, e in ipairs(rows) do e.kindLabel, e.freqKey = label, ns:FreqKey("bis", e.key) end
	ns.ScoreInOrder(rows)
	local title = L["Pre-raid BiS"] .. SEP .. (q.spec and (q.spec .. " " .. ClassName(q.class)) or ClassName(q.class))
	if #rows == 0 then return { ns.NoteRow(L["Nothing on that list"]) }, title end
	return rows, title
end
function B.ToAdvanced(q)
	q = q or {}
	if not q.class then return B.Line(q) end
	-- (another class: its rows aren't @bis's; the same words, said as a question)
	local parts = { "bis for" }
	if q.spec then parts[#parts + 1] = Lower(q.spec) end
	parts[#parts + 1] = Lower(q.class)
	if q.slot then parts[#parts + 1] = q.slot end
	return table.concat(parts, " ")
end

--- The footer: whose list, how your spec is known, how many of its slots you have the pick of.
function B.Footer(q, rows)
	q = q or {}
	local spec, how = B.MySpec()
	spec = q.spec or spec
	local parts = { L["Pre-raid BiS"] }
	if spec then
		parts[#parts + 1] = spec .. ((not q.spec and how) and (" (" .. (how == "picked" and L["picked in .weights"] or L["your talents"]) .. ")") or "")
	else
		parts[#parts + 1] = L["every spec of your class (pick yours: .weights)"]
	end
	local have, picks = 0, 0
	for _, e in ipairs(rows or {}) do
		if e.kind == "bis" and e.bisRank == 1 then
			picks = picks + 1
			if e.have then have = have + 1 end
		end
	end
	if picks > 0 then parts[#parts + 1] = L["%d of %d picks yours"]:format(have, picks) end
	return table.concat(parts, SEP)
end

function B.None(q)
	if q and q.missing then return { ns.NoteRow(L["You have every item on that list"]) } end
	return { ns.NoteRow(L["Nothing on that list"]) }
end
