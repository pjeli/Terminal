-- Other classes' talents (Talents.lua, 0.44.7): read through the game's view-loadout config, kept per build, listed
-- below your own class's; class: narrows to one class; Enter shows the Wowhead page.
local T = ...
local ns, UI, check = T.ns, T.UI, T.check

io.write("[other classes' talents]\n")
do
	local TL, P = ns.Talents, ns.providers.talents
	local save = { ct = _G.C_ClassTalents, consts = _G.Constants, gci = _G.GetClassInfo, gnc = _G.GetNumClasses,
		spec = _G.GetSpecializationInfoForClassID, nspec = _G.GetNumSpecializationsForClassID, uc = _G.UnitClass,
		traits = {}, cache = ns.db.talentCache, show = ns.ShowText, easy = ns.db.easyMode }
	for k, v in pairs(C_Traits) do save.traits[k] = v end
	ns.db.easyMode = false
	local VIEW = -3
	_G.Constants = _G.Constants or {}
	_G.Constants.TraitConsts = _G.Constants.TraitConsts or {}
	_G.Constants.TraitConsts.VIEW_TRAIT_CONFIG_ID = VIEW
	_G.UnitClass = function() return "Warrior", "WARRIOR" end
	local CLASSES = { { "Warrior", "WARRIOR" }, { "Mage", "MAGE" }, { "Priest", "PRIEST" }, { "Evoker", "EVOKER" } }
	_G.GetNumClasses = function() return #CLASSES end
	_G.GetClassInfo = function(i) local c = CLASSES[i]; if c then return c[1], c[2], i end end
	-- two mage specs share one tree (classic tabs in one tree): read once
	_G.GetNumSpecializationsForClassID = function(id) return id == 2 and 2 or 1 end
	_G.GetSpecializationInfoForClassID = function(id, i) return id * 10 + i end
	local TREE = { [11] = 77, [21] = 88, [22] = 88, [31] = 99, [41] = 111 }
	local viewed, inits = nil, 0
	_G.C_ClassTalents = {
		GetTraitTreeForSpec = function(spec) return TREE[spec] end,
		InitializeViewLoadout = function(spec) viewed = TREE[spec]; inits = inits + 1 end,
	}
	local NODES = {
		[88] = { { 2001, "Ice Barrier", 2, 1 }, { 2002, "Improved Frostbolt", 2, 5 }, { 2003, "Cruel Winter", 1, 3 } },
		[99] = { { 3001, "Improved Renew", 1, 3 } },
		[111] = { { 4001, "Pyre", 1, 1 } }, -- (a class the retail API names that WoW Forever doesn't have)
	}
	local function Node(tree, id) for _, n in ipairs(NODES[tree] or {}) do if n[1] == id then return n end end end
	C_Traits.GetTreeNodes = function(tree)
		if NODES[tree] then local out = {} for i, n in ipairs(NODES[tree]) do out[i] = n[1] end return out end
		return save.traits.GetTreeNodes(tree)
	end
	C_Traits.GetGroupDisplayInfoByTreeID = function(tree)
		if tree == 88 then return { { groupID = 1, displayName = "Arcane", orderIndex = 1 }, { groupID = 2, displayName = "Frost", orderIndex = 2 } } end
		if tree == 99 then return { { groupID = 1, displayName = "Holy", orderIndex = 1 } } end
		if tree == 111 then return { { groupID = 1, displayName = "Devastation", orderIndex = 1 } } end
		return save.traits.GetGroupDisplayInfoByTreeID(tree)
	end
	C_Traits.GetNodeInfo = function(config, id)
		if config == VIEW then
			local n = Node(viewed, id)
			return n and { isVisible = true, ranksPurchased = 0, maxRanks = n[4], groupIDs = { n[3] }, entryIDs = { id } } or nil
		end
		return save.traits.GetNodeInfo(config, id)
	end
	C_Traits.GetEntryInfo = function(config, e)
		if config == VIEW then return { definitionID = -e } end
		return save.traits.GetEntryInfo(config, e)
	end
	C_Traits.GetDefinitionInfo = function(d)
		if d < 0 then local n = Node(viewed, -d) return n and { spellID = 50000 + n[1], overrideName = n[2] } end
		return save.traits.GetDefinitionInfo(d)
	end

	local rcc = _G.RAID_CLASS_COLORS
	_G.RAID_CLASS_COLORS = { MAGE = { colorStr = "ff3fc7eb" } }
	ns.db.talentCache, TL.triedOthers = nil, nil
	P._dirty = true
	local by = {}
	for _, e in ipairs(ns:GetEntries(P)) do by[e.name] = e end
	local ib = by["Ice Barrier"]
	check(ib and ib.classFile == "MAGE" and ib.other and ib.detail:find("Mage", 1, true) and ib.detail:find("Frost", 1, true)
		and by["Improved Renew"] and by["Deflection"] and not by["Deflection"].other, "other classes' talents listed with class and tree: "
		.. tostring(ib and ib.detail))
	check(ib and ib.detail:find("^|cff3fc7ebMage|r") and not ib.detail:find("|cff|c", 1, true),
		"the class name in its colour, no stray colour code: " .. tostring(ib and ib.detail))
	_G.RAID_CLASS_COLORS = rcc
	check(inits == 3, "each class's tree read once (two mage specs share one), WoW Forever's classes only: " .. inits)
	check(not by["Pyre"], "a class WoW Forever doesn't have isn't listed")
	check(ns.db.talentCache and ns.db.talentCache.classes.MAGE and #ns.db.talentCache.classes.MAGE == 3, "kept in the saved variables")
	-- your own class first among equal matches
	local res = UI:Search("@talent cruel")
	check(res[1] and res[1].name == "Cruelty" and res[2] and res[2].name == "Cruel Winter", "your class first: "
		.. tostring(res[1] and res[1].name) .. ", " .. tostring(res[2] and res[2].name))
	res = UI:Search("@talent ice barrier")
	check(res[1] and res[1].name == "Ice Barrier", "another class's talent by name")
	-- class: narrows
	res = UI:Search("@talent class:mage")
	local onlyMage = #res == 3
	for _, e in ipairs(res) do onlyMage = onlyMage and e.classFile == "MAGE" end
	check(onlyMage, "class:mage: the mage's talents only: " .. #res)
	res = UI:Search("@talent class:mine")
	local mine = #res > 0
	for _, e in ipairs(res) do mine = mine and e.classFile == "WARRIOR" end
	check(mine, "class:mine: yours")
	check(#UI:Search("@talent class:pri") == 1, "class: by its start")
	check(#UI:Search("@talent mage frost") >= 2, "the class name is a word too (\"mage frost\")")
	-- Enter: the Wowhead page (its tree isn't yours to open)
	local shown
	ns.ShowText = function(_, title, text) shown = text end
	ib.activate(ib)
	check(shown == "https://www.wowhead.com/forever/spell=52001", "Enter shows the Wowhead page: " .. tostring(shown))
	-- a rebuild comes from the saved copy: no view loadout again
	P._dirty = true
	local again, third
	for _, e in ipairs(ns:GetEntries(P)) do if e.name == "Ice Barrier" then again = e end end
	check(inits == 3, "rebuilt from the saved copy")
	P._dirty = true
	for _, e in ipairs(ns:GetEntries(P)) do if e.name == "Ice Barrier" then third = e end end
	check(again and third == again, "the same row while it'd come out the same (made once)")
	check(rawget(ib, "_rank") == TL.OTHER_RANK and ib.nodeID == 2001 and ib.tab == "Frost" and ib.tabIndex == 2
		and ib.spellID == 52001 and ib.secondary and ib.secondarySecure and ib.kind == "talents"
		and ib.freqKey == "talents:MAGE:2001", "a row's fields are all there: " .. tostring(ib.freqKey))
	-- (0.44.16) other classes' rows are compact: ~800 of them were full tables of 20 fields (~1.2 MB all session)
	local cache = ns.db.talentCache
	local keepClasses = cache.classes
	local big = {}
	for _, file in ipairs({ "MAGE", "PRIEST", "ROGUE" }) do
		local list = {}
		for i = 1, 300 do
			list[i] = { 100000 + i, file .. " Talent " .. i, 60000 + i, i % 3 == 0 and "" or ("Tree" .. i % 3), i % 3, 1 + i % 5 }
		end
		big[file] = list
	end
	cache.classes = big
	TL.otherRows = {}
	P._entries, P._dirty = nil, true
	collectgarbage("collect")
	local kb0 = collectgarbage("count")
	local list = ns:GetEntries(P)
	collectgarbage("collect")
	local kb = collectgarbage("count") - kb0
	local count, most = 0, 0
	for _, e in ipairs(list) do
		if e.other then
			count = count + 1
			local n = 0
			for _ in pairs(e) do n = n + 1 end
			if n > most then most = n end
		end
	end
	check(count == 900 and most <= 7, "other classes' talents are compact rows: " .. count .. ", at most " .. most .. " fields each")
	check(kb < 700, "900 of them kept in " .. string.format("%.0f", kb) .. " KB")
	res = UI:Search("@talent talent 1")
	most = 0
	for _, e in ipairs(res) do
		local n = 0
		for _ in pairs(e) do n = n + 1 end
		if e.other and n > most then most = n end
	end
	check(#res > 0 and most <= 8, "searched: only the score added to them: " .. most)
	check(res[1] and res[1].detail and res[1].detail:find(" ranks?$"), "their detail worked out when read: "
		.. tostring(res[1] and res[1].detail))
	cache.classes = keepClasses
	TL.otherRows = {}
	P._dirty = true
	-- first asked in combat: nothing then, read once combat is over (the list made again)
	ns.db.talentCache, TL.triedOthers = nil, nil
	local icl = _G.InCombatLockdown
	_G.InCombatLockdown = function() return true end
	P._dirty = true
	by = {}
	for _, e in ipairs(ns:GetEntries(P)) do by[e.name] = e end
	check(not by["Ice Barrier"] and by["Deflection"], "in combat: your own only for now")
	T.FlushAll()
	check(not P._dirty, "still in combat: not made again yet")
	_G.InCombatLockdown = function() return false end
	T.FlushAll()
	by = {}
	for _, e in ipairs(ns:GetEntries(P)) do by[e.name] = e end
	check(by["Ice Barrier"], "combat over: the other classes read and listed")
	_G.InCombatLockdown = icl
	-- (0.54.1, a player: "healing talents", "shaman crit talents", "druid regen talents" found nothing; "talents" with an
	-- s found nothing) a talent is found by what it does, its spell's description; one not sent yet is asked for, and
	-- found once it arrives
	do
		local spellWas = { desc = C_Spell.GetSpellDescription, cached = C_Spell.IsSpellDataCached, ask = C_Spell.RequestLoadSpellData }
		local DESC = { [53001] = "Increases the amount healed by your Renew spell by 15%.", [52001] = "Absorbs 450 damage. Lasts 1 min.",
			[52002] = "Reduces the casting time of your Frostbolt spell by 0.5 sec." }
		local requested = {}
		C_Spell.GetSpellDescription = function(id) return DESC[id] or "" end
		C_Spell.IsSpellDataCached = function(id) return DESC[id] ~= nil end
		C_Spell.RequestLoadSpellData = function(id) requested[id] = true end
		ns.db.talentDesc = nil
		TL.ForgetDescAsks()
		TL.otherRows = {}
		P._dirty = true
		local function Names(rows)
			local t = {}
			for _, e in ipairs(rows) do if e.kind == "talents" then t[#t + 1] = e.name end end
			table.sort(t)
			return table.concat(t, " | ")
		end
		check(Names(UI:Search("@talent healed")) == "Improved Renew", "by what it does: \"healed\" is Improved Renew's: " .. Names(UI:Search("@talent healed")))
		check(Names(UI:Search("priest heal talents")) == "Improved Renew", "\"priest heal talents\" (talents with an s): " .. Names(UI:Search("priest heal talents")))
		check(Names(UI:Search("mage talents")):find("Ice Barrier", 1, true) and Names(UI:Search("talents absorbs")) == "Ice Barrier",
			"\"mage talents\", \"talents absorbs\": " .. Names(UI:Search("talents absorbs")))
		check(requested[52003] and not requested[53001], "one not sent yet (Cruel Winter's) is asked for")
		check(Names(UI:Search("@talent chill")) == "", "not found by it yet")
		DESC[52003] = "Your Frost spells have a 10% chance to chill the target."
		TL.descFrame:GetScript("OnEvent")(TL.descFrame, "SPELL_DATA_LOAD_RESULT", 52003, true)
		T.FlushAll()
		check(Names(UI:Search("@talent chill")) == "Cruel Winter", "it came in: found by it: " .. Names(UI:Search("@talent chill")))
		check(ns.db.talentDesc and ns.db.talentDesc.d[52003] and ns.db.talentDesc.d[52003]:find("^your frost spells"), "kept, lowercase")
		C_Spell.GetSpellDescription, C_Spell.IsSpellDataCached, C_Spell.RequestLoadSpellData = spellWas.desc, spellWas.cached, spellWas.ask
		ns.db.talentDesc = nil
		TL.ForgetDescAsks()
		TL.otherRows = {}
		P._dirty = true
	end
	-- (review) a description that never comes: another class's rows made again at most TL.WHOLE_TRIES times, then kept
	do
		local spellWas = { desc = C_Spell.GetSpellDescription, cached = C_Spell.IsSpellDataCached, ask = C_Spell.RequestLoadSpellData }
		C_Spell.GetSpellDescription = function() return "" end
		C_Spell.IsSpellDataCached = function() return false end
		C_Spell.RequestLoadSpellData = function() end
		ns.db.talentDesc = nil
		TL.ForgetDescAsks()
		TL.otherRows = {}
		local builds, last = 0, nil
		for _ = 1, 6 do
			P._dirty = true
			ns:GetEntries(P)
			local m = TL.otherRows.MAGE
			if m and m ~= last then builds = builds + 1 end
			last = m
		end
		C_Spell.GetSpellDescription, C_Spell.IsSpellDataCached, C_Spell.RequestLoadSpellData = spellWas.desc, spellWas.cached, spellWas.ask
		ns.db.talentDesc = nil
		TL.ForgetDescAsks()
		TL.otherRows = {}
		P._dirty = true
		check(builds == (TL.WHOLE_TRIES or 3) and builds < 6, "a description never sent: the mage's rows made a few times, then kept: " .. builds)
	end
	-- (0.54.1, a druid player: "nothing for druids at all") a spec the game can't show (a retail spec WoW Forever lacks)
	-- leaves the class's other trees read: not the whole class, and every other class with it, dropped
	do
		local nspec, specInfo, init = _G.GetNumSpecializationsForClassID, _G.GetSpecializationInfoForClassID, C_ClassTalents.InitializeViewLoadout
		_G.GetNumSpecializationsForClassID = function(id) return id == 11 and 2 or nspec(id) end
		_G.GetSpecializationInfoForClassID = function(id, i) if id == 11 then return 1100 + i end return specInfo(id, i) end
		TREE[1101], TREE[1102] = 121, 99
		C_ClassTalents.InitializeViewLoadout = function(spec)
			if spec == 1101 then error("no such spec here") end
			return init(spec)
		end
		local rows = TL.ReadClass(11, 60)
		check(rows and #rows == 1 and rows[1][2] == "Improved Renew", "one spec failing: the other's talents still read: " .. tostring(rows and #rows))
		C_ClassTalents.InitializeViewLoadout = function() error("none") end
		check(TL.ReadClass(11, 60) == nil, "every spec failing: none (the view loadout isn't there)")
		_G.GetNumSpecializationsForClassID, _G.GetSpecializationInfoForClassID, C_ClassTalents.InitializeViewLoadout = nspec, specInfo, init
		TREE[1101], TREE[1102] = nil, nil
	end
	-- (0.54.5, the player: "druid talents" found nothing) WoW Forever has nine classes, GetNumClasses says 9, and the
	-- Druid's id is 11: every id up to the highest is read, each class once (an id the client lacks may answer another's)
	do
		local gnc, gci = _G.GetNumClasses, _G.GetClassInfo
		CLASSES[11] = { "Druid", "DRUID" }
		_G.GetNumClasses = function() return 4 end
		_G.GetClassInfo = function(i)
			if i == 6 then return "Mage", "MAGE", 2 end -- (a class Forever lacks: another's answer)
			return gci(i)
		end
		TREE[111] = 131
		NODES[131] = { { 5001, "Furor", 1, 5 } }
		local groups = C_Traits.GetGroupDisplayInfoByTreeID
		C_Traits.GetGroupDisplayInfoByTreeID = function(tree)
			if tree == 131 then return { { groupID = 1, displayName = "Restoration", orderIndex = 3 } } end
			return groups(tree)
		end
		ns.db.talentCache, TL.triedOthers = nil, nil
		TL.otherRows = {}
		inits = 0
		P._dirty = true
		local found, mages = nil, 0
		for _, e in ipairs(ns:GetEntries(P)) do
			if e.name == "Furor" then found = e end
			if e.name == "Ice Barrier" then mages = mages + 1 end
		end
		check(found and found.classFile == "DRUID" and found.tab == "Restoration", "the Druid (id 11, past GetNumClasses) is read")
		check(mages == 1 and inits == 4, "each class once, the stray id's answer not again: " .. mages .. " / " .. inits)
		check(#UI:Search("@talent class:druid") == 1, "class:druid finds it")
		CLASSES[11], TREE[111], NODES[131] = nil, nil, nil
		_G.GetNumClasses, _G.GetClassInfo, C_Traits.GetGroupDisplayInfoByTreeID = gnc, gci, groups
		ns.db.talentCache, TL.triedOthers = nil, nil
		TL.otherRows = {}
		P._dirty = true
	end
	-- a client without the view loadout: none, nothing kept, not asked again this session
	ns.db.talentCache, TL.triedOthers = nil, nil
	_G.C_ClassTalents = nil
	P._dirty = true
	by = {}
	for _, e in ipairs(ns:GetEntries(P)) do by[e.name] = e end
	check(by["Deflection"] and not by["Ice Barrier"] and ns.db.talentCache == nil and TL.triedOthers, "no view loadout: your own only")

	for k, v in pairs(save.traits) do C_Traits[k] = v end
	_G.C_ClassTalents, _G.Constants, _G.GetClassInfo, _G.GetNumClasses = save.ct, save.consts, save.gci, save.gnc
	_G.GetSpecializationInfoForClassID, _G.GetNumSpecializationsForClassID, _G.UnitClass = save.spec, save.nspec, save.uc
	ns.db.talentCache, ns.ShowText, ns.db.easyMode, TL.triedOthers = save.cache, save.show, save.easy, nil
	P._dirty = true
end

io.write("[talents: the spellbook tab isn't the talents (0.49.2 review)]\n")
do
	-- on this client the spellbook and the talents are both tabs of PlayerSpellsFrame
	local TL = ns.Talents
	local was = { psf = _G.PlayerSpellsFrame, cuf = _G.ClassicUIForeverTalents, print = ns.Print, psu = _G.PlayerSpellsUtil,
		ttf = _G.ToggleTalentFrame, cl = _G.InCombatLockdown }
	_G.ClassicUIForeverTalents = nil
	_G.InCombatLockdown = function() return false end
	local W = T.Obj("Frame"); W.shown = true; W.__name = "PlayerSpellsFrame"; _G.PlayerSpellsFrame = W
	W.SpellBookFrame = T.Obj("Frame"); W.SpellBookFrame.shown = true
	W.TalentsFrame = T.Obj("Frame"); W.TalentsFrame.shown = false
	ns.providers.talents._dirty = true
	local row
	for _, e in ipairs(ns:GetEntries(ns.providers.talents)) do if not e.other then row = e break end end
	check(TL.IsOpen() == false and row and row.isOpen(row) == false,
		"the window showing its spellbook: the talents aren't open, so Enter on a talent presses the Talents key")
	local panel
	for _, e in ipairs(ns:GetEntries(ns.providers.panels)) do if e.key == "Talents" then panel = e end end
	check(panel and panel.isOpen(panel) == false, "...and the Talents panel row too")
	W.SpellBookFrame.shown, W.TalentsFrame.shown = false, true
	local root, name = TL.Window()
	check(TL.IsOpen() == true and root == W.TalentsFrame and name == "PlayerSpellsFrame",
		"its talents tab showing: open, and the nodes are looked for there")
	-- no route to press (no key, no button): said, never opened from Terminal's code (the window held what it wrote)
	local opened, said = false, nil
	_G.PlayerSpellsUtil = { OpenToClassTalentsTab = function() opened = true end, ToggleClassTalentFrame = function() opened = true end }
	_G.ToggleTalentFrame = function() opened = true end
	ns.Print = function(_, msg) said = msg end
	W.TalentsFrame.shown = false
	if row then row.activate(row) end
	T.FlushAll()
	check(row and not opened and said and said:find("Open your talents", 1, true),
		"the fallback with the talents closed: said where to open them, nothing opened from here: " .. tostring(said))
	_G.PlayerSpellsFrame, _G.ClassicUIForeverTalents, ns.Print, _G.PlayerSpellsUtil = was.psf, was.cuf, was.print, was.psu
	_G.ToggleTalentFrame, _G.InCombatLockdown = was.ttf, was.cl
	ns.providers.talents._dirty = true
end
