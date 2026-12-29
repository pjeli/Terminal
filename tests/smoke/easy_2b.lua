-- (split from easy_2.lua, 1.16.3: near the 20M instructions a file may take)
-- Easy mode, part 2 (split from easy.lua in 1.3.0: the file had reached its 20M-instruction test budget): action
-- words, nearest, Advanced syntax in Simple mode, the rotating examples (the row menu, chat, one mode: easy_3.lua).
-- ("easy" in the code is Simple mode; "hard" is Advanced.) The helpers are easy.lua's, copied.
local T = ...
local ns, UI, check, key, FlushAll, log, logHas, S = T.ns, T.UI, T.check, T.key, T.FlushAll, T.log, T.logHas, T.S
local E = ns.Easy

local saved = { providers = ns.providers, order = ns.providerOrder }
local function Use(defs)
	ns.providers, ns.providerOrder = {}, {}
	for _, d in ipairs(defs) do ns:RegisterProvider(d[1], d[2]) end
	UI.lastScan = nil
end
local function Restore()
	ns.providers, ns.providerOrder = saved.providers, saved.order
	ns:AliasesChanged()
	UI.lastScan = nil
end
local function Rows(list)
	return function()
		local out = {}
		for i, r in ipairs(list) do
			local e = {}
			for k, v in pairs(r) do e[k] = v end
			e.key = e.key or i
			out[i] = e
		end
		return out
	end
end
local function BigList(label, alias, names)
	return { label = label, hintLabel = label, aliases = { alias }, explicit = true, collect = Rows((function()
			local t = {}
			for i, n in ipairs(names) do t[i] = { name = n } end
			return t
		end)()),
		hintFind = function(_, tokens)
			local first, count, ids = nil, 0, {}
			for i, n in ipairs(names) do
				local ln, all = n:lower(), true
				for _, tk in ipairs(tokens) do if not ln:find(tk, 1, true) then all = false end end
				if all then
					count = count + 1; first = first or n
					if #ids < 3 then ids[#ids + 1] = i end
				end
			end
			return first, count, ids
		end,
		hintRow = function(_, id) return { name = names[id], key = id, kind = alias } end }
end
local function Has(res, name)
	for i, e in ipairs(res) do if e.name == name then return i end end
end
local function Kinds(res)
	local t = {}
	for _, e in ipairs(res) do t[e.kind or "?"] = true end
	return t
end
local function Show(res)
	local t = {}
	for i = 1, math.min(#res, 8) do t[i] = tostring(res[i].completion or res[i].name) end
	return table.concat(t, " | ")
end
local function Run(title, fn)
	io.write("[easy: " .. title .. "]\n")
	local ok, err = pcall(fn)
	Restore()
	UI.category = nil
	ns.db.easyMode = false
	UI:EasyChanged()
	UI:Hide(); FlushAll()
	if not ok then check(false, title .. ": " .. tostring(err)) end
end

local function Lists()
	Use({
		{ "items", { label = "Item", aliases = { "item" }, collect = Rows({
			{ name = "Rare Sword", quality = 1, itemID = 1 },
			{ name = "Blade of Ages", quality = 3, itemID = 2 },
			{ name = "Shiny Sword", quality = 3, itemID = 3 },
			{ name = "Rusty Sword", quality = 0, itemID = 4 },
		}) } },
		{ "spells", { label = "Spell", aliases = { "spell" }, collect = Rows({ { name = "Sword Specialization" }, { name = "Fireball" } }) } },
		{ "quests", { label = "Quest", aliases = { "questlog" }, collect = Rows({ { name = "The Sword of Kings", questID = 9 } }) } },
		{ "keybinds", { label = "Keybinding", aliases = { "keybind" }, collect = Rows({ { name = "Sheathe Sword" } }) } },
		{ "loot", { label = "Loot", aliases = { "loot" }, collect = Rows({ { name = "Sword of Omen", itemID = 50 }, { name = "Thunderfury" } }) } },
		{ "npc", BigList("Questie's NPCs", "npc", { "Sword Master Thorn", "Swordsmith Ivan", "Old Sword Guy", "Sword Dummy" }) },
		{ "questie", BigList("Questie's quests", "questie", { "The Sword of Kings", "Sword Practice" }) },
		{ "slash", { label = "Slash", aliases = { "slash" }, explicit = true, collect = Rows({
			{ name = "/dance", emote = "DANCE", text = "emote dance" }, { name = "/swordplay", text = "swordplay" },
			{ name = "/reload", text = "reload" } }) } },
		{ "cvars", { label = "CVar", aliases = { "cvar" }, explicit = true, collect = Rows({ { name = "cameraDistanceMaxZoomFactor" } }) } },
	})
end
-- typed, then the category picked from the rows (as a player does it)
local function In(cat, query)
	UI:Open(query)
	UI:SetCategory(cat)
	return UI.Results()
end


local function Fire(e) return function() log[#log + 1] = "RAN " .. e end end
local function ActionLists()
	Use({
		{ "items", { label = "Item", aliases = { "item" }, collect = Rows({
			{ name = "Hearthstone", itemID = 6948, secure = { binding = "OPENALLBAGS" }, activate = Fire("bags"),
				secondary = Fire("use"), secondarySecure = { macro = "/use item:6948" }, link = "|cffffffff|Hitem:6948|h[Hearthstone]|h|r" },
			{ name = "Shiny Sword", quality = 3, itemID = 3 } }) } },
		{ "spells", { label = "Spell", aliases = { "spell" }, collect = Rows({
			{ name = "Frost Nova", activate = Fire("book"), secondary = Fire("cast"), secondarySecure = { macro = "/cast Frost Nova" } },
			{ name = "Summon Voidwalker", activate = Fire("book"), secondary = Fire("cast"),
				secondarySecure = { macro = "/cast Summon Voidwalker" } } }) } },
		{ "mounts", { label = "Mount", aliases = { "mount" }, collect = Rows({ { name = "Swift Raptor", activate = Fire("summon") } }) } },
		{ "npc", { label = "NPC", aliases = { "npc" }, explicit = true, collect = Rows({
			{ name = "Innkeeper Farley", key = 295, npcID = 295, activate = Fire("map"), secondary = Fire("target"), secondarySecure = { macro = "/targetexact Innkeeper Farley" } },
			{ name = "Innkeeper Allison", key = 6740, npcID = 6740, activate = Fire("map") },
			{ name = "Innkeeper Far Away", key = 9999, npcID = 9999, activate = Fire("map") },
			{ name = "Hogger", key = 448, npcID = 448, activate = Fire("map") },
			{ name = "Bernie Heisten", key = 3546, npcID = 3546, activate = Fire("map") },
			{ name = "Grimtak", key = 3881, npcID = 3881, activate = Fire("map") } }) } },
	})
end

Run("examples made for the character", function()
	local save = { lvl = _G.UnitLevel, cls = _G.UnitClass, zone = _G.GetRealZoneText, guild = _G.IsInGuild, rand = E.rand,
		missing = ns.Integrations.AddonMissing, rand01 = E.rand01, place = E.Place, group = _G.IsInGroup }
	ns.Integrations.AddonMissing = function() return false end -- (Questie, AtlasLoot, Attune all there)
	_G.UnitLevel = function() return 20 end
	_G.UnitClass = function() return "Warrior", "WARRIOR", 1 end
	_G.GetRealZoneText = function() return "Westfall" end
	_G.IsInGuild = function() return true end
	E.rand = function(a) return a end -- (the first of each list)
	local mine = table.concat(E.PersonalExamples(false), " | ")
	check(mine:find("try: nearest warrior trainer", 1, true), "your class's trainer: " .. mine)
	check(mine:find("skillup", 1, true) and mine:find("trainer", 1, true), "one of your professions: " .. mine)
	check(mine:find("try: shadowfang keep", 1, true) and mine:find("try: shadowfang keep upgrades", 1, true), "a dungeon for your level (20: Shadowfang Keep, 22-30, close enough): " .. mine)
	check(mine:find("try: vendor westfall", 1, true) and mine:find("try: online", 1, true), "where you are, and your guild: " .. mine)
	local adv = E.PersonalExamples(true)
	local advText = table.concat(adv, " | ")
	check(advText:find("@gear stat:str is:upgrade", 1, true) and advText:find("@guild is:online", 1, true)
		and advText:find("@recipe is:skillup", 1, true), "Advanced: for you too: " .. advText)
	check(not advText:find("@questie", 1, true) and not advText:find("@npc", 1, true), "lists this setup doesn't have (no Questie here) aren't suggested: " .. advText)
	for _, ex in ipairs(adv) do
		for w in ex:gsub("^try: ", ""):gmatch("%S+") do
			if w:sub(1, 1) == "@" then check(ns:ResolveProvider(w:sub(2)) ~= nil, "a known kind: " .. w) end
			if w:find("^%a+:%S") then check(ns.Filters.Parse(w) ~= nil, "a working filter: " .. w) end
		end
	end
	-- in the rotation: yours and the fixed ones, every one of them
	E.Set(true)
	ns.db.easyMode = nil
	local list = E.ExamplePool()
	local yours, inPool = {}, {}
	for _, x in ipairs(list) do inPool[x] = true end
	for _, x in ipairs(E.PersonalExamples(false)) do yours[x] = true end
	local all, want = true, #E.PersonalExamples(false)
	for x in pairs(yours) do if not inPool[x] then all = false end end
	for _, x in ipairs(E.SIMPLE) do
		local shown = x.tip and x[1] or ("try: " .. x[1])
		if E.HasForExample(x[2]) then want = want + 1; if not inPool[shown] then all = false end
		elseif inPool[shown] then all = false end -- (in no group: "who needs fortitude" isn't offered)
	end
	check(all and #list == want, "yours and the fixed ones this setup has, each once: " .. #list .. " of " .. want)

	-- (0.52.1, the player's ask) where you are: the examples for it first (a city: trainers, the mailbox; outside:
	-- quests, dungeons, upgrades; in a dungeon: your group, the loot), the others still offered
	E.rand01 = function() return 0.5 end -- (each one's draw the same: its weight alone orders them)
	local TAG = {}
	for _, x in ipairs(E.SIMPLE) do TAG["try: " .. x[1]] = x[3] end
	for _, x in ipairs(E.PersonalTagged(false)) do TAG["try: " .. x[1]] = x[3] end
	_G.IsInGroup = function() return true end
	for _, where in ipairs({ "city", "field", "instance" }) do
		E.Place = function() return where end
		list = E.ExamplePool()
		local firstOther
		for i, x in ipairs(list) do if TAG[x] ~= where then firstOther = i break end end
		local fits = 0
		for _, x in ipairs(list) do if TAG[x] == where then fits = fits + 1 end end
		check(fits > 0 and firstOther == fits + 1 and #list >= #E.EXAMPLES - 1, where .. ": its " .. fits .. " first, then the others ("
			.. tostring(list[1]) .. ", " .. tostring(list[firstOther]) .. "; " .. #list .. ")")
	end
	-- the place itself: a capital (or a part of one), a dungeon, an inn elsewhere, out in the world
	E.Place = save.place
	local wasMap, wasInst, wasRest = _G.C_Map, _G.IsInInstance, _G.IsResting
	local map, inst, rest = 1454, false, false
	_G.C_Map = { GetBestMapForUnit = function() return map end,
		GetMapInfo = function(m) return m == 1469 and { parentMapID = 1454 } or { parentMapID = 1411 } end }
	_G.IsInInstance = function() return inst, inst and "party" or "none" end
	_G.IsResting = function() return rest end
	check(E.Place() == "city", "Orgrimmar: a city")
	map = 1469
	check(E.Place() == "city", "a part of Orgrimmar (its parent): a city")
	map, rest = 1411, true
	check(E.Place() == "town", "Durotar, resting at an inn: a town")
	rest = false
	check(E.Place() == "field", "Durotar: out in the world")
	inst = true
	check(E.Place() == "instance", "in a dungeon")
	_G.C_Map, _G.IsInInstance, _G.IsResting = wasMap, wasInst, wasRest

	-- (0.52.1, the player's ask) what isn't installed isn't suggested: no Questie, no NPCs; no AtlasLoot, no loot
	E.Place = function() return "city" end
	ns.Integrations.AddonMissing = function(n) return n == "Questie" or n == "AtlasLoot" end
	list = E.ExamplePool()
	local text = table.concat(list, " | ")
	check(not text:find("nearest mailbox", 1, true) and not text:find("nearest warrior trainer", 1, true)
		and not text:find("where is hogger", 1, true) and not text:find("drops from kresh", 1, true)
		and not text:find("shadowfang keep upgrades", 1, true) and text:find("try: my mail", 1, true),
		"no Questie, no AtlasLoot: none of their suggestions: " .. text)
	ns.db.easyMode = false
	E.Set(false)
	local advList = table.concat(E.ExamplePool(), " | ")
	check(not advList:find("@npc", 1, true) and not advList:find("@questie", 1, true) and advList:find("@gold", 1, true),
		"Advanced: no @npc, no @questie without Questie: " .. advList)
	E.Set(true)
	ns.db.easyMode = nil
	ns.Integrations.AddonMissing = function() return false end
	_G.IsInGroup = save.group
	-- every Simple one finds something or at least searches without an error (the fixed ones too)
	for _, x in ipairs(E.SIMPLE) do if not x.tip then yours["try: " .. x[1]] = true end end
	for x in pairs(yours) do
		local ok, err = pcall(UI.Search, UI, x:gsub("^try: ", ""))
		check(ok, "searchable: " .. x .. " " .. tostring(err))
	end
	ns.db.easyMode = false
	_G.UnitLevel, _G.UnitClass, _G.GetRealZoneText, _G.IsInGuild, E.rand = save.lvl, save.cls, save.zone, save.guild, save.rand
	ns.Integrations.AddonMissing, E.rand01, E.Place, _G.IsInGroup = save.missing, save.rand01, save.place, save.group
end)

Run("a pinned row (no score) sorts without an error, first", function()
	local note = ns.NoteRow("a line saying something")
	local rows = { { name = "Console settings", _score = 1, key = 1 }, note, { name = "B", _score = 3, key = 2 } }
	local ok, err = pcall(table.sort, rows, UI._Better)
	check(ok and rows[1] == note, "a note row sorts first: " .. tostring(err))
end)
