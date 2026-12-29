-- AtlasLoot's saved loot index (Integrations/Loot.lua): the modules it lacks asked for again, each boss's drop rates kept
-- with it, and its rows read back a slice a frame.
local T = ...
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local I = ns.Integrations
local loot = I.loot

io.write("[lootindex: AtlasLoot's saved index]\n")

local was = { al = _G.AtlasLoot, cache = ns.db.lootCache, loaded = C_AddOns.IsAddOnLoaded, combat = _G.InCombatLockdown,
	clock = _G.debugprofilestop, failed = I.failed, print = ns.Print, version = ns.version, enchants = I.EnchantsText(),
	sets = I.SetPlacesText(), name = C_Item.GetItemNameByID, bosses = ns.OneForAllBosses, provider = ns.providers.loot, bg = ns.background }
local back, world, planner, warmRows = T.KeepLists(), ns.OneForAllWorld, ns.OneForAllGear, I.WARM_ROWS
local fields = {}
for _, k in ipairs({ "rows", "byKey", "pending", "unnamed", "failed", "modules", "loaded", "on", "places", "groups", "missing", "enchants",
	"sets", "setRows", "setSeen", "done", "building", "cached", "startedAt", "retries", "pumpGen", "pumping", "renamed",
	"chancesOf", "chanceAt", "listed", "listedOf", "listedN", "prices", "meta", "nameFrame", "listening", "queued", "factionRows" }) do fields[k] = loot[k] or false end

local function Body()
	local loads, refuse = {}, {} -- (the modules asked for; those that don't load)
	local rates = { [639] = { [5191] = 15.7, [5193] = 23.08 }, [700] = { [9001] = 0.4, [9003] = 3.14 } }
	local MODULES = {
		ALGood = { items = { [1] = { npcID = 639 }, [2] = {} }, list = { { { 1, 5190 }, { 2, 5191 }, { 3, 5193, 226404, [904] = 125 } }, { { 1, 5199 } } } },
		ALLate = { items = { [1] = { npcID = { 700, 701 } } }, list = { { { 1, 9001 }, { 2, 9002 }, { 3, 9003 } } } },
	}
	local function Storage(m)
		return { GetDifficultys = function() return { { name = "Normal" } } end,
			DM = { items = m.items, GetName = function() return "The Deadmines" end, GetNameForItemTable = function(_, i) return "Boss " .. i end } }
	end
	local A = { Data = {}, ItemDB = { Storage = {} } }
	local OF = { [639] = "ALGood", [700] = "ALLate" } -- (AtlasLoot has a module's rates only once it's loaded)
	A.Data.Droprate = { GetData = function(_, npc, id) return A.ItemDB.Storage[OF[npc] or ""] and rates[npc][id] or nil end }
	A.ItemDB.GetItemTable = function(_, addon, _, boss) return MODULES[addon].list[boss], { "Item", "Item", "Name" } end
	A.Loader = { GetLootModuleList = function() return { module = { { addonName = "ALGood" }, { addonName = "ALLate" } }, custom = {} } end,
		LoadModule = function(_, a)
			loads[#loads + 1] = a
			if not refuse[a] then A.ItemDB.Storage[a] = A.ItemDB.Storage[a] or Storage(MODULES[a]) end
		end }
	_G.AtlasLoot = A
	C_AddOns.IsAddOnLoaded = function(n) return n == "AtlasLootClassic" end
	C_Item.GetItemNameByID = function(id) return "Item " .. id end
	ns.Print = function() end
	I.failed = {}
	ns.OneForAllBosses = nil
	loot.on = true
	-- a login: AtlasLoot with nothing loaded, Terminal with only what it saved
	local function Login(wait)
		A.ItemDB.Storage = {}
		loads = {}
		loot.rows, loot.byKey, loot.pending, loot.unnamed, loot.failed, loot.places = {}, {}, {}, {}, {}, {}
		loot.enchants, loot.sets, loot.setRows, loot.setSeen, loot.groups, loot.missing = {}, {}, {}, {}, {}, {}
		loot.done, loot.building, loot.cached, loot.loaded, loot.modules, loot.retries = false, false, nil, 0, 0, nil
		loot.startedAt = GetTime() - (wait or 100)
		I.LoadLootModules()
	end
	local function Has(id) for _, r in ipairs(loot.rows) do if r.itemID == id then return r end end end
	local function Status() return table.concat(ns.commands.integrations.run(""), "\n") end

	-- a module that doesn't load: the others indexed and saved, what's missing kept with them and said
	ns.db.lootCache = nil
	refuse.ALLate = true
	Login(); FlushAll()
	check(loot.done and Has(5190) and not Has(9001) and type(ns.db.lootCache) == "table", "a module that doesn't load: the others' rows, saved")
	check(loot.modules == 2 and loot.loaded == 1 and I.LootMissing() == "ALLate", "one of two read, the other known to be missing: "
		.. loot.loaded .. " / " .. I.LootMissing())
	check(Status():find("not read: ALLate", 1, true), ".integrations names it: " .. Status())
	-- the next login, still not loading: only that one asked for, still said; the index as it was
	local groups = #ns.db.lootCache.groups
	Login(); FlushAll()
	check(loot.cached and table.concat(loads, " ") == "ALLate" and loot.loaded == 1 and loot.modules == 2 and I.LootMissing() == "ALLate"
		and #ns.db.lootCache.groups == groups, "the next login: only the missing one asked for again: " .. table.concat(loads, " ") .. " / " .. loot.loaded)
	-- it loads now: its rows join the saved index; not while in combat
	refuse.ALLate = nil
	local combat = true
	_G.InCombatLockdown = function() return combat end
	Login()
	for _ = 1, 20 do T.Flush() end
	check(#loads == 0 and Has(5190) and not Has(9001), "in combat no module is loaded: " .. #loads)
	combat = false
	FlushAll()
	_G.InCombatLockdown = was.combat
	check(table.concat(loads, " ") == "ALLate" and Has(9001) and #loot.rows == 7 and I.LootMissing() == "" and loot.loaded == 2
		and ns.db.lootCache.missing == nil and #ns.db.lootCache.groups == groups + 1, "it loads: its rows added and saved, nothing missing: "
		.. #loot.rows .. " rows / " .. I.LootMissing())
	Login(); FlushAll()
	check(#loads == 0 and #loot.rows == 7 and Has(9001) and not Status():find("not read", 1, true), "from then on: no module loaded, every row there: " .. #loads)

	-- a drop rate in the tooltip with nothing loaded this session: the saved index's, as many places as it's shown with
	local function Tip(id)
		local r, lines = Has(id), {}
		I.LootTipMore({ detail = r.detail, itemID = id, addon = r.addon, content = r.content, boss = r.boss },
			{ AddLine = function(_, s) lines[#lines + 1] = tostring(s) end })
		return table.concat(lines, "|")
	end
	local live = {}
	check(next(A.ItemDB.Storage) == nil and Tip(5193):find("23%% to drop") and Tip(5191):find("16%% to drop") and Tip(9003):find("3.1%% to drop")
		and Tip(9001):find("0.40%% to drop"), "drop rates from the saved index: " .. Tip(5193) .. " " .. Tip(5191) .. " " .. Tip(9003) .. " " .. Tip(9001))
	check(Tip(5190) == "" and Tip(5199) == "" and Tip(9002) == "" and #loads == 0, "one AtlasLoot has no rate of: nothing said; no module loaded")
	check(I.LootNpc(Has(5190)) == 639 and I.LootNpc(Has(5199)) == nil, "the boss's NPC too: " .. tostring(I.LootNpc(Has(5190))))
	for _, id in ipairs({ 5191, 5193, 9001, 9003 }) do live[id] = Tip(id) end
	A.Loader:LoadModule("ALGood"); A.Loader:LoadModule("ALLate")
	for id, s in pairs(live) do check(Tip(id) == s, "the module loaded: the same said: " .. Tip(id) .. " / " .. s) end

	-- (1.16.5) what an item bought with a token costs, from the saved index and from the module itself
	local function Paid(id) local cur, n = I.LootPrice(Has(id)) return tostring(cur) .. "x" .. tostring(n) end
	loot.prices = {}
	Login(); FlushAll()
	check(Paid(5193) == "226404x125" and Paid(5190) == "nilxnil" and Paid(5191) == "nilxnil", "a token's price, from the saved index: " .. Paid(5193) .. " " .. Paid(5190))

	-- a module whose reading failed: not loaded again by this version of Terminal, but by the next
	MODULES.ALLate.items = 5
	A.ItemDB.Storage = {}
	local good = Storage
	Storage = function(m) local s = good(m) if m == MODULES.ALLate then s.GetDifficultys = function() return 5 end; s.DM.items = {} end return s end
	ns.db.lootCache = nil
	Login(); FlushAll()
	check(loot.done and I.LootMissing() == "ALLate" and loot.loaded == 1 and I.failed.AtlasLoot, "a module it can't read: said, and named as missing")
	Login(); FlushAll()
	check(#loads == 0 and I.LootMissing() == "ALLate" and loot.loaded == 1, "the next login: not loaded for nothing: " .. #loads)
	Storage, MODULES.ALLate.items = good, { [1] = { npcID = 700 } }
	ns.version = tostring(ns.version) .. "+1"
	Login(); FlushAll()
	check(table.concat(loads, " ") == "ALLate" and Has(9001) and I.LootMissing() == "", "another version of Terminal: tried again, read: " .. table.concat(loads, " "))
	ns.version = was.version

	-- the saved index read a slice a frame: with a clock 3 ms a look, a few boss tables a frame, done only at the end
	local c = ns.db.lootCache
	for i = 1, 20 do c.groups[#c.groups + 1] = { "ALGood", "X" .. i, 1, "Place " .. i, "Boss", (20000 + i) .. ".1.0", "dungeon" } end
	local ms = 0
	_G.debugprofilestop = function() ms = ms + 3 return ms end
	Login()
	local first, doneThen = #loot.rows, loot.done
	FlushAll()
	_G.debugprofilestop = was.clock
	check(first > 0 and first < 20 and not doneThen and loot.done and #loot.rows == 27, "read a slice a frame, then done: "
		.. first .. " rows in the first of " .. #loot.rows)

	-- (1.14.13) @loot's names and drop chances read ahead of its build, a few rows a frame, then OneForAll's planner's gear
	-- in a frame of its own (all of it in one held a frame for 45 to 70 ms after login)
	loot.on, loot.rows, loot.byKey, loot.done = false, {}, {}, false
	I._.SetupAtlasLoot(); FlushAll()
	local p = ns.providers.loot
	check(p and p.prewarm and #loot.rows == 27, "(@loot there, its rows in: " .. #loot.rows .. ")")
	local names, chances, gear, frame = 0, 0, {}, 0
	C_Item.GetItemNameByID = function(id) names = names + 1 return "Item " .. id end
	local D = {}
	ns.OneForAllWorld = { DropChances = function() return D end, ChanceText = function(pct) return pct .. "% to drop" end,
		BossChances = function() chances = chances + 1 return { [5190] = 12, [20003] = 7 } end }
	ns.OneForAllGear = { on = true, Rows = function() gear[#gear + 1] = frame return { { name = "Planner's Ring", itemID = 77, key = "ofa:77", detail = "" } } end }
	local plain = {}
	for i, r in ipairs(loot.rows) do plain[i] = I.LootDetail(r.detail) end
	local function Cold()
		for i, r in ipairs(loot.rows) do r.name, r.detail = nil, plain[i] end
		loot.chancesOf, loot.chanceAt = nil, nil
		names, chances, gear, frame = 0, 0, {}, 0
		ns:Changed("loot")
	end
	local function Said()
		local t = {}
		for _, e in ipairs(ns:GetEntries(p, true)) do t[#t + 1] = e.name .. "/" .. tostring(e.detail) end
		return table.concat(t, "|")
	end
	Cold()
	local want = Said()
	check(want:find("Item 5190/[^|]*12%% to drop") and want:find("Planner's Ring", 1, true) and #ns:GetEntries(p, true) == 28, "(all at once: " .. want:sub(1, 80) .. ")")
	Cold()
	I.WARM_ROWS = 2
	_G.debugprofilestop = function() ms = ms + 3 return ms end
	ns.background = 0
	check(p.prewarm(p) == true and names > 0 and names < 10 and ns.background == 1, "the first rows, and the warm-up waits: " .. names)
	local most, last = names, names
	while ns.background > 0 and frame < 100 do
		frame = frame + 1
		T.Flush()
		most, last = math.max(most, names - last), names
	end
	local at = frame
	check(names == 27 and most < 10 and #gear == 0, "every row's name once, a few a frame: " .. names .. ", at most " .. most .. "; the planner's not in one of them")
	frame = frame + 1; FlushAll()
	check(#gear == 1 and gear[1] == at + 1, "the planner's gear in a frame of its own: " .. table.concat(gear, ","))
	local n, c1 = names, chances
	check(Said() == want and names == n and chances == c1, "the same list, no name or chance read again: " .. names - n .. ", " .. chances - c1)
	-- asked for half way: the whole list, and what's left of the read-ahead changes nothing
	Cold(); ns.background = 0
	p.prewarm(p); T.Flush()
	check(names < 27 and Said() == want and names == 27, "asked half way: the rest read then: " .. names)
	FlushAll()
	check(Said() == want and names == 27, "...and none again after: " .. names)
	-- nothing to read: said so, the list built as usual
	local rows = loot.rows
	loot.rows = {}
	check(p.prewarm(p) == false, "no rows yet: nothing started")
	loot.rows = rows
end

local ok, err = pcall(Body)
FlushAll()
_G.AtlasLoot, ns.db.lootCache, C_AddOns.IsAddOnLoaded, _G.InCombatLockdown = was.al, was.cache, was.loaded, was.combat
_G.debugprofilestop, I.failed, ns.Print, ns.version, C_Item.GetItemNameByID = was.clock, was.failed, was.print, was.version, was.name
ns.OneForAllBosses, ns.background = was.bosses, was.bg
ns.OneForAllWorld, ns.OneForAllGear, I.WARM_ROWS = world, planner, warmRows
back()
for k, v in pairs(fields) do loot[k] = v or nil end
if fields.done == false then loot.done = false end
I.ForgetLootSources()
ns:Changed("loot"); ns:Changed("enchant")
if not ok then check(false, "lootindex: " .. tostring(err)) end
