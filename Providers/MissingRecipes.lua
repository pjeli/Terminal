local ns = select(2, ...)
local L = ns.L

-- Recipes you don't have yet, and where to learn them. "blacksmithing recipes i'm missing" (both modes; Advanced:
-- @recipe is:unknown) lists every recipe of your professions you don't know, each with the skill it needs and how it's
-- learned; "recipes i can learn now" (is:learnable) keeps those your skill already allows.
--
-- What you don't know is the game's own answer: its profession window lists the recipes you haven't learned too, and
-- Professions.lua keeps them (`unknown`) as it indexes a window; one learned since is told by IsPlayerSpell. So a
-- profession whose window hasn't been opened since this came in can't be listed yet: the note says to open it.
-- How each is learned, and where that's from (each said in the tooltip):
-- - a trainer and its cost: what a trainer's window showed you (its services' names, costs and skill needed are kept
--   when you open one: `db.recipeTrainers`), else TrainerSpells' (which also lists a trainer's recipes your window
--   hasn't); a craft AtlasLoot knows with no recipe item is a trainer's too (its cost not seen yet)
-- - its recipe item (AtlasLoot's Data.Recipe): sold by Questie's vendors (limited supply as a vendor's window showed
--   it: `db.recipeVendors`), dropped by Questie's NPCs and AtlasLoot's bosses, a quest's reward, found in an object
-- - the skill it needs: AtlasLoot's (the craft's, else its recipe item's), else what a trainer showed
-- Enter on one is "where to learn <it>" (the learn chain: the nearest trainers, the vendors on the map).

local MR = {}
ns.MissingRecipes = MR

local Safe, Lower, Str, Num, Secret = ns.Safe, ns.Lower, ns.Str, ns.Num, ns.Secret

-- the professions with recipes to list (a window of their own: gathering ones have none, Mining's is Smelting)
MR.CRAFTING = { [171] = true, [164] = true, [333] = true, [202] = true, [165] = true, [197] = true, [755] = true,
	[773] = true, [185] = true, [129] = true, [186] = true }

----------------------------------------------------------------------
-- What trainers and vendors showed you
----------------------------------------------------------------------

-- the NPC a unit is (its id in its GUID: "Creature-0-1-2-3-<id>-...")
local function NpcOf(unit)
	local g = UnitGUID and Safe(UnitGUID, unit)
	if type(g) ~= "string" or Secret(g) then return nil end
	return tonumber(g:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)") or g:match("^Vehicle%-%d+%-%d+%-%d+%-%d+%-(%d+)"))
end

local Db = ns.DbTable

local function Dirty() ns:Changed("missing") end

--- Reads the open trainer's window: each service's cost and the skill it needs, by its name (a recipe's name is the
--- spell's). Only a profession trainer's (a class trainer's spells aren't recipes). How many were kept.
function MR.ReadTrainer()
	if type(_G.IsTradeskillTrainer) == "function" and Safe(_G.IsTradeskillTrainer) == false then return 0 end
	local n = Num(Safe(_G.GetNumTrainerServices)) or 0
	local seen = Db("recipeTrainers")
	if not seen or n == 0 then return 0 end
	local npc, who = NpcOf("npc"), Str(Safe(_G.UnitName, "npc"))
	local kept = 0
	for i = 1, n do
		local name, kind = Safe(_G.GetTrainerServiceInfo, i)
		name, kind = Str(name), Str(kind)
		if name and kind ~= "header" then
			local cost = Num(Safe(_G.GetTrainerServiceCost, i))
			local skill, rank = Safe(_G.GetTrainerServiceSkillReq, i)
			seen[Lower(name)] = { cost = cost, skill = Str(skill), rank = Num(rank), npc = npc, who = who, t = time() }
			kept = kept + 1
		end
	end
	ns:Trace(("recipes to learn: %s's trainer window: %d services kept"):format(tostring(who), kept))
	if kept > 0 then Dirty() end
	return kept
end

-- is it a recipe item (the game's item class, else AtlasLoot's recipe list)?
local function IsRecipeItem(id)
	local get = C_Item and C_Item.GetItemInfoInstant or _G.GetItemInfoInstant
	if get then
		local _, _, _, _, _, classID = Safe(get, id)
		local recipeClass = Enum and Enum.ItemClass and Enum.ItemClass.Recipe or 9
		if classID == recipeClass then return true end
	end
	local AL = _G.AtlasLoot
	local Rc = AL and AL.Data and AL.Data.Recipe
	return Rc and Rc.IsRecipe and Safe(Rc.IsRecipe, id) and true or false
end

--- Reads the open vendor's window: each recipe item on sale, whether its supply is limited, and its price, by the
--- vendor. How many were kept.
function MR.ReadMerchant()
	local npc = NpcOf("npc")
	local n = Num(Safe(_G.GetMerchantNumItems)) or 0
	local seen = Db("recipeVendors")
	if not (npc and seen) or n == 0 then return 0 end
	local kept = 0
	local sold = Db("vendorItems") -- (everything sold in any number: a leveling plan leaves those materials out, Plan.lua)
	for i = 1, n do
		local id = Num(Safe(_G.GetMerchantItemID, i))
		local price, avail, stack
		if id then
			local info = C_MerchantFrame and C_MerchantFrame.GetItemInfo and Safe(C_MerchantFrame.GetItemInfo, i)
			if type(info) == "table" then
				price, avail, stack = Num(info.price), Num(info.numAvailable), Num(info.stackCount)
			else
				local _, _, p, s, a = Safe(_G.GetMerchantItemInfo, i)
				price, avail, stack = Num(p), Num(a), Num(s)
			end
			if sold and avail == -1 then
				-- (with what it asks for one, the least seen: what a craft's mat costs, AuctionValues.lua; 1.16.1)
				local each = price and price > 0 and math.ceil(price / math.max(1, stack or 1)) or nil
				sold[id] = each and math.min(each, Num(sold[id]) or each) or sold[id] or true
			end
		end
		if id and IsRecipeItem(id) then
			if avail then
				local by = seen[id] or {}
				seen[id] = by
				-- (-1: as many as you like; 0 and up: limited supply, 0 when sold out for now)
				by[npc] = { limited = avail >= 0, price = price, t = time() }
				kept = kept + 1
			end
		end
	end
	if kept > 0 then
		ns:Trace(("recipes to learn: vendor %d sells %d recipe items"):format(npc, kept))
		Dirty()
	end
	return kept
end

--- What a trainer's window said of a recipe (by its name): { cost, skill, rank, who, t }, or nil.
function MR.TrainerFor(name, id)
	local seen = ns.db and ns.db.recipeTrainers
	local r = type(name) == "string" and seen and seen[Lower(name)] or nil
	-- (no trainer window seen for it: TrainerSpells' cost and skill, when it lists the spell)
	if not r and id and ns.TrainerSpells and ns.TrainerSpells.Taught then r = ns.TrainerSpells.Taught(id) end
	return r
end

--- Whether a vendor's window showed the recipe item in limited supply at that vendor (nil: not seen there).
function MR.Limited(itemID, npcID)
	local seen = ns.db and ns.db.recipeVendors
	local r = seen and seen[itemID] and seen[itemID][npcID]
	if r then return r.limited and true or false end
	return nil
end

local events = CreateFrame("Frame")
MR.events = events -- (tests)
for _, ev in ipairs({ "TRAINER_SHOW", "TRAINER_UPDATE", "MERCHANT_SHOW", "MERCHANT_UPDATE" }) do pcall(events.RegisterEvent, events, ev) end
-- (a moment later: the window fills in after it shows. One read for a burst: a vendor's window sends MERCHANT_UPDATE on
-- every buy, sell and buyback, and each read walks every item it sells)
MR.READ_WAIT = 0.2
local pending = {}
events:SetScript("OnEvent", function(_, ev)
	local read = (ev == "TRAINER_SHOW" or ev == "TRAINER_UPDATE") and MR.ReadTrainer or MR.ReadMerchant
	if pending[read] then return end
	pending[read] = true
	C_Timer.After(MR.READ_WAIT, function()
		pending[read] = nil
		pcall(read)
	end)
end)

----------------------------------------------------------------------
-- The list
----------------------------------------------------------------------

local function AtlasData()
	local AL = _G.AtlasLoot
	local D = AL and AL.Data
	return D and D.Recipe, D and D.Profession
end

-- learned since the window was read? (a recipe is its spell)
local function KnownNow(id, known)
	if known[id] then return true end
	local f = _G.IsPlayerSpell or (C_SpellBook and C_SpellBook.IsSpellKnown)
	return f and Safe(f, id) == true or false
end

local Coins = ns.Money -- (Util.lua)

-- What Questie says of a recipe item: { vendors (those who'd sell to you), drops, quests, objects }, or nil (no
-- Questie). Four of its lookups per item, ~0.3 ms for one recipe: 200 ms in one frame for 584 recipes at the warm-up
-- (1.5.5, the player's trace). Its data and your faction don't change in a session, so each item's is kept, for the
-- database and lookup it came from (a Questie that came later, or the tests' own), and the warm-up fills them a few
-- milliseconds a frame (MR.Prefill) before the list is built.
local itemSources, sourcesFrom = {}, {}
function MR.ItemSources(rid)
	local I = ns.Integrations
	if not (I and I.ItemField) then return nil end
	local QD = ns.QuestieData
	local db = QD and QD.DB and QD.DB() or false
	if sourcesFrom.db ~= db or sourcesFrom.field ~= I.ItemField or sourcesFrom.row ~= I.NpcRow then
		itemSources, sourcesFrom = {}, { db = db, field = I.ItemField, row = I.NpcRow }
	end
	local got = itemSources[rid]
	if got then return got end
	local function List(field) local l = I.ItemField(rid, field) return type(l) == "table" and l or {} end
	got = { vendors = List("vendors"), drops = List("npcDrops"), quests = List("questRewards"), objects = List("objectDrops") }
	-- (sellers: only those who'd sell to you, as the learn chain lists them: Pipes.Friendly; the other side's counted,
	-- `theirs`: the chain names them "to the other faction only", and so does the row, 1.6.2)
	local P = ns.Pipes
	if P and P.Friendly and I.NpcRow then
		local mine, theirs = {}, 0
		for _, v in ipairs(got.vendors) do
			local row = type(v) == "number" and I.NpcRow(v)
			if row and P.Friendly(row) then mine[#mine + 1] = v elseif row then theirs = theirs + 1 end
		end
		got.vendors, got.theirs = mine, theirs
	end
	-- (its quests: those you can take, else every one, `notYours`; as the learn chain lists them, 1.17.2)
	local QR = ns.QuestRewards
	if QR and QR.Yours then
		local yours
		got.quests, yours = QR.Yours(got.quests)
		got.notYours = not yours
	end
	-- (kept only from a database: without one every lookup said nothing, and Questie may be ready next time)
	if db then itemSources[rid] = got end
	return got
end

-- how a recipe is learned, as far as the data says: { trainer = record or true, rid, vendors = {ids}, limited,
-- drops = {ids}, bosses = {loot rows}, quests = {ids}, objects = {ids} }. `favor`: OneForAll says the Merchant's Favor
-- buys it: then a craft AtlasLoot knows with no recipe item isn't taken for a trainer's (1.6.1, the player's report:
-- the row said "Trainer" and its learn chain listed cooking trainers for Mrrggl Smrrthle, a Favor recipe)
local function Sources(id, name, data, rid, favor)
	local s = { rid = rid }
	s.trainerSeen = MR.TrainerFor(name, id)
	if rid then
		local got = MR.ItemSources(rid)
		if got then s.vendors, s.drops, s.quests, s.objects, s.theirs, s.notYours = got.vendors, got.drops, got.quests, got.objects, got.theirs, got.notYours end
		local P = ns.Pipes
		s.bosses = P and P.LootRowsOf and P.LootRowsOf(rid) or {}
		for _, v in ipairs(s.vendors or {}) do if MR.Limited(rid, v) then s.limited = true break end end
	elseif (data and not favor) or s.trainerSeen then
		s.trainer = true -- (AtlasLoot knows the craft, no recipe item teaches it; or a trainer's window listed it)
	end
	if s.trainerSeen then s.trainer = true end
	return s
end

--- The warm-up's read-ahead (the provider's `prewarm`): what Questie says of each recipe item your professions' windows
--- and the trainers list, a few milliseconds a frame (I.RunSliced), so the list's build is quick. True if it started.
function MR.Prefill()
	local I = ns.Integrations
	local QD = ns.QuestieData
	local Rc = AtlasData()
	if not (I and I.RunSliced and QD and QD.DB and QD.DB() and Rc and Rc.GetRecipeForSpell) then return false end
	local rids, seen = {}, {}
	local function Add(id)
		local rid = Safe(Rc.GetRecipeForSpell, id)
		if type(rid) == "number" and not seen[rid] then seen[rid] = true; rids[#rids + 1] = rid end
	end
	local P = ns.Professions
	for _, pd in pairs(P and P.Store and P.Store() or {}) do
		for _, u in ipairs(type(pd.unknown) == "table" and pd.unknown or {}) do
			if type(u) == "table" and u.id then Add(u.id) end
		end
	end
	local TS = ns.TrainerSpells
	if TS and TS.Unknown then
		for _, pr in ipairs(P and P.PlayerProfessions and P.PlayerProfessions() or {}) do
			if MR.CRAFTING[pr.skillLine or 0] then
				for _, u in ipairs(TS.Unknown(pr)) do Add(u.id) end
			end
		end
	end
	if #rids == 0 then return false end
	I.RunSliced("recipes to learn: their recipe items read", #rids, function(i) MR.ItemSources(rids[i]) end, function() end)
	return true
end

-- the words for how: "Trainer 1s 50c", "Vendor (limited supply)", "Drop", "Quest reward", "Found"
local function HowText(s)
	local parts = {}
	if s.trainer then parts[#parts + 1] = (s.trainerSeen and s.trainerSeen.cost) and L["Trainer %s"]:format(Coins(s.trainerSeen.cost)) or L["Trainer"] end
	if s.vendors and #s.vendors > 0 then parts[#parts + 1] = s.limited and L["Vendor (limited supply)"] or L["Vendor"]
	elseif (s.theirs or 0) > 0 then parts[#parts + 1] = L["Vendor (the other faction only)"] end
	if (s.drops and #s.drops > 0) or (s.bosses and #s.bosses > 0) then parts[#parts + 1] = L["Drop"] end
	if s.quests and #s.quests > 0 then parts[#parts + 1] = s.notYours and L["Quest reward (not for you)"] or L["Quest reward"] end
	if s.objects and #s.objects > 0 then parts[#parts + 1] = L["Found"] end
	if s.favor then parts[#parts + 1] = s.favor.cost and L["%d Merchant's Favor"]:format(s.favor.cost) or L["Merchant's Favor"] end
	if #parts == 0 then return s.rid and L["Its recipe item: where to get it isn't known"] or L["How it's learned isn't known"] end
	return table.concat(parts, ns.DETAIL_SEP)
end

local function WalkLearn(e)
	local P = ns.Pipes
	local t = P and P.Phrase and P.Phrase(e.name, "learn") or e.name
	-- (the list kept to go back to: Shift+Left, UI:WalkBack)
	if ns.UI and ns.UI.WalkTo then ns.UI:WalkTo(t, e) elseif ns.UI and ns.UI.SetQuery then ns.UI:SetQuery(t, #t) end
end
local function SpellLink(e)
	local f = C_Spell and C_Spell.GetSpellLink or _G.GetSpellLink
	local l = f and Safe(f, e.recipeID)
	return type(l) == "string" and l ~= "" and not Secret(l) and l or nil
end
local function LinkInChat(e) ns.LinkInChat(SpellLink(e) or e.name) end
local CHATBOX -- (made once ns.ChatBoxSpec is there: below)

local GREY = "|cff8a8a8a"

-- A recipe item the client hasn't loaded has no name yet (the tooltip said "item 92700"): asked for, and the tooltip
-- drawn again once it's in. Only that id is listened for, only while it's awaited (MR.NAME_WAIT s at most), each id
-- asked twice at most, and never again once the server says it has no such item.
MR.NAME_WAIT = 10
local nameWait = { gen = 0, asked = {}, failed = {} }
MR.nameWait = nameWait -- (tests)
local function StopNameWait()
	nameWait.id, nameWait.e, nameWait.t = nil, nil, nil
	local f = nameWait.frame
	if f then
		pcall(f.UnregisterEvent, f, "GET_ITEM_INFO_RECEIVED")
		pcall(f.UnregisterEvent, f, "ITEM_DATA_LOAD_RESULT")
	end
end
local function NameCame(_, _, got, ok)
	if got == nil or got ~= nameWait.id then return end
	local t, e = nameWait.t, nameWait.e
	StopNameWait()
	if ok == false then nameWait.failed[got] = true return end
	-- (still the row whose tooltip asked: drawn again, the name in it now)
	if t and e and t.entry == e and t:IsShown() and ns.UI and ns.UI.UpdateTooltip then
		t.entry = nil
		ns.UI:UpdateTooltip()
	end
end
function MR.WaitName(t, e, id)
	local ask = C_Item and C_Item.RequestLoadItemDataByID
	if not (ask and id) or nameWait.failed[id] or (nameWait.asked[id] or 0) >= 2 then return end
	if nameWait.id == id and nameWait.e == e then return end -- (already waiting on it)
	if not nameWait.frame then
		nameWait.frame = CreateFrame("Frame")
		nameWait.frame:SetScript("OnEvent", NameCame)
	end
	StopNameWait()
	nameWait.id, nameWait.e, nameWait.t = id, e, t
	nameWait.asked[id] = (nameWait.asked[id] or 0) + 1
	nameWait.gen = nameWait.gen + 1
	pcall(nameWait.frame.RegisterEvent, nameWait.frame, "GET_ITEM_INFO_RECEIVED")
	pcall(nameWait.frame.RegisterEvent, nameWait.frame, "ITEM_DATA_LOAD_RESULT")
	pcall(ask, id)
	local gen = nameWait.gen
	C_Timer.After(MR.NAME_WAIT, function() if nameWait.gen == gen and nameWait.id then StopNameWait() end end)
end

--- The tooltip: the skill it needs (against yours), then each way it's learned and where that's from.
function MR.Tooltip(e, t)
	t:SetText(e.name, 1, 0.82, 0)
	if e.need then
		local ok = e.rank and e.rank >= e.need
		t:AddLine(L["Requires %s %d (you have %d)"]:format(e.profName, e.need, e.rank or 0), 1, ok and 1 or 0.3, ok and 1 or 0.3)
	else
		t:AddLine(L["%s: the skill it needs isn't known"]:format(e.profName), 0.62, 0.62, 0.62)
	end
	local s = e.sources or {}
	local I = ns.Integrations
	local function NpcName(id) local r = I and I.NpcRow and I.NpcRow(id) return r and r.name or L["NPC %s"]:format(id) end
	if s.trainer then
		local ts = s.trainerSeen
		if ts and ts.cost then
			local said = (ts.who and L["Trainer: %s  (seen at %s)"]:format(Coins(ts.cost), ts.who))
				or (ts.from and L["Trainer: %s  (as %s lists it)"]:format(Coins(ts.cost), ts.from)) or L["Trainer: %s"]:format(Coins(ts.cost))
			t:AddLine(said, 1, 1, 1, true)
		else
			t:AddLine(L["Trainer: no recipe item teaches it (AtlasLoot); its cost shows once you open a trainer's window"], 1, 1, 1, true)
		end
	end
	if s.rid then
		local nm = C_Item and C_Item.GetItemNameByID and Str(Safe(C_Item.GetItemNameByID, s.rid))
		if not nm then MR.WaitName(t, e, s.rid) end -- (asked for: drawn again with its name when it comes)
		t:AddLine(L["Its recipe: %s  (AtlasLoot)"]:format(nm or L["item %s"]:format(s.rid)), 1, 1, 1, true)
		-- (nearest first, how far: as the learn chain lists them)
		local vendors = MR.Nearest(s.vendors)
		for k, n in ipairs(vendors) do
			if k > 4 then t:AddLine("  " .. L["+%d more vendors"]:format(#vendors - 4), 0.62, 0.62, 0.62) break end
			local lim = MR.Limited(s.rid, n.id)
			t:AddLine("  " .. L["Sold by %s"]:format(NpcName(n.id)) .. (n.d and (ns.DETAIL_SEP .. L["%.0f yd"]:format(n.d)) or "")
				.. (lim and (ns.DETAIL_SEP .. L["limited supply"]) or (lim == false and (ns.DETAIL_SEP .. L["always in stock"]) or "")), 1, 1, 1)
		end
		for k, l in ipairs(s.bosses or {}) do
			if k > 3 then break end
			local said = ns.Plain(tostring(l.detail or "")) -- ("Boss  Instance": "Boss in Instance")
			local I = ns.Integrations
			local boss, place = nil, nil
			if I and I.LootSplit then boss, place = I.LootSplit(l.detail) end -- (the one reading of it)
			t:AddLine("  " .. (boss and L["Drops from %s in %s"]:format(boss, place) or L["Drops from %s"]:format(said)), 1, 1, 1)
		end
		if s.drops and #s.drops > 0 then
			local near = MR.Nearest(s.drops)
			local function Say(n) return NpcName(n.id) .. (n.d and (" (" .. L["%.0f yd"]:format(n.d) .. ")") or "") end
			t:AddLine(#near <= 2 and ("  " .. L["Drops from %s"]:format(Say(near[1]) .. (near[2] and (", " .. Say(near[2])) or "")))
				or ("  " .. L["Drops from %d kinds of creature, the nearest %s"]:format(#near, Say(near[1]))), 1, 1, 1, true)
		end
		for k, q in ipairs(s.quests or {}) do
			if k > 2 then break end
			local row = I and I.QuestRow and I.QuestRow(q)
			t:AddLine("  " .. L["A reward from %s"]:format(row and row.name or L["quest %s"]:format(q))
				.. (s.notYours and (ns.DETAIL_SEP .. L["Not for your race, class or faction"]) or ""), 1, 1, 1, true)
		end
		if s.objects and #s.objects > 0 then t:AddLine("  " .. L["Found in an object (a chest, a crate)"], 1, 1, 1) end
		if s.vendors and #s.vendors > 0 and s.limited == nil and not MR.AnySeen(s) then
			t:AddLine(L["Limited supply or not shows once you open a vendor's window"], 0.62, 0.62, 0.62, true)
		end
	end
	if s.favor then
		local f = s.favor
		t:AddLine(f.cost and L["%d Merchant's Favor"]:format(f.cost) or L["Merchant's Favor"], 1, 0.82, 0.4)
		if f.vendor then
			t:AddLine("  " .. L["Sold by %s"]:format(f.vendor) .. (f.zone and (ns.DETAIL_SEP .. (f.place and (f.place .. ", ") or "") .. f.zone) or ""), 1, 1, 1, true)
		end
	end
	if not s.trainer and not s.rid and not s.favor then t:AddLine(L["How it's learned isn't known: AtlasLoot doesn't list it"], 0.62, 0.62, 0.62, true) end
	ns.KeyHints(t, L["Enter: show where to learn it"], 0.6, 0.6, 0.6)
end

--- These Questie NPCs nearest first: { { id, d (yards, nil: no spawn known on your continent) } } (Pipes' order).
function MR.Nearest(ids)
	local I = ns.Integrations
	local here = I and I.Here and I.Here() or nil
	local out = {}
	for k, id in ipairs(ids or {}) do
		if k > 400 then break end
		out[#out + 1] = { id = id, d = here and I.NpcDistance and I.NpcDistance(id, here) or nil, i = k }
	end
	table.sort(out, function(a, b)
		if (a.d ~= nil) ~= (b.d ~= nil) then return a.d ~= nil end
		if a.d and b.d and a.d ~= b.d then return a.d < b.d end
		return a.i < b.i
	end)
	return out
end

--- Has a vendor's window shown this recipe item at any of its vendors?
function MR.AnySeen(s)
	for _, v in ipairs(s.vendors or {}) do if MR.Limited(s.rid, v) ~= nil then return true end end
	return false
end

--- How a recipe is learned and the skill it needs, one record for its row here and its learn chain (`> learn`,
--- Search/Steps/ChainLearn.lua): the two read their own data until 1.6.2 and said different things (a Favor recipe with a
--- recipe item: the chain left out the Favor; one only TrainerSpells lists: the row said its trainer, the chain nothing).
--- `spell`: the recipe's spell; `name`: its name; `profName`, `profLine`: its profession (the game's name, its skill
--- line). Returns the sources ({ trainer, trainerSeen, rid, vendors, theirs, drops, bosses, quests, objects, limited,
--- favor }), the skill it needs (or nil) and AtlasLoot's craft data (or nil).
function MR.Learn(spell, name, profName, profLine)
	local Rc, Pr = AtlasData()
	local data = Pr and Pr.GetProfessionData and Safe(Pr.GetProfessionData, spell)
	data = type(data) == "table" and data or nil
	local rid = Rc and Rc.GetRecipeForSpell and Safe(Rc.GetRecipeForSpell, spell)
	rid = type(rid) == "number" and rid or nil
	-- (bought with the Merchant's Favor, OneForAll says: Providers/Integrations/OneForAll/World.lua; its profession names
	-- are English: the game's name, else the English one of its skill line)
	local favor
	if MR.FavorOf then
		favor = type(profName) == "string" and MR.FavorOf(name, profName) or nil
		local P = ns.Pipes
		local en = not favor and P and P.ProfOfLine and P.ProfOfLine(profLine)
		if en then favor = MR.FavorOf(name, en[3]) end
	end
	local s = Sources(spell, name, data, rid, favor)
	s.favor = favor
	local need = data and Num(data[3])
	if not need and rid then
		local d = Rc.GetRecipeData and Safe(Rc.GetRecipeData, rid)
		need = type(d) == "table" and Num(d[2]) or nil
	end
	if not need and s.trainerSeen then need = Num(s.trainerSeen.rank) end
	if not need and s.favor then need = Num(s.favor.skill) end
	if need and need <= 0 then need = nil end
	return s, need, data
end

local function Row(u, pd, pr)
	local id = u.id
	local s, need = MR.Learn(id, u.name, pr.name, pr.skillLine)
	local rid = s.rid
	local can = need ~= nil and (pr.rank or 0) >= need
	local how = HowText(s)
	local lhow = Lower(ns.Plain(how))
	return {
		key = id, name = u.name, icon = u.icon, recipeID = id, makesItem = u.item,
		profName = pr.name, profLine = pr.skillLine, rank = pr.rank, need = need, canLearn = can or nil,
		sources = s, recipeItem = rid,
		color = (not can) and GREY or nil,
		detail = pr.name .. (need and (" " .. need) or "") .. ns.DETAIL_SEP .. how,
		text = table.concat({ pr.name, pd.name ~= pr.name and pd.name or "", "recipe missing unknown unlearned to learn", lhow,
			s.trainer and "trainer train training" or "", s.favor and "merchants favor" or "" }, " "), -- (English too: "@recipe is:learnable tailoring trainer")
		cost = s.trainer and s.trainerSeen and Num(s.trainerSeen.cost) or nil,
		activate = WalkLearn, staysOpen = true,
		tooltip = MR.Tooltip, getLink = SpellLink,
		secondary = LinkInChat, secondarySecure = CHATBOX, secondaryIsOpen = ns.Never,
	}
end

--- The rows: every recipe the windows of your professions listed that you don't know. Also `MR.notListed`: your
--- crafting professions with no such list yet (their window not opened since).
function MR.Rows()
	local P = ns.Professions
	local store = P and P.Store and P.Store() or {}
	local profs = P and P.PlayerProfessions and P.PlayerProfessions() or {}
	local byLine, byName = {}, {}
	for _, pr in ipairs(profs) do
		if pr.skillLine then byLine[pr.skillLine] = pr end
		byName[Lower(pr.name)] = pr
	end
	local known = {}
	local rp = ns.providers.recipes
	for _, r in ipairs(rp and ns:GetEntries(rp) or {}) do if r.recipeID then known[r.recipeID] = true end end
	local out, seen, listed = {}, {}, {}
	for _, pd in pairs(store) do
		local pr = (pd.skillLine and byLine[pd.skillLine]) or (pd.name and byName[Lower(pd.name)]) or (pd.parent and byName[Lower(pd.parent)])
		if pr and type(pd.unknown) == "table" then
			listed[pr.name] = true
			for _, u in ipairs(pd.unknown) do
				if type(u) == "table" and u.id and type(u.name) == "string" and not seen[u.id] and not KnownNow(u.id, known) then
					seen[u.id] = true
					out[#out + 1] = Row(u, pd, pr)
				end
			end
		end
	end
	-- what a trainer teaches that you don't know, as TrainerSpells lists it: a window not opened yet, its trainer's
	-- recipes are still listed (with their cost and the skill they need: TrainerFor)
	local TS = ns.TrainerSpells
	if TS and TS.Unknown then
		for _, pr in ipairs(profs) do
			if MR.CRAFTING[pr.skillLine or 0] then
				for _, u in ipairs(TS.Unknown(pr)) do
					if not seen[u.id] and not KnownNow(u.id, known) then
						seen[u.id] = true
						local e = Row(u, pr, pr)
						e.fromTrainerSpells = true
						out[#out + 1] = e
					end
				end
			end
		end
	end
	MR.notListed = {}
	for _, pr in ipairs(profs) do
		if not listed[pr.name] and MR.CRAFTING[pr.skillLine or 0] then MR.notListed[#MR.notListed + 1] = pr.name end
	end
	return out
end

----------------------------------------------------------------------
-- Nothing listed: why
----------------------------------------------------------------------

-- a line that says something (not a result: Enter does nothing, nothing to send)
local Note = ns.NoteRow

-- your crafting professions whose window hasn't listed what you don't know yet (of those asked about: want)
local function Unlisted(want)
	local out = {}
	for _, n in ipairs(MR.notListed or {}) do if not next(want) or want[n] then out[#out + 1] = n end end
	return out
end

-- "your Alchemy window" / "your Alchemy and Tailoring windows" / "your A, B and C windows"
local function Windows(names)
	if #names == 1 then return L["your %s window"]:format(names[1]) end
	return L["your %s and %s windows"]:format(table.concat(names, ", ", 1, #names - 1), names[#names])
end

--- When a search or the question lists none of them: a line saying why, or nil (nothing more to say than "none").
--- q: { profs = the professions asked about, words = the words naming them, learnable = only those your skill allows }.
function MR.EmptyRow(q)
	q = q or {}
	local p = ns.providers.missing
	local all = p and ns:GetEntries(p) or {} -- (builds the list: MR.notListed is this list's)
	local want = {}
	for _, n in ipairs(q.profs or {}) do want[n] = true end
	local open = Unlisted(want)
	local mine, nextUp = 0, nil
	for _, e in ipairs(all) do
		if not next(want) or want[e.profName] then
			mine = mine + 1
			local named = true -- (the next one you could learn: of those the words name)
			local hay = rawget(e, "_lname") or Lower(e.name)
			for _, w in ipairs(q.words or {}) do if not hay:find(w, 1, true) then named = false break end end
			if named and e.need and not e.canLearn and (not nextUp or e.need < nextUp.need) then nextUp = e end
		end
	end
	if mine == 0 and #open > 0 then
		return Note((#open == 1 and L["Open %s once: Terminal lists the recipes you don't know from it"]
			or L["Open %s once: Terminal lists the recipes you don't know from them"]):format(Windows(open)))
	end
	if mine == 0 then
		local P = ns.Professions
		local any = false
		for _, pr in ipairs(P and P.PlayerProfessions and P.PlayerProfessions() or {}) do
			if MR.CRAFTING[pr.skillLine or 0] then any = true end
		end
		if not any then return Note(L["None of your professions has recipes to learn"]) end
		local which = (#(q.profs or {}) == 1) and q.profs[1] or nil
		return Note(which and L["You know every recipe your %s window listed"]:format(which) or L["You know every recipe your profession windows listed"])
	end
	if q.learnable and nextUp then
		return Note(L["None you can learn yet: the next, %s, needs %s %d"]:format(nextUp.name, nextUp.profName, nextUp.need))
	end
	return nil
end

local ProfWord -- (the question's, below)

-- the professions an Advanced search's plain words name, its other words, and whether it wants only what you can learn
local function AdvancedAsk(text)
	local P = ns.Professions
	local profs = P and P.PlayerProfessions and P.PlayerProfessions() or {}
	local q = { profs = {}, words = {} }
	for w in Lower(text or ""):gmatch("%S+") do
		local first = w:sub(1, 1)
		if first ~= "@" and first ~= "-" and first ~= "!" and not w:find("[:|>]") then
			local pn = ProfWord(w, profs)
			if pn then q.profs[#q.profs + 1] = pn else q.words[#q.words + 1] = w end
		elseif (first ~= "-" and first ~= "!") and not w:find("|", 1, true) and (w:find("is:learnable", 1, true) or w:find("is:canlearn", 1, true)) then
			q.learnable = true
		end
	end
	return q
end

--- An Advanced search that read this list ("@recipe is:unknown", "@recipe is:learnable"): a line on top saying why
--- none are listed (Search.lua's Scan.Finish; res = the search's rows); some listed but a profession's window not read
--- yet: the footer says so (UI.missingNote).
function MR.LeadRow(text, res)
	local q = AdvancedAsk(text)
	if res and #res > 0 then
		-- (rows listed, of this list or another's (is:unknown alone: flight paths too): no line; the footer names a
		-- profession whose window would list more)
		local p = ns.providers.missing
		if p then ns:GetEntries(p) end
		local want = {}
		for _, n in ipairs(q.profs) do want[n] = true end
		local open = Unlisted(want)
		if #open > 0 and ns.UI then
			ns.UI.missingNote = (#open == 1 and L["open %s once to list its recipes to learn"] or L["open %s once to list their recipes to learn"]):format(Windows(open))
		end
		return nil
	end
	return MR.EmptyRow(q)
end

local REACH = "@recipe is:unknown" -- (how a search names this list: .mem, Alt+`, Shift+Right; ns:KindName)
local function ResultText(e) return REACH .. " " .. tostring(e.name) end

ns:RegisterProvider("missing", {
	label = L["Recipe to learn"],
	color = "ff9ec9b4", -- (a grey of the recipes' mint)
	noKind = true, reach = REACH, resultText = ResultText,
	explicit = true, -- (only asked for: "recipes i'm missing", @recipe is:unknown)
	lazy = true,
	-- (a recipe learned: what you can learn now changes; a skill gained: Professions.lua marks it, only when a
	-- profession's rank or cap moved, P.ProfSignature)
	events = { "NEW_RECIPE_LEARNED", "LEARNED_SPELL_IN_SKILL_LINE" }, -- (Forever's names)
	guard = 1,
	prewarm = MR.Prefill, -- (Questie's answers read ahead, a slice a frame: 1.5.5)
	collect = function()
		CHATBOX = CHATBOX or ns.ChatBoxSpec(function(e) return SpellLink(e) or e.name end)
		return MR.Rows()
	end,
	-- (none listed: why; Search.lua's Scan.Finish puts it on top)
	leadRow = function(_, text, res) return MR.LeadRow(text, res) end,
})

----------------------------------------------------------------------
-- In plain words: "blacksmithing recipes i'm missing", "recipes i don't know", "recipes i can learn now"
----------------------------------------------------------------------

local SUBJECT = { recipe = true, recipes = true, pattern = true, patterns = true, plans = true, formula = true,
	formulas = true, schematic = true, schematics = true, design = true, designs = true, manual = true, manuals = true }
-- (not "need": "recipes that need copper bar" is what uses it)
local MISSING = { missing = true, miss = true, unknown = true, unlearned = true, dont = true, havent = true, lack = true,
	learn = true, learnable = true, new = true, yet = true, still = true, range = true, within = true, reach = true }
-- the words that keep to what your skill allows ("recipes in my skill range", "within my skill"); "to learn" does too,
-- unless every one is asked for ("all recipes to learn") or the words say missing ("recipes i'm missing", "recipes i
-- don't know")
local RANGE = { range = true, within = true, reach = true }
local EVERY = { all = true, every = true, missing = true, miss = true, unknown = true, unlearned = true, dont = true,
	havent = true, lack = true }
local ASK = {}
for w in ([[i im my me the a an all any every what which show list do dont know have havent got get yet learned learn
	learnt can could now to still are that is there for of in still left more new need missing miss unknown unlearned lack
	learnable available i'd ive is are profession professions range within reach skill current how where many]]):gmatch("%S+") do ASK[w] = true end

-- your profession a word names ("blacksmithing", "blacksmith", "smithing"...: its name holds the word, 4 letters or more)
function ProfWord(w, profs)
	if #w < 4 then return nil end
	for _, pr in ipairs(profs) do
		local ln = Lower(pr.name)
		if ln:find(w, 1, true) or w:find(ln:sub(1, math.min(#ln, 6)), 1, true) then return pr.name end
	end
end

--- The question: { profs = { names }, words = the words narrowing it by name, learnable = only those your skill
--- allows }, or nil when the line isn't it.
function MR.Question(text)
	local t = ns.QuestionText(text)
	if not t then return nil end
	local subject, cue, can, now, words = false, false, false, false, {}
	local list = {}
	for w in t:gmatch("%S+") do list[#list + 1] = w end
	for _, w in ipairs(list) do
		if SUBJECT[w] then subject = true end
		if MISSING[w] then cue = true end
		if w == "can" or w == "could" or w == "learnable" or w == "available" then can = true end
		if w == "now" then now = true end
	end
	if not (subject and cue) then return nil end
	local P = ns.Professions
	local profs = P and P.PlayerProfessions and P.PlayerProfessions() or {}
	local q = { profs = {}, words = {} }
	-- "recipes i can learn (now)", "learnable recipes", "recipes available to learn", "recipes in my skill range";
	-- "recipes to learn" too, unless "all recipes to learn" or "recipes i'm missing" asks for every one
	local hasLearn, range, every = false, false, false
	for _, w in ipairs(list) do
		if w == "learn" or w == "learnable" or w == "available" then hasLearn = true end
		if RANGE[w] then range = true end
		if EVERY[w] then every = true end
	end
	q.learnable = (can and hasLearn) or (now and hasLearn) or range or (hasLearn and not every) or nil
	for _, w in ipairs(list) do
		if not SUBJECT[w] and not ASK[w] then
			local pn = ProfWord(w, profs)
			if pn then q.profs[#q.profs + 1] = pn else q.words[#q.words + 1] = w end
		end
	end
	-- (a recipe named, "how do i learn the recipe for thorium belt": where it's learned, the chains')
	if #q.words > 0 and ns.Pipes and ns.Pipes.Canonical and ns.Pipes.Canonical(text) then return nil end
	return q
end

-- easiest first: the skill needed (none known last), then the name
local function Order(a, b)
	if (a.need ~= nil) ~= (b.need ~= nil) then return a.need ~= nil end
	if a.need and b.need and a.need ~= b.need then return a.need < b.need end
	if a.profName ~= b.profName then return tostring(a.profName) < tostring(b.profName) end
	return tostring(a.name) < tostring(b.name)
end

--- As Advanced syntax, its answer and its Alt+` (docs/QUESTIONS.md 4.1): "@recipe is:learnable prof:tailoring sort:need",
--- easiest first; the footer says what was left out and why.
function MR.Line(q)
	local parts = { "@recipe", q.learnable and "is:learnable" or "is:unknown" }
	local profs = {}
	for _, n in ipairs(q.profs or {}) do profs[#profs + 1] = (Lower(n):gsub(" ", "_")) end
	if #profs > 0 then parts[#parts + 1] = "prof:" .. table.concat(profs, "|") end
	for _, w in ipairs(q.words or {}) do parts[#parts + 1] = w end
	parts[#parts + 1] = "sort:need"
	return table.concat(parts, " ") .. " "
end
function MR.Footer(q, rows)
	local _, note = MR.Answer(q, rows)
	return note
end
function MR.None(q)
	local got = MR.Answer(q)
	if #got == 1 and got[1].noActivate then return got end
	return {}
end

--- The rows the question wants, easiest first, and the footer's note (its own answer's: MR.Footer and MR.None read it).
--- `shown`: the rows the search found, the note says how many of those.
function MR.Answer(q, shown)
	q = q or {}
	local p = ns.providers.missing
	local rows, noSkill, nextUp, later = {}, 0, nil, 0
	local wantProf = {}
	for _, n in ipairs(q.profs or {}) do wantProf[n] = true end
	for _, e in ipairs(p and ns:GetEntries(p) or {}) do
		local ok = (not next(wantProf) or wantProf[e.profName])
		if ok then
			local hay = rawget(e, "_lname") or Lower(e.name)
			for _, w in ipairs(q.words or {}) do if not hay:find(w, 1, true) then ok = false break end end
		end
		if ok and q.learnable then
			if not e.need then
				noSkill, ok = noSkill + 1, false
			elseif not e.canLearn then
				ok, later = false, later + 1
				if not nextUp or e.need < nextUp.need then nextUp = e end
			end
		end
		if ok then rows[#rows + 1] = e end
	end
	-- (the footer's count of the rows the search found: not sorted and scored again, which was a second full sort per
	-- keystroke and wrote _score over the search's own on the same rows)
	if shown then rows = shown else
		table.sort(rows, Order)
		ns.ScoreInOrder(rows)
	end
	local which = (#(q.profs or {}) == 1) and q.profs[1] or nil
	local note = (q.learnable and L["Recipes you can learn now"] or L["Recipes you don't know yet"]) .. (which and (": " .. which) or "")
	if #rows == 0 then
		if q.learnable and nextUp then
			note = L["None you can learn yet: the next, %s, needs %s %d"]:format(nextUp.name, nextUp.profName, nextUp.need)
		elseif q.learnable then
			note = L["None you can learn now"]
		else
			note = which and L["None you don't know in %s, as your profession windows listed them"]:format(which)
				or L["None you don't know, as your profession windows listed them"]
		end
	end
	if q.learnable and noSkill > 0 then note = note .. ns.DETAIL_SEP .. L["%d whose skill isn't known left out"]:format(noSkill) end
	-- (the ones beyond your skill: how many, and how to list them all)
	if q.learnable and later > 0 and #rows > 0 then
		note = note .. ns.DETAIL_SEP .. L["%d more need more skill (\"all recipes to learn\" lists them)"]:format(later)
	end
	local open = Unlisted(wantProf)
	if #rows == 0 then
		-- (none: a line saying why, not an empty list; nothing listed because no window was read: the line says so)
		local why = MR.EmptyRow(q)
		if why then -- (the footer then says what was asked, the line why there are none)
			local said = (q.learnable and L["Recipes you can learn now"] or L["Recipes you don't know yet"]) .. (which and (": " .. which) or "")
			if q.learnable and noSkill > 0 then said = said .. ns.DETAIL_SEP .. L["%d whose skill isn't known left out"]:format(noSkill) end
			return { why }, said
		end
	end
	if #open > 0 then note = note .. ns.DETAIL_SEP .. (#open == 1 and L["open %s once to list its recipes"] or L["open %s once to list their recipes"]):format(Windows(open)) end
	return rows, note
end
