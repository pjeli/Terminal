local ns = select(2, ...)
local L = ns.L
local I = ns.Integrations
local loot, npc, qdb = I.loot, I.npc, I.qdb
local LoadedCore = I.LoadedCore
local QD = ns.QuestieData
local QuestieReady = QD.Ready -- (the data can be read: QuestieDB loaded, and Questie ready if installed)
local function AddOnVersion(name) return I._.AddOnVersion(name) end -- (Shared.lua's)

----------------------------------------------------------------------
-- At login each integration whose addon is there starts; .integrations says what was found
----------------------------------------------------------------------

--- Each on its own: one failing (another version of its addon, a table missing) leaves the others to start, and .debug
--- log says which.
-- what each one starting with an error leaves out, said in chat (I.Failed)
I.LOST = {
	AtlasLoot = { "AtlasLoot", L["@loot (its loot tables) is unavailable."] },
	Questie = { "Questie", L["@npc and @questie are unavailable."] },
	Attune = { "Attune", L["@attune is unavailable."] },
	WhatsTraining = { "What's Training", L["@training is unavailable."] },
	TrainerSpells = { "TrainerSpells", L["Its trainers, weapon masters, class spells and profession training are unavailable."] },
	-- (its Library Books and item sets: Questie's and AtlasLoot's then, when those are installed)
	OneForAll = { "OneForAll", L["Its hunter pets, reputation rewards and gear values are unavailable."] },
	-- (each from two addons: named as .integrations' lines name them; the enchants by their kind, AtlasLoot's and
	-- OneForAll's together)
	Books = { L["Library Books"], L["%s is unavailable."]:format("@book") },
	ItemSets = { L["Item sets"], L["%s is unavailable."]:format("@itemset") },
	Bis = { L["BiS lists"], L["%s is unavailable."]:format("@bis") },
	Enchants = { "@enchant", L["@enchant (its enchants) is unavailable."] },
}
function I.Setup()
	-- (Enchants last: AtlasLoot's or OneForAll's, either set up before it; OneForAll/Enchants.lua. Books after OneForAll
	-- and Questie: OneForAll's Library Books, else QuestieDB's; OneForAll/Books.lua. ItemSets after AtlasLoot and
	-- OneForAll: OneForAll's item sets, else AtlasLoot's; OneForAll/Armory.lua)
	-- Bis after AtlasLoot and OneForAll: OneForAll's BiS lists, else AtlasLoot's; OneForAll/Bis.lua.
	for _, name in ipairs({ "AtlasLoot", "Questie", "Attune", "WhatsTraining", "TrainerSpells", "OneForAll", "Books", "ItemSets", "Bis",
		"Enchants" }) do
		local setup = I._["Setup" .. name]
		local ok, err = true, nil
		if setup then ok, err = pcall(setup) end
		if not ok then
			ns:Trace("integrations: " .. name .. " failed to start: " .. tostring(err))
			local lost = I.LOST[name]
			if lost then I.Failed(lost[1], lost[2], err) end
		end
	end
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function() I.Setup() end)

--- Training's line: What's Training or TrainerSpells, whichever @training comes from, with its counts ("What's
--- Training (1.4). 42 spells to learn, 5 now (@training)"); TrainerSpells' recipes a trainer teaches too when it's there
--- ("442 profession spells"). An old What's Training: said to update; neither: not found, naming both.
function I.TrainingStatus()
	local p = ns.providers.training
	local WT, TS = ns.WhatsTraining, ns.TrainerSpells
	local tsOn = TS and TS.Loaded()
	local profs = 0
	local d = tsOn and TS.ProfData()
	for _, list in pairs(d and d.list or {}) do profs = profs + #list end
	local function Profs(said) return profs > 0 and (said .. ", " .. L["%d profession spells (@recipe is:unknown)"]:format(profs)) or said end
	if p then
		local left, now = 0, 0
		for _, e in ipairs(ns:GetEntries(p)) do
			if e.state ~= "ignored" then left = left + 1 end
			if e.state == "now" then now = now + 1 end
		end
		local ts = p.fromTrainerSpells
		local said = L["%s (%s). %d spells to learn, %d now (@training)"]:format(ts and "TrainerSpells" or "What's Training",
			AddOnVersion(ts and TS.ADDON or WT.ADDON), left, now)
		-- (TrainerSpells too, What's Training's @training: its profession spells named after it)
		if not ts and tsOn and profs > 0 then return said .. "; " .. L["TrainerSpells: %d profession spells (@recipe is:unknown)"]:format(profs) end
		return Profs(said)
	end
	if WT and WT.Loaded() then return WT.Status() end -- (too old: update it)
	if tsOn then return Profs(L["%s (%s)."]:format("TrainerSpells", AddOnVersion(TS.ADDON))) end -- (its class spells unusable: said after)
	return L["not found (What's Training or TrainerSpells)"]
end

--- TomTom's line: which addon takes its calls (TomTom itself, else another arrow addon standing in for it, Waypoint
--- Tracker) and where waypoints go ("found (4.4.0). Waypoints go to TomTom (.set waypoints map|tomtom|both)").
function I.TomTomStatus()
	local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded
	local own = loaded and ns.Safe(loaded, "TomTom")
	local T = ns.Maps.TomTom()
	-- (Waypoint Tracker's stand-in first: it's there only while TomTom isn't)
	local found = (T and rawget(T, "isWaypointTrackerBridge") and L["Waypoint Tracker (%s), taking TomTom's waypoints."]:format(AddOnVersion("WaypointTracker")))
		or (own and L["found (%s)."]:format(AddOnVersion("TomTom")))
		or L["an addon taking TomTom's waypoints."]
	local to = ns.Maps.PinTo()
	local where = ns.Theme.WAYPOINT_LABELS[to] or to
	return found .. " " .. L["Waypoints go to: %s (.set waypoints map, tomtom or both)"]:format(where)
end

-- what a status says of an addon that isn't installed: .integrations leaves its line out (1.4.12, the player: "If an
-- integration is not found ... just don't list it")
local NOT_FOUND = { [L["not found"]] = true, [L["not found (What's Training or TrainerSpells)"]] = true,
	[L["not found (install Syndicator/Baganator or Bagnon)"]] = true }

ns:RegisterCommand("integrations", {
	desc = L["Show which other addons Terminal found, and what each gives"],
	run = function()
		local lines = { L["Integrations:"] }
		-- (an addon that's there but failed to start is said, with why; one that isn't there isn't)
		local function Add(label, status, failed)
			failed = failed or ""
			if status and (not NOT_FOUND[status] or failed ~= "") then lines[#lines + 1] = "  " .. label .. " " .. status .. failed end
		end
		Add("AtlasLoot:", loot.on
			and L["found (%s). %d loot modules, %d indexed, %d items%s%s"]:format(tostring(LoadedCore() or "AtlasLoot"), loot.modules, loot.loaded, #loot.rows, loot.done and "" or (" " .. L["(still loading)"]),
				(function()
					local n, missing = I.LootWaiting(), I.LootMissing()
					return (n > 0 and (", " .. L["%d waiting for their names from the server"]:format(n)) or "")
						.. (missing ~= "" and (", " .. L["not read: %s"]:format(missing)) or "")
				end)())
			or L["not found"], I.FailedText("AtlasLoot"))
		local src = QD.Source()
		local found = src == "QuestieDB" and L["QuestieDB found (without Questie)"] or L["found"]
		-- (QuestieDB refused Terminal's contract: nothing read from it, and why; review 1.13.13)
		local refused = QD.Refused and QD.Refused()
		if refused then Add("QuestieDB:", L["refused Terminal (contract %d): %s"]:format(QD.CONTRACT, refused)) end
		Add("Questie:", npc.on
			and (npc.list and L["%s. %d NPCs (@npc), %s quests (@questie)"]:format(found, #npc.list, qdb.list and #qdb.list or L["indexing"])
				-- (the NPC list freed while unused: nothing is indexing)
				or (not npc.busy and npc.count and L["%s. %d NPCs (@npc: read again when next searched), %s quests (@questie)"]:format(found,
					npc.count, qdb.list and #qdb.list or L["indexing"]))
				-- (indexing failed: said after it, I.FailedText; not "indexing NPCs..." all session)
				or (npc.failed and not npc.busy and found)
				or (QuestieReady() and L["%s, indexing NPCs..."]:format(found) or L["found, waiting for Questie to finish loading"]))
			or L["not found"], I.FailedText("Questie")) -- (TrainerSpells' trainers as @npc: its own line, Training)
		Add("Attune:", ns.Attune.Status(), I.FailedText("Attune"))
		-- (0.57.4, the author's ask: one line, as alts and banks are said: What's Training or TrainerSpells, either one
		-- (never both expected), the one used named with its counts)
		Add(L["Training:"], I.TrainingStatus(), I.FailedText("What's Training") .. I.FailedText("TrainerSpells"))
		-- (every addon whose options Ace3 holds: @addonoption)
		local apps = ns.AddonOptions and ns.AddonOptions.Apps() or {}
		if #apps > 0 then Add(L["Addon options (Ace3):"], table.concat(apps, ", ")) end
		if ns.OneForAll then Add("OneForAll:", ns.OneForAll.Status(), I.FailedText("OneForAll")) end
		-- (each of these from two addons, on a line of its own; one that failed to start says so, I.LOST)
		local function Own(label, status, lost)
			local failed = I.FailedText(I.LOST[lost][1])
			if status then lines[#lines + 1] = "  " .. label .. " " .. status .. failed
			elseif failed ~= "" then lines[#lines + 1] = "  " .. label .. failed end
		end
		-- (@enchant: AtlasLoot's and OneForAll's together)
		Own(L["Enchants:"], ns.Enchants and ns.Enchants.Status and ns.Safe(ns.Enchants.Status), "Enchants")
		-- (@book: OneForAll's, else QuestieDB's)
		Own(L["Library Books:"], ns.LibraryBooks and ns.LibraryBooks.Status and ns.Safe(ns.LibraryBooks.Status), "Books")
		-- (@itemset: OneForAll's, else AtlasLoot's)
		Own(L["Item sets:"], ns.Armory and ns.Armory.SetsStatus and ns.Safe(ns.Armory.SetsStatus), "ItemSets")
		-- (@bis: OneForAll's, else AtlasLoot's)
		Own(L["BiS lists:"], ns.Bis and ns.Bis.Status and ns.Safe(ns.Bis.Status), "Bis")
		-- (auction house prices: TradeSkillMaster's first, Auctionator's where it has none)
		if ns.Auctionator then
			Add("TradeSkillMaster:", ns.Auctionator.TSM.Status())
			Add("Auctionator:", ns.Auctionator.Status())
		end
		-- (Pawn's scales shown in its tooltips judge is:upgrade: 1.7.3)
		if ns.Filters and ns.Filters.PawnStatus then Add("Pawn:", ns.Filters.PawnStatus()) end
		local M = ns.Maps
		if M and M.TomTom and M.TomTom() then lines[#lines + 1] = "  TomTom: " .. I.TomTomStatus() end
		if ns.DungeonJournal then Add("DungeonJournal:", ns.DungeonJournal.Status(), I.FailedText(ns.DungeonJournal.NAME)) end
		if ns.Stored then Add(L["Alts and banks:"], ns.Stored.Status()) end
		if #lines == 1 then lines[2] = "  " .. L["none"] end
		return lines
	end,
})
----------------------------------------------------------------------
-- .sources: which addon answers first where two can (1.12.12; ns.Sources, Core/Util.lua)
----------------------------------------------------------------------

local function SourcesLine(id)
	local S = ns.Sources
	local t = S.topics[id]
	local names = {}
	for _, s in ipairs(S.Order(id)) do
		local there = not t.there or ns.Safe(t.there, s)
		names[#names + 1] = (S.NAMES[s] or s) .. (there and "" or (" (" .. L["not installed"] .. ")"))
	end
	local now = S.Now(id)
	return "  " .. L["%s: %s, now %s"]:format(id .. " (" .. t.label .. ")", table.concat(names, " > "), now and (S.NAMES[now] or now) or L["none"])
end
ns:RegisterCommand("sources", {
	desc = L["Which addon answers first where two can: .sources <what> <addon> puts it first; .sources <what> reset, or .sources reset, goes back"],
	aliases = { "source", "priority" },
	complete = function()
		local S, out = ns.Sources, {}
		for _, id in ipairs(S.list) do
			for _, s in ipairs(S.Order(id)) do out[#out + 1] = { id .. " " .. s, S.topics[id].label } end
		end
		out[#out + 1] = { "reset", L["none"] }
		return out
	end,
	run = function(args)
		local S = ns.Sources
		local words = {}
		for w in ns.Lower(tostring(args or "")):gmatch("%S+") do words[#words + 1] = w end
		local function All()
			local lines = { L["Which addon answers first where two can: .sources <what> <addon> puts it first; .sources <what> reset, or .sources reset, goes back"] }
			for _, id in ipairs(S.list) do lines[#lines + 1] = SourcesLine(id) end
			return lines
		end
		if #words == 0 then return All() end
		if words[1] == "reset" and #words == 1 then
			for _, id in ipairs(S.list) do S.Set(id, nil) end
			return All()
		end
		local id = S.TopicOf(words[1])
		if not id then return { L["Not one of these: %s"]:format(table.concat(S.list, ", ")) } end
		local t = S.topics[id]
		if not words[2] then return { SourcesLine(id) } end
		if words[2] == "reset" or words[2] == "default" then
			S.Set(id, nil)
			return { SourcesLine(id) }
		end
		local want = S.WORDS[words[2]]
		local own = false
		for _, s in ipairs(t.sources) do if s == want then own = true end end
		if not own then
			local names = {}
			for _, s in ipairs(t.sources) do names[#names + 1] = s end
			return { L["Not one of these: %s"]:format(table.concat(names, ", ")) }
		end
		S.Set(id, want)
		return { SourcesLine(id) }
	end,
})

----------------------------------------------------------------------
-- Reaching for an addon that isn't there: @questie, @npc, @loot, @attune, @stored, their chains (> chain, > steps),
-- filters (reward:, sells:) and plain words (an NPC's role in Simple mode, "loot", "attunements", "how do i get into")
-- say in an extra footer line which addon to install for it. Nothing changes in the search itself.
----------------------------------------------------------------------

-- (each: `name` it's asked for by; `label` as players know it, when that's another, and `also`, any others that would do
-- as well; `missing`; what reaches for it: @kinds, key: filters, key:value ones, Simple mode's `words`, and `asks`, its
-- questions: a function of the line, lowercase, and its words as a set)
I.ADDONS = {
	-- (TrainerSpells' trainers as @npc without Questie: Questie still missing for every other NPC)
	{ name = "Questie", label = "QuestieDB", also = "Questie", missing = function()
			local p = ns.providers.npc
			return not (ns.providers.questie or (p and not p.trainersOnly))
		end,
		kinds = { questie = true, questdb = true, allquests = true, npc = true, npcs = true, mob = true, mobs = true, vendor = true,
			mailbox = true, mailboxes = true, forge = true, forges = true, anvil = true, anvils = true,
			cookingfire = true, cookingfires = true, moonwell = true, moonwells = true },
		keys = { reward = true, rewards = true, sells = true, sold = true } },
	-- (AtlasLoot's own: OneForAll registers a @loot of its planner's gear without it)
	{ name = "AtlasLoot", missing = function() return not (I.loot and I.loot.on) end,
		kinds = { loot = true, atlasloot = true, al = true } },
	{ name = "Attune", also = "OneForAll", missing = function() return not ns.providers.attune end,
		kinds = { attune = true, attunes = true, attunement = true, attunements = true },
		words = { attunements = true, attuned = true } },
	{ name = "WhatsTraining", label = "What's Training", also = "TrainerSpells", missing = function() return not ns.providers.training end,
		outdated = function() return ns.WhatsTraining and ns.WhatsTraining.Loaded() and not ns.WhatsTraining.Api() end,
		kinds = { training = true, train = true, trainable = true, whatstraining = true },
		words = { training = true, trainable = true } },
	{ name = "WhatsTrainingCatalog", label = "What's Training", also = "TrainerSpells", kinds = {},
		-- (TrainerSpells' class spells do too)
		missing = function()
			local CS = ns.ClassSpells
			return not (CS and ((CS.Api and CS.Api()) or (CS.FromTrainerSpells and CS.FromTrainerSpells())))
		end,
		outdated = function() return ns.WhatsTraining and ns.WhatsTraining.Loaded() and true or false end },
	-- (your alts' bags and banks, @stored, come from Syndicator or BagBrother (Bagnon's): said only with neither
	-- detected, naming both. Simple mode's "bank" is the banker: no word of its own)
	{ name = "Syndicator", also = "BagBrother", missing = function()
			local S = ns.Stored
			return not (S and ((S.SyndicatorAPI and S.SyndicatorAPI()) or (S.BrotherBags and S.BrotherBags())
				or (ns.Bags and ns.Bags.Bagnon and ns.Bags.Bagnon())))
		end,
		kinds = { stored = true, alts = true, alt = true, bank = true, banks = true, mybank = true, storage = true, everywhere = true,
			syndicator = true, bagnon = true },
		keys = { on = true, who = true },
		values = { ["in:bank"] = true, ["in:guild"] = true } },
}
-- (@favorite: the items starred in DungeonJournal, 1.5.3)
I.ADDONS[#I.ADDONS + 1] = { name = "ForeverDungeonJournal", label = "DungeonJournal", missing = function() return not ns.providers.favorite end,
	kinds = { favourite = true, favourites = true, favorite = true, favorites = true, fav = true, favs = true } }
-- (auction house prices: either one; TradeSkillMaster asked first)
I.ADDONS[#I.ADDONS + 1] = { name = "TradeSkillMaster", also = "Auctionator", missing = function() return not (ns.Auctionator and ns.Auctionator.On()) end,
	kinds = {}, words = { auctionable = true, undercut = true }, values = { ["is:auctionable"] = true, ["is:undercut"] = true,
	["sort:ahvalue"] = true, ["sort:ah"] = true, ["sort:ahprice"] = true, ["sort:market"] = true } }
-- (OneForAll's parts each a name of their own, the label saying OneForAll: one name for several kept only the last, and
-- a chain asking for one was answered for another: 1.4.15, the release review. @book and @itemset have a second
-- source; @book's QuestieDB books are read a while after login: not missing meanwhile)
I.ADDONS[#I.ADDONS + 1] = { name = "OneForAllBooks", label = "OneForAll", also = { "QuestieDB", "Questie" }, missing = function()
		local B = ns.LibraryBooks
		return not ns.providers.book and not (B and B.Pending and B.Pending())
	end,
	kinds = { book = true, books = true, librarybook = true, librarybooks = true, library = true }, words = { library = true } }
I.ADDONS[#I.ADDONS + 1] = { name = "OneForAll", missing = function() return not ((ns.HunterPets and ns.HunterPets.on) or (ns.OneForAll and ns.OneForAll.Loaded())) end,
	kinds = {}, words = { tame = true, tameable = true }, values = { ["is:tameable"] = true, ["is:ability"] = true } }
I.ADDONS[#I.ADDONS + 1] = { name = "OneForAllSets", label = "OneForAll", also = "AtlasLoot", missing = function() return not ns.providers.itemset end,
	kinds = { itemset = true, itemsets = true, tierset = true, tiersets = true, setpiece = true, setpieces = true } }
-- ("boat" alone is any name's word: with where or when, "nearest boat", "zeppelin to orgrimmar", "when does the next boat
-- leave"; a zeppelin master is Questie's NPC)
local WAYS = { boat = true, boats = true, ferry = true, ship = true, ships = true, zeppelin = true, zeppelins = true, tram = true }
local WAY_CUES = { nearest = true, closest = true, nearby = true, next = true, to = true, when = true, where = true, leave = true }
I.ADDONS[#I.ADDONS + 1] = { name = "OneForAllTransport", label = "OneForAll", missing = function() return not ns.providers.transport end,
	kinds = { transport = true, transports = true, boat = true, boats = true, ship = true, ships = true,
		zeppelin = true, zeppelins = true, tram = true },
	asks = function(line, words)
		if words.master or words.masters then return false end
		local way, cue = false, WAYS[line] or false
		for w in pairs(words) do way, cue = way or WAYS[w] or false, cue or WAY_CUES[w] or false end
		return way and cue
	end }
-- (1.14.6: the Waylaid Crates, the Ley Lines, the BiS lists and the enchants named no addon at all)
I.ADDONS[#I.ADDONS + 1] = { name = "OneForAllCrates", label = "OneForAll", missing = function() return not ns.providers.crate end,
	kinds = { crate = true, crates = true, waylaid = true }, words = { waylaid = true },
	-- ("crates i can fill", "cheapest crate for favor", "plan for 1000 favor")
	asks = function(line, words)
		local favor = words.favor or words.favour
		if words.crate or words.crates then return line == "crates" or favor or words.fill or words.cheapest or false end
		return favor and (words.plan or words.cheapest) or false
	end }
I.ADDONS[#I.ADDONS + 1] = { name = "OneForAllLeylines", label = "OneForAll", missing = function() return not ns.providers.leyline end,
	kinds = { leyline = true, leylines = true, convergence = true, convergences = true, ley = true, skyborne = true },
	words = { leyline = true, leylines = true, convergence = true, convergences = true },
	asks = function(line, words) return (words.ley and (words.line or words.lines)) or line:find("^skyborne spots?$") ~= nil end }
I.ADDONS[#I.ADDONS + 1] = { name = "OneForAllBis", label = "OneForAll", also = "AtlasLoot", missing = function() return not ns.providers.bis end,
	kinds = { bis = true, bestinslot = true, prebis = true, preraidbis = true }, words = { bis = true, prebis = true },
	asks = function(line) return line:find("%f[%w]best in slot%f[%W]") ~= nil end }
I.ADDONS[#I.ADDONS + 1] = { name = "AtlasLootEnchants", label = "AtlasLoot", also = "OneForAll", missing = function() return not ns.providers.enchant end,
	kinds = { enchant = true, enchants = true, enchantment = true, enchantments = true }, words = { enchants = true, enchantments = true },
	-- ("enchant for my weapon")
	asks = function(line) return line:find("%f[%w]enchant for ") ~= nil end }
-- (1.16.6: "hyjal boss abilities", "raid boss mechanics")
I.ADDONS[#I.ADDONS + 1] = { name = "OneForAllBossAbilities", label = "OneForAll", missing = function() return not ns.providers.bossability end,
	kinds = { bossability = true, bossabilities = true, bossspell = true, bossspells = true },
	asks = function(_, words) return (words.boss or words.bosses) and (words.abilities or words.mechanics or words.spells) or false end }
local BY_NAME = {}
for _, a in ipairs(I.ADDONS) do BY_NAME[a.name] = a end

--- Of the addons that would do, by label: the name of the one that is installed all the same, or nil. (Asked only of
--- something missing: it's there, and Terminal can't use it. QuestieDB and Questie are one database: with either there,
--- installing the other wouldn't help.)
local function OurQuestie()
	if QD.Refused() then return "QuestieDB" end
	return (QD.HasQuestie() and "Questie") or (QD.Lib() and "QuestieDB") or nil
end
local THERE = {
	QuestieDB = OurQuestie, Questie = OurQuestie,
	AtlasLoot = function() return LoadedCore() and "AtlasLoot" end,
	OneForAll = function() return ns.OneForAll and ns.OneForAll.Loaded() and "OneForAll" end,
	["What's Training"] = function() return ns.WhatsTraining and ns.WhatsTraining.Loaded() and "What's Training" end,
	TrainerSpells = function() return ns.TrainerSpells and ns.TrainerSpells.Loaded() and "TrainerSpells" end,
}
--- An entry's addons in two lists of labels: the installed ones Terminal can't use, the ones to install.
local function Unusable(a)
	local there, get, seen = {}, {}, {}
	local all = { a.label or a.name }
	for _, n in ipairs(type(a.also) == "table" and a.also or { a.also }) do all[#all + 1] = n end
	for _, n in ipairs(all) do
		-- (the others: said to have failed at login, so they're there)
		local found
		if THERE[n] then found = THERE[n]() else found = I.failed[n] and n end
		if not found then get[#get + 1] = n
		elseif not seen[found] then seen[found] = true; there[#there + 1] = found end
	end
	return there, get
end

-- Simple mode's word for an NPC's role ("innkeeper", "trainer"): Questie's NPCs
local function NpcWord(w)
	local E, F = ns.Easy, ns.Filters
	local spec = E and E.WORDS and E.WORDS[w]
	if type(spec) ~= "string" then return false end
	if spec:find("^trainer:") then return true end
	local v = spec:match("^is:(%a+)$")
	local where = v and F and F.APPLIES and F.APPLIES.is[v]
	for _, k in ipairs(where or {}) do if k == "npc" then return true end end
	return false
end

-- Do these words name a dungeon or raid (Terminal's own list of entrances: each word in one's name, or its shorthand,
-- "mc"), or say dungeon, raid or boss?
local GENERIC = { dungeon = true, dungeons = true, raid = true, raids = true, boss = true, bosses = true, instance = true }
local function NamesInstance(what)
	local words = {}
	for w in what:gsub("'", ""):gsub("[%p]", " "):gmatch("%S+") do
		if w ~= "the" then words[#words + 1] = w end
	end
	if #words == 0 then return false end
	if #words == 1 and GENERIC[words[1]] then return true end
	for _, d in ipairs(I.ENTRANCES or {}) do
		local n = " " .. ns.Lower(d[1]):gsub("'", ""):gsub("[%p]", " ") .. " "
		local all = true
		for _, w in ipairs(words) do
			local found = n:find(" " .. w, 1, true) ~= nil
			for _, full in ipairs(not found and ns.Shorthand and ns.Shorthand[w] or {}) do
				if n:find(" " .. full:gsub("'", ""), 1, true) then found = true break end
			end
			if not found then all = false break end
		end
		if all then return true end
	end
	return false
end
I._.NamesInstance = NamesInstance

local function Missing(name)
	local a = BY_NAME[name]
	return a and a.missing() and a or nil
end

--- Is this addon (by its name in I.ADDONS: "Questie", "AtlasLoot") not installed, or not ready? (.tour, Tour.lua)
function I.AddonMissing(name) return Missing(name) ~= nil end

I.TRAINING_ASKS = { "^what can i train", "^what can i learn$", "^what can i learn now", "^what do i learn",
	"^what spells can i learn", "^what spells do i learn", "^when do i learn ", "^when can i learn ", "^spells to learn",
	"^spells to train", "^what should i train", "^what to train" }

local hintText, hintFor
--- The addon a line reaches for that isn't installed: { name, what }, or nil. Its syntax in any mode (an @kind, a
--- key:value filter, a > link); Simple mode's words too (an NPC's role, "molten core loot", "how do i get into mc",
--- "attunements", a chain's words: "quest chain for x").
function I.MissingFor(text)
	if type(text) ~= "string" or not text:find("%S") then return nil end
	local lt = ns.Lower(text)
	local simple = ns.Easy and ns.Easy.On and ns.Easy.On()
	local P = ns.Pipes
	local afterLink = false
	for w in lt:gmatch("%S+") do
		if w == ">" then
			afterLink = true
		elseif afterLink then
			-- (a link word: the relation an addon brings, while it isn't there)
			afterLink = false
			for name, defs in pairs(P and P.relations or {}) do
				local def = defs[1]
				local named = w == name
				for _, al in ipairs(def and def.aliases or {}) do if w == al then named = true end end
				if named and def.addon and not P.Available(name) and Missing(def.addon) then return Missing(def.addon) end
			end
		else
			local kind = w:match("^@(%S+)")
			local key = w:match("^[-!]?(%a+):")
			local kv = key and (key .. ":" .. (w:match(":(.*)$") or ""))
			for _, a in ipairs(I.ADDONS) do
				if a.missing() and ((kind and a.kinds[kind]) or (key and a.keys and a.keys[key]) or (kv and a.values and a.values[kv])
					or (simple and not kind and not key and a.words and a.words[w])) then
					return a
				end
			end
			if simple and not kind and not key and NpcWord(w) and Missing("Questie") then return Missing("Questie") end
		end
	end
	if not simple or lt:find("[@>|]") or lt:find(":%S") then return nil end
	local line = lt:gsub("'", ""):gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")
	-- a question of an addon's own ("crates i can fill", "nearest boat")
	local words = {}
	for w in line:gmatch("%w+") do words[w] = true end
	for _, a in ipairs(I.ADDONS) do if a.asks and a.asks(line, words) and a.missing() then return a end end
	-- a chain's words, its link an addon's ("quest chain for x", "steps for mc")
	local first, last = line:match("^%S+"), line:match("%S+$")
	for _, ph in ipairs(P and P.PHRASES or {}) do
		if P.PhraseFits(ph, first, last) then
			local defs = P.relations[ph[2]]
			local def = defs and defs[1]
			-- (words that are a chain only when they name a container or a giver, "x loot", "x quests": nobody can say without
			-- Questie, so nothing is hinted by them, 1.15.9)
			local what = ph[3] ~= "container" and ph[3] ~= "questgiver" and def and def.addon and not P.Available(ph[2]) and Missing(def.addon) and line:match(ph[1])
			-- (your own bags and bank are no container of Questie's: "what is in my bank")
			if what and what:find("^my ") then what = nil end
			-- (Attune's: an instance's steps, not "dance steps")
			if what and (def.addon ~= "Attune" or NamesInstance(what)) then return Missing(def.addon) end
		end
	end
	-- spirit healers, zeppelin masters: Questie's NPCs ("nearest spirit healer", "graveyard")
	if (line:find("spirit healer", 1, true) or line:find("graveyard", 1, true) or line:find("zeppelin master", 1, true)) and Missing("Questie") then return Missing("Questie") end
	-- an instance's loot ("molten core loot", "loot from brd", "dungeon loot"), its attunement ("mc attunement",
	-- "attunement for onyxia"), how to get in ("how do i get into mc")
	local at = Missing("AtlasLoot")
	if at then
		local what = line:match("^(.+) loot$") or line:match("^loot from (.+)$") or line:match("^loot in (.+)$")
		if what and NamesInstance(what) then return at end
	end
	-- what you can train ("what can i train", "what do i learn next level", "when do i learn fireball")
	local wt = Missing("WhatsTraining")
	if wt then
		for _, pat in ipairs(I.TRAINING_ASKS) do if line:find(pat) then return wt end end
	end
	-- every class's spells ("druid spells", "upcoming spells", "spells at level 30"; not "my spells": the spellbook's)
	local cat = Missing("WhatsTrainingCatalog")
	local CQ = cat and ns.ClassSpells and ns.ClassSpells.Q
	if CQ and CQ.Parse then
		local q = CQ.Parse(text)
		if q and not q.known then return cat end
	end
	local an = Missing("Attune")
	if an then
		local what = line:match("^(.+) attunement$") or line:match("^attunement for (.+)$")
			or line:match("^how do i get into (.+)$") or line:match("^how to get into (.+)$") or line:match("^how do i get attuned to (.+)$")
			or line:match("^how to get attuned to (.+)$")
		if what and NamesInstance(what) then return an end
	end
	return nil
end

--- The footer's extra line for a line typed: which addon to install for what it reaches for (every one that would do),
--- or that the one installed can't be used; nil when nothing is missing.
function I.MissingHint(text)
	local key = ((ns.Easy and ns.Easy.On and ns.Easy.On()) and "1" or "0") .. tostring(text)
	if key == hintFor then return hintText end
	hintFor = key
	-- (the loot log's own questions say "loot" too: "what did i loot" is answered without AtlasLoot)
	local LL = ns.LootLog
	local a = I.MissingFor(text)
	if a and a.name == "AtlasLoot" and LL and LL.Question and type(text) == "string" and LL.Question(text) then a = nil end
	-- (short, under the status, the addon's name in the text's colour: 0.50.6, the player's screenshot)
	local th = ns.Theme and ns.Theme.Get and ns.Theme.Get()
	local function Named(n) return th and th.text and ("|cff" .. th.text .. n .. "|r") or n end
	local label = a and (a.label or a.name)
	local old = a and a.outdated and a.outdated()
	hintText = nil
	if old then
		hintText = L["Update %s for this."]:format(Named(label)) -- (installed but too old)
	elseif a then
		-- (any of them does it: all named; one that's installed and can't be used said so, not to be installed again)
		local there, get = Unusable(a)
		for i, n in ipairs(get) do get[i] = Named(n) end
		local last = table.remove(get)
		local names = #get > 0 and L["%s or %s"]:format(table.concat(get, ", "), last) or last
		local bad = there[1] and Named(there[1])
		hintText = (bad and names and L["Terminal can't use your %s for this: install %s."]:format(bad, names))
			or (bad and L["Terminal can't use your %s for this: .integrations says why."]:format(bad))
			or L["Install %s for this."]:format(names)
	end
	return hintText
end
function I.ForgetHint() hintFor, hintText = nil, nil end -- (tests: an addon came or went)
