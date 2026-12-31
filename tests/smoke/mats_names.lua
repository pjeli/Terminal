-- Rows of items the game hasn't named yet (1.17.3, the player: "it will give just 1 or 2 of the material items needed
-- instead of the full list"): every mat is listed from the start, and its name comes in in place, with no F5.
local T = ...
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local I, P, L = ns.Integrations, ns.Pipes, ns.L

io.write("[items not named yet]\n")
do
	local save = { providers = ns.providers, order = ns.providerOrder, name = C_Item.GetItemNameByID, info = C_Item.GetItemInfo,
		al = rawget(_G, "AtlasLoot"), field = I.ItemField, items = I.NpcItems, easy = ns.db.easyMode,
		tsm = rawget(_G, "TSM_API"), atr = rawget(_G, "Auctionator") }
	local NAMES, QUESTIE = { [12645] = "Thorium Shield Spike", [12359] = "Thorium Bar" }, { [12644] = "Dense Grinding Stone" }
	C_Item.GetItemNameByID = function(id) return NAMES[id] end
	C_Item.GetItemInfo = function() end
	_G.AtlasLoot, _G.Auctionator = nil, nil
	_G.TSM_API = { ToItemString = function() end, GetCustomPriceValue = function(source) return source == "DBMinBuyout" and 10000 or nil end }
	I.ItemField = function(id, f) return f == "name" and QUESTIE[id] or nil end
	I.NpcItems = function() return { 12359, 12644, 7076 }, false end
	local function Rows(rows) return function() return rows end end
	ns.providers, ns.providerOrder = {}, {}
	ns:RegisterProvider("recipes", { label = "Recipe", aliases = { "recipe" }, collect = Rows({ { key = 16651, name = "Thorium Shield Spike",
		recipeID = 16651, makesItem = 12645, reagents = { { 12359, 4 }, { 12644, 4 }, { 7076, 2 } }, detail = "Blacksmithing" } }) })
	ns:RegisterProvider("npc", { label = "NPC", aliases = { "npc" }, collect = Rows({ { key = 501, npcID = 501, name = "Stone Trader", detail = "Vendor" } }) })
	for _, k in ipairs({ "items", "loot", "stored" }) do ns:RegisterProvider(k, { label = k, aliases = { k }, collect = Rows({}) }) end
	P.ClearCrafts(); P.ClearSteps(); ns:AliasesChanged()
	if ns.Auctionator.Forget then ns.Auctionator.Forget() end
	ns.db.easyMode = true; UI:EasyChanged()
	local ok, err = pcall(function()
		local function Shown()
			local t = {}
			for i, r in ipairs(UI.results) do t[i] = tostring(r.name) .. (r.need and " x" .. r.need or "") end
			return table.concat(t, ", ")
		end
		UI:Open("mats for thorium shield spike")
		check(Shown() == "Thorium Bar x4, Dense Grinding Stone x4, item 7076 x2",
			"every mat at once: by the game's name, QuestieDB's, else its number: " .. Shown())
		check(tostring(UI.status:GetText()):find(L["item data still coming in"], 1, true) ~= nil, "...the footer says more is coming in")
		-- (each 1g: 10 of them; two rows short, it said 4g)
		check(UI.costNote and ns.Plain(UI.costNote):find("10", 1, true) ~= nil, "the craft's cost counts every mat: " .. tostring(UI.costNote))
		UI.sel = 3
		NAMES[12644], NAMES[7076] = "Dense Grinding Stone", "Essence of Earth"
		FlushAll()
		check(Shown() == "Thorium Bar x4, Dense Grinding Stone x4, Essence of Earth x2", "the names come in in place: " .. Shown())
		check(not UI.held and not tostring(UI.status:GetText()):find("F5", 1, true), "...with no F5: " .. tostring(UI.status:GetText()))
		check(UI.sel == 3, "...the row selected stays selected: " .. tostring(UI.sel))
		-- a name that never comes: the row stays, the search stops asking
		NAMES[7076] = nil
		UI:Open("raw mats for thorium shield spike"); FlushAll()
		check(#UI.results == 3 and UI.results[3].name == "item 7076", "a name that never comes: the mat is still listed: " .. Shown())
		-- what a vendor sells: by QuestieDB's name; an item nobody names isn't a row
		NAMES[12644] = nil
		ns.db.easyMode = false; UI:EasyChanged()
		UI:Open("stone trader > sells"); FlushAll()
		check(Shown() == "Thorium Bar, Dense Grinding Stone", "a vendor's wares: by QuestieDB's name meanwhile: " .. Shown())
		-- the same place, another item: not the same row (Hold's F5 is for those)
		check(not UI.SameRow({ kind = "reagent", key = 1, name = "item 1", unnamed = true }, { kind = "reagent", key = 2, name = "B" })
			and not UI.SameRow({ kind = "reagent", key = 1, name = "A" }, { kind = "reagent", key = 1, name = "B" })
			and UI.SameRow({ kind = "reagent", key = 1, name = "item 1", unnamed = true }, { kind = "reagent", key = 1, name = "B" }),
			"the same row: the same item's, its name come in")
	end)
	UI:Hide(); FlushAll()
	C_Item.GetItemNameByID, C_Item.GetItemInfo, I.ItemField, I.NpcItems = save.name, save.info, save.field, save.items
	_G.AtlasLoot, _G.TSM_API, _G.Auctionator = save.al, save.tsm, save.atr
	ns.providers, ns.providerOrder = save.providers, save.order
	if ns.Auctionator.Forget then ns.Auctionator.Forget() end
	P.ClearCrafts(); P.ClearSteps(); ns:AliasesChanged()
	UI.dataRetry, UI.lastScan, UI.lastExtra = nil, nil, nil
	ns.Filters.loading = nil
	ns.db.easyMode = save.easy; UI:EasyChanged()
	if not ok then check(false, "mats_names: " .. tostring(err)) end
end
