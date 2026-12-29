-- Providers review fixes: secret text, game-pressed panels and slash lines, no clicks inside Blizzard's
-- windows, reagent-name events, aliases, the shared helpers (Util.lua).
local T = ...
local ns, UI, F, S, check, log, logHas, key, names, Obj, FlushAll = T.ns, T.UI, T.F, T.S, T.check, T.log, T.logHas, T.key, T.names, T.Obj, T.FlushAll
local P = ns.Professions

local function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end

io.write("[util helpers]\n")
do
	local a, b, c, d, e, f, g, h, i, j, k = ns.Safe(function() return 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 end)
	check(a == 1 and h == 8 and k == 11, "ns.Safe hands back every result (a mount's info has eleven)")
	check(ns.Safe(nil) == nil and ns.Safe(function() error("x") end) == nil and select("#", ns.Safe(error, "x")) == 0, "ns.Safe: nothing from a missing or failing function")
	check(ns.Str("") == nil and ns.Str(3) == nil and ns.Str("a") == "a" and ns.Num("3") == nil and ns.Num(3) == 3, "ns.Str / ns.Num")
	check(ns.QualityHex(4) == "|cffa335ee" and ns.QualityHex(nil) == nil, "ns.QualityHex")
	check(ns.Never() == false, "ns.Never")
	local named, unnamed = Obj("Frame"), Obj("Frame")
	named.GetName = function() return "NamedFrame" end
	unnamed.GetName = function() return nil end
	check(ns.FrameName(named) == "NamedFrame" and ns.FrameName(unnamed) == nil and ns.FrameName(nil) == nil and ns.FrameName({}) == nil,
		"ns.FrameName: a string name, else nil, never an error")
	local fs = function(t) return { GetObjectType = function() return "FontString" end, GetText = function() return t end } end
	local tex = { GetObjectType = function() return "Texture" end, GetText = function() return "no" end }
	local row = { GetText = function() return "Own" end, GetRegions = function() return fs("A"), tex, fs(nil), fs("B") end }
	check(table.concat(ns.FrameTexts(row), ",") == "Own,A,B", "ns.FrameTexts: own text, then the FontStrings' (" .. table.concat(ns.FrameTexts(row), ",") .. ")")
	check(table.concat(ns.FrameTexts({ GetText = function() error("x") end, GetRegions = function() return fs("C") end }), ",") == "C",
		"ns.FrameTexts: a failing GetText is skipped")
	-- a list with collapsed headers: expanded for the read, collapsed again last first
	local rows = { { name = "A", header = true, collapsed = true }, { name = "a1" }, { name = "B", header = true, collapsed = false }, { name = "b1" } }
	local ops = {}
	local api = {
		count = function() return #rows end,
		row = function(i) return rows[i] end,
		collapsed = function(r) return r.collapsed end,
		expand = function(i) ops[#ops + 1] = "expand " .. rows[i].name; rows[i].collapsed = false end,
		collapse = function(i) ops[#ops + 1] = "collapse " .. rows[i].name; rows[i].collapsed = true end,
	}
	local got = ns.ReadExpanded(api, 100)
	check(#got == 4 and got[2].name == "a1" and table.concat(ops, ", ") == "expand A, collapse A" and rows[1].collapsed == true,
		"ns.ReadExpanded: every row read, the headers it opened closed again: " .. table.concat(ops, ", "))
	-- a row not scrolled into view: scrolled once, found on the second look
	local frame, scrolls, found, shown = Obj("Frame"), 0, false, nil
	frame.shown = true
	local box = { ScrollToElementDataByPredicate = function(_, pred)
		scrolls = scrolls + 1
		if pred({ GetData = function() return { setID = 7 } end }) then found = true end
	end }
	ns.PointAtRow({
		frame = function() return frame end,
		find = function() return found and frame or nil end,
		scroll = function() return ns.ScrollBoxTo(box, function(d) return d.setID == 7 end) end,
		show = function(row) shown = row end,
	})
	FlushAll()
	check(scrolls == 1 and shown == frame, "ns.PointAtRow: scrolls once to the row, then points at it")
	check(ns.ScrollBoxTo(nil, function() return true end) == false, "no box: nothing to scroll")
end

io.write("[secret text]\n")
do
	local SECRET = {}
	_G.issecretvalue = function(v) return v == SECRET end
	local saveNum, saveInfo, saveText = C_QuestLog.GetNumQuestLogEntries, C_QuestLog.GetInfo, _G.GetQuestLogQuestText
	local quests = {
		{ title = "Elwynn Forest", isHeader = true },
		{ title = "Wolves Across the Border", questID = 33, level = 5 },
		{ title = SECRET, questID = 34, level = 5 },
		{ title = "Hidden Words", questID = 35, level = 5 },
	}
	C_QuestLog.GetNumQuestLogEntries = function() return #quests end
	C_QuestLog.GetInfo = function(i) return quests[i] end
	_G.GetQuestLogQuestText = function(i) if i == 4 then return SECRET, "Slay." end return "The wolves have been threatening the farmers.", "Slay the wolves." end
	ns.providers.quests._dirty = true
	local q = names(ns:GetEntries(ns.providers.quests))
	check(q["Wolves Across the Border"] and q["Hidden Words"] and count(q) == 2, "a quest whose title is a secret value is left out; the others stay")
	check(q["Hidden Words"] and not q["Hidden Words"]._ltext:find("secret", 1, true) and q["Hidden Words"].desc == nil, "a secret description isn't read")
	C_QuestLog.GetNumQuestLogEntries, C_QuestLog.GetInfo, _G.GetQuestLogQuestText = saveNum, saveInfo, saveText
	ns.providers.quests._dirty = true
	-- a bag item whose name is secret (and no link to read it from) is skipped, not an error
	local saveSlots, saveItem = C_Container.GetContainerNumSlots, C_Container.GetContainerItemInfo
	C_Container.GetContainerNumSlots = function(b) return b == 0 and 2 or 0 end
	C_Container.GetContainerItemInfo = function(b, s)
		if b ~= 0 then return nil end
		if s == 1 then return { itemID = 6948, itemName = "Hearthstone", stackCount = 1, quality = 1 } end
		return { itemID = 4242, itemName = SECRET, stackCount = 1, quality = 1 }
	end
	ns.providers.items._dirty = true
	local it = names(ns:GetEntries(ns.providers.items))
	check(it["Hearthstone"] and not ns.providers.items._warned, "the items still index with a secret name among them")
	local secretRow = false
	for _, e in ipairs(ns:GetEntries(ns.providers.items)) do if e.itemID == 4242 then secretRow = true end end
	check(not secretRow, "the item with the secret name is left out")
	C_Container.GetContainerNumSlots, C_Container.GetContainerItemInfo = saveSlots, saveItem
	_G.issecretvalue = nil
	ns.providers.items._dirty = true
end

io.write("[quest index from the quest rows]\n")
do
	-- the quest items index reads the Quest Log rows, not the log again on every bag event
	local saveInfo = C_QuestLog.GetInfo
	local reads = 0
	C_QuestLog.GetInfo = function(i) reads = reads + 1; return saveInfo(i) end
	ns.providers.quests._dirty = true
	ns:GetEntries(ns.providers.quests) -- (the rows are up to date)
	reads = 0
	ns.providers.items._dirty = true
	ns:GetEntries(ns.providers.items)
	check(reads == 0, "indexing your bags doesn't read the quest log again (" .. reads .. " reads)")
	check(names(ns:GetEntries(ns.providers.quests))["Wolves Across the Border"].objectives[1][1] == "Kill 10 Timber Wolves", "quest rows keep their objectives for it")
	C_QuestLog.GetInfo = saveInfo
end

io.write("[panels pressed by the game]\n")
do
	_G.BINDING_NAME_TOGGLEWORLDMAP = "Toggle World Map"
	_G.BINDING_NAME_OPENALLBAGS = "Open All Bags"
	ns.providers.panels._dirty = true
	local pn = {}
	for _, e in ipairs(ns:GetEntries(ns.providers.panels)) do pn[e.key] = e end
	local function route(k) local r = S.Resolve(pn[k].secure, pn[k]); return r and (r.binding or r.macro or r.button) end
	check(route("World Map") == "TOGGLEWORLDMAP", "World Map: the map key: " .. tostring(route("World Map")))
	check(route("Quest Log") == "TOGGLEQUESTLOG", "Quest Log: the quest log key: " .. tostring(route("Quest Log")))
	check(route("Backpack & Bags") == "OPENALLBAGS", "Bags: the bags key: " .. tostring(route("Backpack & Bags")))
	check(route("Edit Mode") == "/editmode", "Edit Mode: a macro line the game runs: " .. tostring(route("Edit Mode")))
	local saveU = _G.C_SettingsUtil
	_G.C_SettingsUtil = { OpenSettingsPanel = function() end }
	check(route("Options") == "/run C_SettingsUtil.OpenSettingsPanel()", "Options: the game's own call, on a line the game runs: " .. tostring(route("Options")))
	_G.C_SettingsUtil = saveU
	check(tostring(route("AddOn List")):find("ShowUIPanel(AddonList)", 1, true), "AddOn List: a /run line the game runs")
	check(pn["Achievements"].secure.binding == "TOGGLEACHIEVEMENT" and pn["Collections"].secure.binding == "TOGGLECOLLECTIONS"
		and pn["Professions"].secure.binding == "TOGGLEPROFESSIONBOOK" and pn["Adventure Guide"].secure.binding == "TOGGLEENCOUNTERJOURNAL"
		and pn["Guild & Communities"].secure.binding == "TOGGLEGUILDTAB" and pn["Social / Friends"].secure.binding == "TOGGLESOCIAL"
		and pn["Calendar"].secure.binding == "TOGGLECALENDAR" and pn["Game Menu"].secure.binding == "TOGGLEGAMEMENU"
		and pn["Spellbook"].secure.binding == "TOGGLESPELLBOOK", "every window panel names the game's key for it")
	check(pn["Talents"].secure == ns.Talents.SECURE, "the Talents panel still rides the Talents key")
	-- Enter on the World Map panel: the game's key, nothing opened from Terminal's code
	WorldMapFrame.shown = false
	UI:Open("@panel world map")
	local mark = #log
	key("ENTER")
	check(S.armed == "TOGGLEWORLDMAP" and F.propagate == true and not logHas("ToggleWorldMap", mark + 1), "Enter: the map key is pressed, ToggleWorldMap never called from here")
	FlushAll()
	-- the map already showing: only pointed at, never toggled closed
	WorldMapFrame.shown = true
	UI:Open("@panel world map"); mark = #log; key("ENTER")
	check(S.armed == nil and not UI:IsShown() and not logHas("ToggleWorldMap", mark + 1), "the map open: Enter doesn't toggle it closed")
	WorldMapFrame.shown = false
	UI:Hide(); FlushAll()
	-- (review) WoW Forever: the achievement button shows the Legacy window on Challenges; that showing, Enter on
	-- "Achievements" only points at it, never toggles it shut (the row's check was AchievementFrame's alone)
	do
		local tl, lf = rawget(_G, "ToggleLegacySystemUI"), rawget(_G, "LegacySystemFrame")
		_G.ToggleLegacySystemUI = function() end
		_G.LegacySystemFrame = { IsShown = function() return true end, currentPage = 2 }
		ns.providers.panels._dirty = true
		for _, e in ipairs(ns:GetEntries(ns.providers.panels)) do pn[e.key] = e end
		local open = pn["Achievements"].isOpen(pn["Achievements"])
		UI:Open("@panel achievements"); key("ENTER")
		local armed, shown = S.armed, UI:IsShown()
		if UI:IsShown() then UI:Hide() end
		FlushAll()
		_G.ToggleLegacySystemUI, _G.LegacySystemFrame = tl, lf
		ns.providers.panels._dirty = true
		check(open == true and armed == nil and not shown,
			"Challenges showing: Achievements counts it open, Enter presses nothing: " .. tostring(open) .. " / " .. tostring(armed))
	end
	_G.BINDING_NAME_TOGGLEWORLDMAP, _G.BINDING_NAME_OPENALLBAGS = nil, nil
	ns.providers.panels._dirty = true
end

io.write("[Legacy panel]\n")
do
	-- WoW Forever's Legacy window: listed only where the client has its micro button
	_G.LegacyMicroButton = nil
	ns.providers.panels._dirty = true
	local function legacy()
		for _, e in ipairs(ns:GetEntries(ns.providers.panels)) do if e.key == "Legacy" then return e end end
	end
	check(legacy() == nil, "no Legacy panel on a client without it")
	local b = Obj("Button"); b.tooltipText = "Legacy |cffffd200(L)|r"
	_G.LegacyMicroButton = b
	ns.providers.panels._dirty = true
	local e = legacy()
	check(e and e.name == "Legacy", "the Legacy panel, named from its micro button's tooltip (key dropped): " .. tostring(e and e.name))
	local r = e and S.Resolve(e.secure, e)
	check(r and r.button == "LegacyMicroButton", "opened by the game clicking its micro button: " .. tostring(r and (r.binding or r.macro or tostring(r.button))))
	_G.LegacySystemFrame = Obj("Frame"); LegacySystemFrame.shown = false
	check(e.isOpen(e) == false, "not open while its window is hidden")
	LegacySystemFrame.shown = true
	check(e.isOpen(e) == true, "open (only pointed at) while LegacySystemFrame shows")
	check(UI:Search("@panel legacy")[1].key == "Legacy", "found by its name")
	-- without the game's route, Terminal's own code never clicks it (that would taint the window)
	local clicked = false
	b.Click = function() clicked = true end
	local printWas = ns.Print; ns.Print = function() end
	e.open()
	ns.Print = printWas
	check(not clicked, "the fallback never clicks the micro button from Terminal's code")
	-- its tabs: the game opens the window when it's closed, then clicks the tab
	local function row(k)
		for _, x in ipairs(ns:GetEntries(ns.providers.panels)) do if x.key == k then return x end end
	end
	local ch, tr, rw = row("Legacy Challenges"), row("Legacy Tree"), row("Legacy Rewards")
	check(ch and tr and rw and ch.tab == "LegacySystemFrame.LegacyChallengeTab" and tr.tab == "LegacySystemFrame.LegacyTreeTab"
		and rw.tab == "LegacySystemFrame.LegacyRewardTrackTab", "Legacy Rewards, Challenges and Tree rows, by the tabs' paths")
	check(UI:Search("@panel legacy tree")[1].key == "Legacy Tree" and UI:Search("@panel challenges")[1].key == "Legacy Challenges"
		and UI:Search("@panel legacy rewards")[1].key == "Legacy Rewards", "found by their names")
	LegacySystemFrame.shown = false
	-- worked out for a resting pointer (every redraw): no trace lines
	local traceWas, traced = ns.Trace, 0
	ns.Trace = function() traced = traced + 1 end
	S.ClickMacro(ch.secure, ch, true)
	ns.Trace = traceWas
	check(traced == 0, "a hover's quiet macro traces nothing: " .. traced)
	-- 0.48.4 (the player: both opened on Rewards: the tabs are plain Frames, so /click on them did nothing): Challenges by
	-- the game's own route (the achievement button: Forever's code sends it to Legacy Challenges), checked afterwards; the
	-- Tree: the window opened (on the page it was left on), its tab pointed at, and why said once
	local hadAch = _G.AchievementMicroButton
	_G.AchievementMicroButton = Obj("Button")
	ns.db.legacyRoute = nil
	local m = ch and S.Resolve(ch.secure, ch)
	local text = m and m.macro or ""
	check(text == "/click AchievementMicroButton", "Challenges: the game's own route, the achievement button: " .. text)
	check(not text:find("/run", 1, true), "no /run line")
	m = tr and S.Resolve(tr.secure, tr)
	check(m and m.macro == "/click LegacyMicroButton", "the Tree, window closed: the window's button: " .. tostring(m and m.macro))
	LegacySystemFrame.shown, LegacySystemFrame.currentPage = true, 1
	check(tr.isOpen(tr) == true and ch.isOpen(ch) == false, "open on Rewards: nothing to press for the Tree; Challenges still switches it")
	LegacySystemFrame.currentPage = 3
	check(tr.isOpen(tr) == true and ch.isOpen(ch) == false, "on the Tree: the Tree is open")
	-- the press showed Challenges: the route is kept; it didn't: the window's button from now on, the tab pointed at
	local printed = {}
	local printWas2 = ns.Print
	ns.Print = function(_, t) printed[#printed + 1] = t end
	LegacySystemFrame.currentPage = 2
	ch.after(ch); T.FlushAll()
	check(ns.db.legacyRoute == true and #printed == 0, "Challenges shown after the press: the route kept, nothing said")
	ns.db.legacyRoute = nil
	LegacySystemFrame.currentPage = 1
	ch.after(ch); T.FlushAll()
	check(ns.db.legacyRoute == false and printed[1] and printed[1]:find("click its tab", 1, true),
		"not shown: the route given up, the tab pointed at and why said: " .. tostring(printed[1]))
	LegacySystemFrame.shown = false
	m = S.Resolve(ch.secure, ch)
	check(m and m.macro == "/click LegacyMicroButton", "given up: the window's button: " .. tostring(m and m.macro))
	LegacySystemFrame.shown, LegacySystemFrame.currentPage = true, 1
	check(ch.isOpen(ch) == true, "given up, open on another page: nothing to press (pointed at)")
	-- 0.48.7: the tabs are keys of the window (no globals by those names): the Tree's tab is found and pointed at
	local treeTab = Obj("Frame"); treeTab.shown = true
	LegacySystemFrame.LegacyTreeTab = treeTab
	local H = ns.Highlight
	local findWas, found = H.Find, nil
	H.Find = function(_, finder) found = finder() end
	tr.after(tr); T.FlushAll()
	H.Find = findWas
	check(found == treeTab, "the Tree not shown: its tab (LegacySystemFrame.LegacyTreeTab) pointed at")
	tr.after(tr); T.FlushAll()
	-- 0.48.8 (the player: the tab was never pointed at): open on another page there's nothing to press (no macro), and
	-- Enter only points at the tab; it used to give up there and run the row's fallback ("Open the Legacy window...")
	LegacySystemFrame.currentPage = 1
	check(S.Resolve(tr.secure, tr) == nil, "open on Rewards: nothing for the Tree to press")
	found = nil
	H.Find = function(_, finder) found = finder() end
	local took = UI:TryArmSecure(tr); T.FlushAll()
	H.Find = findWas
	check(took == true and found == treeTab, "Enter on the Tree, the window open on Rewards: its tab pointed at, nothing pressed: "
		.. tostring(took) .. " " .. tostring(found))
	-- Rewards: open on it (the window starts there each session): nothing more; on another page: its tab pointed at
	LegacySystemFrame.currentPage = 1
	check(rw.isOpen(rw) == true, "open on Rewards: Rewards is open")
	LegacySystemFrame.shown = false
	m = S.Resolve(rw.secure, rw)
	check(m and m.macro == "/click LegacyMicroButton", "Rewards, window closed: the window's button: " .. tostring(m and m.macro))
	LegacySystemFrame.shown, LegacySystemFrame.currentPage = true, 1
	local saidTree = 0
	for _, t in ipairs(printed) do if t:find("Legacy Tree", 1, true) then saidTree = saidTree + 1 end end
	check(saidTree == 1, "the Tree not shown: why said once: " .. saidTree)
	ns.Print = printWas2
	ns.db.legacyRoute, _G.AchievementMicroButton = nil, hadAch
	b.Click = function() clicked = true end
	printWas = ns.Print; ns.Print = function() end
	tr.open()
	ns.Print = printWas
	check(not clicked, "a tab row's fallback never clicks from Terminal's code")
	_G.LegacyMicroButton, _G.LegacySystemFrame = nil, nil
	ns.providers.panels._dirty = true
	check(row("Legacy Tree") == nil, "no tab rows without the Legacy window")
	ns.providers.panels._dirty = true
end

io.write("[panels: no window opened from Terminal's own code (review, 0.48.6)]\n")
do
	local S = ns.Secure
	local function row(k) for _, x in ipairs(ns:GetEntries(ns.providers.panels)) do if x.key == k then return x end end end
	ns.providers.panels._dirty = true
	local cur, cal = row("Currency"), row("Calendar")
	-- Currency: the currency key (Forever's TOGGLECURRENCY); Calendar: the minimap's calendar button (no calendar key there)
	local wasBN = _G.BINDING_NAME_TOGGLECURRENCY
	_G.BINDING_NAME_TOGGLECURRENCY = "Toggle Currency"
	local m = cur and S.Resolve(cur.secure, cur)
	check(m and m.binding == "TOGGLECURRENCY", "Currency: the game's currency key: " .. tostring(m and (m.binding or m.button or m.macro)))
	_G.BINDING_NAME_TOGGLECURRENCY = wasBN
	local hadGT = _G.GameTimeFrame
	_G.GameTimeFrame = Obj("Button")
	m = cal and S.Resolve(cal.secure, cal)
	check(m and m.button == "GameTimeFrame", "Calendar, no calendar key: the minimap's button: " .. tostring(m and (m.binding or m.button)))
	_G.GameTimeFrame = hadGT
	-- their fallbacks (no route, combat) never open the window from Terminal's code
	local opened = 0
	local was = { tc = _G.ToggleCharacter, tcal = _G.ToggleCalendar, ocp = C_CurrencyInfo.OpenCurrencyPanel, pr = ns.Print }
	_G.ToggleCharacter = function() opened = opened + 1 end
	_G.ToggleCalendar = function() opened = opened + 1 end
	C_CurrencyInfo.OpenCurrencyPanel = nil
	local said = 0
	ns.Print = function() said = said + 1 end
	cur.open(); cal.open()
	ns.providers.currency._dirty = true
	local coin = ns:GetEntries(ns.providers.currency)[1]
	if coin and coin.activate then coin.activate(coin) end
	_G.ToggleCharacter, _G.ToggleCalendar, C_CurrencyInfo.OpenCurrencyPanel, ns.Print = was.tc, was.tcal, was.ocp, was.pr
	check(opened == 0 and said >= 3, "the fallbacks say where to open it, never open it from here: " .. opened .. " opened, " .. said .. " said")
end

io.write("[professions: an open window isn't shut, no book from Terminal's code (review, 0.48.6)]\n")
do
	local pfWas, tsWas, ndo = _G.ProfessionsFrame, _G.C_TradeSkillUI, ns.db.noDirectOpen
	_G.ProfessionsFrame = Obj("Frame")
	ProfessionsFrame.shown = true
	local info = { professionID = 164, professionName = "Blacksmithing" }
	_G.C_TradeSkillUI = setmetatable({ GetBaseProfessionInfo = function() return info end, GetChildProfessionInfo = function() return nil end,
		GetFilteredRecipeIDs = function() return {} end, GetAllRecipeIDs = function() return {} end }, { __index = tsWas })
	check(P.WindowShows(164) and P.WindowShows(nil, "blacksmithing") and not P.WindowShows(171, "Alchemy"),
		"the window shows a profession: by its skill line or its name")
	local row = P.MakeRecipeEntry(164, { name = "Blacksmithing", skillLine = 164 }, { id = 2661, name = "Copper Chain Belt", reagents = {} }, "Blacksmithing")
	check(row.isOpen(row) == true, "a recipe row: its profession's window shows (its search hiding the recipe): nothing pressed")
	ProfessionsFrame.shown = false
	check(row.isOpen(row) == false, "closed: pressed")
	local booked, said = 0, 0
	local tpb, pr = _G.ToggleProfessionsBook, ns.Print
	_G.ToggleProfessionsBook = function() booked = booked + 1 end
	ns.Print = function() said = said + 1 end
	ns.db.noDirectOpen = true
	P.OpenProfession(164, "Blacksmithing")
	_G.ToggleProfessionsBook, ns.Print = tpb, pr
	check(booked == 0 and said == 1, "no route: said, never the profession book opened from here")
	_G.ProfessionsFrame, _G.C_TradeSkillUI, ns.db.noDirectOpen = pfWas, tsWas, ndo
end

io.write("[quests: no quest log from Terminal's code in combat (review, 0.48.6)]\n")
do
	ns.providers.quests._dirty = true
	local q = ns:GetEntries(ns.providers.quests)[1]
	local opened = 0
	local was = { tql = _G.ToggleQuestLog, twm = _G.ToggleWorldMap, icl = _G.InCombatLockdown, pr = ns.Print }
	_G.ToggleQuestLog = function() opened = opened + 1 end
	_G.ToggleWorldMap = function() opened = opened + 1 end
	_G.InCombatLockdown = function() return true end
	ns.Print = function() end
	if q then q.activate(q) end
	_G.ToggleQuestLog, _G.ToggleWorldMap, _G.InCombatLockdown, ns.Print = was.tql, was.twm, was.icl, was.pr
	check(q and opened == 0, "a quest log row's fallback (party quests' and Questie's Shift+Enter in combat): not opened from here: " .. opened)
end

io.write("[maps: no map from Terminal's code, even when nothing could be pressed (review, 0.50.7)]\n")
do
	local was = { twm = _G.ToggleWorldMap, icl = _G.InCombatLockdown, pr = ns.Print, shown = WorldMapFrame.shown }
	local opened, said = 0, {}
	_G.ToggleWorldMap = function() opened = opened + 1 end
	_G.InCombatLockdown = function() return false end
	ns.Print = function(_, msg) said[#said + 1] = tostring(msg) end
	WorldMapFrame.shown = false
	ns.Maps.Direct({ name = "Westfall", mapID = 1436 })
	T.FlushAll()
	_G.ToggleWorldMap, _G.InCombatLockdown, ns.Print, WorldMapFrame.shown = was.twm, was.icl, was.pr, was.shown
	local text = table.concat(said, " / ")
	check(opened == 0 and text:find(ns.L["World Map"], 1, true), "a map row's fallback: the map not opened from here, said where: " .. opened .. " " .. text)
end

io.write("[panel tabs: group finder's browser and who listing]\n")
do
	local function row(k)
		for _, x in ipairs(ns:GetEntries(ns.providers.panels)) do if x.key == k then return x end end
	end
	local S = ns.Secure
	local hadLFD = _G.LFDMicroButton
	_G.LFDMicroButton = _G.LFDMicroButton or Obj("Button")
	ns.providers.panels._dirty = true
	local gb, wl = row("Group Browser"), row("Who Listing")
	check(gb and wl and gb.tab == "BrowsingTab" and wl.tab == "WhoListingTab", "Group Browser and Who Listing rows")
	check(UI:Search("@panel group browser")[1].key == "Group Browser" and UI:Search("@panel who listing")[1].key == "Who Listing", "found by their names")
	-- window closed (the tab not even loaded): the micro button, then the tab
	_G.BrowsingTab, _G.WhoListingTab, _G.PVEFrame = nil, nil, nil
	local m = S.Resolve(gb.secure, gb)
	local text = m and m.macro or ""
	check(text == "/click LFDMicroButton\n/click BrowsingTab", "window closed: the micro button, then the tab: " .. text)
	-- the window open on another page: never clicked shut, only the tab
	local win = Obj("Frame"); win.shown = true
	local tab = Obj("Button"); tab.shown = false
	tab.GetParent = function() return win end
	win.GetParent = function() return UIParent end
	_G.WhoListingTab = tab
	m = S.Resolve(wl.secure, wl)
	text = m and m.macro or ""
	check(text == "/click WhoListingTab", "the window open: only the tab: " .. text)
	check(wl.isOpen(wl) == false, "a tab row always presses")
	_G.WhoListingTab, _G.LFDMicroButton = nil, hadLFD
	ns.providers.panels._dirty = true
end

io.write("[panel tabs: guild roster/info, character side tabs]\n")
do
	local function row(k)
		for _, x in ipairs(ns:GetEntries(ns.providers.panels)) do if x.key == k then return x end end
	end
	ns.providers.panels._dirty = true
	-- guild & communities: tabs are keys under CommunitiesFrame, clicked from a game-run /run line
	local savedCF, savedGM, savedModes = _G.CommunitiesFrame, _G.GuildMicroButton, _G.COMMUNITIES_FRAME_DISPLAY_MODES
	_G.GuildMicroButton = Obj("Button")
	local roster, info = row("Guild Roster"), row("Guild Info")
	check(roster and info, "Guild Roster and Guild Info rows")
	check(UI:Search("@panel guild roster")[1].key == "Guild Roster" and UI:Search("@panel guild info")[1].key == "Guild Info", "found by name")
	_G.CommunitiesFrame = nil
	local m = roster and S.Resolve(roster.secure, roster)
	local text = m and m.macro or ""
	-- (0.46.2: /click by its path, which the game looks up itself; never a /run line)
	check(text == "/click GuildMicroButton\n/click CommunitiesFrame.RosterTab", "window closed: the guild button, then the roster tab: " .. text)
	_G.CommunitiesFrame = Obj("Frame"); CommunitiesFrame.shown = true
	m = info and S.Resolve(info.secure, info)
	text = m and m.macro or ""
	check(text == "/click CommunitiesFrame.GuildInfoTab", "window open: only the tab: " .. text)
	_G.GuildMicroButton = nil
	CommunitiesFrame.shown = false
	m = info and S.Resolve(info.secure, info)
	check(not (m and m.macro and m.macro:find("/run", 1, true)), "no guild button: no /run ToggleGuildFrame line: " .. tostring(m and (m.macro or m.binding)))
	_G.GuildMicroButton = Obj("Button")
	CommunitiesFrame.shown = true
	_G.COMMUNITIES_FRAME_DISPLAY_MODES = { ROSTER = 2, GUILD_INFO = 5 }
	local mode = 2
	CommunitiesFrame.GetDisplayMode = function() return mode end
	check(roster.isOpen(roster) == true and info.isOpen(info) == false, "open only on its own page (roster)")
	mode = 5
	check(roster.isOpen(roster) == false and info.isOpen(info) == true, "open only on its own page (guild info)")
	CommunitiesFrame.shown = false
	check(info.isOpen(info) == false, "closed window: not open")
	_G.CommunitiesFrame, _G.GuildMicroButton, _G.COMMUNITIES_FRAME_DISPLAY_MODES = savedCF, savedGM, savedModes

	-- character side tabs: the same route as the equipment sets page
	-- (the character window's paper doll: its own, as smoke.lua's checks made one before this file; 1.7.4)
	local hadPd = _G.PaperDollFrame
	_G.PaperDollFrame = hadPd or T.Obj("Frame")
	local cf, micro, pd = _G.CharacterFrame, _G.CharacterMicroButton, _G.PaperDollFrame
	local savedCollapsed, savedPdShown, savedGet = cf.rightPaneCollapsed, pd.shown, _G.GetPaperDollSideBarFrame
	_G.CharacterMicroButton = micro or Obj("Button")
	local panes = {}
	for i = 1, 3 do
		local t = Obj("Button"); t.__name = "PaperDollSideBarTab" .. i; t.shown = true
		_G["PaperDollSideBarTab" .. i] = t
		panes[i] = Obj("Frame"); panes[i].shown = false
	end
	_G.GetPaperDollSideBarFrame = function(i) return panes[i] end
	local stats, sets, titles = row("Character Stats"), row("Equipment Manager"), row("Titles")
	check(stats and sets and titles and titles.side == 3, "Character Stats, Equipment Manager and Titles rows")
	check(UI:Search("@panel titles")[1].key == "Titles", "Titles found by name")
	pd.shown = false; cf.rightPaneCollapsed = true
	m = titles and S.Resolve(titles.secure, titles)
	text = m and m.macro or ""
	check(text:match("^/click CharacterMicroButton\n") and text:match("/click PaperDollSideBarTab3$"), "closed: the character button, then the third tab: " .. text)
	pd.shown = true; cf.rightPaneCollapsed = false
	m = stats and S.Resolve(stats.secure, stats)
	text = m and m.macro or ""
	check(text == "/click PaperDollSideBarTab1", "open with the pane out: only the tab: " .. text)
	panes[2].shown = true
	check(sets.isOpen(sets) == true and stats.isOpen(stats) == false and titles.isOpen(titles) == false, "open only while its own pane shows")
	pd.shown = false
	check(sets.isOpen(sets) == false, "not open while the paper doll is hidden")
	local printWas = ns.Print; ns.Print = function() end
	titles.open(titles)
	ns.Print = printWas
	for i = 1, 3 do _G["PaperDollSideBarTab" .. i] = nil end
	cf.rightPaneCollapsed, pd.shown, _G.GetPaperDollSideBarFrame, _G.CharacterMicroButton = savedCollapsed, savedPdShown, savedGet, micro
	_G.PaperDollFrame = hadPd
	ns.providers.panels._dirty = true
end

io.write("[slash lines pressed by the game]\n")
do
	UI:Open("/foo bar baz")
	local mark = #log
	key("ENTER")
	local mp = _G.TerminalMacroProxy
	check(S.armed == "MACRO" and mp and mp.attrs.macrotext == "/foo bar baz" and F.propagate == true, "Enter on a slash command: the game runs the line: " .. tostring(mp and mp.attrs.macrotext))
	check(not logHas("CHAT /foo bar baz", mark + 1), "...not Terminal's chat box")
	mp.scripts.PostClick(mp, "LeftButton", true); FlushAll()
	check(not UI:IsShown() and S.armed == nil, "done: the terminal closes")
	UI:Open("/reload")
	key("ENTER")
	check(mp.attrs.macrotext == "/reload", "no arguments: the command alone: " .. tostring(mp.attrs.macrotext))
	UI:Disarm(); UI:Hide(); FlushAll()
	-- the fallback (no secure button) still types into the chat box
	local r = UI:WordSearch(ns:GetEntries(ns.providers.slash), "/foo")
	mark = #log
	r[1].activate(r[1], "x")
	check(logHas("CHAT /foo x", mark + 1), "without the secure route the chat box runs it")
	-- /console alone: nothing to set
	local con
	for _, e in ipairs(ns:GetEntries(ns.providers.slash)) do if e.name == "/console" then con = e end end
	check(con and con.secure and con.needsArgs and S.Resolve(con.secure, con) == nil, "/console with nothing after it is never pressed")
end

io.write("[no clicks inside Blizzard's windows]\n")
do
	local shown
	local origShow = ns.Highlight.Show
	ns.Highlight.Show = function(self, t, d) shown = t; return origShow(self, t, d) end
	-- the profession window: the recipe is scrolled to and pointed at, its row never clicked
	local savePF = _G.ProfessionsFrame
	_G.ProfessionsFrame = Obj("Frame"); ProfessionsFrame.shown = true
	local row = Obj("Button"); row.shown = true; row.text = "Mana Well"
	row.Click = function() log[#log + 1] = "ROWCLICK Mana Well (review)" end
	ProfessionsFrame.GetChildren = function() return row end
	local mark = #log
	P.SelectRecipe(12, "Mana Well"); FlushAll()
	check(shown == row and not logHas("ROWCLICK Mana Well (review)", mark + 1), "a recipe is pointed at in the window, never clicked (taint)")
	_G.ProfessionsFrame = savePF
	-- Blizzard's talent window: its tree tabs aren't clicked; ClassicUIForever's still are
	local TL = ns.Talents
	local W = Obj("Frame"); W.shown = true; W.__name = "PlayerSpellsFrame"; _G.PlayerSpellsFrame = W
	local tab = Obj("Button"); tab.shown = true; tab.text = "Fury"
	local node = Obj("Button"); node.shown = true; node.GetNodeID = function() return 1002 end
	tab.Click = function() log[#log + 1] = "TABCLICK Fury (review)"; W.GetChildren = function() return tab, node end end
	W.GetChildren = function() return tab end
	local saveCUF = _G.ClassicUIForeverTalents
	_G.ClassicUIForeverTalents = nil
	shown = nil; mark = #log
	TL.Highlight(1002, "Fury", 2); FlushAll()
	check(not logHas("TABCLICK Fury (review)", mark + 1) and shown == nil, "PlayerSpellsFrame on another tree: its tab isn't clicked from here")
	_G.PlayerSpellsFrame = nil
	local C = Obj("Frame"); C.shown = true; C.__name = "ClassicUIForeverTalents"; _G.ClassicUIForeverTalents = C
	tab.Click = function() log[#log + 1] = "TABCLICK Fury (review)"; C.GetChildren = function() return tab, node end end
	C.GetChildren = function() return tab end
	shown = nil; mark = #log
	TL.Highlight(1002, "Fury", 2); FlushAll()
	check(logHas("TABCLICK Fury (review)", mark + 1) and shown == node, "ClassicUIForever's window: its tab is clicked, then the node pointed at")
	_G.ClassicUIForeverTalents = saveCUF
	ns.Highlight.Show = origShow
	-- the game's options and addons' pages: opened by a /run line the game presses
	local saveSettings, saveSP, saveU = _G.Settings, _G.SettingsPanel, _G.C_SettingsUtil
	_G.Settings = {}
	_G.C_SettingsUtil = { OpenSettingsPanel = function() end }
	_G.SettingsPanel = Obj("Frame"); SettingsPanel.shown = false
	local function Cat(name, id, inits) return { GetName = function() return name end, GetID = function() return id end, GetSubcategories = function() return {} end, inits = inits } end
	local gfx = Cat("Graphics", 7, { { GetName = function() return "Display Mode" end, data = { name = "Display Mode" } } })
	SettingsPanel.GetAllCategories = function() return { gfx } end
	SettingsPanel.GetLayout = function(_, cat) return { GetInitializers = function() return cat.inits end } end
	ns.providers.gameoptions._dirty = true
	local go = names(ns:GetEntries(ns.providers.gameoptions))
	check(go["Display Mode"] and S.Resolve(go["Display Mode"].secure, go["Display Mode"]).macro == '/run C_SettingsUtil.OpenSettingsPanel(7,"Display Mode")',
		"a setting: the game opens its page scrolled to it: " .. tostring(go["Display Mode"] and S.Resolve(go["Display Mode"].secure, go["Display Mode"]).macro))
	check(go["Graphics"] and S.Resolve(go["Graphics"].secure, go["Graphics"]).macro == "/run C_SettingsUtil.OpenSettingsPanel(7)", "a page: the game opens it")
	ns.providers.gameoptions._dirty = true
	-- addons: options page by the game, a minimap button still clicked by Terminal, the AddOn list otherwise
	local cat = { GetName = function() return "Cool Addon 1" end, GetID = function() return 42 end }
	SettingsPanel.GetAllCategories = function() return { cat } end
	ns.providers.addons._dirty = true
	local a = names(ns:GetEntries(ns.providers.addons))
	check(a["Cool Addon 1"] and S.Resolve(a["Cool Addon 1"].secure, a["Cool Addon 1"]).macro == "/run C_SettingsUtil.OpenSettingsPanel(42)", "an addon's options page: the game opens it")
	check(a["Cool Addon 2"] and S.Resolve(a["Cool Addon 2"].secure, a["Cool Addon 2"]).macro == "/run if AddonList then ShowUIPanel(AddonList) end", "no page or button: the AddOn list, by the game")
	a["Cool Addon 2"].launch = { button = Obj("Button") }
	check(S.Resolve(a["Cool Addon 2"].secure, a["Cool Addon 2"]) == nil, "a minimap button: no macro, Terminal clicks it itself")
	_G.Settings, _G.SettingsPanel, _G.C_SettingsUtil = saveSettings, saveSP, saveU
	ns.providers.addons._dirty = true
end

io.write("[reagent names arriving]\n")
do
	-- (an indexed profession of our own: the tests before emptied the store)
	local store = P.Store()
	store[171] = { name = "Alchemy", skillLine = 171, fromList = true, updated = 1, list = {
		{ id = 11, name = "Elixir of Strength", learned = true, categoryID = 1, reagents = { { 100, 2 } } } } }
	local list = store[171].list
	local asked = 0
	local saveReq, saveGII = C_Item.RequestLoadItemDataByID, C_Item.GetItemInfo
	C_Item.RequestLoadItemDataByID = function() asked = asked + 1 end
	C_Item.GetItemInfo = function(id, ...) if id == 5555 then return nil end return saveGII(id, ...) end
	list[#list + 1] = { id = 19, name = "Nameless Brew", learned = true, categoryID = 1, reagents = { { 5555, 1 } } }
	ns.providers.recipes._dirty = true
	ns:GetEntries(ns.providers.recipes)
	check((P.waitingNames or {})[5555] == true and P.watchingNames == true and asked == 1, "an unnamed reagent: its name is asked for and the event listened for")
	ns.providers.recipes._dirty = true; ns:GetEntries(ns.providers.recipes)
	ns.providers.recipes._dirty = true; ns:GetEntries(ns.providers.recipes)
	check(asked == 2 and P.watchingNames == false, "asked twice at most; nothing pending: the event is let go (" .. asked .. " asks)")
	list[#list] = nil
	C_Item.RequestLoadItemDataByID, C_Item.GetItemInfo = saveReq, saveGII
	ns.providers.recipes._dirty = true
	ns:GetEntries(ns.providers.recipes)
end

io.write("[reagent names: failing or empty answers]\n")
do
	local store = P.Store()
	store[171] = store[171] or { name = "Alchemy", skillLine = 171, fromList = true, updated = 1, list = {} }
	local list = store[171].list
	local saveReq, saveGII, saveBy = C_Item.RequestLoadItemDataByID, C_Item.GetItemInfo, C_Item.GetItemNameByID
	local round = 1
	C_Item.RequestLoadItemDataByID = function() error("request failed") end
	C_Item.GetItemNameByID = function(id, ...) if id == 5556 then return nil end return saveBy and saveBy(id, ...) end
	C_Item.GetItemInfo = function(id, ...)
		if id == 5556 then if round == 1 then return "" end return "Late Herb" end
		if id == 5557 then error("no info") end
		return saveGII(id, ...)
	end
	list[#list + 1] = { id = 20, name = "Herbal Brew", learned = true, categoryID = 1, reagents = { { 5556, 1 } } }
	list[#list + 1] = { id = 21, name = "Odd Brew", learned = true, categoryID = 1, reagents = { { 5557, 1 } } }
	ns.providers.recipes._dirty = true
	local got = names(ns:GetEntries(ns.providers.recipes))
	check(got["Herbal Brew"] and got["Odd Brew"], "recipes listed though the name lookups fail or say nothing")
	round = 2
	ns.providers.recipes._dirty = true
	local e = names(ns:GetEntries(ns.providers.recipes))["Herbal Brew"]
	check(e and (rawget(e, "_ltext") or ""):find("late herb", 1, true), "an empty name isn't kept: the real one is used once it comes")
	list[#list] = nil; list[#list] = nil
	C_Item.RequestLoadItemDataByID, C_Item.GetItemInfo, C_Item.GetItemNameByID = saveReq, saveGII, saveBy
	ns.providers.recipes._dirty = true
	ns:GetEntries(ns.providers.recipes)
end

io.write("[names in every language]\n")
do
	local store = P.Store()
	local list = store[171].list
	list[#list + 1] = { id = 18, name = "Élixir Étrange", learned = true, categoryID = 1 }
	check(P.NameIndex()["élixir étrange"] ~= nil, "the recipe index is keyed by ns.Lower (accented names fold)")
	list[#list] = nil
	store[171] = nil
	P.MarkDirty()
	check(ns.Camp.IsCamp({ name = "Mana Well" }) and ns.Camp.IsCamp({ name = "mana well" }), "camp names are looked up the same way")
end

io.write("[aliases]\n")
do
	check(ns:ResolveProvider("equipment") == ns.providers.equipmentset, "@equipment: the equipment sets")
	check(ns:ResolveProvider("gear") == ns.providers.gear and ns:ResolveProvider("equip") == ns.providers.gear, "@gear / @equip: the pieces")
	check(ns:ResolveProvider("settings") == ns.providers.gameoptions and ns:ResolveProvider("setting") == ns.providers.gameoptions, "@settings: the game's options")
	check(ns:ResolveProvider("cvar") == ns.providers.cvars and ns:ResolveProvider("console") == ns.providers.cvars, "@cvar / @console: the console settings")
	check(ns:ResolveProvider("skill") == ns.providers.skills and ns:ResolveProvider("skills") == ns.providers.skills, "@skill: the Skills tab")
	check(ns:ResolveProvider("prof") == ns.providers.professions, "@prof: professions")
end

io.write("[lazy links, guards, keys]\n")
do
	local m = names(ns:GetEntries(ns.providers.mounts))["Mount1"]
	check(m and rawget(m, "link") == nil and m.getLink(m) == "|Hspell:901|h[x]|h", "a mount's link is made when wanted, not per row")
	local ach = names(UI:Search("level 10"))["Level 10"]
	check(ach and rawget(ach, "link") == nil and ach.getLink(ach) == "|Hachievement:7|h[Level 10]|h", "an achievement's link is made when wanted")
	local sp = names(ns:GetEntries(ns.providers.spells))["Fireball"]
	check(sp and rawget(sp, "link") == nil and sp.getLink(sp) == "|Hspell:101|h[x]|h", "a spell's link is made when wanted")
	local tal = names(ns:GetEntries(ns.providers.talents))["Deflection"]
	check(tal and rawget(tal, "link") == nil and tal.getLink(tal) == "|Hspell:1111|h[x]|h", "a talent's link is made when wanted")
	local mac = names(ns:GetEntries(ns.providers.macros))["Heal Macro"]
	check(mac and mac.key == "Heal Macro" and mac.index == 1, "macros are known by name, not by slot")
	-- a client without the mount journal or achievements: empty lists, no error
	local saveMJ, saveCL = _G.C_MountJournal, _G.GetCategoryList
	_G.C_MountJournal = nil
	ns.providers.mounts._dirty = true
	check(#ns:GetEntries(ns.providers.mounts) == 0 and not ns.providers.mounts._warned, "no mount journal: no mounts, no error")
	_G.GetCategoryList = nil
	ns.providers.achievements._dirty = true
	check(#ns:GetEntries(ns.providers.achievements) == 0 and not ns.providers.achievements._warned, "no achievements API: none listed, no error")
	_G.C_MountJournal, _G.GetCategoryList = saveMJ, saveCL
	ns.providers.mounts._dirty = true; ns.providers.achievements._dirty = true
	-- the map list doesn't follow you around; the options list doesn't rebuild as addons load
	local mapEvents = table.concat(ns.providers.maps.events or {}, ",")
	check(not mapEvents:find("ZONE_CHANGED_NEW_AREA", 1, true), "maps: no rebuild on changing zone")
	check(table.concat(ns.providers.gameoptions.events, ",") == "PLAYER_ENTERING_WORLD", "options: one event, not every addon load")
	-- equipment sets share one secure spec
	local saveES = _G.C_EquipmentSet
	_G.C_EquipmentSet = {
		GetEquipmentSetIDs = function() return { 1, 2 } end,
		GetEquipmentSetInfo = function(id) return "Set " .. id, 1, id, false, 3, 3, 0, 0 end,
	}
	ns.providers.equipmentset._dirty = true
	local sets = ns:GetEntries(ns.providers.equipmentset)
	check(#sets == 2 and sets[1].secondarySecure == sets[2].secondarySecure and type(sets[1].secondarySecure.macro) == "function", "every set shares the one manager spec")
	_G.C_EquipmentSet = saveES
	ns.providers.equipmentset._dirty = true
end

io.write("[spells not on your bars]\n")
do
	local SP, UI = ns.Spells, T.UI
	local function list(rows) local t = {} for i, e in ipairs(rows) do t[i] = tostring(e.name) end return table.concat(t, ",") end
	local save = { book = _G.C_SpellBook, spell = _G.C_Spell, ab = _G.C_ActionBar, has = _G.HasAction, info = _G.GetActionInfo,
		key = _G.GetBindingKey, nm = _G.GetNumMacros, mi = _G.GetMacroInfo, mb = _G.GetMacroBody, ms = _G.GetMacroSpell,
		nsf = _G.GetNumShapeshiftForms, sfi = _G.GetShapeshiftFormInfo, uc = _G.UnitClass, gt = _G.GetTime, mbr = _G.MultiBarRight,
		easy = ns.db.easyMode }
	local clock = 5000
	_G.GetTime = function() return clock end
	local function Changed() clock = clock + 10 end -- (past the moment the bars' names are kept)
	-- a mage's book: Mage Armor is passive
	local BOOK = { { 101, "Fireball" }, { 103, "Frost Nova" }, { 104, "Blink" }, { 105, "Arcane Intellect" }, { 106, "Mage Armor", true },
		{ 107, "Polymorph" }, { 108, "Frostbolt" }, { 109, "Cone of Cold" }, { 111, "Ice Block" }, { 112, "Battle Stance" },
		{ 113, "Evocation" }, { 114, "Counterspell" }, { 115, "Attack" }, { 116, "Shoot" }, { 117, "Slow Fall" } }
	local NAMES = { [110] = "Frost Nova" } -- (a lower rank of it, on a bar)
	for _, b in ipairs(BOOK) do NAMES[b[1]] = b[2] end
	_G.C_SpellBook = setmetatable({
		GetNumSpellBookSkillLines = function() return 1 end,
		GetSpellBookSkillLineInfo = function() return { name = "Frost", itemIndexOffset = 0, numSpellBookItems = #BOOK } end,
		GetSpellBookItemInfo = function(i) local b = BOOK[i] return b and { spellID = b[1], itemType = 1, isPassive = b[3] == true } end,
	}, { __index = save.book })
	-- (Attack and Shoot are auto attacks: the spellbook never calls them missing from your bars)
	_G.C_Spell = setmetatable({ GetSpellInfo = function(id) return NAMES[id] and { name = NAMES[id], iconID = 1 } end,
		GetSpellName = function(id) return NAMES[id] end, IsAutoAttackSpell = function(id) return id == 115 end,
		IsRangedAutoAttackSpell = function(id) return id == 116 end }, { __index = save.spell })
	-- the game's own test counts every slot, hidden ones too: never asked
	_G.C_ActionBar = setmetatable({ IsOnBarOrSpecialBar = function() return true end }, { __index = save.ab })
	-- Fireball on the main bar, a lower rank of Frost Nova on page 2, a macro on a stance bar casting Polymorph or Blink;
	-- Evocation on the right bar (switched off), Slow Fall on MultiBar6 (slot 160), Ice Block in slot 181 (no bar: seen
	-- in game with Blood Fury);
	-- Arcane Intellect on a key; a character macro on a key casting Frostbolt; Battle Stance on the stance bar
	-- (a macro on a bar: the game gives what it shows, Polymorph's spell id with "spell", and its name; not its number:
	-- 0.50.7, review, as Blizzard's own action buttons read it)
	local SLOTS = { [3] = { "spell", 101 }, [14] = { "spell", 110 }, [86] = { "macro", 107, "spell" }, [26] = { "spell", 113 }, [160] = { "spell", 117 },
		[181] = { "spell", 111 } }
	_G.HasAction = function(s) return SLOTS[s] ~= nil end
	_G.GetActionInfo = function(s) local a = SLOTS[s] if a then return a[1], a[2], a[3] end end
	_G.GetActionText = function(s) return s == 86 and "Sheep" or nil end
	_G.GetMacroIndexByName = function(n) return n == "Sheep" and 1 or 0 end
	local rightShown = false
	_G.MultiBarRight = { IsShown = function() return rightShown end }
	local MACROS = { [1] = { "Sheep", "#showtooltip\n/cast [mod:shift] Polymorph; Blink" }, [121] = { "Bolt", "/cast !Frostbolt(Rank 3)" } }
	_G.GetNumMacros = function() return 1, 1 end
	_G.GetMacroInfo = function(i) return MACROS[i] and MACROS[i][1] end
	_G.GetMacroBody = function(i) return MACROS[i] and MACROS[i][2] end
	_G.GetMacroSpell = function() return nil end
	local KEYS = { ["SPELL Arcane Intellect"] = "F", ["MACRO Bolt"] = "G" }
	_G.GetBindingKey = function(cmd) return KEYS[cmd] end
	local class = "MAGE"
	_G.UnitClass = function() return "Mage", class end
	local forms = 1
	_G.GetNumShapeshiftForms = function() return forms end
	_G.GetShapeshiftFormInfo = function() return 1, true, true, 112 end
	ns.providers.spells._dirty = true
	Changed()
	ns.db.easyMode = false; UI:EasyChanged()

	-- a macro's text: conditions, "!", ranks, castsequence's reset= and both its spells
	local m = SP.MacroSpellNames("#showtooltip\n/cast [mod:shift] Polymorph; Blink\n/castsequence reset=3 Frostbolt, Fireball(Rank 2)")
	check(m.polymorph and m.blink and m.frostbolt and m.fireball and not m["#showtooltip"], "a macro's spells read from its text")
	-- which slots are bars you have (Blizzard's own pages)
	check(SP.SlotCounts(3) and SP.SlotCounts(14) and SP.SlotCounts(86) and SP.SlotCounts(120) and not SP.SlotCounts(26)
		and not SP.SlotCounts(121) and not SP.SlotCounts(181) and SP.SlotCounts(160) == true,
		"the main bar, its second page and the stance bars count; a bar switched off, vehicle slots and slot 181 don't")
	-- the question: a spell word and a "not on a bar" one; other words narrow it
	check(SP.Question("spells not on my bars") and #SP.Question("spells not on my bars") == 0 and SP.Question("Which abilities aren't on my action bars?")
		and SP.Question("unplaced spells") and SP.Question("spells missing from my bars") and SP.Question("spells not on any bar or key"),
		"spells not on my bars, and the like, are the question")
	check(SP.Question("not on my bars") == nil and SP.Question("spells") == nil and SP.Question("@spell is:unplaced") == nil
		and SP.Question("polymorph") == nil and SP.Question("frost nova") == nil, "other lines aren't")
	local q = SP.Question("cold spells not on my bars")
	check(q and #q == 1 and q[1] == "cold", "a name's words narrow it: " .. tostring(q and q[1]))
	-- the answer: what you can cast that's on no bar you have, no key, no macro there; passives never
	local res = UI:SearchText("spells not on my bars")
	check(list(res) == "Cone of Cold,Ice Block,Evocation,Counterspell" and UI.answerNote == "Spells not on your bars or keys",
		"spells not on my bars (a bar switched off and slot 181 don't count): " .. list(res) .. " / " .. tostring(UI.answerNote))
	check(list(UI:SearchText("cold spells not on my bars")) == "Cone of Cold", "narrowed by a word of the name")
	local adv = UI:Search("@spell is:unplaced")
	local names = {}
	for _, e in ipairs(adv) do names[#names + 1] = e.name end
	table.sort(names)
	check(table.concat(names, ",") == "Cone of Cold,Counterspell,Evocation,Ice Block", "Advanced: @spell is:unplaced: " .. table.concat(names, ","))
	check(ns.Easy.ToAdvanced("spells not on my bars") == "@spell is:unplaced sort:list " and ns.Easy.ToAdvanced("cold spells not on my bars") == "@spell is:unplaced cold sort:list ",
		"Alt+` writes it: " .. tostring(ns.Easy.ToAdvanced("spells not on my bars")))
	-- the right bar switched on: Evocation is on a bar now
	rightShown = true; Changed()
	check(list(UI:SearchText("spells not on my bars")) == "Cone of Cold,Ice Block,Counterspell", "a bar switched on counts")
	-- a warrior with stances never sees the main bar's first page (seen in game: Overpower in slot 8)
	class = "WARRIOR"; Changed()
	check(list(UI:SearchText("spells not on my bars")) == "Fireball,Cone of Cold,Ice Block,Counterspell", "a warrior: the first page doesn't count: " .. list(UI:SearchText("spells not on my bars")))
	class = "MAGE"; Changed()
	-- no stances or forms: the stance pages never show (the macro on one, and the stance bar, are gone)
	forms = 0; Changed()
	check(not SP.SlotCounts(86) and SP.SlotCounts(3), "no stances: the stance pages don't count")
	check(list(UI:SearchText("spells not on my bars")) == "Blink,Polymorph,Cone of Cold,Ice Block,Battle Stance,Counterspell",
		"no stances: " .. list(UI:SearchText("spells not on my bars")))
	forms = 1; Changed()
	-- Simple mode too, and its everyday word
	ns.db.easyMode = true; UI:EasyChanged()
	check(list(UI:SearchText("spells not on my bars")) == "Cone of Cold,Ice Block,Counterspell", "Simple mode: the same answer")
	UI:Open("unplaced"); T.FlushAll()
	local shown = {}
	for _, e in ipairs(UI.Results()) do shown[#shown + 1] = tostring(e.name) end
	shown = table.concat(shown, ",")
	check(shown:find("Cone of Cold", 1, true) and not shown:find("Fireball", 1, true), "Simple mode: unplaced: " .. shown)
	UI:Hide(); T.FlushAll()
	ns.db.easyMode = false; UI:EasyChanged()
	-- put on a bar: kept names are worked out again when a bar changes
	SLOTS[2] = { "spell", 109 }
	check(list(UI:SearchText("spells not on my bars")) == "Cone of Cold,Ice Block,Counterspell", "(the bars' names kept a moment)")
	SP.placeEvents.scripts.OnEvent(SP.placeEvents, "ACTIONBAR_SLOT_CHANGED")
	check(list(UI:SearchText("spells not on my bars")) == "Ice Block,Counterspell", "a bar changed: Cone of Cold is placed now")
	SLOTS[4], SLOTS[5] = { "spell", 111 }, { "spell", 114 }
	Changed()
	res = UI:SearchText("spells not on my bars")
	check(#res == 0 and UI.answerNote == "Every spell you can cast is on a bar or a key", "all placed: says so: " .. tostring(UI.answerNote))

	_G.C_SpellBook, _G.C_Spell, _G.C_ActionBar, _G.HasAction, _G.GetActionInfo = save.book, save.spell, save.ab, save.has, save.info
	_G.GetBindingKey, _G.GetNumMacros, _G.GetMacroInfo, _G.GetMacroBody, _G.GetMacroSpell = save.key, save.nm, save.mi, save.mb, save.ms
	_G.GetNumShapeshiftForms, _G.GetShapeshiftFormInfo, _G.UnitClass, _G.GetTime, _G.MultiBarRight = save.nsf, save.sfi, save.uc, save.gt, save.mbr
	ns.db.easyMode = save.easy; UI:EasyChanged()
	ns.providers.spells._dirty = true
	SP.placeEvents.scripts.OnEvent(SP.placeEvents, "ACTIONBAR_SLOT_CHANGED")
end

io.write("[review 0.48.6: the lists]\n")
do
	local ns, check, ef = T.ns, T.check, T.ef
	-- currencies under a folded header: opened for the read, folded back; the read's own events dropped, others not
	local C = C_CurrencyInfo
	local save = { size = C.GetCurrencyListSize, info = C.GetCurrencyListInfo, expand = C.ExpandCurrencyList }
	local open, expands = false, 0
	local function Rows()
		local r = { { name = "Misc", isHeader = true, isHeaderExpanded = open } }
		if open then r[2] = { name = "Badge", iconFileID = 1, quantity = 3, maxQuantity = 0 } end
		r[#r + 1] = { name = "Gold Coin", iconFileID = 1, quantity = 2, maxQuantity = 0 }
		return r
	end
	C.GetCurrencyListSize = function() return #Rows() end
	C.GetCurrencyListInfo = function(i) return Rows()[i] end
	C.ExpandCurrencyList = function(i, on) if i == 1 then open = on; expands = expands + 1 end end
	local P = ns.providers.currency
	P._dirty = true
	local got = T.names(ns:GetEntries(P))
	check(got["Badge"] and got["Gold Coin"] and not open and expands == 2, "a folded header's currencies listed, folded back: " .. expands)
	ef.scripts.OnEvent(ef, "CURRENCY_DISPLAY_UPDATE")
	T.FlushAll()
	check(P._dirty == false, "the event the read fired itself: dropped")
	open = true -- (nothing folded: the read opens nothing)
	P._dirty = true
	ns:GetEntries(P)
	ef.scripts.OnEvent(ef, "CURRENCY_DISPLAY_UPDATE")
	T.FlushAll()
	check(P._dirty == true, "nothing opened by the read: a real change right after it still counts")
	C.GetCurrencyListSize, C.GetCurrencyListInfo, C.ExpandCurrencyList = save.size, save.info, save.expand
	P._dirty = true
	-- a trade spell's window (Smelting) goes with its profession
	local Pr = ns.Professions
	local store = Pr.Store()
	store["spell:Smelting"] = { name = "Smelting", spell = "Smelting", parent = "Mining", updated = 1,
		list = { { id = 2657, name = "Smelt Copper", learned = true } } }
	local saveGP, saveGPI = _G.GetProfessions, _G.GetProfessionInfo
	_G.GetProfessions = function() return 1 end
	_G.GetProfessionInfo = function() return "Mining", nil, 50, 75, 1, 10, 186 end
	Pr.Prune()
	local kept = store["spell:Smelting"] ~= nil
	_G.GetProfessionInfo = function() return "Tailoring", nil, 50, 75, 1, 10, 197 end
	Pr.Prune()
	_G.GetProfessions, _G.GetProfessionInfo = saveGP, saveGPI
	check(kept and store["spell:Smelting"] == nil, "a trade spell's index: kept with Mining, dropped without it")
	store["spell:Smelting"] = nil
	ns.providers.recipes._dirty = true
	-- your items: rebuilt when you level (gear you can wear now), not on every quest-log tick
	local ev = {}
	for _, x in ipairs(ns.providers.items.events) do ev[x] = true end
	check(ev.PLAYER_LEVEL_UP and not ev.QUEST_LOG_UPDATE and ev.QUEST_ACCEPTED and ev.BAG_UPDATE_DELAYED, "items: their events")
	-- an addon on and not loaded says why (load on demand, a missing dependency); only a real change asks for a reload
	local A = C_AddOns
	local saveA = { n = A.GetNumAddOns, info = A.GetAddOnInfo, loaded = A.IsAddOnLoaded, state = A.GetAddOnEnableState, lod = A.IsAddOnLoadOnDemand }
	local LIST = { { "ZzLod", true, "DEMAND_LOADED", false, true }, { "ZzDep", false, "DEP_MISSING", false, false },
		{ "ZzNew", true, nil, false, false }, { "ZzOff", false, "DISABLED", true, false, 0 } }
	_G.ADDON_DEMAND_LOADED, _G.ADDON_DEP_MISSING = "Load on Demand", "Dependency missing"
	A.GetNumAddOns = function() return #LIST end
	A.GetAddOnInfo = function(i) local a = LIST[i] return a[1], a[1], "", a[2], a[3] end
	A.IsAddOnLoaded = function(name) for _, a in ipairs(LIST) do if a[1] == name then return a[4] end end end
	A.GetAddOnEnableState = function(name) for _, a in ipairs(LIST) do if a[1] == name then return a[6] or 2 end end end
	A.IsAddOnLoadOnDemand = function(name) for _, a in ipairs(LIST) do if a[1] == name then return a[5] end end end
	ns.providers.addons._dirty = true
	local ad = T.names(ns:GetEntries(ns.providers.addons))
	local function D(n) return ad[n] and ad[n].detail or "?" end
	check(D("ZzLod"):find("Load on Demand", 1, true) and not D("ZzLod"):find("reload", 1, true), "load on demand: says so, no reload: " .. D("ZzLod"))
	check(D("ZzDep"):find("Dependency missing", 1, true) and not D("ZzDep"):find("reload", 1, true), "a missing dependency: says so: " .. D("ZzDep"))
	check(D("ZzNew"):find(".reload", 1, true), "turned on, loads after a reload: says so: " .. D("ZzNew"))
	check(D("ZzOff"):find(".reload", 1, true), "turned off, still loaded: a reload applies it: " .. D("ZzOff"))
	A.GetNumAddOns, A.GetAddOnInfo, A.IsAddOnLoaded, A.GetAddOnEnableState, A.IsAddOnLoadOnDemand = saveA.n, saveA.info, saveA.loaded, saveA.state, saveA.lod
	_G.ADDON_DEMAND_LOADED, _G.ADDON_DEP_MISSING = nil, nil
	ns.providers.addons._dirty = true
	-- a list watching ADDON_LOADED or PLAYER_LOGIN is told (those two returned before the watchers)
	ns:RegisterProvider("zzwatch", { label = "Zz", aliases = { "zzwatch" }, explicit = true, events = { "ADDON_LOADED" }, collect = function() return {} end })
	local W = ns.providers.zzwatch
	ns:GetEntries(W)
	W._collectedAt = -100
	ef.scripts.OnEvent(ef, "ADDON_LOADED", "SomeOtherAddon")
	check(W._dirty == true, "a list watching ADDON_LOADED: told")
	ns.providers.zzwatch = nil
	for i, x in ipairs(ns.providerOrder) do if x == "zzwatch" then table.remove(ns.providerOrder, i) break end end
	ns:AliasesChanged()
	-- .debug: the calls blocked once are listed, and .debug reset tries them again
	ns.db.blockedCalls = { zzcall = true }
	local brief = table.concat(ns.commands.debug.run(""), "\n")
	local reset = ns.commands.debug.run("reset")[1]
	check(brief:find("zzcall", 1, true) and reset:find("zzcall", 1, true) and next(ns.db.blockedCalls) == nil, ".debug lists the blocked calls; reset clears them: " .. reset)
	-- a command registered over another (Terminal Extras' real ones over their stand-ins): its row runs the new one
	local UI = T.UI
	local d1, d2 = { desc = "one", run = function() return { "one" } end }, { desc = "two", run = function() return { "two" } end }
	ns:RegisterCommand("zzcmd", d1)
	local function Row() for _, e in ipairs(UI:CommandEntries()) do if e.name == "zzcmd" then return e end end end
	local first = Row()
	ns:RegisterCommand("zzcmd", d2)
	check(first and first.cmd == d1 and Row().cmd == d2, "a command registered again: its row runs the new one")
	ns.commands.zzcmd = nil
	for i, x in ipairs(ns.commandOrder) do if x == "zzcmd" then table.remove(ns.commandOrder, i) break end end
	ns.commandsGen = ns.commandsGen + 1
	-- WoWamp's stand-in offers what it takes before the extras are loaded
	local stub = ns.Extras and ns.Extras.stubs and ns.Extras.stubs.wowamp
	check(stub and stub.complete and stub.complete("")[1][1] == "stop", "the radio's stand-in completes stop / next")
	-- a costly list in use (warmDirty: @stored) is read again a moment after it changed, the terminal closed
	local reads = 0
	ns:RegisterProvider("zzwarm", { label = "Zz", aliases = { "zzwarm" }, explicit = true, events = { "BAG_UPDATE_DELAYED" }, warmDirty = 2,
		collect = function() reads = reads + 1 return { { name = "Zz" } } end })
	local Wm = ns.providers.zzwarm
	ns:GetEntries(Wm)
	Wm._collectedAt, Wm._usedAt = -100, 5
	ef.scripts.OnEvent(ef, "BAG_UPDATE_DELAYED")
	T.FlushAll()
	check(reads == 2 and Wm._dirty == false and Wm._usedAt == 5, "a costly list in use: read again in the background, its last use kept")
	-- (0.50.7, review) a spell learned: this client's event for it (LEARNED_SPELL_IN_TAB is gone)
	do
		local has = {}
		for _, e in ipairs(ns.providers.spells.events) do has[e] = true end
		check(has.LEARNED_SPELL_IN_SKILL_LINE and not has.LEARNED_SPELL_IN_TAB, "spells: LEARNED_SPELL_IN_SKILL_LINE")
	end
	-- (0.50.7, review) Terminal binding Enter for a press fires UPDATE_BINDINGS: not a change to your keybinds
	do
		local K = ns.providers.keybinds
		K._dirty, K._collectedAt = false, -100
		ns.Secure.boundAt = nil
		local icl = _G.InCombatLockdown
		_G.InCombatLockdown = function() return false end
		ns.Secure.Disarm() -- (lets Enter go: the bindings Terminal set are cleared)
		_G.InCombatLockdown = icl
		check(ns.Secure.boundAt ~= nil, "Terminal's own binding change is noted")
		ef.scripts.OnEvent(ef, "UPDATE_BINDINGS")
		check(K._dirty == false, "Terminal's own Enter binding: @keybind not read again")
		ns.Secure.boundAt = GetTime() - 10
		ef.scripts.OnEvent(ef, "UPDATE_BINDINGS")
		check(K._dirty == true, "a binding of yours changed: read again")
	end
	-- (0.50.7, review) changes keep coming (selling greys): read once, that long after the last of them
	local gt = _G.GetTime
	_G.GetTime = T.clock -- (time as the timers see it)
	local t0, readAt = GetTime(), nil
	local collect = Wm.collect
	Wm.collect = function() readAt = GetTime() return collect() end
	ef.scripts.OnEvent(ef, "BAG_UPDATE_DELAYED")
	C_Timer.After(1, function() ef.scripts.OnEvent(ef, "BAG_UPDATE_DELAYED") end)
	C_Timer.After(1.8, function() ef.scripts.OnEvent(ef, "BAG_UPDATE_DELAYED") end)
	T.FlushAll()
	_G.GetTime = gt
	check(reads == 3 and readAt and readAt - t0 >= 3.7, "a stream of changes: one read, 2 s after the last: " .. reads .. " reads, at +"
		.. tostring(readAt and readAt - t0))
	ns.providers.zzwarm = nil
	for i, x in ipairs(ns.providerOrder) do if x == "zzwarm" then table.remove(ns.providerOrder, i) break end end
	ns:AliasesChanged()
	check(ns.providers.stored.warmDirty, "@stored is one")
	-- a new drop in the loot log, mail kept on its way: their lists know they changed
	local LL, MA = ns.LootLog, ns.Mail
	if LL and ns.providers.lootlog then
		ns.providers.lootlog._dirty = false
		local logWas = ns.db.lootLog
		ns.db.lootLog = {}
		LL.Add("|cff0070dd|Hitem:4445::::::::20:::::|h[Zz Blue]|h|r", "Bob", 1, nil, "loot")
		check(ns.providers.lootlog._dirty == true, "a drop logged: the loot log list changed")
		ns.db.lootLog = logWas
	end
	if MA and ns.providers.mail then
		ns.providers.mail._dirty = false
		local sentWas, guid = ns.db.mailSent, _G.UnitGUID
		_G.UnitGUID = function() return "Player-1-ZZZ" end
		MA.KeepSent({ to = "Zz", at = 1, mail = { subject = "x" } })
		_G.UnitGUID = guid
		check(ns.providers.mail._dirty == true, "mail kept on its way: the mail list changed")
		ns.db.mailSent = sentWas
	end
end
