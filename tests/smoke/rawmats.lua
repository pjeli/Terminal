-- Mats for several crafts and raw mats (1.15.11): "mats for 5 thorium belt", "raw mats for arcanite reaper".
local T = ...
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local P, L = ns.Pipes, ns.L
io.write("[mats for several, raw mats]\n")
do
	local NAMES = { [1] = "Runed Belt", [2] = "Runed Bar", [3] = "Runed Ore", [4] = "Thick Pelt", [5] = "Light Pelt", [6] = "Runed Shells", [7] = "Runed Powder",
		[8] = "Runed Stone", [9] = "Bright Essence", [10] = "Dark Essence", [11] = "Runed Belts Pattern" }
	-- { made, profession, ..., reagents, counts, how many it makes }
	local DATA = { [101] = { 1, 2, 1, 1, 1, { 2, 4, 9 }, { 8, 2, 1 } }, [102] = { 2, 7, 1, 1, 1, { 3 }, { 2 } }, [104] = { 4, 3, 1, 1, 1, { 5 }, { 6 } },
		[106] = { 6, 9, 1, 1, 1, { 2, 7 }, { 1, 3 }, 200 }, [107] = { 7, 9, 1, 1, 1, { 8 }, { 1 }, 2 }, [109] = { 9, 4, 1, 1, 1, { 10 }, { 1 } } }
	local save = { al = rawget(_G, "AtlasLoot"), name = C_Item.GetItemNameByID, count = C_Item.GetItemCount, easy = ns.db.easyMode,
		field = ns.Integrations.ItemField, ids = ns.Filters.QuestieItemIds, loot = ns.providers.loot, ts = C_TradeSkillUI.GetRecipeSchematic }
	C_Item.GetItemNameByID = function(id) return NAMES[id] end
	C_Item.GetItemCount = function() return 0 end
	C_TradeSkillUI.GetRecipeSchematic = nil
	ns.Integrations.ItemField = function(id, f) return f == "npcDrops" and id == 9 and { 5 } or nil end -- (an element drops)
	_G.AtlasLoot = { Data = { Profession = {
		GetCraftSpellForCreatedItem = function(id) return DATA[100 + id] and 100 + id or nil end,
		GetProfessionData = function(s) return DATA[s] end } } }
	local rows = {}
	for id = 1, 11 do rows[id] = { key = id, name = NAMES[id], itemID = id, kind = "loot" } end
	ns.providers.loot = { id = "loot", label = "Loot", _entries = rows }
	P.LEATHER[4] = true -- (Thick Pelt: this test's leather)
	P.ClearCrafts(); P.ClearSteps()
	local function Of(line)
		P.ClearSteps()
		local t = {}
		for _, e in ipairs(UI:SearchText(line)) do t[#t + 1] = tostring(e.need) .. " " .. e.name end
		table.sort(t)
		return table.concat(t, ", ")
	end
	local ok, err = pcall(function()
		for _, easy in ipairs({ false, true }) do
			ns.db.easyMode = easy; UI:EasyChanged()
			local want = { ["mats for runed belt"] = "1 Bright Essence, 2 Thick Pelt, 8 Runed Bar", ["mats for 5 runed belt"] = "10 Thick Pelt, 40 Runed Bar, 5 Bright Essence",
				["mats for 5x runed belt"] = "10 Thick Pelt, 40 Runed Bar, 5 Bright Essence", ["mats for runed belt x5"] = "10 Thick Pelt, 40 Runed Bar, 5 Bright Essence",
				["mats for 5 runed belts"] = "10 Thick Pelt, 40 Runed Bar, 5 Bright Essence",
				-- (200 at a time: 400 are two casts)
				["mats for 400 runed shells"] = "2 Runed Bar, 6 Runed Powder",
				-- down to ore; leather and an element that drops aren't taken apart
				["raw mats for runed belt"] = "1 Bright Essence, 16 Runed Ore, 2 Thick Pelt", ["raw mats for 5 runed belts"] = "10 Thick Pelt, 5 Bright Essence, 80 Runed Ore",
				["raw materials for runed belt"] = "1 Bright Essence, 16 Runed Ore, 2 Thick Pelt",
				-- (3 powder at two a cast: two casts)
				["runed shells raw mats"] = "2 Runed Ore, 2 Runed Stone" }
			for q, a in pairs(want) do check(Of(q) == a, "[mats] " .. q .. ": " .. a .. " (" .. Of(q) .. ")") end
		end
		ns.db.easyMode = false; UI:EasyChanged()
		check(P.Canonical("raw mats for 5 runed belt") == "5 runed belt > rawmats", "[mats] Alt+`: " .. tostring(P.Canonical("raw mats for 5 runed belt")))
		check(Of("5 runed belt > raw") == Of("raw mats for 5 runed belt"), "[mats] as a link")
		P.ClearSteps()
		check(P.Search("5 runed belt > mats")[1].pipeFrom == "5x Runed Belt", "[mats] in chat: for how many: " .. tostring(P.Search("5 runed belt > mats")[1].pipeFrom))
		-- (what else a leatherworker makes of one thing, an armor kit of five leathers, is taken apart: 1.15.19)
		P.LEATHER[4] = nil
		check(Of("raw mats for runed belt") == "1 Bright Essence, 12 Light Pelt, 16 Runed Ore", "[mats] not leather: taken apart: " .. Of("raw mats for runed belt"))
		P.LEATHER[4] = true
		-- a craft of itself and one that goes round are left as they are
		DATA[103] = { 3, 7, 1, 1, 1, { 2 }, { 1 } }
		P.ClearCrafts()
		check(Of("raw mats for runed belt") == "1 Bright Essence, 2 Thick Pelt, 8 Runed Bar", "[mats] each made of the other: not taken apart: " .. Of("raw mats for runed belt"))
	end)
	P.LEATHER[4] = nil
	check(ok, "[mats] ran: " .. tostring(err))
	C_Item.GetItemNameByID, C_Item.GetItemCount, _G.AtlasLoot, C_TradeSkillUI.GetRecipeSchematic = save.name, save.count, save.al, save.ts
	ns.Integrations.ItemField, ns.providers.loot = save.field, save.loot
	ns.db.easyMode = save.easy; UI:EasyChanged()
	P.ClearCrafts(); P.ClearSteps()
	UI:Hide(); FlushAll()
end
