-- Attune (0.50.2, the player's ask: "integrate it ... class quests, keys, quest chains, all in there, consistently like
-- Questie and AtlasLoot"): @attune lists Attune's attunements, dungeon quest lines, keys and class quests with how far
-- along you are (Attune_DB's record); Enter opens Attune's window on one and points at it; "> steps" lists the steps,
-- "> attunement" the attunements a quest is a step of; Simple mode's questions.
local T = ...
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local I, AT = ns.Integrations, ns.Attune

local function Names(rows)
	local t = {}
	for i, e in ipairs(rows) do t[i] = tostring(e.name) end
	return table.concat(t, " | ")
end
local function drop(id)
	ns.providers[id] = nil
	for i = #ns.providerOrder, 1, -1 do if ns.providerOrder[i] == id then table.remove(ns.providerOrder, i) end end
	ns:AliasesChanged()
end

io.write("[attune: attunements, quest lines, keys and class quests from Attune]\n")
do
	local save = { lang = _G.AttuneLang, data = _G.Attune_Data, db = _G.Attune_DB, name = _G.UnitName, class = _G.UnitClass,
		faction = _G.UnitFactionGroup, level = _G.UnitLevel, slash = _G.SlashCmdList.Attune, easy = ns.db.easyMode,
		last = _G.AttuneLastViewed, show = ns.Highlight.Show }
	-- without Attune: no @attune, .integrations says so, the questions and the chains aren't Attune's
	check(not ns.providers.attune and ns:ResolveProvider("attune") == nil, "without Attune: no @attune")
	check(AT.Status() == ns.L["not found"], ".integrations: Attune not found: " .. tostring(AT.Status()))
	check(AT.Q.Question("my attunements") == nil and AT.Q.Question("how do i get into molten core") == nil,
		"without Attune: its questions aren't asked")
	check(ns.Pipes.Find("steps") == nil and ns.Pipes.Canonical("steps for molten core") == nil, "without Attune: no > steps")

	-- Attune's tables, as its files make them
	local lang = {
		DUNGEONS = "DUNGEONS", KEYS = "KEYS", RAIDS = "RAIDS", MISC = "MISC", CLASS_DRUID = "DRUID", CLASS_WARRIOR = "WARRIOR",
		["World of Warcraft"] = "World of Warcraft", ["Molten Core"] = "Molten Core", ["The Deadmines"] = "The Deadmines",
		["Onyxia's Lair"] = "Onyxia's Lair", Scholomance = "Scholomance", Naxxramas = "Naxxramas",
		["Q1_7848"] = "Attunement to the Core", ["Q2_7848"] = "Recover a Core Fragment.", ["I_18412"] = "Core Fragment",
		["Q1_168"] = "Collecting Memories", ["I_1894"] = "Miners' Union Card", ["Q1_65"] = "The Defias Brotherhood",
		["Q1_132"] = "The Defias Brotherhood, Part Two", ["Q1_5923"] = "Heeding the Call", ["Q1_5924"] = "Heeding the Call",
		["Q1_5921"] = "Moonglade", ["Q1_5537"] = "Skeleton Key", ["N1_1853"] = "Darkmaster Gandling", ["Q1_4182"] = "Dragonkin Menace",
		["Q1_1"] = "A Warrior's Training", ["Q1_901"] = "Dwarf One", ["Q1_902"] = "Dwarf Two", ["Q1_911"] = "Elf One",
		["Q1_912"] = "Elf Two", ["Q1_920"] = "Together",
	}
	_G.AttuneLang = setmetatable(lang, { __index = function(t, k) rawset(t, k, k) return k end }) -- (AceLocale's: the key back)
	local W = "World of Warcraft"
	local function A(id, name, group, faction, extra)
		local a = { ID = id, NAME = name, EXPAC = W, GROUP = group, FACTION = faction, ICON = "Interface\\Icons\\INV_Misc_Key_03",
			DESC = "Its rules.", GROUPSIZE = 5, LEVELS = "55" }
		for k, v in pairs(extra or {}) do a[k] = v end
		return a
	end
	local function S(aid, id, typ, wh, follows, stage, extra)
		local s = { ID_ATTUNE = aid, ID = id, TYPE = typ, STEP = "", LOCATION = "Blackrock Mountain", ID_WOWHEAD = wh,
			ICON = "Interface\\Icons\\inv_scroll_03", FOLLOWS = follows, STAGE = stage }
		for k, v in pairs(extra or {}) do s[k] = v end
		return s
	end
	_G.Attune_Data = {
		attunes = {
			A("170", "The Deadmines", "DUNGEONS", "Alliance", { LEVELS = "17-26" }),
			A("410", "Scholomance", "DUNGEONS", "Alliance"),
			A("5103", "Bear Form", "DRUID", "Alliance", { CLASS = "DRUID", GROUPSIZE = 1 }),
			A("5200", "A Warrior's Training", "WARRIOR", "Both", { CLASS = "WARRIOR", GROUPSIZE = 1 }),
			A("150", "Scholomance", "KEYS", "Alliance"),
			A("20", "Molten Core", "RAIDS", "Both", { GROUPSIZE = 40 }),
			A("30", "Onyxia's Lair", "RAIDS", "Horde", { GROUPSIZE = 40 }),
			A("40", "Onyxia's Lair", "RAIDS", "Alliance", { GROUPSIZE = 40 }),
			A("60", "Naxxramas", "RAIDS", "Both", { GROUPSIZE = 40, SHORT = "Necro" }),
			A("99", "Old Ways", "MISC", "Both", { DEPRECATED = 1 }),
		},
		steps = {
			S("20", "20", "Level", "55", "0", "1", { STEP = "Reach level 55", LOCATION = "" }),
			S("20", "30", "Pick Up", "7848", "20", "2"),
			S("20", "40", "Item", "18412", "30", "3", { LOCATION = "Blackrock Depths" }),
			S("20", "45", "Turn In", "7848", "40", "4"),
			S("20", "50", "End", "0", "45", "5", { STEP = "Attuned", LOCATION = "" }),
			-- the Deadmines: two lines, drawn side by side (stages), listed one after the other
			S("170", "10", "Level", "10", "0", "10", { STEP = "Reach level 10", LOCATION = "" }),
			S("170", "510", "Pick Up", "168", "10", "20", { LOCATION = "Stormwind City" }),
			S("170", "310", "Quest", "65", "10", "20", { LOCATION = "Westfall" }),
			S("170", "520", "Item", "1894", "510", "30", { LOCATION = "Westfall", COUNT = 4 }),
			S("170", "320", "Quest", "132", "310", "30", { LOCATION = "Redridge Mountains" }),
			S("170", "530", "Turn In", "168", "520", "40", { LOCATION = "Stormwind City" }),
			S("170", "540", "Spacer", "", "530", "50", { STEP = "Spacer", LOCATION = "" }),
			S("170", "600", "End", "0", "540&320", "60", { STEP = "Attuned", LOCATION = "" }),
			-- a class quest: the same quest for each race, either one
			S("5103", "10", "Level", "10", "0", "10", { STEP = "Reach level 10", LOCATION = "" }),
			S("5103", "20", "Quest", "5923", "10", "20", { LOCATION = "Teldrassil", OR = true }),
			S("5103", "21", "Quest", "5924", "10", "20", { LOCATION = "Teldrassil", OR = true }),
			S("5103", "30", "Quest", "5921", "21|20", "30", { LOCATION = "Moonglade" }),
			S("5103", "70", "End", "0", "30", "70", { LOCATION = "" }),
			S("5200", "10", "Quest", "1", "0", "10", { LOCATION = "Durotar" }),
			S("5200", "20", "End", "0", "10", "20", { LOCATION = "" }),
			S("150", "10", "Quest", "5537", "0", "10", { LOCATION = "Western Plaguelands" }),
			S("150", "20", "Kill", "1853", "10", "20", { LOCATION = "Scholomance" }),
			S("150", "30", "End", "0", "20", "30", { LOCATION = "" }),
			S("40", "10", "Quest", "4182", "0", "10", { LOCATION = "Burning Steppes" }),
			S("40", "20", "Attune", "20", "10", "20", { STEP = "Molten Core", LOCATION = "" }),
			S("40", "30", "End", "0", "20", "30", { LOCATION = "" }),
			S("410", "10", "Quest", "5537", "0", "10", { LOCATION = "Western Plaguelands" }),
			S("410", "20", "End", "0", "10", "20", { LOCATION = "" }),
			-- (retired, so not listed: its steps split by race, either branch leading on)
			S("99", "10", "Level", "10", "0", "10", { STEP = "Reach level 10", LOCATION = "" }),
			S("99", "20", "Quest", "901", "10", "20"), S("99", "30", "Quest", "902", "20", "30"),
			S("99", "21", "Quest", "911", "10", "20"), S("99", "31", "Quest", "912", "21", "30"),
			S("99", "40", "Quest", "920", "30|31", "40"), S("99", "50", "End", "0", "40", "50"),
		},
		quests = { [7848] = { 55, 5 } }, npcs = { [1853] = { "61", "Elite", "Undead" } },
		questGivers = { [7848] = { 1415, 50, 50, "Lothos Riftwaker" } },
	}
	_G.Attune_DB = { showDeprecatedAttunes = false, showAllClassQuests = false, toons = {
		["Tester Prime"] = { owner = 1, class = "WARRIOR", attuned = {},
			done = { ["20-20"] = 1, ["20-30"] = 1, ["170-10"] = 1, ["170-510"] = 1, ["170-310"] = 1, ["170-320"] = 1, ["5200-10"] = 1, ["5200-20"] = 1 } },
		["Tester Alt"] = { owner = 1, class = "DRUID", attuned = {},
			done = { ["20-20"] = 1, ["20-30"] = 1, ["20-40"] = 1, ["20-45"] = 1, ["20-50"] = 1 } },
		["Guildie Bob"] = { owner = 0, class = "MAGE", done = { ["20-50"] = 1 } },
	} }
	_G.UnitName = function() return "Tester", "Prime" end -- (WoW Forever: first and last names)
	_G.UnitClass = function() return "Warrior", "WARRIOR", 1 end
	_G.UnitFactionGroup = function() return "Alliance" end
	_G.UnitLevel = function() return 60 end
	-- Attune's window: /attune toggles it; the first time it's made, on AttuneLastViewed; its tree selects by path
	local selected, made = {}, 0
	local function Node(id) local n = T.Obj("Frame"); n.__name = "Attune_Node_" .. id; _G[n.__name] = n; return n end
	local function Draw(path)
		local aid = path:match("\001([^\001]+)$")
		for k in pairs(_G) do if type(k) == "string" and k:find("^Attune_Node_") then _G[k]:Hide() end end
		for _, s in ipairs(_G.Attune_Data.steps) do
			if s.ID_ATTUNE == aid then local n = _G["Attune_Node_" .. s.ID] or Node(s.ID); n:Show() end
		end
	end
	-- (AceGUI's TreeGroup: a pick unfolds the groups it's given as parts; a joined path, as Attune picks
	-- AttuneLastViewed, unfolds none)
	local tree = { type = "TreeGroup", buttons = {}, status = { groups = { ["World of Warcraft"] = true, ["World of Warcraft\001RAIDS"] = true } } }
	function tree.SelectByPath(self, ...)
		local parts = { ... }
		local path = table.concat(parts, "\001")
		for i = 1, #parts do self.status.groups[table.concat(parts, "\001", 1, i)] = true end
		selected[#selected + 1] = path
		self.status.selected = path -- (AceGUI's: the row picked)
		_G.AttuneLastViewed = path
		local b = T.Obj("Button"); b.uniquevalue = path; b:Show()
		self.buttons = { b }
		Draw(path)
	end
	_G.SlashCmdList.Attune = function(msg)
		local f = _G.Attune_MainFrame
		if f and f:IsShown() then f:Hide() return end
		if not f then
			made = made + 1
			f = T.Obj("Frame")
			f.obj = { children = { tree } }
			_G.Attune_MainFrame = f
			tree:SelectByPath(_G.AttuneLastViewed)
		end
		f:Show()
	end
	local shown
	ns.Highlight.Show = function(self, target, ...) shown = target return save.show(self, target, ...) end
	ns.db.easyMode = false
	AT.Forget(); AT.ForgetToon(); AT.Q.Forget()
	I.Setup(); FlushAll()

	local P = ns.providers.attune
	check(P and ns:ResolveProvider("attune") == P and ns:ResolveProvider("attunement") == P and ns:ResolveProvider("attunements") == P,
		"@attune, @attunement, @attunements")
	local res = UI:Search("@attune")
	-- what Attune lists for you: your faction's, your class's class quests, not the retired one; a key named as one
	check(Names(res) == "The Deadmines | Scholomance | A Warrior's Training | Scholomance key | Molten Core | Onyxia's Lair | Naxxramas",
		"Attune's list for an Alliance warrior, in its order: " .. Names(res))
	local function Row(name, rows)
		for _, e in ipairs(rows or res) do if e.name == name then return e end end
	end
	local mc = Row("Molten Core")
	-- how far along: the steps Attune saw you do (2 of 5), and the next one
	check(mc.detail == "Raid attunement  ·  Lv 55  ·  40%  ·  next: Core Fragment", "Molten Core's detail: " .. tostring(mc.detail))
	check(Row("A Warrior's Training").detail:find("done", 1, true) and Row("A Warrior's Training").icon:find("ReadyCheck", 1, true),
		"a finished class quest: done: " .. tostring(Row("A Warrior's Training").detail))
	check(Row("Naxxramas").detail:find("no steps yet", 1, true), "an attunement Attune has no steps for: said so: " .. Row("Naxxramas").detail)
	-- the Deadmines: the level, then one line's pick-up done, the other line finished: the card is next
	local dm = Row("The Deadmines")
	check(dm.detail:find("next: Miners' Union Card", 1, true), "the Deadmines' next step: " .. dm.detail)
	check(table.concat({ ns.Easy.Verbs(mc) }, "/") == "show in Attune/put in the chat box", "its verbs: " .. table.concat({ ns.Easy.Verbs(mc) }, "/"))
	check(mc.kindLabel:find("Attunement", 1, true), "labelled Attunement")

	-- the tooltip: the group, the rules, progress, the next steps, your alts
	local lines = {}
	local tip = setmetatable({}, { __index = function(_, k)
		if k == "SetText" or k == "AddLine" then return function(_, s) lines[#lines + 1] = tostring(s) end end
		if k == "AddDoubleLine" then return function(_, a, b) lines[#lines + 1] = tostring(a) .. " = " .. tostring(b) end end
		return function() end
	end })
	mc.tooltip(mc, tip)
	local text = table.concat(lines, "\n")
	check(text:find("Its rules.", 1, true) and text:find("Progress = 40% (2 of 5 steps)", 1, true) and text:find("get: Core Fragment", 1, true)
		and text:find("Tester Alt done", 1, true) and not text:find("Bob", 1, true) and text:find("Enter: show in Attune", 1, true),
		"Molten Core's tooltip (your alts, not your guild's): " .. text)

	-- Enter: Attune's window opens on it (the first time made on it), pointing at it in the tree
	shown = nil
	mc.activate(mc); FlushAll()
	check(made == 1 and _G.Attune_MainFrame:IsShown() and _G.AttuneLastViewed == "World of Warcraft\001RAIDS\00120", "Enter opens Attune on Molten Core")
	check(#selected == 1 and shown and shown.uniquevalue == _G.AttuneLastViewed, "the first open picks it once (its group unfolded), and it's pointed at")
	-- open: another one is picked in its tree (no toggling it shut)
	shown = nil
	dm.activate(dm); FlushAll()
	check(_G.Attune_MainFrame:IsShown() and selected[#selected] == "World of Warcraft\001DUNGEONS\001170" and shown and shown.uniquevalue == selected[#selected],
		"open already: the Deadmines picked and pointed at: " .. tostring(selected[#selected]))
	-- closed again: shown, then picked
	_G.Attune_MainFrame:Hide()
	mc.activate(mc); FlushAll()
	check(made == 1 and _G.Attune_MainFrame:IsShown() and selected[#selected]:find("\00120$"), "closed: opened again and Molten Core picked")
	-- its results page (no tree): back to the tree, which opens on it
	local toggled = 0
	_G.Attune_ToggleView = function() toggled = toggled + 1; _G.Attune_MainFrame.obj.children = { tree }; tree:SelectByPath(_G.AttuneLastViewed) end
	_G.Attune_MainFrame.obj.children = {}
	dm.activate(dm); FlushAll()
	check(toggled == 1 and selected[#selected]:find("\001170$"), "on its results page: back to the attunements, on the Deadmines")
	_G.Attune_ToggleView = nil
	-- (review, 0.50.2) made the first time on a group you folded: picked again by its parts, unfolding it
	_G.Attune_MainFrame, tree.status.groups, made = nil, {}, 0
	local before = #selected
	dm.activate(dm); FlushAll()
	check(made == 1 and #selected == before + 2 and tree.status.groups["World of Warcraft\001DUNGEONS"] and shown and shown.uniquevalue == selected[#selected],
		"a folded group: unfolded and pointed at: " .. (#selected - before))
	-- Shift+Enter: the chat box
	check(mc.shareLink(mc) == "Molten Core (Attune): 40%, next: Core Fragment", "Shift+Enter's words: " .. mc.shareLink(mc))
	check(mc.secondarySecure and mc.secondaryIsOpen == ns.ChatBoxNeverOpen, "Shift+Enter: the game opens the chat box")

	-- filters
	res = UI:Search("@attune is:raid")
	check(Names(res) == "Molten Core | Onyxia's Lair | Naxxramas", "is:raid: " .. Names(res))
	res = UI:Search("@attune is:key")
	check(Names(res) == "Scholomance key", "is:key: " .. Names(res))
	res = UI:Search("@attune is:done")
	check(Names(res) == "A Warrior's Training", "is:done: " .. Names(res))
	res = UI:Search("@attune is:todo is:raid")
	check(Names(res) == "Molten Core | Onyxia's Lair", "is:todo (Naxxramas has no steps): " .. Names(res))
	res = UI:Search("@attune is:class class:warrior")
	check(Names(res) == "A Warrior's Training", "is:class class:warrior: " .. Names(res))
	res = UI:Search("core fragment")
	check(Row("Molten Core", res) ~= nil, "a step's name finds its attunement: " .. Names(res))

	-- > steps: first to last, each line in turn; done and next said; the same quest for each race once
	res = UI:Search("molten core > steps")
	check(Names(res) == "Reach level 55 | Attunement to the Core | Core Fragment | Attunement to the Core", "Molten Core's steps: " .. Names(res))
	check(res[1].detail:find("^step 1 of 4") and res[1].detail:find("done", 1, true) and res[3].detail:find("next", 1, true)
		and res[2].detail:find("pick up", 1, true) and res[4].detail:find("turn in", 1, true), "each says its step: " .. res[3].detail)
	check(res[2].qid == 7848 and res[3].itemID == 18412, "a quest step carries its quest, an item step its item")
	-- (0.55.21, the player: "display them in order of 1, 2a, 2b, 2c, then 3a, 3b, 3c") by their numbers
	res = UI:Search("deadmines > steps")
	check(Names(res) == "Reach level 10 | Collecting Memories | The Defias Brotherhood | Miners' Union Card | The Defias Brotherhood, Part Two | Collecting Memories",
		"the Deadmines: by their numbers: " .. Names(res))
	check(res[4].detail:find("get 4", 1, true), "an item needed four times: " .. res[4].detail)
	-- (0.61.0, the player: "hitting enter on the recommended class quest suggestion should take me to that specific
	-- quest/attunement's steps") "what should i do"'s class quest: Enter lists that one's steps, in Simple mode too
	do
		local SG = ns.Suggest
		SG.Forget()
		local cq
		local mine = AT.Mine
		AT.Mine = function(rec) if rec.group == "class" then return 0 end return mine(rec) end -- (this one's done here: not yet)
		for _, r in ipairs(SG.Rows(true, 20)) do if r.suggestId == "classquest" then cq = r end end
		AT.Mine = mine
		check(cq and cq.name:find("A Warrior's Training", 1, true) and cq.searchText == "steps for a warrior's training",
			"the class quest suggested, its steps searched: " .. tostring(cq and cq.searchText))
		ns.db.easyMode = true; UI:EasyChanged()
		UI:Open(""); UI.results = { cq }; UI.sel = 1
		UI:Activate(); FlushAll()
		local got = UI.Results()
		check(UI.edit:GetText() == cq.searchText and #got > 0 and got[1].isStep, "Enter: its steps: " .. Names(got))
		UI:Hide(); FlushAll()
		ns.db.easyMode = false; UI:EasyChanged()
		SG.Forget()
	end
	-- (0.55.20, the player: "outline what the steps are") numbered by Attune's columns, each line its letter: the level 1,
	-- one line 2a 3a 4a, the other 2b 3b
	local labels = {}
	for i, e in ipairs(res) do labels[i] = e.detail:match("^step (%w+) of") or "?" end
	check(table.concat(labels, " ") == "1 2a 2b 3a 3b 4a" and res[1].detail:find("^step 1 of 4"),
		"the Deadmines' steps numbered by column and line: " .. table.concat(labels, " ") .. " / " .. res[1].detail)
	-- a side quest (one you come across inside, no quest before it): says so, no number; lines meeting: no letter
	local rec = { steps = {
		{ id = "10", type = "Level", step = { FOLLOWS = "0", STAGE = "10" } },
		{ id = "20", type = "Quest", step = { FOLLOWS = "10", STAGE = "20" } },
		{ id = "21", type = "Quest", step = { FOLLOWS = "10", STAGE = "20" } },
		{ id = "30", type = "Item", step = { FOLLOWS = "20", STAGE = "30" } },
		{ id = "40", type = "Turn In", step = { FOLLOWS = "30&21", STAGE = "40" } },
		{ id = "50", type = "Quest", step = { FOLLOWS = "0", STAGE = "40", SIDE = true }, side = true },
	} }
	AT.Number(rec)
	local got = {}
	for i, r in ipairs(rec.steps) do got[i] = r.label or (r.side and "side") or "?" end
	check(table.concat(got, " ") == "1 2a 2b 3a 4 side" and rec.stages == 4, "lines, a meeting, a side quest: " .. table.concat(got, " "))
	-- Enter on a step: Attune on its attunement, pointing at the step's box
	shown = nil
	res[4].activate(res[4]); FlushAll()
	check(selected[#selected]:find("\001170$") and shown == _G.Attune_Node_520, "Enter on a step: its box pointed at")

	-- (0.56.6, the player: "Attune has changed its layout") Attune 16001-32
	do
		-- a step's box below the chart's fold: scrolled into view (its AceGUI ScrollFrame, right of the list)
		local set
		local sf = T.Obj("Frame")
		sf.GetHeight = function() return 300 end; sf.GetTop = function() return 500 end; sf.GetBottom = function() return 200 end
		sf.GetEffectiveScale = function() return 1 end
		local content = T.Obj("Frame")
		content.GetHeight = function() return 1000 end; content.GetTop = function() return 500 end
		local scroll = { type = "ScrollFrame", scrollframe = sf, content = content, scrollbar = { SetValue = function(_, v) set = v end } }
		tree.children = { { type = "SimpleGroup", children = { scroll } } }
		local node = _G.Attune_Node_520
		node.GetTop = function() return 100 end; node.GetBottom = function() return 52 end
		node.GetEffectiveScale = function() return 1 end
		res[4].activate(res[4]); FlushAll()
		check(set and math.abs(set - 1000 * 300 / 700) < 0.01 and shown == node, "a step out of view: the chart scrolled to it (a third down): " .. tostring(set))
		set = nil
		node.GetTop = function() return 400 end; node.GetBottom = function() return 352 end
		res[4].activate(res[4]); FlushAll()
		check(set == nil, "in view already: not scrolled")
		-- (release review) off to the side, cut off by the chart's edge: not pointed at outside the window; said
		sf.GetLeft = function() return 100 end; sf.GetRight = function() return 400 end
		node.GetLeft = function() return 420 end; node.GetRight = function() return 480 end
		local printWas, said = ns.Print, nil
		ns.Print = function(_, m) said = m end
		shown = nil
		res[4].activate(res[4]); FlushAll()
		ns.Print = printWas
		check(shown == nil and said and said:find("off to the side", 1, true), "a step off to the side: said, not pointed at: " .. tostring(said))
		node.GetLeft = function() return 200 end; node.GetRight = function() return 260 end
		res[4].activate(res[4]); FlushAll()
		check(shown == node, "inside the chart's edges: pointed at")
		tree.children = nil
		node.GetTop, node.GetBottom, node.GetEffectiveScale, node.GetLeft, node.GetRight = nil, nil, nil, nil, nil
		-- its own path (a finished one in its "Archived" group) and its last viewed kept per character
		local W = "World of Warcraft"
		local lastSet
		_G.Attune_PathForAttune = function(id) if id == "20" then return W .. "\001Archived\00120" end return nil end
		_G.Attune_SetLastViewed = function(p) lastSet = p end
		mc.activate(mc); FlushAll()
		check(lastSet == W .. "\001Archived\00120" and selected[#selected] == W .. "\001Archived\00120",
			"Molten Core, finished: opened in Attune's Archived group, its last viewed set its way: " .. tostring(selected[#selected]))
		-- its icon view: the attunement's icon pointed at
		local holder = T.Obj("Frame"); holder:Show()
		local icon = T.Obj("Button"); icon.id = "170"; icon:Show()
		local other = T.Obj("Button"); other.id = "20"; other:Show()
		holder.icons = { other, icon }
		tree.attuneIconHolder = holder
		shown = nil
		dm.activate(dm); FlushAll()
		check(shown == icon, "Attune's icon view: the Deadmines' icon pointed at")
		tree.attuneIconHolder = nil
		_G.Attune_PathForAttune, _G.Attune_SetLastViewed = nil, nil
		-- the numbers as its chart reads: letters left to right (a row's lowest step drawn on the right), a split's branches
		-- lines of their own, a line alone in its rows no letter, never one label twice in a row
		local rec = { steps = {
			{ id = "10", type = "Level", step = { FOLLOWS = "0", STAGE = "10" } },
			{ id = "20", type = "Quest", x = 90, step = { FOLLOWS = "10", STAGE = "20" } },
			{ id = "21", type = "Quest", x = -90, step = { FOLLOWS = "10", STAGE = "20" } },
			{ id = "30", type = "Quest", x = 90, step = { FOLLOWS = "20", STAGE = "30" } },
			{ id = "31", type = "Quest", x = -90, step = { FOLLOWS = "21", STAGE = "30" } },
			{ id = "40", type = "Quest", x = 0, step = { FOLLOWS = "30&31", STAGE = "40" } },
			{ id = "50", type = "Quest", x = 90, step = { FOLLOWS = "40", STAGE = "50" } },
			{ id = "51", type = "Quest", x = -90, step = { FOLLOWS = "40", STAGE = "50" } },
			{ id = "60", type = "Quest", x = 0, step = { FOLLOWS = "50&51", STAGE = "60" } },
			{ id = "61", type = "Quest", x = 180, step = { FOLLOWS = "50&51", STAGE = "60" } },
		} }
		AT.Number(rec)
		local got = {}
		for i, r in ipairs(rec.steps) do got[i] = r.label end
		check(table.concat(got, " ") == "1 2b 2a 3b 3a 4 5d 5c 6e 6f", "left to right, a split's branches, meetings: " .. table.concat(got, " "))
		-- found by its short name (Attune's icon caption)
		local nx = UI:Search("@attune necro")
		check(nx[1] and nx[1].name == "Naxxramas", "@attune necro: Naxxramas, by Attune's short name: " .. tostring(nx[1] and nx[1].name))
		-- a side quest: named by Attune's box for them
		local side = AT.STEP_LAZY.detail({ stepRec = { side = true, type = "Quest", aid = "170", id = "999", step = {}, where = "The Deadmines" } })
		check(side:find(ns.L["side quest, %s"]:format("inside the dungeon"), 1, true), "a side quest: in Attune's Inside the dungeon box: " .. side)
		-- Attune's chart: each row by ID from the right
		local xs = AT.Columns({ { ID = "10", STAGE = "1" }, { ID = "30", STAGE = "2" }, { ID = "20", STAGE = "2" },
			{ ID = "40", STAGE = "2", HALFSIZE = true }, { ID = "99", STAGE = "2", SIDE = true } })
		local byId = {}
		for st, x in pairs(xs) do byId[st.ID] = x end
		check(byId["10"] == 0 and byId["20"] > byId["30"] and byId["30"] > byId["40"] and byId["99"] == nil,
			"Attune's chart: the lowest ID on the right, a side quest in its own box: " .. tostring(byId["20"]) .. " " .. tostring(byId["40"]))
	end
	-- the bar's Sort "Line by line" (sort:line): each line in turn, as Attune's tree reads
	local was = ns.db.easyMode
	ns.db.easyMode = false; UI:EasyChanged()
	local byLine = UI:Search("deadmines > steps sort:line")
	check(Names(byLine) == "Reach level 10 | Collecting Memories | Miners' Union Card | Collecting Memories | The Defias Brotherhood | The Defias Brotherhood, Part Two",
		"sort:line: each line in turn: " .. Names(byLine))
	ns.db.easyMode = true; UI:EasyChanged()
	UI:Open(""); UI:SetQuery("steps for the deadmines", 23); FlushAll()
	local offered
	for _, o in ipairs(ns.Bar.Options("sort")) do if o.id == "line" then offered = true end end
	check(offered, "the bar's Sort offers Line by line for the steps")
	check(ns.QuestionToAdvanced("deadmines > steps sort:line"):find("steps sort:line", 1, true), "Alt+` keeps a chain's sort after it: " .. tostring(ns.QuestionToAdvanced("deadmines > steps sort:line")))
	ns.Bar.Pick("sort", "line"); FlushAll()
	local shownNames = {}
	for _, e in ipairs(UI.Results()) do if ns.Bar.Real(e) then shownNames[#shownNames + 1] = tostring(e.name) end end
	check(table.concat(shownNames, " | ") == Names(byLine), "picked on the bar: line by line: " .. table.concat(shownNames, " | "))
	UI:Hide(); FlushAll()
	ns.db.easyMode = was; UI:EasyChanged()
	check(table.concat({ ns.Easy.Verbs(res[3]) }, "/") == "show in Attune/put in the chat box", "a step's verbs")
	-- a step that's another attunement: that one's steps, and Enter opens it
	res = UI:Search("@attune onyxia > steps")
	check(Names(res) == "Dragonkin Menace | Molten Core", "Onyxia's: a quest, then Molten Core: " .. Names(res))
	local link = res[2]
	link.activate(link); FlushAll()
	check(selected[#selected]:find("\00120$"), "Enter on the Molten Core step opens Molten Core")
	-- the quest step's tooltip: Attune's objective and giver
	lines = {}
	res = UI:Search("molten core > steps")
	res[2].tooltip(res[2], tip)
	text = table.concat(lines, "\n")
	check(text:find("Recover a Core Fragment.", 1, true) and text:find("Lothos Riftwaker", 1, true) and text:find("Step 2 of 4 of Molten Core (Attune)", 1, true),
		"a quest step's tooltip: " .. text)
	-- (0.55.20) a line's step: its number and letter, and what the letter means
	lines = {}
	res = UI:Search("deadmines > steps")
	res[2].tooltip(res[2], tip)
	text = table.concat(lines, "\n")
	check(text:find("Step 2a of 4 of The Deadmines (Attune)", 1, true) and text:find("The letter is its line of quests", 1, true),
		"a line's step's tooltip: " .. text)

	-- (review, 0.50.2) a chain split by race: each branch whole, then what either leads to
	local split = {}
	for i, r in ipairs(AT.Index().byId["99"].steps) do split[i] = r.title end
	check(table.concat(split, ",") == "Reach level 10,Dwarf One,Dwarf Two,Elf One,Elf Two,Together", "branches in turn: " .. table.concat(split, ","))
	-- the next step: one your race can take first (the other branch's after it)
	local QR, forYou = ns.QuestRewards, ns.QuestRewards.ForYou
	QR.ForYou = function(q) return q ~= 901 end
	local nx = AT.NextSteps(AT.Index().byId["99"])
	check(nx[1] and nx[1].title == "Elf One" and nx[2] and nx[2].title == "Dwarf One", "next: yours first: " .. tostring(nx[1] and nx[1].title))
	QR.ForYou = forYou
	-- the level a quest needs isn't its level
	check(not text:find("Level 55", 1, true), "a quest step's tooltip doesn't call the level it needs its level")
	-- an alt Attune hasn't seen the class of: no progress on a class quest
	check(AT.Progress(AT.Index().byId["5200"], { class = "UNKNOWN", done = { ["5200-10"] = 1 } }, false) == nil, "an alt of unknown class: no class quest progress")
	-- UnitName without the second part: the one record starting with the first name
	AT.ForgetToon()
	_G.UnitName = function() return "Guildie" end
	check(select(2, AT.MyToon()) == "Guildie Bob", "UnitName's first name alone: the record that starts with it")
	_G.UnitName = function() return "Tester" end
	AT.ForgetToon()
	check(AT.MyToon() == nil, "two records start with it: none taken")
	-- (review, 0.53.6) both names, no record of them yet: not an alt's with the same first name
	_G.UnitName = function() return "Guildie", "Newcomer" end
	AT.ForgetToon()
	check(AT.MyToon() == nil, "both names and no record of them: not the record of another Guildie")
	_G.UnitName = function() return "Tester", "Prime" end
	AT.ForgetToon()

	-- > attunement: the attunements a quest is a step of
	res = UI:Search("molten core > steps > attunement")
	check(Names(res) == "Molten Core", "a step's attunement: " .. Names(res))
	check(ns.Pipes.Find("steps") == "steps" and ns.Pipes.Find("attunement") == "attunement", "the links are there with Attune")
	-- (review, 0.50.2) from a name typed: a quest, an item or an NPC that's a step
	res = UI:Search("attunement to the core > attunement")
	check(Names(res) == "Molten Core", "a quest's name > attunement: " .. Names(res))
	res = UI:Search("darkmaster gandling > attunement")
	check(Names(res) == "Scholomance key", "an NPC's name > attunement: " .. Names(res))

	-- Simple mode
	ns.db.easyMode = true
	local function Open(s)
		UI:Hide(); FlushAll()
		UI:Open(s); FlushAll()
		return UI.Results(), tostring(UI.status:GetText())
	end
	local rows, foot = Open("my attunements")
	check(#rows == 7 and foot:find("Attunements", 1, true) and foot:find("1 of 7 done", 1, true), "my attunements: " .. Names(rows) .. " / " .. foot)
	rows, foot = Open("raid attunements")
	check(Names(rows) == "Molten Core | Onyxia's Lair | Naxxramas" and foot:find("Raid attunements", 1, true), "raid attunements: " .. Names(rows))
	rows = Open("am i attuned to mc")
	check(Names(rows) == "Molten Core", "am i attuned to mc (shorthand): " .. Names(rows))
	rows = Open("dungeon keys")
	check(Names(rows) == "Scholomance key", "dungeon keys: " .. Names(rows))
	rows = Open("class quests")
	check(Names(rows) == "A Warrior's Training", "class quests: yours: " .. Names(rows))
	rows = Open("druid class quests")
	check(#rows == 1 and rows[1].noActivate and rows[1].name:find("your class", 1, true), "another class's: said why there's none: " .. Names(rows))
	rows = Open("attunements to do")
	check(Names(rows) == "The Deadmines | Scholomance | Scholomance key | Molten Core | Onyxia's Lair", "attunements to do: " .. Names(rows))
	rows, foot = Open("how do i get into molten core")
	check(Names(rows) == "Reach level 55 | Attunement to the Core | Core Fragment | Attunement to the Core", "how do i get into molten core: its steps: " .. Names(rows))
	check(foot:find("Steps for", 1, true), "the footer says so: " .. foot)
	rows = Open("how do i get into scholomance")
	check(#rows == 2 and rows[1].name == "Skeleton Key" and rows[2].name == "Darkmaster Gandling", "getting into Scholomance: the key's steps: " .. Names(rows))
	rows = Open("steps for the deadmines")
	check(#rows == 6, "steps for the deadmines: " .. Names(rows))
	-- not Attune's: a place without an attunement, keys alone, a quest search
	check(AT.Q.Question("how do i get into deadmines") == nil and AT.Q.Question("how do i get into stormwind") == nil
		and AT.Q.Question("keys") == nil and AT.Q.Question("warlock quests") == nil and AT.Q.Question("deadmines quests") == nil,
		"not Attune's questions")
	check(AT.Q.Question("attunement to the core") == nil and AT.Q.Question("attunement to th") == nil,
		"a quest's name is a search, not the question, while it's typed too")
	-- (review, 0.50.2) other questions' words, and the addon's own name: not Attune's list
	for _, s in ipairs({ "what dungeon quests should i do", "dungeon quests for my level", "dungeon quests to share", "grey dungeon quests",
		"dungeon quests to drop", "attune settings", "attune options", "attune" }) do
		check(AT.Q.Question(s) == nil, s .. ": not Attune's list")
	end
	check(AT.Q.Question("dungeon quests") and AT.Q.Question("dungeon quests").group == "dungeon", "dungeon quests: Attune's")
	-- Alt+`: the same as Advanced syntax
	check(ns.Easy.ToAdvanced("raid attunements") == "@attune is:raid sort:list ", "Alt+`: " .. ns.Easy.ToAdvanced("raid attunements"))
	-- (0.63.7, review) an attunement named: kept as said (a search's words would take others whose steps say them)
	check(ns.Easy.ToAdvanced("molten core attunement") == "molten core attunement ", "Alt+` of one named: " .. ns.Easy.ToAdvanced("molten core attunement"))
	check(ns.Easy.ToAdvanced("how do i get into mc") == "Molten Core > steps ", "Alt+` of the steps: " .. ns.Easy.ToAdvanced("how do i get into mc"))
	check(ns.Easy.ToAdvanced("warrior class quests i need") == "@attune is:class is:todo class:warrior sort:list ",
		"Alt+`: " .. ns.Easy.ToAdvanced("warrior class quests i need"))
	UI:Hide(); FlushAll()
	ns.db.easyMode = false

	-- Attune's option for every class's class quests: they're listed too
	_G.Attune_DB.showAllClassQuests = true
	P._dirty = true
	res = UI:Search("@attune is:class")
	local bear = Row("Bear Form (DRUID)", res)
	check(Names(res) == "Bear Form (DRUID) | A Warrior's Training" and bear and (bear.detail:find("Druid", 1, true) or bear.detail:find("DRUID", 1, true)) ~= nil
		and not bear.detail:find("%%"),
		"every class's with Attune's option, another class's said: " .. Names(res) .. " / " .. tostring(Row("Bear Form", res) and Row("Bear Form", res).detail))
	res = UI:Search("bear form > steps")
	check(Names(res) == "Reach level 10 | Heeding the Call | Moonglade", "the same quest for each race once: " .. Names(res))
	_G.Attune_DB.showAllClassQuests = false
	P._dirty = true

	check(AT.Status():find("7 attunements", 1, true) and AT.Status():find("1 done", 1, true), ".integrations: " .. AT.Status())

	-- (review, 0.53.6) a step named "Quest #id" while Questie wasn't ready: named again once it is
	do
		local QD = ns.QuestieData
		local readyWas, onReadyWas, dbWas, title168 = QD.Ready, QD.OnReady, QD.DB, lang["Q1_168"]
		local later
		QD.Ready = function() return false end
		QD.OnReady = function(fn) later = fn end
		QD.DB = function() return nil end
		lang["Q1_168"] = nil
		local function Title()
			for _, rec in ipairs(AT.Index().list) do
				for _, r in ipairs(rec.steps) do for _, q in ipairs(r.qids or {}) do if q == 168 then return r.title end end end
			end
		end
		AT.Forget()
		local before = Title()
		lang["Q1_168"] = title168
		QD.Ready = readyWas
		if later then later() end
		check(before == ns.L["Quest #%d"]:format(168) and Title() == "Collecting Memories",
			"named again once Questie is ready: " .. tostring(before) .. " -> " .. tostring(Title()))
		QD.OnReady, QD.DB = onReadyWas, dbWas
	end

	-- (review) a step a race can't do (NORACE: Undead and the Scarlet Monastery's Compendium of the Fallen) isn't counted
	-- or offered for that race, its own or an alt's as Attune recorded it (Attune_StepShownForRace: 16001-51's showPatchStep
	-- is its own local); FOLLOW steps are left out of the count, as Attune leaves them out of its totals
	do
		local raceWas, shownWas = _G.UnitRace, _G.Attune_StepShownForRace
		local D = _G.Attune_Data
		local nA, nS = #D.attunes, #D.steps
		D.attunes[nA + 1] = A("500", "Scarlet Monastery", "DUNGEONS", "Both", { LEVELS = "30-40" })
		D.steps[nS + 1] = S("500", "10", "Level", "30", "0", "10", { STEP = "Reach level 30", LOCATION = "" })
		D.steps[nS + 2] = S("500", "20", "Quest", "1050", "10", "20", { STEP = "Mythology of the Titans" })
		D.steps[nS + 3] = S("500", "30", "Quest", "1048", "10", "20", { STEP = "Compendium of the Fallen", NORACE = "Scourge" })
		D.steps[nS + 4] = S("500", "35", "Quest", "1051", "20", "30", { STEP = "Down the Scarlet Path", FOLLOW = true })
		D.steps[nS + 5] = S("500", "40", "End", "0", "20&30", "40", { STEP = "Attuned", LOCATION = "" })
		lang["Q1_1050"], lang["Q1_1048"], lang["Q1_1051"] = "Mythology of the Titans", "Compendium of the Fallen", "Down the Scarlet Path"
		_G.Attune_StepShownForRace = function(s, race)
			if s.VALIDFROM ~= nil or s.VALIDTO ~= nil then return false end
			return not (race and s.NORACE == race)
		end
		_G.UnitRace = function() return "Undead", "Scourge", 5 end
		local toons = _G.Attune_DB.toons
		local myDone, altDone, altRace = toons["Tester Prime"].done, toons["Tester Alt"].done, toons["Tester Alt"].race
		myDone["500-10"], myDone["500-20"] = 1, 1
		altDone["500-10"], altDone["500-20"] = 1, 1
		toons["Tester Alt"].race = "Human"
		AT.Forget(); AT.ForgetToon()
		local sm = AT.Index().byId["500"]
		local pct, n, of = AT.Mine(sm)
		check(pct == 66 and n == 2 and of == 3, "Undead: the Compendium and the FOLLOW step not counted (2 of 3): " .. tostring(pct) .. " " .. tostring(n) .. "/" .. tostring(of))
		local nx = {}
		for _, r in ipairs(AT.NextSteps(sm)) do nx[#nx + 1] = r.title end
		check(not table.concat(nx, ","):find("Compendium", 1, true) and table.concat(nx, ",") == "Down the Scarlet Path",
			"Undead: the Compendium isn't a next step: " .. table.concat(nx, ","))
		local comp
		for _, r in ipairs(sm.steps) do if r.title == "Compendium of the Fallen" then comp = r end end
		check(comp and AT.StepState(comp) == nil, "...nor said to be next in its steps")
		pct, n, of = AT.Progress(sm, toons["Tester Alt"], false)
		check(pct == 50 and n == 2 and of == 4, "a Human alt (Attune's record of its race): the Compendium counted (2 of 4): " .. tostring(pct) .. " " .. tostring(n) .. "/" .. tostring(of))
		D.attunes[nA + 1] = nil
		for i = nS + 5, nS + 1, -1 do D.steps[i] = nil end
		myDone["500-10"], myDone["500-20"], altDone["500-10"], altDone["500-20"] = nil, nil, nil, nil
		toons["Tester Alt"].race = altRace
		lang["Q1_1050"], lang["Q1_1048"], lang["Q1_1051"] = nil, nil, nil
		_G.UnitRace, _G.Attune_StepShownForRace = raceWas, shownWas
		AT.Forget(); AT.ForgetToon()
		P._dirty = true
	end

	-- (1.14.12) read ahead a few milliseconds a frame, not in one go; asked meanwhile, what's left at once
	do
		local function Said()
			local t = {}
			for _, rec in ipairs(AT.Index().list) do
				t[#t + 1] = rec.id .. ":" .. rec.order .. ":" .. #rec.keys
				for _, r in ipairs(rec.steps) do t[#t + 1] = r.id .. r.title .. tostring(r.order) end
			end
			return table.concat(t, "|")
		end
		FlushAll()
		AT.Forget(); AT.Q.Forget()
		local want = Said()
		local clock, ms, bg, build = _G.debugprofilestop, 0, ns.background, AT.Number
		local made = 0 -- (attunements made: each is numbered once)
		AT.Number = function(rec) made = made + 1 return build(rec) end
		_G.debugprofilestop = function() ms = ms + 3 return ms end
		AT.Forget(); AT.Q.Forget()
		AT.Warm()
		local first, most, frames, was = made, 0, 0, made
		while (ns.background or 0) > (bg or 0) and frames < 2000 do
			T.Flush()
			frames = frames + 1
			most, was = math.max(most, made - was), made
		end
		local all = made
		check(first == 0 and all >= 7 and most <= 2 and frames > all, "read a few a frame: " .. first .. ", " .. all .. " in " .. frames .. " frames, at most " .. most .. " in one")
		check(Said() == want and made == all, "the same attunements and steps, not made again when asked")
		check(AT.Q.NamesStep("attunement to th") == AT.Q.NamesStep("attunement to the") and not AT.Q.NamesStep("nothing of it"), "their names with them")
		-- asked half way
		made = 0
		AT.Forget(); AT.Q.Forget()
		AT.Warm()
		for _ = 1, 4000 do if made >= 2 then break end T.Flush() end
		check(made >= 2 and made < all and Said() == want and made == all, "asked half way: the rest made then, none twice: " .. made .. " / " .. all)
		FlushAll()
		check(made == all and Said() == want, "...and the read-ahead left with nothing to do: " .. made)
		AT.Number, _G.debugprofilestop, ns.background = build, clock, bg
		AT.Forget(); AT.Q.Forget()
	end

	-- put back: Attune gone
	drop("attune")
	I.attune.on = false
	AT.Forget(); AT.ForgetToon(); AT.Q.Forget()
	_G.AttuneLang, _G.Attune_Data, _G.Attune_DB = save.lang, save.data, save.db
	_G.UnitName, _G.UnitClass, _G.UnitFactionGroup, _G.UnitLevel = save.name, save.class, save.faction, save.level
	_G.SlashCmdList.Attune, _G.AttuneLastViewed, _G.Attune_MainFrame = save.slash, save.last, nil
	for k in pairs(_G) do if type(k) == "string" and k:find("^Attune_Node_") then _G[k] = nil end end
	ns.Highlight.Show = save.show
	ns.db.easyMode = save.easy
	ns.Pipes.ClearSteps()
end
