-- @loot while the server still owes names (1.16.15, a player's self-test: 4,686 rows of 8,182): WoW Forever's own dungeon
-- loot is named only by the server, slowly; its rows carry Questie's name meanwhile, the game's once it's in, and go when
-- the server says it has no such item (Providers/Integrations/Loot.lua's I.NameLootRow).
local T = ...
local ns, UI, check = T.ns, T.UI, T.check
local I = ns.Integrations
local loot = I.loot
io.write("[loot lent: rows by Questie's name till the game's is in]\n")

local back = T.KeepLists()
local was = { name = C_Item.GetItemNameByID, field = rawget(I, "ItemField"), al = rawget(_G, "AtlasLoot"), loaded = C_AddOns.IsAddOnLoaded,
	after = C_Timer.After, easy = ns.db.easyMode, gear = ns.OneForAllGear }
local keep = {}
for _, k in ipairs({ "on", "meta", "rows", "startedAt", "unnamed", "failed", "lent", "got", "nameFrame", "listening", "queued", "round", "leftOut", "building" }) do keep[k] = loot[k] == nil and "none" or loot[k] end

local ok, err = pcall(function()
	T.FlushAll()
	ns.OneForAllGear = nil
	ns.providers.loot = nil
	for i = #ns.providerOrder, 1, -1 do if ns.providerOrder[i] == "loot" then table.remove(ns.providerOrder, i) end end
	_G.AtlasLoot, C_AddOns.IsAddOnLoaded = { ItemDB = { Storage = {} }, Loader = {} }, function(n) return n == "AtlasLootClassic" end
	C_Timer.After = function() end -- (its index isn't read here)
	loot.on = false
	I._.SetupAtlasLoot()
	C_Timer.After = was.after
	-- 1 the game names; 2 and 3 (one item, two bosses) only Questie; 4 nobody
	local game, questie = { [880001] = "Old Blade" }, { [880002] = "Snake Eye", [880001] = "Never this" }
	C_Item.GetItemNameByID = function(id) return game[id] end
	I.ItemField = function(id, f) return f == "name" and questie[id] or nil end
	loot.rows, loot.unnamed, loot.failed, loot.lent, loot.got = {}, {}, {}, {}, {}
	for i, id in ipairs({ 880001, 880002, 880002, 880003 }) do
		loot.rows[i] = setmetatable({ _compact = true, key = "k" .. i, itemID = id, detail = "Boss " .. i .. "  Dalaran", _ltext = "dalaran" }, loot.meta)
	end
	local function Names()
		local t = {}
		for i, e in ipairs(ns:GetEntries(ns.providers.loot)) do t[i] = e.name end
		return table.concat(t, ", ")
	end
	local function Event(id, good) loot.nameFrame.scripts.OnEvent(loot.nameFrame, "ITEM_DATA_LOAD_RESULT", id, good); T.FlushAll() end
	ns:Changed("loot")
	check(Names() == "Old Blade, Snake Eye, Snake Eye", "Questie's name meanwhile; one neither names left out: " .. Names())
	check(loot.unnamed[880002] and loot.unnamed[880003] and not loot.unnamed[880001], "the game is still asked for both")
	check(I.LootWaiting() == 2 and I.LootLent() == 1, "waiting: " .. I.LootWaiting() .. ", lent: " .. I.LootLent())
	ns.db.easyMode = false; UI:EasyChanged(); UI.lastScan = nil
	check(#UI:SearchText("@loot snake") == 2, "found by it")
	-- the game's own name comes in, and it's another
	game[880002] = "Kaleidoscope"
	Event(880002, true)
	check(Names() == "Old Blade, Kaleidoscope, Kaleidoscope", "the game's name takes its place, on every row: " .. Names())
	check(not loot.lent[880002] and not loot.unnamed[880002] and I.LootLent() == 0, "...and it's waited for no more")
	UI.lastScan = nil
	check(#UI:SearchText("@loot kaleidoscope") == 2, "searched by the new name")
	UI.lastScan = nil
	check(#UI:SearchText("@loot snake") == 0, "...not by the old one")
	-- (1.16.20) while names are asked for, a row left out is said
	loot.listening, loot.round, loot.building = true, 1, nil
	ns:GetEntries(ns.providers.loot)
	check(loot.leftOut == 1 and ns.providers.loot.busy() == ns.L["Loading item names..."], "one left out: the list says it's loading names: " .. tostring(ns.providers.loot.busy()))
	loot.round = I.NAME_ROUNDS + 1
	check(ns.providers.loot.busy() == nil, "...not for the hour the last ones are asked for")
	-- (OneForAll's planner's gear, the same)
	do
		local G, OA = was.gear, ns.OneForAll
		local lib, call, side, cache = OA.Lib, OA.Call, OA.Side, G.cache
		local raw = {}
		OA.Lib = function() return { GearIndex = function() return raw end } end
		OA.Call, OA.Side = function(f) return f() end, function() return nil end
		G.cache = nil
		raw[1], raw[2] = { id = 880011, src = "Quest" }, { id = 880012, src = "Quest" }
		questie[880011], questie[880012] = "Lent One", "Lent Two"
		local function Said() local t = {} for i, e in ipairs(G.Rows(nil)) do t[i] = e.name end return table.concat(t, ", ") end
		local first = Said()
		check(first == "Lent One, Lent Two" and G.Waiting()[880011] and G.Waiting()[880012], "the planner's by Questie's name meanwhile, still asked for: " .. first)
		game[880011], loot.failed[880012] = "Own Name", true
		check(Said() == "Own Name", "the game's name in, one the server doesn't have gone: " .. Said())
		check(G.Waiting()[880011] == nil, "...waited for no more")
		OA.Lib, OA.Call, OA.Side, G.cache = lib, call, side, cache
		loot.failed[880012] = nil
	end
	-- the server has no such item: Questie's name is no reason to list it
	questie[880003] = "Beta Sword"
	ns:Changed("loot")
	check(Names():find("Beta Sword", 1, true), "(lent)")
	Event(880003, false)
	check(not Names():find("Beta Sword", 1, true) and not loot.lent[880003], "the server says there's no such item: its row goes: " .. Names())
	ns:Changed("loot")
	check(not Names():find("Beta Sword", 1, true), "...and stays gone")
end)

C_Timer.After = was.after
T.FlushAll()
C_Item.GetItemNameByID, I.ItemField, _G.AtlasLoot, C_AddOns.IsAddOnLoaded, ns.OneForAllGear = was.name, was.field, was.al, was.loaded, was.gear
for k, v in pairs(keep) do if v == "none" then loot[k] = nil else loot[k] = v end end
back()
ns.db.easyMode = was.easy; UI:EasyChanged()
UI.lastScan = nil
ns:Changed("loot")
check(ok, "loot lent: " .. tostring(err))
