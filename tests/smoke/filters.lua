-- Filters: quest/bound/BoE items, ready and passive spells, capped currencies, reputation standing,
-- achievements done/todo, and Questie vendors (sells:).
local T = ...
local ns, UI, check, names = T.ns, T.UI, T.check, T.names
local F = ns.Filters
local function P(w) local f = F.Parse(w); assert(f, "not a filter: " .. w); return f end

do -- (1.16.20) a list matched by its names only: "-word" still reads all of a row's words
	local e = { name = "Boat to Auberdine", _lname = "boat to auberdine", text = "darkshore menethil" }
	F.byName = true
	check(not P("-darkshore")(e) and P("-teldrassil")(e) and F.byName == true and not F.RowHas(e, "darkshore"), "-word: a row matched by its name is left out by its text")
	F.byName = nil
end

do -- items: is:quest, is:soulbound, is:boe
	F.ClearCache()
	local base = { info = C_Item.GetItemInfo, instant = C_Item.GetItemInfoInstant, slots = C_Container.GetContainerNumSlots,
		get = C_Container.GetContainerItemInfo, isBound = C_Item.IsBound, loc = _G.ItemLocation,
		link = _G.GetInventoryItemLink, slotInfo = _G.GetInventorySlotInfo }
	-- name, link, quality, ilvl, minLevel, type, subType, stack, equipLoc, texture, price, class, subclass, bindType
	local ITEMS = {
		[300] = { "Gnoll Paw", "|Hitem:300|h", 1, 5, 0, "Quest", "Quest", 20, "", 1, 0, 12, 0, 4 },
		[301] = { "Silver Ring", "|Hitem:301|h", 2, 20, 15, "Armor", "Miscellaneous", 1, "INVTYPE_FINGER", 1, 0, 4, 0, 2 },
		[302] = { "Wolf Cloak", "|Hitem:302|h", 2, 20, 15, "Armor", "Cloth", 1, "INVTYPE_CLOAK", 1, 0, 4, 1, 1 },
		[303] = { "Linen Cloth", "|Hitem:303|h", 1, 5, 0, "Trade Goods", "Cloth", 20, "", 1, 0, 7, 5, 0 },
		[304] = { "Bronze Band", "|Hitem:304|h", 2, 22, 17, "Armor", "Miscellaneous", 1, "INVTYPE_FINGER", 1, 0, 4, 0, 2 },
	}
	C_Item.GetItemInfo = function(id)
		if type(id) == "string" then id = tonumber(id:match("item:(%d+)")) end
		local t = ITEMS[id]; if t then return unpack(t) end
	end
	C_Item.GetItemInfoInstant = function(x)
		local id = type(x) == "number" and x or tonumber(tostring(x):match("item:(%d+)"))
		local t = ITEMS[id]
		if t then return id, t[6], t[7], t[9], 1, t[12], t[13] end
		return base.instant(x)
	end
	-- rows as they come
	check(P("is:quest")({ itemID = 303, questID = 9 }) and P("is:quest")({ itemID = 303, questItem = true }), "is:quest: an item tied to a quest")
	check(P("is:quest")({ itemID = 300 }) and not P("is:quest")({ itemID = 303 }), "is:quest: a quest-class item; trade goods aren't")
	check(not P("is:quest")({ kind = "quests", questID = 9 }), "is:quest: a quest itself isn't a quest item")
	check(P("is:soulbound")({ itemID = 302, bound = true }) and not P("is:soulbound")({ itemID = 302, unbound = true })
		and not P("is:soulbound")({ itemID = 302 }), "is:soulbound: a bound stack (rows that can't say: left out)")
	check(P("is:boe")({ itemID = 301, unbound = true }) and not P("is:boe")({ itemID = 301, bound = true })
		and P("is:boe")({ itemID = 301, bound = true, unbound = true }), "is:boe: bind on equip with a stack not bound yet")
	check(P("is:boe")({ itemID = 301, detail = "Hogger  Elwynn" }) and not P("is:boe")({ itemID = 302 }), "is:boe: a loot row by the item's bind type")
	check(P("is:boe")({ recipeID = 50, makesItem = 301 }), "is:boe: what a recipe makes")
	-- from your bags: one row per item, bound / unbound per stack
	local BAG = {
		{ itemID = 301, itemName = "Silver Ring", iconFileID = 1, stackCount = 1, quality = 2, hyperlink = "|Hitem:301|h[Silver Ring]|h", isBound = false },
		{ itemID = 302, itemName = "Wolf Cloak", iconFileID = 1, stackCount = 1, quality = 2, hyperlink = "|Hitem:302|h[Wolf Cloak]|h", isBound = true },
		{ itemID = 300, itemName = "Gnoll Paw", iconFileID = 1, stackCount = 3, quality = 1, hyperlink = "|Hitem:300|h[Gnoll Paw]|h", isBound = true },
		{ itemID = 303, itemName = "Linen Cloth", iconFileID = 1, stackCount = 20, quality = 1, hyperlink = "|Hitem:303|h[Linen Cloth]|h", isBound = false },
		{ itemID = 301, itemName = "Silver Ring", iconFileID = 1, stackCount = 1, quality = 2, hyperlink = "|Hitem:301|h[Silver Ring]|h", isBound = true },
	}
	C_Container.GetContainerNumSlots = function(b) return b == 0 and #BAG or 0 end
	C_Container.GetContainerItemInfo = function(b, s) return b == 0 and BAG[s] or nil end
	-- worn: the game says whether it's bound
	_G.GetInventorySlotInfo = function(n) return n == "Finger0Slot" and 11 or nil end
	_G.GetInventoryItemLink = function(_, slot) if slot == 11 then return "|Hitem:304|h[Bronze Band]|h" end end
	local wornBound = false
	_G.ItemLocation = { CreateFromEquipmentSlot = function(_, slot) return { slot = slot } end }
	C_Item.IsBound = function(loc) return loc.slot == 11 and wornBound end
	ns.providers.items._dirty = true
	local rows = ns:GetEntries(ns.providers.items)
	local ring
	for _, e in ipairs(rows) do if e.itemID == 301 and not e.slotId then ring = e end end
	check(ring and ring.bound and ring.unbound, "a merged row: bound and unbound when its stacks differ")
	local found = names(UI:Search("@item is:soulbound"))
	check(found["Wolf Cloak"] and found["Gnoll Paw"] and found["Silver Ring"] and not found["Linen Cloth"] and not found["Bronze Band"],
		"@item is:soulbound: bound stacks in your bags (the worn band isn't, the game says)")
	found = names(UI:Search("@item is:boe"))
	check(found["Silver Ring"] and found["Bronze Band"] and not found["Wolf Cloak"] and not found["Gnoll Paw"], "@item is:boe: bind on equip, not bound yet")
	found = names(UI:Search("@item is:quest"))
	check(found["Gnoll Paw"] and not found["Silver Ring"] and not found["Linen Cloth"], "@item is:quest")
	wornBound = true
	ns.providers.items._dirty = true
	found = names(UI:Search("@item is:boe"))
	check(not found["Bronze Band"] and names(UI:Search("@item is:soulbound"))["Bronze Band"], "a worn piece the game says is bound: soulbound, not BoE")
	C_Item.IsBound = nil
	ns.providers.items._dirty = true
	check(names(UI:Search("@item is:soulbound"))["Bronze Band"], "no answer from the game: worn counts as bound")
	found = names(UI:Search("@gear is:boe"))
	check(found["Silver Ring"] and not found["Wolf Cloak"], "@gear keeps the binding (copies of the item rows)")
	-- negation and OR (0.42.7)
	found = names(UI:Search("@item -is:soulbound"))
	check(found["Linen Cloth"] and not found["Wolf Cloak"] and not found["Gnoll Paw"], "-is:soulbound: not bound")
	found = names(UI:Search("@item !is:quest"))
	check(found["Linen Cloth"] and found["Wolf Cloak"] and not found["Gnoll Paw"], "!is:quest: the same as -")
	found = names(UI:Search("@item is:quest|is:boe"))
	check(found["Gnoll Paw"] and found["Silver Ring"] and not found["Wolf Cloak"] and not found["Linen Cloth"], "is:quest|is:boe: either")
	found = names(UI:Search("@item is:quest|boe"))
	check(found["Gnoll Paw"] and found["Silver Ring"] and not found["Wolf Cloak"], "is:quest|boe: a part with no key takes the first key")
	found = names(UI:Search("@item cloak|linen"))
	check(found["Wolf Cloak"] and found["Linen Cloth"] and not found["Gnoll Paw"] and not found["Silver Ring"], "cloak|linen: either word")
	found = names(UI:Search("@item -cloth"))
	check(not found["Linen Cloth"] and found["Gnoll Paw"] and found["Silver Ring"], "-cloth: not with the word (name or text)")
	found = names(UI:Search("@item -is:quest|is:boe"))
	check(found["Wolf Cloak"] and found["Linen Cloth"] and not found["Gnoll Paw"] and not found["Silver Ring"], "-a|b: neither")
	-- (review, 1.0.18) a piece with a "-" of its own: each piece's is its own ("not cloth or not cloak": all of these)
	found = names(UI:Search("@item -cloth|-cloak"))
	check(found["Linen Cloth"] and not found["Wolf Cloak"] and found["Gnoll Paw"] and found["Silver Ring"], "-a|-b: not a, or not b (the cloak, cloth armor, is both)")
	found = names(UI:Search("@item -cloth&-cloak"))
	check(not found["Linen Cloth"] and not found["Wolf Cloak"] and found["Gnoll Paw"], "-a&-b: neither, each its own not")
	check(ns.UI._Scan.Volatile("@spell is:passive|ready f") and ns.UI._Scan.Volatile("is:done&here")
		and not ns.UI._Scan.Volatile("is:passive|boe"), "a volatile piece taking the first piece's key: volatile (no narrowing from it)")
	check(F.Parse("cloak") == nil and F.Parse("-30") == nil and F.Parse("-") == nil and F.Parse("is:nope|is:boe") == nil,
		"a plain word, a range, a lone dash and a bad part stay search words")
	check(F.Parse("q:rare|") ~= nil, "q:rare| (the next part still being typed) is q:rare")
	local seg = UI:SyntaxSegments("@item -is:boe q:rare|epic")
	local filt = seg[3][3]
	check(seg[5][3] == filt and seg[3][3] ~= seg[1][3], "-key:value and a|b are coloured as filters")
	-- (0.49.2, review) a "not" word in any language is coloured as the filter it is ("-cloth" and "-малое" alike)
	local segA, segB = UI:SyntaxSegments("@item -cloth"), UI:SyntaxSegments("@item -\208\188\208\176\208\187")
	check(segB[3] and segA[3] and segB[3][3] == segA[3][3], "-<non-ASCII word> coloured as -<word>")
	-- Simple mode: "or" / "not" in words
	local E = ns.Easy
	local w = E.JoinLogic({ "rare", "sword", "or", "axe", "not", "boe" })
	check(#w == 3 and w[2] == "sword|axe" and w[3] == "-boe", "JoinLogic: sword or axe, not boe")
	w = E.JoinLogic({ "not" })
	check(#w == 1 and w[1] == "not", "JoinLogic: a lone not stays a word")
	-- (review, 0.53.6) first, a "not" only before an everyday word or a filter: else a name's first word
	w = E.JoinLogic({ "no", "rest", "for", "the", "wicked" })
	check(#w == 5 and w[1] == "no" and w[2] == "rest", "JoinLogic: \"no rest for the wicked\" is a name: " .. table.concat(w, " "))
	w = E.JoinLogic({ "without", "cloth" })
	check(#w == 1 and w[1] == "-cloth", "JoinLogic: \"without cloth\" (an everyday word) still a not: " .. table.concat(w, " "))
	w = E.JoinLogic({ "not", "is:boe" })
	check(#w == 1 and w[1] == "-is:boe", "JoinLogic: before a filter still a not: " .. table.concat(w, " "))
	check(E.IsAdvancedWord("-q:poor") and E.IsAdvancedWord("boe|q:epic") and not E.IsAdvancedWord("-boe")
		and not E.IsAdvancedWord("sword|axe"), "Simple refuses key:value in - and | words, takes plain ones")
	check(E.ToAdvanced("rare sword or axe not boe") == "type:sword|type:axe -is:boe q:rare "
		or E.ToAdvanced("rare sword or axe not boe"):find("type:sword|type:axe", 1, true) and E.ToAdvanced("rare sword or axe not boe"):find("-is:boe", 1, true),
		"Alt+`: or / not become | and - filters (" .. E.ToAdvanced("rare sword or axe not boe") .. ")")
	found = names(UI:Search("@item is:boe|cloak"))
	check(found["Silver Ring"] and found["Wolf Cloak"] and not found["Gnoll Paw"], "is:boe|cloak: a plain part among filters")
	w = E.JoinLogic({ "rare", "sword", "or", "rare", "axe" })
	check(#w == 1 and w[1] == "rare&sword|rare&axe", "JoinLogic: rare sword or rare axe = two whole sides (" .. table.concat(w, " ") .. ")")
	w = E.JoinLogic({ "cheap", "rare", "sword", "or", "epic", "axe", "or", "blue", "mace" })
	check(#w == 2 and w[1] == "cheap" and w[2] == "rare&sword|epic&axe|blue&mace", "JoinLogic: a chain of two-word sides (" .. table.concat(w, " ") .. ")")
	w = E.JoinLogic({ "sword", "or", "not", "boe" })
	check(#w == 1 and w[1] == "sword|-boe", "JoinLogic: sword or not boe")
	check(E.ToAdvanced("rare sword or rare axe"):find("q:rare&type:sword|q:rare&type:axe", 1, true),
		"Alt+`: rare sword or rare axe (" .. E.ToAdvanced("rare sword or rare axe") .. ")")
	found = names(UI:Search("@item is:quest&gnoll|is:boe&silver"))
	check(found["Gnoll Paw"] and found["Silver Ring"] and not found["Bronze Band"] and not found["Wolf Cloak"], "a&b|c&d: both halves of either side")
	found = names(UI:Search("@item cloak|-is:soulbound"))
	check(found["Wolf Cloak"] and found["Linen Cloth"] and not found["Gnoll Paw"], "a piece's own -")
	ns.db.easyMode = nil
	found = names(UI:Search("cloak or gnoll"))
	check(found["Wolf Cloak"] and found["Gnoll Paw"] and not found["Linen Cloth"], "Simple: cloak or gnoll")
	found = names(UI:Search("ring without boe"))
	check(not found["Silver Ring"] and found["Bronze Band"], "Simple: ring without boe (the worn band counts as bound here)")
	found = names(UI:Search("cloth not linen"))
	check(found["Wolf Cloak"] and not found["Linen Cloth"], "Simple: cloth not linen (the cloak is cloth)")
	found = names(UI:Search("bound cloak or quest paw"))
	check(found["Wolf Cloak"] and found["Gnoll Paw"] and not found["Silver Ring"], "Simple: two whole sides of an or")
	found = names(UI:Search("boe ring or boe cloak"))
	check(found["Silver Ring"] and not found["Wolf Cloak"], "Simple: boe ring or boe cloak keeps boe on both sides (the cloak is bound)")
	ns.db.easyMode = false
	C_Item.GetItemInfo, C_Item.GetItemInfoInstant, C_Item.IsBound, _G.ItemLocation = base.info, base.instant, base.isBound, base.loc
	C_Container.GetContainerNumSlots, C_Container.GetContainerItemInfo = base.slots, base.get
	_G.GetInventoryItemLink, _G.GetInventorySlotInfo = base.link, base.slotInfo
	ns.providers.items._dirty = true
	if ns.providers.gear then ns.providers.gear._dirty = true end
	F.ClearCache()
end

do -- spells: is:ready (off cooldown, the GCD doesn't count), is:passive
	F.ClearCache()
	local baseCD, baseGCD, baseGT = C_Spell.GetSpellCooldown, _G.GetSpellCooldown, _G.GetTime
	local now = 1000
	_G.GetTime = function() return now end
	local CD = { [1] = { startTime = 0, duration = 0, isEnabled = true }, [2] = { startTime = 990, duration = 30, isEnabled = true },
		[3] = { startTime = 999.5, duration = 1.5, isEnabled = true }, [4] = { startTime = 950, duration = 30, isEnabled = true },
		[5] = { startTime = 0, duration = 0, isEnabled = false } }
	C_Spell.GetSpellCooldown = function(id) return CD[id] end
	local function sp(id, passive) return { kind = "spells", spellID = id, passive = passive } end
	check(P("is:ready")(sp(1)) and not P("is:ready")(sp(2)), "is:ready: off cooldown / on cooldown")
	check(P("is:ready")(sp(3)) and P("is:ready")(sp(4)), "is:ready: the global cooldown doesn't count; a cooldown run out does")
	check(not P("is:ready")(sp(5)) and not P("is:ready")(sp(1, true)), "is:ready: waiting to start, and passives, aren't ready")
	_G.issecretvalue = function(v) return v == "SECRET" end
	CD[6] = { startTime = "SECRET", duration = "SECRET", isEnabled = true }
	check(not P("is:ready")(sp(6)), "is:ready: a secret cooldown can't be judged")
	_G.issecretvalue = nil
	C_Spell.GetSpellCooldown = nil
	_G.GetSpellCooldown = function(id) if id == 1 then return 0, 0, 1 end return 990, 30, 1 end
	check(P("is:ready")(sp(1)) and not P("is:ready")(sp(2)), "is:ready: the older GetSpellCooldown too")
	local baseReady = C_QuestLog.ReadyForTurnIn
	C_QuestLog.ReadyForTurnIn = function(id) return id == 7 end
	check(P("is:ready")({ kind = "quests", questID = 7 }) and not P("is:ready")({ kind = "quests", questID = 8 }), "is:ready on quests: ready to turn in")
	C_QuestLog.ReadyForTurnIn = baseReady
	check(P("is:passive")(sp(1, true)) and not P("is:passive")(sp(1, false)) and not P("is:passive")({ passive = true }), "is:passive: passive spells")
	-- in a search
	local spells = ns.providers.spells
	local save = spells._entries
	local list = { { name = "Fireball", spellID = 1 }, { name = "Fire Blast", spellID = 2 }, { name = "Fire Mastery", spellID = 9, passive = true } }
	for _, e in ipairs(list) do e.kind = "spells"; e.kindLabel = "Spell"; e._lname = ns.Lower(e.name); e.key = e.name; e.freqKey = "spells:" .. e.name end
	spells._entries, spells._dirty = list, false
	_G.GetSpellCooldown = nil
	C_Spell.GetSpellCooldown = function(id) return CD[id] or { startTime = 0, duration = 0, isEnabled = true } end
	local found = names(UI:Search("@spell fire is:ready"))
	check(found["Fireball"] and not found["Fire Blast"] and not found["Fire Mastery"], "@spell fire is:ready")
	found = names(UI:Search("@spell fire is:passive"))
	check(found["Fire Mastery"] and not found["Fireball"], "@spell fire is:passive")
	spells._entries, spells._dirty = save, true
	C_Spell.GetSpellCooldown, _G.GetSpellCooldown, _G.GetTime = baseCD, baseGCD, baseGT
end

do -- currencies: is:capped
	F.ClearCache()
	local function cur(t) t.kind = "currency"; return t end
	check(P("is:capped")(cur({ quantity = 2000, maxQuantity = 2000 })) and not P("is:capped")(cur({ quantity = 10, maxQuantity = 2000 })), "is:capped: at the cap")
	check(not P("is:capped")(cur({ quantity = 500, maxQuantity = 0 })) and not P("is:capped")(cur({ quantity = 500 })), "is:capped: uncapped currencies never are")
	check(P("is:capped")(cur({ quantity = 100, maxQuantity = 0, quantityEarnedThisWeek = 50, maxWeeklyQuantity = 50 })), "is:capped: this week's cap reached")
	check(not P("is:capped")({ quantity = 5, maxQuantity = 5 }), "is:capped: only currencies")
	check(P("is:maxed")(cur({ quantity = 5, maxQuantity = 5 })), "is:maxed = is:capped")
end

do -- reputation: standing:
	F.ClearCache()
	local function rep(n) return { kind = "reputation", reaction = n } end
	check(P("standing:honored")(rep(6)) and not P("standing:honored")(rep(5)), "standing:honored")
	check(P("standing:honored+")(rep(8)) and P("standing:honored+")(rep(6)) and not P("standing:honored+")(rep(5)), "standing:honored+: honored or better")
	check(P("standing:<friendly")(rep(4)) and not P("standing:<friendly")(rep(5)), "standing:<friendly")
	check(P("standing:4-6")(rep(5)) and not P("standing:4-6")(rep(7)) and P("standing:friendly-revered")(rep(7)), "standing:4-6 and name ranges")
	check(F.Parse("standing:pals") == nil, "an unknown standing stays text")
	check(not P("standing:neutral")({ kind = "reputation", standing = "Good Friend" }) and not P("standing:4")({ reaction = 4 }),
		"factions without a standing (friendship, renown) and other rows are left out")
	-- the game's own names (another language)
	_G.FACTION_STANDING_LABEL6 = "Ehrfürchtig"
	F.ClearCache()
	check(P("standing:ehrfürchtig+")(rep(7)) and P("standing:honored")(rep(6)), "the game's own standing names, and English still")
	_G.FACTION_STANDING_LABEL6 = nil
	F.ClearCache()
	-- rows from the provider carry reaction
	local baseC, baseGT, baseFI, baseN = _G.C_Reputation, _G.GetText, _G.GetFactionInfo, _G.GetNumFactions
	_G.C_Reputation = {
		GetNumFactions = function() return 3 end,
		GetFactionDataByIndex = function(i)
			return ({ { name = "Stormwind", factionID = 72, reaction = 6, currentReactionThreshold = 9000, nextReactionThreshold = 21000, currentStanding = 12000 },
				{ name = "Darnassus", factionID = 69, reaction = 4, currentReactionThreshold = 0, nextReactionThreshold = 3000, currentStanding = 100 },
				{ name = "Valdrakken Accord", factionID = 2510, reaction = 4 } })[i]
		end,
		IsMajorFaction = function(id) return id == 2510 end,
	}
	ns.providers.reputation._dirty = true
	local byName = {}
	for _, e in ipairs(ns:GetEntries(ns.providers.reputation)) do byName[e.name] = e end
	check(byName.Stormwind and byName.Stormwind.reaction == 6 and byName.Darnassus.reaction == 4, "reputation rows carry their standing as a number")
	check(byName["Valdrakken Accord"] and byName["Valdrakken Accord"].reaction == nil, "renown factions have none")
	local found = names(UI:Search("@rep standing:honored+"))
	check(found.Stormwind and not found.Darnassus and not found["Valdrakken Accord"], "@rep standing:honored+")
	_G.C_Reputation, _G.GetText, _G.GetFactionInfo, _G.GetNumFactions = baseC, baseGT, baseFI, baseN
	ns.providers.reputation._dirty = true
end

do -- achievements: is:done / is:todo
	F.ClearCache()
	check(P("is:done")({ kind = "achievements", completed = true }) and not P("is:done")({ kind = "achievements", completed = false }), "is:done: completed achievements")
	check(P("is:todo")({ kind = "achievements", completed = false, progress = "3/10" }) and not P("is:todo")({ kind = "achievements", completed = true }), "is:todo: achievements not done")
	check(not P("is:done")({ kind = "achievements" }) and not P("is:todo")({ kind = "achievements" }), "achievements that don't say: left out")
	check(not P("is:done")({ completed = true }), "only achievement rows by completed")
end

do -- @npc sells:<item>: Questie's vendors per item
	F.ClearCache()
	local baseQ, baseL, baseLib, baseNF = _G.Questie, _G.QuestieLoader, _G.LibQuestieDB, ns.Integrations.NpcField
	local ITEMS = { [2320] = { name = "Coarse Thread", vendors = { 1, 2 } }, [6256] = { name = "Fishing Pole", vendors = { 3 } },
		[2901] = { name = "Mining Pick", vendors = { 2 } }, [6365] = { name = "Strong Fishing Pole", vendors = { 4 } },
		[7005] = { name = "Skinning Knife" } }
	local reads = 0
	local DB = { QueryItemSingle = function(id, f) reads = reads + 1; return ITEMS[id] and ITEMS[id][f] end, QueryNPCSingle = function() end }
	_G.Questie = { API = { isReady = true } }
	_G.QuestieLoader = { ImportModule = function(_, n) return n == "QuestieDB" and DB or nil end }
	_G.LibQuestieDB = { Item = { GetAllIds = function() return { 2320, 2901, 6256, 6365, 7005 } end } }
	local function npc(id) return { kind = "npc", key = id } end
	check(P("sells:coarse_thread")(npc(1)) and P("sells:coarse_thread")(npc(2)) and not P("sells:coarse_thread")(npc(3)), "sells:coarse_thread: its vendors")
	check(P("sells:fishing_pole")(npc(3)) and not P("sells:fishing_pole")(npc(4)), "sells: an exact name wins over longer ones")
	check(P("sells:pick")(npc(2)) and not P("sells:pick")(npc(1)), "sells: part of a name")
	check(P("sells:6365")(npc(4)) and not P("sells:6365")(npc(3)), "sells: by item id")
	check(not P("sells:nothing_like_it")(npc(1)) and not P("sells:skinning_knife")(npc(1)), "an unknown item, or one nobody sells: no NPC")
	check(not P("sells:coarse_thread")({ name = "not an NPC" }), "only NPC rows")
	local before = reads
	local f = P("sells:coarse_thread")
	for i = 1, 50 do f(npc(i)) end
	check(reads == before, "worked out once per value, not per row: " .. (reads - before) .. " reads")
	-- your own items by name: no scan of Questie's names
	F.ClearCache()
	local items = ns.providers.items
	local saveE = items._entries
	items._entries = { { itemID = 2901, name = "Mining Pick" } }
	reads = 0
	check(P("sells:mining_pick")(npc(2)) and reads == 1, "an item you carry: found by its name, only its vendors read (" .. reads .. ")")
	items._entries = saveE
	-- Questie not there: nothing passes, and it's asked again later
	F.ClearCache()
	_G.Questie = nil
	check(not P("sells:coarse_thread")(npc(1)), "no Questie: nothing passes")
	_G.Questie = { API = { isReady = true } }
	check(P("sells:coarse_thread")(npc(1)), "and once Questie is ready it does")
	check(F.Parse("sells:") == nil, "sells: needs a value")
	_G.Questie, _G.QuestieLoader, _G.LibQuestieDB, ns.Integrations.NpcField = baseQ, baseL, baseLib, baseNF
	F.ClearCache()
end

do -- Tab values and .filters
	local has = {}
	for _, v in ipairs(F.VALUES.is) do has[v] = true end
	check(has.quest and has.soulbound and has.boe and has.ready and has.passive and has.capped, "Tab offers the new is: values")
	check(#F.VALUES.standing == 8 and F.VALUES.standing[6] == "honored", "Tab offers the eight standings")
	local help = {}
	for _, h in ipairs(F.HELP) do help[#help + 1] = h[1] .. " " .. h[2] end
	help = table.concat(help, "\n")
	check(help:find("standing:", 1, true) and help:find("sells:", 1, true) and help:find("soulbound", 1, true) and help:find("capped", 1, true)
		and help:find("passive", 1, true), ".filters tells of them")
	-- (1.0.41, the player's ask) the newer ones too: rewards, can buy, tameable, pet abilities; Tab offers is:tameable
	check(help:find("is:reward", 1, true) and help:find("is:canbuy", 1, true) and help:find("is:tameable", 1, true) and help:find("is:ability", 1, true)
		and has.tameable and has.reward and has.canbuy and has.ability, ".filters tells of the rewards' and pets' filters")
	local simpleHelp = table.concat(ns.Easy.HelpLines(), "\n")
	check(simpleHelp:find("raid loot", 1, true) and simpleHelp:find("tameable cats", 1, true) and simpleHelp:find("argent dawn rewards", 1, true),
		"Simple mode's help tells of loot sources, rewards and pets")
	UI:Open("@rep standing:hon"); check(UI:AcceptCompletion() and UI.edit:GetText() == "@rep standing:honored ", "Tab: standing:hon -> standing:honored")
	UI:Hide()
end

do -- items whose names the game hasn't loaded yet (after login): left out, asked for, listed once they arrive
	local ns, UI, check = T.ns, T.UI, T.check
	local bag = _G.C_Container
	local real = { n = bag.GetContainerNumSlots, i = bag.GetContainerItemInfo, byid = C_Item.GetItemNameByID, req = C_Item.RequestLoadItemDataByID }
	local loaded, asked = false, {}
	local slots = {
		{ itemID = 6948, itemName = "Hearthstone", iconFileID = 1, stackCount = 1, quality = 1, hyperlink = "|cnIQ1:|Hitem:6948::::::::30:1491::75:::::::|h[Hearthstone]|h|r" },
		-- as the client gives it right after login: no name yet, an empty link text
		{ itemID = 20709, iconFileID = 1, stackCount = 3, quality = 1, hyperlink = "|cnIQ1:|Hitem:20709::::::::30:1491:::::::::|h[]|h|r" },
	}
	bag.GetContainerNumSlots = function(b) return b == 0 and #slots or 0 end
	bag.GetContainerItemInfo = function(b, s) return b == 0 and slots[s] or nil end
	C_Item.GetItemNameByID = function(id) if id == 20709 and loaded then return "Rumsey Rum Light" end end
	C_Item.RequestLoadItemDataByID = function(id) asked[#asked + 1] = id end
	ns.providers.items._dirty = true
	local rows = T.names(ns:GetEntries(ns.providers.items))
	local blank = false
	for _, e in ipairs(ns:GetEntries(ns.providers.items)) do if e.name == "" then blank = true end end
	check(rows.Hearthstone and not blank, "an item with no name yet makes no blank row (a row named \"\" matches no search)")
	check(asked[1] == 20709 and ns.ItemNames.wait.count == 1, "its name is asked for")
	-- the name arrives: the list is built again and it's found
	loaded = true
	slots[2].itemName, slots[2].hyperlink = "Rumsey Rum Light", "|cnIQ1:|Hitem:20709::::::::30:1491:::::::::|h[Rumsey Rum Light]|h|r"
	local f = ns.ItemNames.frame
	f.scripts.OnEvent(f, "GET_ITEM_INFO_RECEIVED", 20709, true)
	check(ns.ItemNames.wait.count == 0 and ns.providers.items._dirty, "once the name is in, the item list is built again")
	local r = UI:Search("rumsey")
	check(r[1] and r[1].name == "Rumsey Rum Light", "and the item is found: " .. tostring(r[1] and r[1].name))
	-- a name that loads already, through GetItemNameByID, needs no wait
	loaded = true
	slots[2].itemName, slots[2].hyperlink = nil, "|cnIQ1:|Hitem:20709::::::::30:1491:::::::::|h[]|h|r"
	ns.providers.items._dirty = true
	rows = T.names(ns:GetEntries(ns.providers.items))
	check(rows["Rumsey Rum Light"] and ns.ItemNames.wait.count == 0, "a name the game has (by id) is used straight away")
	bag.GetContainerNumSlots, bag.GetContainerItemInfo, C_Item.GetItemNameByID, C_Item.RequestLoadItemDataByID = real.n, real.i, real.byid, real.req
	ns.providers.items._dirty = true
end

do -- one bag slot the client answers oddly for can't drop the whole item list
	local ns, check = T.ns, T.check
	local bag = _G.C_Container
	local real = { n = bag.GetContainerNumSlots, i = bag.GetContainerItemInfo }
	local slots = {
		{ itemID = 6948, itemName = "Hearthstone", iconFileID = 1, stackCount = 1, quality = 1, hyperlink = "|Hitem:6948|h[Hearthstone]|h" },
		"boom",
		{ itemID = 1179, itemName = "Ice Cold Milk", iconFileID = 1, stackCount = 5, quality = 1, hyperlink = "|Hitem:1179|h[Ice Cold Milk]|h" },
	}
	bag.GetContainerNumSlots = function(b) return b == 0 and #slots or 0 end
	bag.GetContainerItemInfo = function(b, s)
		if b == 0 and slots[s] == "boom" then error("odd answer") end
		return b == 0 and slots[s] or nil
	end
	local mark = #T.log
	ns.providers.items._dirty = true
	local rows = T.names(ns:GetEntries(ns.providers.items))
	check(rows.Hearthstone and rows["Ice Cold Milk"] and not ns.providers.items._warned, "a slot that errors is skipped; the rest are listed")
	local traced = false
	local D = ns.Debug
	for _, r in ipairs(D and D.trace or {}) do if tostring(r.msg):find("1 failed (first: bag 0 slot 2", 1, true) then traced = true end end
	check(traced, "the failed slot is traced for .debug log")
	bag.GetContainerNumSlots, bag.GetContainerItemInfo = real.n, real.i
	ns.providers.items._dirty = true
end

do -- recipes: is:skillup (orange and yellow), is:orange/yellow/green/grey; "@profession is:skillup" searches recipes
	local api = C_TradeSkillUI
	local gri, base, ids, linked, guild, npc = api.GetRecipeInfo, api.GetBaseProfessionInfo, api.GetAllRecipeIDs, api.IsTradeSkillLinked, api.IsTradeSkillGuild, api.IsNPCCrafting
	api.GetBaseProfessionInfo = function() return { professionID = 171, professionName = "Alchemy" } end
	api.GetAllRecipeIDs = function() return { 11, 12, 13 } end
	api.IsTradeSkillLinked, api.IsTradeSkillGuild, api.IsNPCCrafting = nil, nil, nil
	local DIFF = { [11] = 0, [12] = 1, [13] = 3 } -- (Mana Well is a camp object: @camp)
	api.GetRecipeInfo = function(id)
		local i = gri(id)
		if type(i) ~= "table" then return i end
		local c = {}
		for k, v in pairs(i) do c[k] = v end
		c.relativeDifficulty = DIFF[id]
		if id == 13 then c.learned = true end
		return c
	end
	ns.Professions.Snapshot(); T.FlushAll()
	ns.providers.recipes._dirty = true
	local all = names(UI:Search("@recipe"))
	local found = names(UI:Search("@recipe is:skillup"))
	check(all["Elixir of Strength"] and all["Greater Mana Potion"], "the open profession's recipes are indexed")
	check(found["Elixir of Strength"] and not found["Greater Mana Potion"], "is:skillup: orange yes, grey no")
	found = names(UI:Search("@recipe is:grey"))
	check(found["Greater Mana Potion"] and not found["Elixir of Strength"], "is:grey")
	found = names(UI:Search("@recipe is:orange|yellow"))
	check(found["Elixir of Strength"] and not found["Greater Mana Potion"], "is:orange|yellow")
	found = names(UI:Search("@profession is:skillup"))
	check(found["Elixir of Strength"] and not found["Greater Mana Potion"], "@profession is:skillup lists the recipes")
	local e
	for _, r in ipairs(UI:Search("@recipe elixir of strength")) do if r.name == "Elixir of Strength" then e = r end end
	check(e and e.color == "|cffff8040", "recipes are coloured as the window colours them: " .. tostring(e and e.color))
	ns.db.easyMode = nil
	found = names(UI:Search("elixir skillup"))
	check(found["Elixir of Strength"], "Simple: skillup")
	found = names(UI:Search("mana skillup"))
	check(not found["Greater Mana Potion"], "Simple: skillup is strict (a grey recipe never comes back as the closest)")
	ns.db.easyMode = false
	api.GetRecipeInfo = gri
	ns.Professions.Snapshot(); T.FlushAll()
	api.GetBaseProfessionInfo, api.GetAllRecipeIDs, api.IsTradeSkillLinked, api.IsTradeSkillGuild, api.IsNPCCrafting = base, ids, linked, guild, npc
	ns.providers.recipes._dirty = true
end

do -- type: and stat: lowercase the game's words once (kept per item / per stat key): the same answers on every look
	F.ClearCache()
	local base = { info = C_Item.GetItemInfo, stats = C_Item.GetItemStats, mod = _G.ITEM_MOD_FROBNITZ_SHORT }
	C_Item.GetItemInfo = function(id)
		if id == 501 then return "Shiny Axe", "|Hitem:501|h", 2, 20, 15, "Weapon", "One-Handed Axes", 1, "INVTYPE_WEAPON" end
	end
	C_Item.GetItemStats = function() return { ITEM_MOD_FROBNITZ_SHORT = 3 } end
	_G.ITEM_MOD_FROBNITZ_SHORT = "Glimmer Power"
	local axe = { name = "Shiny Axe", itemID = 501 }
	for _ = 1, 2 do
		check(P("type:weapon")(axe) and P("type:one-handed_axes")(axe) and not P("type:armor")(axe), "type: by type or subtype, again")
		check(P("stat:glimmer")(axe) and P("stat:frobnitz")(axe) and not P("stat:wobble")(axe), "stat: a stat's shown name or its key, again")
	end
	F.ClearCache()
	_G.ITEM_MOD_FROBNITZ_SHORT = "Sparkle"
	check(P("stat:sparkle")(axe) and not P("stat:glimmer")(axe), "stat names read afresh after the caches are cleared")
	-- (1.0.86, review) .weights' stat words are stat: words too
	F.ClearCache()
	C_Item.GetItemStats = function() return { ITEM_MOD_HIT_SPELL_RATING_SHORT = 1, ITEM_MOD_FERAL_ATTACK_POWER_SHORT = 20 } end
	check(P("stat:spellhit")(axe) and P("stat:feralap")(axe) and not P("stat:spellcrit")(axe) and not P("stat:blockvalue")(axe),
		"stat:spellhit, stat:feralap: .weights' words")
	C_Item.GetItemInfo, C_Item.GetItemStats, _G.ITEM_MOD_FROBNITZ_SHORT = base.info, base.stats, base.mod
	F.ClearCache()
end

-- PvP NPCs (0.43.5): battlemasters and honor/battleground vendors, explicitly
do
	local F, E = ns.Filters, ns.Easy
	local bm = { kind = "npc", key = 900001, sub = "Warsong Gulch Battlemaster", name = "Aethalas" }
	local qm = { kind = "npc", key = 900002, sub = "Officer Accessories Quartermaster", name = "Master Sergeant Biggins" }
	local so = { kind = "npc", key = 900003, sub = "Stormpike Supply Officer", name = "Gaelden Hammersmith" }
	local cloth = { kind = "npc", key = 900004, sub = "Alliance Cloth Quartermaster", name = "Clavicus" }
	local plain = { kind = "npc", key = 900005, sub = "Weaponsmith", name = "Battle Axe Bob" }
	local isbm, ispv, ispvp = F.Parse("is:battlemaster"), F.Parse("is:pvpvendor"), F.Parse("is:pvp")
	check(isbm(bm) and not isbm(qm) and not isbm(plain), "is:battlemaster: battlemasters only")
	check(ispv(qm) and ispv(so) and not ispv(cloth) and not ispv(bm) and not ispv(plain), "is:pvpvendor: honor and battleground vendors")
	check(ispvp(bm) and ispvp(qm) and not ispvp(plain), "is:pvp: either")
	local was = ns.db.easyMode
	ns.db.easyMode = true
	check(E.ToAdvanced("nearby battlemaster") == "@npc is:battlemaster faction:friendly sort:distance ",
		"nearby battlemaster -> friendly battlemasters: " .. E.ToAdvanced("nearby battlemaster"))
	check(E.ToAdvanced("nearest pvp vendor") == "@npc is:pvpvendor faction:friendly sort:distance "
		and E.ToAdvanced("nearest honor vendor") == "@npc is:pvpvendor faction:friendly sort:distance ",
		"pvp / honor vendor -> is:pvpvendor: " .. E.ToAdvanced("nearest pvp vendor"))
	check(E.HARD_WORDS.battlemaster and E.HARD_WORDS["pvp vendor"] and not E.HARD_WORDS.pvp, "battlemaster and pvp vendor are strict; pvp alone stays soft (pvp trinket)")
	ns.db.easyMode = was
end

-- is:upgrade weighs stats for your class (0.43.8): an item level near yours isn't enough
do
	local F = ns.Filters
	F.ClearCache()
	local save = { info = C_Item.GetItemInfo, stats = C_Item.GetItemStats, level = _G.UnitLevel, inv = _G.GetInventoryItemLink,
		can = C_PlayerInfo.CanUseItem, det = C_Item.GetDetailedItemLevelInfo, class = _G.UnitClass, inst = C_Item.GetItemInfoInstant,
		invId = _G.GetInventoryItemID }
	local ITEMS = {
		[1] = { "Worn Gauntlets", "|Hitem:1|h", 2, 20, 15, "Armor", "Mail", 1, "INVTYPE_HAND" },
		[2] = { "Gauntlets of the Bear", "|Hitem:2|h", 2, 21, 15, "Armor", "Mail", 1, "INVTYPE_HAND" }, -- higher ilvl, worse stats
		[3] = { "Gauntlets of Strength", "|Hitem:3|h", 2, 19, 15, "Armor", "Mail", 1, "INVTYPE_HAND" }, -- lower ilvl, better
		[4] = { "Gauntlets of the Owl", "|Hitem:4|h", 2, 24, 15, "Armor", "Mail", 1, "INVTYPE_HAND" }, -- caster stats
		[5] = { "Plain Ring", "|Hitem:5|h", 2, 18, 15, "Armor", "Miscellaneous", 1, "INVTYPE_FINGER" },
		[6] = { "Better Ring", "|Hitem:6|h", 2, 19, 15, "Armor", "Miscellaneous", 1, "INVTYPE_FINGER" },
		[7] = { "Good Ring", "|Hitem:7|h", 2, 25, 15, "Armor", "Miscellaneous", 1, "INVTYPE_FINGER" },
		[8] = { "Old Trinket", "|Hitem:8|h", 2, 20, 15, "Armor", "Miscellaneous", 1, "INVTYPE_TRINKET" },
		[9] = { "New Trinket", "|Hitem:9|h", 2, 22, 15, "Armor", "Miscellaneous", 1, "INVTYPE_TRINKET" },
		[10] = { "Big Axe", "|Hitem:10|h", 2, 22, 15, "Weapon", "Two-Handed Axes", 1, "INVTYPE_2HWEAPON" },
		[11] = { "Sword", "|Hitem:11|h", 2, 20, 15, "Weapon", "One-Handed Swords", 1, "INVTYPE_WEAPONMAINHAND" },
		[12] = { "Shield", "|Hitem:12|h", 2, 20, 15, "Armor", "Shields", 1, "INVTYPE_SHIELD" },
		[14] = { "Helm of Strength", "|Hitem:14|h", 2, 5, 1, "Armor", "Mail", 1, "INVTYPE_HEAD" }, -- +1 str, ilvl 5
		[15] = { "Plain Helm", "|Hitem:15|h", 1, 25, 15, "Armor", "Mail", 1, "INVTYPE_HEAD" }, -- worn: no stats to weigh
		[16] = { "Dull Dagger", "|Hitem:16|h", 2, 18, 15, "Weapon", "Daggers", 1, "INVTYPE_WEAPON" },
	}
	local STATS = {
		[1] = { ITEM_MOD_STRENGTH_SHORT = 4, RESISTANCE0_NAME = 100 },
		[2] = { ITEM_MOD_STAMINA_SHORT = 3, RESISTANCE0_NAME = 105 },
		[3] = { ITEM_MOD_STRENGTH_SHORT = 7, RESISTANCE0_NAME = 95 },
		[4] = { ITEM_MOD_INTELLECT_SHORT = 6, ITEM_MOD_SPIRIT_SHORT = 6, RESISTANCE0_NAME = 110 },
		[5] = { ITEM_MOD_STRENGTH_SHORT = 2 }, [6] = { ITEM_MOD_STRENGTH_SHORT = 5 }, [7] = { ITEM_MOD_STRENGTH_SHORT = 1 },
		[10] = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 12, ITEM_MOD_STRENGTH_SHORT = 2 }, -- (38: over the sword, 36, not sword + shield, ~46)
		[11] = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 12 }, [12] = { RESISTANCE0_NAME = 400, ITEM_MOD_STAMINA_SHORT = 3 },
		[14] = { ITEM_MOD_STRENGTH_SHORT = 1 }, [15] = {}, [16] = { ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 5 },
	}
	local idOf = function(x) return tonumber(tostring(x):match("item:(%d+)")) or tonumber(x) end
	C_Item.GetItemInfo = function(id) local t = ITEMS[idOf(id) or 0] if t then return unpack(t) end end
	C_Item.GetItemStats = function(link) return STATS[idOf(link)] or {} end
	C_Item.GetDetailedItemLevelInfo = function(link) local t = ITEMS[idOf(link)] return t and t[4] end
	C_Item.GetItemInfoInstant = function(id) local t = ITEMS[idOf(id)] return idOf(id), t and t[6], t and t[7], t and t[9] end
	_G.UnitLevel = function() return 20 end
	_G.UnitClass = function() return "Warrior", "WARRIOR", 1 end
	C_PlayerInfo.CanUseItem = function() return true end
	local wear = { [1] = 15, [10] = 1, [11] = 5, [12] = 7, [13] = 8, [16] = 11, [17] = 12 }
	_G.GetInventoryItemLink = function(_, slot) local id = wear[slot] if id then return "|Hitem:" .. id .. "|h[x]|h" end end
	_G.GetInventoryItemID = function(_, slot) return wear[slot] end
	local fit = F.GearFit()
	local function up(id) return fit({ itemID = id }) end
	check(not up(2), "upgrades: a higher item level with worse stats for you isn't one")
	check(up(3), "upgrades: better stats for you at a lower item level is one")
	check(not up(4), "upgrades: a caster's gloves aren't a warrior's upgrade")
	check(up(6) and not up(7), "rings: against the weaker of the two you wear")
	check(up(9), "trinkets with no stats to weigh: a higher item level")
	check(not up(14), "worn gear with no stats to weigh: item levels compared, not any stat over nothing (0.44.10)")
	check(not up(10), "a two-hander against main hand and shield together (not just the sword)")
	STATS[10][ITEM_MOD_STRENGTH_SHORT or "ITEM_MOD_STRENGTH_SHORT"] = 30
	F.ClearStats()
	fit = F.GearFit()
	check(fit({ itemID = 10 }), "a two-hander better than both hands together is one")
	_G.UnitClass = function() return "Mage", "MAGE", 8 end
	F.ClearStats()
	fit = F.GearFit()
	check(fit({ itemID = 4 }) and not fit({ itemID = 3 }), "a mage: the caster's gloves, not the strength ones")
	-- (0.50.7, review) a one-hander, the off hand empty: against the main hand for a class that can't dual-wield
	local dw = _G.CanDualWield
	wear[17] = nil
	_G.CanDualWield = function() return false end
	F.ClearStats()
	fit = F.GearFit()
	check(not fit({ itemID = 16 }), "can't dual-wield: a weaker one-hander isn't an upgrade for the empty off hand")
	_G.CanDualWield = function() return true end
	F.ClearStats()
	fit = F.GearFit()
	check(fit({ itemID = 16 }), "can dual-wield: the empty off hand takes it")
	_G.CanDualWield, wear[17] = dw, 12
	C_Item.GetItemInfo, C_Item.GetItemStats, _G.UnitLevel, _G.GetInventoryItemLink = save.info, save.stats, save.level, save.inv
	C_PlayerInfo.CanUseItem, C_Item.GetDetailedItemLevelInfo, _G.UnitClass, C_Item.GetItemInfoInstant = save.can, save.det, save.class, save.inst
	_G.GetInventoryItemID = save.invId
	F.ClearCache()
end

-- (0.49.2, review C1) a "not" before a word in any language ("-малое", "!épée", Simple mode's "not малое"): %a is only
-- a-z, so those were search words and close spellings listed the very word to leave out; stat: in the game's language
do
	local saved = { providers = ns.providers, order = ns.providerOrder, easy = ns.db.easyMode, info = C_Item.GetItemInfo,
		stats = C_Item.GetItemStats, mod = _G.ITEM_MOD_STAMINA_SHORT, cat = UI.category }
	local ok, err = pcall(function()
		ns.providers, ns.providerOrder = {}, {}
		local function Rows(list)
			return function()
				local out = {}
				for i, r in ipairs(list) do local e = {} for k, v in pairs(r) do e[k] = v end e.key = i out[i] = e end
				return out
			end
		end
		ns:RegisterProvider("items", { label = "Item", aliases = { "item" }, collect = Rows({
			{ name = "Малое зелье лечения", itemID = 9001 }, { name = "Большое зелье лечения", itemID = 9002 },
			{ name = "Épée longue", itemID = 9003 }, { name = "Hache", itemID = 9004 } }) })
		UI.lastScan, UI.lastExtra, UI.category, UI.categoryAuto = nil, nil, nil, nil
		ns.db.easyMode = false
		check(F.Parse("-малое") and F.Parse("!épée") and F.Parse("hache|-épée") and F.Parse("-30") == nil,
			"-word / !word in any language is a \"not\" (-30 stays a range word)")
		local r = names(UI:Search("зелье -малое"))
		check(r["Большое зелье лечения"] and not r["Малое зелье лечения"], "зелье -малое: the one left out isn't listed")
		r = names(UI:Search("@item -épée"))
		check(r.Hache and not r["Épée longue"], "@item -épée: Épée longue left out")
		check(UI.FuzzyPlain("зелье -малое hache|épée") == "зелье ", "fuzzy finding keeps only the plain words: "
			.. UI.FuzzyPlain("зелье -малое hache|épée"))
		ns.db.easyMode = true
		UI.lastScan, UI.lastExtra, UI.category, UI.categoryAuto = nil, nil, nil, nil
		r = names(UI:Search("зелье not малое"))
		check(r["Большое зелье лечения"] and not r["Малое зелье лечения"], "Simple: зелье not малое")
		local w = { "rare", "sword", "or", "axe", "-малое" }
		ns.Easy.JoinLogic(w)
		check(table.concat(w, " ") == "rare sword|axe -малое", "Simple: a \"not\" after an \"or\" side ends it: " .. table.concat(w, " "))
		ns.db.easyMode = false
		-- stat: by the game's own name of it
		F.ClearCache()
		_G.ITEM_MOD_STAMINA_SHORT = "Выносливость"
		C_Item.GetItemInfo = function(id) if id == 9001 then return "Малое зелье лечения", "|Hitem:9001|h", 2, 20, 15, "Armor", "Cloth", 1, "INVTYPE_CLOAK" end end
		C_Item.GetItemStats = function() return { ITEM_MOD_STAMINA_SHORT = 5 } end
		local sf, sg = F.Parse("stat:выносливость"), F.Parse("stat:выносливость>=6")
		check(sf and sf({ itemID = 9001 }) and sg and not sg({ itemID = 9001 }), "stat:выносливость (and with a number) parses and judges")
	end)
	ns.providers, ns.providerOrder, ns.db.easyMode = saved.providers, saved.order, saved.easy
	C_Item.GetItemInfo, C_Item.GetItemStats, _G.ITEM_MOD_STAMINA_SHORT = saved.info, saved.stats, saved.mod
	ns:AliasesChanged()
	UI.lastScan, UI.lastExtra, UI.category, UI.categoryAuto = nil, nil, saved.cat, nil
	F.ClearCache()
	check(ok, "the any-language \"not\" block ran: " .. tostring(err))
end

-- (0.49.2, review C5) stat: on items with a random suffix: each copy's own stats (its link), kept apart from the base
-- item's; under the item id alone every copy got whichever was read first ("of the Monkey" and "of the Bear" both had
-- agility, or neither once AtlasLoot's base row was read first)
do
	local saved = { providers = ns.providers, order = ns.providerOrder, info = C_Item.GetItemInfo, stats = C_Item.GetItemStats }
	local ok, err = pcall(function()
		C_Item.GetItemInfo = function(id)
			if id == 9778 then return "Bandit Cloak", "|Hitem:9778|h[Bandit Cloak]|h", 2, 20, 15, "Armor", "Cloth", 1, "INVTYPE_CLOAK" end
		end
		C_Item.GetItemStats = function(link)
			if link:find("Bear", 1, true) then return { ITEM_MOD_STAMINA_SHORT = 5, ITEM_MOD_STRENGTH_SHORT = 5 } end
			if link:find("Monkey", 1, true) then return { ITEM_MOD_AGILITY_SHORT = 5, ITEM_MOD_STAMINA_SHORT = 1 } end
			return { RESISTANCE0_NAME = 20 }
		end
		ns.providers, ns.providerOrder = {}, {}
		local function Rows(list)
			return function()
				local out = {}
				for i, r in ipairs(list) do local e = {} for k, v in pairs(r) do e[k] = v end e.key = i out[i] = e end
				return out
			end
		end
		ns:RegisterProvider("items", { label = "Item", aliases = { "item" }, collect = Rows({
			{ name = "Bandit Cloak of the Monkey", itemID = 9778, link = "|cff1eff00|Hitem:9778::::::588:12345|h[Bandit Cloak of the Monkey]|h|r" },
			{ name = "Bandit Cloak of the Bear", itemID = 9778, link = "|cff1eff00|Hitem:9778::::::1100|h[Bandit Cloak of the Bear]|h|r" } }) })
		ns:RegisterProvider("loot", { label = "Loot", aliases = { "loot" }, explicit = true, collect = Rows({
			{ name = "Bandit Cloak", itemID = 9778, link = "item:9778" } }) })
		local function List(q) local t = {} for _, e in ipairs(UI:Search(q)) do t[#t + 1] = e.name end table.sort(t) return table.concat(t, ", ") end
		for _, lootFirst in ipairs({ false, true }) do
			F.ClearCache()
			UI.lastScan = nil
			if lootFirst then check(List("@loot stat:stamina") == "", "the base item (AtlasLoot's row) has no stamina") end
			UI.lastScan = nil
			local agi, str = List("@item stat:agility"), List("@item stat:strength")
			check(agi == "Bandit Cloak of the Monkey" and str == "Bandit Cloak of the Bear", "each copy its own stats"
				.. (lootFirst and " (the base item read first)" or "") .. ": agility " .. agi .. " / strength " .. str)
		end
	end)
	ns.providers, ns.providerOrder = saved.providers, saved.order
	C_Item.GetItemInfo, C_Item.GetItemStats = saved.info, saved.stats
	ns:AliasesChanged()
	UI.lastScan, UI.lastExtra = nil, nil
	F.ClearCache()
	check(ok, "the random suffix stats block ran: " .. tostring(err))
end

-- (0.49.2, review C11) Tab offers is:learned after "@profession is:": the recipes are searched too, as for is:skillup
-- ("@profession is:learned" listed nothing)
do
	local saved = { providers = ns.providers, order = ns.providerOrder }
	local ok, err = pcall(function()
		ns.providers, ns.providerOrder = {}, {}
		local function Rows(list)
			return function()
				local out = {}
				for i, r in ipairs(list) do local e = {} for k, v in pairs(r) do e[k] = v end e.key = i out[i] = e end
				return out
			end
		end
		ns:RegisterProvider("professions", { label = "Profession", aliases = { "profession" }, collect = Rows({ { name = "Blacksmithing" } }) })
		ns:RegisterProvider("recipes", { label = "Recipe", aliases = { "recipe" }, collect = Rows({
			{ name = "Copper Chain Belt", recipeID = 2661, difficulty = 0 } }) })
		UI.lastScan = nil
		local offered = false
		for _, v in ipairs(F.ValuesFor("is", "@profession") or {}) do if v == "learned" then offered = true end end
		check(offered, "Tab offers is:learned after @profession")
		check(names(UI:Search("@profession is:learned"))["Copper Chain Belt"] and names(UI:Search("@profession is:known"))["Copper Chain Belt"],
			"@profession is:learned / is:known: your recipes")
	end)
	ns.providers, ns.providerOrder = saved.providers, saved.order
	ns:AliasesChanged()
	UI.lastScan, UI.lastExtra = nil, nil
	check(ok, "the @profession is:learned block ran: " .. tostring(err))
end

-- (0.49.2, review G13) .filters names every list a key works on (F.APPLIES): near:, faction: and sort:distance named only
-- Questie's NPCs, on: only @stored; Tab offers missing:'s consumables too
do
	local help = {}
	for _, h in ipairs(F.HELP) do help[h[1]] = h[2] end
	local KIND = { npc = "@npc", mailbox = "@mailbox", forge = "@forge", anvil = "@anvil", cookingfire = "@cookingfire", moonwell = "@moonwell", footlocker = "@footlocker", dungeon = "@dungeon", raid = "@raid", flight = "@flight" }
	local SAID = { npc = "NPCs", mailbox = "mailboxes", forge = "forges", anvil = "anvils", cookingfire = "cooking fires", moonwell = "moonwells", footlocker = "footlockers", dungeon = "dungeon", raid = "raid", flight = "flight paths" }
	local missed = {}
	for _, id in ipairs(F.APPLIES.near["*"]) do if not help["near:500"]:find(KIND[id], 1, true) then missed[#missed + 1] = "near:" .. id end end
	for _, id in ipairs(F.APPLIES.faction["*"]) do if not help["faction:horde"]:find(KIND[id], 1, true) then missed[#missed + 1] = "faction:" .. id end end
	for _, id in ipairs(F.APPLIES.sort.distance) do if not help["sort:distance"]:find(SAID[id], 1, true) then missed[#missed + 1] = "sort:" .. id end end
	for _, w in ipairs({ "@stored", "@mail", "@lockout", "@auction" }) do if not help["on:name"]:find(w, 1, true) then missed[#missed + 1] = "on:" .. w end end
	check(#missed == 0, ".filters names every list near:, faction:, sort:distance and on: work on; missing: " .. table.concat(missed, ", "))
	local offered = {}
	for _, v in ipairs(F.VALUES.missing) do offered[v] = F.Parse("missing:" .. v) ~= nil end
	check(offered.consumables and offered.food and offered.elixir, "Tab offers missing:consumables, food, elixir (and they parse)")
end
