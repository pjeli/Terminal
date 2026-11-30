-- (1.9.3, the player: "What biome am I in?", then "I should also be able to ask 'what biome is X' and get results, where
-- X is a zone / sub-zone name") a place's area types from the game's own lists of areas (Search/Questions/Biome.lua).
local T = ...
local ns, check = T.ns, T.check
local BI, BN, F, Q = ns.Biome, ns.Bonus, ns.Filters, ns.Questions

io.write("[biome: a place's area types from the game's lists]\n")

-- the game's names for some areas (the ids are the client's AreaTable ones the generated lists carry)
local NAMES = { [12] = "Elwynn Forest", [87] = "Goldshire", [10] = "Duskwood", [17] = "The Barrens", [209] = "Shadowfang Keep",
	[1519] = "Stormwind City", [130] = "Silverpine Forest", [85] = "Tirisfal Glades", [1497] = "Undercity",
	[236] = "Shadowfang Keep" } -- (236: the building in Silverpine Forest; 209 the dungeon)
local hadMap = _G.C_Map
_G.C_Map = hadMap or {}
local C_Map = _G.C_Map
local was = { area = C_Map.GetAreaInfo, zone = _G.GetRealZoneText, sub = _G.GetSubZoneText }
C_Map.GetAreaInfo = function(id) return NAMES[id] end
local zone, sub = "Elwynn Forest", "Goldshire"
_G.GetRealZoneText = function() return zone end
_G.GetSubZoneText = function() return sub end
BI.Reset()

local function Types(name)
	local found = BI.Find(name)
	if not found or #found ~= 1 then return found and ("(" .. #found .. " places)") or "(none)" end
	local out = {}
	for _, s in ipairs(BI.Spots(found[1])) do out[#out + 1] = (s.where and s.where .. ": " or "") .. table.concat(s.keys, ",") end
	return table.concat(out, " / ")
end

do -- the lists, from the client's tables (tests/gen_data.py biomes)
	local n = 0
	for _ in pairs(BI.GROUPS) do n = n + 1 end
	check(n == 9 and BI.GROUPS.volcanic == nil and #BI.PARENTS > 2000,
		"nine area types (the game lists no Volcanic areas), every named area's parent: " .. n)
	check(Types("duskwood") == "forest,swamp,haunted", "Duskwood: " .. Types("duskwood"))
	check(Types("Goldshire") == "forest", "a subzone: its zone's (Goldshire is in Elwynn Forest): " .. Types("Goldshire"))
	check(Types("barrens") == "wasteland,mountainous,desert", "The Barrens without its \"The\": " .. Types("barrens"))
	-- (1.9.4) the dungeon and the building outside it share a name; the dungeon is no Wasteland
	check(Types("sfk") == "forest,haunted,stronghold / Silverpine Forest: forest,wasteland,haunted",
		"a dungeon by its shorthand, apart from the building outside named alike: " .. Types("sfk"))
	check(Types("Stormwind City") == "forest,stronghold", "a capital: " .. Types("Stormwind City"))
	check(Types("forest") == "(2 places)", "part of a name: each place it's in: " .. Types("forest"))
	check(Types("xyzzy") == "(none)", "a name no area has")
end

do -- where you stand
	local keys, place = BI.Here()
	check(place == "Goldshire, Elwynn Forest" and table.concat(keys, ",") == "forest", "here: " .. tostring(place))
	zone, sub = "Duskwood", "Goldshire" -- (a subzone named like another zone's: not this zone's, the zone's own)
	keys, place = BI.Here()
	check(place == "Duskwood" and table.concat(keys, ",") == "forest,swamp,haunted", "a subzone not inside the zone: the zone's: " .. tostring(place))
	zone, sub = "Shadowfang Keep", "" -- (1.9.4: inside the dungeon, not the building in Silverpine Forest)
	keys, place = BI.Here()
	check(table.concat(keys, ",") == "forest,haunted,stronghold", "in a dungeon named as a building outside: the dungeon's: " .. table.concat(keys, ","))
	zone, sub = "", ""
	check(BI.Here() == nil, "the game doesn't say where you are: nil")
	zone, sub = "Elwynn Forest", "Goldshire"
end

do -- the question
	local function Ask(line)
		local rows, note = Q.Answer(line)
		local out = {}
		for _, e in ipairs(rows or {}) do out[#out + 1] = e.name end
		return table.concat(out, "; "), note
	end
	local rows, note = Ask("what biome am i in")
	check(rows:find("^Forest and Grassland;") and tostring(note):find("Goldshire, Elwynn Forest", 1, true),
		"what biome am i in: " .. rows .. " / " .. tostring(note))
	rows = Ask("my biome")
	check(rows:find("^Forest and Grassland"), "my biome: " .. rows)
	rows, note = Ask("what biome is duskwood")
	check(rows == "Forest and Grassland; Swamp; Haunted" and tostring(note):find("Duskwood", 1, true), "what biome is duskwood: " .. rows)
	rows = Ask("goldshire biome")
	check(rows == "Forest and Grassland", "goldshire biome: " .. rows)
	rows = Ask("what biome is the barrens in")
	check(rows == "Wasteland; Mountainous; Desert", "what biome is the barrens in: " .. rows)
	rows = Ask("what area type is tirisfal glades")
	check(rows == "Forest and Grassland; Wasteland; Haunted", "what area type is tirisfal glades: " .. rows)
	rows = Ask("what biome is shadowfang keep")
	check(rows == "Shadowfang Keep; Shadowfang Keep, Silverpine Forest", "one name, two places: each apart: " .. rows)
	rows = Ask("what biome is xyzzy")
	check(rows:find("xyzzy", 1, true), "an unknown place, asked: says so: " .. rows)
	rows = Ask("what biome is forest")
	check(rows == "Elwynn Forest; Silverpine Forest", "part of a name: each place: " .. rows)
	check(BI.Question("biome") == nil and BI.Question("biome gear") == nil and BI.Question("xyzzy biome") == nil,
		"\"biome\" alone, \"biome gear\", an unknown name not asked: still searches")
	C_Map.GetAreaInfo = function() return nil end
	BI.Reset()
	rows = Ask("what biome is duskwood")
	check(rows:find("duskwood", 1, true), "no names from the game: no place known, said: " .. rows)
	C_Map.GetAreaInfo = function(id) return NAMES[id] end
	BI.Reset()
end

do -- bonus:here: gear with a bonus where you stand
	local ofRow = BN.OfRow
	BN.OfRow = function(e) return e.b end
	local rows = {
		{ id = 1, b = { { area = true, key = "forest" } } },
		{ id = 2, b = { { area = true, key = "haunted" } } },
		{ id = 3, b = { { key = "undead" } } },
	}
	local function Pass(word)
		local f = F.Parse(word)
		local out = {}
		for _, e in ipairs(rows) do if f and F.Pass(e, { f }) then out[#out + 1] = e.id end end
		return table.concat(out, ",")
	end
	check(Pass("bonus:here") == "1", "in Elwynn Forest: its forest bonus: " .. Pass("bonus:here"))
	zone, sub = "Duskwood", ""
	check(Pass("bonus:here") == "1,2", "in Duskwood: forest and haunted: " .. Pass("bonus:here"))
	-- (1.9.6) the filter's line says which area types it took, or that there's none where you stand
	check(BN.Say("here"):find("(Forest and Grassland, Swamp, Haunted)", 1, true), "bonus:here says Duskwood's: " .. BN.Say("here"))
	zone, sub = "Xyzzy", ""
	check(BN.Say("here"):find("no area type", 1, true), "bonus:here where no list has you: says so: " .. BN.Say("here"))
	zone, sub = "Elwynn Forest", "Goldshire"
	BN.OfRow = ofRow
	local specs = BN.Take({ "gear", "with", "a", "bonus", "here" })
	check(specs[1] == "bonus:here", "\"gear with a bonus here\": bonus:here: " .. tostring(specs[1]))
	specs = BN.Take({ "gear", "for", "my", "biome" })
	check(specs[1] == "bonus:here", "\"gear for my biome\": bonus:here: " .. tostring(specs[1]))
	-- (1.9.5) "forest biome": an area type said, gear with its bonus; not the places named like "forest"
	specs = BN.Take({ "forest", "biome" })
	check(#specs == 1 and specs[1] == "bonus:forest", "\"forest biome\": bonus:forest alone: " .. table.concat(specs, " "))
	specs = BN.Take({ "swamps", "biomes", "gear" })
	check(#specs == 1 and specs[1] == "bonus:swamp", "\"swamps biomes gear\": bonus:swamp: " .. table.concat(specs, " "))
	check(BI.Question("forest biome") == nil and BI.Question("swamp biome") == nil and BI.Question("what biome is forest") ~= nil,
		"an area type and \"biome\": a search; asked \"what biome is forest\": the places")
	specs = BN.Take({ "biome", "gear" })
	check(specs[1] == "bonus:area", "\"biome gear\" still any area bonus: " .. tostring(specs[1]))
end

C_Map.GetAreaInfo, _G.GetRealZoneText, _G.GetSubZoneText = was.area, was.zone, was.sub
_G.C_Map = hadMap
BI.Reset()
