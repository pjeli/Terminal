local ns = select(2, ...)
local L = ns.L
local P = ns.Professions

-- WoW Forever camping (@camp): Cooking makes campfires, every other profession three camp features, which give everyone
-- sitting at the fire a buff, or a place to craft at. Every one is listed, whether you know it or not (1.16.11, the
-- player's pick from the 2026-12-29 addon survey; before, only yours were):
--   known    from your own indexed recipes; green, first. Enter opens the recipe, Shift+Enter uses or makes one
--   the rest Enter shows where its blueprint is from, or who teaches it; found by their names only in a search that isn't
--            about camping (a search for "strength" isn't theirs)
-- What each gives is the game's own text of the spell placing it, at your level (C_Spell.GetSpellDescription); the ids are
-- the client's (tests/gen_data.py camps, docs/DATA_SOURCES.md). A row says it short, its tooltip in full.
--   "camp features", "campfire buffs", "which camp feature gives crit", "what does the fish bowl do"   (CF.Question)

local Safe, Str, Num, Lower = ns.Safe, ns.Str, ns.Num, ns.Lower
local SEP = ns.DETAIL_SEP
local GREEN = "|cff40ff40"

-- generated: tests/gen_data.py camps (do not edit by hand)
-- 39 features: { name, item, the spell placing it, its recipe, its blueprint (0: a trainer's), skill line, skill, tier }
local FEATURES = {
	{ "Mana Well", 279956, 1307259, 1230564, 0, 171, 20, 1 }, -- Alchemy
	{ "Fermenter", 279970, 1307242, 1263005, 273085, 171, 140, 2 }, -- Alchemy
	{ "Alchemy Laboratory", 279990, 1307172, 1263078, 273112, 171, 300, 3 }, -- Alchemy
	{ "Sharpening Wheel", 279944, 1307392, 1230171, 0, 164, 20, 1 }, -- Blacksmithing
	{ "Anvil", 279988, 1307175, 1263041, 273086, 164, 140, 2 }, -- Blacksmithing
	{ "Master Forge", 279955, 1307261, 1263073, 273113, 164, 300, 3 }, -- Blacksmithing
	{ "Basic Campfire", 279981, 1307227, 1229737, 0, 185, 1, 1 }, -- Cooking
	{ "Journeyman Campfire", 279961, 1307252, 1283400, 273087, 185, 90, 2 }, -- Cooking
	{ "Cookie's Feast", 279957, 1307257, 1262978, 273102, 185, 140, 2 }, -- Cooking
	{ "Expert Campfire", 279974, 1307237, 1291341, 273101, 185, 200, 3 }, -- Cooking
	{ "Iron Oven", 279982, 1307226, 1263067, 273115, 185, 300, 3 }, -- Cooking
	{ "Enchanted Lute", 279976, 1307234, 1230643, 0, 333, 20, 1 }, -- Enchanting
	{ "Arcane Salvager", 279985, 1307223, 1263056, 273103, 333, 140, 2 }, -- Enchanting
	{ "Arcane Forge", 279987, 1307176, 1263082, 273116, 333, 300, 3 }, -- Enchanting
	{ "Reagent Bot", 279950, 1307266, 1230656, 0, 202, 20, 1 }, -- Engineering
	{ "Repair Bot", 279949, 1307385, 1263034, 273092, 202, 140, 2 }, -- Engineering
	{ "Anarchist's Workbench", 279989, 1307174, 1263083, 273117, 202, 300, 3 }, -- Engineering
	{ "First Aid Kit", 279968, 1307244, 1230117, 0, 129, 20, 1 }, -- First Aid
	{ "Toxin Study", 279940, 1307396, 1262996, 273105, 129, 140, 2 }, -- First Aid
	{ "Plague Doctor's Laboratory", 279951, 1307265, 1263001, 273118, 129, 300, 3 }, -- First Aid
	{ "Fish Bowl", 279967, 1307245, 1229745, 0, 356, 20, 1 }, -- Fishing
	{ "Fishing Rack", 279965, 1307247, 1262990, 273141, 356, 140, 2 }, -- Fishing
	{ "Fishing Hut", 279966, 1307246, 1262998, 273119, 356, 300, 3 }, -- Fishing
	{ "Incense Candle", 279962, 1307251, 1229705, 0, 182, 20, 1 }, -- Herbalism
	{ "Greenhouse", 279964, 1307248, 1262980, 273106, 182, 140, 2 }, -- Herbalism
	{ "Seed Hybridizer", 279947, 1307387, 1263070, 273120, 182, 300, 3 }, -- Herbalism
	{ "Camp Tent", 279978, 1307230, 1229432, 0, 165, 20, 1 }, -- Leatherworking
	{ "Tanning Rack", 279941, 1307395, 1263031, 273096, 165, 125, 2 }, -- Leatherworking
	{ "Sewing Machine", 279945, 1307391, 1263079, 273121, 165, 300, 3 }, -- Leatherworking
	{ "Lodestone", 279960, 1307254, 1230161, 0, 186, 20, 1 }, -- Mining
	{ "Rock Garden", 279948, 1307386, 1262975, 273097, 186, 140, 2 }, -- Mining
	{ "Molten Foundry", 279952, 1307264, 1263071, 273122, 186, 300, 3 }, -- Mining
	{ "Camp Chair", 279979, 1307229, 1229517, 0, 393, 20, 1 }, -- Skinning
	{ "Field Guide", 279969, 1307243, 1262985, 273098, 393, 140, 2 }, -- Skinning
	{ "Trapper's Workbench", 279938, 1307397, 1262982, 273109, 393, 300, 3 }, -- Skinning
	{ "Faction Banner", 279972, 1307240, 1229504, 0, 197, 20, 1 }, -- Tailoring
	{ "Faction Banner", 279973, 1307239, 1263425, 0, 197, 20, 1 }, -- Tailoring
	{ "Spinning Wheel", 279943, 1307393, 1263032, 273099, 197, 140, 2 }, -- Tailoring
	{ "Loom", 279959, 1307255, 1263080, 273124, 197, 300, 3 }, -- Tailoring
}
-- end of generated: camps

-- profession, { its three features }, the first's buff, which the other two give as well (`n`: the row says how much, the
-- first number of the game's text), the class buff it doesn't add to, what the second and the third are for
local MAKES, NEEDED = L["makes reagents"], L["for recipes that need it"]
local OBJECTS = {
	{ "Alchemy", { "Mana Well", "Fermenter", "Alchemy Laboratory" }, L["Mana regeneration"], "Blessing of Wisdom", MAKES, NEEDED, n = true },
	{ "Blacksmithing", { "Sharpening Wheel", "Anvil", "Master Forge" }, L["Strength"], "Strength of Earth Totem", NEEDED, NEEDED, n = true },
	{ "Enchanting", { "Enchanted Lute", "Arcane Salvager", "Arcane Forge" }, L["Armor, stats and resistances"], "Mark of the Wild", L["better disenchanting"], NEEDED },
	{ "Engineering", { "Reagent Bot", "Repair Bot", "Anarchist's Workbench" }, L["Reagent vendor"], nil, L["Reagent vendor and repairs"], NEEDED, own = true },
	{ "Herbalism", { "Incense Candle", "Greenhouse", "Seed Hybridizer" }, L["Intellect"], "Arcane Intellect", L["grows herbs from seeds"], L["multiplies seeds"], n = true },
	{ "Leatherworking", { "Camp Tent", "Tanning Rack", "Sewing Machine" }, L["Rested experience (up to 5%% of a level)"]:format(), nil, MAKES, NEEDED },
	{ "Mining", { "Lodestone", "Rock Garden", "Molten Foundry" }, L["Melee attack power"], "Blessing of Might", L["grows a common mining node"], NEEDED, n = true },
	{ "Skinning", { "Camp Chair", "Field Guide", "Trapper's Workbench" }, L["2%% critical strike chance"]:format(), "Moonkin Form", L["Track Beasts"], L["holds a trap"] },
	{ "Tailoring", { "Faction Banner", "Spinning Wheel", "Loom" }, L["Spirit"], "Divine Spirit", MAKES, NEEDED, n = true },
	{ "First Aid", { "First Aid Kit", "Toxin Study", "Plague Doctor's Laboratory" }, L["Stamina"], "Power Word: Fortitude", L["healing potions and anti-venom"], L["healing potions and poultices"], n = true },
	{ "Fishing", { "Fish Bowl", "Fishing Rack", "Fishing Hut" }, L["8%% increased stats"]:format(), "Blessing of Kings", L["uncommon fish and lures"], L["rare fish and lures"] },
}
-- name, what it's for, extra search words
local COOKING = {
	{ "Basic Campfire", L["Holds 3 camp features"], "simple wood flint tinder" },
	{ "Journeyman Campfire", L["Holds 5 camp features"], "" },
	{ "Expert Campfire", L["Holds 10 camp features"], "" },
	{ "Iron Oven", L["Unlocks advanced camp recipes"], "" },
	{ "Cookie's Feast", L["food that gives Stamina"], "food feast stamina" },
}

local ALL, BYNAME, BYRECIPE = {}, {}, {}
local IDS = {} -- English name -> { FEATURES' rows } (the Faction Banner: one a side)
for _, f in ipairs(FEATURES) do
	IDS[f[1]] = IDS[f[1]] or {}
	table.insert(IDS[f[1]], f)
	BYRECIPE[f[4]] = true
end

local function Add(def)
	def.lname = Lower(def.name) -- (the recipe index's keys are made the same way)
	def.ids = IDS[def.name]
	def.skill = def.ids[1][7]
	ALL[#ALL + 1] = def
	BYNAME[def.lname] = def
end

for _, o in ipairs(OBJECTS) do
	for tier, name in ipairs(o[2]) do
		-- (engineering's: the bots sell things, neither gives the workbench its own)
		local buff = (tier == 1 or not o.own) and o[3] or nil
		Add({
			name = name, prof = o[1], tier = tier, buff = buff, number = o.n, also = tier > 1 and o[3 + tier] or nil, first = o[2][1], says = Lower((buff or "") .. " " .. (buff and o[4] or "") .. " " .. (tier > 1 and o[3 + tier] or "")),
			text = table.concat({ o[1], "tier " .. tier, "camp camping campfire feature features buff buffs", buff or "", buff and o[4] or "", tier > 1 and o[3 + tier] or "" }, " "),
		})
	end
end
for _, c in ipairs(COOKING) do
	Add({ name = c[1], prof = "Cooking", also = c[2], text = "cooking camp camping campfire feature features fire " .. c[2] .. " " .. c[3] })
end

local CF = {}
ns.CampFeatures = CF
ns.Camp = {
	--- Is this recipe of the index a camp feature's? By its id, else its (English) name.
	IsCamp = function(r) return BYRECIPE[r.id] or BYNAME[Lower(r.name)] ~= nil end,
}

--- A feature's ids, your side's where the two differ.
local function Of(def)
	if #def.ids > 1 and Safe(_G.UnitFactionGroup, "player") == "Alliance" then return def.ids[2] end
	return def.ids[1]
end
local ENGLISH = { enUS = true, enGB = true }
--- Its name as the game says it: the recipe's (the campfires' items are kits).
local function NameOf(def)
	if ENGLISH[_G.GetLocale and _G.GetLocale() or "enUS"] then return def.name end
	return ns.SpellName(Of(def)[4]) or def.name
end

local asked = {}
--- The game's text of the spell placing it, at your level; nil while the game hasn't sent it (asked for).
function CF.Text(def)
	local id = Of(def)[3]
	local SP = ns.Spells
	if not (SP and SP.DescOf and SP.DescOf(id, nil, nil, asked)) then return nil end
	local d = Str(Safe(C_Spell.GetSpellDescription, id))
	d = d and ns.Plain(d):gsub("[ \t]+", " "):gsub("[\r\n]+%s*", "\n") or ""
	return d ~= "" and d or nil
end

--- What it gives, short: "+27 Spirit", "2% critical strike chance, Track Beasts"; and whether the game's text is in yet.
function CF.Says(def)
	local buff, waiting = def.buff, false
	if buff and def.number then
		local text = CF.Text(BYNAME[Lower(def.first)])
		waiting = text == nil
		local n = text and text:match("%d[%d%.,]*")
		n = n and n:gsub("[%.,]$", "")
		if n then buff = "+" .. n .. " " .. buff end
	end
	return ns.Join(", ", buff, def.also), waiting
end

----------------------------------------------------------------------
-- Provider
----------------------------------------------------------------------

-- a known one's Enter opens its recipe, Shift+Enter uses one from your bags or makes it
local function OpenCamp(e) P.OpenRecipe(e.hit.r.id, e.hit.profID, e.name) end

--- The camp object's item (what its recipe makes), or nil: kept at indexing, else asked of the game.
local function CampItem(e)
	local F = ns.Filters
	return F and F.ItemOf and F.ItemOf({ recipeID = e.recipeID, makesItem = e.hit and e.hit.r.item }) or nil
end

local function InBags(e)
	local id = CampItem(e)
	local count = (C_Item and C_Item.GetItemCount) or _G.GetItemCount
	if not count then return false end
	local ok, n = pcall(count, id or e.name)
	return ok and type(n) == "number" and n > 0
end

-- Shift+Enter: use it when you have one in your bags (as a right-click there), else make it: the window's
-- own craft (C_TradeSkillUI.CraftRecipe, which needs the window), the window opened first on the same press
-- when it isn't (casting a recipe by name with no window doesn't work here). A window opening on that press
-- may not be ready to craft yet: the next Shift+Enter, with it open, crafts.
local function CampMacro(e)
	if InBags(e) then
		e._campUse = true
		local id = CampItem(e)
		return id and ("/use item:" .. id) or ("/use " .. e.name)
	end
	e._campUse = false
	if not e.recipeID then return nil end
	-- (Shift+Enter hands a view whose secure/isOpen are its own: the recipe's are kept apart)
	local open = e.recipeIsOpen and e.recipeIsOpen(e)
	-- the window's own way of crafting (seen to work; it needs the window). Without the window, the same press
	-- opens it first (the profession's window spell, as Enter does). A recipe can't be cast by name here (tried)
	local craft = ("/run C_TradeSkillUI.CraftRecipe(%d,1)"):format(e.recipeID)
	local spell = type(e.recipeSecure) == "table" and e.recipeSecure.spell
	if open or not spell then return craft end
	return "/cast " .. spell .. "\n" .. craft
end
local CAMP_SPEC = { macro = CampMacro }
local CampNeverOpen = ns.Never
local function CampAfter(e)
	if e._campUse then
		ns:Trace("camp: the game used " .. tostring(e.name))
	else
		ns:Trace("camp: the game was asked to make " .. tostring(e.name) .. " (its window opened first if it wasn't)")
		if e.recipeAfter then e.recipeAfter(e) end -- (its recipe selected and pointed at in the window)
	end
end
-- only when the game couldn't be handed the press (in combat, no secure button)
local function CampFallback(e)
	if InCombatLockdown() then
		ns:Print(L["In combat: Terminal can't use or make %s now."]:format(tostring(e.name)))
	else
		ns:Print(L["Couldn't use or make %s from the terminal."]:format(tostring(e.name)))
	end
end

-- one you don't know: Enter to where its blueprint is from, or who teaches the profession; Shift+Enter links its item
local function BlueprintName(id, def)
	return Str(Safe(C_Item and C_Item.GetItemNameByID, id)) or ("Blueprint: " .. def.name)
end
local function ProfName(line, english)
	local TS = _G.C_TradeSkillUI
	return Str(Safe(TS and TS.GetTradeSkillDisplayName, line)) or english
end
local function Learn(e)
	if e.blueprint then
		local line = ns.Pipes.Phrase(BlueprintName(e.blueprint, e.def), "sources") -- (one in your bags is said in the tooltip)
		if ns.UI and ns.UI.WalkTo then ns.UI:WalkTo(line, e) end
		return
	end
	local UI = ns.UI
	local line = P.Phrase and P.Phrase(e.profSaid, "learn") or ("where to learn " .. e.profSaid)
	if UI and UI.WalkTo then UI:WalkTo(ns.Easy and ns.Easy.On() and "where to learn " .. Lower(e.profSaid) or line, e) end
end
local CHATBOX, LinkItem = ns.ChatBoxPair(function(e) return ns.ItemLink and ns.ItemLink(e.featureItem) or e.name end)

local function Tooltip(e, t)
	local def = e.def
	t:SetText(e.name, 1, 0.82, 0)
	t:AddLine(ns.Join(SEP, def.tier and L["%s camp object, tier %s"]:format(e.profSaid, def.tier) or L["Cooking camp object"], tostring(def.skill)), 1, 1, 1)
	t:AddLine(CF.Text(def) or (CF.Says(def)), 0.8, 0.8, 0.8, true)
	if def.tier then t:AddLine(L["Sit or craft near the campfire for a minute for an hour-long buff."], 0.6, 0.6, 0.6, true) end
	if not e.known then
		t:AddLine(e.blueprint and L["Not known yet: taught by %s"]:format(BlueprintName(e.blueprint, def))
			or L["Not known yet: taught by %s trainers"]:format(e.profSaid), 1, 0.5, 0.25, true)
		local have = e.blueprint and ns.Lockboxes.HaveLine(e.blueprint)
		if have then t:AddLine(have, 0.4, 1, 0.4) end
		ns.KeyHints(t, e.blueprint and L["Enter: where to get it    Shift+Enter: link it in chat"] or L["Enter: who teaches it    Shift+Enter: link it in chat"], 0.6, 0.6, 0.6, true)
	end
end

function CF.Forget() asked = {} end -- (tests)

ns:RegisterProvider("camp", {
	label = L["Camp"],
	color = "ffff9040",
	aliases = { "camp", "camping", "campfire", "campsite" },
	namesOnlyRows = true, -- (those you don't know)
	events = { "PLAYER_LEVEL_UP" }, -- (the buffs grow with you)
	collect = function()
		local idx = P.NameIndex()
		local byID = {}
		for _, hit in pairs(idx) do if hit.r.id then byID[hit.r.id] = hit end end
		local out, rest, casts = {}, {}, {} -- (the spell opening each profession's window: worked out once per profession)
		local waiting = false
		for _, def in ipairs(ALL) do
			local ids = Of(def)
			local hit = idx[def.lname] or byID[ids[4]]
			local known = hit ~= nil and hit.r.learned ~= false -- (as the index keeps it: an older one has no learned field)
			local prof = ProfName(ids[6], def.prof)
			local label = def.tier and L["%s T%s"]:format(prof, def.tier) or prof
			local says, wait = CF.Says(def)
			waiting = waiting or wait
			local name = NameOf(def)
			local e = {
				key = def.name, name = name, _lname = Lower(name), def = def, known = known or nil, profSaid = prof, featureItem = ids[2],
				icon = known and hit.r.icon or Str(Safe(C_Item and C_Item.GetItemIconByID, ids[2])) or Num(Safe(C_Item and C_Item.GetItemIconByID, ids[2]))
					or "Interface\\Icons\\INV_Misc_Spyglass_03",
				detail = ns.Join(SEP, says, label .. " (" .. def.skill .. ")", known and L["Known"] or nil),
				text = def.text, tooltip = Tooltip,
			}
			if known then
				e.color, e.hit, e.activate = GREEN, hit, OpenCamp
				-- opened like its recipe: the profession it's in (e.g. Bait and Tackle) is cast on
				-- Enter by the game, then the recipe is selected and pointed at
				if hit.pdata and P.RecipeOpenFields then
					local pd = hit.pdata
					if casts[pd] == nil then casts[pd] = pd.spell or P.WindowSpell(pd.skillLine, pd.name, pd) or false end
					local re = P.RecipeOpenFields(hit.profID, pd, hit.r, casts[pd])
					e.recipeID, e.profID = re.recipeID, re.profID
					-- (the window's names too: RecipeIsOpen matches a trade spell's window (Bait and Tackle, keyed
					-- "spell:...") or one whose info says id 0 only by them, and RecipeAfter reads profSpell. Without
					-- them an open window counted as closed: Enter's /cast shut it, Shift+Enter's toggled it)
					e.profName, e.profWindow, e.profSpell = re.profName, re.profWindow, re.profSpell
					e.secure, e.isOpen, e.after = re.secure, re.isOpen, re.after
					e.recipeSecure, e.recipeIsOpen, e.recipeAfter = re.secure, re.isOpen, re.after
					e.getLink = re.getLink
					e.secondary, e.secondarySecure, e.secondaryIsOpen, e.secondaryAfter = CampFallback, CAMP_SPEC, CampNeverOpen, CampAfter
				end
				out[#out + 1] = e
			else
				e.namesOnly, e.wholeWords, e.blueprint = true, true, ids[5] > 0 and ids[5] or nil
				e.activate, e.staysOpen = Learn, true
				e.secondary, e.secondarySecure, e.secondaryIsOpen, e.secondaryStaysOpen = LinkItem, CHATBOX, ns.ChatBoxNeverOpen, false
				rest[#rest + 1] = e
			end
		end
		-- (yours first; of the others the campfires and every first tier, what gives the buffs)
		for i, e in ipairs(rest) do e.order = i end
		table.sort(rest, function(a, b)
			local x, y = a.def.tier or 0, b.def.tier or 0
			if x ~= y then return x < y end
			return a.order < b.order
		end)
		for _, e in ipairs(rest) do out[#out + 1] = e end
		for i, e in ipairs(out) do e.order = i end
		ns.RankInOrder(out) -- (this order among equal matches: plain @camp too)
		-- (the game's texts still to come: made again once they're in)
		local SP = ns.Spells
		if waiting and not CF.watcher and SP and SP.WatchDescs then
			CF.watcher = SP.WatchDescs(function() return asked end, function() return SP.DESC_WAIT end, function() ns:Changed("camp") end)
		end
		return out
	end,
})

----------------------------------------------------------------------
-- "camp features", "campfire buffs", "which camp feature gives crit", "what does the fish bowl do", "camp chair"
----------------------------------------------------------------------

local CAMP = { camp = true, camping = true, campfire = true, campfires = true, campsite = true }
local THING = { feature = true, features = true, buff = true, buffs = true, object = true, objects = true, item = true, items = true }
local MINE = { my = true, know = true, make = true, craft = true, mine = true, build = true, learned = true, known = true }
local CUE = { learn = true, teach = true, teaches = true, does = true, buff = true, buffs = true, give = true, gives = true }
local FILL = {}
for w in ([[what whats which is are the a an i im me can could do does all every list show of for in at on and or it there how from give gives
	giving that where who with have has get gets tell about use good best]]):gmatch("%S+") do FILL[w] = true end
local WORD = { crit = "critical", int = "intellect", str = "strength", stam = "stamina", sta = "stamina", ap = "attack", spi = "spirit",
	regen = "regeneration", mp5 = "mana", xp = "experience", exp = "experience", repairs = "repair", hp = "stamina", health = "stamina" }

--- The question: { mine, not (those you don't know), words }, or nil.
function CF.Question(text)
	local t = ns.QuestionText(text)
	if not t then return nil end
	t = " " .. t:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "") .. " "
	-- one of them named: "what does the fish bowl do", "camp chair" ("anvil" and "loom" alone are other things)
	for _, def in ipairs(ALL) do
		local name = " " .. ns.QuestionName(def.name) .. " "
		local a, b = t:find(name, 1, true)
		if a then
			local cue, more = name:find("^ camp ") ~= nil, false
			for w in (t:sub(1, a) .. " " .. t:sub(b)):gmatch("%S+") do
				if CUE[w] then cue = true elseif not (FILL[w] or CAMP[w] or THING[w]) then more = true end
			end
			-- (by its own words: "the camp" of "camp chair" is no other row's)
			return cue and not more and { name = def.lname } or nil
		end
	end
	local q, camp, thing = { words = {} }, false, false
	t = t:gsub(" tier (%d) ", function(n) q.words[1] = "tier " .. n return " " end)
	for w in t:gmatch("%S+") do
		if CAMP[w] then camp = true
		elseif THING[w] then thing = true
		elseif w == "dont" or w == "missing" or w == "unknown" or w == "havent" or w == "learn" then q.no = true
		elseif MINE[w] then q.mine = true
		elseif not FILL[w] then q.words[#q.words + 1] = WORD[w] or w end
	end
	-- ("camp strength": a buff said with it, nothing else)
	if camp and not thing and #q.words > 0 then
		thing = true
		for _, w in ipairs(q.words) do
			local any = false
			for _, def in ipairs(ALL) do if def.says and #w > 3 and (" " .. def.says):find(" " .. w, 1, true) then any = true break end end
			thing = thing and any
		end
	end
	if not (camp and thing) then return nil end
	if q.no then q.mine = nil end
	for _, w in ipairs(q.words) do
		local any = false
		for _, def in ipairs(ALL) do if Lower(def.text .. " " .. def.name):find(w, 1, true) then any = true break end end
		if not any then return nil end
	end
	return q
end
function CF.Line(q)
	local parts = { "@camp" }
	if q.name then parts[2] = '"' .. q.name .. '"'
	else
		if q.mine then parts[#parts + 1] = "is:known" elseif q.no then parts[#parts + 1] = "is:unknown" end
		for _, w in ipairs(q.words) do parts[#parts + 1] = '"' .. w .. '"' end -- (as written: "strength" alone is a stat to Simple mode)
		parts[#parts + 1] = "sort:list"
	end
	return table.concat(parts, " ") .. " "
end
function CF.Footer() return L["Sit or craft near the campfire for a minute for an hour-long buff."] end
function CF.None(q)
	return { ns.NoteRow(q and q.mine and L["You know no camp feature yet: every profession's trainer teaches one at skill 20"]
		or L["Nothing has that. Check the spelling, or try other words."]) }
end
