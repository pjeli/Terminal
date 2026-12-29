-- @itemuse (1.16.12, the player's pick from the 2026-12-29 addon survey): items by what they do, from the client's own
-- data; what can be had, what you carry first; does: on your own lists; "items that let me walk on water", "what cures
-- poison", "trinkets that break fear" (Providers/ItemUses.lua).
local T = ...
local ns, UI, check = T.ns, T.UI, T.check
local IU, CN, F, L, I = ns.ItemUses, ns.Consumables, ns.Filters, ns.L, ns.Integrations
io.write("[item uses: what each item does]\n")

local was = { class = _G.UnitClass, level = _G.UnitLevel, side = _G.UnitFactionGroup, name = C_Item.GetItemNameByID, count = C_Item.GetItemCount,
	profs = ns.Professions.PlayerProfessions, field = I.ItemField, easy = ns.db.easyMode, instant = C_Item.GetItemInfoInstant, walk = UI.WalkTo }

do -- the data: every thing it does has its words, every item its numbers
	local n, seen = 0, {}
	for _, it in ipairs(IU.Items()) do
		n = n + 1; seen[it.does] = true
		if not (it.id and it.level and IU.LABEL[it.does]) then check(false, "an item without its numbers: " .. tostring(it.id)) end
	end
	for does in pairs(IU.LABEL) do check(seen[does], "nothing does " .. does) end
	check(n > 250 and IU.Does(8827, "waterwalk") and IU.Does(18986, "teleport") and IU.Does(8529, "disguise") and not IU.Does(8827, "teleport"),
		"the client's items, and those a script does: " .. n)
	check(not IU.Does(5951, "curepoison") and not IU.Does(10586, "root") and not IU.Does(16380, "invisible"), "no towelette, no grimoire")
end

local level, classID, side, held, sold, sure = 40, 1, "Horde", {}, { [8827] = true, [4984] = true, [18834] = true, [18845] = true, [18854] = true, [20048] = true, [20127] = true }, true
_G.UnitClass = function() return "Class", "CLASS", classID end
_G.UnitLevel = function() return level end
_G.UnitFactionGroup = function() return side end
C_Item.GetItemNameByID = function(id)
	return (id == 18834 or id == 18845) and "Insignia of the Horde" or id == 18854 and "Insignia of the Alliance" or (id == 20048 or id == 20127) and "Highlander's Plate Greaves"
		or id == 9154 and "Draught of Detect Undead" or "Thing " .. id
end
C_Item.GetItemCount = function(id) return held[id] or 0 end
ns.Professions.PlayerProfessions = function() return { { name = "Engineering", skillLine = 202, rank = 200 } } end
C_Item.GetItemInfoInstant = function(id)
	if id == 18834 then return id, "Armor", "", "INVTYPE_TRINKET", 1, 4, 0 elseif IU.Does(id, "freestun") then return id, "Consumable", "", "", 1, 0, 1 end
	return was.instant(id)
end
I.ItemField = function(id, field)
	if not sure then return nil end
	return field == "vendors" and (sold[id] or id == 159) and { 1 } or nil
end
local function Again() CN.Forget(); IU.Forget(); ns:Changed("itemuse"); UI.lastScan = nil end
local function Ids(line)
	Again()
	local t = {}
	for i, e in ipairs(UI:SearchText(line)) do t[i] = tostring(e.itemID or e.name) end
	return " " .. table.concat(t, " ") .. " "
end
local function Row(id, does)
	Again()
	for _, e in ipairs(ns:GetEntries(ns.providers.itemuse)) do if e.itemID == id and e.does == does then return e end end
end

local ok, err = pcall(function()
	ns.db.easyMode = false; UI:EasyChanged()
	-- what can be had
	local ids = Ids("@itemuse does:waterwalk")
	check(ids:find(" 8827 ", 1, true) and not ids:find(" 259890 ", 1, true), "a potion that's made; not the waders nothing gives: " .. ids)
	held[259890] = 1
	check(Ids("@itemuse does:waterwalk"):find(" 259890 8827 ", 1, true) == 1, "unless you have them, first then: " .. Ids("@itemuse does:waterwalk"))
	check(Ids("@itemuse does:waterwalk is:carried") == " 259890 ", "is:carried")
	held[259890] = nil
	-- a row: what it does, how long, how much, what it needs, where from
	local skull, cloak = Row(4984, "run"), Row(4397, "invisible")
	check(skull and skull.detail:find(L["Run faster"] .. " +60%", 1, true) == 1 and skull.detail:find(L["vendor"], 1, true), "how much faster, and where from: " .. tostring(skull and skull.detail))
	check(cloak and cloak.usableNow == true and cloak.detail:find("10", 1, true), "Engineering 200: usable, ten seconds: " .. tostring(cloak and cloak.detail))
	check(Row(18984, "teleport").usableNow == false, "one that needs 260: not yet")
	-- one a class, a side, a level range: yours
	check(Ids("@itemuse does:freestun insignia") == " 18834 ", "a Horde warrior's insignia only: " .. Ids("@itemuse does:freestun insignia"))
	side, classID = "Alliance", 1
	check(Ids("@itemuse does:freestun insignia") == " 18854 ", "an Alliance warrior's: " .. Ids("@itemuse does:freestun insignia"))
	check(Ids("@itemuse does:run greaves") == " 20048 " or Ids("@itemuse does:run greaves") == " 20127 ", "one row for boots of one name: " .. Ids("@itemuse does:run greaves"))
	side = "Horde"
	-- Enter: where to get it
	local walked
	UI.WalkTo = function(_, line) walked = line end
	local e = Row(8827, "waterwalk")
	e.activate(e)
	check(type(walked) == "string" and walked:find("Thing 8827", 1, true) ~= nil and select(1, ns.Easy.Verbs(e)) == L["where to get it"], "Enter: where to get it: " .. tostring(walked))
	-- does: on another list's rows
	local f = F._.KEYS.does("teleport")
	check(f({ kind = "items", itemID = 6948 }) and not f({ kind = "items", itemID = 8827 }) and not f({ kind = "spells" }) and F._.KEYS.does("nonsense") == nil, "does: judges any item")
	-- the questions, in both modes
	for _, easy in ipairs({ true, false }) do
		ns.db.easyMode = easy; UI:EasyChanged()
		check(Ids("items that let me walk on water") == " 8827 ", "items that let me walk on water: " .. Ids("items that let me walk on water"))
		check(Ids("items that track undead") == " 9154 ", "a word left over is the item's: " .. Ids("items that track undead"))
	end
	ns.db.easyMode = false; UI:EasyChanged()
	local function Line(text) local q = IU.Question(text) return q and IU.Line(q) or "none" end
	for text, want in pairs({
		["how can i breathe underwater"] = "@itemuse does:waterbreath sort:list ", ["what cures poison"] = "@itemuse does:curepoison sort:list ",
		["trinkets that break fear"] = "@itemuse does:freefear slot:trinket sort:list ", ["do i have anything that teleports"] = "@itemuse does:teleport is:owned sort:list ",
		["anything in my bags that teleports"] = "@itemuse does:teleport is:carried sort:list ", ["what breaks fear"] = "@itemuse does:freefear sort:list ",
		["how can i run faster"] = "@itemuse does:run sort:list ", ["which disguises do i have"] = "@itemuse does:disguise is:owned sort:list ",
		["i need something to walk on water"] = "@itemuse does:waterwalk sort:list ", ["items that increase run speed"] = "@itemuse does:run sort:list ",
		["items that track undeads"] = "@itemuse does:track undead sort:list ", ["what spell cures poison"] = "none", ["helm that increases run speed"] = "none", ["boots that increase run speed"] = "none", ["how do i sprint"] = "none", ["how do i unlock flight paths"] = "none",
		["disguises"] = "@itemuse does:disguise sort:list ", ["items that revive people"] = "@itemuse does:revive sort:list ",
		["something to get rid of a curse"] = "@itemuse does:curecurse sort:list ", ["items i can use to see stealthed players"] = "@itemuse does:seestealth is:usable sort:list ",
		["items that make me immune to stuns"] = "@itemuse does:freestun sort:list ", ["what lets me fall slowly"] = "@itemuse does:slowfall sort:list ",
		-- not this question
		["how do i stun"] = "none", ["invisibility potion"] = "none", ["water walking"] = "none", ["track quests"] = "none", ["fear"] = "none",
		["items in my bags"] = "none", ["items that track my mail"] = "none", ["parachute cloak"] = "none", ["how do i teleport to dalaran"] = "none",
	}) do check(Line(text) == want, text .. ": " .. Line(text)) end
	check(IU.None({ mine = "carried" })[1].name == L["Nothing you carry does that"] and IU.None({ mine = "owned" })[1].name == L["Nothing you have does that"], "none carried: said")
	-- (1.16.18, the review) whose it is, what it can't do, and your bank
	check(IU.Does(4381, "freepolymorph") and IU.Does(10720, "root") and not IU.Does(6635, "seeinvisible") and not IU.Does(276895, "disguise"), "a recombobulator, a net; no totem quest's drink, no cocoon")
	side, classID, level = "Horde", 1, 60
	sold[20159], sold[20208], sold[20048], sold[5634], sold[5232] = true, true, true, true, true
	local row = Row(5634, "freestun")
	check(row and row.ward and row.detail:find(L["Prevent stuns"], 1, true) == 1, "Free Action Potion prevents: " .. tostring(row and row.detail))
	check(Row(20048, "run") == nil and Row(20208, "run") ~= nil, "the other side's boots aren't yours")
	check(Row(5232, "revive") == nil, "a warrior makes no soulstone")
	_G.UnitClass = function() return "Class", "MAGE", 8 end
	C_Item.GetItemInfoInstant = function(id) if id == 20208 then return id, "Armor", "Plate", "INVTYPE_FEET", 1, 4, 4 end return was.instant(id) end
	check(Row(20208, "run").usableNow == false, "a mage wears no plate")
	_G.UnitClass = function() return "Class", "WARLOCK", 9 end
	check(Row(5232, "revive") ~= nil, "a warlock does")
	held[8827] = nil
	local count = C_Item.GetItemCount
	C_Item.GetItemCount = function(id, bank) return id == 8827 and (bank and 3 or 0) or count(id) end
	check(Ids("@itemuse does:waterwalk is:carried"):find(" 8827 ", 1, true) == nil and Ids("do i have anything to walk on water"):find(" 8827 ", 1, true) ~= nil,
		"in your bank: you have it: " .. Ids("do i have anything to walk on water"))
	-- without Questie: what's made, and the footer says so
	sure = false
	check(Ids("@itemuse does:waterwalk"):find(" 8827 ", 1, true) and IU.Footer({ does = "waterwalk" }):find(L["without Questie, some may be impossible to get"], 1, true) ~= nil, "without Questie: said")
end)

_G.UnitClass, _G.UnitLevel, _G.UnitFactionGroup, C_Item.GetItemNameByID, C_Item.GetItemCount = was.class, was.level, was.side, was.name, was.count
ns.Professions.PlayerProfessions, I.ItemField, C_Item.GetItemInfoInstant, UI.WalkTo, ns.db.easyMode = was.profs, was.field, was.instant, was.walk, was.easy
UI:EasyChanged()
Again()
UI:SearchText("")
check(ok, "item uses: " .. tostring(err))
