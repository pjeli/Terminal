-- QuestieDB without Questie: @questie, @npc and the Questie filters read the QuestieDB addon's
-- LibQuestieDB directly (a Blizzard-like UI with Questie's data). With Questie installed, they wait for it.
local T = ...
local RestoreLists = T.KeepLists() -- (Questie set up here registers lists: taken away at the end; 1.7.4)
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local F = ns.Filters
local I, QD = ns.Integrations, ns.QuestieData

local function drop(id)
	ns.providers[id] = nil
	for i = #ns.providerOrder, 1, -1 do if ns.providerOrder[i] == id then table.remove(ns.providerOrder, i) end end
	ns:AliasesChanged()
end
local function Entity(rows)
	local ids = {}
	for id in pairs(rows) do ids[#ids + 1] = id end
	table.sort(ids)
	return {
		Get = function(id, field) return rows[id] and rows[id][field] end,
		GetAllIds = function() return ids end,
		rows = rows, -- (the tests change a row's fields: 1.0.64's quest requirements)
	}
end
local function Fresh()
	I.npc.on, I.npc.list, I.npc.names, I.npc.busy = false, nil, nil, false
	I.qdb.list, I.qdb.names, I.qdb.busy = nil, nil, false
	drop("npc"); drop("questie")
	QD.ResetForTests()
	F.ClearCache()
end

io.write("[QuestieDB without Questie]\n")
do
	local save = { Q = _G.Questie, L = _G.QuestieLoader, Lib = _G.LibQuestieDB, map = _G.C_Map }
	_G.Questie, _G.QuestieLoader = nil, nil
	_G.LibQuestieDB = {
		Quest = Entity({
			[176] = { name = "Wanted: \"Hogger\"", questLevel = 11, zoneOrSort = 12, startedBy = { { 240 } }, reputationReward = { { 72, 250 }, { 76, -25 } },
				objectivesText = { "Kill Hogger and bring his claw to Marshal Dughan." } },
		}),
		Npc = Entity({
			[448] = { name = "Hogger", minLevel = 11, maxLevel = 11, spawns = { [12] = { { 27.5, 85.3 } } }, npcFlags = 0 },
			[240] = { name = "Marshal Dughan", minLevel = 25, maxLevel = 25, spawns = { [12] = { { 42.1, 65.9 } } }, npcFlags = 2 },
			[639] = { name = "Edwin VanCleef", rank = 1, spawns = { [1581] = { { 50, 50 } } } }, -- (rank: 1.0.62's is:elite)
			[522] = { name = "Mor'Ladim", minLevel = 35, maxLevel = 35, spawns = { [12] = { { 30.1, 33.9 } } }, npcFlags = 0 }, -- (an apostrophe)
		}),
		Item = Entity({ [2320] = { name = "Coarse Thread", vendors = { 240 } } }),
		flavor = { name = "Forever", rules = "Classic" },
		Enum = { byExpansion = { Classic = { npcFlags = { QUEST_GIVER = 2, VENDOR = 4, TRAINER = 16 } } } },
		Support = { Get = function(name)
			if name ~= "ZoneDB" then return nil end
			return { private = {
				areaIdToUiMapId = "return { [12] = 1429, [40] = 1436, [1581] = 0 }",
				areaIdToUiMapIdOverride = "return { [40] = 1436 }",
				-- The Deadmines: its entrance in Westfall (area 40)
				dungeons = { [1581] = { "The Deadmines", nil, 40, { { 40, 42.6, 71.7 } } } },
			} }
		end },
	}
	Fresh()
	check(QD.Ready() and QD.Source() == "QuestieDB", "QuestieDB alone: its data can be read")
	I.Setup(); FlushAll()
	check(ns.providers.npc and ns.providers.questie, "@npc and @questie are there without Questie")
	check(I.npc.list and #I.npc.list == 4 and I.qdb.list and #I.qdb.list == 1, "NPCs and quests indexed from QuestieDB: "
		.. tostring(I.npc.list and #I.npc.list) .. ", " .. tostring(I.qdb.list and #I.qdb.list))
	do
		local q = I.qdb.list and I.qdb.list[1]
		local raw = 0
		if q then for _ in pairs(q) do raw = raw + 1 end end
		check(q and rawget(q, "qid") == nil and q.qid == q.key and raw <= 7, "a quest row: 7 raw fields at most, qid read from its key: " .. raw)
		if q then
			UI:Search("@questie " .. q.name)
			raw = 0
			for _ in pairs(q) do raw = raw + 1 end
			check(rawget(q, "_nameHit") == nil and raw <= 8, "searched: no _nameHit written on it, 8 fields at most: " .. raw)
		end
	end
	local r = UI:Search("@npc hogger")
	check(r[1] and r[1].name == "Hogger", "@npc hogger finds him: " .. tostring(r[1] and r[1].name))
	-- (1.0.47, the reach audit) who gives a quest: its giver, not the /who list; "who" alone is still /who's
	do
		ns:GetEntries(ns.providers.questie)
		local QP = ns.QuestPeople
		local q = QP.Question("who gives wanted hogger")
		local rows = q and QP.Answer(q)
		check(q and q.id == 176 and not q.finish and rows and rows[1] and rows[1].name == "Marshal Dughan",
			"who gives wanted hogger: Marshal Dughan: " .. tostring(rows and rows[1] and rows[1].name))
		local t = QP.Question("where do i turn in wanted hogger")
		check(t and t.finish and QP.Question("who") == nil and QP.Question("who 20-30") == nil and QP.Question("who gives nothing like this") == nil,
			"where do i turn in: its turn-in; who alone, who 20-30, an unknown quest: not this")
	end
	-- (1.0.50, the reach audit) what an NPC sells and drops: "marshal dughan > sells", "hogger > drops"; the plain words
	-- only when they name an NPC or a boss
	do
		local P = ns.Pipes
		local nameWas, lootWas = C_Item.GetItemNameByID, ns.providers.loot
		C_Item.GetItemNameByID = function(id) if id == 2320 then return "Coarse Thread" end if id == 9001 then return "Hogger's Claw" end return nameWas and nameWas(id) end
		ns.providers.loot = { id = "loot", label = "Loot", aliases = {}, _dirty = true, collect = function() return {
			{ key = "al:9001", itemID = 9001, name = "Hogger's Claw", detail = "Hogger  Elwynn Forest" },
			{ key = "al:9002", itemID = 9002, name = "Gnoll Paw", detail = "Edwin VanCleef  The Deadmines" },
			{ key = "al:9003", itemID = 9003, name = "Scale of Onyxia", detail = "Onyxia  Onyxia's Lair" },
			{ key = "al:9004", itemID = 9004, name = "Gnoll Lord's Mane", detail = "Gnoll Lord  Jasperlode Mine" } } end }
		I.ForgetNpcItems()
		check(I.BuildNpcItems() and #I.NpcItems(240, "sold") == 1, "what NPCs sell: Questie's items read the other way: " .. #(I.NpcItems(240, "sold") or {}))
		check(P.Canonical("what does marshal dughan sell") == "marshal dughan > sells" and P.Canonical("what does hogger drop") == "hogger > drops"
			and P.Canonical("hogger loot") == "hogger > drops" and P.Canonical("deadmines loot") == nil and P.Canonical("raid loot") == nil,
			"the plain words: an NPC's or a boss's only: " .. tostring(P.Canonical("hogger loot")) .. " / " .. tostring(P.Canonical("deadmines loot")))
		local easyWas = ns.db.easyMode
		ns.db.easyMode = false
		UI.lastScan = nil
		local sold = UI:Search("marshal dughan > sells")
		local drops = UI:Search("hogger > drops")
		check(sold[1] and sold[1].name == "Coarse Thread", "marshal dughan > sells: Coarse Thread: " .. tostring(sold[1] and sold[1].name))
		check(drops[1] and drops[1].name == "Hogger's Claw", "hogger > drops: his AtlasLoot loot: " .. tostring(drops[1] and drops[1].name))
		local IB = ns.InstanceBosses
		local bq = IB.Question("deadmines bosses")
		local brows = bq and IB.Answer(bq)
		check(brows and brows[1] and brows[1].name == "Edwin VanCleef" and IB.Question("bosses") == nil, "deadmines bosses: Edwin VanCleef: " .. tostring(brows and brows[1] and brows[1].name))
		-- (review) a name with an apostrophe: the question's words lost it ("onyxias lair"), the instance's name keeps it
		local oq = IB.Question("onyxia's lair bosses")
		check(oq and oq.bosses[1] and oq.bosses[1].boss == "Onyxia", "onyxia's lair bosses: Onyxia: " .. tostring(oq and oq.bosses[1] and oq.bosses[1].boss))
		-- (review) a keystroke of "dungeon loot" doesn't read every @loot row for the bosses' names in one frame (~200 ms
		-- for 30k): that index is read ahead in slices; an AtlasLoot boss Questie doesn't know is found once it's in
		do
			local was = { run = I.RunSliced, split = I.LootSplit }
			local queued, splits = nil, 0
			I.RunSliced = function(what, n, each, done) queued = { n = n, each = each, done = done } end
			I.LootSplit = function(...) splits = splits + 1 return was.split(...) end
			ns.providers.loot._dirty = true
			ns:GetEntries(ns.providers.loot) -- (a loot list made again: its bosses not read yet)
			ns.Filters.loading = nil
			local dungeon, early = P.Canonical("dungeon loot"), P.Canonical("gnoll lord loot")
			local readNow, loading = splits, ns.Filters.loading
			if queued then for i = 1, queued.n do queued.each(i) end queued.done() end
			I.RunSliced, I.LootSplit = was.run, was.split
			ns.Filters.loading = nil
			check(dungeon == nil and early == nil and readNow == 0 and queued and loading,
				"dungeon loot: no loot row read on the keystroke, read ahead, the search asked again: " .. readNow)
			check(P.Canonical("gnoll lord loot") == "gnoll lord > drops" and P.Canonical("dungeon loot") == nil,
				"gnoll lord loot (AtlasLoot's alone): once read, his drops")
		end
		-- (review) what a vendor sells while Questie's NPC items are still being read: the search says it's loading (asked
		-- again once they're in), the empty step isn't kept (`x and f()` kept one value: "busy" was never seen)
		do
			local niWas = I.NpcItems
			I.NpcItems = function() return nil, true end
			UI.lastScan = nil
			local early = UI:Search("marshal dughan > sells")
			local loading = ns.Filters.loading
			I.NpcItems = niWas
			UI.lastScan, UI.dataRetry = nil, nil
			local later = UI:Search("marshal dughan > sells")
			UI.dataRetry = nil
			check(loading and not (early[1] and early[1].name == "Coarse Thread") and later[1] and later[1].name == "Coarse Thread",
				"sells while Questie's NPC items load: loading said, the answer once they're in: " .. tostring(later[1] and later[1].name))
		end
		-- (1.0.63) quests by the reputation they give: repreward:, "quests for stormwind rep", the tooltip's line
		local repWas = ns.providers.reputation
		ns.providers.reputation = { id = "reputation", label = "Reputation", aliases = {}, _dirty = true,
			collect = function() return { { name = "Stormwind", factionID = 72, reaction = 5, key = 72 } } end }
		local QRr = ns.QuestRewards
		QRr.ForgetRep()
		check(QRr.RepRewards(176) and #QRr.RepRewards(176) == 1 and QRr.RepRewards(176)[1][2] == 250, "a quest's reputation: gains only")
		local rq = ns.RepQuests.Question("quests for stormwind rep")
		local rrows = rq and ns.RepQuests.Answer(rq)
		check(rq and rrows and rrows[1] and rrows[1].qid == 176 and tostring(rrows[1].detail):find("+250", 1, true)
			and ns.RepQuests.ToAdvanced(rq) == "@questie repreward:stormwind is:foryou -is:done ", "quests for stormwind rep: Wanted: Hogger, +250: " .. tostring(rrows and rrows[1] and rrows[1].detail))
		local easyQ = ns.db.easyMode
		ns.db.easyMode = false
		UI.lastScan = nil
		local fr = UI:Search("@questie repreward:stormwind")
		ns.db.easyMode = easyQ
		check(fr[1] and fr[1].qid == 176, "@questie repreward:stormwind: the quest: " .. tostring(fr[1] and fr[1].name))
		local hx = ns.RepQuests.Question("how do i get exalted with stormwind")
		local hrows2 = hx and ns.RepQuests.Answer(hx)
		check(hx and hx.standing == 8 and hrows2 and hrows2[1] and hrows2[1].factionID == 72, "how do i get exalted with stormwind: your standing first")
		-- (1.16.9) "stormwind reputation": your standing's own row; a faction you haven't met: the quests that begin it
		check(ns.RepQuests.Question("stormwind reputation") == nil, "a faction you've met: its row, no question")
		ns.providers.reputation = { id = "reputation", label = "Reputation", aliases = {}, _dirty = true, collect = function() return {} end }
		QRr.ForgetQuestFactions()
		local facWas = _G.C_Reputation
		_G.C_Reputation = setmetatable({ GetFactionDataByID = function(id) return id == 72 and { name = "Stormwind", reaction = 4 } or nil end }, { __index = facWas })
		local bare = ns.RepQuests.Question("stormwind reputation")
		check(ns.RepQuests.Question("rep with stormwind") ~= nil and ns.RepQuests.Question("my stormwind reputation") ~= nil, "...said otherwise too")
		local brows = bare and ns.RepQuests.Answer(bare)
		check(brows and brows[1] and brows[1].qid == 176 and ns.RepQuests.Question("my reputation") == nil, "one you haven't: the quests that give it")
		_G.C_Reputation = facWas
		QRr.ForgetQuestFactions()
		ns.providers.reputation = { id = "reputation", label = "Reputation", aliases = {}, _dirty = true,
			collect = function() return { { name = "Stormwind", factionID = 72, reaction = 5, key = 72 } } end }
		-- (1.0.64) what a quest needs: requiredSkill, requiredMinRep, questFlags' daily; skill:, is:daily, the tooltip,
		-- "tailoring quests", "daily quests", "quests that need honored with stormwind"; "quests here" leaves it out
		local q176 = _G.LibQuestieDB.Quest.rows[176]
		q176.requiredSkill, q176.requiredMinRep, q176.questFlags = { 197, 50 }, { 72, 9000 }, 4096
		QRr.ForgetRequires()
		local profWas, repApiWas = ns.Professions.PlayerProfessions, _G.C_Reputation
		ns.Professions.PlayerProfessions = function() return { { name = "Tailoring", rank = 75, maxRank = 150, skillLine = 197 } } end
		local stand = 3500
		_G.C_Reputation = { GetFactionDataByID = function(fid) if fid == 72 then return { name = "Stormwind", currentStanding = stand } end end }
		local need = QRr.Requires(176)
		check(need and need.skill[1] == 197 and need.skill[2] == 50 and need.rep[2] == 9000 and need.daily and not need.repeatable,
			"what a quest needs, Questie's: Tailoring 50, 9000 with Stormwind, daily")
		check(QRr.Requires(60) == nil and not QRr.MeetsRequires(176), "...you're Friendly: you can't take it yet")
		local said, met = QRr.RequiresSaid(176)
		check(said[1] and said[1]:find("Tailoring 50", 1, true) and said[1]:find("75", 1, true) and met[1] == true
			and said[2]:find("Honored", 1, true) and said[2]:find("Stormwind", 1, true) and met[2] == false and said[3] == "Daily",
			"what it needs, said, with what you have: " .. table.concat(said, " / "))
		local qrow = I.qdb.list[1]
		local Tipped = {}
		qrow.tooltip(qrow, { SetText = function() end, AddLine = function(_, s, r, g) Tipped[#Tipped + 1] = tostring(s) .. (r == 1 and g == 0.1 and "!" or "") end,
			AddDoubleLine = function() end })
		local tipText = table.concat(Tipped, " / ")
		check(tipText:find("Tailoring 50", 1, true) and tipText:find("Stormwind (Friendly)!", 1, true) and tipText:find("Daily", 1, true),
			"its tooltip: what it needs, red what you haven't: " .. tipText)
		local fitWas = ns.Zones.QuestFitter(11)(qrow)
		stand = 9500
		check(not fitWas and ns.Zones.QuestFitter(11)(qrow), "quests for your level: not one you can't take yet (Honored: it is)")
		stand = 3500
		local QN = ns.QuestNeeds
		local tq, dq, rq2 = QN.Question("tailoring quests"), QN.Question("daily quests"), QN.Question("quests that need honored with stormwind")
		-- (1.0.79: a profession's quests and the dailies are searches, each saying what it needs: sort:cantake's detail)
		local function Real(rows) local out = {} for _, e in ipairs(rows) do if ns.Bar.Real(e) then out[#out + 1] = e end end return out end
		local trows, drows, rrows3 = Real(ns.Questions.Answer("tailoring quests")), Real(ns.Questions.Answer("daily quests")), rq2 and QN.Answer(rq2)
		local said = trows[1] and ns.FIELD_DETAIL.cantake(trows[1])
		check(tq and tq.prof[2] == 197 and trows[1] and trows[1].qid == 176 and tostring(said):find("Tailoring 50", 1, true)
			and ns.QuestionToAdvanced("tailoring quests") == "@questie skill:tailoring is:foryou -is:done sort:cantake ",
			"tailoring quests: the quests needing it, your skill against theirs: " .. tostring(said) .. " / " .. tostring(ns.QuestionToAdvanced("tailoring quests")))
		check(dq and drows[1] and drows[1].qid == 176 and ns.QuestionToAdvanced("daily quests") == "@questie is:daily is:foryou sort:cantake ",
			"daily quests: @questie is:daily: " .. tostring(ns.QuestionToAdvanced("daily quests")))
		check(rq2 and rrows3[1] and rrows3[1].qid == 176, "quests that need honored with stormwind: the quest")
		check(QN.Question("hogger quests") == nil and QN.Question("quests") == nil and QN.Question("my quests") == nil
			and QN.Question("first aid quests").prof[2] == 129 and QN.Question("dailies").what == "daily", "not a question: hogger quests, my quests")
		local easyN = ns.db.easyMode
		ns.db.easyMode = false
		UI.lastScan = nil
		local sk = UI:Search("@questie skill:tailoring")
		UI.lastScan = nil
		local sm = UI:Search("@questie skill:mining")
		UI.lastScan = nil
		local sd = UI:Search("@questie is:daily")
		ns.db.easyMode = easyN
		check(sk[1] and sk[1].qid == 176 and not (sm[1] and sm[1].qid == 176) and sd[1] and sd[1].qid == 176,
			"@questie skill:tailoring, is:daily: the quest; skill:mining: not it")
		check(ns.Easy.SayFilter("skill:tailoring") == "that need tailoring", "explain: skill:tailoring: " .. tostring(ns.Easy.SayFilter("skill:tailoring")))
		-- (review, 1.0.69) nothing kept while Questie isn't ready; a need off a standing's start says the points; a
		-- faction you haven't met, by the quests' own ids; words that start no faction name's word; the cut and its note
		do
			local readyWas = QD.Ready
			QD.Ready = function() return false end
			QRr.ForgetRequires(); QRr.ForgetRep()
			local early, earlyRep = QRr.Requires(176), QRr.RepRewards(176)
			QD.Ready = readyWas
			check(early == nil and earlyRep == nil and QRr.Requires(176) and QRr.RepRewards(176), "Questie not ready: nothing kept; ready: read")
			q176.requiredMinRep = { 529, 5500 }
			QRr.ForgetRequires()
			local apiWas = _G.C_Reputation
			_G.C_Reputation = { GetFactionDataByID = function(fid)
				if fid == 529 then return { name = "Argent Dawn", currentStanding = 4000 } end
				if fid == 72 then return { name = "Stormwind", currentStanding = stand } end
			end }
			local said2, met2 = QRr.RequiresSaid(176)
			QRr.ForgetQuestFactions()
			local ad = QRr.FactionsNamed({ "argent" })
			check(said2[2] and said2[2]:find("4000/5500", 1, true) and met2[2] == false and ad and ad[529]
				and QRr.FactionsNamed({ "s" }) == nil and QRr.FactionsNamed({ "wind" }) == nil and QRr.FactionsNamed({ "storm" }),
				"5500 with Argent Dawn: the points said; a faction not met named by its quests: " .. tostring(said2[2]))
			-- (1.14.11) what the quests give and need read ahead, a few a frame: the first question reads none of them
			do
				local I2, slicedWas, quests = ns.Integrations, ns.Integrations.RunSliced, ns.providers.questie._entries
				local each, done, n
				I2.RunSliced = function(_, k, e, d) n, each, done = k, e, d end
				QRr.ForgetRequires(); QRr.ForgetRep(); QRr.ForgetQuestFactions()
				local hooked = 0
				for _, fn in ipairs(ns.afterWarm.questie) do if fn == QRr.WarmFactions or fn == ns.QuestPeople.WarmNames then hooked = hooked + 1 end end
				QRr.WarmFactions(quests)
				check(hooked == 2 and n == #quests and each, "the quests' factions read ahead, once the warm-up has the quests")
				for i = 1, n do each(i) end
				done()
				local db2, reads = QD.DB(), 0
				local one = db2.QueryQuestSingle
				db2.QueryQuestSingle = function(...) reads = reads + 1 return one(...) end
				local again = QRr.FactionsNamed({ "argent" })
				db2.QueryQuestSingle = one
				check(again and again[529] and reads == 0, "asked after it: no quest read again: " .. reads)
				-- the quests' names too: the same answer read ahead or not
				local QP2 = ns.QuestPeople
				local plain = QP2.Named("wanted hogger")
				local copy = {}
				for i, e in ipairs(quests) do copy[i] = e end
				copy[#copy + 1] = { name = quests[1].name, qid = 990001 }
				each = nil
				QP2.WarmNames(copy)
				for i = 1, n do each(i) end
				local named = 0
				copy[#copy] = setmetatable({ qid = 990001 }, { __index = function(_, k) if k == "name" then named = named + 1 return quests[1].name end end })
				each(#copy); done()
				local at = named
				ns.providers.questie._entries = copy
				local ahead, twin = QP2.Named("wanted hogger"), QP2.Named(ns.Lower(quests[1].name):gsub("%p", " "):gsub("%s+", " "))
				ns.providers.questie._entries = quests
				check(plain and ahead and ahead.id == plain.id and ahead.name == plain.name and named == at, "the names read ahead: the same quest, none read again")
				check(twin and twin.ids[#twin.ids] == 990001 and twin.id == quests[1].qid, "every quest of a name: " .. tostring(twin and #twin.ids))
				I2.RunSliced = slicedWas
				QP2.WarmNames(quests); T.FlushAll()
			end
			_G.C_Reputation = apiWas
			local maxWas = QN.MAX
			QN.MAX = 0
			local cut = QN.Answer(QN.Question("quests that need friendly with argent dawn")) -- (the one it answers itself: a standing needed; 1.0.79)
			QN.MAX = maxWas
			check(cut[1] and tostring(cut[1].name):find("1", 1, true) and QN.Question("quests needing tailoring") and QN.Question("quests that need tailoring").prof[2] == 197
				and ns.Filters._.KEYS.skill("first_a") ~= nil, "the cut says how many more; quests needing tailoring; skill:first_a: " .. tostring(cut[1] and cut[1].name))
		end
		q176.requiredSkill, q176.requiredMinRep, q176.questFlags = nil, nil, nil
		ns.Professions.PlayerProfessions, _G.C_Reputation = profWas, repApiWas
		QRr.ForgetRequires()
		ns.providers.reputation = repWas
		QRr.ForgetRep()
		-- (1.0.62) an NPC's rank: is:elite, its detail; "elite npcs", "rare mobs near me" in Simple mode
		local IS = ns.Filters._.IS
		local van = ns.Integrations.NpcRow(639)
		check(van and IS.elite(van) and not IS.rare(van) and not IS.elite(ns.Integrations.NpcRow(448)) and tostring(van.detail):find("Elite", 1, true),
			"Edwin VanCleef: elite, said in his detail: " .. tostring(van and van.detail))
		local easyR = ns.db.easyMode
		ns.db.easyMode = true
		local elite = ns.Easy.ToAdvanced("elite npcs")
		local rareNear = ns.Easy.ToAdvanced("rare mobs near me")
		local swords = ns.Easy.ToAdvanced("rare swords")
		ns.db.easyMode = easyR
		check(elite:find("@npc", 1, true) and elite:find("is:elite", 1, true) and rareNear:find("is:rare", 1, true) and not rareNear:find("mobs", 1, true)
			and swords:find("q:rare", 1, true), "elite npcs, rare mobs near me: the rank; rare swords: the quality: " .. elite .. " / " .. rareNear .. " / " .. swords)
		-- (review, 1.0.67) asked on a keystroke, the level and "names an NPC" questions build no NPC or map list
		do
			local built, Get = {}, ns.GetEntries
			ns.GetEntries = function(self, p, ...) built[p and p.id or "?"] = (built[p and p.id or "?"] or 0) + 1 return Get(self, p, ...) end
			local lv1 = ns.LevelOf.Question("what level is hogger")
			ns.LevelOf.Question("gear for my level")
			ns.Pipes.NpcNamed("marshal dughan")
			ns.GetEntries = Get
			check(lv1 and lv1.said and not built.npc and not built.maps and ns.Pipes.NpcNamed("marshal dughan") and not ns.Pipes.NpcNamed("marshal dug"),
				"what level is hogger, names an NPC: from the names text, no list built: " .. tostring(built.npc))
		end
		-- (review) a name with an apostrophe: Questie's keeps it, the question's words lost it
		local mq = ns.LevelOf.Question("what level is mor'ladim")
		check(mq and mq.said and mq.said:find("35", 1, true), "what level is mor'ladim: 35: " .. tostring(mq and mq.said))
		local OI = ns.ObjectIds
		local mrows = OI.Answer(OI.Question("npcid mor'ladim"))
		check(mrows[1] and mrows[1].objID == 522, "npcid mor'ladim: his id: " .. tostring(mrows[1] and mrows[1].objID))
		-- (1.0.55) what level an NPC is: Questie's
		local lq = ns.LevelOf.Question("what level is hogger")
		local lrows = lq and ns.LevelOf.Answer(lq)
		check(lq and lq.said and lq.said:find("11", 1, true) and lrows[1].name == "Hogger", "what level is hogger: 11: " .. tostring(lq and lq.said))
		-- (1.0.53) "where do i find" an NPC: where he is, not sources
		check(P.Canonical("where do i find hogger") == nil and P.Canonical("where do i find linen cloth") == "linen cloth > sources",
			"where do i find hogger: not sources; a thing's: " .. tostring(P.Canonical("where do i find hogger")))
		-- (1.0.52) a quest's rewards and chain in words; the quests an item starts
		check(P.Canonical("what does wanted hogger give") == "wanted hogger > rewards"
			and P.Canonical("rewards for wanted hogger") == "wanted hogger > rewards" and P.Canonical("wanted hogger chain") == "wanted hogger > chain"
			and P.Canonical("next quest after wanted hogger") == "wanted hogger > unlocks" and P.Canonical("what does wanted give") == "wanted > rewards",
			"a quest's rewards and chain in words: " .. tostring(P.Canonical("what does wanted hogger give")))
		-- (review, 1.0.65) ...only a quest's name: "heavy chain" is an item's, "what does stamina give" no quest's
		check(P.Canonical("heavy chain") == nil and P.Canonical("what does stamina give") == nil and P.Canonical("rewards from dungeons") == nil
			and P.Canonical("what do i get for exalted") == nil and P.Canonical("what does wan give") == nil,
			"chain, rewards: not words that name no quest: " .. tostring(P.Canonical("heavy chain")))
		-- (review, 1.0.65) "where do i find" an NPC's role, an object: the nearest, not sources
		for _, line in ipairs({ "where do i find the flight master", "where to find an innkeeper", "where do i find the auction house",
			"where can i find a mailbox", "where to find a mage trainer", "where can i find a skinner" }) do
			check(P.Canonical(line) == nil, line .. ": not sources: " .. tostring(P.Canonical(line)))
		end
		check(P.Canonical("where do i find linen cloth") == "linen cloth > sources", "...a thing's still are")
		local rew = UI:Search("wanted hogger > rewards")
		check(type(rew) == "table", "wanted hogger > rewards: searched (Questie's rewards read)")
		check(ns.ItemQuests.Question("quests that start from an item") and not ns.ItemQuests.Question("quests"), "quests that start from an item: the question")
		-- (let go after a while unused, by the idle sweep: read again when next asked)
		ns:DropIdle(GetTime() + I.NPC_ITEMS_IDLE + 1)
		local _, again = I.NpcItems(240, "sold")
		check(again == true, "unused a while: let go, read again when asked")
		C_Item.GetItemNameByID, ns.providers.loot = nameWas, lootWas
		ns.db.easyMode = easyWas
		I.ForgetNpcItems()
	end
	-- (1.0.37) what another part adds to an NPC (a hunter's beasts to tame, OneForAll's): its words, detail and tooltip
	do
		local hog = r[1]
		local was = rawget(hog, "_ltext")
		local tip = function() end
		I.NpcExtraText = function(id) return id == 448 and "tameable wolf teaches bite 2;" or nil end
		I.NpcExtraDetail = function(id) return id == 448 and "Wolf  ·  level 11" or nil end
		I.NpcExtraTooltip = function(id) return id == 448 and tip or nil end
		I.NpcExtrasChanged()
		local t = UI:Search('@npc "teaches bite 2;"')
		check(t[1] and t[1].name == "Hogger" and #t == 1 and hog.detail:find("Wolf", 1, true) and hog.tooltip == tip,
			"an NPC's added words, detail and tooltip: " .. tostring(t[1] and t[1].name) .. " / " .. tostring(hog.detail))
		I.NpcExtraText, I.NpcExtraDetail, I.NpcExtraTooltip = nil, nil, nil
		hog._ltext = was
		check(hog.tooltip == nil and not hog.detail:find("Wolf", 1, true), "...none added: as before")
	end
	-- (1.0.37) what another part adds to an NPC (a hunter's beasts to tame, OneForAll's): its words, detail and tooltip
	do
		local hog = r[1]
		local was = rawget(hog, "_ltext")
		local tip = function() end
		I.NpcExtraText = function(id) return id == 448 and "tameable wolf teaches bite 2;" or nil end
		I.NpcExtraDetail = function(id) return id == 448 and "Wolf  ·  level 11" or nil end
		I.NpcExtraTooltip = function(id) return id == 448 and tip or nil end
		I.NpcExtrasChanged()
		local t = UI:Search('@npc "teaches bite 2;"')
		check(t[1] and t[1].name == "Hogger" and #t == 1 and hog.detail:find("Wolf", 1, true) and hog.tooltip == tip,
			"an NPC's added words, detail and tooltip: " .. tostring(t[1] and t[1].name) .. " / " .. tostring(hog.detail))
		I.NpcExtraText, I.NpcExtraDetail, I.NpcExtraTooltip = nil, nil, nil
		hog._ltext = was
		check(hog.tooltip == nil and not hog.detail:find("Wolf", 1, true), "...none added: as before")
	end
	r = UI:Search("@questie bring his claw")
	check(r[1] and r[1].qid == 176, "@questie searches the objectives text: " .. tostring(r[1] and r[1].name))
	do -- its tooltip (0.45.10): level, zone, objectives, who starts it, and its rewards (QuestieDB's experience)
		local q = r[1]
		local was = { get = _G.LibQuestieDB.Support.Get, ul = _G.UnitLevel, money = _G.GetQuestLogRewardMoney,
			xp = _G.GetQuestLogRewardXP, Q = _G.Questie, L = _G.QuestieLoader, quests = ns.providers.quests }
		_G.LibQuestieDB.Support.Get = function(name)
			if name == "QuestXP" then return { db = { [176] = { 11, 1100 } } } end
			return was.get(name)
		end
		_G.UnitLevel = function() return 19 end
		_G.GetQuestLogRewardXP = function() return 0, 0 end
		_G.GetQuestLogRewardMoney = function(id) return id == 176 and 1500 or 0 end
		local function Tip(e)
			local lines = {}
			local tip = { SetText = function(_, s) lines[#lines + 1] = s end, AddLine = function(_, s) lines[#lines + 1] = s end,
				AddDoubleLine = function(_, a, b) lines[#lines + 1] = a .. "=" .. b end }
			e.tooltip(e, tip)
			return table.concat(lines, "\n")
		end
		local d = q and q.tooltip and Tip(q) or ""
		check(d:find("Level 11", 1, true) and d:find("Kill Hogger and bring his claw", 1, true) and d:find("Started by Marshal Dughan", 1, true),
			"a Questie quest's tooltip: level, objectives, who starts it: " .. d)
		check(d:find("440 experience=Questie's figure", 1, true) and d:find("15", 1, true),
			"its experience at your level (QuestieDB's, marked) and money (the game's): " .. d)
		-- with Questie: its own figure (it counts its bonuses)
		_G.Questie = { API = { isReady = true } }
		_G.QuestieLoader = { ImportModule = function(_, n)
			if n == "QuestXP" then return { db = { [176] = { 11, 1100 } }, GetQuestLogRewardXP = function(_, id) return id == 176 and 484 or 0 end } end
		end }
		d = Tip(q)
		check(d:find("484 experience=Questie's figure", 1, true), "with Questie: Questie's own figure: " .. d)
		_G.Questie, _G.QuestieLoader = was.Q, was.L
		-- on it: the quest log's own tooltip (its progress)
		local logRow = { questID = 176, name = "Wanted", tooltip = function(_, t) t:AddLine("from the log") end }
		local idxWas = C_QuestLog.GetLogIndexForQuestID
		C_QuestLog.GetLogIndexForQuestID = function(id) return id == 176 and 1 or nil end
		local entries, dirty = was.quests and was.quests._entries, was.quests and was.quests._dirty
		if was.quests then was.quests._entries, was.quests._dirty = { logRow }, false end
		check(was.quests and Tip(q) == "from the log", "a quest you're on: the log's tooltip")
		if was.quests then was.quests._entries, was.quests._dirty = entries, dirty end
		C_QuestLog.GetLogIndexForQuestID = idxWas
		_G.LibQuestieDB.Support.Get, _G.UnitLevel = was.get, was.ul
		_G.GetQuestLogRewardMoney, _G.GetQuestLogRewardXP = was.money, was.xp
		ns.QuestTip.ForgetAsks()
	end
	-- his place on the map, from QuestieDB's zone tables (no Questie ZoneDB)
	local placed
	_G.C_Map = { CanSetUserWaypointOnMap = function() return true end,
		SetUserWaypoint = function(pt) placed = pt end, GetUserWaypointHyperlink = function() return "pin" end }
	_G.UiMapPoint = { CreateFromCoordinates = function(m, x, y) return { uiMapID = m, position = { x = x, y = y } } end }
	check(I.NpcPinLink({ npcID = 448, name = "Hogger" }) == "pin" and placed and placed.uiMapID == 1429, "Hogger is pinned in Elwynn (area 12 -> map 1429): " .. tostring(placed and placed.uiMapID))
	placed = nil
	I.NpcPinLink({ npcID = 639, name = "Edwin VanCleef" })
	check(placed and placed.uiMapID == 1436, "inside a dungeon: its entrance in Westfall: " .. tostring(placed and placed.uiMapID))
	-- how far an NPC is (for "nearest"): your place and its spawns in world yards (map % * 1000 here; continent 1)
	C_Map.GetBestMapForUnit = function() return 1429 end
	C_Map.GetPlayerMapPosition = function() return { x = 0.30, y = 0.80 } end
	C_Map.GetWorldPosFromMapPos = function(map, p) return (map == 1429 or map == 1436) and 1 or 2, { x = p.x * 1000, y = p.y * 1000 } end
	local here = I.Here()
	check(here and here.cont == 1 and math.abs(here.x - 300) < 0.01, "where you are, in world yards")
	local dh, dd = I.NpcDistance(448, here), I.NpcDistance(240, here)
	check(dh and math.abs(dh - math.sqrt(25 * 25 + 53 * 53)) < 0.01 and dd and dd > dh,
		"Hogger is closer than Marshal Dughan: " .. tostring(dh) .. " / " .. tostring(dd))
	C_Map.GetPlayerMapPosition = function() return nil end
	check(I.Here() == nil, "no position (an instance): nil")
	-- which way: facing north (0), Hogger (south-west of you on the map) is behind and to the left
	C_Map.GetPlayerMapPosition = function() return { x = 0.30, y = 0.80 } end
	_G.GetPlayerFacing = function() return 0 end
	check(I.Facing() == 0, "where you face, when the game says")
	-- the mock's world x grows with the map's x (east here), so check the formula on a made-up spot instead:
	-- world x is north, y is west; a spot due west while facing north is a quarter turn to the left
	local b = I.Bearing({ x = 0, y = 0 }, { x = 0, y = 10 }, 0)
	check(math.abs(b - math.pi / 2) < 1e-6, "due west, facing north: a quarter turn left (counter-clockwise): " .. b)
	b = I.Bearing({ x = 0, y = 0 }, { x = 10, y = 0 }, math.pi / 2)
	check(math.abs(b + math.pi / 2) < 1e-6, "due north, facing west: a quarter turn right: " .. b)
	_G.GetPlayerFacing = function() return nil end
	check(I.Facing() == nil, "no facing (an instance): no arrow")
	_G.GetPlayerFacing = nil
	-- the NPC list built at login and never searched since is freed like any unused list; the names text stays
	do
		local p = ns.providers.npc
		local usedWas, entriesWas = p._usedAt, p._entries
		p._entries, p._usedAt = nil, GetTime()
		local namesWas = I.npc.names
		local calls = 0
		local real = _G.LibQuestieDB.Npc.Get
		_G.LibQuestieDB.Npc.Get = function(id, f) if f == "npcFlags" then calls = calls + 1 end return real(id, f) end
		QD.ResetForTests()
		I.NpcField(3498, "npcFlags")
		ns:DropIdle(GetTime() + 601)
		check(I.npc.list == nil and I.npc.names == namesWas, "unused for 10 minutes: the NPC list is freed, its names text kept")
		local before = calls
		I.NpcField(3498, "npcFlags")
		check(calls == before + 1, "and the NPCs' cached fields go with it")
		_G.LibQuestieDB.Npc.Get = real
		QD.ResetForTests()
		local easyWas = ns.db.easyMode
		ns.db.easyMode = false
		UI:Search("@npc jazzik"); FlushAll()
		check(I.npc.list ~= nil and #I.npc.list > 0, "the next @npc search builds it again")
		ns.db.easyMode = easyWas
		p._usedAt = usedWas
	end
	-- the filters
	check(I.NpcField(448, "minLevel") == 11, "NPC fields for lvl: and the like")
	local flags = I.NpcFlagDefs()
	check(flags and flags.QUEST_GIVER == 2, "NPC role flags from QuestieDB's rules for this game (Classic's)")
	local sells = F.Parse("sells:coarse_thread")
	check(sells and sells({ kind = "npc", key = 240 }) and not sells({ kind = "npc", key = 448 }), "sells: reads QuestieDB's vendors")

	-- Questie installed but still starting up: nothing read yet; at its ready, indexed
	Fresh()
	-- (every callback kept, as Questie's own RegisterOnReady keeps them: the NPCs' index and, 1.4.7, the Library Books')
	local onReady, readyFns = nil, {}
	_G.Questie = { API = { isReady = false, RegisterOnReady = function(fn)
		readyFns[#readyFns + 1] = fn
		onReady = function() for _, f in ipairs(readyFns) do f() end end
	end } }
	_G.QuestieLoader = { ImportModule = function() return nil end }
	check(not QD.Ready(), "with Questie: wait until it's ready (its corrections go into the same data)")
	I.Setup(); FlushAll()
	check(ns.providers.npc and not I.npc.list and onReady, "registered, not indexed yet")
	_G.Questie.API.isReady = true
	onReady(); FlushAll()
	check(I.npc.list and #I.npc.list == 4, "indexed once Questie is ready, from the same data")

	-- Questie's own flag table: its module is looked up until found (Questie may come later), then kept
	do
		QD.ResetForTests()
		local imports, module = 0, nil
		_G.QuestieLoader = { ImportModule = function(_, name) imports = imports + 1 return name == "QuestieDB" and module or nil end }
		local libFlags = QD.DB().npcFlags
		check(libFlags and libFlags.QUEST_GIVER == 2, "no Questie module yet: QuestieDB's own flags")
		QD.DB()
		check(imports == 2, "a missing module is looked up again on the next read: " .. imports)
		module = { npcFlags = { QUEST_GIVER = 99 } }
		check(QD.DB().npcFlags.QUEST_GIVER == 99, "Questie's flags once its module is there")
		imports = 0
		for _ = 1, 50 do QD.DB() end
		check(imports == 0, "found once: never imported again: " .. imports)
		module.npcFlags = { QUEST_GIVER = 98 }
		check(QD.DB().npcFlags.QUEST_GIVER == 98, "its flag table read from the kept module on every read")
		QD.ResetForTests()
		module = nil
		check(QD.DB().npcFlags.QUEST_GIVER == 2, "reset for tests: the module is looked up afresh")
		_G.QuestieLoader = { ImportModule = function() return nil end }
		QD.ResetForTests()
	end

	-- (review) NPCs that can't be indexed (QuestieDB gives no ids): .integrations says so, not "indexing NPCs..." for good
	do
		Fresh()
		local idsWas, failedWas, printWas, countWas = _G.LibQuestieDB.Npc.GetAllIds, I.failed.Questie, ns.Print, I.npc.count
		_G.LibQuestieDB.Npc.GetAllIds = function() error("gone") end
		I.failed.Questie, I.npc.count = nil, nil -- (a session that never indexed them)
		ns.Print = function() end
		I.Setup(); FlushAll()
		local lines = table.concat(ns.commands.integrations.run(""), "\n")
		ns.Print = printWas
		check(not lines:find(ns.L["%s, indexing NPCs..."]:format(""), 1, true) and lines:find(ns.L["@npc is unavailable."], 1, true),
			"NPCs that couldn't be indexed: said so, not still indexing: " .. lines)
		_G.LibQuestieDB.Npc.GetAllIds, I.failed.Questie, I.npc.failed, I.npc.count = idsWas, failedWas, nil, countWas
	end

	-- neither: nothing
	Fresh()
	_G.Questie, _G.QuestieLoader, _G.LibQuestieDB = nil, nil, nil
	I.Setup(); FlushAll()
	check(not ns.providers.npc and not QD.Ready(), "no QuestieDB, no Questie: no @npc")

	Fresh()
	_G.Questie, _G.QuestieLoader, _G.LibQuestieDB, _G.C_Map = save.Q, save.L, save.Lib, save.map
	_G.UiMapPoint = nil
end

io.write("[places by name: vendor ratchet]\n")
do
	local save = { Q = _G.Questie, L = _G.QuestieLoader, Lib = _G.LibQuestieDB, map = _G.C_Map, taxi = _G.C_TaxiMap,
		x = _G.C_MapExplorationInfo, easy = ns.db.easyMode }
	_G.Questie, _G.QuestieLoader = nil, nil
	_G.LibQuestieDB = {
		Quest = Entity({
			[865] = { name = "Raptor Horns", questLevel = 19, zoneOrSort = 17, startedBy = { { 3442 } },
				objectivesText = { "Bring 5 Raptor Horns to Sputtervalve in Ratchet." }, finishedBy = { { 3442 } } },
			[60] = { name = "Kobold Candles", questLevel = 7, zoneOrSort = 12,
				objectivesText = { "Bring 8 Large Candles to William Pestle in Goldshire." }, finishedBy = { { 253 } } },
			[866] = { name = "Trouble in Ratchet", questLevel = 15, zoneOrSort = 17 }, -- (0.68.16: "in ratchet" in a name)
			[867] = { name = "What Is Going On?", questLevel = 54, zoneOrSort = 17 }, -- (0.68.19: a quest named like the calendar's question)
			[61] = { name = "Shipment to Stormwind", questLevel = 7, zoneOrSort = 12,
				objectivesText = { "Take the shipment at the farm to someone at Goldshire... no, an \"at\" with nothing after" } },
		}),
		Npc = Entity({
			[3498] = { name = "Jazzik", npcFlags = 4, zoneID = 17, spawns = { [17] = { { 62.4, 37.6 } } } },     -- vendor, Ratchet
			[8737] = { name = "Linken", zoneID = 17, spawns = { [17] = { { 20.0, 80.0 } } } }, -- (0.68.15: a name close to Linen Cloth)
			[3502] = { name = "Ratchet Bruiser", zoneID = 12, spawns = { [12] = { { 30.0, 30.0 } } } }, -- (0.68.19: a place in a name; not in Ratchet)
			[3496] = { name = "Fuzruckle", subName = "Banker", npcFlags = 0, zoneID = 17, spawns = { [17] = { { 62.6, 37.4 } } } },  -- banker, Ratchet
			[3489] = { name = "Zargh", npcFlags = 4, zoneID = 17, spawns = { [17] = { { 52.6, 29.8 } } } },      -- vendor, Crossroads
			[3442] = { name = "Sputtervalve", npcFlags = 2, zoneID = 17, spawns = { [17] = { { 62.9, 36.3 } } } },
			[295] = { name = "Innkeeper Farley", npcFlags = 4, zoneID = 12, spawns = { [12] = { { 43.8, 65.8 } } } },
			[3357] = { name = "Makaru", subName = "Mining Trainer", npcFlags = 16, friendlyToFaction = "H", zoneID = 1637, spawns = { [1637] = { { 73.1, 26.1 } } } },
			[3555] = { name = "Johan Focht", subName = "Mining Trainer", npcFlags = 16, friendlyToFaction = "A", zoneID = 1537, spawns = { [1537] = { { 50, 50 } } } },
			[253] = { name = "William Pestle", npcFlags = 4, zoneID = 12, spawns = { [12] = { { 43.3, 65.7 } } } },
			[1650] = { name = "Far Elwynn Vendor", npcFlags = 4, zoneID = 12, spawns = { [12] = { { 80.0, 20.0 } } } },
		}),
		Item = Entity({}),
		Object = Entity({
			[32349] = { name = "Mailbox", spawns = { [17] = { { 62.5, 37.0 }, { 52.0, 30.0 } } } }, -- Ratchet's, the Crossroads'
			[142075] = { name = "Mailbox", spawns = { [12] = { { 42.0, 65.0 } } } },               -- Goldshire's (another continent)
			[31] = { name = "Old Lion Statue", spawns = { [17] = { { 62.4, 37.1 } } } },
			-- (0.67.10) forges and anvils: Ratchet's forge, The Great Forge (Ironforge's, named so; another continent here),
			-- two anvils in the Barrens
			[1745] = { name = "Forge", spawns = { [17] = { { 63.0, 37.5 } } } },
			[32424] = { name = "The Great Forge", spawns = { [12] = { { 42.5, 65.5 } } } },
			[1797] = { name = "Anvil", spawns = { [17] = { { 52.5, 30.5 }, { 62.0, 36.5 } } } },
			-- (0.68.1) a cooking fire and moonwells; a moonwell of its own name isn't one. (0.68.10) cooking fires are the
			-- server's list (I.COOKING_FIRE_IDS): 1798 is a campfire you can cook at, 1911 one that's only scenery
			[1915] = { name = "Cooking Fire", spawns = { [17] = { { 61.5, 38.0 } } } },
			[1798] = { name = "Campfire", spawns = { [17] = { { 62.6, 37.2 } } } },
			[1911] = { name = "Campfire", spawns = { [17] = { { 62.5, 37.1 } } } },
			[177272] = { name = "Moonwell", spawns = { [17] = { { 50.0, 31.0 } } } },
			[19549] = { name = "Shadowglen Moonwell", spawns = { [17] = { { 62.6, 37.0 } } } },
		}),
		flavor = { name = "Forever", rules = "Classic" },
		Enum = { byExpansion = { Classic = { npcFlags = { QUEST_GIVER = 2, VENDOR = 4, TRAINER = 16 } } } },
		Support = { Get = function(name)
			if name ~= "ZoneDB" then return nil end
			return { private = {
				-- (QuestieDB lists the parts here too: Goldshire -> Elwynn's map, Ratchet -> the Barrens')
				areaIdToUiMapId = "return { [17] = 1413, [12] = 1429, [87] = 1429, [392] = 1413, [1637] = 1454, [1537] = 1455, [15] = 1445, [425] = 1413, [1519] = 1453 }",
				subZoneToParentZone = "return { [392] = 17, [380] = 17, [87] = 12, [425] = 17, [3421] = 17, [16373] = 17 }", -- (425: an area named Moonwell, Ashenvale's; here the Barrens')
				dungeons = {
					[491] = { "Razorfen Kraul", { 1717 }, 17, { { 17, 42.9, 90.2 } } },
					[2159] = { "Onyxia's Lair", nil, 15, { { 15, 52.6, 76.8 } } },
					[3277] = { "Warsong Gulch", nil, 17, { { 17, 46.5, 8.6 } } },
					[3562] = { "Hellfire Ramparts", nil, 3483, { { 3483, 47.7, 53.6 } } }, -- (no such zone here)
					[16919] = { "The Hall of Thanes", nil, 1537, { { 1537, 27.63, 47.83 } } }, -- (WoW Forever's own)
				},
			} }
		end },
	}
	local areas = { [1637] = "Orgrimmar", [1537] = "Ironforge", [17] = "The Barrens", [392] = "Ratchet", [380] = "The Crossroads", [12] = "Elwynn Forest", [87] = "Goldshire", [425] = "Moonwell", [1519] = "Stormwind City", [3421] = "Blacksmith", [16373] = "Mine" }
	-- world yards: the Barrens is about 10000 yards across (1% = 100 yd); Elwynn elsewhere
	_G.C_Map = {
		GetAreaInfo = function(a) return areas[a] end, OpenWorldMap = function() end,
		GetWorldPosFromMapPos = function(map, p) return map == 1413 and 1 or 2, { x = p.x * 10000, y = p.y * 10000 } end, -- (Elwynn 2)
		GetBestMapForUnit = function() return 1413 end,
		GetPlayerMapPosition = function() return { x = 0.60, y = 0.38 } end,
		GetMapInfo = function(ui) return { name = ui == 1413 and "The Barrens" or "Elwynn Forest" } end,
	}
	_G.C_TaxiMap = { GetTaxiNodesForMap = function(ui)
		if ui == 1413 then return { { name = "Ratchet, The Barrens", position = { x = 0.631, y = 0.372 } } } end
		return {}
	end }
	_G.C_MapExplorationInfo = nil
	Fresh()
	I.ResetPlacesForTests()
	I.Setup(); FlushAll()
	local place, rest = I.FindPlace({ "vendor", "ratchet" })
	check(place and place.area == 392 and #rest == 1 and rest[1] == "vendor", "\"ratchet\" is a place (a part of the Barrens)")
	place = I.FindPlace({ "trainer", "the", "crossroads" })
	check(place and place.area == 380, "\"the crossroads\": two words, the leading the too")
	place = I.FindPlace({ "goldshire" })
	check(place and place.area == 87 and place.parent == 12, "Goldshire stays a part of Elwynn though it has a map entry: " .. tostring(place and place.parent))
	place = I.FindPlace({ "barrens" })
	check(place and place.area == 17 and not place.parent, "\"barrens\": the zone")
	-- (0.68.11, review) a city by its name alone, and by its shorthand ("sw": "stormwind")
	place = I.FindPlace({ "innkeeper", "stormwind" })
	local sw = I.FindPlace({ "innkeeper", "sw" })
	check(place and place.area == 1519 and sw and sw.area == 1519, "\"stormwind\" and \"sw\": Stormwind City: " .. tostring(place and place.name))
	-- (0.68.11, review) an area named as a profession's people (Arathi Basin's Blacksmith) or a common word isn't a place
	check(not I.FindPlace({ "nearest", "blacksmith" }) and not I.FindPlace({ "trainer", "mine" }), "\"blacksmith\" and \"mine\" aren't places")
	check(I.NpcInPlace(3498, I.FindPlace({ "ratchet" })), "Jazzik is in Ratchet (near its flight point)")
	check(not I.NpcInPlace(3489, I.FindPlace({ "ratchet" })), "Zargh (the Crossroads) isn't")
	check(I.NpcInPlace(3489, I.FindPlace({ "barrens" })) and not I.NpcInPlace(295, I.FindPlace({ "barrens" })), "the Barrens: its NPCs, not Elwynn's")
	-- no flight point: the map's explored parts tell
	_G.C_MapExplorationInfo = { GetExploredAreaIDsAtPosition = function(ui, p)
		if ui == 1429 and math.abs(p.x - 0.438) < 0.01 then return { 87 } end
		return nil
	end }
	check(I.NpcInPlace(295, I.FindPlace({ "goldshire" })), "Goldshire (no flight point): the explored map says where")
	-- nothing to tell by (no flight point read, that spot not explored): the whole zone counts, not nothing
	local taxi = _G.C_TaxiMap
	_G.C_TaxiMap = { GetTaxiNodesForMap = function() return {} end }
	I.ResetPlacesForTests()
	local cross = I.FindPlace({ "crossroads" })
	check(I.NpcInPlace(3498, cross), "the Crossroads unknown (no flight point, no quest names it, unexplored): the Barrens' NPCs rather than none")
	local rat
	_G.C_MapExplorationInfo = { GetExploredAreaIDsAtPosition = function(ui, p)
		if ui == 1413 and p.x > 0.6 then return { 392 } end
		if ui == 1413 then return { 380 } end
	end }
	I.ResetPlacesForTests()
	rat = I.FindPlace({ "ratchet" })
	check(I.NpcInPlace(3498, rat) and not I.NpcInPlace(3489, rat), "Ratchet explored: the map tells them apart")
	-- the places' answers per NPC go with the NPC list (kept all session before)
	I.PlaceFilter(rat)({ kind = "npc", key = 3498 })
	local filled = rat.npcs and next(rat.npcs) ~= nil
	ns.providers.npc._usedAt = -10000
	ns:DropIdle(1000)
	check(filled and rat.npcs == nil, "the NPC list freed: the places' answers per NPC too")
	ns:GetEntries(ns.providers.npc); T.FlushAll(); ns:GetEntries(ns.providers.npc)
	_G.C_TaxiMap = taxi
	_G.C_MapExplorationInfo = nil
	I.ResetPlacesForTests()
	-- no flight point, nothing explored: the quests' own words place the towns ("... to William Pestle in Goldshire")
	_G.C_TaxiMap = { GetTaxiNodesForMap = function() return {} end }
	_G.C_MapExplorationInfo = { GetExploredAreaIDsAtPosition = function() return nil end }
	I.ResetPlacesForTests()
	local gold = I.FindPlace({ "goldshire" })
	check(I.NpcInPlace(295, gold) and not I.NpcInPlace(1650, gold), "Goldshire from its quests: Farley in, the far vendor out")
	rat = I.FindPlace({ "ratchet" })
	check(I.NpcInPlace(3498, rat) and not I.NpcInPlace(3489, rat), "Ratchet from its quests: Jazzik in, Zargh (the Crossroads) out")
	_G.C_TaxiMap = taxi
	_G.C_MapExplorationInfo = nil
	I.ResetPlacesForTests()
	-- (0.50.7, review) the towns not built from the quests yet: the flight points are asked once, not per NPC judged
	do
		local pending, calls, ql = I.TownsPending, 0, I.qdb.list
		I.TownsPending = function() return true end
		I.qdb.list = nil -- (Questie's quests not indexed yet: the towns can't be read from their texts)
		_G.C_TaxiMap = { GetTaxiNodesForMap = function() calls = calls + 1 return {} end }
		_G.C_MapExplorationInfo = { GetExploredAreaIDsAtPosition = function() return nil end }
		I.ResetPlacesForTests()
		local g = I.FindPlace({ "goldshire" })
		I.NpcInPlace(295, g)
		local first = calls
		g.npcs = nil -- (its answer per NPC kept: asked again as the next keystroke's search would, for another NPC)
		I.NpcInPlace(295, g)
		check(first > 0 and calls == first, "towns pending: the taxi maps asked once: " .. first .. " then " .. calls)
		I.TownsPending, _G.C_TaxiMap, _G.C_MapExplorationInfo, I.qdb.list = pending, taxi, nil, ql
		I.ResetPlacesForTests()
	end
	-- the small fields filters read per row are asked of QuestieDB once per NPC
	do
		local Npc = _G.LibQuestieDB.Npc
		local real, calls = Npc.Get, 0
		Npc.Get = function(id, f) if f == "npcFlags" then calls = calls + 1 end return real(id, f) end
		QD.ResetForTests(); I.ClearNpcFields()
		I.NpcField(3498, "npcFlags"); I.NpcField(3498, "npcFlags"); I.NpcField(3498, "npcFlags")
		check(calls == 1, "npcFlags read once per NPC: " .. calls)
		Npc.Get = real
		QD.ResetForTests()
	end
	-- before Questie's quests are indexed, a town isn't placed from them (that would read every quest's text
	-- at once): not known yet, and not remembered as unknown
	do
		local list = I.qdb.list
		I.qdb.list = nil
		_G.C_TaxiMap = { GetTaxiNodesForMap = function() return {} end }
		_G.C_MapExplorationInfo = nil
		I.ResetPlacesForTests()
		check(I.TownsPending(), "(towns pending while the quests aren't indexed)")
		local gold2 = I.FindPlace({ "goldshire" })
		I.NpcInPlace(1650, gold2)
		-- a zone doesn't wait on the towns: its answers are kept even while they're pending
		local bar = I.FindPlace({ "barrens" })
		I.PlaceFilter(bar)({ kind = "npc", key = 3498 })
		check(bar.npcs and bar.npcs[3498] ~= nil, "a zone's answers are kept while the towns are still pending")
		I.qdb.list = list
		check(I.NpcInPlace(295, gold2) and not I.NpcInPlace(1650, gold2), "once the quests are in, Goldshire is placed (the miss wasn't kept)")
		_G.C_TaxiMap = taxi
		I.ResetPlacesForTests()
	end
	-- Simple mode: "vendor ratchet" lists the vendors there
	ns.db.easyMode = true
	-- "mining trainer in org": the shorthand names the city, the NPCs' titles say what they are
	UI:Open("mining trainer in org")
	local mr = UI.Results()
	check(mr[1] and mr[1].name == "Makaru" and not mr[2], "mining trainer in org: Makaru (not Ironforge's): " .. tostring(mr[1] and mr[1].name) .. "/" .. tostring(mr[2] and mr[2].name))
	check(ns.Easy.ToAdvanced("mining trainer in org"):find("^@npc in:orgrimmar"), "Alt+`: @npc, a place said (the NPCs are only searched when named; review, 0.49.17): "
		.. ns.Easy.ToAdvanced("mining trainer in org"))
	UI:Hide(); FlushAll()
	UI:Open("vendor ratchet")
	local r = UI.Results()
	local names = {}
	for _, e in ipairs(r) do names[#names + 1] = tostring(e.name) end
	local list = table.concat(names, ", ")
	check(list:find("Jazzik", 1, true) and not list:find("Zargh", 1, true) and not list:find("Fuzruckle", 1, true),
		"vendor ratchet: Ratchet's vendors: " .. list)
	-- (0.68.14, the player's call) a word naming the kind: its category searched, the word itself not ("quests in the
	-- barrens" listed an NPC whose name has the letters, "hogger quest" nothing)
	UI:Hide(); FlushAll()
	UI:Open("quests in the barrens")
	local kinds = {}
	for _, e in ipairs(UI.Results()) do kinds[#kinds + 1] = tostring(e.kind) .. ":" .. tostring(e.name) end
	local said = table.concat(kinds, ", ")
	check(said:find("Raptor Horns", 1, true) and not said:find("npc:", 1, true) and not said:find("Kobold Candles", 1, true)
		and UI.category == "quests", "quests in the barrens: the Barrens' quests, no NPCs: " .. said)
	UI:Hide(); FlushAll()
	UI:Open("npcs in ratchet")
	kinds = {}
	for _, e in ipairs(UI.Results()) do kinds[#kinds + 1] = tostring(e.kind) .. ":" .. tostring(e.name) end
	said = table.concat(kinds, ", ")
	check(said:find("Jazzik", 1, true) and not said:find("questie:", 1, true), "npcs in ratchet: NPCs only: " .. said)
	UI:Hide(); FlushAll()
	local adv = ns.Easy.ToAdvanced("raptor quest")
	check(adv:find("@questie", 1, true) and adv:find("raptor", 1, true) and not adv:find(" quest ", 1, true),
		"Alt+`: raptor quest -> " .. adv)
	-- (1.0.45, the player's ask: a list's name said alone lists it; was searched as a word)
	check(ns.Easy.ToAdvanced("quests"):find("@questlog", 1, true) and ns.Easy.ToAdvanced("pet trainer"):find("trainer:pet", 1, true),
		"a kind said alone: its list; a trainer's word: as before: " .. ns.Easy.ToAdvanced("quests") .. " / " .. ns.Easy.ToAdvanced("pet trainer"))
	-- (0.68.15, the player's call) a word that is exactly a name is never a typo of another ("linken": the NPC, not your
	-- Linen Cloth); a slip in a name only Questie knows still finds it ("jazik": Jazzik, a key missed)
	UI:Hide(); FlushAll()
	UI:Open("linken")
	local lk = {}
	for _, e in ipairs(UI.Results()) do lk[#lk + 1] = tostring(e.name) end
	check(lk[1] == "Linken" and not table.concat(lk, ","):find("Linen", 1, true), "linken: the NPC Linken, not Linen Cloth: " .. table.concat(lk, ", "))
	UI:Hide(); FlushAll()
	UI:Open("jazik")
	local jz = UI.Results()[1]
	check(jz and jz.name == "Jazzik", "jazik: Jazzik, a key missed in a name only Questie knows: " .. tostring(jz and jz.name))
	UI:Hide(); FlushAll()
	-- (0.68.19) words that are a name, a place's among them, are that name: "ratchet bruiser" is the NPC (who stands
	-- elsewhere), not bruisers in Ratchet
	UI:Open("ratchet bruiser")
	local rb = UI.Results()[1]
	check(rb and rb.name == "Ratchet Bruiser" and not UI.place, "ratchet bruiser: the NPC, no place read: " .. tostring(rb and rb.name))
	UI:Hide(); FlushAll()
	-- (0.68.18) Alt+` names the lists shown that Advanced searches only when named (Questie's NPCs), and a stat's word
	-- is the word in a name as well, as Simple mode reads it
	local advB = ns.Easy.ToAdvanced("ratchet bruiser", nil, { npc = true })
	local advS = ns.Easy.ToAdvanced("testing an enemy's strength", nil, { questie = true })
	check(advB:find("@npc", 1, true) and advS:find("strength|stat:strength", 1, true) and advS:find("@questie", 1, true),
		"Alt+`: the lists shown, a stat's word in a name too: " .. advB .. " / " .. advS)
	check(not ns.Easy.ToAdvanced("linen", nil, { items = true }):find("@", 1, true), "lists searched anyway aren't named")
	-- (0.68.19) a quest's whole name asked like a question is the quest, not the calendar's answer
	UI:Open("what is going on?")
	local wg = UI.Results()[1]
	check(wg and wg.name == "What Is Going On?", "what is going on?: the quest: " .. tostring(wg and wg.name))
	UI:Hide(); FlushAll()
	-- (0.68.16) a sentence's little words at the ends aren't a name's: "vendor in ratchet" is vendors in Ratchet, though a
	-- quest is named Trouble in Ratchet; "near me" before the place is nearest too (a name: the mock's Jazzik serves no faction)
	for _, q in ipairs({ "vendor in ratchet", "jazzik near me in ratchet" }) do
		UI:Open(q)
		local v = UI.Results()[1]
		check(v and v.name == "Jazzik" and UI.place and UI.place.key == "ratchet", q .. ": Jazzik, in Ratchet: " .. tostring(v and v.name))
		if q:find("near me", 1, true) then check(UI.action and UI.action.nearest, q .. ": nearest") end
		UI:Hide(); FlushAll()
	end
	-- (0.68.16) where to learn a profession or a class: its trainers, as "mining trainer" lists them; a recipe or a spell
	-- keeps its chain
	local TA = ns.Easy.TrainerAsked
	check(TA("where to learn mining") == "mining trainer" and TA("Who teaches Warrior") == "warrior trainer"
		and TA("where can i learn riding") == "riding trainer" and TA("where to learn linen bandage") == nil
		and TA("mining trainer") == nil, "where to learn a profession or a class: its trainers")
	UI:Open("where to learn mining")
	local wl = UI.Results()[1]
	check(wl and not tostring(wl.name):find("Nothing called", 1, true) and UI.action and UI.action.nearest,
		"where to learn mining: the nearest mining trainers (the mock's are on another continent): " .. tostring(wl and wl.name))
	UI:Hide(); FlushAll()
	ns.db.easyMode = false
	check(TA("where to learn mining") == nil, "Advanced: as typed")
	-- (1.15.6: in Advanced mode "who teaches fishing" was a chain, which found Formula: Enchant Gloves - Fishing)
	do
		local Q, P = ns.Questions, ns.Pipes
		for q, want in pairs({ ["who teaches fishing"] = "@npc trainer:fishing faction:friendly sort:distance ",
			["where to learn warrior"] = "@npc trainer:warrior faction:friendly sort:distance ",
			["where can i learn riding"] = "@npc trainer:riding faction:friendly sort:distance " }) do
			local best = Q.Ranked(q)[1]
			check(P.Canonical(q) == nil and best and best.a.id == "TrainersOf" and best.a.line(best.q) == want,
				"Advanced, " .. q .. ": its trainers: " .. tostring(best and best.a.id) .. " " .. tostring(best and best.a.line and best.a.line(best.q)))
		end
		check(P.Canonical("where to learn linen bandage") == "linen bandage > learn" and P.Canonical("who teaches enchant gloves fishing") == "enchant gloves fishing > learn",
			"a recipe is the chains' still")
		-- (1.16.3) a weapon's skill: its weapon masters, not a chain from anything called so (Swordsmith Mitts)
		for q, want in pairs({ ["where to learn swords"] = "trainer:swords", ["who teaches staves"] = "trainer:staves",
			["where do i learn two-handed swords"] = "trainer:two-handed-swords", ["where do i train 2h maces"] = "trainer:two-handed-maces",
			["where to learn one handed axes"] = "trainer:one-handed-axes", ["who can teach me polearms"] = "trainer:polearms",
			["teach me daggers"] = "trainer:daggers", ["learn swords"] = "trainer:swords", ["where can i learn fist weapons"] = "trainer:fist",
			["swords trainer"] = "trainer:swords", ["two-handed swords trainer"] = "trainer:two-handed-swords",
			["weapon trainer"] = "is:weaponmaster", ["weapon master"] = "is:weaponmaster", ["where to learn weapon skills"] = "is:weaponmaster" }) do
			local best = Q.Ranked(q)[1]
			local line = best and best.a.id == "TrainersOf" and best.a.line(best.q)
			check(P.Canonical(q) == nil and line and (" " .. line):find(" " .. want .. " ", 1, true) and not line:find(" swords ", 1, true)
				and not line:find(" two", 1, true), "Advanced, " .. q .. ": " .. want .. ": " .. tostring(best and best.a.id) .. " " .. tostring(line))
		end
		for _, q in ipairs({ "learn fishing", "learn", "fishing trainer", "swordsmith trainer", "teach me" }) do
			local best = Q.Ranked(q)[1]
			check(not best or best.a.id ~= "TrainersOf", q .. ": not asked as a weapon's trainer")
		end
		ns.db.easyMode = true
		check(TA("where to learn swords") == "swords trainer" and TA("where do i learn 2 handed swords") == "two-handed-swords trainer"
			and ns.Easy.ToAdvanced("two handed swords trainer"):find("trainer:two-handed-swords", 1, true)
			and ns.Easy.English("two handed swords") == "two handed swords", "Simple: the same words; \"two handed swords\" alone a search")
		ns.db.easyMode = false
		local F = ns.Filters
		check(F.WeaponSkillIds("two-handed-swords")[1] == 202 and #F.WeaponSkillIds("two-handed-swords") == 1
			and F.WeaponSkillIds("one-handed-maces")[1] == 198 and F.WeaponSkillIds("two-handed-daggers") == nil, "one of the two skills")
	end
	ns.db.easyMode = true
	UI:Open("vendor ratchet") -- (shown again: the arrow's test below reads it)
	-- Advanced: sort:distance puts Questie's NPCs closest first (with how far), near:<yards> keeps those within reach
	ns.db.easyMode = false
	C_Map.GetPlayerMapPosition = function() return { x = 0.62, y = 0.37 } end -- in Ratchet
	local function List(q)
		local out = {}
		for _, e in ipairs(UI:Search(q)) do out[#out + 1] = tostring(e.name) .. "=" .. tostring(e.detail) end
		return out
	end
	local got = List("@npc sort:distance is:vendor")
	check(got[1] and got[1]:find("^Jazzik=%d+ yd") and got[2] and got[2]:find("^Zargh=%d+ yd") and got[3] and not got[3]:find(" yd"),
		"sort:distance: Jazzik (Ratchet) first, then Zargh (the Crossroads), then the rest (another continent): " .. table.concat(got, ", "))
	got = List("@npc is:vendor near:300")
	check(#got >= 1 and table.concat(got, ","):find("Jazzik", 1, true) and not table.concat(got, ","):find("Zargh", 1, true), "near:300: only the NPCs within 300 yards: " .. table.concat(got, ", "))
	-- in:<town> knows the towns too (an NPC's zone says the Barrens, not Ratchet): what Alt+` writes for "vendor ratchet"
	got = List("@npc in:ratchet is:vendor")
	check(table.concat(got, ","):find("Jazzik", 1, true) and not table.concat(got, ","):find("Zargh", 1, true),
		"in:ratchet: Ratchet's vendors, as Simple's vendor ratchet: " .. table.concat(got, ", "))
	got = List("@npc in:barrens is:vendor")
	check(table.concat(got, ","):find("Zargh", 1, true) and table.concat(got, ","):find("Jazzik", 1, true) and not table.concat(got, ","):find("Pestle", 1, true),
		"in:barrens: the zone's vendors, not Elwynn's: " .. table.concat(got, ", "))
	-- (review, 1.0.66) "rare" beside a place and an item word is the quality ("rare swords ratchet"); alone with a place,
	-- the rank ("rare in ratchet")
	do
		local sw, rr = ns.Easy.ToAdvanced("rare swords ratchet"), ns.Easy.ToAdvanced("rare in ratchet")
		check(sw:find("q:rare", 1, true) and not sw:find("@npc", 1, true) and not sw:find("is:rare", 1, true) and rr:find("is:rare", 1, true),
			"rare swords ratchet: the quality; rare in ratchet: the rank: " .. sw .. " / " .. rr)
	end
	-- (1.6.9, the mismatch hunt) Simple mode's place test is the one its Alt+` line's in: makes: an NPC there by its zone's
	-- name counts too, not only by where it stands (here, where it stands told nothing: the zone's name still finds them)
	do
		local pfWas, easyWas = I.PlaceFilter, ns.db.easyMode
		I.PlaceFilter = function() return function() return false end end
		ns.db.easyMode = true
		local names = {}
		for _, e in ipairs(UI:Search("vendor barrens")) do names[#names + 1] = tostring(e.name) end
		ns.db.easyMode = false
		local adv = {}
		for _, e in ipairs(UI:Search("@npc in:barrens is:vendor")) do adv[#adv + 1] = tostring(e.name) end
		I.PlaceFilter = pfWas
		ns.db.easyMode = easyWas -- (as it was, not off: release review)
		table.sort(names); table.sort(adv)
		check(#names > 0 and table.concat(names, ",") == table.concat(adv, ","),
			"vendor barrens (Simple) lists what its Alt+` line does: " .. table.concat(names, ",") .. " / " .. table.concat(adv, ","))
	end
	local conv = ns.Easy.ToAdvanced("vendor ratchet")
	-- (0.55.4: what the search does, printed: a place's vendors are every vendor there, as Simple mode lists them; review,
	-- 0.48.6. Easy.lua's own converter said faction:friendly, which the search never asked for)
	check(conv == "in:ratchet is:vendor ", "Alt+` writes vendor ratchet as in:ratchet is:vendor: " .. conv)
	-- "mining trainer in org" is Makaru, never Ironforge's: the place says so (0.55.4: the conversion is what the search
	-- asks, a place search keeps to the place; faction:friendly is "nearest"'s)
	conv = ns.Easy.ToAdvanced("mining trainer in org", "npcs")
	check(conv:find("in:orgrimmar", 1, true) and conv:find("trainer:mining", 1, true), "mining trainer in org -> " .. conv)
	local baseFaction = _G.UnitFactionGroup
	_G.UnitFactionGroup = function() return "Horde" end
	got = List(conv)
	check(table.concat(got, ","):find("Makaru", 1, true) and not table.concat(got, ","):find("Johan", 1, true), "and finds Makaru only: " .. table.concat(got, ", "))
	got = List("@npc mining is:trainer faction:friendly")
	check(not table.concat(got, ","):find("Johan", 1, true), "faction:friendly alone leaves out Ironforge's trainer: " .. table.concat(got, ", "))
	_G.UnitFactionGroup = baseFaction
	C_Map.GetPlayerMapPosition = function() return nil end
	UI:Search("@npc sort:distance is:vendor")
	check(UI.noPosition, "no position: sort:distance says so (the footer)")
	C_Map.GetPlayerMapPosition = function() return { x = 0.60, y = 0.38 } end
	-- NPC titles are searched and shown: "mining trainer in org" style
	check(I.npc.list and (function() for _, e in ipairs(I.npc.list) do if e.name == "Fuzruckle" then return e.detail == "Banker" end end end)(), "an NPC's title is its detail (Banker)")
	ns.db.easyMode = true
	-- the arrow on the selected NPC row, turning with you
	_G.GetPlayerFacing = function() return 0 end
	local idx
	for i, e in ipairs(r) do if e.name == "Jazzik" then idx = i end end
	if idx and idx ~= 1 then for _ = 1, idx - 1 do T.key("DOWN") end end
	UI:SelectionChanged()
	check(UI.navArrow and UI.navArrow:IsShown(), "the selected NPC row has an arrow")
	UI:Hide(); FlushAll()
	check(not UI.navArrow:IsShown(), "closed: the arrow goes")
	_G.GetPlayerFacing = nil
	-- "nearest mailbox": QuestieDB's objects, each spawn its own row, closest first, Enter pins it
	do
		local easyWas = ns.db.easyMode
		ns.db.easyMode = true
		I.ResetObjectsForTests(); ns.db.objectIndex = nil
		C_Map.GetPlayerMapPosition = function() return { x = 0.62, y = 0.37 } end -- in Ratchet
		-- QuestieDB's objects not readable yet: nothing kept, asked again later
		local allWas = _G.LibQuestieDB.Object.GetAllIds
		_G.LibQuestieDB.Object.GetAllIds = function() return {} end
		QD.ResetForTests()
		check(#I.ObjectRows("mailbox") == 0 and ns.db.objectIndex == nil, "no objects yet: no index saved")
		-- (review, 0.57.7) ids it can't give at all (its API changed): nil, so @npc can say so
		_G.LibQuestieDB.Object.GetAllIds = function() return "gone" end
		QD.ResetForTests()
		check(QD.DB().ObjectIds() == nil, "ids it can't give: nil, not an empty list")
		_G.LibQuestieDB.Object.GetAllIds = allWas
		QD.ResetForTests(); I.ResetObjectsForTests()
		-- (review) the objects' names are read a slice a frame the first time (I.RunSliced): the lists say once that
		-- they're loading, then are read again
		do
			local clock, t = _G.debugprofilestop, 0
			_G.debugprofilestop = function() t = t + 4; return t end -- (each look at the clock: 4 ms, a slice an object or two)
			local MB = ns.providers.mailbox
			check(#I.ObjectRows("mailbox") == 0 and I.ObjectsReading() and MB.busy(MB) == ns.L["Indexing Questie's objects"]
				and ns.providers.forge.busy == nil and ns.db.objectIndex == nil, "the objects being read: none yet, said once as loading")
			check(#I.ObjectRows("forge") == 0 and I.ObjectsReading(), "...asked for another kind meanwhile: still loading")
			FlushAll()
			_G.debugprofilestop = clock
			check(not I.ObjectsReading() and MB.busy(MB) == nil and #I.ObjectRows("mailbox") == 3 and ns.db.objectIndex,
				"...then read and saved: the mailboxes' rows")
		end
		for _, q in ipairs({ "nearest mailbox", "mailbox nearby" }) do
			UI:Open(q)
			local r = UI.Results()
			check(r[1] and r[1].name == "Mailbox" and r[1].kind == "mailbox" and r[1].detail:find("^%d+ yd") and r[2] and r[2]._dist > r[1]._dist,
				q .. ": the mailboxes on your continent, closest first: " .. tostring(r[1] and r[1].detail) .. " / " .. tostring(r[2] and r[2].detail))
			check(#r == 2, "not another continent's, not other objects: " .. #r)
			UI:Hide(); FlushAll()
		end
		-- a chain's "gathered from" spot (I.NearestSpawn): the spawn nearest you on your continent, else the first one
		local here = I.Here()
		local s1 = I.NearestSpawn({ 142075, 32349 }, here)
		check(s1 and s1.px == 62.5 and s1.py == 37.0 and s1.d and s1.zone and s1.ui, "the nearest spawn on your continent: "
			.. tostring(s1 and s1.px) .. "," .. tostring(s1 and s1.py))
		local s2 = I.NearestSpawn({ 142075 }, here)
		check(s2 and s2.px == 42.0 and s2.py == 65.0 and s2.d == nil, "none on your continent: the first, with no distance")
		-- (0.44.16) thousands of spawns (a vein): no table made per spawn
		local dbWas = QD.DB
		local real = QD.DB()
		local many = {}
		for i = 1, 3000 do many[i] = { 10 + (i % 80), 10 + (i % 70) } end
		QD.DB = function()
			return setmetatable({ QueryObjectSingle = function(id, field)
				if id == 999999 and field == "spawns" then return { [17] = many } end
				return real.QueryObjectSingle(id, field)
			end }, { __index = real })
		end
		I.NearestSpawn({ 999999 }, here) -- (once first: every map's numbers worked out and kept)
		collectgarbage("collect")
		collectgarbage("stop")
		local kb = collectgarbage("count")
		local s3 = I.NearestSpawn({ 999999 }, here)
		kb = collectgarbage("count") - kb
		collectgarbage("restart")
		QD.DB = dbWas
		check(s3 and s3.d and kb < 40, "3000 spawns: the nearest found, " .. string.format("%.0f", kb) .. " KB made (no table per spawn)")
		-- a place said stays: only Ratchet's mailbox
		UI:Open("nearest mailbox in ratchet")
		local rr = UI.Results()
		check(#rr == 1 and rr[1].name == "Mailbox" and rr[1].py == 37.0, "nearest mailbox in ratchet: only Ratchet's: " .. #rr)
		UI:Hide(); FlushAll()
		-- (0.68.16) none in the place said: a line naming it, not "check the spelling"; "3 nearest" keeps that line (it
		-- listed nothing at all)
		for _, q in ipairs({ "nearest mailbox in orgrimmar", "3 nearest mailboxes in orgrimmar" }) do
			UI:Open(q)
			local none = UI.Results()
			check(#none == 1 and none[1].noActivate and tostring(none[1].name):find("Orgrimmar", 1, true),
				q .. ": none there, said so: " .. tostring(none[1] and none[1].name))
			UI:Hide(); FlushAll()
		end
		-- (0.68.16) an object said alone is the nearest of them, as a role is; with a place, those there
		UI:Open("mailbox")
		local mb = UI.Results()
		check(mb[1] and mb[1].name == "Mailbox" and tostring(mb[1].detail):find(" yd", 1, true) and UI.action and UI.action.nearest,
			"mailbox: the nearest mailboxes: " .. tostring(mb[1] and mb[1].detail))
		UI:Hide(); FlushAll()
		UI:Open("mailboxes in ratchet")
		mb = UI.Results()
		check(#mb == 1 and mb[1].py == 37.0, "mailboxes in ratchet: Ratchet's: " .. #mb)
		UI:Hide(); FlushAll()
		-- (0.68.16) "mail" and "post" alone aren't the nearest mailbox: armour, your mail, a word
		for _, q in ipairs({ "mail", "post" }) do
			UI:Open(q)
			check(not (UI.action and UI.action.nearest), q .. " alone: searched, not the nearest mailbox")
			UI:Hide(); FlushAll()
		end
		-- (0.68.16) a place on another continent (Goldshire, from the Barrens): its own, with no distance, not "none"
		for _, q in ipairs({ "mailbox in goldshire", "nearest william in goldshire" }) do
			UI:Open(q)
			local g = UI.Results()[1]
			check(g and not g.noActivate and (g.name == "Mailbox" or g.name == "William Pestle"), q .. ": listed: " .. tostring(g and g.name))
			UI:Hide(); FlushAll()
		end
		-- rows listed before the scan light up this search's words, not the last search's
		UI.posTokens = { "zzz" }
		UI:Open("nearest mailbox")
		local m1 = UI.Results()[1]
		check(UI.posTokens and UI.posTokens[1] == "mailbox" and m1 and type(m1._pos) == "table" and next(m1._pos) ~= nil,
			"nearest mailbox: the row's letters are lit for this search's words: " .. tostring(UI.posTokens and UI.posTokens[1]))
		UI:Hide(); FlushAll()
		check(ns.Easy.ToAdvanced("nearest mailbox in ratchet"):find("in:", 1, true), "Alt+`: the place stays: " .. ns.Easy.ToAdvanced("nearest mailbox in ratchet"))
		-- (0.65.7) "farthest mailbox": the one whose distance isn't known (another continent) first, as if infinitely far,
		-- as Alt+`'s @mailbox sort:-distance lists it (0.65.x review: it was left out), then this continent's the farthest first
		UI:Open("nearest mailbox")
		local nearRows = UI.Results()
		UI:Hide(); FlushAll()
		UI:Open("farthest mailbox")
		local farRows = UI.Results()
		check(#farRows == #nearRows + 1 and not rawget(farRows[1], "_dist") and farRows[2].py == nearRows[#nearRows].py
			and farRows[2]._dist >= farRows[3]._dist, "farthest mailbox: the unknown one, then the nearest's list the other way round: " .. #farRows)
		UI:Hide(); FlushAll()
		check(ns.Easy.ToAdvanced("farthest mailbox") == "@mailbox sort:-distance ", "Alt+`: @mailbox sort:-distance: " .. ns.Easy.ToAdvanced("farthest mailbox"))
		-- Advanced: @mailbox is a list like the others: sort:distance, near:, in: work on it; Alt+` writes it
		ns.db.easyMode = false
		local function L(q) local t = {} for _, e in ipairs(UI:Search(q)) do t[#t + 1] = tostring(e.name) .. "=" .. tostring(e.detail) end return t end
		local got = L("@mailbox sort:distance")
		check(got[1] and got[1]:find("yd  The Barrens$"), "sort:distance keeps a spot row's zone: " .. tostring(got[1]))
		check(#got == 3 and got[1]:find("^Mailbox=%d+ yd") and got[2]:find(" yd") and not got[3]:find(" yd"),
			"@mailbox sort:distance: this continent's closest first, the other after: " .. table.concat(got, ", "))
		got = L("@mailbox sort:-distance")
		check(#got == 3 and not got[1]:find(" yd") and got[2]:find(" yd") and got[3]:find(" yd"),
			"@mailbox sort:-distance: the other continent's (no distance known: infinitely far) first: " .. table.concat(got, ", "))
		got = L("@mailbox near:300")
		check(#got == 1, "@mailbox near:300: only the one in Ratchet: " .. table.concat(got, ", "))
		got = L("@mailbox in:ratchet")
		check(#got == 1, "@mailbox in:ratchet: the one in Ratchet (by its spot): " .. table.concat(got, ", "))
		got = L("@mailbox in:barrens")
		check(#got == 2, "@mailbox in:barrens: both of the Barrens': " .. table.concat(got, ", "))
		-- (0.46.3) @mail is your mail (Mail.lua): the mailboxes keep their own words; a mail's Shift+Enter pins the nearest
		local MB, MAIL = ns.providers.mailbox, ns.providers.mail
		local shared = {}
		for _, a in ipairs(MB.aliases) do for _, b in ipairs(MAIL.aliases) do if a == b then shared[#shared + 1] = a end end end
		check(#shared == 0 and ns:ResolveProvider("mail") == MAIL and ns:ResolveProvider("mailb") == MB and ns:ResolveProvider("mai") == MAIL,
			"@mail is your mail, @mailbox the mailboxes: no word shared: " .. table.concat(shared, ", "))
		local pinWas, pinned = I.PinObject, nil
		I.PinObject = function(e) pinned = e end
		ns.Mail.NearestMailbox()
		I.PinObject = pinWas
		check(pinned and pinned.name == "Mailbox" and pinned.py == 37.0, "a mail's Shift+Enter: the nearest mailbox (Ratchet's) pinned: "
			.. tostring(pinned and pinned.py))
		ns.db.easyMode = true
		check(ns.Easy.ToAdvanced("nearest mailbox") == "@mailbox sort:distance ", "Alt+`: nearest mailbox -> @mailbox sort:distance: " .. ns.Easy.ToAdvanced("nearest mailbox"))
		check(ns.db.objectIndex and ns.db.objectIndex.key:find("/anvil,forge,mailbox,moonwell,the great forge$"),
			"the saved index's key names the objects looked for: " .. tostring(ns.db.objectIndex and ns.db.objectIndex.key))
		-- (0.67.10, the player's ask) "nearest forge", "nearest anvil": the same, from their own lists
		check(ns.db.objectIndex.ids.forge == "1745,32424" and ns.db.objectIndex.ids.anvil == "1797",
			"a forge is a Forge or The Great Forge; the anvils kept: " .. tostring(ns.db.objectIndex.ids.forge))
		ns.providers.forge._dirty, ns.providers.anvil._dirty = true, true
		UI:Open("nearest anvil")
		local an = UI.Results()
		check(#an == 2 and an[1].name == "Anvil" and an[1].kind == "anvil" and an[1].icon:find("BlackSmithing", 1, true)
			and an[1].detail:find("^%d+ yd") and an[2]._dist > an[1]._dist, "nearest anvil: both, closest first: "
			.. tostring(an[1] and an[1].detail) .. " / " .. tostring(an[2] and an[2].detail))
		UI:Hide(); FlushAll()
		UI:Open("closest forge")
		local fo = UI.Results()
		check(#fo == 1 and fo[1].name == "Forge" and fo[1].py == 37.5, "closest forge: Ratchet's (The Great Forge is on another continent): " .. #fo)
		UI:Hide(); FlushAll()
		check(ns.Easy.ToAdvanced("nearest anvil") == "@anvil sort:distance ", "Alt+`: nearest anvil -> " .. ns.Easy.ToAdvanced("nearest anvil"))
		check(not ns.Easy.ToAdvanced("where to learn anvil"):find("@anvil", 1, true), "a recipe's name stays a recipe: " .. ns.Easy.ToAdvanced("where to learn anvil"))
		-- (0.68.1, the player's ask) "nearest cooking fire" (two words), "nearest moonwell": a moonwell is an object of
		-- exactly that name; (0.68.10, the player's ask) a cooking fire is any object the server lets you cook at
		check(ns.db.objectIndex.ids.cookingfire == nil and ns.db.objectIndex.ids.moonwell == "177272",
			"a Moonwell, no named moonwell; cooking fires aren't read by name: " .. tostring(ns.db.objectIndex.ids.cookingfire)
			.. " / " .. tostring(ns.db.objectIndex.ids.moonwell))
		ns.providers.cookingfire._dirty, ns.providers.moonwell._dirty = true, true
		UI:Open("nearest cooking fire")
		local cf = UI.Results()
		check(#cf == 2 and cf[1].name == "Campfire" and cf[2].name == "Cooking Fire" and cf[1].kind == "cookingfire"
			and cf[1].icon:find("Food", 1, true) and cf[1].detail:find("^%d+ yd") and cf[1].py == 37.2,
			"nearest cooking fire: the campfire you can cook at, then the Cooking Fire, not the scenery campfire: "
			.. tostring(cf[1] and cf[1].name) .. " " .. tostring(cf[1] and cf[1].py) .. " / " .. tostring(cf[2] and cf[2].name) .. " (" .. #cf .. ")")
		UI:Hide(); FlushAll()
		UI:Open("closest moonwell")
		local mw = UI.Results()
		check(#mw == 1 and mw[1].name == "Moonwell" and mw[1].py == 31.0, "closest moonwell: " .. tostring(mw[1] and mw[1].name))
		UI:Hide(); FlushAll()
		-- (0.68.10, the player's screenshot) an area named Moonwell isn't the place "moonwell" names: the NPCs standing in it were listed
		UI:Open("nearby moonwell")
		mw = UI.Results()
		check(#mw == 1 and mw[1].kind == "moonwell" and mw[1].py == 31.0, "nearby moonwell, an area of that name known: the moonwell, not NPCs: "
			.. tostring(mw[1] and mw[1].name) .. " (" .. tostring(mw[1] and mw[1].kind) .. ")")
		UI:Hide(); FlushAll()
		check(ns.Easy.ToAdvanced("nearest cooking fire") == "@cookingfire sort:distance ", "Alt+`: nearest cooking fire -> " .. ns.Easy.ToAdvanced("nearest cooking fire"))
		check(ns.Easy.ToAdvanced("nearest moonwells") == "@moonwell sort:distance ", "Alt+`: nearest moonwells -> " .. ns.Easy.ToAdvanced("nearest moonwells"))
		-- (0.68.4) !t: "nearest" from where the one who asked stands: Bob at the Crossroads, you in Ratchet
		local bob = { name = "Bob", here = I.MapSpot(1413, 0.525, 0.305) } -- (the Barrens' map)
		local asked = ns.Ask.Rows("nearest anvil", bob)
		check(asked[1] and asked[1].py == 30.5 and an[1].py ~= 30.5, "!t nearest anvil: the one nearest Bob, not you: "
			.. tostring(asked[1] and asked[1].py) .. " (yours " .. tostring(an[1] and an[1].py) .. ")")
		local line = ns.Ask.AnswerLine("nearest anvil", bob)
		check(type(line) == "string" and line:find("^Terminal %(Bob%): ") and #line <= 255, "...and the line for Bob: " .. tostring(line))
		-- (0.68.12, review) headed as the terminal's >>> heads it, the question read as Alt+` writes it: not "Anvil nearest"
		check(line:find("^Terminal %(Bob%): Nearby anvil %(") ~= nil, "...headed \"Nearby anvil\": " .. tostring(line))
		check(#ns.Ask.Rows("nearest anvil", { name = "Ann" }) == 0, "nobody knows where Ann is: nothing \"nearest\" to say")
		local easyNow = ns.db.easyMode
		ns.db.easyMode = false
		local function Names(res) local t = {} for _, e in ipairs(res) do t[#t + 1] = tostring(e.name) end return table.concat(t, ",") end
		local adv = Names(UI:Search("@forge"))
		check(adv == "Forge,Forge", "@forge: every forge, Ironforge's too: " .. adv)
		local mbAgain = Names(UI:Search("@mailbox"))
		check(mbAgain == "Mailbox,Mailbox,Mailbox", "@mailbox: still only mailboxes: " .. mbAgain)
		local fires = Names(UI:Search("@cookingfire"))
		check(fires == "Campfire,Cooking Fire" or fires == "Cooking Fire,Campfire", "@cookingfire: " .. fires)
		fires = Names(UI:Search("@cookingfire cooking"))
		check(fires:find("Campfire", 1, true) and fires:find("Cooking Fire", 1, true), "@cookingfire cooking: the kind's name finds them all: " .. fires)
		-- (0.68.10, review) the object lists are made when asked for, not at login, and let go after a while unused
		local cfp = ns.providers.cookingfire
		check(cfp.idleDrop and cfp.idleDrop > 0 and ns.providers.mailbox.idleDrop, "the object lists are left out of the login build")
		ns:GetEntries(cfp)
		check(cfp._entries ~= nil, "@cookingfire's rows made")
		ns:DropIdle(GetTime() + cfp.idleDrop + 1)
		check(cfp._entries == nil, "...and let go once unused for a while")
		check(Names(UI:Search("@cookingfire")):find("Campfire", 1, true), "...made again when next wanted")
		ns.db.easyMode = easyNow
		check(ns.db.objectIndex and ns.db.objectIndex.ids.mailbox == "32349,142075", "the mailboxes' ids are kept for next time: " .. tostring(ns.db.objectIndex and ns.db.objectIndex.ids.mailbox))
		-- next session: from the saved index, no pass over every object's name
		I.ResetObjectsForTests()
		local names = 0
		local real = _G.LibQuestieDB.Object.Get
		_G.LibQuestieDB.Object.Get = function(id, f) if f == "name" then names = names + 1 end return real(id, f) end
		QD.ResetForTests()
		UI:Open("nearest mailbox")
		check(names == 0 and UI.Results()[1] and UI.Results()[1].name == "Mailbox", "a new session reads the saved index, no names: " .. names)
		-- (review) on another language QuestieDB translates the objects' names: they're looked for in its base data
		-- (GetRaw, English), the translated name only when it has none; an index saved before (no format or language
		-- in its key: it held nothing on that client) is read again, and so is one of another language
		do
			local Obj = _G.LibQuestieDB.Object
			local getWas, keyWas, rows = Obj.Get, ns.db.objectIndex.key, Obj.rows
			local DE = { Mailbox = "Briefkasten", Forge = "Schmiede", Anvil = "Amboss", Moonwell = "Mondbrunnen", ["The Great Forge"] = "Die Grosse Schmiede" }
			Obj.Get = function(id, f) local v = getWas(id, f); if f == "name" then return DE[v] or v end return v end
			Obj.GetRaw = function(id, f) if id == 1797 then return nil end return rows[id] and rows[id][f] end -- (an anvil only a correction adds)
			local Get2 = Obj.Get
			Obj.Get = function(id, f) if id == 1797 and f == "name" then return "Mailbox" end return Get2(id, f) end -- (...a mailbox: its name as given)
			local old = keyWas:match("^%d+/[^/]+/(.*)$")
			check(old ~= nil and keyWas:find("^" .. I.OBJECT_INDEX_FORMAT .. "/"), "the saved key starts with its format and language: " .. tostring(keyWas))
			ns.db.objectIndex = { key = old, ids = { mailbox = "", forge = "", anvil = "", moonwell = "" } } -- (as saved before, on a German client)
			QD.ResetForTests(); I.ResetObjectsForTests()
			I.ObjectRows("mailbox"); FlushAll()
			check(#I.ObjectRows("mailbox") == 5 and ns.db.objectIndex.ids.mailbox == "1797,32349,142075" and ns.db.objectIndex.ids.forge == "1745,32424"
				and ns.db.objectIndex.key == keyWas, "translated names: the mailboxes and forges found by their base names (one by the name given), the old index read again: "
				.. tostring(ns.db.objectIndex.ids.mailbox) .. " / " .. tostring(ns.db.objectIndex.ids.forge))
			local localeWas = _G.GetLocale
			_G.GetLocale = function() return "deDE" end
			I.ResetObjectsForTests()
			I.ObjectRows("mailbox"); FlushAll()
			check(ns.db.objectIndex.key:find("^" .. I.OBJECT_INDEX_FORMAT .. "/deDE/"), "another language: read again, its key says so: " .. tostring(ns.db.objectIndex.key))
			_G.GetLocale = localeWas
			Obj.Get, Obj.GetRaw = getWas, nil
			QD.ResetForTests(); I.ResetObjectsForTests()
			I.ObjectRows("mailbox"); FlushAll()
			check(ns.db.objectIndex.key == keyWas and ns.db.objectIndex.ids.mailbox == "32349,142075", "put back: " .. tostring(ns.db.objectIndex.ids.mailbox))
		end
		-- read before Questie is ready, @mailbox is read again a moment later (it stayed empty for the session)
		local readyWas = QD.Ready
		QD.Ready = function() return false end
		MB._dirty = true
		local early = #ns:GetEntries(MB)
		QD.Ready = readyWas
		local liveSame = UI.LIVE_SAME
		UI.LIVE_SAME = 0 -- (the open terminal's background search would read it at once: tested in live.lua)
		T.FlushAll()
		UI.LIVE_SAME = liveSame
		check(early == 0 and MB._dirty == true and #ns:GetEntries(MB) > 0, "@mailbox read before Questie was ready: read again later")
		-- the selected mailbox gets the direction arrow, as NPCs do
		_G.GetPlayerFacing = function() return 0 end
		UI:SelectionChanged()
		check(UI.navArrow and UI.navArrow:IsShown(), "the selected mailbox has an arrow pointing to it")
		_G.GetPlayerFacing = nil
		-- Enter: the game opens the map on it, as an entrance's does (0.44.11); Shift+Enter: only the map pin on it
		local placed
		local placeWas = ns.Maps.Place
		ns.Maps.Place = function(e) placed = e return "set" end
		UI:Activate(1)
		check(UI.armedEntry and UI.armedEntry.mapID == 1413 and ns.Secure.armed, "Enter: the game opens the map on the nearest mailbox")
		UI:Disarm()
		UI:Activate(1, { secondary = true })
		check(placed and placed.mapID == 1413 and math.abs(placed.pos.x - 0.625) < 0.001, "Shift+Enter: a waypoint on the nearest mailbox")
		-- sent to chat (right-click, Simple mode): "Nearby mailbox: [pin]"
		C_Map.GetUserWaypointHyperlink = function() return "|Hworldmap:1413|h[pin]|h" end
		local line = ns.Share.Line(UI.Results()[1], ns.Easy.ToAdvanced("nearest mailbox"))
		check(line == "Nearby mailbox: |Hworldmap:1413|h[pin]|h", "a mailbox sent to chat: " .. tostring(line))
		-- instance entrances: @dungeon / @raid, nearest, sent with a pin
		ns.db.easyMode = false
		local function N(q) local t = {} for _, e in ipairs(UI:Search(q)) do t[#t + 1] = tostring(e.name) end return table.concat(t, ",") end
		ns.providers.dungeon._dirty, ns.providers.raid._dirty = true, true
		local dn, rd = N("@dungeon"), N("@raid")
		-- WoW Forever's instances (I.INSTANCES): its new dungeons, no other expansion's even when QuestieDB lists them
		check(dn:find("Razorfen Kraul", 1, true) and dn:find("The Hall of Thanes", 1, true)
			and not dn:find("Utgarde", 1, true) and not dn:find("Hellfire", 1, true) and not dn:find("Warsong", 1, true)
			and not dn:find("Onyxia", 1, true), "@dungeon: WoW Forever's dungeons only, its own included: " .. dn)
		check(rd:find("Onyxia's Lair", 1, true) and rd:find("Molten Core", 1, true) and rd:find("Temple of Ahn'Qiraj", 1, true)
			and not rd:find("Karazhan", 1, true) and not rd:find("Razorfen", 1, true), "@raid: the raids, one per instance behind a shared door: " .. rd)
		local brd = UI:Search("@dungeon blackrock depths")
		check(#brd == 1 and brd[1].detail:find("Blackrock Mountain", 1, true), "Blackrock Depths once, at the nearer of Blackrock Mountain's doors: " .. tostring(brd[1] and brd[1].detail))
		-- (0.53.3, the player: Molten Core and Blackwing Lair each twice in @raid) one row per instance, at the door nearer you
		do
			local I = ns.Integrations
			local hereWas = I.Here
			local function At(ui, x, y)
				local c, wx, wy = I.SpotXY(ui, { x, y })
				I.Here = function() return { cont = c, x = wx, y = wy } end
			end
			local function Door(name)
				local n, ui = 0, nil
				for _, e in ipairs(I.EntranceRows(true)) do if e.name == name then n, ui = n + 1, e.ui end end
				return n, ui
			end
			At(1427, 34.8, 85.3) -- (Searing Gorge's door)
			local n, ui = Door("Molten Core")
			check(n == 1 and ui == 1427, ("Molten Core once, at Searing Gorge's door from there: %d, %s"):format(n, tostring(ui)))
			At(1428, 29.4, 38.3) -- (Burning Steppes')
			n, ui = Door("Blackwing Lair")
			check(n == 1 and ui == 1428, ("Blackwing Lair once, at Burning Steppes' door from there: %d, %s"):format(n, tostring(ui)))
			local wings = {}
			for _, e in ipairs(I.EntranceRows(false)) do if e.name:find("^Dire Maul") then wings[#wings + 1] = e.name end end
			check(#wings == 3, "Dire Maul's three wings, a row each: " .. table.concat(wings, ","))
			I.Here = hereWas
			check(ns.providers.raid.events and ns.providers.raid.events[1] == "ZONE_CHANGED_NEW_AREA", "@raid made again as you change zones")
		end
		check(UI:Search("@dungeon deadmines")[1].detail:find("Lv 17%-26"), "the level range shown: " .. UI:Search("@dungeon deadmines")[1].detail)
		-- (0.67.1) where each part comes from: the doors from QuestieDB, else the game's spot beside the entrance; the levels
		-- from the game's Group Finder, else as this build carried them
		do
			local I = ns.Integrations
			local function Row(name)
				for _, raids in ipairs({ false, true }) do
					for _, e in ipairs(I.EntranceRows(raids)) do if e.name == name then return e end end
				end
			end
			local th = Row("The Hall of Thanes")
			check(th and th.ui == 1455 and th.px == 27.63 and th.py == 47.83, "a door QuestieDB has: its spot ("
				.. tostring(th and th.ui) .. " " .. tostring(th and th.px) .. ")")
			local wc = Row("Wailing Caverns")
			check(wc and wc.ui == 1413 and wc.px == I.RUNBACK[43][2], "none in QuestieDB: the game's spot beside the entrance ("
				.. tostring(wc and wc.px) .. ")")
			check(Row("City of Dalaran") == nil, "no door known (not in QuestieDB, no spot from the game): no row")
			local named
			for _, d in ipairs(I.ENTRANCES) do if d[1] == "City of Dalaran" then named = d end end
			check(named and named[2] == nil and named[6] == 28 and named[7] == 35, "... but its name and levels are known")
			check(I._.NamesInstance("dalaran"), "\"dalaran\" still names an instance")
			for _, inst in ipairs(I.INSTANCES) do
				for _, id in ipairs(inst[4]) do
					if not I.ACTIVITY_LEVELS[id] then check(false, "levels for Group Finder activity " .. id .. " (" .. inst[2] .. ")") end
				end
			end
			local lfgWas = _G.C_LFGList
			_G.C_LFGList = { GetActivityInfoTable = function(id)
				if id == 799 then return { fullName = "Deadmines", minLevel = 18, maxLevelSuggestion = 27 } end
				if id == 805 then return { minLevel = 0, maxLevelSuggestion = 0 } end -- (says nothing: the build's numbers)
			end }
			check(Row("The Deadmines").detail:find("Lv 18%-27"), "the game's Group Finder says the levels: " .. Row("The Deadmines").detail)
			check(Row("Scarlet Monastery").detail:find("Lv 30%-46"), "its wings' levels together, the build's where the game says none: "
				.. Row("Scarlet Monastery").detail)
			_G.C_LFGList = lfgWas
			check(Row("The Deadmines").detail:find("Lv 17%-26"), "without it, the build's: " .. Row("The Deadmines").detail)
		end
		check(N("rfk"):find("Razorfen Kraul", 1, true), "a plain search finds an entrance by its shorthand: " .. N("rfk"))
		local rfk = UI:Search("@dungeon rfk")[1]
		check(rfk and rfk.ui == 1413 and rfk.px == 42.9, "its entrance's map spot")
		local m = rfk and ns.Secure.Resolve(rfk.secure, rfk)
		check(m and m.macro == "/run C_Map.OpenWorldMap(1413)", "Enter: the game opens the map on its zone: " .. tostring(m and m.macro))
		check(ns.Share.Line(rfk, "@dungeon rfk") == "Razorfen Kraul entrance |Hworldmap:1413|h[pin]|h", "sent: its name and a pin (rfk says nothing more): " .. tostring(ns.Share.Line(rfk, "@dungeon rfk")))
		check(ns.Share.Line(rfk, "@dungeon sort:distance") == "Nearby dungeon: Razorfen Kraul entrance |Hworldmap:1413|h[pin]|h", "nearby: " .. tostring(ns.Share.Line(rfk, "@dungeon sort:distance")))
		ns.db.easyMode = true
		UI:Open("nearest dungeon")
		local r = UI.Results()
		check(r[1] and r[1].name == "Wailing Caverns" and r[1].detail:find("^%d+ yd"), "Simple: nearest dungeon (you stand in the Barrens): " .. tostring(r[1] and r[1].name) .. " " .. tostring(r[1] and r[1].detail))
		check(ns.Easy.ToAdvanced("nearest raid") == "@raid sort:distance ", "Alt+`: nearest raid -> @raid sort:distance")
		UI:Hide(); FlushAll()
		C_Map.GetUserWaypointHyperlink = nil
		ns.Maps.Place = placeWas
		_G.LibQuestieDB.Object.Get = real
		QD.ResetForTests()
		UI:Hide(); FlushAll()
		ns.db.easyMode = easyWas
	end
	ns.db.easyMode = save.easy
	Fresh()
	I.ResetPlacesForTests()
	_G.Questie, _G.QuestieLoader, _G.LibQuestieDB, _G.C_Map = save.Q, save.L, save.Lib, save.map
	_G.C_TaxiMap, _G.C_MapExplorationInfo = save.taxi, save.x
	I.Setup(); FlushAll()
end
RestoreLists()

-- (1.13.1, QuestieDB's author's ask, Terminal's issue #1) QuestieDB 1.1.12 and later: the library asked for by name,
-- once, GetLibQuestieDB(6, "Terminal"); a refusal (nil and why) reads nothing, not the global either; an older
-- QuestieDB (no GetLibQuestieDB): its LibQuestieDB global as before
io.write("[QuestieDB: GetLibQuestieDB, contract 6]\n")
do
	local save = { get = rawget(_G, "GetLibQuestieDB"), lib = rawget(_G, "LibQuestieDB") }
	local function Lib() return { Quest = { Get = function() end }, Npc = { Get = function() end } } end
	local mine, global = Lib(), Lib()
	local asks = {}
	local ok, err = pcall(function()
		_G.LibQuestieDB = global
		_G.GetLibQuestieDB = function(contract, name) asks[#asks + 1] = tostring(contract) .. " " .. tostring(name) return mine end
		QD.ForgetLibrary(); QD.ResetForTests()
		check(QD.Lib() == mine and QD.Library() == mine, "GetLibQuestieDB's library, not the global")
		check(#asks == 1 and asks[1] == "6 Terminal", "asked once, for contract 6, by Terminal's name: " .. table.concat(asks, "; "))
		-- refused (a QuestieDB that no longer supports contract 6): nothing, and the global isn't read instead
		_G.GetLibQuestieDB = function(contract, name) asks[#asks + 1] = "refused" return nil, "update Terminal" end
		QD.ForgetLibrary(); QD.ResetForTests()
		check(QD.Library() == nil and QD.Lib() == nil and QD.Library() == nil, "refused: no library, not the global")
		check(#asks == 2, "a refusal is asked once (QuestieDB prints it): " .. #asks)
		check(QD.Refused() == "update Terminal", "(review 1.13.13) why it refused, for .integrations: " .. tostring(QD.Refused()))
		-- an error inside it: nothing either
		_G.GetLibQuestieDB = function() error("broken") end
		QD.ForgetLibrary(); QD.ResetForTests()
		check(QD.Library() == nil, "an error in GetLibQuestieDB: no library")
		-- a QuestieDB older than 1.1.12: its global
		_G.GetLibQuestieDB = nil
		QD.ForgetLibrary(); QD.ResetForTests()
		check(QD.Lib() == global, "no GetLibQuestieDB: the LibQuestieDB global")
	end)
	-- (1.14.1) its zone tables not where Terminal reads them: said once (places and distances were just gone, with no word
	-- why); while Questie is still starting, asked again instead
	local I, L = ns.Integrations, ns.L
	local was = { failed = I.failed, print = ns.Print, questie = rawget(_G, "Questie"), loader = rawget(_G, "QuestieLoader") }
	local ok2, err2 = pcall(function()
		local said, private = 0, nil
		ns.Print = function() said = said + 1 end
		I.failed = {}
		_G.GetLibQuestieDB, _G.Questie, _G.QuestieLoader = nil, nil, nil
		_G.LibQuestieDB = Lib()
		_G.LibQuestieDB.Support = { Get = function(name) return name == "ZoneDB" and { private = private } or nil end }
		local function Fresh() QD.ForgetLibrary(); QD.ResetForTests() end
		Fresh()
		check(QD.Zones() == nil and QD.UiMapOfArea(12) == nil and said == 1, "no zone tables: said, once: " .. said)
		local text = L["Places by name, and some distances and map pins, are unavailable."]
		check(I.FailedText("Questie"):find(text, 1, true), ".integrations says so too: " .. I.FailedText("Questie"))
		private = { areaIdToUiMapId = 5 }
		I.failed, said = {}, 0
		Fresh()
		check(QD.Zones() == nil and QD.Zones() == nil and said == 1, "the area table in another shape: said, once: " .. said)
		-- Questie there and still starting: not said, and read once it's ready
		_G.Questie, I.failed, said, private = { API = { isReady = false } }, {}, 0, nil
		Fresh()
		check(QD.Zones() == nil and said == 0, "Questie still starting: nothing said yet")
		private = { areaIdToUiMapId = "return { [12] = 1429 }" }
		check(QD.Zones() and QD.Zones().map[12] == 1429 and said == 0, "its tables come in: read then")
	end)
	I.failed, ns.Print, _G.Questie, _G.QuestieLoader = was.failed, was.print, was.questie, was.loader
	if not ok2 then check(false, "zone tables: " .. tostring(err2)) end
	_G.GetLibQuestieDB, _G.LibQuestieDB = save.get, save.lib
	QD.ForgetLibrary(); QD.ResetForTests()
	if not ok then check(false, "GetLibQuestieDB: " .. tostring(err)) end
end
