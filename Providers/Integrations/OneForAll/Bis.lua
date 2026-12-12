local ns = select(2, ...)
local L = ns.L
local OA = ns.OneForAll

-- @bis: the best-in-slot lists OneForAll ships (1.12.6, the player: "check against AtlasLoot and OFA and see if you can
-- find their BiS lists"). Read through OneForAll's public API only (OneForAll_API: GetBisSpecs, GetBisList; 6.10+),
-- never copied: its answer is a fresh table each call, its lists are wowtbc.gg's pre-raid lists for WoW Forever, the
-- first item of a slot its pick, the rest alternatives in the site's order. Without OneForAll: AtlasLoot's BestInSlot
-- module's lists (1.12.11, the player: "Atlasloot now has BiS lists; use it as a fallback if OFA is not installed"),
-- read through AtlasLoot's ItemDB as @loot reads its other modules (B.AtlasLoot below). @bis lists your class's specs, a
-- row per item: its spec, slot, rank, where it comes from (@loot's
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
-- whose lists: OneForAll's, else AtlasLoot's (B.SOURCE_ORDER); each source answers the same three calls
----------------------------------------------------------------------

local OFA = { id = "oneforall", name = "OneForAll" }
B.OneForAll = OFA
B.SOURCES = { oneforall = OFA } -- (atlasloot: below)
B.SOURCE_ORDER = { "oneforall", "atlasloot" }

--- The source @bis reads for a class (yours when not given), in .sources' order: the first with lists for it; else one
--- not read yet (AtlasLoot's module, in combat) to wait for; else the first there (none has lists for it); nil: none
--- there. And that class's spec names when it has them. `peek`: AtlasLoot's module isn't loaded to tell (B.Setup).
--- (Review: by "installed" alone, OneForAll's API without your class's lists hid AtlasLoot's, and AtlasLoot put first
--- with nothing for you hid OneForAll's.)
function B.Source(class, peek)
	class = class or ns.ClassToken()
	local S = ns.Sources
	local first, waiting
	for _, id in ipairs(S and S.Order("bis") or B.SOURCE_ORDER) do
		local s = B.SOURCES[id]
		if s and s.Available() then
			if type(class) ~= "string" then return s end
			first = first or s
			local unread = s.Unread and s.Unread()
			local specs = not (peek and unread) and s.Specs(class) or nil
			if specs then return s, specs end
			if s.Unread and s.Unread() then waiting = waiting or s end
		end
	end
	return waiting or first
end

--- Are lists there (any source's)?
function B.Available() return B.Source() ~= nil end

--- A class's spec names (sorted), or nil.
function B.Specs(class)
	if type(class) ~= "string" then return nil end
	return (select(2, B.Source(class)))
end

--- A spec's list as Terminal's slots: { slot = { { id, rank } ... } }, or nil.
function B.List(class, spec)
	if type(class) ~= "string" then return nil end
	local s = B.Source(class)
	return s and s.List(class, spec) or nil
end

----------------------------------------------------------------------
-- OneForAll's answers, checked
----------------------------------------------------------------------

--- Are its lists there (its API's two calls)?
function OFA.Available()
	return OA.ApiFn("GetBisSpecs") ~= nil and OA.ApiFn("GetBisList") ~= nil
end
function OFA.Credit() return L["Pre-raid BiS lists from OneForAll (wowtbc.gg)"] end

--- A class's spec names (its order: sorted), or nil.
function OFA.Specs(class)
	local f = OA.ApiFn("GetBisSpecs")
	local t = f and type(class) == "string" and OA.Call(f, class)
	if type(t) ~= "table" then return nil end
	local out = {}
	for _, s in ipairs(t) do if Str(s) then out[#out + 1] = s end end
	return #out > 0 and out or nil
end

--- A spec's list as Terminal's slots: { slot = { { id, rank } ... } } (both picks of a pair rank 1), or nil.
function OFA.List(class, spec)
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
	local src, specs = B.Source(class)
	local key = tostring(src and src.id) .. ":" .. class .. ":" .. tostring(spec)
	if mine.key == key then return mine.ids end
	local ids = {}
	for _, s in ipairs(spec and { spec } or specs or {}) do
		for _, list in pairs(src.List(class, s) or {}) do
			for _, x in ipairs(list) do
				if not ids[x[1]] or x[2] < ids[x[1]] then ids[x[1]] = x[2] end
			end
		end
	end
	-- (no lists for your class to read yet, AtlasLoot's module in combat: not kept, or is:bis found nothing all session
	-- for a character whose spec isn't known; review)
	if specs then mine.key, mine.ids = key, ids end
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

-- (the weapon words slot: takes on items, Filters/Items.lua's: the lists keep every weapon in one slot)
local WEAPON_WORDS = { twohand = true, twohanded = true, ["2h"] = true, onehand = true, onehanded = true, ["1h"] = true }
local function SlotOfWord(w)
	if type(w) ~= "string" or w == "" then return nil end
	local flat = w:gsub("[%s_%-]", "")
	if WEAPON_WORDS[flat] then return "weapon" end
	return SLOT_OF[flat] or SLOT_OF[w]
end

--- slot: on @bis's rows: the list's own slot by any of its words (slot:trinket, slot:ring, slot:offhand), or by any word
--- slot: takes on items (slot:boots, slot:gauntlets, slot:2h: F.SLOT_ALIAS; review); nil for any other row (slot:
--- judges it by the item).
function B.SlotFits(e, v)
	local s = rawget(e, "bisSlot")
	if not s then return nil end
	local low = Lower(v or "")
	local want = SlotOfWord(low)
	if not want then
		local F = ns.Filters
		want = SlotOfWord(F and type(F.SLOT_ALIAS) == "table" and F.SLOT_ALIAS[low] or nil)
	end
	return want == s
end

----------------------------------------------------------------------
-- AtlasLoot's lists (1.12.11): its BestInSlot module, AtlasLootClassic_BiS (load-on-demand, one of its loot modules):
-- a list a spec, named "<Class> <Spec> BiS (Phase N)" (its key, "DruidBear", when the name doesn't say), a table a
-- slot ("Head", "Rings", "Twohand"), its items best first: the rank is the position, as AtlasLoot's own BiS tooltip
-- gives it (rings and trinkets too). Read through AtlasLoot's ItemDB as @loot reads its other modules (Loot.lua leaves
-- this one out of @loot: what's best isn't where it drops); loaded when first asked, out of combat, by AtlasLoot's own
-- loader. Read once a session; the latest phase of a spec kept.
----------------------------------------------------------------------

local ALB = { id = "atlasloot", name = "AtlasLoot", MODULE = "AtlasLootClassic_BiS" }
B.AtlasLoot = ALB
B.SOURCES.atlasloot = ALB
local alRead -- { by = { CLASS = { spec = { lists, phase } } }, n } once read
local alThere, alAskedAt -- (its module listed: kept once seen; asked again at most every few seconds before)

local function ALCore()
	local a = rawget(_G, "AtlasLoot")
	if type(a) ~= "table" or type(a.ItemDB) ~= "table" or type(a.ItemDB.Storage) ~= "table" or type(a.Loader) ~= "table" then return nil end
	local I = ns.Integrations
	if I and I.LoadedCore and not I.LoadedCore() then return nil end -- (its table left behind, AtlasLoot itself not loaded)
	return a
end

--- Is its module there: loaded, or listed by AtlasLoot's loader among its loot modules (enabled)?
function ALB.Available()
	local A = ALCore()
	if not A then return false end
	if alThere or type(A.ItemDB.Storage[ALB.MODULE]) == "table" then alThere = true return true end
	local now = GetTime()
	if alAskedAt and now - alAskedAt < 5 then return false end
	alAskedAt = now
	local list = ns.Safe(A.Loader.GetLootModuleList, A.Loader)
	for _, part in ipairs({ "module", "custom" }) do
		local t = type(list) == "table" and list[part]
		for _, m in ipairs(type(t) == "table" and t or {}) do
			if type(m) == "table" and m.addonName == ALB.MODULE then alThere = true return true end
		end
	end
	return false
end

-- a table's name -> the slot ("Main Hand", "Onehand" and "Twohand" are all the weapon); else its first item's
local AL_SLOT = { head = "head", neck = "neck", shoulders = "shoulder", shoulder = "shoulder", back = "back", chest = "chest",
	wrist = "wrist", wrists = "wrist", hands = "hands", waist = "waist", legs = "legs", feet = "feet", rings = "finger", ring = "finger",
	trinkets = "trinket", trinket = "trinket", mainhand = "weapon", onehand = "weapon", twohand = "weapon", weapon = "weapon",
	offhand = "offhand", ranged = "ranged" }
local EQUIP_SLOT = { INVTYPE_HEAD = "head", INVTYPE_NECK = "neck", INVTYPE_SHOULDER = "shoulder", INVTYPE_CLOAK = "back",
	INVTYPE_CHEST = "chest", INVTYPE_ROBE = "chest", INVTYPE_WRIST = "wrist", INVTYPE_HAND = "hands", INVTYPE_WAIST = "waist",
	INVTYPE_LEGS = "legs", INVTYPE_FEET = "feet", INVTYPE_FINGER = "finger", INVTYPE_TRINKET = "trinket", INVTYPE_WEAPON = "weapon",
	INVTYPE_2HWEAPON = "weapon", INVTYPE_WEAPONMAINHAND = "weapon", INVTYPE_SHIELD = "offhand", INVTYPE_HOLDABLE = "offhand",
	INVTYPE_WEAPONOFFHAND = "offhand", INVTYPE_RANGED = "ranged", INVTYPE_RANGEDRIGHT = "ranged", INVTYPE_THROWN = "ranged",
	INVTYPE_RELIC = "ranged" }
-- (a key's class: its start; "Pal" a paladin's, "Warlock" before "Warrior")
local KEY_CLASS = { { "warlock", "WARLOCK" }, { "warrior", "WARRIOR" }, { "paladin", "PALADIN" }, { "pal", "PALADIN" },
	{ "priest", "PRIEST" }, { "rogue", "ROGUE" }, { "hunter", "HUNTER" }, { "shaman", "SHAMAN" }, { "mage", "MAGE" },
	{ "druid", "DRUID" } }

-- a word's talent tree for a class ("tank": a druid's bear; "ele", "sv", "resto"); a word's start too ("arc": arcane)
local function TreeOfWord(word, class)
	local F = ns.Filters
	if not (F and F.TreeOf) or word == "" then return nil end
	local t = F.TreeOf(word, class)
	if t or #word < 3 then return t end
	for w, id in pairs(F.ROLE_WORDS or {}) do
		if w:sub(1, #word) == word and F.TreeOf(w, class) == id then return id end
	end
	return nil
end
--- The class, the spec's name (as OneForAll's lists name it: Feral Tank, Beast Mastery...) and the phase a list is, by
--- its name, else its key; nil when neither says.
function ALB.SpecOf(name, key)
	local class, tree
	local cw, words = (Str(name) or ""):match("^(%a+)%s+(.-)%s+BiS")
	if cw then
		class = Lower(cw):upper()
		local known = false
		for _, c in ipairs(B.CLASSES) do if c == class then known = true end end
		if not known then class = nil end
		for w in (words or ""):gmatch("%a+") do
			tree = class and TreeOfWord(Lower(w), class)
			if tree then break end
		end
	end
	if not tree then
		local k = Lower(tostring(key or "")):gsub("[^%a]", "")
		class = nil
		for _, c in ipairs(KEY_CLASS) do
			if k:sub(1, #c[1]) == c[1] then class, tree = c[2], TreeOfWord(k:sub(#c[1] + 1), c[2]) break end
		end
	end
	if not (class and tree) then return nil end
	local phase = tonumber((Str(name) or ""):match("[Pp]hase%s*(%d+)")) or 0
	return class, TREE_SPEC[tree] or ns.UpperFirst(tree), phase
end

--- Not read yet (its module not loaded, or in combat): whether it has lists for a class isn't known.
function ALB.Unread() return alRead == nil end

-- asked in combat, its module not loaded: once combat ends, what was made without its lists is made again (@bis made
-- empty stayed so; review)
local afterCombat
local function ReadAfterCombat()
	if not afterCombat then
		afterCombat = CreateFrame("Frame")
		afterCombat:SetScript("OnEvent", function(f)
			f:UnregisterEvent("PLAYER_REGEN_ENABLED")
			B.Forget()
			if ns.providers.bis then ns:Changed("bis") end
		end)
	end
	afterCombat:RegisterEvent("PLAYER_REGEN_ENABLED")
end

--- Its lists, read (its module loaded first, out of combat); nil when they can't be.
function ALB.Read()
	if alRead then return alRead end
	local A = ALCore()
	if not A then return nil end
	local st = A.ItemDB.Storage[ALB.MODULE]
	if type(st) ~= "table" then
		if InCombatLockdown() then ReadAfterCombat() return nil end
		ns.Safe(A.Loader.LoadModule, A.Loader, ALB.MODULE)
		st = A.ItemDB.Storage[ALB.MODULE]
		if type(st) ~= "table" then
			ns:Trace("bis: AtlasLoot's " .. ALB.MODULE .. " didn't load")
			return nil
		end
	end
	local instant = C_Item and C_Item.GetItemInfoInstant
	local by, n = {}, 0
	for key, c in pairs(st) do
		local class, spec, phase
		if type(c) == "table" and type(c.items) == "table" then class, spec, phase = ALB.SpecOf(ns.Safe(c.GetName, c, true), key) end
		if class then
			local slots, any = {}, false
			for i = 1, #c.items do
				local list = ns.Safe(A.ItemDB.GetItemTable, A.ItemDB, ALB.MODULE, key, i, 1)
				local ids = {}
				for _, row in ipairs(type(list) == "table" and list or {}) do
					local id = type(row) == "table" and Num(row[2])
					if id and id > 0 then ids[#ids + 1] = { id, Num(row[1]) or #ids + 1 } end
				end
				table.sort(ids, function(a, b) return a[2] < b[2] end)
				local said = Lower(Str(ns.Safe(c.GetNameForItemTable, c, i, true)) or ""):gsub("[^%a]", "")
				local slot = AL_SLOT[said]
				if not slot and ids[1] and instant then slot = EQUIP_SLOT[select(4, ns.Safe(instant, ids[1][1])) or ""] end
				if slot and ids[1] then
					local out = slots[slot] or {}
					slots[slot] = out
					local seen = {}
					for _, x in ipairs(out) do seen[x[1]] = true end
					for r, x in ipairs(ids) do
						if not seen[x[1]] then seen[x[1]] = true out[#out + 1] = { x[1], r } end
					end
					any = true
				end
			end
			local ofClass = by[class] or {}
			by[class] = ofClass
			local had = ofClass[spec]
			if any and (not had or phase > had.phase) then
				if not had then n = n + 1 end
				ofClass[spec] = { lists = slots, phase = phase }
			end
		end
	end
	alRead = { by = by, n = n }
	ns:Trace(("bis: %d lists from AtlasLoot's %s"):format(n, ALB.MODULE))
	return alRead
end
function ALB.Forget() alRead, alThere, alAskedAt = nil, nil, nil end -- (tests)

function ALB.Specs(class)
	local r = ALB.Read()
	local ofClass = r and type(class) == "string" and r.by[class]
	if not ofClass then return nil end
	local out = {}
	for s in pairs(ofClass) do out[#out + 1] = s end
	table.sort(out)
	return #out > 0 and out or nil
end
function ALB.List(class, spec)
	local r = ALB.Read()
	local x = r and r.by[class] and r.by[class][spec]
	return x and x.lists or nil
end
function ALB.Credit(class, spec)
	local r = ALB.Read()
	local x = r and r.by[class] and r.by[class][spec]
	return L["BiS lists from AtlasLoot's BestInSlot module (Phase %d)"]:format(x and x.phase or 0)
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

-- where an item comes from: @loot's detail (AtlasLoot's "<boss>  <instance>", OneForAll's planner's) of the items on the
-- lists, kept while @loot's list stays the same table: its ten thousand rows walked only for items not looked for yet
-- (review: walked whole on every @bis rebuild, and every keystroke of "bis for <spec> <class>")
local whereKept = { list = nil, asked = {}, at = {} }
local function WhereOf(ids)
	local p = ns.providers.loot
	local list = p and ns:GetEntries(p) or nil
	local k = whereKept
	if k.list ~= list then k.list, k.asked, k.at = list, {}, {} end
	if not list then return k.at end
	local want, n = {}, 0
	for id in pairs(ids) do
		if not k.asked[id] then k.asked[id], want[id], n = true, true, n + 1 end
	end
	if n == 0 then return k.at end
	for _, r in ipairs(list) do
		local id = rawget(r, "itemID")
		if id == nil and not rawget(r, "_compact") then id = r.itemID end
		if want[id] then
			local d = rawget(r, "detail")
			if d == nil and not rawget(r, "_compact") then d = r.detail end
			d = LootDetail(d)
			if d then
				k.at[id], want[id], n = d, nil, n - 1
				if n == 0 then break end
			end
		end
	end
	return k.at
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
	local src = B.SOURCES[e.bisFrom]
	if src then t:AddLine(src.Credit(e.bisClass, e.bisSpec), 0.5, 0.5, 0.5) end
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
	local src, specs = B.Source(class)
	local lists, ids = {}, {}
	for si, spec in ipairs(specs or {}) do
		local list = src.List(class, spec) or {}
		lists[si] = list
		for _, slot in ipairs(B.SLOTS) do
			for _, x in ipairs(list[slot] or {}) do ids[x[1]] = true end
		end
	end
	local where = WhereOf(ids)
	local C = rawget(_G, "C_Item")
	local cname = ClassName(class)
	for si, spec in ipairs(specs or {}) do
		local list = lists[si]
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
					bisClass = class, bisSpec = spec, bisSlot = slot, bisRank = rank, bisFrom = src and src.id, where = from, have = have, isDone = have ~= nil,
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

--- @bis, from whichever source is there: OneForAll's setup runs it, and Setup.lua's "Bis" (after AtlasLoot's and
--- OneForAll's). AtlasLoot's module list may come after ours: asked again a few times.
local alTries = 0
function B.Setup()
	if ns.providers.bis then return end
	local src, specs = B.Source(ns.ClassToken() or "WARRIOR", true)
	if not src then
		if ALCore() and alTries < 5 then
			alTries = alTries + 1
			C_Timer.After(3, B.Setup)
		end
		return
	end
	-- (only with lists for your class: OneForAll's, or AtlasLoot's read already; its module not read yet, read when first
	-- asked)
	if not specs and not (src.Unread and src.Unread()) then return end
	B.Forget()
	ns:RegisterProvider("bis", {
		label = L["BiS"], color = "ffff8000",
		aliases = { "bis", "bestinslot", "prebis", "preraidbis" },
		explicit = true, -- (only asked for: a search for an item's name finds the item, not its place on six lists)
		lazy = true, collect = Collect, follows = "loot",
		events = { "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "BANKFRAME_CLOSED" },
		-- (AtlasLoot's module not read yet and in combat: it loads after)
		busy = function()
			local s = B.Source()
			if s == ALB and not alRead and InCombatLockdown() then return L["AtlasLoot's BiS lists load after combat"] end
			return nil
		end,
	})
end
OA.AddSetup(B.Setup)
if ns.Integrations and ns.Integrations._ then ns.Integrations._.SetupBis = B.Setup end
-- (.sources bis atlasloot: AtlasLoot's lists first)
if ns.Sources then
	ns.Sources.Register("bis", { label = "@bis", words = "bestinslot prebis", sources = B.SOURCE_ORDER,
		there = function(id) local s = B.SOURCES[id] return s ~= nil and s.Available() end,
		changed = function()
			B.Forget()
			if ns.providers.bis then ns:Changed("bis") else B.Setup() end
		end })
end

--- .integrations' "BiS lists:" line: how many specs' lists and whose; nil without any. (Its own line whoever gives them,
--- as the item sets.)
function B.Status()
	local src = ns.providers.bis and B.Source()
	if not src then return nil end
	local n = 0
	for _, c in ipairs(B.CLASSES) do n = n + #(src.Specs(c) or {}) end -- (its own: another class's may come from another)
	return L["%d from %s (%s)"]:format(n, src.name, "@bis")
end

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
	local src = B.Source()
	if src then parts[#parts + 1] = L["from %s"]:format(src.name) end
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
