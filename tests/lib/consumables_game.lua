-- The game the consumables' tests stand in for (tests/smoke/consumables.lua, consumables_set.lua): a level 45 warrior with a
-- sword, First Aid 210. Returns an environment for the test (level, weapon, off, me, w, held, sold, given... are what the
-- stand-ins read: set them), and what puts the game back.
local T = ...
local ns, UI = T.ns, T.UI
local CN, F, I = ns.Consumables, ns.Filters, ns.Integrations
local env = setmetatable({}, { __index = _G })
setfenv(1, env)

local was = { class = _G.UnitClass, level = _G.UnitLevel, inv = _G.GetInventoryItemID, instant = C_Item.GetItemInfoInstant, name = C_Item.GetItemNameByID,
	count = C_Item.GetItemCount, profs = ns.Professions.PlayerProfessions, field = I.ItemField, weights = F.MyWeights, sets = F.MyWeightSets,
	rep = rawget(_G, "C_Reputation"), easy = ns.db.easyMode, db = ns.QuestieData.DB }
me = { "Warrior", "WARRIOR", 1 }
level, weapon, off, aid, reaction, held = 45, 7, nil, 210, 4, {}
w = { str = 1, agi = 0.5, ap = 0.5, crit = 6, dps = 7, sta = 0.4, armor = 0.01 }
_G.UnitClass = function() return me[1], me[2], me[3] end
_G.UnitLevel = function() return level end
_G.GetInventoryItemID = function(_, slot) return slot == 16 and weapon and 990001 or slot == 17 and off and 990002 or nil end
C_Item.GetItemInfoInstant = function(id) if id == 990001 then return id, "Weapon", "", "", "", 2, weapon elseif id == 990002 then return id, "Weapon", "", "", "", 2, off end return was.instant and was.instant(id) end
C_Item.GetItemNameByID = function(id) return not (_G.CONS_NAMELESS and id == 12404) and "Thing " .. id or nil end
C_Item.GetItemCount = function(id) return held[id] or 0 end
ns.Professions.PlayerProfessions = function() return { { name = "First Aid", skillLine = 129, rank = aid } } end
F.MyWeights = function() return w end
F.MyWeightSets = function() return { { w, "arms" } } end
_G.C_Reputation = { GetFactionDataByID = function(id) return { name = "Argent Dawn", reaction = reaction } end }
sold, known, given, nameless, closed = { [159] = true }, true, {}, {}, {}
ns.QuestieData.DB = function() return { QueryQuestSingle = function(q, field) return field == "requiredMinRep" and closed[q] and { 270, 21000 } or field == "zoneOrSort" and (q == 9 and -22 or 1377) or field == "requiredLevel" and q * 10 or nil end } end
I.ItemField = function(id, field)
	if not known then return nil end
	if field == "vendors" and sold[id] then return { 1 } end
	if field == "npcDrops" and (id == 12820 or id == 289087 or id == 288896) then return { 2 } end
	if field == "questRewards" then return given[id] end
	if field == "itemDrops" and id == 22239 then return { 21812 } end
	if field == "name" and nameless[id] then return "Questie " .. id end
	return nil
end

function Ids(query)
	ns:Changed("supply")
	local t = {}
	for i, e in ipairs(UI:SearchText(query)) do t[i] = tostring(e.itemID or e.name) end
	return table.concat(t, " ")
end
function First(query, n) local t = {} for id in Ids(query):gmatch("%S+") do t[#t + 1] = id if #t == (n or 1) then break end end return table.concat(t, " ") end
function Best(purpose) return Ids("@supply is:best purpose:" .. purpose .. " sort:strongest") end
function Set(query) local t = {} for id in Ids(query):gmatch("%S+") do t[#t + 1] = tonumber(id) end table.sort(t) return table.concat(t, " ") end

return env, function()
	_G.UnitClass, _G.UnitLevel, _G.GetInventoryItemID, C_Item.GetItemInfoInstant, C_Item.GetItemNameByID = was.class, was.level, was.inv, was.instant, was.name
	C_Item.GetItemCount, ns.Professions.PlayerProfessions, I.ItemField, F.MyWeights, F.MyWeightSets = was.count, was.profs, was.field, was.weights, was.sets
	_G.C_Reputation, ns.db.easyMode, ns.QuestieData.DB, _G.CONS_NAMELESS = was.rep, was.easy, was.db, nil
	UI:EasyChanged(); CN.Forget(); ns:Changed("supply"); UI:SearchText("")
end
