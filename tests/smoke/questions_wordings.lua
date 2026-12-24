-- The ways a question is really asked (the 1.14.0 survey: about 330 wordings tried): each wording that worked beside those
-- that didn't; how many of a thing you have ("how many iron bars do i have" said "You don't carry iron bars" with twenty
-- in the bags); Terminal's own help after every question that answers.
local T = ...
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local L, Q, I, QD, F = ns.L, ns.Questions, ns.Integrations, ns.QuestieData, ns.Filters
local RestoreLists = T.KeepLists()

local function Entity(rows)
	local ids = {}
	for id in pairs(rows) do ids[#ids + 1] = id end
	table.sort(ids)
	return { Get = function(id, field) return rows[id] and rows[id][field] end, GetAllIds = function() return ids end }
end
local function Fresh()
	I.npc.on, I.npc.list, I.npc.names, I.npc.busy = false, nil, nil, false
	I.qdb.list, I.qdb.names, I.qdb.busy = nil, nil, false
	QD.ResetForTests()
	F.ClearCache(); F.ClearSold()
	ns.QuestRewards.Forget()
	ns.DidYouMean.Forget()
end
-- a list of Terminal's with these rows
local function List(id, rows)
	for _, e in ipairs(rows) do e._lname = ns.Lower(e.name); e.kind = e.kind or id end
	local was = ns.providers[id]
	ns.providers[id] = setmetatable({ id = id, _dirty = true, _entries = rows, collect = function() return rows end }, { __index = was })
	ns:GetEntries(ns.providers[id])
end
local function Names(rows)
	local t = {}
	for i, e in ipairs(rows or {}) do t[i] = tostring(e.name) end
	return table.concat(t, " | ")
end

local WT = assert(loadfile("Terminal/tests/lib/wt_catalog.lua"))()
local CS, X = ns.ClassSpells, ns.Experience
local save = { Q = _G.Questie, L = _G.QuestieLoader, Lib = _G.LibQuestieDB, class = _G.UnitClass, race = _G.UnitRace, level = _G.UnitLevel,
	count = C_Item.GetItemCount, easy = ns.db.easyMode, api = rawget(_G, "WT_API"), known = rawget(_G, "IsPlayerSpell"),
	name = C_Spell.GetSpellName, here = I.Here, dist = I.NpcDistance, read = X.ReadMe, session = X.session, bind = _G.GetBindLocation }

local ok, err = pcall(function()
	_G.Questie, _G.QuestieLoader = nil, nil
	_G.UnitClass = function() return "Mage", "MAGE" end
	_G.UnitRace = function() return "Human", "Human", 1 end
	_G.UnitLevel = function() return 30 end
	_G.LibQuestieDB = {
		Quest = Entity({ [500] = { name = "Wolf Trouble", questLevel = 20, requiredLevel = 16, zoneOrSort = 12, startedBy = { { 240 } } },
			[501] = { name = "Linen Cloth", questLevel = 20, requiredLevel = 16, zoneOrSort = 12, startedBy = { { 240 } } } }),
		Npc = Entity({ [240] = { name = "Marshal Dughan", spawns = { [12] = { { 42.1, 65.9 } } }, npcFlags = 2 + 4, friendlyToFaction = "AH" },
			[295] = { name = "Innkeeper Farley", spawns = { [12] = { { 43.7, 65.8 } } }, npcFlags = 8, friendlyToFaction = "AH" } }),
		Item = Entity({ [2589] = { name = "Linen Cloth" }, [2840] = { name = "Copper Bar" }, [3575] = { name = "Iron Bar" },
			[929] = { name = "Healing Potion" }, [2459] = { name = "Swiftness Potion" }, [6219] = { name = "Arclight Spanner" },
			[2304] = { name = "Light Armor Kit" }, [159] = { name = "Refreshing Spring Water", vendors = { 240 } } }),
		flavor = { name = "Forever", rules = "Classic" },
		Enum = { byExpansion = { Classic = { npcFlags = { QUEST_GIVER = 2, VENDOR = 4, TRAINER = 16, INNKEEPER = 8 } } } },
	}
	I.Here = function() return { cont = 1, x = 0, y = 0 } end
	I.NpcDistance = function(id) if id == 295 or id == 240 then return 42, { cont = 1, x = 30, y = 30 } end end
	Fresh()
	I.Setup(); FlushAll()

	-- your bags, your statistics, your reputations
	local COUNT = { [2589] = 40, [2840] = 12, [3575] = 20, [14529] = 7, [14530] = 5, [3928] = 3, [2770] = 9, [4338] = 2, [17031] = 4, [2304] = 1 }
	List("items", {
		{ name = "Linen Cloth", itemID = 2589, key = 2589 }, { name = "Copper Bar", itemID = 2840, key = 2840 },
		{ name = "Iron Bar", itemID = 3575, key = 3575 }, { name = "Runecloth Bandage", itemID = 14529, key = 14529 },
		{ name = "Heavy Runecloth Bandage", itemID = 14530, key = 14530 }, { name = "Superior Healing Potion", itemID = 3928, key = 3928 },
		{ name = "Copper Ore", itemID = 2770, key = 2770 }, { name = "Core of Earth", itemID = 4338, key = 4338 },
		{ name = "Rune of Teleportation", itemID = 17031, key = 17031 }, { name = "Light Armor Kit", itemID = 2304, key = 2304 } })
	C_Item.GetItemCount = function(id) return COUNT[id] or 0 end
	List("statistics", { { name = "Total deaths", key = 1 }, { name = "Gold looted", key = 2 }, { name = "Total gold acquired", key = 3 } })
	List("reputation", { { name = "Timbermaw Hold", factionID = 576, key = 576 } })
	-- every class's spells
	WT.CATALOG.MAGE = { WT.Entry(116, 4), WT.Entry(12051, 20) }
	WT.CATALOG.PRIEST = { WT.Entry(1243, 1), WT.Entry(139, 8) }
	_G.WT_API = WT.CatalogApi()
	local SPELLS = { [116] = "Frostbolt", [12051] = "Evocation", [1243] = "Power Word: Fortitude", [139] = "Renew" }
	C_Spell.GetSpellName = function(id) return SPELLS[id] or save.name(id) end
	_G.IsPlayerSpell = function() return false end
	CS.Forget(); CS.ForgetLoads(); CS.ForgetRows()
	ns.providers.classspells._dirty = true
	ns.db.easyMode = true; UI:EasyChanged()

	io.write("[questions: the same question, said another way]\n")
	do
		local SAID = {
			XpRate = { "how long to level", "xp per hour", "how much xp to level", "how much xp do i need", "how much more xp do i need to level",
				"how long until level 40", "how long until 40", "xp to next level", "how much xp do i have" },
			LevelOf = { "deadmines level", "what level is deadmines", "what level for deadmines", "what level do i need for deadmines",
				"what level should i be for deadmines", "level range for deadmines" },
			QuestPeople = { "who gives wolf trouble", "where do i start wolf trouble", "where does wolf trouble start", "how do i start wolf trouble",
				"where do i get wolf trouble", "where do i turn in wolf trouble" },
			ClassSpells = { "when do i learn frostbolt", "what level do i learn frostbolt", "at what level do i learn frostbolt",
				"when do i get evocation", "what level do i get evocation", "what level does priest get fortitude" },
			QuestsHere = { "quests here", "zone quests", "quests in this zone", "what quests are in this zone", "quests in this area", "what quests can i do here" },
			HearthBind = { "where is my hearthstone", "where is my hearthstone set", "where is my hearthstone set to", "what is my hearthstone set to" },
			RepQuests = { "how do i get exalted with timbermaw", "timbermaw rep quests", "how do i raise my rep with timbermaw",
				"how do i gain rep with timbermaw", "how do i get timbermaw rep", "how to get timbermaw rep", "how to farm timbermaw rep",
				"what gives timbermaw rep" },
			Suggest = { "what should i do", "what now", "what should i do right now", "what to do next", "what should i do today", "so what should i do next please" },
			Statistics = { "how much gold have i made", "how much gold did i make", "how much gold did i make today", "how many times have i died",
				"how do i see my stats" },
			WayTo = { "how to get into hyjal", "how do i get to hyjal", "how do i get to deadmines" },
			VendorSells = { "vendor sells refreshing", "vendors sell linen cloth" },
			BiggerBags = { "bigger bags", "how do i get bigger bags", "where to get larger bags", "how do i get a bigger bag", "where can i get bigger bags" },
			MissingRecipes = { "recipes i can learn now", "how do i learn a new recipe", "how do i learn new recipes", "how do i learn recipes" },
			GroupQuests = { "party quests", "how do i share a quest", "raid quests to share", "my raid's quests", "who in my raid is on my quests" },
			Mail = { "my mail", "how do i see my mail", "how do i list my mail", "how do i get my mail", "do i have mail" },
			Auctions = { "my auctions", "how many auctions do i have" },
			HowTo = { "how do i send to party", "how do i make my own command", "how do i open settings", "what does shift enter do" },
			HaveQ = { "how many linen do i have", "how many iron bars do i have" },
			Chains = { "where to get linen cloth", "where do i get linen cloth", "where to learn thorium belt recipe", "how do i learn the recipe for thorium belt",
				"mats for thorium belt" },
			PerField = { "quests per zone" },
		}
		local n, wrong = 0, {}
		for id, lines in pairs(SAID) do
			for _, line in ipairs(lines) do
				n = n + 1
				local top = Q.Ranked(line)[1]
				if not (top and top.a.id == id) then wrong[#wrong + 1] = line .. " -> " .. tostring(top and top.a.id) .. ", not " .. id end
			end
		end
		table.sort(wrong)
		check(#wrong == 0, "each wording is its question's: " .. table.concat(wrong, "; "))
		io.write(("  %d wordings\n"):format(n))
		-- a word none of them knows: another question's, or a search
		for _, line in ipairs({ "quests in the barrens", "raid quests", "my raid quests", "dungeon quests", "quests that need a raid",
			"where can i set my hearthstone", "how long to level fishing", "how long do i have left", "how do i open my bags",
			"how do i open the map", "how do i send mail", "how do i get to the auction house", "my rep", "attack power food" }) do
			local top = Q.Ranked(line)[1]
			check(top == nil, line .. ": no question's: " .. tostring(top and top.a.id))
		end
	end

	io.write("[questions: what they answer]\n")
	do
		-- the rows, not only who takes the line
		local function First(line) local r = Q.Answer(line) return r and r[1] or {}, r end
		check(First("who gives wolf trouble").name == "Marshal Dughan" and First("where does wolf trouble start").name == "Marshal Dughan",
			"where does a quest start: its giver: " .. tostring(First("where does wolf trouble start").name))
		local _, all = First("what level does priest get fortitude")
		check(Names(all) == "Power Word: Fortitude", "the owner's: what level does priest get fortitude: " .. Names(all))
		check(First("what level do i learn frostbolt").name == "Frostbolt", "what level do i learn frostbolt: the spell and its level")
		check(Q.Ranked("when do i get my mount")[1].a.answer(Q.Ranked("when do i get my mount")[1].q) == nil,
			"when do i get <no spell>: passed on, not \"No spell that fits\"")
		check(ns.VendorSells.Line(ns.VendorSells.Question("vendor sells Refreshing Spring Water")) == '@npc sells:"refreshing spring water" faction:friendly sort:distance ',
			"vendor sells: its line")
		local sells = F.Parse("sells:refreshing")
		check(sells({ kind = "npc", key = 240, npcID = 240 }), "the owner's: vendor sells refreshing: by part of the item's name")
		check(ns.WayTo.Line(ns.WayTo.Question("how to get into hyjal")):find("@map.*@flight.* hyjal $"), "the owner's: how to get into hyjal: its map and flight points: "
			.. ns.WayTo.Line(ns.WayTo.Question("how to get into hyjal")))
		check(First("how do i get to hyjal").kind == "flight", "...found: " .. tostring(First("how do i get to hyjal").name))
		-- today isn't its rows' date
		local _, today = First("what should i do today")
		local _, now = First("what should i do")
		check(Names(today) == Names(now), "what should i do today: as what should i do: " .. Names(today))
		-- the experience still needed first, whether you've gained any or not
		X.ReadMe = function() return { level = 30, xp = 4000, max = 45400 } end
		X.session = nil
		local need = ns.XpRate.Answer(ns.XpRate.Question("how much xp do i need"))
		check(need[1].name == L["%s experience to level %d"]:format("41,400", 31) and need[2].name == L["No experience gained this session yet"],
			"how much xp do i need: " .. Names(need))
		check(ns.XpRate.Answer(ns.XpRate.Question("how long to level"))[1].name ~= need[1].name, "how long to level: the time, as before")
		X.ReadMe = function() return { level = 60, maxed = true } end
		check(Names(ns.XpRate.Answer(ns.XpRate.Question("how much xp to level"))) == L["Max level"], "at the cap: said once")
		X.ReadMe, X.session = save.read, save.session
	end

	io.write("[didyoumean: a slip in a nearest search]\n")
	do
		local function Offered(line)
			UI:Open(""); UI:SetQuery(line); FlushAll()
			local t = {}
			for _, e in ipairs(UI.Results()) do t[#t + 1] = tostring(e.kind) .. ":" .. tostring(e.name) end
			UI:Hide(); FlushAll()
			return table.concat(t, " | ")
		end
		check(Offered("nearest innkeeper"):find("Innkeeper Farley", 1, true), "nearest innkeeper: found: " .. Offered("nearest innkeeper"))
		check(Offered("nearest vender"):find("suggestion:nearest vendor", 1, true), "nearest vender: nearest vendor offered: " .. Offered("nearest vender"))
		check(not Offered("nearest bankeer"):find("suggestion:", 1, true), "nearest bankeer: no banker here, not offered: " .. Offered("nearest bankeer"))
	end

	io.write("[questions: how many of a thing you have]\n")
	do
		local HV = ns.HaveQ
		local function Have(line) local q = HV.Question(line) return q and Names(HV.Answer(q)) end
		for line, want in pairs({
			["how many iron bars do i have"] = "Iron Bar", ["do i have an iron bar"] = "Iron Bar", ["do i have a rune of teleportation"] = "Rune of Teleportation",
			["do i have runes of teleportation"] = "Rune of Teleportation", ["how many runecloth bandages do i have"] = "Runecloth Bandage | Heavy Runecloth Bandage",
			["do i have any healing potions"] = "Superior Healing Potion", ["how many potions do i have"] = "Superior Healing Potion",
			["how many bandages do i have"] = "Runecloth Bandage | Heavy Runecloth Bandage", ["how much ore do i have"] = "Copper Ore",
			["how many bars do i have"] = "Iron Bar | Copper Bar", ["do i have any linen left"] = "Linen Cloth",
		}) do check(Have(line) == want, line .. ": " .. tostring(Have(line))) end
		-- none: said of an item only, the plural's too
		check(Have("do i have an arclight spanner") == L["You don't carry %s."]:format("an arclight spanner")
			and Have("how many swiftness potions do i have") == L["You don't carry %s."]:format("swiftness potions"), "an item you don't have: said so: "
			.. tostring(Have("do i have an arclight spanner")))
		-- not an item: no answer of its own
		for _, line in ipairs({ "how much armor do i have", "how much honor do i have", "how much mana do i have", "how much health do i have",
			"how much crit do i have", "how many talent points do i have", "do i have fireball", "do i have dual wield",
			"do i have enough gold for a mount", "do i have the flight path to ratchet", "how many deaths do i have" }) do
			local q = HV.Question(line)
			check(not q or HV.Answer(q) == nil, line .. ": not of an item: " .. tostring(q and Names(HV.Answer(q))))
		end
	end
end)
check(ok, "wordings ran: " .. tostring(err))

UI:Hide(); FlushAll()
X.ReadMe, X.session = save.read, save.session
I.Here, I.NpcDistance = save.here, save.dist
_G.Questie, _G.QuestieLoader, _G.LibQuestieDB = save.Q, save.L, save.Lib
_G.UnitClass, _G.UnitRace, _G.UnitLevel, C_Item.GetItemCount = save.class, save.race, save.level, save.count
_G.WT_API, _G.IsPlayerSpell, C_Spell.GetSpellName = save.api, save.known, save.name
RestoreLists()
Fresh()
CS.Forget(); CS.ForgetLoads(); CS.ForgetRows()
ns.db.easyMode = save.easy; UI:EasyChanged()
I.Setup(); FlushAll()
RestoreLists()
