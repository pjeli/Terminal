local ns = select(2, ...)
local L = ns.L
local H = ns.Highlight

-- Profession recipe index.
--
-- The profession UI only exposes recipes while a profession window is open, so we
-- snapshot them whenever one opens (and at login, or on demand from the "Index my recipes" result) and keep the result
-- in saved variables, per character. Searching then works any time, window open or not.
--
-- Forever quirks this copes with:
--  * GetProfessions returns prof1, prof2, first aid, fishing, cooking (with gaps).
--  * The open window's own profession info can come back without a name or with id 0,
--    so the profession is worked out from its recipes' skill line and matched against
--    the player's list instead.
--  * Some returns can be "secret" values, which addon code must not compare.

local P = {}
ns.Professions = P

local function TS() return _G.C_TradeSkillUI end

local Secret, Lower = ns.Secret, ns.Lower -- (Util.lua, Locale.lua: names are compared in every client language)

----------------------------------------------------------------------
-- Storage
----------------------------------------------------------------------

--- The character's own key: its GUID. Name-Realm wasn't unique: characters with the same name
--- on this client's connected realms all report the same realm name, so they shared one index
--- (a Paladin without Fishing was offered his namesake's Fish Bowl).
local function CharKey()
	local g = UnitGUID and UnitGUID("player")
	if type(g) == "string" and g ~= "" and not Secret(g) then return g end
	return (ns.CharacterName() or "?") .. "-" .. (ns.Str(GetRealmName and GetRealmName()) or "?")
end

local cleaned
local function Store()
	local db = ns.db
	if not db then return nil end
	db.recipes = db.recipes or {}
	local k = CharKey()
	if not cleaned and k:find("^Player%-") then
		-- indexes saved under Name-Realm mix characters of the same name: dropped (each character
		-- indexes its own professions again as their windows open, or from "Index my recipes")
		cleaned = true
		for key in pairs(db.recipes) do
			if type(key) == "string" and not key:find("^Player%-") then db.recipes[key] = nil end
		end
	end
	db.recipes[k] = db.recipes[k] or {}
	return db.recipes[k]
end
P.CharKey = CharKey
P.Store = Store

-- recipes and camp objects come from the index; the professions list doesn't (its own events
-- and skill changes refresh it)
local FROM_INDEX = { "recipes", "camp", "missing" }
function P.MarkDirty(ids)
	for _, id in ipairs(ids or FROM_INDEX) do ns:Changed(id) end
end

----------------------------------------------------------------------
-- The player's professions (primary and secondary)
----------------------------------------------------------------------

--- Returns the list, and whether it was read completely (no secret values in the way).
function P.PlayerProfessions()
	local out, complete = {}, true
	if not (GetProfessions and GetProfessionInfo) then return out, false end
	local slots = { GetProfessions() }
	for i = 1, 8 do
		local idx = slots[i]
		if idx ~= nil then
			if Secret(idx) then
				complete = false
			else
				local name, icon, rank, maxRank, numSpells, spellOffset, skillLine = GetProfessionInfo(idx)
				if Secret(name) or Secret(skillLine) or Secret(rank) or Secret(maxRank) then
					complete = false
				elseif type(name) == "string" and name ~= "" then
					out[#out + 1] = {
						name = name, icon = icon,
						rank = tonumber(rank) or 0, maxRank = tonumber(maxRank) or 0,
						skillLine = skillLine,
						numSpells = tonumber(numSpells), spellOffset = tonumber(spellOffset),
					}
				end
			end
		end
	end
	return out, complete
end

--- The player's spellbook bank (read when asked, as each caller did).
local function PlayerBank()
	return Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
end

--- Profession spells that open a crafting window of their own: Smelting for miners, and
--- Forever's like (skinners' tanning and so on). Same test the game's spellbook uses:
--- C_TradeSkillUI.CanTradeSkillShowCraftingUI(spellID). Opened by casting the spell.
P.tradeSpellNames = {}
-- (kept until the spellbook or the skill lines change: every rebuild of the professions list, which plain searches
-- read, went through the whole spellbook asking each spell)
local tradeKept
function P.ForgetTradeSpells() tradeKept = nil end
do
	local f = CreateFrame("Frame")
	for _, ev in ipairs({ "SPELLS_CHANGED", "SKILL_LINES_CHANGED", "LEARNED_SPELL_IN_TAB" }) do pcall(f.RegisterEvent, f, ev) end
	f:SetScript("OnEvent", function() tradeKept = nil end)
	P.tradeFrame = f -- (tests)
end
function P.TradeSpells()
	if tradeKept then return tradeKept end
	local out, seen = {}, {}
	local api = TS()
	if not (api and api.CanTradeSkillShowCraftingUI and C_SpellBook and C_SpellBook.GetSpellBookItemInfo) then return out end
	local bank = PlayerBank()
	local profs = P.PlayerProfessions()
	local profNames = {}
	for _, pr in ipairs(profs) do profNames[Lower(pr.name)] = true end
	local function consider(slot, parent)
		local ok, info = pcall(C_SpellBook.GetSpellBookItemInfo, slot, bank)
		if not ok or type(info) ~= "table" then return end
		local id = info.spellID or info.actionID
		if not id or Secret(id) or seen[id] then return end
		seen[id] = true
		local okC, can = pcall(api.CanTradeSkillShowCraftingUI, id)
		if not (okC and not Secret(can) and can == true) then return end
		local name = info.name
		if (type(name) ~= "string" or name == "") and C_Spell and C_Spell.GetSpellName then name = C_Spell.GetSpellName(id) end
		-- the profession's own spell (Cooking, First Aid) is already listed as the profession
		if type(name) == "string" and name ~= "" and not profNames[Lower(name)] then
			out[#out + 1] = { spellID = id, name = name, icon = info.iconID, parent = parent }
			P.tradeSpellNames[Lower(name)] = true
		end
	end
	for _, pr in ipairs(profs) do
		if pr.spellOffset then
			for slot = pr.spellOffset + 1, pr.spellOffset + math.max(pr.numSpells or 0, 1) do consider(slot, pr.name) end
		end
	end
	if C_SpellBook.GetNumSpellBookSkillLines then -- anywhere else in the book
		for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
			local li = C_SpellBook.GetSpellBookSkillLineInfo(line)
			if type(li) == "table" and li.itemIndexOffset then
				for slot = li.itemIndexOffset + 1, li.itemIndexOffset + (li.numSpellBookItems or 0) do consider(slot, nil) end
			end
		end
	end
	tradeKept = out
	return out
end

--- lowercase recipe name -> { r = recipe, pdata = profession data, profID = key }
function P.NameIndex()
	local idx = {}
	for profID, pdata in pairs(Store() or {}) do
		for _, r in ipairs(pdata.list or {}) do
			-- older saved data may still hold unlearned recipes: never offer those
			if r.learned ~= false then
				local key = Lower(r.name)
				-- the same recipe can be indexed under two windows (Fish Bowl: under Fishing
				-- and under Bait and Tackle); prefer the one a spell can open
				local cur = idx[key]
				if not cur or (not cur.pdata.spell and pdata.spell) then
					idx[key] = { r = r, pdata = pdata, profID = profID }
				end
			end
		end
	end
	return idx
end

--- Index entry for a player profession, by skill line or name.
function P.FindIndexed(pr)
	local lname = Lower(pr.name)
	for key, pdata in pairs(Store() or {}) do
		if (pr.skillLine and (pdata.skillLine == pr.skillLine or key == pr.skillLine))
			or (pdata.name and Lower(pdata.name) == lname) then
			return pdata, key
		end
	end
end

--- Opening a profession window from addon code is a protected action on Forever (the game
--- answers with ADDON_ACTION_BLOCKED and "Interface action failed because of an AddOn").
--- Direct calls are therefore a last resort: tried at most until the game blocks one, then
--- never again (remembered in the saved variables). Returns true if the call went through.
function P.DirectOpen(skillLine)
	local api = TS()
	local db = ns.db
	if not (api and api.OpenTradeSkill and skillLine) then return false end
	if db and db.noDirectOpen then return false end
	local D = ns.Debug
	local before = D and D.count or 0
	ns:Trace("DIRECT OpenTradeSkill(" .. tostring(skillLine) .. ")")
	local ok = pcall(api.OpenTradeSkill, skillLine)
	if D and D.count > before then
		if db then db.noDirectOpen = true end
		return false
	end
	if ok and db and db.noDirectOpen == nil then db.noDirectOpen = false end -- seen to work
	return ok
end

P.Guarded = ns.Guarded -- (Debug.lua: any protected call, tried until the game blocks it once; asked through here too)

--- The spell that opens this profession's crafting window, when casting it does (Cooking,
--- First Aid, Blacksmithing...). Casting is done by the game on Enter (see Secure.lua).
--- Not for professions like Fishing, whose spell does something else.
function P.OpenSpell(name)
	local api = TS()
	if not (name and api and api.CanTradeSkillShowCraftingUI and C_Spell and C_Spell.GetSpellInfo) then return nil end
	local ok, info = pcall(C_Spell.GetSpellInfo, name)
	local id = ok and type(info) == "table" and info.spellID
	if not id or Secret(id) then return nil end
	local ok2, can = pcall(api.CanTradeSkillShowCraftingUI, id)
	if ok2 and can == true then return name end
end

--- The spell that opens a profession's window when it isn't named like the profession (Herbalism's own
--- spell on this client): among the profession's spellbook entries (GetProfessionInfo's spell offset), the
--- one the game says shows a crafting window, the rule the game's own profession book goes by. Its name, or nil.
function P.OpenerSpell(skillLine, name)
	local api = TS()
	if not (api and api.CanTradeSkillShowCraftingUI and C_SpellBook and C_SpellBook.GetSpellBookItemInfo) then return nil end
	local lname = type(name) == "string" and Lower(name) or nil
	for _, pr in ipairs((P.PlayerProfessions())) do
		if pr.spellOffset and ((skillLine and pr.skillLine == skillLine) or (lname and Lower(pr.name) == lname)) then
			local named -- (its entry named like it: what the game's profession book casts when the test says no)
			local spells = P.ProfessionSpells(pr)
			for _, sp in ipairs(spells) do
				if sp.canShow then
					ns:Trace(("professions: %s's window opens with %s"):format(pr.name, sp.name))
					return sp.name
				end
				if not named and not sp.passive and Lower(sp.name) == Lower(pr.name) then named = sp.name end
			end
			-- gathering professions given a window on this client (Herbalism): the game may still say its
			-- spell shows no crafting window
			if named then
				ns:Trace(("professions: %s: no entry says it opens a window; using its own %s"):format(pr.name, named))
				return named
			end
			-- else its one active entry that isn't a minimap tracking spell (Herbalism: Find Herbs tracks,
			-- Gardening opens the window)
			local tracking, left = P.TrackingSpells(), {}
			for _, sp in ipairs(spells) do
				if not sp.passive and not tracking[sp.id] then left[#left + 1] = sp end
			end
			if #left == 1 then
				ns:Trace(("professions: %s: its one entry that isn't tracking, %s, opens it"):format(pr.name, left[1].name))
				return left[1].name
			end
		end
	end
end

--- The spells in the minimap's tracking menu (Find Herbs, Find Minerals...), as a set of spell ids.
function P.TrackingSpells()
	local set = {}
	local M = C_Minimap
	if not (M and M.GetNumTrackingTypes and M.GetTrackingInfo) then return set end
	local okN, n = pcall(M.GetNumTrackingTypes)
	for i = 1, (okN and tonumber(n) or 0) do
		local ok, a, _, _, _, _, f = pcall(M.GetTrackingInfo, i)
		local id = ok and (type(a) == "table" and a.spellID or f)
		if type(id) == "number" and not Secret(id) then set[id] = true end
	end
	return set
end

--- A profession's spellbook entries: { name, id, canShow (opens a crafting window, says the game), passive }.
function P.ProfessionSpells(pr)
	local out = {}
	local api = TS()
	if not (pr and pr.spellOffset and C_SpellBook and C_SpellBook.GetSpellBookItemInfo) then return out end
	local bank = PlayerBank()
	for slot = pr.spellOffset + 1, pr.spellOffset + math.max(pr.numSpells or 0, 1) do
		local ok, info = pcall(C_SpellBook.GetSpellBookItemInfo, slot, bank)
		local id = ok and type(info) == "table" and (info.spellID or info.actionID)
		if id and not Secret(id) then
			local n = info.name
			if (type(n) ~= "string" or n == "") and C_Spell and C_Spell.GetSpellName then n = C_Spell.GetSpellName(id) end
			if type(n) == "string" and n ~= "" and not Secret(n) then
				local can = false
				if api and api.CanTradeSkillShowCraftingUI then
					local okC, c = pcall(api.CanTradeSkillShowCraftingUI, id)
					can = okC and not Secret(c) and c == true
				end
				local passive = info.isPassive
				out[#out + 1] = { name = n, id = id, slot = slot, canShow = can, passive = (not Secret(passive)) and passive == true }
			end
		end
	end
	return out
end

--- The spell that opens a profession's window: the one you opened it with last time (learned, `opener`),
--- else named like it, else found among its own entries (OpenerSpell); nil when none.
function P.WindowSpell(skillLine, name, pdata)
	if not pdata then
		for _, pd in pairs(Store() or {}) do
			if (skillLine and pd.skillLine == skillLine) or (name and pd.name and Lower(pd.name) == Lower(name)) then pdata = pd break end
		end
	end
	return (pdata and pdata.opener) or P.OpenSpell(name) or P.OpenerSpell(skillLine, name)
end

--- Is this spell one of the profession's own spellbook entries?
function P.IsOwnSpell(skillLine, name, spellName)
	local lname = type(name) == "string" and Lower(name) or nil
	for _, pr in ipairs((P.PlayerProfessions())) do
		if (skillLine and pr.skillLine == skillLine) or (lname and Lower(pr.name) == lname) then
			for _, sp in ipairs(P.ProfessionSpells(pr)) do
				if sp.name == spellName then return true end
			end
		end
	end
	return false
end

-- What you just cast (the game's profession book casts a profession's entry to open its window): when a
-- profession window opens right after, that spell is its opener, kept with its index (`opener`).
P.lastCast = nil
pcall(hooksecurefunc, C_SpellBook, "CastSpellBookItem", function(slot, bank)
	local ok, info = pcall(C_SpellBook.GetSpellBookItemInfo, slot, bank)
	local n = ok and type(info) == "table" and info.name
	if type(n) == "string" and n ~= "" and not Secret(n) then P.lastCast = { name = n, at = GetTime() } end
end)
-- (cast from an action bar or a key: the same, by the cast itself)
local castWatch = CreateFrame("Frame")
P.castWatch = castWatch
pcall(castWatch.RegisterUnitEvent, castWatch, "UNIT_SPELLCAST_SUCCEEDED", "player")
castWatch:SetScript("OnEvent", function(_, _, unit, _, spellID)
	if unit ~= "player" or type(spellID) ~= "number" or Secret(spellID) then return end
	local n = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)
	if type(n) == "string" and n ~= "" and not Secret(n) then P.lastCast = { name = n, at = GetTime() } end
end)

--- Drop indexes of professions this character no longer has. Only entries we could tie to
--- the profession list are considered, and only when that list was read completely.
function P.Prune()
	if InCombatLockdown and InCombatLockdown() then return end
	local list, complete = P.PlayerProfessions()
	local store = Store()
	if not store or not complete or #list == 0 then return end
	local dropped = false
	local lines, names = {}, {}
	for _, pr in ipairs(list) do
		if pr.skillLine then lines[pr.skillLine] = true end
		names[Lower(pr.name)] = true
	end
	-- (a trade spell's window, Smelting's, is kept as "spell:<name>": it goes with its profession, or once the
	-- spellbook no longer has the spell)
	local trade
	local function TradeNames()
		if trade == nil then
			local api = TS()
			trade = false
			if api and api.CanTradeSkillShowCraftingUI and C_SpellBook and C_SpellBook.GetSpellBookItemInfo then
				trade = {}
				for _, t in ipairs(P.TradeSpells()) do trade[Lower(t.name)] = true end
			end
		end
		return trade
	end
	for key, pdata in pairs(store) do
		if pdata.fromList and not lines[pdata.skillLine or key] and not names[Lower(pdata.name or "")] then
			store[key], dropped = nil, true
		elseif not pdata.fromList and type(key) == "string" and key:find("^spell:") then
			if pdata.parent then
				if not names[Lower(pdata.parent)] then store[key], dropped = nil, true end
			else
				local t = TradeNames()
				if t and not t[Lower(pdata.spell or pdata.name or "")] then store[key], dropped = nil, true end
			end
		end
	end
	return dropped
end

----------------------------------------------------------------------
-- Snapshot
----------------------------------------------------------------------

--- The recipe's reagents ({ { itemID, count }, ... }) and the item it makes (nil for enchants).
local function ReagentsOf(recipeID)
	local api = TS()
	if not api.GetRecipeSchematic then return nil end
	local ok, s = pcall(api.GetRecipeSchematic, recipeID, false)
	if not ok or type(s) ~= "table" then return nil end
	local made = type(s.outputItemID) == "number" and s.outputItemID > 0 and s.outputItemID or nil
	if type(s.reagentSlotSchematics) ~= "table" then return nil, made end
	local out = {}
	-- (one need per slot. Every reagent of every slot was kept as needed: an optional slot's (required false) and a
	-- slot's alternatives (its quality tiers: any one of them does), so is:craftable and "mats for" asked for all of
	-- them. A slot's first reagent stands for it)
	for _, slot in ipairs(s.reagentSlotSchematics) do
		if slot.required ~= false then
			local qty = slot.quantityRequired or 1
			for _, rg in ipairs(slot.reagents or {}) do
				if rg.itemID then out[#out + 1] = { rg.itemID, qty } break end
			end
		end
	end
	return out, made
end
P.ReagentsOf = ReagentsOf

--- Every recipe id the open window offers. On Forever, GetFilteredRecipeIDs (what
--- ClassicUIForever reads) answers where GetAllRecipeIDs can come back empty, so read both.
--- The second result: how many came from GetAllRecipeIDs (0: only the window's filtered list answered).
local function RecipeIDs(api)
	local ids, seen, all = {}, {}, 0
	for _, fn in ipairs({ "GetAllRecipeIDs", "GetFilteredRecipeIDs" }) do
		if api[fn] then
			local ok, list = pcall(api[fn])
			if ok and type(list) == "table" then
				for _, id in ipairs(list) do
					if not seen[id] and not Secret(id) then
						seen[id] = true
						ids[#ids + 1] = id
						if fn == "GetAllRecipeIDs" then all = all + 1 end
					end
				end
			end
		end
	end
	return ids, all
end
P.RecipeIDs = RecipeIDs

--- What the open profession window's filters leave out, as Forever's Professions.IsUsingDefaultFilters reads them
--- (Blizzard_ProfessionsTemplates/Blizzard_Professions.lua), plus its search box: nil when nothing is filtered. Every
--- call only reads (C calls). "Has skill up" ticked, the saved index became the skill-up recipes alone.
function P.WindowFiltered(api)
	local function Q(fn, ...)
		local f = api[fn]
		if not f then return nil end
		local ok, v = pcall(f, ...)
		if ok and not Secret(v) then return v end
	end
	local text = Q("GetRecipeItemNameFilter")
	if type(text) == "string" and text ~= "" then return "search" end
	if Q("GetOnlyShowMakeableRecipes") or Q("GetOnlyShowSkillUpRecipes") or Q("GetOnlyShowFirstCraftRecipes") then return "only" end
	if Q("AreAnyInventorySlotsFiltered") or Q("AnyRecipeCategoriesFiltered") then return "slots" end
	if Q("GetShowLearned") == false then return "learned" end
	if Q("GetShowUnlearned") == false then return "unlearned" end
	local pets = _G.C_PetJournal
	local n = pets and pets.GetNumPetSources and ns.Num(ns.Safe(pets.GetNumPetSources)) or 0
	for i = 1, math.min(n, 30) do
		if Q("IsAnyRecipeFromSource", i) and Q("IsRecipeSourceTypeFiltered", i) then return "sources" end
	end
	return nil
end

--- Which of the player's professions the open window belongs to.
--- Returns key, name, fromList.
local function ResolveProfession(api, ids)
	-- (every field through ns.Num / ns.Str: a secret one is never compared, not even with 0 or "")
	local Num, Str = ns.Num, ns.Str
	local function Usable(t) return type(t) == "table" and Str(t.professionName) and (Num(t.professionID) or 0) ~= 0 end
	local info = api.GetChildProfessionInfo and api.GetChildProfessionInfo()
	if not Usable(info) then info = api.GetBaseProfessionInfo and api.GetBaseProfessionInfo() end
	local id, name
	if type(info) == "table" then
		local pid, own = Num(info.parentProfessionID), Num(info.professionID)
		id = (pid and pid ~= 0) and pid or own
		name = Str(info.parentProfessionName) or Str(info.professionName)
		if id == 0 then id = nil end
	end

	-- the recipes themselves know their skill line
	local lineID, parentID
	if api.GetTradeSkillLineForRecipe and ids[1] then
		local ok, a, _, c = pcall(api.GetTradeSkillLineForRecipe, ids[1])
		if ok and not Secret(a) then lineID, parentID = a, c end
	end

	local lname = name and Lower(name)
	for _, pr in ipairs((P.PlayerProfessions())) do
		local sl = pr.skillLine
		if (sl and (sl == lineID or sl == parentID or sl == id)) or (lname and Lower(pr.name) == lname) then
			return sl or id, pr.name, true
		end
	end
	-- a scan knows which profession it just opened
	if P.scanning then return P.scanning.skillLine or P.scanning.name, P.scanning.name, true end
	if id and name then return id, name, false end
end

P._ResolveProfession = ResolveProfession -- (tests)

local busy = false

--- One known recipe of the open window as it's stored (nil for one not known or unreadable; the second result: the
--- game's info of one not known, for the recipes you don't have yet). cats: category id -> name (false: none).
local function RecipeRecord(api, id, cats)
	local info = api.GetRecipeInfo(id)
	if type(info) == "table" and type(info.name) == "string" and not Secret(info.name) and info.learned == false then
		return nil, info
	end
	if type(info) == "table" and type(info.name) == "string" and not Secret(info.name) and info.learned ~= false then
		local catName
		if info.categoryID then
			catName = cats[info.categoryID]
			if catName == nil then
				local ci = api.GetCategoryInfo and api.GetCategoryInfo(info.categoryID)
				catName = (type(ci) == "table" and ci.name) or false
				cats[info.categoryID] = catName
			end
		end
		local reagents, made = ReagentsOf(id)
		return {
			id = id,
			name = info.name,
			icon = info.icon,
			learned = true, -- only recipes the character knows are kept
			cat = catName or nil,
			reagents = reagents,
			item = made, -- what it makes (stat:/slot: filters on crafts)
			diff = ns.Num(info.relativeDifficulty), -- orange/yellow/green/grey now (is:skillup; Filters.DIFF)
		}
	end
end

--- Stores the recipes read from the open window under its profession (or the profession spell that
--- opened it), with the spell it was opened by, and drops older copies kept under another key.
local function SaveSnapshot(store, key, profName, fromList, list, unknown, partial)
	-- a window opened by a profession spell (Smelting): keep it apart from its profession
	local last = P.lastSpell
	local spell = last and (GetTime() - last.at) < 6 and last.name or nil
	-- (only for that spell's own window: the window read is its profession's (Mining for Smelting) or the spell's own
	-- name. It was kept 6 s whatever opened next, nothing pressed (its window already open) or a cast that failed:
	-- Blacksmithing opened just after Enter on a Smelting recipe was saved as Smelting's)
	if spell and last.parent and Lower(profName) ~= Lower(last.parent) and Lower(profName) ~= Lower(spell) then
		ns:Trace(("professions: %s's window isn't %s's (%s): not kept as it"):format(profName, spell, last.parent))
		spell = nil
	end
	if not spell and P.tradeSpellNames[Lower(profName)] then spell = profName end
	local parent
	if spell and Lower(spell) ~= Lower(profName) then
		parent = profName
		key, profName, fromList = "spell:" .. spell, spell, false
	elseif spell then
		key, fromList = "spell:" .. spell, false
	end
	P.lastSpell = nil
	-- opened by you from the game (its profession book casting an entry): that spell opens it next time
	local opener = store[key] and store[key].opener
	local cast = not spell and P.lastCast and GetTime() - P.lastCast.at < 5 and P.lastCast.name or nil
	-- only one of the profession's own entries (a spell cast just before, say in a fight, isn't its opener)
	if cast and P.IsOwnSpell(fromList and key or nil, profName, cast) then
		opener = cast
		ns:Trace(("professions: %s's window was opened with %s: kept as its opener"):format(profName, opener))
	end
	P.lastCast = nil
	-- one entry per profession: drop older copies stored under another key
	local lname = Lower(profName)
	local prevCount, prev
	for _, pd in pairs(store) do
		if pd.name and Lower(pd.name) == lname then prevCount, prev = #(pd.list or {}), pd end
	end
	-- the window filtered (and only its filtered list answered): what it showed is added to what was kept, never
	-- put in its place (a recipe read now is the fresher copy; one learned since leaves the unknown ones)
	if partial and prev then
		local have = {}
		for _, r in ipairs(list) do have[r.id] = true end
		for _, r in ipairs(prev.list or {}) do if not have[r.id] then have[r.id] = true; list[#list + 1] = r end end
		local seenU = {}
		for _, u in ipairs(unknown or {}) do seenU[u.id] = true end
		for _, u in ipairs(prev.unknown or {}) do
			if not have[u.id] and not seenU[u.id] then seenU[u.id] = true; unknown[#unknown + 1] = u end
		end
		ns:Trace(("professions: %s's window is filtered (%s): %d recipes kept with what it showed"):format(profName, partial, #list))
	end
	-- a profession indexed (anew, or with more recipes): a trace, so chat says it only in debug mode
	if not P.scanning and prevCount ~= #list then
		local more = (unknown and #unknown > 0) and (", %d more to learn"):format(#unknown) or ""
		ns:Trace(("professions: indexed %s: %d known recipe%s%s"):format(profName, #list, #list == 1 and "" or "s", more))
	end
	for k, pd in pairs(store) do
		if k ~= key and pd.name and Lower(pd.name) == lname then store[k] = nil end
	end
	local saved = {
		name = profName,
		skillLine = fromList and key or nil,
		fromList = fromList or nil,
		spell = spell,
		opener = opener,
		parent = parent,
		updated = time(),
		list = list,
		-- the window's recipes you don't know yet
		unknown = unknown,
	}
	store[key] = saved
	return saved
end

--- What a read of the open window depends on: which profession it is, your skill in it (the game's, and the window's
--- with its bonus: the recipes' colours follow it) and its recipe ids. The same again: nothing to read again on a list
--- update.
local function SnapSig(api, key, profName, ids)
	local rank
	for _, pr in ipairs((P.PlayerProfessions())) do
		if pr.skillLine == key or Lower(pr.name) == Lower(profName) then rank = pr.rank break end
	end
	local sum = 0
	for _, id in ipairs(ids) do if type(id) == "number" then sum = sum + id end end
	local parts = { tostring(key), profName, tostring(rank), #ids, sum }
	for _, get in ipairs({ api.GetChildProfessionInfo or false, api.GetBaseProfessionInfo or false }) do
		local info = get and ns.Safe(get)
		if type(info) == "table" then
			parts[#parts + 1] = tostring(ns.Num(info.skillLevel)) .. "+" .. tostring(ns.Num(info.skillModifier))
		end
	end
	return table.concat(parts, ":")
end
P.lastRead = nil -- { sig, entry }: the last read of a window, and the saved list it made

--- Reads every recipe of the profession window that is currently open. `quick` (a list update alone): not read again
--- when nothing it depends on changed since the last read (SnapSig).
local again -- (a read asked for while one was going: false = a full one, true = a quick one; nil: none)
function P.Snapshot(done, quick)
	local function finish()
		busy = false
		P.MarkDirty()
		if done then done() end
		-- (asked for meanwhile, by an event: read once more now)
		if again ~= nil then
			local q = again
			again = nil
			P.Snapshot(nil, q)
		end
	end
	local function skip()
		if done then done() end
	end
	if busy then
		if done then C_Timer.After(1, function() P.Snapshot(done) end)
		else again = (again ~= false) and (quick and true or false) end -- (full wins over quick)
		return
	end
	local api = TS()
	if not (api and api.GetRecipeInfo and (api.GetAllRecipeIDs or api.GetFilteredRecipeIDs)) then return skip() end
	-- never index someone else's recipes (linked / guild / NPC crafting windows)
	if (api.IsTradeSkillLinked and api.IsTradeSkillLinked())
		or (api.IsTradeSkillGuild and api.IsTradeSkillGuild())
		or (api.IsNPCCrafting and api.IsNPCCrafting()) then
		return skip()
	end
	local store = Store()
	local ids, all = RecipeIDs(api)
	if not store or #ids == 0 then return skip() end
	local partial = all == 0 and P.WindowFiltered(api) or nil
	local key, profName, fromList = ResolveProfession(api, ids)
	if not key or not profName then return skip() end
	-- (the window sends a list update on every bag change while it's open, and each one read every recipe's info and
	-- schematic again, made a new saved list and rebuilt three lists. Read again only when something the read depends
	-- on changed, and while the list it made is still kept: a skill-up changes the signature (the colours), a recipe
	-- learned is an event of its own, read in full)
	local sig = SnapSig(api, key, profName, ids)
	local last = P.lastRead
	if quick and last and last.sig == sig then
		for _, pd in pairs(store) do
			if pd == last.entry then
				ns:Trace(("professions: %s's list updated, nothing it lists changed: not read again"):format(profName))
				return skip()
			end
		end
	end

	busy = true
	local list, unknown, cats, i = {}, {}, {}, 0
	local step
	local function stepInner()
		local stop = math.min(i + 40, #ids)
		while i < stop do
			i = i + 1
			local rec, info = RecipeRecord(api, ids[i], cats)
			if rec then
				list[#list + 1] = rec
			elseif info then
				-- (one you don't know: what it is and makes, to say how it's learned)
				local _, made = ReagentsOf(ids[i])
				unknown[#unknown + 1] = { id = ids[i], name = info.name, icon = info.icon, item = made }
			end
		end
		if i < #ids then
			C_Timer.After(0, step) -- spread the work over a few frames
		else
			P.lastRead = { sig = sig, entry = SaveSnapshot(store, key, profName, fromList, list, unknown, partial) }
			finish()
		end
	end
	-- an error part-way must not leave a scan waiting forever: finished as a read is (review: only `busy` was cleared, so
	-- a read asked for meanwhile never ran and the lists weren't marked)
	step = function()
		local ok, err = pcall(stepInner)
		if not ok then
			ns:Trace("professions: a read failed part-way: " .. tostring(err))
			finish()
		end
	end
	step()
end

----------------------------------------------------------------------
-- Opening things
----------------------------------------------------------------------

local Plain = ns.Plain -- (Locale.lua)

--- A clickable row in the profession window whose label is `name` (ClassicUIForever's
--- list may add a count after it, e.g. "Charred Wolf Meat [4]").
local function RecipeRow(root, name)
	return ns.FindFrame(root, function(f)
		if not f.Click then return false end
		local texts = ns.FrameTexts(f)
		for _, t in ipairs(texts) do
			t = Plain(t)
			if t == name or t:sub(1, #name + 1) == name .. " " then return true end
		end
		return false
	end, 16)
end

-- A login scan keeps the window invisible; make sure nothing else ever inherits that.
local function Unhide()
	local pf = _G.ProfessionsFrame
	if pf and pf.SetAlpha and not P.scanBusy then pf:SetAlpha(1) end
end

local function WindowHas(recipeID)
	local pf = _G.ProfessionsFrame
	if not (pf and pf:IsVisible()) then return false end
	for _, id in ipairs(RecipeIDs(TS())) do
		if id == recipeID then return true end
	end
	return false
end

--- Whether the profession window shows this profession now: its skill line, or one of the names given (a trade spell's
--- own window, Smelting, or its parent), whatever the window's search or filters hide.
function P.WindowShows(skillLine, ...)
	local pf = _G.ProfessionsFrame
	if not (pf and pf.IsVisible and pf:IsVisible()) then return false end
	local api = TS()
	if not api then return false end
	local want = {}
	for i = 1, select("#", ...) do
		local n = select(i, ...)
		if type(n) == "string" and not Secret(n) then want[Lower(n)] = true end
	end
	for _, get in ipairs({ api.GetChildProfessionInfo or false, api.GetBaseProfessionInfo or false }) do
		local info = get and ns.Safe(get)
		if type(info) == "table" then
			local id, pid = ns.Num(info.professionID), ns.Num(info.parentProfessionID)
			if skillLine and (id == skillLine or pid == skillLine) then return true end
			local n, pn = ns.Str(info.professionName), ns.Str(info.parentProfessionName)
			if (n and want[Lower(n)]) or (pn and want[Lower(pn)]) then return true end
		end
	end
	return false
end

--- A profession with no window spell, no route left (combat): its window only by the protected direct call (tried until
--- the game blocks it), else said. Never ToggleProfessionsBook from here; the rows' own route is the book's key
--- (Recipes.lua).
function P.OpenProfession(skillLine, name)
	ns.LoadBlizz("Blizzard_Professions")
	Unhide()
	if not P.DirectOpen(skillLine) then
		ns:Print(L["Open %s from your profession book (Terminal can't open it from here)."]:format(tostring(name)))
	end
end

--- Opens the recipe's profession (unless that one is already showing), selects the recipe
--- in the list and points at it.
function P.OpenRecipe(recipeID, profID, name)
	ns.LoadBlizz("Blizzard_Professions")
	Unhide()
	local api = TS()
	if not api then return end
	if not WindowHas(recipeID) and profID then P.DirectOpen(profID) end
	P.SelectRecipe(recipeID, name)
end

--- Scrolls the profession window's recipe list to the recipe, so its row exists to click.
--- (C_TradeSkillUI.OpenRecipe would do this, but it's protected in this client: calling it
--- from an addon is always blocked, so it's never called.)
local function ScrollToRecipe(pf, recipeID)
	local page = pf.CraftingPage
	local list = page and page.RecipeList
	return ns.ScrollBoxTo(list and list.ScrollBox, function(d) -- (Util.lua: the box asked in a pcall, each node's data)
		local info = d.recipeInfo or d
		return type(info) == "table" and info.recipeID == recipeID
	end)
end
P.ScrollToRecipe = ScrollToRecipe

--- In the open profession window: scroll the list to the recipe and point at it. Only pointed at,
--- never clicked: a click from Terminal's code would leave the window's selected recipe tainted.
function P.SelectRecipe(recipeID, name)
	if not TS() then return end
	ns.PointAtRow({
		frame = function() local pf = _G.ProfessionsFrame; return pf and pf:IsVisible() and pf or nil end,
		find = function(pf) return name and RecipeRow(pf, name) or nil end,
		scroll = function(pf) return ScrollToRecipe(pf, recipeID) end, -- (the row may be further down the list)
		show = function(row) H:Show(row) end,
		tries = 30,
	})
end

----------------------------------------------------------------------
-- Scan: open each profession once so every recipe gets indexed
----------------------------------------------------------------------

--- What to do when the game won't let an addon open profession windows.
function P.ScanHelp()
	local todo = {}
	for _, pr in ipairs((P.PlayerProfessions())) do
		if not P.FindIndexed(pr) and P.OpenSpell(pr.name) then todo[#todo + 1] = pr.name end
	end
	ns:Print(L["The game doesn't let addons open profession windows, so Terminal can't scan them itself."])
	ns:Print(L["Every profession is indexed the moment you open it. %s and press Enter: that opens it the normal way."]:format(
		ns.Said(L["Type its name here"], L["Search it here (@profession)"])))
	if #todo > 0 then ns:Print(L["Not indexed yet: %s."]:format(table.concat(todo, ", "))) end
end

--- quiet: the login scan. The profession window is kept invisible while it's read, and
--- nothing is printed.
function P.Scan(quiet)
	if InCombatLockdown and InCombatLockdown() then
		if not quiet then ns:Print(L["Can't scan professions in combat."]) end
		return
	end
	if P.scanBusy then return end
	local list = P.PlayerProfessions()
	if #list == 0 then
		if not quiet then ns:Print(L["No professions found to scan."]) end
		return
	end
	ns.LoadBlizz("Blizzard_Professions")
	local api = TS()
	if not (api and api.OpenTradeSkill) or (ns.db and ns.db.noDirectOpen) then
		if not quiet then P.ScanHelp() end
		return
	end
	local pf = _G.ProfessionsFrame
	local hidden = quiet and pf and pf.SetAlpha and not pf:IsShown()
	P.scanBusy = true
	local i, empty, over = 0, {}, false

	local function finishScan()
		if over then return end
		over = true
		P.scanning = nil
		if api.CloseTradeSkill then pcall(api.CloseTradeSkill) end
		if hidden then pf:SetAlpha(1) end
		P.scanBusy = false
		P.MarkDirty()
		if not quiet then
			local n = 0
			for _, pd in pairs(Store() or {}) do n = n + #(pd.list or {}) end
			ns:Print(L["Scan finished, %d recipes indexed."]:format(n))
			if #empty > 0 then ns:Print(L["Nothing to craft yet in: %s."]:format(table.concat(empty, ", "))) end
		end
	end

	-- A profession with nothing to craft (Mining or Fishing early on) still counts as read.
	local function settle(pr)
		if P.FindIndexed(pr) then return end
		local store = Store()
		if store then
			store[pr.skillLine or pr.name] = { name = pr.name, skillLine = pr.skillLine, fromList = true, updated = time(), list = {} }
		end
		empty[#empty + 1] = pr.name
	end

	if hidden then pf:SetAlpha(0) end
	-- whatever happens, the window is never left invisible
	C_Timer.After(#list * 3 + 10, finishScan)

	local nextProf
	nextProf = function()
		if over then return end
		P.scanning = nil
		i = i + 1
		local pr = list[i]
		if not pr then return finishScan() end
		if not (pr.skillLine and P.DirectOpen(pr.skillLine)) then
			if ns.db and ns.db.noDirectOpen then -- the game refused: nothing was opened, so nothing is "empty"
				if not quiet then P.ScanHelp() end
				return finishScan()
			end
			settle(pr)
			return nextProf()
		end
		C_Timer.After(1.2, function()
			if over then return end
			P.scanning = pr
			local ok = pcall(P.Snapshot, function()
				pcall(settle, pr)
				nextProf()
			end)
			if not ok then
				pcall(settle, pr)
				nextProf()
			end
		end)
	end
	if not quiet then ns:Print(L["Scanning %d professions..."]:format(#list)) end
	nextProf()
end

----------------------------------------------------------------------
-- Events
----------------------------------------------------------------------

-- Index every profession quietly a few seconds after logging in (setting: autoScan).
local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_ENTERING_WORLD")
login:SetScript("OnEvent", function(self, event)
	if event == "PLAYER_ENTERING_WORLD" then
		self:UnregisterEvent("PLAYER_ENTERING_WORLD")
		C_Timer.After(6, function()
			if not (ns.Theme and ns.Theme.Get().autoScan) then return end
			if not (ns.db and ns.db.noDirectOpen == false) then return end -- never poke the game's protected opener blind
			if InCombatLockdown() then
				self:RegisterEvent("PLAYER_REGEN_ENABLED") -- wait for the fight to end
			else
				P.Scan(true)
			end
		end)
	elseif event == "PLAYER_REGEN_ENABLED" then
		self:UnregisterEvent("PLAYER_REGEN_ENABLED")
		C_Timer.After(2, function() P.Scan(true) end)
	end
end)

local ev = CreateFrame("Frame")
for _, e in ipairs({
	"TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_DATA_SOURCE_CHANGED",
	"NEW_RECIPE_LEARNED", "SKILL_LINES_CHANGED",
}) do
	pcall(ev.RegisterEvent, ev, e)
end
-- Reagent names arrive late (GET_ITEM_INFO_RECEIVED, which fires for everything in the game): listened for
-- only while some are missing, and the list is made again once for the names that came, not on every
-- event. An id asked for twice and still unnamed is given up on (some never come).
P.waitingNames = {} -- item id -> true while its name is awaited
local pendingItems
local function WatchNames(on)
	if on == P.watchingNames then return end
	P.watchingNames = on
	if on then pcall(ev.RegisterEvent, ev, "GET_ITEM_INFO_RECEIVED") else pcall(ev.UnregisterEvent, ev, "GET_ITEM_INFO_RECEIVED") end
end
P.WatchNames = WatchNames
local pendingSnap, pendingPrune
-- your professions as SKILL_LINES_CHANGED last found them, "name:rank:max" each: the event fires on every weapon and
-- language point too, and each marked recipes, camp, missing and professions changed, then again after P.Prune
-- (review). Nil until the first one, and while a read meets a secret value.
local profSig
function P.ProfSignature()
	local list, complete = P.PlayerProfessions()
	if complete == false then return nil end
	local parts = {}
	for i, pr in ipairs(list) do parts[i] = pr.name .. ":" .. pr.rank .. ":" .. pr.maxRank end
	return table.concat(parts, ";")
end
function P.ForgetProfSignature() profSig = nil end -- (tests)
-- true once an event since the last read wants the window read in full: any but a bare list update (the window opened,
-- its data source changed, a recipe learned, your skills changed)
local fullSnap = false
P.events = ev -- (tests)
ev:SetScript("OnEvent", function(_, event, id)
	if event == "GET_ITEM_INFO_RECEIVED" then
		if id ~= nil and not P.waitingNames[id] then return end -- (someone else's item)
		if id ~= nil then P.waitingNames[id] = nil end
		if not pendingItems then
			pendingItems = true
			C_Timer.After(2, function()
				pendingItems = false
				-- (reagents' names: only the recipes list shows them)
				P.MarkDirty({ "recipes" })
			end)
		end
	elseif event == "SKILL_LINES_CHANGED" then
		-- (the skills list's own read opens folded groups, which fires this: no skill changed; its list drops it the
		-- same way, selfEvents. the recipes, camp and missing lists were all read again for it)
		local sk = ns.providers.skills
		if sk and sk._firedOwn and sk._collectedAt and GetTime() - sk._collectedAt < (sk.guard or 2) then return end
		local sig = P.ProfSignature()
		if sig and sig == profSig then return end -- (no profession's rank or cap moved)
		profSig = sig
		fullSnap = true
		P.MarkDirty()
		ns:Changed("professions") -- ranks
		if not pendingPrune then
			pendingPrune = true
			C_Timer.After(3, function()
				pendingPrune = false
				if P.Prune() then P.MarkDirty() end -- (nothing dropped: marked already, when the rank moved)
			end)
		end
	elseif not P.scanBusy then
		if event ~= "TRADE_SKILL_LIST_UPDATE" then fullSnap = true end
		if not pendingSnap then
			pendingSnap = true
			C_Timer.After(1.5, function()
				pendingSnap = false
				local quick = not fullSnap
				fullSnap = false
				P.Snapshot(nil, quick)
			end)
		end
	end
end)

-- for Recipes.lua (the rows): the bank check, the open window's recipes
P.PlayerBank, P.RecipeIDs = PlayerBank, RecipeIDs
