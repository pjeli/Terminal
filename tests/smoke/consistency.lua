-- The consistency pass (0.44.11): what the footer and the row menu say a row does is what it does, Simple and Advanced
-- alike; similar rows behave alike; one wording for one thing.
local T = ...
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local E = ns.Easy

io.write("[consistency]\n")

-- every list says what Enter (and Shift+Enter) does on its rows: no generic "open"/"more" left
do
	local generic, seen = {}, 0
	for _, id in ipairs(ns.providerOrder) do
		local p = ns.providers[id]
		local src = p.collect and debug.getinfo(p.collect, "S").source or ""
		-- (only the addon's own lists: the tests make others)
		local own = src:find("^@Terminal/") and not src:find("tests", 1, true)
		if own then seen = seen + 1 end
		if own and not E.VERBS[id] then generic[#generic + 1] = id end
	end
	check(seen >= 25 and #generic == 0, "every kind has its verbs (" .. seen .. " lists): missing " .. table.concat(generic, ", "))
	local function V(e) local a, b = E.Verbs(e) return tostring(a) .. "/" .. tostring(b) end
	local use = function() end
	-- a copy of the items list (@consumable, @mats) says what the items list says
	check(V({ kind = "consumables", secondary = use }) == "show in bags/use", "@consumable rows: " .. V({ kind = "consumables", secondary = use }))
	-- rows of one kind that differ
	check(V({ kind = "items", slotId = 13, secondary = use }) == "show on character/use", "an equipped item: shown on the character")
	check(V({ kind = "gear", slotId = 5, equipLoc = "INVTYPE_HEAD", secondary = use }) == "show on character/nil"
		and V({ kind = "gear", equipLoc = "INVTYPE_HEAD", secondary = use }) == "show in bags/equip",
		"worn gear: nothing to equip; gear in your bags: equip")
	-- (0.45.21) the same rows in @item say the same; worn gear with a use of its own: use
	check(V({ kind = "items", slotId = 5, equipLoc = "INVTYPE_HEAD", secondary = use }) == "show on character/nil"
		and V({ kind = "items", equipLoc = "INVTYPE_HEAD", secondary = use }) == "show in bags/equip"
		and V({ kind = "items", slotId = 13, equipLoc = "INVTYPE_TRINKET", onUse = true, secondary = use }) == "show on character/use",
		"equipment in @item: as @gear (a worn trinket with a use: use)")
	check(V({ kind = "spells", passive = true, secondary = use }) == "show in spellbook/nil" and V({ kind = "spells", secondary = use }) == "show in spellbook/cast",
		"a passive spell: nothing to cast")
	check(V({ kind = "talents", other = true, secondary = use }) == "Wowhead link/link in chat", "another class's talent: Enter is Wowhead")
	check(V({ kind = "equipmentset", secondary = use }) == "equip/show in manager" and V({ kind = "macros", secondarySecure = {} }) == "run/show in Macros"
		and V({ kind = "mounts", secondary = use }) == "summon/show in journal" and V({ kind = "cvars", secondary = use }) == "edit/reset to default"
		and V({ kind = "quests", secondary = use }) == "show in quest log/track" and V({ kind = "maps", pos = { x = 0.5, y = 0.5 }, secondary = use }) == "show on map/set waypoint",
		"sets equip, macros run, mounts summon, CVars edit, quests track, a place's own spot sets a waypoint (a zone's: world.lua)")
	check(V({ kind = "terminal", presetId = "x" }) == "apply/nil" and V({ kind = "calc", secondary = use }) == "show in chat/put in the chat box",
		"themes apply; the calculator shows in chat")
	-- no Shift+Enter: none said (the @who ask row, an addon's options row)
	local ask = ns.Social.WhoAskRow("@who orc")
	check(V(ask) == "ask the server/nil", "@who's ask row: asks the server, no Shift+Enter: " .. V(ask))
	check(V({ kind = "addons", opt = {} }) == "options/nil", "an addon's options row: no Shift+Enter")
	check(V({ kind = "addons", launch = {}, secondary = use }) == "open/turn on/off", "an addon with a minimap button")
	-- printing in your own chat window is "show in chat" everywhere
	check(V({ kind = "combatlog", secondary = use }) == "show in chat/put in the chat box" and V({ kind = "gold", secondary = use }) == "show in chat/put in the chat box"
		and V({ kind = "stored", secondary = use }) == "show in bags/show in chat", "one name for printing in your chat window")
	-- a chain's row: Enter walks on, Shift+Enter is the row's own Enter
	local bar = { kind = "reagent", name = "Thorium Bar", itemID = 12359, activate = use }
	local walk = ns.Pipes.WalkView(bar, "thorium belt > mats", "mats")
	check(V(walk) == "where to get it/show in bags", "a chain's reagent: where to get it, Shift+Enter shows it: " .. V(walk))
end

-- the row menu lists each action once
do
	local function Labels(e)
		UI.results, UI.sel = { e }, 1
		UI:ShowRowMenu(1)
		local m, seen, dup = _G.TerminalRowMenu, {}, nil
		local labels = {}
		for _, b in ipairs(m.lines) do
			if b:IsShown() then
				local l = b.fs:GetText()
				labels[#labels + 1] = l
				if seen[l] then dup = l end
				seen[l] = true
			end
		end
		UI:HideRowMenu()
		return labels, dup
	end
	UI:Open(""); FlushAll()
	local chatbox = { macro = function() return "/run C_Test.ChatBox()" end } -- (a stand-in: never run)
	local ach = { kind = "achievements", name = "Level 10", link = "|Hachievement:6|h[Level 10]|h", secondary = function() end,
		secondarySecure = chatbox }
	local labels, dup = Labels(ach)
	check(not dup and labels[2] == "Link in chat", "achievements: Link in chat once: " .. table.concat(labels, ", "))
	local gold = { kind = "gold", name = "You", shareLink = function() return "12g" end, secondary = function() end, secondarySecure = chatbox }
	labels, dup = Labels(gold)
	local both = false
	for _, l in ipairs(labels) do if l == "Link in chat" then both = true end end
	check(not dup and not both and labels[2] == "Put in the chat box", "gold: the chat box once: " .. table.concat(labels, ", "))
	labels = Labels(ns.Social.WhoAskRow("@who orc"))
	check(#labels == 2 and labels[1] == "Ask the server", "@who's ask row: no chat lines (it isn't a result): " .. table.concat(labels, ", "))
	-- (0.44.16) a row whose Shift+Enter the verbs say is none gets no second line; Enter's verb a link in chat: not twice
	local hearth = { kind = "items", name = "Hearthstone", itemID = 6948, link = "item:6948", secondary = function() end,
		secondarySecure = { macro = function() return "/use item:6948" end } }
	local use = E.ActionView(hearth, E.ACTIONS.use)
	labels, dup = Labels(use)
	local more = false
	for _, l in ipairs(labels) do if l == "More" then more = true end end
	check(not dup and labels[1] == "Use" and not more, "use hearthstone: Use once, no second line doing the same: " .. table.concat(labels, ", "))
	labels, dup = Labels(E.ActionView(hearth, E.ACTIONS.link))
	check(not dup and labels[1] == "Link in chat", "link hearthstone: Link in chat once: " .. table.concat(labels, ", "))
	for _, row in ipairs({ { kind = "gear", name = "Sword", itemID = 3, slotId = 16, equipLoc = "INVTYPE_WEAPON", secondary = function() end },
		{ kind = "spells", name = "Dual Wield", passive = true, secondary = function() end } }) do
		labels = Labels(row)
		more = false
		for _, l in ipairs(labels) do if l == "More" then more = true end end
		check(not more and #labels > 1, row.kind .. " with no Shift+Enter (worn, passive): no \"More\" line: " .. table.concat(labels, ", "))
	end
	UI:Hide(); FlushAll()
end

-- Advanced's footer says what the selected row does too; the armed line says the press's verb
do
	local was = ns.db.easyMode
	ns.db.easyMode = false
	UI:Open("hearthstone"); FlushAll()
	local h = UI.hints:GetText() or ""
	check(h:find("show in bags", 1, true) and h:find("use", 1, true) and not h:find("Enter|r open", 1, true),
		"Advanced footer: the row's verbs: " .. h)
	UI:SetQuery("zzqqxxww", 8); FlushAll()
	h = UI.hints:GetText() or ""
	check(h:find("kind", 1, true), "nothing to run: the command line's own keys: " .. h)
	UI:SetQuery("hearthstone", 11); FlushAll()
	local row = UI.Results()[1]
	local se = row and UI.SecureView(row, true)
	if se then
		UI:TryArmSecure(se)
		local st = UI.status:GetText() or ""
		check(st:find("Press Enter: use", 1, true), "armed: the press's own verb: " .. st)
		UI:Disarm()
	end
	UI:Hide(); FlushAll()
	ns.db.easyMode = was
end

-- the combat log's Enter shows its line like the other lists (no "Terminal:" prefix)
do
	local out, printed = {}, {}
	local o, p = ns.Output, _G.print
	ns.Output = function(_, lines) for _, l in ipairs(lines) do out[#out + 1] = l end end
	_G.print = function(m) printed[#printed + 1] = m end
	local keep = ns.db.combatLog
	ns.db.combatLog = {}
	ns.CombatLog.Add({ what = "killed", who = "Hogger", spell = "Mortal Strike", amount = 300 })
	local CL = ns.providers.combatlog
	CL._dirty = true
	local rows = ns:GetEntries(CL)
	if rows[1] and rows[1].activate then rows[1].activate(rows[1]) end
	ns.Output, _G.print = o, p
	check(rows[1] and #out == 1 and #printed == 0, "combat log: shown like other lists: " .. #out .. " " .. #printed)
	ns.db.combatLog = keep
	CL._dirty = true
end

-- Simple mode doesn't teach Advanced syntax: Down's help rows, the commands' descriptions and what they print
do
	local was = ns.db.easyMode
	ns.db.easyMode = true; UI:EasyChanged()
	local lines = {}
	local saved = { recent = ns.db.recent, freq = ns.db.freq }
	ns.db.recent, ns.db.freq = {}, {}
	UI:Open(""); FlushAll()
	UI.showRecent = true
	for _, e in ipairs(UI:SearchText("")) do lines[#lines + 1] = e.name end
	local all = table.concat(lines, " | ")
	check(#lines > 0 and not all:find("@", 1, true) and not all:find(">>", 1, true), "Simple: Down's help rows have no @ or >>: " .. all)
	UI.showRecent = nil
	UI:Hide(); FlushAll()
	ns.db.recent, ns.db.freq = saved.recent, saved.freq
	for _, name in ipairs({ "forget", "weights" }) do
		local c = ns.commands[name]
		check(c and not c.desc:find("@", 1, true), "." .. name .. "'s description has no @kind: " .. tostring(c and c.desc))
	end
	ns.db.easyMode = was; UI:EasyChanged()
end

-- action words reach every kind they make sense for; Alt+` keeps the action (do:use)
do
	local A = E.ACTIONS
	check(A.equip.map.equipmentset and A.wear.map.equipmentset, "equip / wear: equipment sets too")
	check(A.link.map.recipes and A.link.map.talents and A.link.map.lootlog and A.link.map.items, "link: recipes, talents, drops, items too")
	check(A.where.map.dungeon and A.where.map.raid and A.where.map.mailbox, "where: entrances and mailboxes too")
	-- "link" on a row whose Shift+Enter is something else: a link in the chat box (the game opens it)
	local item = { kind = "items", name = "Hearthstone", itemID = 6948, link = "item:6948", secondary = function() end }
	local v = E.ActionView(item, A.link)
	check(v ~= item and v.secure and v.secure.macro and E.Verbs(v) == "link in chat", "link hearthstone: Enter links it: " .. tostring(E.Verbs(v)))
	-- Alt+` writes the action as do:<word>, which Advanced understands
	local adv = E.ToAdvanced("use hearthstone")
	check(adv:find("do:use", 1, true) and adv:find("hearthstone", 1, true), "Alt+`: use hearthstone -> " .. adv)
	check(not E.ToAdvanced("nearest innkeeper"):find("do:", 1, true), "nearest stays sort:distance")
	check(ns.Filters.Parse("do:use") and ns.Filters.ActionOf("do:use") == A.use and not ns.Filters.ActionOf("do:zzz"), "do: is a known key")
	check(E.IsAdvancedWord("do:use"), "Simple mode refuses do: (it's Advanced syntax)")
	local was = ns.db.easyMode
	ns.db.easyMode = false
	local res = UI:SearchText("@items do:use hearthstone")
	local r = res[1]
	check(r and r.actionVerb == "use" and E.Verbs(r) == "use" and UI.action == A.use, "Advanced do:use: Enter uses it: " .. tostring(r and r.name) .. " " .. tostring(r and E.Verbs(r)))
	res = UI:SearchText("do:use hearthstone")
	check(res[1] and res[1].actionVerb == "use", "do:use with no @kind: the action's own lists")
	UI:SearchText("hearthstone")
	ns.db.easyMode = was
end

-- the two .help texts cover the same things, each in its own words
do
	local was = ns.db.easyMode
	ns.db.easyMode = false
	local adv = table.concat(ns:FindCommand("help").run("") or {}, " ")
	ns.db.easyMode = true
	local simple = table.concat(ns:FindCommand("help").run("") or {}, " ")
	ns.db.easyMode = was
	for _, w in ipairs({ "mats for thorium belt", "where should i level", "what killed me", "Tab+`", "right-click", "Alt+click", "Ctrl+Enter",
		"nearest unlearned flight master", "guild blacksmith", "spells not on my bars", "quests to drop", "recipes i'm missing", "recipes i can learn now" }) do
		local lw = w:lower()
		check(adv:lower():find(lw, 1, true) and simple:lower():find(lw, 1, true), "both helps say \"" .. w .. "\"")
	end
	check(adv:find("> mats", 1, true) and not simple:find(">", 1, true), "chains: Advanced shows >, Simple doesn't")
end

-- Tab in the game's own text box (combat, after Ctrl+C) does what it does in the drawn prompt
do
	local was = ns.db.easyMode
	ns.db.easyMode = true; UI:EasyChanged()
	UI:Open(""); FlushAll()
	local cats = 0
	local real = UI.EasyTab
	UI.EasyTab = function(self) cats = cats + 1 return true end -- (a category row: picked)
	local moved = 0
	local realMove = UI.Move
	UI.Move = function(self, d) moved = moved + 1 end
	UI.edit.scripts.OnTabPressed(UI.edit)
	UI.EasyTab, UI.Move = real, realMove
	check(cats == 1 and moved == 0, "Simple: Tab in the real box goes to the categories, not down the list (" .. cats .. ", " .. moved .. ")")
	UI:Hide(); FlushAll()
	ns.db.easyMode = was; UI:EasyChanged()
end

local function Upvalue(fn, name)
	for i = 1, 200 do
		local n, v = debug.getupvalue(fn, i)
		if not n then return nil end
		if n == name then return v end
	end
end

-- similar rows behave alike: a mailbox opens the map on it as an entrance does; a quest from your log isn't listed
-- again as its Questie copy; a nearest list keeps what each NPC is
do
	local I, M = ns.Integrations, ns.Maps
	local box = I.SpotRow({ name = "Mailbox", key = "1-1", kind = "mailbox", ui = 1453, px = 50, py = 60, zone = "Stormwind City" })
	check(box.secure == M.SECURE and box.mapID == 1453 and box.after == I.SpotAfter and box.secondary == I.PinObject,
		"a mailbox: Enter opens the map on it (as an entrance), Shift+Enter pins it")
	check(table.concat({ E.Verbs(box) }, "/") == "show on map/set waypoint", "and says so")
	check(M.PinLine("set", "Mailbox", "Stormwind City") == "Waypoint set on Mailbox (Stormwind City)" and M.PinLine("moved", "Hogger") == "Waypoint moved to Hogger",
		"one wording for where the map pin went")
	local Scan = Upvalue(UI.SearchText, "Scan")
	local res = Scan.OneQuest({ { kind = "quests", questID = 5, name = "Wolves" }, { kind = "questie", key = 5, name = "Wolves" },
		{ kind = "questie", key = 6, name = "Wolves Too" } })
	check(#res == 2 and res[1].kind == "quests" and res[2].key == 6, "a quest in your log: its Questie copy isn't listed too")
	local npc = { _compact = true, key = 7, name = "Brom", sub = "Mining Trainer" }
	local v = Scan.NearView(npc, 120)
	check(v.detail == "120 yd  Mining Trainer" and v.nearRest == "Mining Trainer", "nearest: the distance and what it is: " .. tostring(v.detail))
end

-- Ctrl+Enter keeps the terminal open for a press that opens no window (using an item); a window's press still closes it
do
	local was = ns.db.easyMode
	ns.db.easyMode = false
	UI:Open("hearthstone"); FlushAll()
	local row = UI.Results()[1]
	local se = row and UI.SecureView(row, true)
	check(se and UI.HoldFor(se, true) and not UI.HoldFor(se, false), "using an item with Ctrl: held open")
	if se then
		UI:Activate(nil, { keepOpen = true, secondary = true })
		UI:FinishSecure()
		check(UI:IsShown(), "Ctrl+Enter on a use press: the terminal stays")
	end
	UI:Hide(); FlushAll()
	check(not UI.HoldFor({ isOpen = function() return false end }, true), "a window's press (it has its own isOpen): closes as before")
	-- (0.44.16) always pressed, but it opens a window (the achievement window, a journal, an options page): closes too
	local ach = ns:GetEntries(ns.providers.achievements)[1]
	check(ach and not UI.HoldFor(UI.SecureView(ach, false), true), "an achievement with Ctrl: its window's press closes the terminal")
	local mount = ns:GetEntries(ns.providers.mounts)[1]
	check(mount and not UI.HoldFor(UI.SecureView(mount, true), true), "a mount's journal with Ctrl: closes too")
	local slash
	for _, e in ipairs(ns:GetEntries(ns.providers.slash)) do if e.secure and not e.emote then slash = e break end end
	check(slash and UI.HoldFor(UI.SecureView(slash, false), true), "a slash command with Ctrl: held open still")
	-- (a client with OpenAchievementFrameToAchievement: the /run line pressed; WoW Forever's key alone, 1.3.8)
	local openWas = rawget(_G, "OpenAchievementFrameToAchievement")
	_G.OpenAchievementFrameToAchievement = function() end
	UI:Open("@achievement " .. (ach and ach.name or "?")); FlushAll()
	check(UI.Results()[1] and ach and UI.Results()[1].name == ach.name, "(the achievement found)")
	UI:Activate(nil, { keepOpen = true })
	UI:FinishSecure()
	check(not UI:IsShown(), "Ctrl+Enter on an achievement: closed once the game pressed it")
	_G.OpenAchievementFrameToAchievement = openWas
	UI:Hide(); FlushAll()
	ns.db.easyMode = was
end

-- the mount journal, the chat box, the achievement window and Terminal's options are opened by the game
do
	local mrows = ns.providers.mounts and ns:GetEntries(ns.providers.mounts) or {}
	local m = mrows[1]
	-- (0.46.2: the collections key, no /run line, nothing typed into the journal's search box)
	local spec = m and m.secondarySecure
	check(m and spec and spec.binding == "TOGGLECOLLECTIONS" and not spec.macro, "mounts: the journal opened by the collections key: " .. tostring(spec and (spec.binding or spec.macro)))
	local srows = ns:GetEntries(ns.providers.slash)
	local sl
	for _, e in ipairs(srows) do if e.name == "/reload" or e.name == "/rl" then sl = e break end end
	sl = sl or srows[1]
	local smac = sl and sl.secondarySecure and sl.secondarySecure.macro(sl)
	check(smac and smac:find("C_Timer.After", 1, true) and smac:find(sl.name, 1, true), "slash Shift+Enter: the chat box opened by the game: " .. tostring(smac))
	local calc = ns.Calc.Entry("2*3")
	check(calc and calc.shareLink and calc.shareLink(calc) == calc.sum .. " = " .. calc.answer and calc.secondarySecure,
		"the calculator: one text everywhere, the chat box opened by the game")
	local arows = ns:GetEntries(ns.providers.achievements)
	local a = arows[1]
	-- (with the game's call: a /run line turns the window to it; without (WoW Forever, 1.3.8): no /run line, the key
	-- alone, not pressed while the window shows. Forever's ToggleAchievementFrame opens Legacy Challenges: run from a
	-- /run line, it ran the Legacy window's code tainted)
	local callWas = rawget(_G, "OpenAchievementFrameToAchievement")
	_G.OpenAchievementFrameToAchievement = function() end
	local amac = a and a.secure and a.secure.macro(a)
	check(amac and amac:find("OpenAchievementFrameToAchievement(" .. a.key .. ")", 1, true) and not amac:find("ToggleAchievementFrame", 1, true),
		"achievements: the window opened by the game: " .. tostring(amac))
	_G.OpenAchievementFrameToAchievement = nil
	-- (1.3.12, review: Forever's bindings have no TOGGLEACHIEVEMENT: the achievement button, Legacy.lua's ChallengesMacro)
	local tlWas = rawget(_G, "ToggleLegacySystemUI")
	_G.ToggleLegacySystemUI = function() end
	local fmac = a and a.secure and a.secure.macro(a)
	local legacyWas = ns.Legacy and ns.Legacy.ChallengesShown
	if ns.Legacy then ns.Legacy.ChallengesShown = function() return true end end
	check(fmac == "/click AchievementMicroButton" and (not ns.Legacy or a.isOpen(a) == true),
		"WoW Forever: no /run line, the achievement button, not pressed while Challenges shows: " .. tostring(fmac))
	if ns.Legacy then ns.Legacy.ChallengesShown = legacyWas end
	_G.ToggleLegacySystemUI = tlWas
	check(a.secure.macro(a) == nil and a.secure.binding == "TOGGLEACHIEVEMENT", "neither: the achievement key")
	_G.OpenAchievementFrameToAchievement = callWas
	local trows = ns:GetEntries(ns.providers.terminal)
	check(trows[1] and trows[1].secure and trows[1].secure.macro, "Terminal Options: opened by the game")
end

-- loot rows in their quality's colour; AtlasLoot rows link on Shift+Enter
do
	local LL = ns.LootLog
	local iqc = _G.ITEM_QUALITY_COLORS
	_G.ITEM_QUALITY_COLORS = { [3] = { hex = "|cff0070dd" }, [4] = { hex = "|cffa335ee" } }
	local keep = ns.db.lootLog
	ns.db.lootLog = {}
	LL.Add("|cff0070dd|Hitem:4444::::::::20:::::|h[Blue Thing]|h|r", "Bob", 1, nil, "loot")
	local p = ns.providers.lootlog
	p._dirty = true
	local r = ns:GetEntries(p)[1]
	check(r and r.color == "|cff0070dd", "a drop in its quality's colour: " .. tostring(r and r.color))
	ns.db.lootLog = keep
	p._dirty = true
	local meta = ns.Integrations.loot and ns.Integrations.loot.meta
	if meta then
		local q = C_Item.GetItemQualityByID
		C_Item.GetItemQualityByID = function() return 4 end
		local row = setmetatable({ _compact = true, key = 1, itemID = 2589, name = "Linen Cloth" }, meta)
		check(row.color == "|cffa335ee" and row.secondarySecure and table.concat({ E.Verbs(row) }, "/") == "show in AtlasLoot/link in chat",
			"AtlasLoot rows: coloured, Shift+Enter links them")
		C_Item.GetItemQualityByID = q
	end
	_G.ITEM_QUALITY_COLORS = iqc
end

-- a chain's "gathered from" row is a real row: shown on the map at its spot, sent with the rest
do
	local P, I = ns.Pipes, ns.Integrations
	local save = { field = I.ItemField, name = I.ObjectName, spawn = I.NearestSpawn, here = I.Here }
	I.ItemField = function(id, f) if f == "objectDrops" then return { 1731, 1732 } end end
	I.ObjectName = function(id) return "Copper Vein" end
	I.NearestSpawn = function(oids) return #oids == 2 and { ui = 1429, px = 40, py = 50, zone = "Elwynn Forest", d = 80 } or nil end
	I.Here = function() return { cont = 0, x = 0, y = 0 } end
	local rows = P.Run("sources", { { kind = "items", key = 2770, itemID = 2770, name = "Copper Ore" } })
	local vein
	for _, e in ipairs(rows) do if e.name == "Copper Vein" then vein = e end end
	check(vein and not vein.noActivate and vein.secure == ns.Maps.SECURE and vein.px == 40 and vein.detail:find("80 yd", 1, true),
		"gathered from: at the spot nearest you, Enter shows it on the map: " .. tostring(vein and vein.detail))
	check(vein and #ns.Share.GroupRows({ vein }) == 1, "and it's sent with the others (>>>, All N)")
	I.ItemField, I.ObjectName, I.NearestSpawn, I.Here = save.field, save.name, save.spawn, save.here
end

-- one wording for one thing: levels, counts, progress, slot names, times, messages
do
	check(ns.Ago(30) == "just now" and ns.Ago(600) == "10 min ago" and ns.Ago(7200) == "2 h ago" and ns.Ago(200000) == "2 d ago",
		"a time ago, said one way (the logs and experience alike)")
	check(ns.SlotText(16) == (_G.INVTYPE_WEAPONMAINHAND or "Main Hand") and ns.SlotText(11) == (_G.INVTYPE_FINGER or "Finger"),
		"slot names: the game's own")
	local qrows = ns:GetEntries(ns.providers.quests)
	local q
	for _, e in ipairs(qrows) do if e.level then q = e break end end
	check(not q or q.detail:find("^Lv %d"), "quest log rows: Lv 5, as Questie's, zones and guild rows say it: " .. tostring(q and q.detail))
	-- in combat, what couldn't be done is named (not always "open")
	local printed = {}
	local pr, icl = ns.Print, _G.InCombatLockdown
	ns.Print = function(_, m) printed[#printed + 1] = m end
	_G.InCombatLockdown = function() return true end
	UI.results, UI.sel = { { kind = "macros", name = "Heal Macro", secure = { macro = "/cast x" }, noCombat = true } }, 1
	UI:Activate(1)
	_G.InCombatLockdown, ns.Print = icl, pr
	check(printed[1] == "Heal Macro: can't do that in combat (run).", "in combat: the refused action by its verb: " .. tostring(printed[1]))
	UI.results = {}
end

-- kind colours stay apart: none the same, none of the pairs that were nearly the same
do
	local seen, same = {}, {}
	for _, id in ipairs(ns.providerOrder) do
		local p = ns.providers[id]
		local src = p.collect and debug.getinfo(p.collect, "S").source or ""
		if src:find("^@Terminal/") and not src:find("tests", 1, true) and p.color then
			local c = p.color:lower()
			-- (a list that's part of another to the player, @classspell's rows of @spell's, shares its colour: oneWith)
			if seen[c] and p.oneWith ~= seen[c] then same[#same + 1] = seen[c] .. "=" .. id end
			seen[c] = id
		end
	end
	check(#same == 0, "no two kinds share a colour: " .. table.concat(same, ", "))
	-- (review: @book and @enchant shared @lockouts' and @questie's) the lists registered only when another addon is
	-- loaded (OneForAll, AtlasLoot, Questie) aren't here to ask: every RegisterProvider in the source, by its colour
	-- literal; one kind registered by two files (@npc, @loot) is one kind
	local byColour, clash = {}, {}
	for _, toc in ipairs({ "Terminal/Terminal.toc", "Terminal/Terminal_Extras/Terminal_Extras.toc", "Terminal/Terminal_Share/Terminal_Share.toc" }) do
		local dir = toc:match("^(.*)/")
		local h = io.open(toc)
		for line in (h and h:read("*a") or ""):gmatch("[^\r\n]+") do
			local f = line:match("^([^#%s][^\r\n]-%.lua)%s*$")
			local fh = f and io.open(dir .. "/" .. f:gsub("\\", "/"))
			local text = fh and fh:read("*a")
			if fh then fh:close() end
			local at = 1
			while text do
				local s, e, id = text:find('RegisterProvider%(%s*"([%w_]+)"', at)
				if not s then break end
				local nxt = text:find("RegisterProvider(", e, true)
				local body = text:sub(e, math.min(nxt or #text, e + 1500))
				local c = body:match('color%s*=%s*"(%x%x%x%x%x%x%x%x)"')
				if c then
					c = c:lower()
					local other = byColour[c]
					local p, q = ns.providers[id], other and ns.providers[other]
					if other and other ~= id and not (p and p.oneWith == other) and not (q and q.oneWith == id) then
						clash[#clash + 1] = other .. "=" .. id
					end
					byColour[c] = byColour[c] or id
				end
				at = e + 1
			end
		end
		if h then h:close() end
	end
	check(next(byColour) ~= nil and #clash == 0, "no two kinds share a colour, those registered with other addons too: " .. table.concat(clash, ", "))
	local function D(a, b)
		local function rgb(h) h = h:sub(-6) return tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16) end
		local r1, g1, b1 = rgb(a)
		local r2, g2, b2 = rgb(b)
		return math.sqrt((r1 - r2) ^ 2 + (g1 - g2) ^ 2 + (b1 - b2) ^ 2)
	end
	local P = ns.providers
	local pairs_ = { { "recipes", "professions" }, { "terminal", "slash" }, { "reputation", "dungeon" }, { "cvars", "dungeon" },
		{ "cvars", "reputation" }, { "keybinds", "stored" }, { "consumables", "mounts" },
		-- (1.10.11: the new lists beside their categories' neighbours; OneForAll's only where it's loaded)
		{ "lockbox", "crate" }, { "leyline", "transport" }, { "crate", "bank" }, { "crate", "book" }, { "minimap", "groupquests" } }
	for _, pr in ipairs(pairs_) do
		local a, b = P[pr[1]], P[pr[2]]
		if a and b and a.color and b.color then
			check(D(a.color, b.color) >= 40, pr[1] .. " and " .. pr[2] .. " apart: " .. a.color .. " " .. b.color)
		end
	end
	local calc = ns.Calc.Entry("1+1")
	check(calc and not calc.kindLabel:find("9fd0ff", 1, true), "the calculator's label isn't @gear's blue")
end

-- a kind is named the same everywhere: .kinds, the @ pick list, Shift+Right; whole labels
do
	local kinds = table.concat(ns:FindCommand("kinds").run("") or {}, " ")
	check(not kinds:find("@achievements ", 1, true) and kinds:find("@achievement ", 1, true) and kinds:find("@item ", 1, true),
		".kinds: each kind once, by its name: " .. kinds:sub(1, 120))
	local was = ns.db.easyMode
	ns.db.easyMode = false
	UI:Open(""); FlushAll()
	T.typeText("@ach")
	local names = {}
	for _, r in ipairs(UI.Results()) do names[#names + 1] = r.name end
	check(#names == 1 and names[1] == "@achievement", "@ach: the kind once, by its name: " .. table.concat(names, ","))
	UI:Hide(); FlushAll()
	ns.db.easyMode = was
	local earned = ns:GetEntries(ns.providers.achievements)[1]
	local text = earned and UI:ResultText(earned)
	check(not earned or (text and text:find("^@achievement ")), "an earned achievement is written as @achievement: " .. tostring(text))
	check(ns.providers.achievements.label == "Achievement" and ns.providers.quests.label == "Quest Log"
		and ns.providers.equipmentset.label == "Equipment Set" and ns.providers.stored.label == "Alts & Bank",
		"labels: whole words, in title case (1.0.23, the player's ask)")
	-- (1.0.23) title case as English titles are: small words kept small, capitals kept; other languages' as they are
	check(ns.TitleCase("Gear to get") == "Gear to Get" and ns.TitleCase("Crafting mat") == "Crafting Mat" and ns.TitleCase("NPC") == "NPC"
		and ns.TitleCase("of the dawn") == "Of the Dawn", "title case: small words small (not first), capitals kept")
	local locWas = ns.LOCALE
	ns.LOCALE = "deDE"
	check(ns.TitleCase("Questlog der Gilde") == "Questlog der Gilde", "another language: as it is")
	check(ns.Easy.BY_ID.loot.label == "Loot" and ns.Easy.BY_ID.people.label == "Guild & Friends", "Simple mode's categories too (1.0.24; Loot since 1.0.26): " .. tostring(ns.Easy.BY_ID.loot.label))
	ns.LOCALE = locWas
	-- "where should i level" rows: the maps' label, remembered as the zone's own row
	local Z = ns.Zones
	local rows = Z and Z.Answer and Z.Answer("level", 20) or {}
	local z = rows[1]
	check(not z or z.raw or (z.kindLabel and z.kindLabel:find("Map", 1, true) and z.freqKey == "maps:" .. z.key),
		"a zone answer: the map's label, kept in recent picks: " .. tostring(z and z.kindLabel) .. " " .. tostring(z and z.freqKey))
end

-- (0.46.5 crashed the game: "Assertion failure! L->top < L->ci->top" in lapi.c) pcall (and ns.Safe, a pcall) pushes
-- its true AFTER the callee's results; a callee that returns hundreds of values (UIParent:GetChildren) leaves no room,
-- and the client's Lua asserts and closes. Never wrap a call that can return that many in pcall/Safe.
io.write("[no pcall around many-value calls]\n")
do
	local bad = {}
	local toc = assert(io.open("Terminal/Terminal.toc"))
	for entry in toc:lines() do
		local file = entry:match("^([%w\\/_%.]+%.lua)%s*$")
		if file then
			file = "Terminal/" .. file:gsub("\\", "/")
			local f = io.open(file)
			local n = 0
			for line in (f and f:lines() or function() end) do
				n = n + 1
				if (line:find("pcall%(") or line:find("Safe%(")) and (line:find("GetChildren") or line:find("GetRegions")
					or line:find("GetAllCharacters")) and not line:find("GetMapChildrenInfo", 1, true) then
					bad[#bad + 1] = file .. ":" .. n
				end
			end
			if f then f:close() end
		end
	end
	toc:close()
	T.check(#bad == 0, "no pcall/Safe around GetChildren/GetRegions: " .. table.concat(bad, ", "))
end

-- the key bindings' names (Options > Keybindings > Terminal): Terminal is a name, capitalised (0.46.12, the player)
io.write("[binding names]\n")
T.check(_G.BINDING_NAME_TERMINAL_TOGGLE == "Toggle Terminal", "the toggle's binding says Terminal: " .. tostring(_G.BINDING_NAME_TERMINAL_TOGGLE))

io.write("[review 0.48.6: the apps say their keys alike]\n")
do
	local P = T.ns.Panel
	local bad = {}
	for _, f in ipairs({ "Terminal_Extras/LootRun.lua", "Terminal_Extras/Snake.lua", "Terminal_Extras/Tetris.lua", "Terminal_Extras/Typing.lua",
		"Terminal_Extras/Wowamp.lua", "Apps/Atop.lua", "Apps/Changelog.lua" }) do
		local h = io.open("Terminal/" .. f)
		local src = h and h:read("*a") or ""
		if h then h:close() end
		for _, w in ipairs({ 'L["Esc quits"]', 'L["Esc: quit"]', 'L["Esc to quit"]', 'L["Esc quit"]', 'L["Enter: again"]', 'L["Enter to play again"]',
			'L["Esc close (plays on)"]' }) do
			if src:find(w, 1, true) then bad[#bad + 1] = f .. " " .. w end
		end
	end
	T.check(#bad == 0 and P.QUIT and P.CLOSE and P.AGAIN, "the apps' footers: one way to say quit, close and play again: " .. table.concat(bad, ", "))
end

io.write("[review 0.48.6: details joined alike]\n")
do
	local ns = T.ns
	-- (kept: Items' "x5  Backpack" and the copies made of them, loot's "Boss  Instance" (read back by Share), the slash
	-- commands' other spellings, a distance in front, which the list reads)
	local SKIP = { items = true, consumables = true, mats = true, loot = true, slash = true, lootlog = true }
	local bad = {}
	for _, id in ipairs(ns.providerOrder) do
		local p = ns.providers[id]
		if p and not SKIP[id] and p._entries then
			for i = 1, math.min(#p._entries, 40) do
				local d = p._entries[i].detail
				if type(d) == "string" and not d:find("^%d+ yd") then
					local plain = ns.Plain(d):gsub("  ·  ", "|")
					if plain:find("%S  %S") then bad[#bad + 1] = id .. ": " .. d break end
				end
			end
		end
	end
	T.check(#bad == 0, "row details join their parts with \"  ·  \": " .. table.concat(bad, "; "))
end

-- (0.53.11) the easter eggs aren't named where players read about Terminal: the extras' Notes line (the AddOn list
-- shows it) says what they are without naming them
io.write("[the extras' Notes name no easter egg]\n")
do
	local toc = assert(io.open("Terminal/Terminal_Extras/Terminal_Extras.toc"))
	local notes = ""
	for line in toc:lines() do notes = line:match("^## Notes:%s*(.*)$") or notes end
	toc:close()
	local named = {}
	for _, egg in ipairs({ "snake", "tetris", "lootrun", "typing", "wowamp", "radio", "games" }) do
		if notes:lower():find(egg, 1, true) then named[#named + 1] = egg end
	end
	T.check(notes ~= "" and #named == 0, "the extras' Notes: " .. notes .. " (names " .. table.concat(named, ", ") .. ")")
end
