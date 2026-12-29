local ns = select(2, ...)

-- Filters for NPCs and places: Questie NPCs' roles (is:vendor...), trainer:, faction:, near:, sort:distance, PvP NPCs,
-- sells:; where a row is (in:/zone:/from:) and who holds a stored item (on:).

local F = ns.Filters
local P = F._
local KEYS, IS = P.KEYS, P.IS
local Range = F.Range
local NpcID, NpcField, EnglishTitle = P.NpcID, P.NpcField, P.EnglishTitle
local ClearStanding = P.ClearStanding
local Generations, Keep, Kept, Forget = P.Generations, P.Keep, P.Kept, P.Forget
local Lower = ns.Lower
local L = ns.L

--- Does the NPC have this role (Questie's npcFlags; its numbers differ between game versions)?
local function NpcRole(e, flagName)
	if not NpcID(e) then return false end
	local roles = rawget(e, "roles") -- (a row that says its own: TrainerSpells' trainers)
	if roles then return roles[flagName] == true end
	local flags = NpcField(e, "npcFlags")
	if type(flags) ~= "number" then return false end -- (before asking for the database's flag names: most rows)
	local I = ns.Integrations
	local defs = I and I.NpcFlagDefs and I.NpcFlagDefs()
	local bit = defs and defs[flagName]
	if type(flags) ~= "number" or type(bit) ~= "number" or bit <= 0 then return false end
	return math.floor(flags / bit) % 2 == 1
end

-- An area's name, lowercase, by area id (C_Map.GetAreaInfo per NPC row, per search, was the cost of in:)
local areaNames = {}
local function AreaName(area)
	local name = areaNames[area]
	if name == nil then
		local got = C_Map and C_Map.GetAreaInfo and C_Map.GetAreaInfo(area)
		name = type(got) == "string" and Lower(got) or false
		areaNames[area] = name
	end
	return name or nil
end
-- (a compact row's texts lowercased once each: Core.lua's LowerText)
local LowerText = P.LowerText
-- what a (lowercase) trainer title teaches, worked out once per title: a few hundred titles over thousands of NPCs, on
-- every keystroke of trainer:/is:classtrainer/is:proftrainer (false: nothing; ClassOf, ProfOf)
local titleClass, titleProf = Generations(P.CACHE_MAX), Generations(P.CACHE_MAX)
F.ClearPlaces = function()
	areaNames = {}
	P.ForgetLowerTexts(); Forget(titleClass); Forget(titleProf)
end
--- The lowercase copy of a row's text field, kept on the row (like _ltext) while the field's text is the same; a
--- compact row's from LowerText.
local function LowerField(e, field, lkey, srcKey)
	local s = e[field]
	if type(s) ~= "string" then return nil end
	if rawget(e, "_compact") then return LowerText(s) end
	if rawget(e, srcKey) ~= s then e[srcKey], e[lkey] = s, Lower(s) end
	return rawget(e, lkey)
end
--- Where a row is, as text to match: a zone, an NPC's zone, a stored item's places, or the
--- row's own detail ("Edwin VanCleef  The Deadmines", "x5  Backpack", "[12] Elwynn Forest").
local function Places(e, v)
	local zone = LowerField(e, "zone", "_lzone", "_lzoneOf")
	if zone and zone:find(v, 1, true) then return true end
	if NpcID(e) then
		local area = NpcField(e, "zoneID")
		local name = type(area) == "number" and area > 0 and AreaName(area)
		return name and name:find(v, 1, true) and true or false
	end
	if type(e.holders) == "table" then
		for _, h in pairs(e.holders) do
			if (h.count or 1) > 0 and type(h.where) == "string" and h.where:find(v, 1, true) then return true end
		end
		return false
	end
	if e.slotId and ("equipped"):find(v, 1, true) then return true end
	-- (your own bags' rows say "x5  Backpack", "Bag 2": in:bags is them)
	if e.firstBag ~= nil and ("bags"):find(v, 1, true) then return true end
	if e.noPlace then return false end -- (a list whose detail never says a place: Achievements)
	local d = LowerField(e, "detail", "_ldetail", "_ldetailOf")
	return d and d:find(v, 1, true) and true or false
end

local function Holder(e, v)
	if type(e.holders) ~= "table" then return false end
	for _, h in pairs(e.holders) do
		if (h.count or 1) > 0 then
			if (v == "me" or v == "you") and h.mine then return true end
			if type(h.who) == "string" and LowerText(h.who):find(v, 1, true) then return true end
		end
	end
	return false
end

-- sells: the Questie NPCs selling an item. Questie keeps vendors per item (its item field "vendors": NPC ids).
-- The value is an item name (or id): items you carry are matched by name first (no scan); else Questie's item
-- names, read once per session into one lowercase text (one cold read per item, ~15k on WoW Forever: tens of
-- ms, timed in .debug log; read ahead a slice a frame once Questie's quests are in, F.WarmItemNames, what's left of it
-- at once when asked sooner). An exact name wins; else every item whose name holds the words (sells:copper: Copper Rod,
-- Copper Bar...), at most MAX_SOLD items. Unknown item: no NPC passes.
local MAX_SOLD = 200
local itemNames -- "\n<lowercase name>\t<id>" per Questie item
local reading -- the read under way: { db, ids, parts, at (the next item), started }
local soldBy, soldCount = {}, 0 -- value -> { [npc id] = true }

-- Questie's data: the QuestieDB addon alone, or through Questie (QuestieData.lua)
local function QuestieDB()
	local DB = ns.QuestieData and ns.QuestieData.DB()
	return DB and DB.QueryItemSingle and DB or nil
end

local function NamesStart(DB)
	reading = { db = DB, ids = DB.ItemIds and DB.ItemIds() or {}, parts = {}, at = 1,
		started = _G.debugprofilestop and _G.debugprofilestop() }
	return reading
end
local function NamesNext(b)
	local id = b.ids[b.at]
	b.at = b.at + 1
	local ok, name = pcall(b.db.QueryItemSingle, id, "name")
	if ok and type(name) == "string" and name ~= "" then b.parts[#b.parts + 1] = "\n" .. Lower(name) .. "\t" .. id end
end
local function NamesDone(b, how)
	itemNames, reading = table.concat(b.parts) .. "\n", nil
	ns:Trace(("filters: %d Questie item names read%s%s"):format(#b.parts,
		b.started and (" in %.0f ms"):format(_G.debugprofilestop() - b.started) or "", how or ""))
	return itemNames
end
-- pause: called between items by a search that may go on in the next frame (never from inside a filter: a pcall)
local function ItemNames(DB, pause)
	while not itemNames do
		local b = reading or NamesStart(DB)
		if #b.ids == 0 then reading = nil return "\n" end -- (its items not in yet: asked again, not kept as none)
		while reading == b and b.at <= #b.ids do
			NamesNext(b)
			if pause and b.at % 64 == 0 then pause() end
		end
		if reading == b then NamesDone(b) end -- (else read to the end, or forgotten, by another while this paused)
	end
	return itemNames
end
--- The read-ahead, a slice a frame (Core's warm-up runs it once Questie's quests are in).
function F.WarmItemNames()
	local I, DB = ns.Integrations, QuestieDB()
	if itemNames or reading or not DB or not (I and I.RunSliced) then return end
	local b = NamesStart(DB)
	if #b.ids == 0 then reading = nil return end -- (its items not in yet: read when asked)
	I.RunSliced("filters: Questie item names", #b.ids, function()
		if reading == b and b.at <= #b.ids then NamesNext(b) end
	end, function()
		if reading == b then NamesDone(b, " (read ahead)") end
	end)
end
ns:AfterWarm("questie", F.WarmItemNames)
F.ClearSold = function() itemNames, reading, soldBy, soldCount = nil, nil, {}, 0; ClearStanding() end

--- The item ids a sells: value names.
local function SoldItems(v, DB)
	local id = tonumber(v)
	if id then return { id } end
	local ids = {}
	-- your own items by name: no scan
	local items = ns.providers and ns.providers.items
	for _, e in ipairs(items and items._entries or {}) do
		if e.itemID and type(e.name) == "string" and Lower(e.name) == v then ids[#ids + 1] = e.itemID end
	end
	if #ids > 0 then return ids end
	local text = ItemNames(DB)
	for found in text:gmatch("\n" .. v:gsub("%p", "%%%0") .. "\t(%d+)") do ids[#ids + 1] = tonumber(found) end
	if #ids > 0 then return ids end
	local from = 1
	while #ids < MAX_SOLD do
		local at = text:find(v, from, true)
		if not at then break end
		local lineEnd = text:find("\n", at, true) or #text
		local tab = text:find("\t", at, true)
		if tab and tab < lineEnd then ids[#ids + 1] = tonumber(text:sub(tab + 1, lineEnd - 1)) end
		from = lineEnd
	end
	return ids
end

--- Questie's items with exactly this (lowercase) name: their ids ({} when none, or without Questie). (Chains.lua: a
--- chain started from an item you don't carry, "where to get copper ore".) pause: ItemNames'.
function F.QuestieItemIds(lname, pause)
	local DB = QuestieDB()
	if not DB or type(lname) ~= "string" or lname == "" then return {} end
	-- (found as plain text: a pattern over all the names took seven times as long, asked four times a key press)
	local text, want, ids, from = ItemNames(DB, pause), "\n" .. lname .. "\t", {}, 1
	while true do
		local at, stop = text:find(want, from, true)
		if not at then return ids end
		ids[#ids + 1] = tonumber(text:match("^%d+", stop + 1))
		from = stop
	end
end

--- Questie's items whose names have each of these (lowercase) words, at most MAX_SOLD: { { id, name, lname } ... }
--- ({} when none), or nil without Questie. The longest word found in the text, the others looked for on its line.
function F.QuestieItemsWith(words, pause)
	local DB = QuestieDB()
	if not DB then return nil end
	local lead = words[1]
	for _, w in ipairs(words) do if #w > #lead then lead = w end end
	local out = {}
	if not lead or lead == "" then return out end
	local text, from = ItemNames(DB, pause), 1
	while #out < MAX_SOLD do
		local at = text:find(lead, from, true)
		if not at then break end
		local tab, lineEnd = text:find("\t", at, true), text:find("\n", at, true)
		if tab and tab < lineEnd then -- (in the name, not in the id after it)
			local start = at
			while text:sub(start - 1, start - 1) ~= "\n" do start = start - 1 end
			local lname, all = text:sub(start, tab - 1), true
			for _, w in ipairs(words) do if not lname:find(w, 1, true) then all = false break end end
			local id = all and tonumber(text:sub(tab + 1, lineEnd - 1))
			local ok, name = false, nil
			if id then ok, name = pcall(DB.QueryItemSingle, id, "name") end
			if ok and type(name) == "string" and name ~= "" then out[#out + 1] = { id = id, name = name, lname = lname } end
		end
		from = lineEnd
	end
	return out
end

--- Does Questie know an item by these words ({ { word, its singular, another } ... }): a name they are, start or end with ("iron
--- bars": Iron Bar; "healing potions": Greater Healing Potion; "linen": Linen Cloth)? (Suggest.lua: "You don't carry ..."
--- is said only of an item.)
function F.QuestieItemNamed(forms)
	local DB = QuestieDB()
	if not DB or #forms == 0 then return false end
	local text, typed, one, other = ItemNames(DB), {}, {}, {}
	for i, f in ipairs(forms) do typed[i], one[i], other[i] = f[1], f[2] or f[1], f[3] or f[2] or f[1] end
	for _, s in ipairs({ table.concat(typed, " "), table.concat(one, " "), table.concat(other, " ") }) do
		if text:find("\n" .. s .. " ", 1, true) or text:find("\n" .. s .. "\t", 1, true) or text:find(" " .. s .. "\t", 1, true) then return true end
	end
	return false
end

--- The NPC ids selling what the value names, or nil while Questie isn't there (asked again then).
local function Sellers(v)
	local c = soldBy[v]
	if c then return c end
	local DB = QuestieDB()
	if not DB then return nil end
	c = {}
	for _, id in ipairs(SoldItems(v, DB)) do
		local ok, vendors = pcall(DB.QueryItemSingle, id, "vendors")
		if ok and type(vendors) == "table" then
			for _, npc in pairs(vendors) do c[npc] = true end
		end
	end
	if soldCount > 50 then soldBy, soldCount = {}, 0 end
	soldBy[v], soldCount = c, soldCount + 1
	return c
end

--- The plain in: test for a place's name: a row with it in its text or where it is (Places.lua's PlaceFilter ends in
--- it).
function F.InPlaceText(v) return function(e) return Places(e, v) end end

KEYS["in"] = function(v)
	if v == "" then return nil end
	-- a place Terminal knows by name (a zone, or a town in one: in:goldshire, in:ratchet, in:org): its NPCs by where
	-- they stand, as Simple mode's "vendor goldshire" (an NPC's zone alone says Elwynn Forest, never Goldshire)
	local I = ns.Integrations
	if I and I.FindPlace and I.PlaceFilter then
		local words = {}
		for w in v:gmatch("%S+") do words[#words + 1] = w end
		local place, rest = I.FindPlace(words)
		if place and rest and #rest == 0 then
			local ok, inPlace = pcall(I.PlaceFilter, place)
			if not ok then return function(e) return Places(e, v) end end
			-- (other rows: the place filter already ends in this same Places test, by the place's own name;
			-- NPCs: their zone by name too, as before)
			return function(e) return inPlace(e) or (NpcID(e) ~= nil and Places(e, v)) end
		end
	end
	return function(e) return Places(e, v) end
end
-- (your quest log: the heading a quest is listed under, its spaces and punctuation aside: in:"thunder bluff",
-- in:thunderbluff; a quest whose text names the place isn't in it. Alt+` on "untrack thunder bluff quests" took in
-- quests that only mention Thunder Bluff)
do
	local InPlace = KEYS["in"]
	KEYS["in"] = function(v)
		local base = InPlace(v)
		if not base then return nil end
		-- (the place's own name when it's one Terminal knows, or a shorthand's: in:rfc, in:tb, in:sw is Stormwind, not
		-- the Swamp of Sorrows; else the words as typed.)
		local wants = {}
		local I = ns.Integrations
		local words = {}
		for w in v:gmatch("%S+") do words[#words + 1] = w end
		local place, rest
		if I and I.FindPlace then place, rest = I.FindPlace(words) end
		if place and rest and #rest == 0 and place.name then
			wants[1] = ns.Norm(place.name)
		elseif ns.Shorthand and ns.Shorthand[ns.Lower(v)] then
			for _, name in ipairs(ns.Shorthand[ns.Lower(v)]) do wants[#wants + 1] = ns.Norm(name) end
		else
			wants[1] = ns.Norm(v)
		end
		return function(e)
			if e.kind == "quests" then
				local zone = ns.Norm(tostring(e.zone or ""))
				for _, want in ipairs(wants) do
					if want ~= "" and zone:find(want, 1, true) then return true end
				end
				return false
			end
			return base(e)
		end
	end
end
KEYS.zone, KEYS.from, KEYS.where = KEYS["in"], KEYS["in"], KEYS["in"]

KEYS.on = function(v)
	if v == "" then return nil end
	return function(e) return Holder(e, v) end
end
KEYS.who = KEYS.on

-- Trainers, by what they teach: Questie's subtitle for the NPC ("Warrior Trainer", "Journeyman
-- Blacksmith", "Herbalism Trainer", "Pet Trainer"). Profession names map to the part every rank's
-- title shares (blacksmithing -> "blacksmith": Journeyman/Expert/Artisan Blacksmith). English
-- titles, as Questie's database has them (on another client, where QuestieDB translates them, its untranslated one:
-- P.EnglishTitle).
local CLASSES = { "warrior", "paladin", "hunter", "rogue", "priest", "shaman", "mage", "warlock", "druid",
	"death knight", "monk", "demon hunter", "evoker" }
-- each profession: the words its trainers' titles use (Journeyman Blacksmith, Herbalist, Miner, Fisherman, Physician...)
local PROFS = {
	blacksmithing = { "blacksmith", "armor crafter", "weapon crafter" }, leatherworking = { "leatherwork", "leathercraft" },
	tailoring = { "tailor" }, alchemy = { "alchemist", "alchemy" }, engineering = { "engineer" }, enchanting = { "enchant" },
	jewelcrafting = { "jewelcraft" }, inscription = { "scribe", "inscription" }, herbalism = { "herbalis" },
	mining = { "mining", "miner" }, mine = { "mining", "miner" }, skinning = { "skinning", "skinner" }, cooking = { "cook", "butcher" },
	fishing = { "fishing", "fisherman" }, firstaid = { "first aid", "physician", "trauma surgeon" },
	cartography = { "cartograph" },
}
PROFS["first aid"] = PROFS.firstaid

-- a trainer's title, lowercase ("warrior trainer", "journeyman blacksmith", "fisherman"), or nil for any other row:
-- the title says trainer, or Questie's flags do (Herbalist, Miner, Physician have no "trainer" in theirs)
local function TrainerTitle(e)
	if not NpcID(e) then return nil end
	local sub = EnglishTitle(e)
	if type(sub) ~= "string" or sub == "" then return nil end
	sub = LowerText(sub)
	if sub:find("trainer", 1, true) or sub:find("instructor", 1, true) or NpcRole(e, "TRAINER") then return sub end
end

-- PvP NPCs: "nearby battlemaster" listed anything with "battle" in it, of either faction
local function NpcTitle(e)
	if not NpcID(e) then return nil end
	local sub = EnglishTitle(e)
	return type(sub) == "string" and sub ~= "" and LowerText(sub) or nil
end
local function Battlemaster(e)
	if NpcRole(e, "BATTLEMASTER") then return true end
	local t = NpcTitle(e)
	return t ~= nil and t:find("battlemaster", 1, true) ~= nil
end
-- honor (rank) vendors and the battlegrounds' reputation vendors, by their titles (English: Questie's subName)
F.PVP_VENDOR_TITLES = { "armor quartermaster", "weapons quartermaster", "accessories quartermaster",
	"mount quartermaster", "supply officer", "stormpike quartermaster", "frostwolf quartermaster" }
local function PvpVendor(e)
	local t = NpcTitle(e)
	if not t then return false end
	for _, w in ipairs(F.PVP_VENDOR_TITLES) do if t:find(w, 1, true) then return true end end
	return false
end

-- "Warrior Trainer", "Undead Mage Trainer", "Master Mage", "Grand Master Rogue", "High Priest" (whole words)
local CLASS_FINDS = {}
for i, c in ipairs(CLASSES) do CLASS_FINDS[i] = "%f[%a]" .. c .. "%f[%A]" end
local function ClassOf(sub)
	local c = Kept(titleClass, sub)
	if c == nil then
		c = false
		for i = 1, #CLASSES do
			if sub:find(CLASS_FINDS[i]) then c = CLASSES[i] break end
		end
		Keep(titleClass, sub, c)
	end
	return c or nil
end

local function ProfOf(sub)
	local p = Kept(titleProf, sub)
	if p == nil then
		p = false
		for name, words in pairs(PROFS) do
			for _, w in ipairs(words) do
				if sub:find(w, 1, true) then p = name break end
			end
			if p then break end
		end
		Keep(titleProf, sub, p)
	end
	return p or nil
end

--- Your class as the trainers' titles write it ("warrior", "death knight"), from the game's class token; while
--- Terminal answers someone's !t question, theirs (Core/Ask.lua's ns.Asker).
local function MyClass()
	-- (WARRIOR: the same in every language. An asker whose class isn't known has none, not yours)
	local token
	if ns.Asker then token = ns.Asker.class else token = UnitClass and select(2, UnitClass("player")) end
	if type(token) ~= "string" then return nil end
	return (token:lower():gsub("deathknight", "death knight"):gsub("demonhunter", "demon hunter"))
end
P.MyClass = MyClass -- (whose class asks: yours, or !t's asker's; Chains' trainers kept per class)

--- A profession by its name or the start of it (blacksm -> blacksmithing), or nil.
local function ProfNamed(v)
	if PROFS[v] then return v end
	if #v < 4 then return nil end
	for name in pairs(PROFS) do
		if name:sub(1, #v) == v then return name end
	end
end

F.ProfNamed = ProfNamed -- (Simple mode: "enchanting trainer" is trainer:enchanting, Simple.lua)

local function AnyClassTrainer(e) local sub = TrainerTitle(e); return sub and ClassOf(sub) ~= nil or false end
local function AnyProfTrainer(e) local sub = TrainerTitle(e); return sub and ProfOf(sub) ~= nil or false end

-- weapon skills by the words for them: their spell ids (What's Training's); the client's own names asked of the game
F.WEAPON_SKILLS = { dagger = { 1180 }, daggers = { 1180 }, sword = { 201, 202 }, swords = { 201, 202 }, axe = { 196, 197 },
	axes = { 196, 197 }, mace = { 198, 199 }, maces = { 198, 199 }, staff = { 227 }, staves = { 227 }, polearm = { 200 },
	polearms = { 200 }, bow = { 264 }, bows = { 264 }, gun = { 266 }, guns = { 266 }, crossbow = { 5011 }, crossbows = { 5011 },
	thrown = { 2567 }, fist = { 15590 }, fists = { 15590 }, fistweapon = { 15590 }, fistweapons = { 15590 } }
F.WEAPON_SKILL_IDS = { 1180, 201, 202, 196, 197, 198, 199, 227, 200, 264, 266, 5011, 2567, 15590 }
local weaponNames -- (the client's names, lowercase -> id; made once the game has them all)
-- ("two-handed-swords", as Simple mode joins the words: that skill alone, the second of the two; 1.16.3)
local HANDED = { ["one"] = 1, ["two"] = 2 }
local function Handed(w)
	local hand, weapon = w:match("^(%a+)%-handed%-(%a+)$")
	local ids = HANDED[hand or ""] and F.WEAPON_SKILLS[weapon]
	return ids and #ids == 2 and { ids[HANDED[hand]] } or nil
end
--- The weapon skills a word names (a list of spell ids), or nil: "dagger", "swords", the client's own "dolche".
function F.WeaponSkillIds(w)
	if type(w) ~= "string" or w == "" then return nil end
	w = Lower(w)
	if F.WEAPON_SKILLS[w] then return F.WEAPON_SKILLS[w] end
	if w:find("-handed-", 1, true) then return Handed(w) end
	if #w < 4 then return nil end
	local names = weaponNames
	if not names then
		names = {}
		local all = true
		for _, id in ipairs(F.WEAPON_SKILL_IDS) do
			local n = ns.Str(ns.Safe(C_Spell and C_Spell.GetSpellName, id)) or ns.Str((ns.Safe(_G.GetSpellInfo, id)))
			if n then names[Lower(n)] = id else all = false end
		end
		if all then weaponNames = names end
	end
	local out
	for n, id in pairs(names) do
		if n == w or n:sub(1, #w) == w then out = out or {}; out[#out + 1] = id end
	end
	if out then table.sort(out) end
	return out
end
--- A word naming a weapon skill, as trainer: takes it (Simple mode: "dagger trainer" is trainer:dagger, Simple.lua), or nil.
F.TrainerWeapon = function(w) return F.WeaponSkillIds(w) and Lower(w) or nil end

local CLASS_SET = {}
for _, c in ipairs(CLASSES) do CLASS_SET[c] = true end
F.TrainerClass = function(w) return CLASS_SET[w] and w or nil end -- (Simple mode: "mage trainer" is trainer:mage, Simple.lua)

-- a profession trainer's rank by the title: the highest skill each rank teaches to (classic's ranks; the learn chain's
-- trainers read the same table, ChainLearn.lua). trainer:tailoring:expert keeps those who can teach Expert: a title rank
-- that tops out below it goes, a title with no rank stays (1.6.7: "train the next rank" sent you to a Journeyman Tailor
-- for Expert, while the learn chain leaves such trainers out)
F.TRAINER_RANKS = { apprentice = 75, journeyman = 150, expert = 225, artisan = 300 }
F.TITLE_RANKS = { { "grand master", 450 }, { "master", 375 }, { "artisan", 300 }, { "expert", 225 }, { "journeyman", 150 },
	{ "apprentice", 75 } }
--- The highest skill a trainer of this title teaches (its title lowercase: "expert tailor"), or nil.
local function TitleCap(sub)
	for _, r in ipairs(F.TITLE_RANKS) do if sub:find(r[1], 1, true) then return r[2] end end
end
F.TitleCap = TitleCap

KEYS.trainer = function(v)
	if v == "" then return nil end
	local base, rank = v:match("^([^:]+):(%a+)$")
	local need = rank and F.TRAINER_RANKS[rank]
	if need then
		local f = KEYS.trainer(base)
		if not f then return nil end
		return function(e)
			if not f(e) then return false end
			local sub = TrainerTitle(e)
			local cap = sub and TitleCap(sub)
			return not cap or cap >= need
		end
	end
	-- your class's trainers: trainer:class (you mean the one you can learn from); trainer:mine is mining
	if v == "class" or v == "my" or v == "me" or v == "myclass" then
		local ok, cls = pcall(MyClass) -- (once per filter; not known yet: asked per row, as before)
		local myClass = ok and cls or nil
		return function(e)
			local sub = TrainerTitle(e)
			local mine = sub and (myClass or MyClass())
			return mine and ClassOf(sub) == mine or false
		end
	elseif v == "classes" or v == "anyclass" then
		return AnyClassTrainer
	elseif v == "profession" or v == "professions" or v == "prof" then
		return AnyProfTrainer
	end
	if CLASS_SET[v] then
		return function(e) local sub = TrainerTitle(e); return sub and ClassOf(sub) == v or false end
	end
	-- a weapon skill (trainer:daggers): the weapon masters who teach it to your faction (What's Training's catalog:
	-- ClassSpells.lua); without What's Training, every weapon master
	local weapon = F.WeaponSkillIds(v)
	if weapon then
		local CS = ns.ClassSpells
		local masters = CS and CS.WeaponMasters and CS.WeaponMasters(weapon)
		if masters and next(masters) then
			return function(e) local id = NpcID(e); return id ~= nil and masters[id] == true end
		end
		return function(e) local t = NpcTitle(e); return t ~= nil and t:find("weapon master", 1, true) ~= nil end
	end
	local prof = ProfNamed(v)
	if prof then
		local words = PROFS[prof]
		return function(e)
			local sub = TrainerTitle(e)
			if not sub then return false end
			for _, w in ipairs(words) do if sub:find(w, 1, true) then return true end end
			return false
		end
	end
	-- a class or profession in the client's language (trainer:bergbau): Questie's titles are English (Simple.lua's game words)
	local said = ns.Easy and ns.Easy.GameWord and ns.Easy.GameWord(v)
	if said and said:find("^trainer:") then return KEYS.trainer(said:sub(9)) end
	-- anything else: a word of the title (pet, riding, weapon, portal, demon...), in English or as the client shows it
	return function(e)
		local sub = TrainerTitle(e)
		if not sub then return false end
		if sub:find(v, 1, true) then return true end
		local shown = rawget(e, "sub") or NpcField(e, "subName")
		return type(shown) == "string" and LowerText(shown):find(v, 1, true) ~= nil
	end
end

-- faction: who a Questie NPC is friendly to ("A", "H" or "AH"; most monsters have nothing); a flight path, whose
-- flight master it is (Flights.lua: "AH" for a neutral one)
local FACTION = { horde = { H = true, AH = true }, h = { H = true, AH = true },
	alliance = { A = true, AH = true }, a = { A = true, AH = true },
	neutral = { AH = true }, both = { AH = true } }
KEYS.faction = function(v)
	local want = FACTION[v]
	local mine = v == "friendly" or v == "mine" or v == "me"
	if not (want or mine) then return nil end
	local w -- (yours: asked once per search, not per row)
	return function(e)
		local f
		if NpcID(e) then f = NpcField(e, "friendlyToFaction")
		elseif e.kind == "flight" then f = e.friendlyToFaction
		else return false end
		if type(f) ~= "string" then return false end
		if not w then
			w = want
			if mine then
				local g = ns.Str(ns.Safe(_G.UnitFactionGroup, "player"))
				w = FACTION[g == "Horde" and "horde" or g == "Alliance" and "alliance" or "neutral"]
			end
		end
		return w[f] or false
	end
end

-- near: Questie NPCs within that many yards of you (near:500, near:<300, near:200-800); where you are is asked once
-- per search (the parse), each NPC's nearest spawn on your continent (Integrations.NpcDistance)
KEYS.near = function(v)
	local r = v:match("^%d+$") and Range("<=" .. v) or Range(v)
	if not r then return nil end
	local I = ns.Integrations
	local here
	return function(e)
		if not (I and I.RowYards) or not (NpcID(e) or e.wcont) then return false end
		if here == nil then here = I.Here and I.Here() or false end
		-- (Questie's NPCs, and @mailbox rows; the yards alone: RowDistance made a spot table per NPC)
		local d = here and I.RowYards(e, here)
		return d and r(d) or false
	end
end
KEYS.within, KEYS.dist = KEYS.near, KEYS.near
P.VOLATILE[KEYS.near] = true -- (where you are)

-- sort:distance: not a filter (every row stays); SearchText reads it and puts Questie NPCs closest first, with how far.
-- sort:plan: your recipes that still give skill, by how many times your materials make each (Search/Questions/Plan.lua)
-- sort:best: with is:upgrade, the biggest upgrades first (F.GainOf; Simple mode's "upgrades" sorts so on its own)
F.SORTS = { rested = "rested", distance = "distance", dist = "distance", nearest = "distance", near = "distance", closest = "distance",
	farthest = "-distance", furthest = "-distance", far = "-distance",
	plan = "plan", leveling = "plan", levelling = "plan", best = "best", gain = "best",
	name = "name", alpha = "name", az = "name", level = "level", lvl = "level", ilvl = "ilvl", itemlevel = "ilvl",
	quality = "quality", q = "quality", value = "value", worth = "value", count = "count", qty = "count",
	progress = "progress", done = "progress",
	damage = "damage", hit = "damage", biggest = "damage", line = "line", lines = "line", owner = "owner", owners = "owner",
	standing = "standing", rep = "standing", reputation = "standing",
	list = "list", listed = "list", order = "list", -- (the lists' own order, never your picks first)
	grey = "grey", gray = "grey", -- (grey quests first, then by level)
	cantake = "cantake", need = "need", easiest = "need",
	-- (money: vendor value, as "| sum money" says it; a quest's money is sort:pays; review 1.13.12)
	xp = "xp", exp = "xp", experience = "xp", money = "value", pays = "pays", change = "change", changed = "change" }
-- the sorts that don't turn round: the plan's, the biggest upgrades (a field's do: sort:-level; distance too)
local NO_REVERSE = { plan = true, best = true }
--- A sort's field and whether it's turned round: "-level" -> "level", true; "level" -> "level", false.
function F.SortParts(id)
	if type(id) == "string" and id:sub(1, 1) == "-" then return id:sub(2), true end
	return id, false
end
--- "level" -> "level", "-level" -> "-level" (the other way round), "farthest" -> "-distance", "-farthest" ->
--- "distance"; else nil.
local function SortId(v)
	local neg, name = v:match("^(%-?)(%a+)$")
	local id = name and F.SORTS[Lower(name)]
	if not id then return nil end
	local base, rev = F.SortParts(id)
	if NO_REVERSE[base] then return neg == "" and id or nil end
	if neg == "-" then rev = not rev end
	return rev and ("-" .. base) or base
end
-- Sort by more than one field: sort:quality,-level is by quality, then on a tie by level, the lowest first; as many as
-- typed. Distance too (0.66.16, the player's sort:level,distance: the level, the nearest first among equals); plan and
-- best sort their own ways, so they stand alone.
local NOT_THEN = { plan = true, best = true }
--- "quality,-level" -> "quality,-level" (each part as SortId says it), "nearest" -> "distance"; nil when a part isn't a
--- sort, or distance, plan or best are in a list of several.
local function SortIds(v)
	if not v:find(",", 1, true) then return SortId(v) end
	local out = {}
	for part in (v .. ","):gmatch("([^,]*),") do
		local id = part ~= "" and SortId(part)
		if not id or NOT_THEN[(F.SortParts(id))] then return nil end
		out[#out + 1] = id
	end
	return #out > 0 and table.concat(out, ",") or nil
end
--- A sort's parts: "quality,-level" -> { "quality", "-level" }; nil -> {}.
function F.SortList(id)
	local out = {}
	if type(id) ~= "string" then return out end
	for part in (id .. ","):gmatch("([^,]*),") do if part ~= "" then out[#out + 1] = part end end
	return out
end
KEYS.sort = function(v)
	if not SortIds(v) then return nil end
	return function() return true end
end
--- "sort:distance" -> "nearest", "sort:plan" -> "plan", "sort:-level" -> "-level" (the other way round),
--- "sort:quality,-level" -> "quality,-level", else nil.
function F.SortOf(word)
	if type(word) ~= "string" then return nil end
	local k, v = word:match("^(%a+):([%-%a,]+)$")
	if k and Lower(k) == "sort" then return SortIds(v) end
end
KEYS.sells = function(v)
	if v == "" then return nil end
	-- sells:upgrade: a vendor whose stock holds a clear upgrade for you (Rewards.lua's QR.VendorUpgrades)
	if v == "upgrade" or v == "upgrades" then
		local by
		return function(e)
			local id = NpcID(e)
			if not id then return false end
			if by == nil then
				local QR = ns.QuestRewards
				local asked, _n
				if QR and QR.VendorUpgrades then by, _n, asked = QR.VendorUpgrades() end
				by = by or false
				-- (items still coming from the server: searched again once they're in, as the answer is; review)
				if asked and asked > 0 then F.loading = true end
			end
			return by and by[id] ~= nil or false
		end
	end
	-- sells:petfood: a vendor of food your hunter's pet eats (Search/Questions/PetFood.lua)
	if v == "petfood" then
		local by
		return function(e)
			local id = NpcID(e)
			if not id then return false end
			if by == nil then by = ns.PetFood and ns.PetFood.Vendors() or false end
			return by and by[id] == true or false
		end
	end
	local set -- (looked up on the first NPC row, then kept for the search: up to 20k rows ask)
	return function(e)
		local id = NpcID(e)
		if not id then return false end
		set = set or Sellers(v)
		return set ~= nil and set[id] == true
	end
end
KEYS.sold = KEYS.sells

IS.classtrainer = AnyClassTrainer
IS.proftrainer = AnyProfTrainer
IS.battlemaster = Battlemaster
-- weapon masters, by their title
IS.weaponmaster = function(e) local t = NpcTitle(e); return t ~= nil and t:find("weapon master", 1, true) ~= nil end
IS.weaponmasters = IS.weaponmaster
IS.pvpvendor = PvpVendor
-- (and a PvP quest in your log: Providers/Quests.lua marks them, 1.7.8)
IS.pvp = function(e) return (e.kind == "quests" and e.pvp == true) or Battlemaster(e) or PvpVendor(e) end
-- (flight and flightmaster: FlightMaster below, the flight paths' own test)
local ROLES = { vendor = "VENDOR", trainer = "TRAINER",
	innkeeper = "INNKEEPER", inn = "INNKEEPER", banker = "BANKER", bank = "BANKER", repair = "REPAIR",
	auctioneer = "AUCTIONEER", questgiver = "QUEST_GIVER", stablemaster = "STABLEMASTER" }
for word, flag in pairs(ROLES) do IS[word] = function(e) return NpcRole(e, flag) end end
-- spirit healers: Questie's flag for them (its names for it differ by version), else the Spirit Healer himself (6491)
-- or one called that
local SPIRIT_IDS = { [6491] = true, [13116] = true, [13117] = true } -- (the Spirit Healer; the battlegrounds' Spirit Guides)
local SPIRIT_NAME, SPIRIT_LNAME = "spirit healer", Lower(L["Spirit Healer"])
function IS.spirithealer(e)
	local id = NpcID(e)
	if not id then return false end
	if SPIRIT_IDS[id] or NpcRole(e, "SPIRIT_HEALER") or NpcRole(e, "SPIRITHEALER") or NpcRole(e, "SPIRIT_GUIDE") then return true end
	-- (the row's own name, lowercased already: Questie's database asked for every NPC's name made each search slow)
	local n = rawget(e, "_lname") or Lower(tostring(e.name or ""))
	return n == SPIRIT_NAME or n == SPIRIT_LNAME
end
IS.spirithealers, IS.graveyard = IS.spirithealer, IS.spirithealer
-- a flight path's row stands for its flight master (Flights.lua: "nearest unlearned flight master" lists them)
local function FlightMaster(e) return e.kind == "flight" or NpcRole(e, "FLIGHT_MASTER") end
IS.flight, IS.flightmaster = FlightMaster, FlightMaster
-- flight paths: learned or not, as a flight master's map (or the world map's data) said; one not checked yet counts as
-- not learned (it may be)
IS.flightpath = function(e) return e.kind == "flight" end
-- a hunter's pet ability ranks (@spell's since 1.0.37, @tame's before)
IS.ability = function(e) return e.kind == "spells" and e.ability ~= nil end -- (a view on one too: not rawget)
-- an NPC's rank, Questie's: is:elite (rare elites too), is:rare (rare elites too), is:rareelite, is:boss (a world
-- boss's); OneForAll's rare beasts are is:rare as well. q:rare stays an item's quality
local function RankIs(set)
	return function(e)
		if e.kind ~= "npc" then return false end
		if set == "rare" and e.rare == true then return true end
		local I = ns.Integrations
		local id = NpcID(e)
		local r = id and I and I.NpcField and ns.Num(I.NpcField(id, "rank"))
		return r ~= nil and I.NPC_RANKS[set][r] == true
	end
end
IS.elite, IS.rare, IS.rareelite, IS.boss = RankIs("elite"), RankIs("rare"), RankIs("rareelite"), RankIs("boss")
IS.worldboss = IS.boss
-- the beasts a hunter can tame: Questie's NPCs OneForAll lists, and its own (the questions' answers)
IS.tameable = function(e)
	if e.kind ~= "npc" then return false end
	if e.tameable == true then return true end
	local H = ns.HunterPets
	return H ~= nil and H.BeastOf ~= nil and H.BeastOf(e.npcID) ~= nil
end
IS.tamable = IS.tameable
-- @reputation's quartermaster rewards (OneForAll's), and those your standing lets you buy
IS.reward = function(e) return e.kind == "reputation" and e.repReward == true end
IS.rewards = IS.reward
IS.canbuy = function(e) return e.kind == "reputation" and e.repReward == true and e.canBuy == true end
IS.buyable = IS.canbuy
-- recipes too: yours are learned; the ones you don't know yet (MissingRecipes.lua) aren't, and is:learnable keeps those
-- your skill already allows
IS.learned = function(e)
	return (e.kind == "flight" and e.learned == true) or e.kind == "recipes" or (e.kind == "spells" and e.ability == nil)
		or ((e.kind == "classspells" or e.kind == "rotation" or IS.ability(e)) and rawget(e, "known") == true)
		or ((e.kind == "enchant" or e.kind == "writ" or e.kind == "camp") and e.known == true) -- (OneForAll's enchants: those whose recipe you know)
end
IS.unlearned = function(e)
	return (e.kind == "flight" and e.learned ~= true) or e.kind == "missing" or (e.kind == "rotation" and rawget(e, "lacks") ~= nil) or ((e.kind == "classspells" or IS.ability(e)) and rawget(e, "known") ~= true)
		or (e.kind == "enchant" and e.spell ~= nil and e.known ~= true) or ((e.kind == "writ" or e.kind == "camp") and e.known ~= true)
end
IS.learnable = function(e) return e.kind == "missing" and e.canLearn == true end
IS.canlearn = IS.learnable
IS.flightpaths, IS.taxi = IS.flightpath, IS.flightpath
IS.known, IS.discovered = IS.learned, IS.learned
IS.missing, IS.undiscovered, IS.unknown = IS.unlearned, IS.unlearned, IS.unlearned
IS.professiontrainer = IS.proftrainer
IS.battlemasters, IS.honorvendor, IS.pvpvendors = IS.battlemaster, IS.pvpvendor, IS.pvpvendor
