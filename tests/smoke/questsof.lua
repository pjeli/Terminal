-- An item's quests (1.15.7, the player: "build all six": "what quest needs wool cloth" missed every quest that does), an
-- NPC's quests, and what a container holds: the chains' links that read Questie's data the other way round. A mocked
-- LibQuestieDB, as questchain.lua does.
local T = ...
local RestoreLists = T.KeepLists()
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local I, QD, QR, QA, QI, L, P = ns.Integrations, ns.QuestieData, ns.QuestRewards, ns.QuestAccess, ns.QuestItems, ns.L, ns.Pipes

local function drop(id)
	ns.providers[id] = nil
	for i = #ns.providerOrder, 1, -1 do if ns.providerOrder[i] == id then table.remove(ns.providerOrder, i) end end
	ns:AliasesChanged()
end
local function Entity(rows)
	local ids = {}
	for id in pairs(rows) do ids[#ids + 1] = id end
	table.sort(ids)
	return { Get = function(id, field) return rows[id] and rows[id][field] end, GetAllIds = function() return ids end }
end
local function Fresh()
	I.npc.on, I.npc.list, I.npc.names, I.npc.busy = false, nil, nil, false
	I.qdb.list, I.qdb.names, I.qdb.busy = nil, nil, false
	drop("npc"); drop("questie")
	QD.ResetForTests()
	ns.Filters.ClearCache()
	QR.Forget(); QR.ForgetRequires(); QR.ForgetFaction()
	QA.Forget(); QI.Forget(); QI.ForgetAsking()
	I.ForgetNpcItems()
	P.ClearSteps(); P.ForgetFriendly()
end
local function Names(rows)
	local t = {}
	for i, e in ipairs(rows) do t[i] = tostring(e.name) end
	return table.concat(t, " | ")
end
local function Has(s, w) return tostring(s):find(w, 1, true) ~= nil end

io.write("[an item's quests, an NPC's, what a container holds]\n")
do
	local Q = C_QuestLog
	local save = { Q = _G.Questie, L = _G.QuestieLoader, Lib = _G.LibQuestieDB, race = _G.UnitRace, class = _G.UnitClass,
		level = _G.UnitLevel, done = Q.IsQuestFlaggedCompleted, log = Q.GetLogIndexForQuestID, easy = ns.db.easyMode,
		item = C_Item.GetItemNameByID, al = rawget(_G, "AtlasLoot"), inst = C_Item.GetItemInfoInstant }
	_G.Questie, _G.QuestieLoader, _G.AtlasLoot = nil, nil, nil
	_G.UnitRace = function() return "Human", "Human", 1 end
	_G.UnitClass = function() return "Warrior", "WARRIOR", 1 end
	_G.UnitLevel = function() return 20 end
	local done, inLog = { [12] = true }, { [11] = 3 }
	Q.IsQuestFlaggedCompleted = function(id) return done[id] == true end
	Q.GetLogIndexForQuestID = function(id) return inLog[id] end
	local Z = 12
	local ITEMS = {
		[2592] = { name = "Wool Cloth", relatedQuests = { 12 } }, -- (its own list has one of its four)
		[2874] = { name = "An Unsent Letter", startQuest = 14 },
		[5523] = { name = "Small Barnacled Clam" },
		[5503] = { name = "Clam Meat", itemDrops = { 5523 } },
		[5498] = { name = "Small Lustrous Pearl", itemDrops = { 5523 } },
		[6000] = { name = "Iron Key", objectDrops = { 700, 701 } },
		[9004] = { name = "Linen Cloth", vendors = { 240 } },
		[9005] = { name = "Old Token", class = 12, relatedQuests = { 12 } },
	}
	C_Item.GetItemNameByID = function(id) return ITEMS[id] and ITEMS[id].name end
	C_Item.GetItemInfoInstant = function(id) return id, "x", "y", "", 0, ITEMS[id] and ITEMS[id].class or 7, 0 end
	_G.LibQuestieDB = {
		Quest = Entity({
			[10] = { name = "A Donation of Wool", questLevel = 20, zoneOrSort = Z, objectives = { nil, nil, { { 2592 } } }, startedBy = { { 240 } }, finishedBy = { { 240 } } },
			[11] = { name = "Warm Clothes", questLevel = 18, zoneOrSort = Z, objectives = { nil, nil, { { 9004 }, { 2592, "Wool Cloth" } } }, startedBy = { { 240 } }, finishedBy = { { 241 } } },
			[12] = { name = "Old Blankets", questLevel = 10, zoneOrSort = Z, objectives = { nil, nil, { { 2592 }, { 9005 } } } },
			[13] = { name = "A Horde Donation", questLevel = 20, zoneOrSort = Z, requiredRaces = 2 + 16 + 32 + 128, requiredSourceItems = { 2592, 9005 } },
			[14] = { name = "The Unsent Letter", questLevel = 22, zoneOrSort = Z },
			[15] = { name = "Nothing Asked", questLevel = 5, zoneOrSort = Z },
		}),
		Npc = Entity({
			[240] = { name = "Marshal Dughan", spawns = { [12] = { { 42.1, 65.9 } } }, npcFlags = 2, questStarts = { 10, 11 }, questEnds = { 10 } },
			[241] = { name = "William Pestle", spawns = { [12] = { { 43.1, 65.9 } } }, npcFlags = 2, questEnds = { 11 } },
			[230] = { name = "Muln Earthfury", npcFlags = 0 }, -- (the same name three times, as Forever has: the first with none)
			[243] = { name = "Muln Earthfury", npcFlags = 2, questStarts = { 14, 15 } },
			[244] = { name = "Muln Earthfury", npcFlags = 2, questStarts = { 15 }, questEnds = { 12 } },
			[242] = { name = "Stormwind Guard", spawns = { [12] = { { 43.1, 65.9 } } }, npcFlags = 0 },
		}),
		Item = Entity(ITEMS),
		Object = Entity({ [700] = { name = "Battered Chest" }, [701] = { name = "Battered Chest" }, [702] = { name = "Empty Crate" } }),
		flavor = { name = "Forever", rules = "Classic" },
		Enum = { byExpansion = { Classic = { npcFlags = { QUEST_GIVER = 2, VENDOR = 4, TRAINER = 16 } } } },
	}
	local ok, err = pcall(function()
		Fresh()
		I.Setup(); FlushAll()
		check(#ns:GetEntries(ns.providers.questie) == 6, "the quests indexed")
		QI.Asking(1); FlushAll()

		-- an item's quests, from every quest's objectives and the items it has you gather; where you stand on each
		for _, easy in ipairs({ false, true }) do
			ns.db.easyMode = easy; UI:EasyChanged()
			for _, q in ipairs({ "what quest needs wool cloth", "quests that need wool cloth", "which quests need wool cloth", "is wool cloth needed for a quest" }) do
				P.ClearSteps()
				local res = UI:SearchText(q)
				check(Names(res) == "Warm Clothes | A Donation of Wool | Old Blankets | A Horde Donation",
					"[quests] " .. q .. ": in your log first, to do, done, not yours: " .. Names(res))
			end
		end
		local res = UI:SearchText("wool cloth > quests")
		check(Has(res[1].detail, L["A quest needs it"]) and Has(res[4].detail, L["not for you"]) and Has(res[3].detail, L["done"]),
			"[quests] each says where you stand: " .. tostring(res[1].detail) .. " / " .. tostring(res[3].detail) .. " / " .. tostring(res[4].detail))
		-- "what uses": the quests too (nothing here is crafted of it)
		check(Names(UI:SearchText("what uses wool cloth")) == Names(res), "[quests] what uses wool cloth: its quests: " .. Names(UI:SearchText("what uses wool cloth")))
		-- the one an item starts; a name with its article
		res = UI:SearchText("what quest needs an unsent letter")
		check(Names(res) == "The Unsent Letter" and Has(res[1].detail, L["It starts this quest"]), "[quests] the one it starts: " .. Names(res) .. " / " .. tostring(res[1] and res[1].detail))
		check(#UI:SearchText("an unsent letter > uses") == 1 and UI:SearchText("an unsent letter > uses")[1].noActivate, "[quests] a quest it starts isn't a use of it")
		-- words naming no such item stay what they were
		for _, q in ipairs({ "quests that need a raid", "quests that need honored with stormwind", "what quest needs clam meat", "quests with upgrades" }) do
			check(P.Canonical(q) == nil, "[quests] " .. q .. ": not an item's quests: " .. tostring(P.Canonical(q)))
		end
		check(P.Canonical("what quest needs wool cloth") == "wool cloth > quests", "[quests] Alt+`: the chain")

		-- an NPC's (1.15.8): those he gives and those only turned in to him; one whose name ends in "quests" isn't made up
		for _, easy in ipairs({ false, true }) do
			ns.db.easyMode = easy; UI:EasyChanged()
			for _, q in ipairs({ "what quests does marshal dughan give", "quests from marshal dughan", "marshal dughan's quests", "marshal dughan quests", "quests given by marshal dughan" }) do
				P.ClearSteps()
				local r = UI:SearchText(q)
				check(Names(r) == "Warm Clothes | A Donation of Wool" and Has(r[1].detail, L["Gives it"]), "[giver] " .. q .. ": " .. Names(r))
			end
		end
		ns.db.easyMode = false; UI:EasyChanged()
		res = UI:SearchText("william pestle > quests")
		check(Names(res) == "Warm Clothes" and Has(res[1].detail, L["Turned in here"]), "[giver] only turned in to him: said: " .. Names(res) .. " / " .. tostring(res[1] and res[1].detail))
		check(Names(UI:SearchText("@npc dughan > quests")) == "Warm Clothes | A Donation of Wool", "[giver] picked with @npc: " .. Names(UI:SearchText("@npc dughan > quests")))
		check(Names(UI:SearchText("muln earthfury > quests")) == "The Unsent Letter | Nothing Asked | Old Blankets" and P.Canonical("what quests does muln earthfury give") == "muln earthfury > quests",
			"[giver] several of one name: every one's, none twice: " .. Names(UI:SearchText("muln earthfury > quests")))
		check(#I.NpcIdsNamed("muln earthfury") == 3 and I.NpcIdsNamed("muln earthfury")[1] == I.NpcIdNamed("muln earthfury") and #I.NpcIdsNamed("muln") == 0, "[giver] the ids of a name, whole")
		-- one taken while Terminal is open: the same line says so
		check(not Has(UI:SearchText("wool cloth > quests")[1].name, "Donation"), "[quests] the donation isn't first yet")
		inLog[10], inLog[11] = 4, nil
		T.Fire("QUEST_ACCEPTED", 10)
		check(UI:SearchText("wool cloth > quests")[1].name == "A Donation of Wool", "[quests] taken meanwhile: in your log now: " .. Names(UI:SearchText("wool cloth > quests")))
		inLog[10], inLog[11] = nil, 3
		T.Fire("QUEST_REMOVED", 10)
		for _, q in ipairs({ "what quest does an unsent letter start", "what quest starts from an unsent letter", "quest started by an unsent letter" }) do
			check(Names(UI:SearchText(q)) == "The Unsent Letter", "[giver] " .. q .. ": " .. Names(UI:SearchText(q)))
		end
		for _, q in ipairs({ "stormwind guard quests", "tailoring quests", "quests from items", "elite quests", "my quests", "quests from stormwind" }) do
			check(P.Canonical(q) == nil, "[giver] " .. q .. ": no giver named: " .. tostring(P.Canonical(q)))
		end

		-- what a container holds (1.15.9): an item's (a clam), an object's (every chest of that name), the better first
		local qual = C_Item.GetItemQualityByID
		C_Item.GetItemQualityByID = function(id) return id == 5498 and 2 or 1 end
		ns.Filters.loading = nil
		P.ClearSteps()
		local early = Names(UI:SearchText("small barnacled clam > contents"))
		check(P.loading == true, "[contents] as a link, asked too early: not kept: " .. early)
		check(P.Canonical("what is in small barnacled clam") == nil and ns.Filters.loading == true, "[contents] Questie's items still being read: searched again once they are")
		FlushAll()
		check(Names(UI:SearchText("small barnacled clam > contents")) == "Small Lustrous Pearl | Clam Meat", "[contents] and right once they're in: " .. Names(UI:SearchText("small barnacled clam > contents")))
		for _, easy in ipairs({ false, true }) do
			ns.db.easyMode = easy; UI:EasyChanged()
			for _, q in ipairs({ "what is in small barnacled clam", "what's in a small barnacled clam", "what does small barnacled clam contain", "small barnacled clam contents" }) do
				P.ClearSteps()
				check(Names(UI:SearchText(q)) == "Small Lustrous Pearl | Clam Meat", "[contents] " .. q .. ": " .. Names(UI:SearchText(q)))
			end
			check(Names(UI:SearchText("what is in battered chest")) == "Iron Key", "[contents] a chest: " .. Names(UI:SearchText("what is in battered chest")))
			check(Names(UI:SearchText("what does battered chest drop")) == "Iron Key", "[contents] what it drops: the same")
		end
		ns.db.easyMode = false; UI:EasyChanged()
		check(UI:SearchText("small barnacled clam > contents")[1].itemID == 5498, "[contents] as a link")
		for _, q in ipairs({ "what is in my bank", "what is in empty crate", "what is in iron key", "whats in stormwind", "raid loot" }) do
			check(P.Canonical(q) == nil, "[contents] " .. q .. ": no container named: " .. tostring(P.Canonical(q)))
		end
		C_Item.GetItemQualityByID = qual

		-- "quest items i no longer need" judges by all of them: an item whose own list has only the quest done, needed by another
		QR.ForgetFaction()
		done[12], done[13] = true, nil
		local v = QI.Judge(9005, { kind = "items", itemID = 9005 })
		check(v and #v.quests == 2 and not v.needed, "[judge] both its quests counted: one done, one not yours: " .. tostring(v and #v.quests))
		done[12] = nil
		T.Fire("QUEST_TURNED_IN", 999)
		v = QI.Judge(9005, { kind = "items", itemID = 9005 })
		check(v and v.needed, "[judge] one still to do: needed")
		-- still being read: not judged on part of them, asked again
		QI.ForgetAsking(); QI.Forget()
		ns.Filters.loading = nil
		local sliced, later = I.RunSliced, nil
		I.RunSliced = function(...) local a = { ... } later = function() sliced(unpack(a, 1, 4)) end end
		check(QI.Judge(9005, { kind = "items", itemID = 9005 }) == nil and ns.Filters.loading == true, "[judge] being read: not judged yet, asked again")
		I.RunSliced = sliced
		later(); FlushAll()
		check(QI.Judge(9005, { kind = "items", itemID = 9005 }) ~= nil, "[judge] read: judged")
		-- the quests not begun yet (the NPCs come first): the same, not an answer from the item's own list alone
		local list = I.qdb.list
		I.qdb.list, I.qdb.busy = nil, false
		QI.Forget(); ns.Filters.loading = nil
		check(QI.Judge(9005, { kind = "items", itemID = 9005 }) == nil and ns.Filters.loading == true, "[judge] the quests not read yet: not judged")
		I.qdb.list = list
		ns.Filters.loading = nil
	end)
	check(ok, "[quests] ran: " .. tostring(err))
	ns.db.easyMode = save.easy; UI:EasyChanged()
	UI:Hide(); FlushAll()
	Fresh()
	_G.Questie, _G.QuestieLoader, _G.LibQuestieDB, _G.AtlasLoot = save.Q, save.L, save.Lib, save.al
	_G.UnitRace, _G.UnitClass, _G.UnitLevel = save.race, save.class, save.level
	Q.IsQuestFlaggedCompleted, Q.GetLogIndexForQuestID = save.done, save.log
	C_Item.GetItemNameByID, C_Item.GetItemInfoInstant = save.item, save.inst
	ns.Filters.loading = nil
	RestoreLists()
end
