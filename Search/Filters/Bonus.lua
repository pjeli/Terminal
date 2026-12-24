local ns = select(2, ...)
local L = ns.L

-- Bonuses that hang on where you are or what you fight (1.8.1, the player: WoW Forever "has a lot of items and gear pieces
-- that have certain effects depending on what biome you are in or target you are fighting"). Read from the item's own
-- tooltip, the game's text, once per item:
--   area types   "This effect is doubled in Marsh and Swamp areas.", "Increases Spirit by 16 in Cavernous or Underground
--                areas.", "Healing is doubled in Strongholds and Cities."
--   creatures    "+45 Attack Power when fighting Undead.", "Increases damage done to Demons by ...", "+18 Attack Power
--                against Beasts.", Forever's species ("against Trolls", "against the Naga")
-- bonus:haunted, bonus:undead, bonus:troll, bonus:area (any area type), bonus:creature (any creature), is:bonus (either);
-- "| group by bonus" (an item with two goes in both groups: Aggregate.lua's texts). The wording read is English: on other
-- clients nothing is found. bonus:here (1.9.3): an area type where you stand, from the game's own lists of areas
-- (Search/Questions/Biome.lua: "what biome am i in").

local F = ns.Filters
local P = F._
local KEYS, IS = P.KEYS, P.IS
local Lower = ns.Lower
local Secret = ns.Secret

local BN = {}
ns.Bonus = BN

-- The area types, in the order the game's tooltips list them, each with the words a tooltip names it by.
BN.AREAS = {
	{ key = "forest", label = L["Forest and Grassland"], words = { "forest", "forests", "grassland", "grasslands" } },
	{ key = "swamp", label = L["Swamp"], words = { "swamp", "swamps", "marsh", "marshes" } },
	{ key = "wasteland", label = L["Wasteland"], words = { "wasteland", "wastelands" } },
	{ key = "haunted", label = L["Haunted"], words = { "haunted" } },
	{ key = "mountainous", label = L["Mountainous"], words = { "mountainous", "mountain", "mountains" } },
	{ key = "snowy", label = L["Snowy"], words = { "snowy", "snow" } },
	{ key = "desert", label = L["Desert"], words = { "desert", "deserts" } },
	{ key = "stronghold", label = L["Strongholds and Cities"], words = { "stronghold", "strongholds", "city", "cities" } },
	{ key = "cavern", label = L["Cavernous or Underground"], words = { "cavernous", "cavern", "caverns", "underground" } },
	{ key = "volcanic", label = L["Volcanic"], words = { "volcanic" } },
}
local AREA_OF = {} -- a tooltip's word -> its area type
local AREA_BY_KEY = {}
for _, a in ipairs(BN.AREAS) do
	AREA_BY_KEY[a.key] = a
	for _, w in ipairs(a.words) do AREA_OF[w] = a.key end
end

-- The game's creature types, and the species Forever's items name, by the words a tooltip uses (lowercase: a set bonus
-- writes "against undead"). Any other capitalised word after "against", "when fighting" or "done to" counts too
-- ("against the Naga"), unless it's one of NOT_CREATURE.
BN.CREATURES = {
	beast = { "beast", "beasts" }, demon = { "demon", "demons" }, dragonkin = { "dragonkin", "dragon", "dragons" },
	elemental = { "elemental", "elementals" }, giant = { "giant", "giants" }, humanoid = { "humanoid", "humanoids" },
	mechanical = { "mechanical", "mechanicals" }, undead = { "undead" }, critter = { "critter", "critters" },
	troll = { "troll", "trolls" }, ogre = { "ogre", "ogres" }, naga = { "naga", "nagas" }, murloc = { "murloc", "murlocs" },
	gnoll = { "gnoll", "gnolls" }, kobold = { "kobold", "kobolds" }, harpy = { "harpy", "harpies" },
	centaur = { "centaur", "centaurs" }, satyr = { "satyr", "satyrs" }, quilboar = { "quilboar", "quilboars" },
	trogg = { "trogg", "troggs" }, furbolg = { "furbolg", "furbolgs" }, scourge = { "scourge" },
}
local CREATURE_OF = {}
for key, words in pairs(BN.CREATURES) do for _, w in ipairs(words) do CREATURE_OF[w] = key end end
-- (what follows "against" that isn't a foe: you, schools, kinds of attack, sides)
local NOT_CREATURE = {}
for w in ([[you your yourself them it its him her all any a an that this these those each other enemy enemies target
	targets foe foes opponent opponents player players creature creatures monster monsters magic spell spells attack
	attacks ranged melee physical fire frost shadow nature arcane holy fear stun stuns silence poison poisons disease
	diseases curse curses horde alliance damage harm critical falling up nearby]]):gmatch("%a+") do NOT_CREATURE[w] = true end

-- the words before a foe: "+45 Attack Power when fighting Undead", "damage done to Demons", "vs. Beasts"
local FOE_LEADS = { "when fighting ", "against ", "done to ", "versus ", "vs. ", "vs " }
-- the words of a place list: joining words, the word that closes it ("areas"), words that end it after an area word
local JOIN = { ["and"] = true, ["or"] = true, the = true }
local LEAD = { all = true, any = true } -- (only before the first area word: "in all Forest areas")
local CLOSERS = { area = true, areas = true, region = true, regions = true, zone = true, zones = true }
local ENDS = { ["while"] = true, when = true, during = true, ["for"] = true, ["if"] = true, by = true }

--- A word's key for its species: lowercase, a plural's s off ("trolls" troll, "harpies" harpy).
local function Stem(w)
	w = Lower(w)
	if CREATURE_OF[w] then return CREATURE_OF[w] end
	if #w > 4 and w:sub(-3) == "ies" then return w:sub(1, -4) .. "y" end
	if #w > 3 and w:sub(-1) == "s" and w:sub(-2) ~= "ss" then return w:sub(1, -2) end
	return w
end
BN.Stem = Stem

--- The area types one place list names, right after an " in " ("Marsh and Swamp areas while mounted"), or nil when it
--- isn't one ("Stormwind City", "the city of Ironforge").
local function PlaceList(clause, found)
	local any, closed, got = false, false, {}
	for word in clause:gmatch("[%a']+") do
		local k = AREA_OF[word]
		if k then
			got[#got + 1] = k
			any, closed = true, false
		elseif CLOSERS[word] and any then
			closed = true
		elseif JOIN[word] or (LEAD[word] and not any) then
			-- (joining: "Marsh and Swamp", "Forest areas and Swamp areas")
		elseif any and (closed or ENDS[word]) then
			break
		else
			return false
		end
	end
	if not any then return false end
	for _, k in ipairs(got) do found[k] = true end
	return true
end

local Plain = ns.Plain

--- What one tooltip line gives a bonus for: adds area keys to `areas` and creature keys to `foes` (key -> its word as
--- the tooltip writes it).
function BN.ReadLine(text, areas, foes)
	if type(text) ~= "string" or text == "" then return end
	-- (a line with none of the words a bonus is said with isn't lowercased and read: most of a tooltip; a third of a
	-- first read's cost)
	if not (text:find("[Ii]n ") or text:find("gainst", 1, true) or text:find("ighting", 1, true) or text:find("one to", 1, true)
		or text:find("[Vv]s") or text:find("ersus", 1, true)) then return end
	local plain = Plain(text)
	local low = Lower(plain)
	if low:find('^%s*"') then return end -- (flavour text is quoted: never a bonus)
	local lowIn = " " .. low -- (a line starting "In Haunted areas, ...": its " in " too)
	-- places: each " in " followed by a list of area types only
	local from = 1
	while true do
		local _, b = lowIn:find(" in ", from, true)
		if not b then break end
		local clause = lowIn:sub(b + 1):match("^[^%.;:,%(]*") or ""
		PlaceList(clause, areas)
		from = b
	end
	-- foes: the word after "against", "when fighting", "done to" (a leading "the" passed over)
	local same = #low == #plain -- (an English line lowercases byte for byte: the word's own capitals can be read)
	for _, lead in ipairs(FOE_LEADS) do
		local at = 1
		while true do
			local _, b = low:find(lead, at, true)
			if not b then break end
			at = b + 1
			local s = b + 1
			local the = low:match("^the%s+", s)
			if the then s = s + #the end
			local word = low:match("^[%a'%-]+", s)
			if word then
				word = word:gsub("'s$", ""):gsub("'$", "")
				local key = CREATURE_OF[word]
				local shown = same and plain:sub(s, s + #word - 1) or word
				if not key and same and shown:find("^%u") and not NOT_CREATURE[word] and #word > 2 then key = Stem(word) end
				if key and not foes[key] then foes[key] = shown end
			end
		end
	end
end

-- Gear effects read from the same tooltips (1.12.7, the player: "searching for 'reduces chance to be dodged and parried'
-- style gear, and also for gear that gives weapon skill bonuses"): stat:expertise, stat:weaponskill, stat:daggerskill.
-- Forever's items give them as Equip and set lines, not item stats: "Reduces the chance for your attacks to be dodged or
-- parried by 2%.", "Increased Daggers +7.", "Increased Two-handed Swords +4." English wording only, as bonus:.
BN.SKILLS = { -- a skill's key -> how a tooltip names it
	dagger = "Daggers", sword = "Swords", ["2hsword"] = "Two-handed Swords", axe = "Axes", ["2haxe"] = "Two-handed Axes",
	mace = "Maces", ["2hmace"] = "Two-handed Maces", polearm = "Polearms", staff = "Staves", fist = "Fist Weapons",
	bow = "Bows", gun = "Guns", crossbow = "Crossbows", thrown = "Thrown", wand = "Wands",
}
-- a tooltip's name for a skill, lowercase without spaces or dashes ("twohandedswords"; "+5 Dagger skill": singular) -> key
local SKILL_OF = {}
for key, name in pairs(BN.SKILLS) do
	local flat = Lower(name):gsub("[%s%-]", "")
	SKILL_OF[flat] = key
	SKILL_OF[(flat:gsub("twohanded", "twohand"))] = key
end
for flat, key in pairs({ dagger = "dagger", sword = "sword", twohandedsword = "2hsword", axe = "axe", twohandedaxe = "2haxe",
	mace = "mace", twohandedmace = "2hmace", polearm = "polearm", staff = "staff", fistweapon = "fist", bow = "bow", gun = "gun",
	crossbow = "crossbow", wand = "wand" }) do SKILL_OF[flat] = key end
local function SkillOf(name) return SKILL_OF[(name:gsub("[%s%-]", ""))] end

-- (1.12.9, the player: "build for all of those") is:proc (a chance on hit, when struck), is:onuse (a Use: effect on
-- gear), is:speed (makes you move faster: run, mount, swim speed; not attack or casting speed, nor a proc that slows a foe)
local SPEED = { run = true, running = true, movement = true, mount = true, mounted = true, riding = true, walk = true,
	walking = true, swim = true, swimming = true }
-- (a chance "to" something is a proc unless it's a stat said so: "+5% chance to resist Fear", "1% chance to dodge")
local PROC_LEADS = { "%d%% chance to ", "ha[sv]e? a chance to ", ": chance to " }
local NOT_PROC = { resist = true, dodge = true, parry = true, block = true, hit = true, crit = true, critically = true,
	be = true, get = true }
--- One "<word> speed" (at: where it starts) of a lowercase line: moving faster when its sentence increases it and
--- nothing before it in that sentence slows ("reduces the movement speed of nearby enemies"); fx.m the percent (0: none said).
local function Faster(low, at, fx)
	local from = 1
	for p in low:sub(1, at - 1):gmatch("%.%s+()") do from = p end
	local stop = low:find("%.%s", at) or #low
	local sentence, before = low:sub(from, stop), low:sub(from, at - 1)
	if not (sentence:find("increas", 1, true) or sentence:find("faster", 1, true)) then return end
	if before:find("reduc", 1, true) or before:find("slow", 1, true) or before:find("decreas", 1, true) then return end
	local n = tonumber(low:sub(at, stop):match("by (%d+%.?%d*)%s*%%")) or 0
	fx.m = math.max(fx.m or 0, n)
end

-- (1.12.10) affects:<spell>: the spells, abilities and schools an Equip:, Set: or Use: line names ("Increases the duration
-- of your Renew spell by 3 sec.", "Increases damage done by Shadow spells", "while in Bear, Cat, or Travel Form"): its
-- capitalised words, a sentence's first word not counted, nor these (stats, resources, an area type's or creature's)
local NOT_NAME = {}
for w in ([[equip use set chance on hit when while only your you the a an and or of attack power armor defense stamina
	strength agility intellect spirit resistance resistances rating energy rage mana health focus combo points damage
	healing critical strike crit dodge parry block expertise haste sec seconds min minutes hour this effect effects spell
	spells ability abilities cooldown cooldowns]]):gmatch("%a+") do NOT_NAME[w] = true end
local function NotName(w)
	local lw = Lower(w)
	return NOT_NAME[lw] or AREA_OF[lw] or CREATURE_OF[lw] or CREATURE_OF[Stem(lw)] or false
end
BN.NAMES_MAX = 6 -- (an item's names kept at most)
--- The names (ns.Norm'd: "renew", "travelform") an Equip:, Set: or Use: line gives, into fx.a (a list).
function BN.ReadNames(text, fx)
	local plain = Plain(text)
	local body = plain:match("^%s*Equip:%s*(.+)$") or plain:match("^%s*%(%d+%)%s*Set:%s*(.+)$")
		or plain:match("^%s*Set:%s*(.+)$") or plain:match("^%s*Use:%s*(.+)$")
	if not body or body:find("^Increased [%a%s%-]+ %+%d") then return end -- (a weapon skill's line: stat:daggerskill)
	-- (a Use:'s "(2 Min Cooldown)", "(30 Sec Cooldown)" names nothing: every on-use item had "cooldown", review)
	body = body:gsub("%b()", function(p) if p:find("[Cc]ooldown") or p:find("^%(%s*%d") then return " " end end)
	local run, lastEnd, first = {}, nil, true
	local function Flush()
		local named = false -- (not only stats' and resources' words: "Attack Power", "Mana"; "Healing Touch" is one)
		for _, w in ipairs(run) do if not NotName(w) then named = true break end end
		if named then
			local name = ns.Norm(table.concat(run, " "))
			fx.a = fx.a or {}
			local seen = false
			for _, n in ipairs(fx.a) do if n == name then seen = true break end end
			if not seen and #name > 2 and #fx.a < BN.NAMES_MAX then fx.a[#fx.a + 1] = name end
		end
		run = {}
	end
	for s, word, e in body:gmatch("()([%a][%a%-']*)()") do
		local gap = lastEnd and body:sub(lastEnd, s - 1) or ""
		if gap ~= " " then Flush() end
		if gap:find("[%.!?:]") then first = true end
		if first then
			first = false -- (a sentence's first word: "Increases", "Summons")
		elseif word:find("^%u") then
			run[#run + 1] = word
		else
			Flush()
		end
		lastEnd = e
	end
	Flush()
end

--- What one tooltip line gives of these: fx.x (less chance to be dodged or parried, the percent; 0 when it says none),
--- fx.s (skill key -> points), fx.p (a proc), fx.u (a Use: effect), fx.m (moving faster, the percent; 0: none said),
--- fx.a (the spells and schools it names: affects:).
function BN.ReadGear(text, fx)
	if type(text) ~= "string" or text == "" then return end
	-- (not a proc's line: "Chance on hit: ... 50 Nature damage" doesn't make Nature spells better)
	if (text:find("Equip:", 1, true) or text:find("Set:", 1, true) or text:find("Use:", 1, true))
		and not text:find("hance on", 1, true) and not text:find("truck", 1, true) and not text:find("%% chance") then
		BN.ReadNames(text, fx)
	end
	-- (most lines have none of these words: not lowercased and read)
	if not (text:find("odged", 1, true) or text:find("arried", 1, true) or text:find("xpertise", 1, true)
		or text:find("ncreased", 1, true) or text:find("kill", 1, true) or text:find("hance", 1, true)
		or text:find("truck", 1, true) or text:find("peed", 1, true) or text:find("Use:", 1, true)) then return end
	local low = Lower(Plain(text))
	if low:find('^%s*"') then return end -- (flavour text)
	-- a proc: "Chance on hit: ...", "Chance on melee attack to ...", "When struck in combat has a 2% chance of ...",
	-- "2% chance on hit to ...", "Your spells have a chance to ..." (not "Increases your chance to dodge", a stat)
	-- (not a stat said as a chance: "+5% chance to resist Fear", "a 1% chance to dodge"; review)
	if low:find("chance on %a") or low:find("when struck", 1, true) or low:find("%d%% chance o[fn] ")
		or low:find(": chance o[fn] ") then
		fx.p = true
	end
	if not fx.p then
		for _, lead in ipairs(PROC_LEADS) do
			for word in low:gmatch(lead .. "(%a+)") do
				if not NOT_PROC[word] then fx.p = true break end
			end
		end
	end
	if low:find("^%s*use:") then fx.u = true end
	-- moving faster: "Increases run speed by 8%.", "Minor Mount Speed Increase", "Increases the speed of your mount by 3%",
	-- "When struck ... a chance to increase your movement speed" (not "reduces movement speed by 50%": a foe slowed; each
	-- sentence on its own, "Reduces the movement speed of nearby enemies by 50%. Increases your run speed by 40%": review)
	for at, word in low:gmatch("()(%a+) speed") do
		if SPEED[word] then Faster(low, at, fx) end
	end
	for at, word in low:gmatch("()speed of your (%a+)") do
		if SPEED[word] then Faster(low, at, fx) end
	end
	-- your attacks dodged or parried less often (not "when you are parried or dodged, heals you": an enchant's proc)
	if (low:find("dodged", 1, true) or low:find("parried", 1, true)) and low:find("reduces", 1, true) and low:find("attack", 1, true) then
		local n = tonumber(low:match("by (%d+%.?%d*)%s*%%")) or tonumber(low:match("(%d+%.?%d*)%s*%%"))
		fx.x = (fx.x or 0) + (n or 0)
	elseif low:find("expertise", 1, true) then -- ("Increases your expertise rating by 8": a client that says it so)
		local n = tonumber(low:match("expertise%D-(%d+)")) or tonumber(low:match("(%d+)%D-expertise"))
		fx.x = (fx.x or 0) + (n or 0)
	end
	-- weapon skills: "Increased Daggers +7.", "+5 Dagger skill"
	local function Skill(name, n)
		local key = name and SkillOf(name)
		n = tonumber(n)
		if key and n then
			fx.s = fx.s or {}
			fx.s[key] = (fx.s[key] or 0) + n
		end
	end
	for name, n in low:gmatch("increased ([%a%s%-]-) %+(%d+)") do Skill(name, n) end
	for n, name in low:gmatch("%+(%d+) ([%a%s%-]-) skill") do Skill(name, n) end
end

-- item id -> its bonuses ({ { key = "haunted", area = true }, { key = "undead" } ... }), or false: none. Kept for good
-- (a tooltip's text doesn't change); an item still loading isn't kept. Only gear, weapons and consumables are read (a
-- tooltip per item: AtlasLoot's thousands of recipes and materials never have one).
local kept = {}
local gear = {} -- item id -> its gear effects ({ x = 2, s = { dagger = 7 } }: BN.ReadGear), or false: none; kept with kept
local labels = {} -- a creature key -> how its first tooltip wrote it ("Undead", "Trolls")
local READ = { [0] = true, [2] = true, [4] = true } -- (Consumable, Weapon, Armor)

-- Items the game hasn't loaded (most of AtlasLoot's: @loot bonus:troll; 1.8.5, the player: "why can I not look at @loot
-- that has bonuses against trolls / biome?"; a search asked 40 at most and waited 9 s, so @loot found next to nothing):
-- queued, asked of the server a batch at a time (BN.BATCH every BN.EVERY s, not in combat), and read as they come in;
-- the search shown is run again as they do (BN.REDO s apart at most) and its footer says how many are left. What was
-- read is kept across sessions for this client build (db.bonusIndex), so the next session's search is instant.
BN.BATCH, BN.EVERY, BN.REDO, BN.GIVE_UP = 40, 0.5, 2, 30
local queue, head, queued, waiting = {}, 1, {}, {} -- (ids in order, the next one's index, queued, asked: id -> when)
local nWaiting = 0
local pumping, redoAt, redoWaiting = false, 0, false
-- (asked and never answered within BN.GIVE_UP: not asked again this session, nor waited for: its search ran again
-- every 30 s and the footer's note never went; 1.8.8, review)
local gaveUp = {}
local skipped = {} -- (not read for their item class, recipes and materials: kept false, not written to the saved file)
local dirty = false -- (something read or cleared since the saved file was read: written at logout only then)
BN.wantedText = nil -- (the prompt the search with a bonus filter was made for (UI:Search clears it): run again as items
                    -- come in while it's still typed)

F.ClearBonuses = function() kept, gear, skipped = {}, {}, {} end
function BN.ForgetForTests()
	kept, gear, labels, gaveUp, skipped, dirty = {}, {}, {}, {}, {}, false
	queue, head, queued, waiting, nWaiting, pumping = {}, 1, {}, {}, 0, false
	redoAt, redoWaiting = 0, false
	BN.wantedText, BN.loaded = nil, nil
	if BN.Listen then BN.Listen() end
end
--- .saved clear bonuses: what was read this session goes too (else written back at logout; 1.8.8, review).
function BN.Clear()
	kept, gear, skipped = {}, {}, {}
	BN.loaded = true -- (nothing kept to read back: cleared)
	dirty = false -- (the saved file's copy went with .saved clear: nothing to write back)
end

-- (kept across sessions: "<build>/<format>" and the items read as "id=" (none) or "id=haunted,f:undead:Undead,x:2,k:dagger:7",
-- one string; a new client build reads them all again: a hotfix may reword a tooltip. Format 2 (1.12.7): gear effects too,
-- so what an older one kept is read again; 3 (1.12.9): "p" a proc, "u" a Use: effect, "m:8" moving faster; 4 (1.12.10):
-- "a:renew/shadow" the names affects: looks at; 5 (review): a Use:'s "(2 Min Cooldown)" no longer a name, a "chance to
-- resist" no proc, a second speed on a line read, a mount's speed)
local FORMAT = 5
local function Build()
	local v, b -- (not "x and GetBuildInfo()": that keeps its first value only, and the build number never counted)
	if _G.GetBuildInfo then v, b = GetBuildInfo() end
	return tostring(v or "?") .. "." .. tostring(b or "?") .. "/" .. FORMAT
end
BN.Build = Build
--- What an item's bonuses and gear effects are written as, kept: "" (none), "haunted,f:undead:Undead,x:2,k:dagger:7".
local function Pack(list, fx)
	local out = {}
	for _, b in ipairs(list or {}) do
		out[#out + 1] = b.area and b.key or ("f:" .. b.key .. ":" .. (labels[b.key] or b.key):gsub("[,:;=]", ""))
	end
	if fx then
		if fx.x then out[#out + 1] = ("x:%g"):format(fx.x) end
		local ks = {}
		for k in pairs(fx.s or {}) do ks[#ks + 1] = k end
		table.sort(ks)
		for _, k in ipairs(ks) do out[#out + 1] = ("k:%s:%d"):format(k, fx.s[k]) end
		if fx.p then out[#out + 1] = "p" end
		if fx.u then out[#out + 1] = "u" end
		if fx.m then out[#out + 1] = ("m:%g"):format(fx.m) end
		if fx.a then out[#out + 1] = "a:" .. table.concat(fx.a, "/") end
	end
	return table.concat(out, ",")
end
--- A kept string back: its bonuses (a list, or false) and its gear effects (or false).
local function Unpack(s)
	if s == "" then return false, false end
	local out, fx = {}, nil
	for part in s:gmatch("[^,]+") do
		local key, label = part:match("^f:([^:]+):(.*)$")
		local x = part:match("^x:([%d%.]+)$")
		local skill, n = part:match("^k:([^:]+):(%d+)$")
		local m = part:match("^m:([%d%.]+)$")
		local names = part:match("^a:(.+)$")
		if names then
			fx = fx or {}
			fx.a = {}
			for n in names:gmatch("[^/]+") do fx.a[#fx.a + 1] = n end
		elseif part == "p" or part == "u" then
			fx = fx or {}
			fx[part] = true
		elseif m then
			fx = fx or {}
			fx.m = tonumber(m)
		elseif key then
			out[#out + 1] = { key = key }
			if label ~= "" and not labels[key] then labels[key] = label end
		elseif x then
			fx = fx or {}
			fx.x = tonumber(x)
		elseif skill and BN.SKILLS[skill] then
			fx = fx or {}
			fx.s = fx.s or {}
			fx.s[skill] = tonumber(n)
		elseif AREA_BY_KEY[part] then
			out[#out + 1] = { key = part, area = true }
		end
	end
	return #out > 0 and out or false, fx or false
end
--- The items read in an earlier session of this build, back into the cache (once, when first asked).
function BN.LoadKept()
	if BN.loaded then return end
	local db = ns.db
	if not db then return end -- (the saved data not there yet: tried again)
	BN.loaded = true
	local x = db.bonusIndex
	if type(x) ~= "table" or x.build ~= Build() or type(x.items) ~= "string" then return end
	for id, s in x.items:gmatch("(%d+)=([^;]*)") do
		id = tonumber(id)
		if id and kept[id] == nil then kept[id], gear[id] = Unpack(s) end
	end
end
--- Write what was read for the next session (at logout).
function BN.SaveKept()
	local db = ns.db
	if not (db and dirty) then return end -- (nothing new: the saved copy stays as it is; a whole rewrite at every
	                                       -- logout and /reload cost tens of milliseconds with thousands kept)
	BN.LoadKept() -- (an earlier session's, not read this session, kept too)
	local parts = {}
	for id, c in pairs(kept) do if not skipped[id] then parts[#parts + 1] = id .. "=" .. Pack(c or nil, gear[id] or nil) end end
	db.bonusIndex = #parts > 0 and { build = Build(), items = table.concat(parts, ";") } or nil
	dirty = false
end

local function Lines(id)
	local TI = C_TooltipInfo
	if not (TI and TI.GetItemByID) then return nil end
	local ok, info = pcall(TI.GetItemByID, id)
	if not (ok and type(info) == "table" and type(info.lines) == "table") then return nil end
	return info.lines
end

--- An item's class (0 consumable, 2 weapon, 4 armor...), or nil.
local function ClassOf(id)
	local get = C_Item and C_Item.GetItemInfoInstant
	if not get then return nil end
	local ok, iid, _, _, _, _, classID = pcall(get, id)
	if ok and iid == id and type(classID) == "number" then return classID end
end

--- An item's bonuses (a list, or false for none), or nil while the game is still loading it (asked for; F.loading set,
--- the search runs again once it's in).
function BN.Of(id)
	if type(id) ~= "number" then return false end
	if not BN.loaded then BN.LoadKept() end
	local c = kept[id]
	if c ~= nil then return c end
	local classID = ClassOf(id)
	if classID and not READ[classID] then
		kept[id], gear[id], skipped[id] = false, false, true
		return false
	end
	if gaveUp[id] then return nil end -- (the server never answered: none, this session)
	local cached = C_Item and C_Item.IsItemDataCachedByID
	if cached then
		local ok, yes = pcall(cached, id)
		if ok and yes == false then
			BN.Queue(id)
			-- (the search isn't run again by RetryWhenLoaded for these, every 1.1 s: Redo does as they come in; it
			-- isn't kept for the next keystroke to narrow from, nor answered with close spellings)
			F.bonusLoading = true
			if not BN.wantedText then BN.Want() end -- (group by bonus, the bar's Group: no bonus: filter typed)
			return nil
		end
	end
	return BN.Read(id)
end

--- Read an item the game has: its tooltip's bonuses, kept (nil: its tooltip is still coming in).
function BN.Read(id)
	local c
	local lines = Lines(id)
	if not lines then return false end
	local areas, foes, fx = {}, {}, {}
	for i, l in ipairs(lines) do
		local t = type(l) == "table" and l.leftText
		if type(t) == "string" and not Secret(t) then
			-- (a tooltip still coming in: "Retrieving item information", or no name yet)
			if (i == 1 and t == "") or (RETRIEVING_ITEM_INFO and t == RETRIEVING_ITEM_INFO) then
				F.loading = true
				return nil
			end
			if i > 1 then BN.ReadLine(t, areas, foes); BN.ReadGear(t, fx) end
		end
	end
	local out = {}
	for _, a in ipairs(BN.AREAS) do if areas[a.key] then out[#out + 1] = { key = a.key, area = true } end end
	local fk = {}
	for key, shown in pairs(foes) do
		fk[#fk + 1] = key
		if not labels[key] then labels[key] = ns.UpperFirst(shown) end
	end
	table.sort(fk)
	for _, key in ipairs(fk) do out[#out + 1] = { key = key } end
	c = #out > 0 and out or false
	-- (every potion has a Use:, an oil "a 15% chance of": is:onuse and is:proc are gear's, 1.12.9)
	if (fx.p or fx.u) and ClassOf(id) == 0 then fx.p, fx.u = nil, nil end
	kept[id], gear[id] = c, next(fx) ~= nil and fx or false
	dirty = true
	return c
end

--- An item's gear effects ({ x = 2, s = { dagger = 7 } }, or false: none), or nil while it's still being read (BN.Of:
--- asked for, the search runs again).
function BN.GearOf(id)
	if BN.Of(id) == nil then return nil end
	local g = gear[id]
	if g == nil then return false end -- (an id that isn't a number, or kept by hand: none)
	return g
end

-- the search shown, run again once items came in (not more often than BN.REDO), while its line is still typed
local function Redo()
	local UI = ns.UI
	local now = GetTime()
	if redoWaiting then return end
	if now < redoAt then
		redoWaiting = true
		C_Timer.After(redoAt - now, function() redoWaiting = false; Redo() end)
		return
	end
	redoAt = now + BN.REDO
	-- (not in combat: a whole search of thousands of rows; after it)
	if InCombatLockdown and InCombatLockdown() then
		redoWaiting = true
		C_Timer.After(5, function() redoWaiting = false; Redo() end)
		return
	end
	if not (UI and UI.QuietRedo and UI.IsShown and UI:IsShown() and BN.wantedText and UI.edit and UI.edit:GetText() == BN.wantedText) then return end
	UI:QuietRedo(true) -- (what it finds put up, not held for F5 each time a few more came in)
end
BN.Redo = Redo

--- How many items are still to be read (queued or asked of the server).
function BN.Left() return (#queue - head + 1) + nWaiting end

local Pump
--- An item the game hasn't loaded: asked of the server in the background, read once it's in.
function BN.Queue(id)
	if queued[id] or waiting[id] or gaveUp[id] then return end
	queued[id] = true
	queue[#queue + 1] = id
	if not pumping then pumping = true; C_Timer.After(0, Pump) end
end

local frame
--- The server's answers listened for only while some are awaited (item events fire for everything in the game).
function BN.Listen()
	if not frame then return end
	if nWaiting > 0 then pcall(frame.RegisterEvent, frame, "ITEM_DATA_LOAD_RESULT")
	else pcall(frame.UnregisterEvent, frame, "ITEM_DATA_LOAD_RESULT") end
end

local function Done(id, c)
	if waiting[id] then
		waiting[id] = nil
		nWaiting = nWaiting - 1
		if nWaiting == 0 then BN.Listen() end
	end
	if c ~= nil then kept[id], dirty = c, true end
	if c == false then gear[id] = false end
end

Pump = function()
	if InCombatLockdown and InCombatLockdown() then return C_Timer.After(5, Pump) end
	local now, n = GetTime(), 0
	-- (asked long ago and never answered: let go; asked again next time a search meets it)
	for id, at in pairs(waiting) do if now - at > BN.GIVE_UP then gaveUp[id] = true; Done(id) end end
	local read = false
	while n < BN.BATCH and head <= #queue do
		local id = queue[head]
		head = head + 1 -- (left in place: a hole at the front would make #queue unreliable)
		queued[id] = nil
		n = n + 1
		local cached = C_Item and C_Item.IsItemDataCachedByID
		local ok, yes = true, true
		if cached then ok, yes = pcall(cached, id) end
		if ok and yes == false then
			if C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
			waiting[id], nWaiting = now, nWaiting + 1
			if nWaiting == 1 then BN.Listen() end
		elseif kept[id] == nil then
			BN.Read(id)
			read = true
		end
	end
	if head > #queue then queue, head = {}, 1 end -- (drained: a fresh table)
	if read then Redo() end
	if head <= #queue or nWaiting > 0 then
		C_Timer.After(BN.EVERY, Pump)
	else
		pumping = false
		Redo() -- (the last ones: the footer's count goes)
	end
end
BN.Pump = function() return Pump() end -- (tests)

-- the server's answers; and what was read, kept at logout
do
	local f = CreateFrame("Frame")
	frame = f
	pcall(f.RegisterEvent, f, "PLAYER_LOGOUT") -- (ITEM_DATA_LOAD_RESULT: BN.Listen, while waiting)
	f:SetScript("OnEvent", function(_, event, id, ok)
		if event == "PLAYER_LOGOUT" then return pcall(BN.SaveKept) end
		if type(id) ~= "number" or not waiting[id] then return end
		if ok == false then Done(id, false) -- (the server has no such item)
		else Done(id); BN.Read(id) end
		Redo()
	end)
	BN.frame = f -- (tests)
end

--- The footer's note while items are read: "reading 1,240 items' tooltips for bonuses", or nil.
function BN.Note()
	local left = BN.Left()
	if left <= 0 or not BN.wantedText then return nil end
	if left == 1 then return L["reading 1 item's tooltip for bonuses"] end
	return L["reading %s items' tooltips for bonuses"]:format(ns.Thousands(left))
end

--- A row's item's bonuses (its own item, or what a recipe makes), or nil: none, or still loading.
function BN.OfRow(e)
	local id = F.ItemOf(e)
	local c = id and BN.Of(id)
	return c or nil
end

--- How a bonus is said: "Haunted", "Strongholds and Cities", "Against Undead".
function BN.Label(b)
	if b.area then return AREA_BY_KEY[b.key].label end
	return L["Against %s"]:format(labels[b.key] or ns.UpperFirst(b.key))
end
-- a label said back -> its filter's value (a group's Enter: "Against Undead" -> bonus:undead)
local valueOf = {}
--- A row's bonuses said, each once ("| group by bonus"), or nil.
function BN.Labels(e)
	local list = BN.OfRow(e)
	if not list then return nil end
	local out = {}
	for i, b in ipairs(list) do
		local t = BN.Label(b)
		valueOf[t] = b.key
		out[i] = t
	end
	return out
end
--- A row's bonuses said, only from what's kept (nothing read, nothing asked of the server): the bar's Group menu
--- sampling a hundred rows to see whether Group by bonus tells them apart.
function BN.KnownLabels(e)
	local id = F.ItemOf(e)
	local c = id and kept[id]
	if not c then return nil end
	local out = {}
	for i, b in ipairs(c) do out[i] = BN.Label(b) end
	return table.concat(out, ", ")
end
--- Does a row's item have an area-type bonus, by what's kept only (nothing read): the prompt's examples (Examples.lua).
function BN.KnownArea(e)
	local id = F.ItemOf(e)
	local c = id and kept[id]
	for _, b in ipairs(c or {}) do if b.area then return true end end
	return false
end
--- The bonus: value a group's label stands for, or nil.
function BN.ValueOf(label) return label and valueOf[label] end

-- bonus:<what>: an area type (by any of its words), a creature or species (singular or plural, or the start of one:
-- bonus:dem), area / creature for any of those, any for either
local ANY_AREA = { area = true, areas = true, biome = true, biomes = true, zone = true, zones = true, place = true, places = true }
local ANY_FOE = { creature = true, creatures = true, foe = true, foes = true, species = true, enemy = true, enemies = true, target = true }
--- The area type a bonus: value names: one of its words, its key, or a start of one (bonus:mount, bonus:cav; not one a
--- creature starts with too: bonus:und is undead). Nil: not an area type.
local function AreaOf(v)
	local area = AREA_OF[v] or (AREA_BY_KEY[v] and v)
	if area or #v < 3 then return area end
	for w in pairs(CREATURE_OF) do if w:sub(1, #v) == v then return nil end end
	for _, a in ipairs(BN.AREAS) do
		for _, w in ipairs(a.words) do if w:sub(1, #v) == v then return a.key end end
	end
	return nil
end
local function Test(v)
	v = Lower(v):gsub("[%s_%-]", "")
	if v == "" then return nil end
	if v == "any" or v == "all" or v == "bonus" then return function() return true end end
	if ANY_AREA[v] then return function(b) return b.area end end
	if ANY_FOE[v] then return function(b) return not b.area end end
	if v == "here" then
		local set = ns.Biome and ns.Biome.HereSet() or {}
		return function(b) return b.area and set[b.key] or false end
	end
	local area = AreaOf(v)
	if area then return function(b) return b.area and b.key == area end end
	local want = Stem(v)
	return function(b) return not b.area and b.key:sub(1, #want) == want end
end
--- A bonus: filter said: "with a bonus in Haunted areas", "with a bonus against undead".
function BN.Say(v)
	v = Lower(v):gsub("[%s_%-]", "")
	if ANY_AREA[v] then return L["with an area bonus"] end
	if ANY_FOE[v] then return L["with a bonus against creatures"] end
	if v == "any" or v == "all" or v == "bonus" then return L["with a bonus"] end
	if v == "here" then -- (which ones: where none is, finding nothing says why, 1.9.6)
		local keys = ns.Biome and ns.Biome.Here()
		if keys and #keys > 0 then return L["with a bonus where you are (%s)"]:format(ns.Biome.Labels(keys)) end
		return L["with a bonus where you are (no area type here)"]
	end
	local area = AreaOf(v)
	if area then return L["with a %s bonus"]:format(AREA_BY_KEY[area].label) end -- ("in Strongholds and Cities areas" read oddly)
	return L["with a bonus against %s"]:format(v)
end
--- The search being made has a bonus in it: run again for this prompt as items come in.
function BN.Want()
	local UI = ns.UI
	BN.wantedText = UI and UI.edit and UI.edit.GetText and UI.edit:GetText() or nil
end
local Wanted = BN.Want
KEYS.bonus = function(v)
	local test = Test(v)
	if not test then return nil end
	Wanted()
	return function(e)
		local list = BN.OfRow(e)
		if not list then return false end
		for _, b in ipairs(list) do if test(b) then return true end end
		return false
	end
end
KEYS.bonuses = KEYS.bonus
KEYS.biome = KEYS.bonus
P.VOLATILE[KEYS.bonus] = { here = true } -- (where you are: a letter more doesn't narrow the last one's rows)

-- stat: words for gear effects (KEYS.stat asks first): "expertise" (not "dodgeparry": your own dodge and parry, the
-- other way round; review), "weaponskill" or "skill" (any), a weapon's skill ("daggerskill", "swordsskill",
-- "twohandswordskill": a skill a word names, BASE)
local BASE = { dagger = { "dagger" }, sword = { "sword", "2hsword" }, axe = { "axe", "2haxe" }, mace = { "mace", "2hmace" },
	polearm = { "polearm" }, staff = { "staff" }, stave = { "staff" }, fist = { "fist" }, fistweapon = { "fist" },
	bow = { "bow" }, gun = { "gun" }, crossbow = { "crossbow" }, thrown = { "thrown" }, wand = { "wand" } }
local EXPERTISE = { expertise = true }
-- (the words a gear effect is said with in Simple mode, dropped once one was said: Query.lua. Not "melee", "ranged":
-- "ranged weapons with a proc" kept them as what was asked for (review); GEAR_PAIRED: only right before "attacks", "your
-- melee attacks to be dodged")
BN.GEAR_FILLER = {}
for w in ([[reduces reduce reduced reducing lowers lower less chance chances to be being get gets getting your my attacks
	attack gives give giving increases increase increased raises raise improves improve bonus bonuses with that
	which has have the a an of for effect effects make makes you]]):gmatch("%S+") do BN.GEAR_FILLER[w] = true end
BN.GEAR_PAIRED = { melee = { attack = true, attacks = true }, ranged = { attack = true, attacks = true } }
--- What a stat: word asks of gear effects: "x" (expertise), true (any weapon skill), a set of skill keys, or nil (not one).
function BN.GearWord(word)
	if type(word) ~= "string" then return nil end
	word = Lower(word):gsub("[%s_%-]", "")
	if EXPERTISE[word] then return "x" end
	local base = word:match("^(.-)skills?$")
	if not base then return nil end
	if base == "" or base == "weapon" or base == "weapons" then return true end
	local two = false
	for _, lead in ipairs({ "twohanded", "twohand", "2handed", "2hand", "2h" }) do
		if base:sub(1, #lead) == lead then two, base = true, base:sub(#lead + 1) break end
	end
	local list = BASE[base] or BASE[(base:gsub("es$", ""))] or BASE[(base:gsub("s$", ""))]
	if base == "staves" then list = BASE.staff end
	if not list then return nil end
	local set = {}
	for _, k in ipairs(list) do
		if not two or k:sub(1, 2) == "2h" then set[k] = true end
	end
	return next(set) and set or nil
end
--- stat:<word> for gear effects, with cmp (a number's test) or none: a row's test, or nil when the word isn't one.
function BN.GearTest(word, cmp)
	local want = BN.GearWord(word)
	if not want then return nil end
	Wanted()
	return function(e)
		local id = F.ItemOf(e)
		local fx = id and BN.GearOf(id)
		if not fx then return false end
		if want == "x" then return fx.x ~= nil and (not cmp or cmp(fx.x)) end
		for key, n in pairs(fx.s or {}) do
			if (want == true or want[key]) and (not cmp or cmp(n)) then return true end
		end
		return false
	end
end
--- How a stat: word for gear effects is said ("with less chance to be dodged or parried", "with Daggers skill"), or nil.
function BN.SayGear(word)
	local want = BN.GearWord(word)
	if want == "x" then return L["with less chance to be dodged or parried"] end
	if want == true then return L["with a weapon skill bonus"] end
	if type(want) ~= "table" then return nil end
	local names = {}
	for _, k in ipairs({ "dagger", "sword", "2hsword", "axe", "2haxe", "mace", "2hmace", "polearm", "staff", "fist", "bow",
		"gun", "crossbow", "thrown", "wand" }) do
		if want[k] then names[#names + 1] = BN.SKILLS[k] end
	end
	return L["with %s skill"]:format(table.concat(names, "/"))
end
IS.bonus = function(e)
	if not BN.wantedText then Wanted() end
	return BN.OfRow(e) ~= nil
end
IS.bonuses = IS.bonus
-- is:proc, is:onuse, is:speed (1.12.9): the gear effect's field (not is:use: that's is:usable, Items.lua; review)
BN.GEAR_IS = { proc = "p", procs = "p", onuse = "u", speed = "m", fast = "m" }
local function GearIs(field)
	return function(e)
		if not BN.wantedText then Wanted() end
		local id = F.ItemOf(e)
		local fx = id and BN.GearOf(id)
		return fx and fx[field] ~= nil or false
	end
end
for word, field in pairs(BN.GEAR_IS) do IS[word] = GearIs(field) end
-- affects:<spell> (1.12.10): gear whose Equip:, Set: or Use: line names it ("affects:renew", "affects:shadow",
-- "affects:healing_touch"); affects:mine: one of your spells (your spellbook's names), affects:any: any
local MINE = { mine = true, my = true, me = true, yours = true }
--- Your spells' names (ns.Norm'd), from @spell's list.
local function MySpells()
	local p = ns.providers and ns.providers.spells
	local ok, list = false, nil
	if p then ok, list = pcall(ns.GetEntries, ns, p) end
	local out = {}
	if ok and type(list) == "table" then
		for _, e in ipairs(list) do
			local n = type(e) == "table" and ns.Str(e.name)
			if n then out[#out + 1] = ns.Norm(n) end
		end
	end
	return out
end
--- Does a kept name stand for what was asked ("shadow" for "shadowbolt": the school's spells; "shock" in "earthshock")?
local function NameFits(name, want)
	return name:find(want, 1, true) ~= nil or (#name >= 3 and want:find(name, 1, true) ~= nil)
end
KEYS.affects = function(v)
	if type(v) ~= "string" then return nil end
	local want = ns.Norm((v:gsub("_", " ")))
	if want == "" then return nil end
	local fits
	if want == "any" then
		fits = function() return true end
	elseif MINE[want] then
		local spells, memo = MySpells(), {}
		fits = function(name)
			if memo[name] == nil then
				memo[name] = false
				for _, s in ipairs(spells) do if NameFits(name, s) then memo[name] = true break end end
			end
			return memo[name]
		end
	else
		fits = function(name) return NameFits(name, want) end
	end
	Wanted()
	return function(e)
		local id = F.ItemOf(e)
		local fx = id and BN.GearOf(id)
		if not (fx and fx.a) then return false end
		for _, name in ipairs(fx.a) do if fits(name) then return true end end
		return false
	end
end
KEYS.affect = KEYS.affects
--- How affects:<v> is said.
function BN.SayAffects(v)
	v = (v or ""):gsub("_", " ")
	if v == "any" then return L["that improve a spell or ability"] end
	if MINE[Lower(v)] then return L["that improve one of your spells"] end
	return L["that improve %s"]:format(v)
end
local SAY_IS = { p = L["with a proc (chance on hit, when struck)"], u = L["with a Use: effect"], m = L["that make you move faster"] }
--- How is:proc, is:onuse, is:speed are said, or nil.
function BN.SayIs(word)
	local field = BN.GEAR_IS[word]
	return field and SAY_IS[field] or nil
end

-- A bonus said in plain words, inside a longer line ("argent dawn rewards against trolls", "reputation rewards that deal
-- 2x damage to trolls", "rewards with a bonus in mountainous areas"): the bonus: filters it says, and the words left. The
-- words around one ("deal 2x damage", "with a bonus") are how it was said, not names to look for: FILLER, dropped
-- once a bonus was said (Query.lua's Simple-mode words too).
BN.FILLER = {}
for w in ([[deal deals dealing do does double doubled triple tripled quadrupled twice 2x 3x 4x x2 x3 extra damage
	effect effects bonus bonuses area areas grow grows growing have has with in a an the that which when]]):gmatch("%S+") do BN.FILLER[w] = true end
-- (an area type's word alone that no zone's name has: "mountainous rewards"; "swamp", "forest" want "bonus" or "areas")
local ALONE = { haunted = true, snowy = true, mountainous = true, volcanic = true, cavernous = true, wasteland = true, wastelands = true }
local FOE_WORD = { against = true, vs = true, versus = true, to = true, fighting = true }
local AREA_AFTER = { bonus = true, bonuses = true, area = true, areas = true, biome = true, biomes = true }
local HERE_BEFORE = { my = true, this = true, current = true }
--- The bonus: filters a list of (lowercase) words says, and the other words (none of FILLER when one was said).
function BN.Take(words)
	local specs, seen, rest = {}, {}, {}
	local function Add(v)
		if not seen[v] then seen[v] = true; specs[#specs + 1] = "bonus:" .. v end
	end
	local i = 1
	while i <= #words do
		local w, nx = words[i], words[i + 1]
		if FOE_WORD[w] and nx == "the" and words[i + 2] then i = i + 1; nx = words[i + 1] end -- ("against the naga")
		local nxs = nx and nx:gsub("'s$", "")
		if FOE_WORD[w] and nxs and (CREATURE_OF[nxs] or (w ~= "to" and w ~= "fighting" and #nxs > 2 and nxs:find("^%a+$")
			and not NOT_CREATURE[nxs] and not BN.FILLER[nxs] and not AREA_OF[nxs])) then
			Add(Stem(nxs)); i = i + 2
		elseif AREA_OF[w] and ((nx and AREA_AFTER[nx]) or words[i - 1] == "in" or ALONE[w]) then
			Add(AREA_OF[w]); i = i + 1
		elseif w == "here" and AREA_AFTER[words[i - 1] or ""] then -- ("gear with a bonus here": where you stand)
			Add("here"); i = i + 1
		elseif (w == "biome" or w == "biomes") and HERE_BEFORE[words[i - 1] or ""] then -- ("gear for my biome")
			Add("here"); i = i + 1
		elseif (w == "biome" or w == "biomes") and AREA_OF[words[i - 1] or ""] then -- ("forest biome": the forest one, said)
			i = i + 1
		elseif w == "biome" or w == "biomes" then
			Add("area"); i = i + 1
		else
			rest[#rest + 1] = w; i = i + 1
		end
	end
	if #specs == 0 then return specs, words end
	local left = {}
	for _, w in ipairs(rest) do if not BN.FILLER[w] then left[#left + 1] = w end end
	return specs, left
end

-- the values Tab offers, the lists they judge, .filters' line
do
	local V = F.VALUES
	V.bonus = { "area", "creature", "here" }
	for _, a in ipairs(BN.AREAS) do V.bonus[#V.bonus + 1] = a.key end
	for _, k in ipairs({ "undead", "beast", "demon", "dragonkin", "elemental", "giant", "humanoid", "troll", "ogre", "naga" }) do
		V.bonus[#V.bonus + 1] = k
	end
	V.bonuses, V.biome = V.bonus, V.bonus
	V.is[#V.is + 1] = "bonus"
	for _, w in ipairs({ "proc", "onuse", "speed" }) do V.is[#V.is + 1] = w end
	V.affects = { "mine", "any" }
	V.affect = V.affects
	local made = {}
	for _, k in ipairs(F.APPLIES.q["*"]) do made[#made + 1] = k end
	made[#made + 1] = "reputation" -- (its rewards: "@reputation is:reward bonus:troll")
	made[#made + 1] = "itemset" -- (a set's pieces)
	F.APPLIES.bonus = { ["*"] = made }
	F.APPLIES.bonuses, F.APPLIES.biome = F.APPLIES.bonus, F.APPLIES.bonus
	F.APPLIES.is.bonus = made
	for word in pairs(BN.GEAR_IS) do F.APPLIES.is[word] = made end
	F.APPLIES.affects = { ["*"] = made }
	F.APPLIES.affect = F.APPLIES.affects
	local at = #F.HELP + 1
	for i, h in ipairs(F.HELP) do if h[1] == "stat:stamina" then at = i + 1 break end end
	table.insert(F.HELP, at, { "bonus:haunted", L["gear whose bonus grows in an area type (forest swamp wasteland haunted mountainous snowy desert stronghold cavern volcanic; bonus:area: any) or against a creature (bonus:undead, bonus:beast, bonus:troll; bonus:creature: any); is:bonus: either. Read from the game's own tooltip text (English); | group by bonus"] })
	table.insert(F.HELP, at + 1, { "bonus:here", L["gear with a bonus for an area type where you are (\"what biome am i in\" says which)"] })
	table.insert(F.HELP, at, { "affects:renew", L["gear whose Equip:, set or Use: line names a spell, ability or school (\"Increases the duration of your Renew spell\": affects:renew, affects:shadow, affects:healing_touch); affects:mine: one of your spells; affects:any: any. Read from the game's own tooltip text (English)"] })
	table.insert(F.HELP, at, { "is:proc", L["gear with a proc (\"Chance on hit:\", \"When struck in combat\", \"a 2% chance on hit to\"); is:onuse: gear with a Use: effect; is:speed: gear that makes you move faster (run, mount or swim speed). Read from the game's own tooltip text (English)"] })
	table.insert(F.HELP, at, { "stat:expertise", L["gear that makes your attacks dodged or parried less often (\"Reduces the chance for your attacks to be dodged or parried\"), or that raises a weapon skill: stat:weaponskill (any), stat:daggerskill, stat:swordskill, stat:twohandswordskill...; with a number: stat:daggerskill>=5, stat:expertise>=2 (percent). Read from the game's own tooltip text (English)"] })
end
