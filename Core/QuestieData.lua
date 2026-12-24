local ADDON, ns = ...

-- Questie's quest, NPC and item data, read from the QuestieDB addon alone or through Questie.
--
-- Newer Questie keeps its database in a separate addon, QuestieDB, which hands it out as `LibQuestieDB` (entities
-- `Quest`, `Npc`, `Item` with `Get(id, field)` and `GetAllIds`, plus whole support tables such as the zone maps).
-- Questie's own `QueryQuestSingle` *is* `LibQuestieDB.Quest.Get`, so reading LibQuestieDB gives the same answers, and
-- with QuestieDB alone (no Questie: a Blizzard-like UI) @questie, @npc and the Questie filters still work. When Questie
-- is installed, its corrections and translations go into that same shared data during its start-up, so reads wait until
-- it is ready. An older Questie with the data built in (no LibQuestieDB) is read through its QuestieLoader modules.
--
-- `QD.DB` gives a Questie-shaped table: QueryQuestSingle/QueryNPCSingle/QueryItemSingle(id, field) (and from QuestieDB,
-- RawNPCSingle/RawQuestSingle/RawObjectSingle: the base data, untranslated),
-- QuestIds/NpcIds/ItemIds (ascending id lists), npcFlags (the flag bits of this game version). `QD.UiMapOfArea(areaId)`
-- and `QD.DungeonLocation(areaId)` stand in for Questie's ZoneDB.

local QD = {}
ns.QuestieData = QD

local Safe = ns.Safe

-- How Terminal gets the library (1.13.1, QuestieDB's author's ask, Terminal's issue #1): from QuestieDB 1.1.12 on, asked
-- once by name for the contract Terminal is written against, GetLibQuestieDB(6, "Terminal"), so QuestieDB can change
-- its API without breaking Terminal and name it when it needs an update. A refusal gives nil (QuestieDB tells the
-- player why): no data from it then, not its global either. Before 1.1.12: its `LibQuestieDB` global, the only way
-- there was (the global is going away; a later QuestieDB names in chat each addon still reading it).
QD.CONTRACT = 6
local given -- what GetLibQuestieDB gave, asked once a session (false: refused, or it failed)
local refusedWhy -- (what QuestieDB said when it refused: .integrations says it; review 1.13.13)
--- The QuestieDB library as Terminal may read it, or nil.
function QD.Library()
	local get = rawget(_G, "GetLibQuestieDB")
	if type(get) ~= "function" then return rawget(_G, "LibQuestieDB") end
	if given == nil then
		local ok, lib, why = pcall(get, QD.CONTRACT, ADDON)
		given = ok and type(lib) == "table" and lib or false
		if not given then
			refusedWhy = ns.Str(ok and why or lib) or "?"
			if ns.Trace then ns:Trace("questiedb: GetLibQuestieDB(" .. QD.CONTRACT .. ") gave nothing: " .. refusedWhy) end
		end
	end
	return given or nil
end
function QD.ForgetLibrary() given, refusedWhy = nil, nil end -- (tests)
--- Why QuestieDB refused Terminal's contract, or nil when it didn't.
function QD.Refused() return given == false and refusedWhy or nil end

--- The QuestieDB addon's library, when it is loaded and has what Terminal reads.
function QD.Lib()
	local L = QD.Library()
	if type(L) ~= "table" then return nil end
	local q, n = L.Quest, L.Npc
	if type(q) == "table" and type(q.Get) == "function" and type(n) == "table" and type(n.Get) == "function" then return L end
end

function QD.HasQuestie() return type(rawget(_G, "Questie")) == "table" end

function QD.QuestieReady()
	local Q = rawget(_G, "Questie")
	return type(Q) == "table" and Q.API and Q.API.isReady and rawget(_G, "QuestieLoader") and true or false
end

--- One of Questie's own modules (QuestieLink, QuestieMap, ZoneDB...), only once Questie is ready.
function QD.Module(name)
	if not QD.QuestieReady() then return nil end
	local L = rawget(_G, "QuestieLoader")
	local m = L and L.ImportModule and Safe(L.ImportModule, L, name)
	return type(m) == "table" and m or nil
end

--- A Questie module whether or not Questie says it's ready (QuestieLink only reads; a test, an old Questie).
function QD.AnyModule(name)
	local L = rawget(_G, "QuestieLoader")
	local m = type(L) == "table" and L.ImportModule and Safe(L.ImportModule, L, name)
	return type(m) == "table" and m or nil
end

--- Is the data there to read now? QuestieDB alone: from login. With Questie: once it's ready.
function QD.Ready()
	if QD.HasQuestie() then
		if not QD.QuestieReady() then return false end
		return QD.Lib() ~= nil or QD.Module("QuestieDB") ~= nil
	end
	return QD.Lib() ~= nil
end

--- Where the data comes from: "Questie", "QuestieDB", or nil.
function QD.Source()
	if QD.HasQuestie() then return "Questie" end
	if QD.Lib() then return "QuestieDB" end
end

local function SortedKeys(t)
	local ids = {}
	for id in pairs(type(t) == "table" and t or {}) do if type(id) == "number" then ids[#ids + 1] = id end end
	table.sort(ids)
	return ids
end

--- An entity's ids from LibQuestieDB, or nil when it can't give them (its API changed: Questie.lua says so).
local function LibIds(entity)
	local ids = entity and entity.GetAllIds and Safe(entity.GetAllIds)
	if type(ids) ~= "table" then return nil end
	if #ids > 0 or next(ids) == nil then return ids end
	return SortedKeys(ids) -- (a hashmap after all)
end

-- the flag bits for NPC roles: shared, or this flavour's rules (WoW Forever plays by Classic's)
local function LibNpcFlags(L)
	local E = L.Enum
	if type(E) ~= "table" then return nil end
	if type(E.npcFlags) == "table" then return E.npcFlags end
	local flavor = L.flavor
	local by = E.byExpansion
	if type(by) ~= "table" then return nil end
	local set = by[(type(flavor) == "table" and (flavor.rules or flavor.expansion)) or "Classic"] or by.Classic
	return type(set) == "table" and set.npcFlags or nil
end

local libDB, libFrom -- made once per library table
local libModule -- Questie's QuestieDB module once found (looked up per call until then: Questie may come later)
local QUESTIE_DB = {} -- (an older Questie: its module, wrapped the same way)

--- The data, Questie-shaped, or nil while it can't be read (see Ready).
function QD.DB()
	-- (the library wrapped already, and nothing it hangs on changed (the same library; Questie's module found, or no
	-- Questie): at once. NPC filters ask per row on every keystroke)
	if libDB and QD.Library() == libFrom and (libModule or not QD.HasQuestie()) then
		if libModule and type(libModule.npcFlags) == "table" then libDB.npcFlags = libModule.npcFlags end -- (its own, as below)
		return libDB
	end
	-- (an older Questie, no library: its module wrapped already, the same Questie still there: at once, not two
	-- ImportModule calls per NPC row)
	local w0 = QUESTIE_DB
	if w0.module and w0.loader == rawget(_G, "QuestieLoader") and QD.Library() == nil and QD.QuestieReady() then
		w0.npcFlags = w0.module.npcFlags
		return w0
	end
	if not QD.Ready() then return nil end
	local L = QD.Lib()
	if L then
		if libFrom ~= L then
			libFrom, libModule = L, nil
			local item = L.Item
			libDB = {
				QueryQuestSingle = L.Quest.Get,
				QueryNPCSingle = L.Npc.Get,
				-- (a field as the base data has it, untranslated: English. On another client QuestieDB translates names,
				-- titles and objectives; titles are matched in English, Search/Filters/Npcs.lua)
				RawNPCSingle = type(L.Npc.GetRaw) == "function" and L.Npc.GetRaw or nil,
				-- (an object's base name, English: @mailbox's names are looked for in English, Objects.lua)
				RawObjectSingle = type(L.Object) == "table" and type(L.Object.GetRaw) == "function" and L.Object.GetRaw or nil,
				-- (a quest as the base data has it, before QuestieDB's corrections: the Library Books' sort, Books.lua)
				RawQuestSingle = type(L.Quest.GetRaw) == "function" and L.Quest.GetRaw or nil,
				QueryItemSingle = item and item.Get or nil,
				QueryObjectSingle = type(L.Object) == "table" and L.Object.Get or nil,
				QuestIds = function() return LibIds(L.Quest) end,
				NpcIds = function() return LibIds(L.Npc) end,
				ItemIds = function() return LibIds(item) end,
				ObjectIds = function() return LibIds(L.Object) end,
				npcFlags = LibNpcFlags(L),
				source = "QuestieDB",
			}
		end
		-- Questie's own flag table (it knows its client) when Questie is there. The module is looked up (a pcall'd
		-- ImportModule) only until it's found: NPC filters ask for the data per row
		local M = libModule
		if not M then
			M = QD.Module("QuestieDB")
			libModule = M
		end
		if M and type(M.npcFlags) == "table" then libDB.npcFlags = M.npcFlags end
		return libDB
	end
	local M = QD.Module("QuestieDB")
	if not (M and (M.QueryQuestSingle or M.QueryNPCSingle or M.QueryItemSingle)) then return nil end
	local w = QUESTIE_DB
	w.loader = rawget(_G, "QuestieLoader")
	if w.module ~= M then
		w.module = M
		w.QueryQuestSingle, w.QueryNPCSingle, w.QueryItemSingle = M.QueryQuestSingle, M.QueryNPCSingle, M.QueryItemSingle
		w.QueryObjectSingle = M.QueryObjectSingle
		w.ObjectIds = function() return SortedKeys(M.ObjectPointers) end
		-- (an older Questie gives an NPC's spawns through GetNPC)
		w.GetNPC = M.GetNPC and function(_, id) return M:GetNPC(id) end or nil
		w.QuestIds = function() return SortedKeys(M.QuestPointers) end
		w.NpcIds = function() return SortedKeys(M.NPCPointers) end
		w.ItemIds = function()
			if type(M.ItemPointers) == "table" then return SortedKeys(M.ItemPointers) end
			local L = QD.Library() -- (a Questie between the two: ids from the library)
			return type(L) == "table" and LibIds(L.Item) or {}
		end
		w.source = "Questie"
	end
	w.npcFlags = M.npcFlags
	return w
end

----------------------------------------------------------------------
-- Zones: area id -> the game's map id, dungeon entrances (Questie's ZoneDB, else QuestieDB's tables)
----------------------------------------------------------------------

local zones -- { map = areaId -> uiMapId, dungeons, alt = alternative area -> dungeon area }

-- QuestieDB keeps the maps as Lua text ("return { ... }"), decoded by whoever reads them
local function Decode(v)
	if type(v) == "table" then return v end
	if type(v) ~= "string" then return nil end
	local load = rawget(_G, "loadstring") or rawget(_G, "load")
	local fn = load and load(v)
	local ok, t = false, nil
	if fn then ok, t = pcall(fn) end
	return ok and type(t) == "table" and t or nil
end

-- (its zone tables not where Terminal reads them: said once, as every part of an addon that changed is. While Questie is
-- still starting it may only be early: asked again)
local function NoZones(why)
	if not QD.Ready() then return nil end
	zones = false
	local I = ns.Integrations
	if I and I.Failed then I.Failed("Questie", ns.L["Places by name, and some distances and map pins, are unavailable."], why) end
	return nil
end
local function LibZones()
	if zones ~= nil then return zones or nil end
	local L = QD.Lib()
	if not L then return nil end
	local S = L.Support
	local Z = type(S) == "table" and S.Get and Safe(S.Get, "ZoneDB")
	local P = type(Z) == "table" and Z.private
	if type(P) ~= "table" then return NoZones("Support.Get(\"ZoneDB\") " .. type(Z) .. ", its private " .. type(P)) end
	local map = Decode(P.areaIdToUiMapId)
	if not map then return NoZones("ZoneDB.areaIdToUiMapId: " .. type(P.areaIdToUiMapId)) end
	local copy = {}
	for k, v in pairs(map) do copy[k] = v end
	for k, v in pairs(Decode(P.areaIdToUiMapIdOverride) or {}) do copy[k] = v end
	local dungeons = type(P.dungeons) == "table" and P.dungeons or {}
	local alt = {}
	for areaId, d in pairs(dungeons) do
		for _, a in ipairs(type(d) == "table" and type(d[2]) == "table" and d[2] or {}) do alt[a] = areaId end
	end
	-- the parts of a zone (towns, camps: Ratchet -> The Barrens), for places by name ("vendor ratchet")
	local subs = {}
	for k, v in pairs(Decode(P.subZoneToParentZone) or {}) do subs[k] = v end
	for k, v in pairs(Decode(P.subZoneToParentZoneOverride) or {}) do subs[k] = v end
	zones = { map = copy, dungeons = dungeons, alt = alt, sub = subs }
	return zones
end

--- The zone tables: { map = areaId -> uiMapId, sub = sub area -> its zone's area, dungeons }, or nil.
function QD.Zones() return LibZones() end

-- ("@npc ... sort:distance" asks here for every spawn's area, and each ask was a pcall'd ImportModule and a pcall into
-- ZoneDB: ~28k a keystroke. Questie's ZoneDB module is kept once found (looked up again for another QuestieLoader), and
-- each area's map once worked out, per source: a few hundred areas.)
local zoneMod, zoneLoader -- Questie's ZoneDB module, and the QuestieLoader it came from
local function ZoneModule()
	if not QD.QuestieReady() then return nil end -- (as QD.Module: only once Questie is ready)
	local loader = rawget(_G, "QuestieLoader")
	if zoneLoader ~= loader then zoneMod, zoneLoader = nil, loader end
	if not zoneMod then zoneMod = QD.Module("ZoneDB") end
	return zoneMod
end
local uiOfArea, uiFrom = {}, nil -- area -> uiMap (false: none), and where they came from (ZoneDB or QuestieDB's tables)

function QD.UiMapOfArea(areaId)
	if areaId == nil then return nil end
	local Z = ZoneModule()
	local src = (Z and Z.GetUiMapIdByAreaId) and Z or LibZones()
	if not src then return nil end
	if src ~= uiFrom then uiOfArea, uiFrom = {}, src end
	local ui = uiOfArea[areaId]
	if ui == nil then
		if src == Z then ui = Safe(Z.GetUiMapIdByAreaId, Z, areaId) else ui = src.map[areaId] end
		-- (0 is "no map" on either path: Questie's ZoneDB passed it on as a map)
		if type(ui) ~= "number" or ui == 0 then ui = false end
		uiOfArea[areaId] = ui
	end
	return ui or nil
end

--- A dungeon's entrances ({ { areaId, x, y }, ... }, percentages), or nil when the area isn't one.
function QD.DungeonLocation(areaId)
	local Z = ZoneModule()
	if Z and Z.GetDungeonLocation then return Safe(Z.GetDungeonLocation, Z, areaId) end
	local z = LibZones()
	if not z then return nil end
	local d = z.dungeons[areaId] or z.dungeons[z.alt[areaId] or false]
	return type(d) == "table" and d[4] or nil
end

--- Run fn once the data can be read: now, at Questie's ready, or (QuestieDB alone) now as well.
function QD.OnReady(fn)
	if QD.Ready() then return fn() end
	local Q = rawget(_G, "Questie")
	if type(Q) == "table" and Q.API and Q.API.RegisterOnReady then Safe(Q.API.RegisterOnReady, fn) end
end

QD.ResetForTests = function()
	libDB, libFrom, libModule, zones = nil, nil, nil, nil; QUESTIE_DB.module = nil
	zoneMod, zoneLoader, uiOfArea, uiFrom = nil, nil, {}, nil
end
