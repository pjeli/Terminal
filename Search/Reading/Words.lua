local ns = select(2, ...)
local L = ns.L

-- What single words mean in Simple mode: everyday words (E.WORDS: "rare" is q:rare, a soft filter), the game's own words
-- for them, a client's phrases (E.English), strict and stop words, action words ("use", "nearest"), the words for
-- trainers and the people a profession's are called. Moved out of Simple.lua as it was (its table is ns.Easy).

local E = ns.Easy
local Lower = ns.Lower
local IsEmote = E.IsEmote

----------------------------------------------------------------------
-- Everyday words: filters without the key:value
----------------------------------------------------------------------

E.WORDS = {
	poor = "q:poor", junk = "q:poor", grey = "q:poor", gray = "q:poor", common = "q:common", uncommon = "q:uncommon",
	rare = "q:rare", epic = "q:epic", legendary = "q:legendary",
	boe = "is:boe", soulbound = "is:soulbound", bound = "is:soulbound",
	usable = "is:usable", equippable = "is:equippable", craftable = "is:craftable",
	ready = "is:ready", passive = "is:passive", capped = "is:capped", unplaced = "is:unplaced",
	done = "is:done", completed = "is:done", finished = "is:done", earned = "is:done",
	todo = "is:todo", unfinished = "is:todo", unearned = "is:todo",
	undone = "-is:done", uncompleted = "-is:done", incomplete = "-is:done", -- ("undone quests")
	-- ("flight paths i don't know", "... i don't have", "... i haven't got": not learned)
	["dont know"] = "is:unlearned", ["don't know"] = "is:unlearned", ["dont have"] = "is:unlearned", ["don't have"] = "is:unlearned",
	["havent got"] = "is:unlearned", ["haven't got"] = "is:unlearned", ["havent learned"] = "is:unlearned",
	["haven't learned"] = "is:unlearned", ["dont own"] = "is:unlearned", ["don't own"] = "is:unlearned",
	-- consumables and stats: "stamina food", "agility elixir", "mana potion"
	food = "type:food", drink = "type:drink", potion = "type:potion", potions = "type:potion", elixir = "type:elixir",
	elixirs = "type:elixir", flask = "type:flask", bandage = "type:bandage", bandages = "type:bandage", scroll = "type:scroll",
	stamina = "stat:stamina", strength = "stat:strength", agility = "stat:agility", intellect = "stat:intellect",
	spirit = "stat:spirit", armor = "stat:armor",
	-- (two words that mean one thing: SearchText joins them first)
	["attack power"] = "stat:ap", ["spell power"] = "stat:sp", ["spell damage"] = "stat:sp", ["mana regen"] = "stat:mp5",
	["healing power"] = "stat:healing", crit = "stat:crit", mp5 = "stat:mp5",
	["weapon damage"] = "stat:weapondamage",
	-- gear effects (Bonus.lua): "gear that reduces the chance to be dodged or parried", "dagger skill gear" (not "dodge or
	-- parry": a tank's own dodge and parry, the other way round; review)
	expertise = "stat:expertise", ["dodged or parried"] = "stat:expertise", ["dodged and parried"] = "stat:expertise",
	["parried or dodged"] = "stat:expertise", ["parried and dodged"] = "stat:expertise",
	["weapon skill"] = "stat:weaponskill", ["dagger skill"] = "stat:daggerskill", ["sword skill"] = "stat:swordskill",
	["axe skill"] = "stat:axeskill", ["mace skill"] = "stat:maceskill", ["polearm skill"] = "stat:polearmskill",
	["staff skill"] = "stat:staffskill", ["fist skill"] = "stat:fistskill", ["bow skill"] = "stat:bowskill",
	["gun skill"] = "stat:gunskill", ["crossbow skill"] = "stat:crossbowskill", ["thrown skill"] = "stat:thrownskill",
	["wand skill"] = "stat:wandskill",
	-- (1.12.9) procs, Use: effects, moving faster: "trinkets with a proc", "boots that increase run speed"
	proc = "is:proc", procs = "is:proc", ["chance on hit"] = "is:proc", ["when struck"] = "is:proc", onuse = "is:onuse",
	["on use"] = "is:onuse", ["use effect"] = "is:onuse", ["use effects"] = "is:onuse", ["movement speed"] = "is:speed",
	["run speed"] = "is:speed", ["running speed"] = "is:speed", ["mount speed"] = "is:speed", ["move faster"] = "is:speed",
	["run faster"] = "is:speed",
	-- bonuses by where you are (an area type: "biome") or what you fight; the area types' own words as phrases below
	biome = "bonus:area", biomes = "bonus:area", ["biome bonus"] = "bonus:area", ["biome bonuses"] = "bonus:area",
	["area bonus"] = "bonus:area", ["area bonuses"] = "bonus:area", ["creature bonus"] = "bonus:creature",
	-- (an area type's word alone isn't one: it's in names, "Volcanic Leggings", "The Haunted Isle"; 1.8.11, review)
	-- gear that suits you: your level, your class, near what you wear there or better (strict: HARD_WORDS)
	upgrade = "is:upgrade", upgrades = "is:upgrade",
	-- where loot comes from: "raid loot", "dungeon gear". (Not "from quests", "from reputation", "quest gear": review,
	-- 1.0.35, they took lines about other things, "rewards from quests", "reputation from quests", "gear from quests",
	-- and found nothing; without OneForAll no loot comes from a quest)
	["raid loot"] = "source:raid", ["raid gear"] = "source:raid", ["dungeon loot"] = "source:dungeon",
	["dungeon gear"] = "source:dungeon", ["crafted gear"] = "source:crafted", ["reputation gear"] = "source:reputation",
	-- recipes that still give skill (orange and yellow; strict: HARD_WORDS)
	skillup = "is:skillup", skillups = "is:skillup", ["skill up"] = "is:skillup", ["skill ups"] = "is:skillup",
	online = "is:online", offline = "is:offline",
	-- your mail (Mail.lua): "cod", "expiring", "unread"
	cod = "is:cod", expiring = "is:expiring", unread = "is:unread",
	-- what an item is and where it's worn: "shield", "plate", "boots", "ring"
	shield = "type:shield", shields = "type:shield", sword = "type:sword", swords = "type:sword", axe = "type:axe",
	axes = "type:axe", mace = "type:mace", maces = "type:mace", dagger = "type:dagger", daggers = "type:dagger",
	staff = "type:stave", staves = "type:stave", bow = "type:bow", bows = "type:bow", gun = "type:gun", guns = "type:gun",
	crossbow = "type:crossbow", wand = "type:wand", wands = "type:wand", polearm = "type:polearm",
	cloth = "type:cloth", leather = "type:leather", mail = "type:mail", plate = "type:plate",
	head = "slot:head", helm = "slot:helm", helmet = "slot:helmet", neck = "slot:neck", necklace = "slot:necklace",
	amulet = "slot:amulet", shoulder = "slot:shoulder", shoulders = "slot:shoulders", back = "slot:back",
	cloak = "slot:cloak", cape = "slot:cape", chest = "slot:chest", robe = "slot:robe", wrist = "slot:wrist",
	bracers = "slot:bracers", hands = "slot:hands", gloves = "slot:gloves", waist = "slot:waist", belt = "slot:belt",
	legs = "slot:legs", pants = "slot:pants", leggings = "slot:leggings", feet = "slot:feet", boots = "slot:boots",
	ring = "slot:ring", rings = "slot:rings", trinket = "slot:trinket", trinkets = "slot:trinkets", offhand = "slot:offhand",
	-- NPC roles, and the everyday names for them ("nearest repair", "nearest fp", "nearest ah")
	repair = "is:repair", repairs = "is:repair", inn = "is:inn", bank = "is:bank", flight = "is:flight",
	fp = "is:flight", ah = "is:auctioneer", auction = "is:auctioneer", stable = "is:stablemaster",
	vendor = "is:vendor", vendors = "is:vendor", trainer = "is:trainer", trainers = "is:trainer",
	merchant = "is:vendor", merchants = "is:vendor",
	innkeeper = "is:innkeeper", banker = "is:banker", auctioneer = "is:auctioneer",
	flightmaster = "is:flightmaster", stablemaster = "is:stablemaster", questgiver = "is:questgiver",
	-- (and their plurals, and the two-word spellings: "nearest innkeepers" matched names with an s in them, "nearest
	-- flight masters" quartermasters; 0.68.11, review over QuestieDB's real NPCs. "flight master" is the game's word: E.GameRole)
	inns = "is:inn", banks = "is:bank", stables = "is:stablemaster", innkeepers = "is:innkeeper", bankers = "is:banker",
	auctioneers = "is:auctioneer", flightmasters = "is:flightmaster",
	["flight masters"] = "is:flightmaster", stablemasters = "is:stablemaster", ["stable master"] = "is:stablemaster",
	["stable masters"] = "is:stablemaster", questgivers = "is:questgiver", ["quest giver"] = "is:questgiver",
	["quest givers"] = "is:questgiver", ["auction house"] = "is:auctioneer", ["auction houses"] = "is:auctioneer", -- ("nearest auction house": the House of Nobles)
	-- (two words: "nearest spirit healer"; a graveyard is where one stands)
	["spirit healer"] = "is:spirithealer", ["spirit healers"] = "is:spirithealer", ["spirit guide"] = "is:spirithealer",
	graveyard = "is:spirithealer", graveyards = "is:spirithealer",
	-- PvP NPCs: only the real ones ("nearby battlemaster", "nearest pvp vendor", "honor vendor")
	battlemaster = "is:battlemaster", battlemasters = "is:battlemaster",
	-- (0.56.8, a player's comment: "weapon master" alone, the nearest of them)
	weaponmaster = "is:weaponmaster", weaponmasters = "is:weaponmaster", ["weapon master"] = "is:weaponmaster",
	["weapon masters"] = "is:weaponmaster",
	["pvp vendor"] = "is:pvpvendor", ["pvp vendors"] = "is:pvpvendor", ["honor vendor"] = "is:pvpvendor",
	["honor vendors"] = "is:pvpvendor", ["pvp quartermaster"] = "is:pvpvendor", pvp = "is:pvp",
	-- flight paths, and whether you know them ("unlearned flight paths", "nearest unlearned flight master": Flights.lua)
	["flight path"] = "is:flightpath", ["flight paths"] = "is:flightpath", flightpath = "is:flightpath",
	flightpaths = "is:flightpath", ["flight point"] = "is:flightpath", ["flight points"] = "is:flightpath", taxi = "is:flightpath",
	unlearned = "is:unlearned", missing = "is:unlearned", undiscovered = "is:unlearned", unknown = "is:unlearned",
	learned = "is:learned", known = "is:learned", discovered = "is:learned",
	-- what a spell does (0.68.8, the player's pick): "instant spells", "channeled spells", "spells with no cooldown",
	-- "spells that cost no mana", "melee range abilities"; numbers ("30 yards", "cooldown under 10"): PlainNumbers.lua
	instant = "cast:instant", ["instant cast"] = "cast:instant", channeled = "cast:channeled", channelled = "cast:channeled",
	["no cooldown"] = "cd:0", ["no cost"] = "cost:0", ["no mana"] = "cost:0", ["melee range"] = "range:melee",
}

-- The game's own words for them (0.47.12, translations: the client's language). Quality, slot, weapon and armour
-- kinds, roles, standings, classes and professions already come from the client in every language: "selten" is
-- q:rare on a German client, "Rücken" slot:back, "Einhandschwerter" type:sword, "Heiler" is:healer, "Ehrfürchtig"
-- standing:8, "Krieger" and "Bergbau" their trainers. Only for another language than English (English has its own
-- words above), made the first time one is asked for (the game's globals are there by then); a row passes one when
-- the filter says so or its name or text has the word, as the word alone found before.
local SLOT_GLOBALS = {
	INVTYPE_HEAD = "head", INVTYPE_NECK = "neck", INVTYPE_SHOULDER = "shoulder", INVTYPE_CLOAK = "back",
	INVTYPE_CHEST = "chest", INVTYPE_ROBE = "chest", INVTYPE_WRIST = "wrist", INVTYPE_HAND = "hands",
	INVTYPE_WAIST = "waist", INVTYPE_LEGS = "legs", INVTYPE_FEET = "feet", INVTYPE_FINGER = "finger",
	INVTYPE_TRINKET = "trinket", INVTYPE_SHIELD = "shield", INVTYPE_2HWEAPON = "two-hand", INVTYPE_WEAPON = "one-hand",
	INVTYPE_WEAPONMAINHAND = "main hand", INVTYPE_WEAPONOFFHAND = "off hand", INVTYPE_HOLDABLE = "off hand",
	INVTYPE_RANGED = "ranged",
	HEADSLOT = "head", NECKSLOT = "neck", SHOULDERSLOT = "shoulder", BACKSLOT = "back", CHESTSLOT = "chest",
	WRISTSLOT = "wrist", HANDSSLOT = "hands", WAISTSLOT = "waist", LEGSSLOT = "legs", FEETSLOT = "feet",
	FINGER0SLOT = "finger", TRINKET0SLOT = "trinket", MAINHANDSLOT = "main hand", SECONDARYHANDSLOT = "off hand",
}
-- the professions by skill line (C_TradeSkillUI.GetTradeSkillDisplayName) and a spell named like them, trainer: words
local PROF_LINES = { { 171, 2259, "alchemy" }, { 164, 2018, "blacksmithing" }, { 333, 7411, "enchanting" },
	{ 202, 4036, "engineering" }, { 182, 2366, "herbalism" }, { 165, 2108, "leatherworking" }, { 186, 2575, "mining" },
	{ 393, 8613, "skinning" }, { 197, 3908, "tailoring" }, { 185, 2550, "cooking" }, { 129, 3273, "firstaid" },
	{ 356, 7620, "fishing" } }
-- a profession's trainer: word by its skill line (Examples.lua's Advanced suggestions: Questie's titles are English)
E.PROF_WORD = {}
for _, p in ipairs(PROF_LINES) do E.PROF_WORD[p[1]] = p[3] end
local CLASS_WORDS = { WARRIOR = "warrior", PALADIN = "paladin", HUNTER = "hunter", ROGUE = "rogue", PRIEST = "priest",
	SHAMAN = "shaman", MAGE = "mage", WARLOCK = "warlock", DRUID = "druid" }
-- NPC roles by the minimap's tracking menu's names ("Gastwirt", "Aubergiste": "nächster Gastwirt" finds the innkeeper)
local NPC_ROLE_GLOBALS = { MINIMAP_TRACKING_INNKEEPER = "is:innkeeper", MINIMAP_TRACKING_BANKER = "is:banker",
	MINIMAP_TRACKING_AUCTIONEER = "is:auctioneer", MINIMAP_TRACKING_FLIGHTMASTER = "is:flightmaster",
	MINIMAP_TRACKING_REPAIR = "is:repair", MINIMAP_TRACKING_STABLEMASTER = "is:stablemaster",
	MINIMAP_TRACKING_BATTLEMASTER = "is:battlemaster", MINIMAP_TRACKING_TRAINER_CLASS = "is:classtrainer",
	MINIMAP_TRACKING_TRAINER_PROFESSION = "is:proftrainer", MERCHANT = "is:vendor" }
-- the game's words that name someone you'd walk to (E.ROLE_WORDS: "nearest" then keeps to NPCs friendly to you)
local ROLE_SPECS = { ["is:spirithealer"] = true, ["is:innkeeper"] = true, ["is:banker"] = true, ["is:auctioneer"] = true, ["is:flightmaster"] = true,
	["is:repair"] = true, ["is:stablemaster"] = true, ["is:battlemaster"] = true, ["is:classtrainer"] = true,
	["is:proftrainer"] = true, ["is:vendor"] = true }
local gameWords -- word -> filter text (nil until first asked; English: none)
local function Str(v) return type(v) == "string" and v ~= "" and v or nil end
--- The game's own words in the client's language -> the filter each stands for.
function E.GameWords()
	if gameWords then return gameWords end
	gameWords = {}
	local lang = ns.LOCALE or "enUS"
	if lang == "enUS" or lang == "enGB" then return gameWords end
	local function Add(word, spec)
		word = Str(word)
		if not word then return end
		local w = Lower(word):gsub("^%s+", ""):gsub("%s+$", "")
		-- (never a place's word: French Blacksmithing is "Forge", and "nearest forge" found its trainers, not the forge;
		-- 1.3.0 review)
		local I = ns.Integrations
		if I and I.OBJECT_KINDS and I.OBJECT_KINDS[w] then return end
		if w ~= "" and #w >= 2 and rawget(E.WORDS, w) == nil and gameWords[w] == nil and not E.STOP[w] then gameWords[w] = spec end
	end
	for i = 0, 5 do Add(_G["ITEM_QUALITY" .. i .. "_DESC"], "q:" .. i) end
	for g, slot in pairs(SLOT_GLOBALS) do Add(_G[g], "slot:" .. slot:gsub(" ", "_")) end
	local F = ns.Filters
	local sub = (C_Item and C_Item.GetItemSubClassInfo) or _G.GetItemSubClassInfo
	local cls = (C_Item and C_Item.GetItemClassInfo) or _G.GetItemClassInfo
	if F and F.TYPE_IDS and sub then
		for word, ids in pairs(F.TYPE_IDS) do
			if not word:find(" ", 1, true) then
				for _, n in ipairs(ids) do
					local ok, name = pcall(sub, math.floor(n / 100), n % 100)
					if ok then Add(name, "type:" .. word) end
				end
			end
		end
	end
	if F and F.CLASS_WORDS and cls then
		for word, n in pairs(F.CLASS_WORDS) do
			local ok, name = pcall(cls, n)
			if ok then Add(name, "type:" .. word) end
		end
	end
	-- stats by the game's own names ("Ausdauer", "Angriffskraft": "Ausdauer Essen" is "stamina food")
	if F and F.STATS and F.StatGameNames then
		for _, w in ipairs(F.STATS) do
			for _, name in ipairs(F.StatGameNames(w)) do Add(name, "stat:" .. w) end
		end
	end
	-- food and drink: the game names them together ("Speis & Trank"), so the language's own words for each, translated
	-- ("words: ...": | between them)
	for _, lw in ipairs({ { "food", L["words: food"] }, { "drink", L["words: drink"] }, { "weapon damage", L["words: weapon damage"] } }) do
		local said, spec = lw[2], rawget(E.WORDS, lw[1])
		if spec and type(said) == "string" and not said:find("^words: ") then
			for alt in (said .. "|"):gmatch("([^|]*)|") do Add(alt, spec) end
		end
	end
	Add(_G.TANK, "is:tank"); Add(_G.HEALER, "is:healer"); Add(_G.DAMAGER, "is:dps")
	for g, spec in pairs(NPC_ROLE_GLOBALS) do Add(_G[g], spec) end
	for i = 1, 8 do
		Add(_G["FACTION_STANDING_LABEL" .. i], "standing:" .. i)
		Add(_G["FACTION_STANDING_LABEL" .. i .. "_FEMALE"], "standing:" .. i)
	end
	for _, names in ipairs({ _G.LOCALIZED_CLASS_NAMES_MALE or {}, _G.LOCALIZED_CLASS_NAMES_FEMALE or {} }) do
		for token, name in pairs(names) do if CLASS_WORDS[token] then Add(name, "trainer:" .. CLASS_WORDS[token]) end end
	end
	local display = C_TradeSkillUI and C_TradeSkillUI.GetTradeSkillDisplayName
	local spellName = (C_Spell and C_Spell.GetSpellName) or _G.GetSpellInfo
	for _, p in ipairs(PROF_LINES) do
		if display then local ok, name = pcall(display, p[1]) if ok then Add(name, "trainer:" .. p[3]) end end
		if spellName then local ok, name = pcall(spellName, p[2]) if ok then Add(name, "trainer:" .. p[3]) end end
	end
	return gameWords
end
--- The filter one of the game's own words stands for, or nil (E.WORDS answers these too, after its own).
function E.GameWord(w) return type(w) == "string" and E.GameWords()[w] or nil end
function E.ForgetGameWords() gameWords = nil end -- (tests)
-- bonuses (Bonus.lua): an area type's words with "bonus" or "areas" after ("swamp bonus", "gear for city areas": a zone's
-- name alone, "swamp", stays a word), a creature's after "against", "vs" ("against undead", "vs beasts")
do
	local BN = ns.Bonus
	for _, a in ipairs(BN and BN.AREAS or {}) do
		for _, w in ipairs(a.words) do
			for _, after in ipairs({ "bonus", "bonuses", "area", "areas", "gear" }) do
				if rawget(E.WORDS, w .. " " .. after) == nil then E.WORDS[w .. " " .. after] = "bonus:" .. a.key end
			end
		end
	end
	for key, words in pairs(BN and BN.CREATURES or {}) do
		for _, w in ipairs(words) do
			for _, lead in ipairs({ "against", "vs", "versus", "to", "fighting" }) do E.WORDS[lead .. " " .. w] = "bonus:" .. key end
		end
	end
end
-- (1.12.10) "improves renew", "boosts my shadow bolt", "improves my spells": affects:renew, affects:shadow_bolt,
-- affects:mine (Bonus.lua); not a stat ("improves stamina", "improves my chance to hit": those are stat: and words)
-- ("enhance" not one: the Enhancement spec's word, "enhance shaman trinkets"; review)
local AFFECT_LEADS = { improves = true, improve = true, improving = true, affects = true, affect = true, boosts = true,
	boost = true, empowers = true, enhances = true, buffs = true }
E.AFFECT_LEADS = AFFECT_LEADS
E.AFFECT_MOST = 7 -- (the most words one is said in: "improves the duration of my renew spell"; Joins.lua)
local NOT_AFFECTED = {}
for w in ([[chance to by the a an my your me you of with and or for hit crit critical damage healing heal armor stamina
	strength agility intellect spirit attack power defense dodge parry block speed movement run mana health rage energy
	regen resistance resistances stats stat gear skill weapon]]):gmatch("%a+") do NOT_AFFECTED[w] = true end
-- (what a spell has, not a spell: "improves the duration of renew" is renew's; and what isn't a spell at all, "boost
-- reputation"; review)
local SPELL_PARTS = {}
for w in ([[duration effect effects cooldown cooldowns range cost radius chance threat potency length size area time cast
	casting reputation rep experience xp honor gold loot drops]]):gmatch("%a+") do SPELL_PARTS[w] = true end
-- (a spec's own word: "enhancement shaman gear"; not the ones that are a school or a spell's too, frost, holy, feral)
local SPEC_WORDS = {}
for w in ([[arms fury protection prot retribution ret beastmastery marksmanship survival assassination subtlety
	discipline affliction demonology destruction enhancement enh restoration resto balance]]):gmatch("%a+") do SPEC_WORDS[w] = true end
local SPELLS_WORD = { spell = true, spells = true, ability = true, abilities = true }
local JOINING = {} -- ("improves renew and flash heal", "improves renew for priests": not one name)
for w in ([[and or for with to by of in on at that which when while the a an my your]]):gmatch("%a+") do JOINING[w] = true end
--- Is a word one no spell's name has: a class, spec or profession, a kind of thing, or (the name's last word) a slot or
--- item type ("improves renew helm", "enhance shaman trinkets", "improve cooking"; review)?
local function NotSpellWord(x, last)
	local F = ns.Filters
	local one = x:gsub("s$", "")
	if SPEC_WORDS[x] or (F and F.TrainerClass and (F.TrainerClass(x) or F.TrainerClass(one))) then return true end
	if F and F.ProfNamed and #x >= 4 and F.ProfNamed(x) then return true end
	if E.KindWord and E.KindWord(x) and not SPELLS_WORD[x] then return true end
	local spec = rawget(E.WORDS, x)
	-- ("shield": Power Word: Shield, Lightning Shield, Shield Block)
	return last and type(spec) == "string" and (spec:find("^slot:") or spec:find("^type:")) ~= nil and x ~= "shield"
end
function E.AffectsWord(w)
	local lead, rest = w:match("^(%a+) (.+)$")
	if not (lead and AFFECT_LEADS[lead]) then return nil end
	local function Bare(s) return (s:gsub("^my ", ""):gsub("^your ", ""):gsub("^the ", "")) end
	rest = Bare(rest)
	-- "the duration of renew", "the effect of your renew", "the mana cost of renew": the spell after "of"
	local part, spell = rest:match("^([%a ]-) of (.+)$")
	if part then
		local said = part ~= ""
		for x in part:gmatch("%a+") do if not (SPELL_PARTS[x] or NOT_AFFECTED[x]) then said = false end end
		if said then rest = Bare(spell) end
	end
	local words = {}
	for x in rest:gmatch("%S+") do words[#words + 1] = x end
	if #words > 1 and SPELLS_WORD[words[#words]] then words[#words] = nil end
	if #words == 1 and SPELLS_WORD[words[1]] then return "affects:mine" end
	local named = false
	for i, x in ipairs(words) do
		if not x:find("^[%a%-']+$") or SPELLS_WORD[x] or JOINING[x] or SPELL_PARTS[x] then return nil end
		if NotSpellWord(x, i == #words) then return nil end
		if not NOT_AFFECTED[x] then named = true end
	end
	if not named or (#words > 1 and NOT_AFFECTED[words[#words]]) then return nil end -- ("improves attack power",
	                                                                                      -- "improves chance to")
	return "affects:" .. table.concat(words, "_")
end
setmetatable(E.WORDS, { __index = function(_, w) return E.GameWord(w) or E.AffectsWord(w) end })
--- Whether one of the game's own words names an NPC role (or a class's or profession's trainer).
function E.GameRole(w)
	local g = E.GameWord(w)
	return g ~= nil and (ROLE_SPECS[g] or g:find("^trainer:") ~= nil)
end

-- Phrases in the client's language (0.47.12, translations): the top questions as each language asks them, from the
-- translations ("phrases: ..." keys: the language's phrasings, | between them, %s where the thing goes), each made the
-- English line it stands for before the search reads it ("nächster Gastwirt" = "nearest gastwirt", "Mats für
-- Thoriumgürtel" = "mats for thoriumgürtel"). English is always understood too. A key nobody translated is skipped.
E.PHRASES = {
	{ "mats for %s", L["phrases: mats for %s"], "mats" },
	{ "what uses %s", L["phrases: what uses %s"], "uses" },
	{ "where to learn %s", L["phrases: where to learn %s"], "learn" }, -- (before where to get: "the recipe for x")
	{ "where to get %s", L["phrases: where to get %s"], "sources" },
	{ "nearest %s", L["phrases: nearest %s"] },
	{ "where %s", L["phrases: where is %s"] },
	-- Simple mode's questions as each language asks them. A phrasing with no %s is the whole question; words typed
	-- after it follow it ("meine Auktionen verkauft" = "my auctions verkauft": the question's own little words, dates,
	-- filters, as after the English)
	{ "what should i do", L["phrases: what should i do"] },
	{ "quests to turn in", L["phrases: quests to turn in"] },
	{ "quests here", L["phrases: quests here"] },
	{ "what can i craft", L["phrases: what can i craft"] },
	{ "what should i auction", L["phrases: what should i auction"] },
	{ "ah upgrades", L["phrases: ah upgrades"] },
	{ "what is in my bank", L["phrases: what is in my bank"] },
	{ "mounts", L["phrases: mounts"] },
	{ "pets", L["phrases: pets"] },
	{ "toys", L["phrases: toys"] },
	{ "buyback", L["phrases: buyback"] },
	{ "what dropped", L["phrases: what dropped"] },
	{ "what killed me", L["phrases: what killed me"] },
	{ "where should i level", L["phrases: where should i level"] },
	{ "what dungeon should i do", L["phrases: what dungeon should i do"] },
	{ "where should i fish", L["phrases: where should i fish"] },
	{ "spells not on my bars", L["phrases: spells not on my bars"] },
	{ "recipes i'm missing", L["phrases: recipes i'm missing"] },
	{ "recipes i can learn now", L["phrases: recipes i can learn now"] },
	{ "what can i train", L["phrases: what can i train"] },
	{ "upcoming spells", L["phrases: upcoming spells"] },
	{ "quests to drop", L["phrases: quests to drop"] },
	{ "grey quests", L["phrases: grey quests"] },
	{ "quests to share", L["phrases: quests to share"] },
	{ "my lockouts", L["phrases: my lockouts"] },
	{ "where is my body", L["phrases: where is my body"] },
	{ "repair cost", L["phrases: repair cost"] },
	{ "what needs repair", L["phrases: what needs repair"] },
	{ "my auctions", L["phrases: my auctions"] },
	{ "my mail", L["phrases: my mail"] },
	{ "who is dead", L["phrases: who is dead"] },
	{ "who is out of range", L["phrases: who is out of range"] },
	{ "quest upgrades", L["phrases: quest upgrades"] },
	{ "vendor upgrades", L["phrases: vendor upgrades"] },
	{ "quests that reward bags", L["phrases: quests that reward bags"] },
	{ "my attunements", L["phrases: my attunements"] },
	{ "holidays", L["phrases: holidays"] },
	{ "history", L["phrases: history"] },
	{ "untrack quests", L["phrases: untrack quests"] },
	{ "leveling plan", L["phrases: leveling plan"] },
	{ "%s plan", L["phrases: %s plan"] },
	{ "how do i get into %s", L["phrases: how do i get into %s"] },
	{ "spell id %s", L["phrases: spell id %s"] },
	{ "%s talents", L["phrases: %s talents"] },
	{ "what can i train in %s", L["phrases: what can i train in %s"] },
	{ "when do i learn %s", L["phrases: when do i learn %s"] },
	{ "quest for %s", L["phrases: quest for %s"] },
	{ "%s spells", L["phrases: %s spells"] },
}
local phrasePatterns -- { { Lua pattern, English line } } (made once)
local Escape = ns.EscapePattern
local function Alternatives(said)
	local out = {}
	if type(said) ~= "string" or said:find("^phrases: ") then return out end
	for alt in (said .. "|"):gmatch("([^|]*)|") do
		alt = Lower(alt):gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
		local a, b = alt:match("^(.-)%%s(.*)$")
		if a then
			if not b:find("%s", 1, true) then out[#out + 1] = { a, b } end
		elseif alt ~= "" and not alt:find("%", 1, true) then
			out[#out + 1] = { alt } -- (a whole question)
		end
	end
	return out
end
local function Patterns()
	if phrasePatterns then return phrasePatterns end
	phrasePatterns = {}
	for _, ph in ipairs(E.PHRASES) do
		for _, ab in ipairs(Alternatives(ph[2])) do
			local n = #phrasePatterns
			if ab[2] then
				phrasePatterns[n + 1] = { "^" .. Escape(ab[1]) .. "(.+)" .. Escape(ab[2]) .. "$", ph[1],
					len = #ab[1] + #ab[2], n = n + 1 }
			else
				-- (the question alone, or with words after it: those follow the English)
				local q = Escape(ab[1])
				phrasePatterns[n + 1] = { "^" .. q .. "$", ph[1], len = #ab[1], n = n + 1, whole = true }
				phrasePatterns[n + 2] = { "^" .. q .. " (.+)$", ph[1] .. " %s", len = #ab[1], n = n + 2 }
			end
		end
	end
	-- (the longest said first: "wo ist meine Leiche", where is my body, before "wo ist %s", where is; a tie in the list's
	-- order, as before)
	table.sort(phrasePatterns, function(x, y)
		if x.len ~= y.len then return x.len > y.len end
		return x.n < y.n
	end)
	return phrasePatterns
end
function E.ForgetPhrases() phrasePatterns = nil end -- (tests)

-- Chinese is written without spaces: "耐力食物" is stamina and food. In Simple mode a run of Chinese (or Korean)
-- characters made wholly of words Terminal knows in the client's language (the game's: E.GameWords; two or more) is
-- spaced into them; anything else (a name, "治疗药水") is left as typed. 0.69.6
local cjkWords, cjkFrom -- { [word] = true } of the game words with 3-byte characters, the longest's length in characters
local function CjkWords()
	local g = E.GameWords()
	if cjkFrom ~= g then
		cjkFrom, cjkWords = g, { longest = 0 }
		for w in pairs(g) do
			if not w:find("[%z\1-\127]") and w:find("^[\224-\239]") and #w % 3 == 0 then
				cjkWords[w] = true
				if #w / 3 > cjkWords.longest then cjkWords.longest = #w / 3 end
			end
		end
	end
	return cjkWords
end
--- A run of 3-byte characters as the words it's made of (two or more), or nil.
local function SplitRun(run, words)
	local n = #run / 3
	local back = { [0] = 0 } -- (back[i]: where the last word ending at character i starts)
	for i = 1, n do
		for len = math.min(words.longest, i), 1, -1 do
			if back[i - len] ~= nil and words[run:sub((i - len) * 3 + 1, i * 3)] then back[i] = i - len break end
		end
	end
	if back[n] == nil or back[n] == 0 then return nil end
	local parts, i = {}, n
	while i > 0 do table.insert(parts, 1, run:sub(back[i] * 3 + 1, i * 3)); i = back[i] end
	return table.concat(parts, " ")
end
function E.SpaceCjk(text)
	if not text:find("[\224-\239]") or not (E.On and E.On()) then return text end
	local words = CjkWords()
	if words.longest == 0 then return text end
	return (text:gsub("[\224-\239][\128-\191][\128-\191][\224-\239\128-\191]*", function(run)
		if #run % 3 ~= 0 or run:find("[%z\1-\127]") then return run end
		return SplitRun(run, words) or run
	end))
end

--- A line in the client's language as the English line it stands for, else the line as it is.
function E.English(text)
	if type(text) ~= "string" then return text end
	if text:find("[@>|]") or text:find(":[^%s]") or text:find("^%s*[%./!%-]") then return text end
	local out = text
	local lt = Lower(text):gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
	for _, p in ipairs(Patterns()) do
		if p.whole then
			if lt:find(p[1]) then out = p[2] break end
		else
			local what = lt:match(p[1])
			if what and what:find("%S") then out = p[2]:format(what) break end
		end
	end
	out = E.TrainerAsked(out) or (E.On and E.On() and E.JoinHanded(out)) or out
	return E.SpaceCjk(out)
end

-- "where to learn tailoring", "who teaches mining", "where to learn warrior": a profession's or a class's trainers, the
-- nearest first, as "tailoring trainer" lists them; not a recipe or a spell, whose chain says where
local LEARN_LEADS = { "where to learn ", "where do i learn ", "where can i learn ", "how to learn ", "how do i learn ",
	"who teaches ", "where to train ", "where do i train ", "where can i train ", "who trains ", "who can teach me ",
	"who can teach ", "who can train me in ", "who can train ", "teach me ", "learn " }
--- "two handed swords", "2h swords" as one word, "two-handed-swords": that weapon skill alone (trainer:'s word, Npcs.lua);
--- only in a line about trainers.
function E.JoinHanded(text)
	local lt = Lower(text)
	if not (lt:find("hand", 1, true) or lt:find("%f[%w][12]h%f[%W]")) or not lt:find("%f[%a]trainers?%f[%A]") then return text end
	return E.Handed(lt)
end
function E.Handed(lt)
	local F = ns.Filters
	local function Join(hand)
		return function(weapon)
			local w = hand .. "-handed-" .. weapon
			return F and F.TrainerWeapon and F.TrainerWeapon(w) or nil
		end
	end
	for said, hand in pairs({ ["one"] = "one", ["1"] = "one", ["two"] = "two", ["2"] = "two" }) do
		lt = lt:gsub("%f[%w]" .. said .. "[%- ]?hand[ed]*[%- ](%a+)", Join(hand))
		if said == "1" or said == "2" then lt = lt:gsub("%f[%w]" .. said .. "h[%- ](%a+)", Join(hand)) end
	end
	return lt
end
--- Simple mode: the line asking where to learn a profession or a class, as "<it> trainer"; else nil.
function E.TrainerAsked(text)
	if not (E.On and E.On()) then return nil end
	return E.TrainerWords(text)
end
--- The same in either mode (1.15.6: in Advanced mode "who teaches fishing" was the chains', which found the formula of
--- Enchant Gloves - Fishing): Pipes.Canonical leaves such a line, WhereToLearn.lua's ns.TrainersOf answers it.
function E.TrainerWords(text)
	local lt = Lower(text):gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
	for _, lead in ipairs(LEARN_LEADS) do
		if lt:sub(1, #lead) == lead then
			local what = E.Handed(lt:sub(#lead + 1)):gsub("^the ", ""):gsub("^to use ", ""):gsub("^how to use ", "")
			local words = {}
			for w in what:gmatch("%S+") do words[#words + 1] = w end
			if #words == 0 or #words > 3 then return nil end
			if what == "riding" then return "riding trainer" end -- (no profession's: a trainer's title word)
			-- (a weapon's skill, "where to learn swords", "who teaches staves": its weapon masters, as "swords trainer"
			-- lists them. It was What's Training's chain, which began at anything called so, Swordsmith Mitts, 1.16.3;
			-- without QuestieDB's NPCs the chain still answers, with What's Training's own places)
			local F = ns.Filters
			local weapon = false
			for _, w in ipairs(words) do
				if w == "weapon" or w == "weapons" or (F and F.TrainerWeapon and F.TrainerWeapon(w)) then weapon = true end
			end
			if weapon and not ns.providers.npc then return nil end
			if weapon and (words[#words] == "skill" or words[#words] == "skills") then words[#words] = nil end
			-- ("learn fishing" alone may be about recipes: only a weapon's)
			if lead == "learn " and not weapon then return nil end
			local kept, specs = E.TrainerProfs(words, true)
			if specs and #kept == 0 then return table.concat(words, " ") .. " trainer" end
			return nil
		end
	end
	return nil
end

--- Does a "<it> trainer" line name a weapon skill, or weapons? (WhereToLearn.lua)
function E.WeaponSaid(said)
	local F = ns.Filters
	for w in said:gmatch("%S+") do if w == "weapon" or w == "weapons" or (F and F.TrainerWeapon and F.TrainerWeapon(w)) then return true end end
	return false
end

--- Simple mode's words for a chain link in the client's language (its first phrasing, as written), or nil (English's).
function E.LocalPhrase(rel)
	for _, ph in ipairs(E.PHRASES) do
		if ph[3] == rel and #Alternatives(ph[2]) > 0 then
			for alt in (ph[2] .. "|"):gmatch("([^|]*)|") do
				alt = alt:gsub("^%s+", ""):gsub("%s+$", "")
				local _, n = alt:gsub("%%s", "")
				if n == 1 and not alt:find("%%[^s]") then return alt end
			end
		end
	end
end

-- everyday words that are strict filters, never relaxed away when nothing passes ("helm upgrades" lists no helmet you
-- can't wear)
E.HARD_WORDS = { unplaced = true, upgrade = true, upgrades = true, skillup = true, skillups = true, ["skill up"] = true, ["skill ups"] = true,
	battlemaster = true, battlemasters = true, ["pvp vendor"] = true, ["pvp vendors"] = true,
	["honor vendor"] = true, ["honor vendors"] = true, ["pvp quartermaster"] = true,
	weaponmaster = true, weaponmasters = true, ["weapon master"] = true, ["weapon masters"] = true }

-- left out of a search typed like a sentence (only when another word is left)
E.STOP = { a = true, an = true, the = true, of = true, from = true, ["in"] = true, at = true, on = true, with = true,
	that = true, which = true, gives = true, give = true, giving = true, ["for"] = true, by = true, to = true, ["and"] = true,
	drops = true, dropped = true, drop = true, my = true, some = true, any = true, show = true, find = true, me = true,
	is = true, are = true, please = true, pls = true, -- ("nearest mailbox please")
	entrance = true, entrances = true, -- ("deadmines entrance", "nearest dungeon entrance": the dungeon)
	-- (a number's unit said after it: "cooldown under 10 seconds", "range over 20 yards")
	sec = true, secs = true, second = true, seconds = true }
--- The client language's own sentence words, translated ("words: sentence words", | between them: "der", "mit",
--- "gibt"...): left out of a Simple search as the English ones are ("Essen, das Ausdauer gibt"). Run at load, and by
--- the tests.
function E.AddSentenceWords()
	local said = L["words: sentence words"]
	if type(said) ~= "string" or said:find("^words: ") then return end
	for alt in (said .. "|"):gmatch("([^|]*)|") do
		local w = Lower(alt):gsub("^%s+", ""):gsub("%s+$", "")
		if w ~= "" and not w:find("%s") then E.STOP[w] = true end
	end
end
E.AddSentenceWords()

local wordTests = {} -- everyday word -> soft test (made once)
local weights = setmetatable({}, { __mode = "k" }) -- soft test -> how much passing it counts when relaxed

-- quality words count for little when nothing passes every word: "rare shield" for a green shield is still
-- the shield people meant (what something is beats how rare it is)
local WEAK = { poor = true, junk = true, grey = true, gray = true, common = true, uncommon = true, rare = true,
	epic = true, legendary = true }

--- How much an everyday word's test counts in the relaxed ranking (UI:RelaxSoft): 1 for quality words, else 3.
function E.Weight(test) return weights[test] or 3 end

-- the word at the start of a word of the name ("nearest ah" isn't Sarah, "inn" isn't Finn, "ring" isn't Herring)
local wordPatterns = {}
local function NameHas(e, w)
	local ln = rawget(e, "_lname") or (type(e.name) == "string" and Lower(e.name)) or ""
	local pat = wordPatterns[w]
	if not pat then
		-- (a word's start for longer words: "sword" finds Swordsmith Ivan; short ones whole: "ah", "inn")
		pat = "%f[%w]" .. w:gsub("%p", "%%%0") .. (#w < 4 and "%f[%W]" or "")
		wordPatterns[w] = pat
	end
	return ln:find(pat) ~= nil
end

--- A strict everyday word's filter ("upgrades": is:upgrade), made now (F.GearFit reads your level and gear when made),
--- or nil for any other word. `lw`: lowercase. (Easy.Word and Search.lua's Parse alike.)
function E.Strict(lw)
	return E.HARD_WORDS[lw] and ns.Filters and ns.Filters.Parse(E.WORDS[lw]) or nil
end

--- The soft filter an everyday word stands for, or nil: a row passes when the filter says so, or when its
--- name has the word ("bound" still finds "Bound Fire Elemental"). Easy mode only.
function E.Word(w)
	if not E.On() then return nil end
	w = Lower(w)
	-- a strict word ("upgrades") is its filter made now: F.GearFit reads your level and gear when made, so a kept one
	-- would judge by the character as it was ("helm upgrades or boots upgrades" reaches here through the | pieces)
	if E.HARD_WORDS[w] then return E.Strict(w) end
	local spec = E.WORDS[w]
	if not spec then return nil end -- (not an everyday word: nothing kept, or every word typed would stay in the table)
	local t = wordTests[w]
	if t ~= nil then return t or nil end
	local f = ns.Filters and ns.Filters.Parse(spec)
	if not f then wordTests[w] = false return nil end
	if rawget(E.WORDS, w) == nil then -- (the game's own word: as the word alone found, its name or text, or the filter)
		local RowHas = ns.Filters.RowHas
		t = function(e) return f(e) or RowHas(e, w) end
	else
		t = function(e) return f(e) or NameHas(e, w) end
	end
	wordTests[w] = t
	weights[t] = (WEAK[w] or spec:find("^q:")) and 1 or 3
	return t
end

----------------------------------------------------------------------
-- Action words: "use hearthstone", "cast frost nova", "summon raptor", "target hogger", "nearest innkeeper"
----------------------------------------------------------------------

-- The first word of a search can say what to do. `map`: the kinds it looks in, and for each the row's action it
-- runs on Enter ("p" its usual one, "s" its Shift+Enter one); no map: any kind, the usual action (only the word
-- is dropped: "show", "open"). `keep`: only rows it says yes to. `nearest`: NPCs sorted by how far away they are.
E.ACTIONS = {
	use = { label = L["Use"], map = { items = "s", toys = "p", camp = "s" } },
	cast = { label = L["Cast"], map = { spells = "s" } },
	-- (spells too: "summon voidwalker", "summon imp" are a warlock's spells, cast on Enter)
	summon = { label = L["Summon"], map = { mounts = "p", pets = "p", spells = "s" } },
	mount = { label = L["Summon"], map = { mounts = "p" } },
	ride = { label = L["Summon"], map = { mounts = "p" } },
	equip = { label = L["Equip"], map = { items = "s", equipmentset = "p" } },
	wear = { label = L["Wear"], map = { titles = "p", items = "s", equipmentset = "p" } },
	target = { label = L["Target"], map = { npc = "s" } },
	-- ("l": a link to the row in the chat box, for rows whose Shift+Enter is something else)
	link = { label = L["Link in chat"], verb = L["link in chat"], map = { achievements = "s", professions = "s", recipes = "s", talents = "s",
		lootlog = "s", loot = "s", items = "l", spells = "l", quests = "l" } },
	["do"] = { label = L["Do"], map = { slash = "p" }, keep = IsEmote },
	where = { label = L["Where is"], map = { npc = "p", maps = "p", quests = "p", questie = "s", dungeon = "p", raid = "p",
		mailbox = "p", forge = "p", anvil = "p", cookingfire = "p", moonwell = "p", footlocker = "p", flight = "p", book = "p", transport = "p", leyline = "p" } },
	nearest = { label = L["Nearest"], map = { npc = "p" }, nearest = true },
	closest = { label = L["Nearest"], map = { npc = "p" }, nearest = true },
	nearby = { label = L["Nearest"], map = { npc = "p" }, nearest = true },
	-- (the other way round: "farthest innkeeper", sort:-distance)
	farthest = { label = L["Farthest"], map = { npc = "p" }, nearest = true, far = true },
	furthest = { label = L["Farthest"], map = { npc = "p" }, nearest = true, far = true },
	who = { label = L["Who"], map = { who = "p" } },
	show = { label = L["Show"] }, open = { label = L["Open"] }, find = { label = L["Find"] },
}

-- the words that name what an NPC does (not who it is): "nearest" then keeps to NPCs friendly to you
E.ROLE_WORDS = { repair = true, repairs = true, inn = true, innkeeper = true, bank = true, banker = true, flight = true,
	fp = true, flightmaster = true, ah = true, auction = true, auctioneer = true, stable = true, stablemaster = true,
	vendor = true, vendors = true, merchant = true, merchants = true, trainer = true, trainers = true, questgiver = true, battlemaster = true,
	battlemasters = true, ["pvp vendor"] = true, ["pvp vendors"] = true, ["honor vendor"] = true,
	["honor vendors"] = true, ["pvp quartermaster"] = true, pvp = true, ["spirit healer"] = true, ["spirit healers"] = true,
	["spirit guide"] = true, graveyard = true, graveyards = true, weaponmaster = true, weaponmasters = true,
	["weapon master"] = true, ["weapon masters"] = true,
	inns = true, banks = true, stables = true, innkeepers = true, bankers = true, auctioneers = true, flightmasters = true,
	["flight masters"] = true, stablemasters = true, ["stable master"] = true,
	["stable masters"] = true, questgivers = true, ["quest giver"] = true, ["quest givers"] = true,
	["auction house"] = true, ["auction houses"] = true }
setmetatable(E.ROLE_WORDS, { __index = function(_, w) return E.GameRole(w) or nil end }) -- (the game's own words too)

--- "nearset", "neareset", "neares": "nearest" as it's often mistyped (0.56.8, a player's comment), "nearbby" too; a
--- word starting with "nea", within two letters of it (one of "nearby"). (Release review: "newest" and "nearly" were
--- taken for it: words of their own.)
local NOT_NEAR = { nearly = true, neatly = true }
function E.NearTypo(word)
	local D = ns.DidYouMean and ns.DidYouMean.Distance
	if not (D and type(word) == "string" and #word >= 5 and word:sub(1, 3) == "nea" and not NOT_NEAR[word]) then return nil end
	if D(word, "nearest", 2) <= 2 or D(word, "nearby", 1) <= 1 then return E.ACTIONS.nearest end
end

--- The action a search's first word names, or nil (only with another word after it, or an everyday word).
function E.Action(word) return E.On() and (E.ACTIONS[word] or E.NearTypo(word)) or nil end

-- Words naming a kind of thing: "hogger quest", "npcs in westfall", "linen recipes" search that category (Query.lua's
-- Scan.KindWord); `kind`: the one list of it the word names ("mounts")
E.KIND_WORDS = { quest = { cat = "quests" }, quests = { cat = "quests" }, npc = { cat = "npcs" }, npcs = { cat = "npcs" },
	mob = { cat = "npcs" }, mobs = { cat = "npcs" }, creature = { cat = "npcs" }, creatures = { cat = "npcs" },
	spawn = { cat = "npcs" }, spawns = { cat = "npcs" }, -- ("rare spawns in westfall")
	item = { cat = "items" }, items = { cat = "items" }, spell = { cat = "spells" }, spells = { cat = "spells" },
	ability = { cat = "spells" }, abilities = { cat = "spells" }, recipe = { cat = "crafting" }, recipes = { cat = "crafting" },
	mount = { cat = "collections", kind = "mounts" }, mounts = { cat = "collections", kind = "mounts" },
	toy = { cat = "collections", kind = "toys" }, toys = { cat = "collections", kind = "toys" },
	pet = { cat = "collections", kind = "pets" }, pets = { cat = "collections", kind = "pets" },
	achievement = { cat = "collections", kind = "achievements" }, achievements = { cat = "collections", kind = "achievements" } }
-- (and these categories' names in the client's language: "Quêtes", "Zauber")
local KIND_LABELS = { "quests", "npcs", "items", "spells", "crafting", "collections" }
local kindLabels

-- Every list's own names are kind words too: its id, label (the client's language's, as registered) and aliases, each
-- with a plural; built from the lists themselves, so OneForAll's and other addons' are named too. Not the words of a
-- list that mean something else as well (a window's parts, a log, a zone, a tree, a key; KIND_DENY), nor a sentence's
-- little words or an action's; an everyday word (bank, mail, gear) only as yours: "my bank", "linen in my bank"
-- (`mine`). An entry: { ids = { [list id] = true }, mine, filter = Advanced spec added (bags: in:bags) }.
local KIND_DENY = {}
for w in ([[log q ui window frame panel token tokens set sets outfit outfits tree key group party members zone zones place
	location continent body event events theme themes drop dropped drops looted deaths crits combat everywhere storage
	material materials mat mats tradegood tradegoods armor armour weapon weapons equip equipped consume food drink potion
	potions flask elixir scroll craft crafts crafting reagent money coins wealth saved sold ran hist console plugin cmd
	command option options setting settings binding bindings hotkey hotkeys keybind standing faction factions language
	languages proficiency map maps instance instances raid raids dungeon dungeons rested exp xp ah token who bnet ssh
	shared stored syndicator bagnon terminal gmember allspells classabilities classspell classspells spellbook n mob
	vendor ach achieve flight flights fp taxi corpse dura repaircost lockout raidinfo inbox letters
	mybank ability abilities skill skills weaponskill minimap mmb skyborne ley lockpicking lockpick crate crates waylaid stat stats]]):gmatch("%S+") do KIND_DENY[w] = true end
-- (your bags: your items in them)
local KIND_FILTER = { bag = "in:bags", bags = "in:bags", inventory = "in:bags" }
-- (words that are a list's and an ordinary word's, "gold map", "10 slot bag", "gear for next level": the list only as
-- yours, "my gold", "my bags", "my gear")
local KIND_MINE = { gold = true, bag = true, bags = true, inventory = true, gear = true, coins = true }
-- (what players call some lists, in two words, whose words alone mean something else: "slash commands")
local KIND_PHRASES = { ["slash command"] = "slash", ["slash commands"] = "slash", ["console setting"] = "cvars",
	["console settings"] = "cvars", ["console variables"] = "cvars", ["key binding"] = "keybinds", ["key bindings"] = "keybinds",
	["game options"] = "gameoptions", ["game settings"] = "gameoptions", ["pet abilities"] = "spells", ["guild members"] = "guild" }
local providerKinds, providerKindsN
local function Plural(w)
	if w:find("s$") then return nil end
	if w:find("[^aeiou]y$") then return w:sub(1, -2) .. "ies" end
	return w .. "s"
end
--- The lists' own names, as kind words (made again when a list is registered).
function E.ProviderKinds()
	local order = ns.providerOrder or {}
	if providerKinds and providerKindsN == #order then return providerKinds end
	local map = {}
	local function Put(word, id)
		word = ns.Lower(tostring(word or "")):gsub("^%s+", ""):gsub("%s+$", "")
		if #word < 3 or KIND_DENY[word] or word:find("[^%w%s\128-\255]") then return end
		local one = not word:find("%s")
		if one and (E.STOP[word] or E.ACTIONS[word]) then return end
		local mine = one and (KIND_MINE[word] or E.WORDS[word] ~= nil or (E.ROLE_WORDS and E.ROLE_WORDS[word])) or false
		local e = map[word]
		if not e then e = { ids = {}, mine = mine, mineAlone = KIND_MINE[word], filter = KIND_FILTER[word] }; map[word] = e end
		e.ids[id] = true
	end
	for _, id in ipairs(order) do
		local p = ns.providers[id]
		if p and not p.noKind then
			local names = { id, p.label }
			for _, a in ipairs(p.aliases or {}) do names[#names + 1] = a end
			for _, n in ipairs(names) do
				Put(n, id)
				local low = ns.Lower(tostring(n or ""))
				local pl = Plural(low)
				if pl and not KIND_DENY[low] then Put(pl, id) end -- (a word left out: its plural too, "windows")
			end
		end
	end
	for phrase, id in pairs(KIND_PHRASES) do
		if ns.providers[id] then
			local e = map[phrase] or { ids = {} }
			map[phrase] = e
			e.ids[id] = true
		end
	end
	providerKinds, providerKindsN = map, #order
	return map
end
function E.ForgetKinds() providerKinds = nil end -- (tests; a list's names changed)

--- What a (lowercase) word, or two words with a space between, names: { cat, kind } (the kind words above: a category,
--- or the one list), and `ids`, `mine`, `filter` when it's a list's own name; or nil.
local merged = {}
function E.KindWord(w)
	local k = E.KIND_WORDS[w]
	if not k then
		if not kindLabels then
			kindLabels = {}
			for _, id in ipairs(KIND_LABELS) do
				local c = E.BY_ID and E.BY_ID[id]
				local name = c and ns.Lower(tostring(c.label))
				if name and not name:find("%s") then kindLabels[name] = { cat = id } end
			end
		end
		k = kindLabels[w]
	end
	local pk = E.ProviderKinds()[w]
	if k and pk then
		-- (both: the category word's own, with its lists for when it's said alone)
		local m = merged[w]
		if not m or m.of ~= pk then m = { cat = k.cat, kind = k.kind, ids = pk.ids, of = pk }; merged[w] = m end
		return m
	end
	return k or pk
end

-- the people a profession's trainer is said as ("skinner": the nearest skinning trainer; 0.56.8, a player's comment)
E.PROF_PEOPLE = { skinner = "skinning", skinners = "skinning", miner = "mining", miners = "mining", herbalist = "herbalism",
	herbalists = "herbalism", alchemist = "alchemy", alchemists = "alchemy", enchanter = "enchanting", enchanters = "enchanting",
	engineer = "engineering", engineers = "engineering", leatherworker = "leatherworking", leatherworkers = "leatherworking",
	tailor = "tailoring", tailors = "tailoring", blacksmith = "blacksmithing", blacksmiths = "blacksmithing",
	fisherman = "fishing", angler = "fishing" }

-- a word's pieces that are everyday words as their filters ("-boe" -> -is:boe, "sword|axe" -> type:sword|type:axe,
-- rare&sword -> q:rare&type:sword; plain pieces stay words: "-cloth")
local function PieceFilter(neg, a) return neg .. (E.WORDS[a] or a) end
local function AdvancedPart(w) return (w:gsub("([-!]?)([^|&]+)", PieceFilter)) end
E.AdvancedPart = AdvancedPart -- (Search.lua's printed query)

--- "enchanting trainer": with trainer said, a profession among the words (or the start of one: "enchant", "blacksmith")
--- or a class ("mage trainer") is what they teach, trainer:enchanting, not a word in their name or title: the
--- Journeyman Enchanter's title has "enchant", not "enchanting", so "nearest enchanting trainer" found nothing while
--- "nearest enchant trainer" did (Master Mage has no "trainer"). "first aid" is two words; "pet trainer" and "hunter
--- pet trainer" are the pet trainers, trainer:pet; "demon trainer" and "warlock pet trainer" the warlocks' Demon
--- Trainers, trainer:demon; "pet trainer" alone your class's: a warlock's Demon Trainers, anyone else's the pet
--- trainers. Gives the words left and the filters' text, or the words and nil. A search that names one is a nearest
--- search.
function E.TrainerProfs(words, trainerSaid)
	local F = ns.Filters
	local ProfNamed = trainerSaid and F and F.ProfNamed
	if not ProfNamed then return words, nil end
	-- (two words that are one class, not one of the game's here: left as words)
	for k, w in ipairs(words) do
		if (w == "demon" and words[k + 1] == "hunter") or (w == "death" and words[k + 1] == "knight") then return words, nil end
	end
	local pet, demon, warlock, hunter = false, false, false, false
	for k, w in ipairs(words) do
		if w == "hunter" or w == "hunters" then hunter = true end
		if w == "pet" or w == "pets" then pet = true end
		if (w == "demon" or w == "demons") and words[k + 1] ~= "hunter" then demon = true end
		if w == "warlock" or w == "warlocks" then warlock = true end
	end
	if pet or demon then
		-- the warlocks' Demon Trainers ("demon trainer", "warlock pet trainer"), or the hunters' pet trainers ("pet
		-- trainer", "hunter pet trainer"): the words that say which go, whatever else was said stays
		local SAID = { pet = true, pets = true, hunter = true, hunters = true, demon = true, demons = true, warlock = true, warlocks = true }
		local kept = {}
		for _, w in ipairs(words) do if not SAID[w] then kept[#kept + 1] = w end end
		-- ("pet trainer" alone: your class's, the game's class token being the same in every language) (a !t question:
		-- the asker's class, Core/Ask.lua) (an asker whose class isn't known: none, not yours)
		local cls
		if ns.Asker then cls = ns.Asker.class else cls = UnitClass and select(2, UnitClass("player")) end
		if not (demon or warlock or hunter) and cls == "WARLOCK" then warlock = true end
		return kept, { (demon or warlock) and "trainer:demon" or "trainer:pet" }
	end
	-- "my", "class", "weapon(s)", "master(s)" name no one: set aside while the profession, class or weapon is looked
	-- for ("my mining trainer", "fist weapons trainer": trainer:mining, trainer:fist); with none named, "class trainer"
	-- / "my trainer" is your class's (trainer:class) and "weapon trainer" / "weapon master" the weapon masters
	local weaponSaid = false
	for _, w in ipairs(words) do if w == "weapon" or w == "weapons" then weaponSaid = true end end
	-- ("master" is set aside only with "weapon": "master leatherworking trainer" keeps it, a word of the search)
	local ASIDE = { my = true, class = true, weapon = true, weapons = true, master = weaponSaid, masters = weaponSaid }
	local kept, specs, aside = {}, nil, {}
	-- (a rank said with a profession, "expert tailoring trainer": those who can teach it, trainer:tailoring:expert; 1.6.7)
	local rank
	for _, w in ipairs(words) do if F.TRAINER_RANKS and F.TRAINER_RANKS[w] then rank = w end end
	for k, w in ipairs(words) do
		local aid = w == "aid" and words[k - 1] == "first" -- (said with "first": taken with it)
		local prof = not aid and (w ~= "first" or words[k + 1] == "aid") and ProfNamed(w) or nil
		-- (first aid by name only: "firs" isn't it)
		if (prof == "firstaid" or prof == "first aid") and w ~= "firstaid" and not (w == "first" and words[k + 1] == "aid") then
			prof = nil
		end
		if not prof and F.TrainerClass then prof = F.TrainerClass(w) end
		if not prof and F.TrainerWeapon then prof = F.TrainerWeapon(w) end -- ("dagger trainer": its weapon masters)
		if not prof and w == "riding" then prof = w end -- (their title's word: trainer:riding, not "Riding Skill" gloves)
		if prof then
			specs = specs or {}
			local ranked = rank and ProfNamed(w) and not (F.TrainerClass and F.TrainerClass(w))
			specs[#specs + 1] = "trainer:" .. (prof:gsub(" ", "")) .. (ranked and (":" .. rank) or "")
		elseif rank and w == rank then
			-- (said with the profession's spec above)
		elseif ASIDE[w] then
			aside[w] = true
		elseif not aid then
			kept[#kept + 1] = w
		end
	end
	if not specs then
		if weaponSaid then specs = { "is:weaponmaster" }
		-- ("my trainer", "class trainer": your class's; "my riding trainer" names another one: a search, as before)
		elseif (aside.class or aside.my) and #kept == 0 then specs = { "trainer:class" }
		else return words, nil end
		return kept, specs
	end
	-- (several said: any of them, "mining herbalism trainer")
	if #specs > 1 then specs = { table.concat(specs, "|") } end
	return kept, specs
end
