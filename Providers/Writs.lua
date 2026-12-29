local ns = select(2, ...)
local L = ns.L

-- @writ: Forever's Craftsman's Writs (1.16.8, the player's pick from the 2026-12-28 addon survey), each named by what the
-- customer wants, with the cheapest way for this character to have it now: what its mats cost when you know the recipe,
-- what one costs at the auction house, or nothing when it's in your bags. The 150 Writs, their quests and their items are
-- the client's own tables' (tests/gen_data.py writs; docs/DATA_SOURCES.md). How many a Writ asks for and the money it
-- pays are the game's own answers, asked live (the quest's data, loaded a few at a time while the list is in use): until
-- it answers, one is counted and the tooltip says so. Who takes it and the reputation are Questie's, when it's there.
--   Enter: the item in your bags, else where to get it; Shift+Enter: who takes it, on the map (Questie), else its link.
--   is:todo / is:done: the game's record of its quest; is:carried: you have the Writ; is:fillable: you have what it asks
--   for; is:learned: you know the recipe; is:craftable: the mats too; prof:alchemy; sort:buycost: the cheapest first.
--   "craftsman's writs", "writs i can craft", "cheapest writs", "alchemy writs", "my writs"   (WR.Question)

local Safe, Str, Num, Lower = ns.Safe, ns.Str, ns.Num, ns.Lower
local SEP = ns.DETAIL_SEP
local WR = {}
ns.Writs = WR

-- generated: tests/gen_data.py writs (do not edit by hand)
-- 150 Writs; { Writ, its quest, the item it asks for, the spell making that, its skill line, level }, by level
WR.DATA = {
	{ 264020, 94220, 5540, 6517, 164, 10 },
	{ 264021, 94221, 11128, 14379, 164, 10 },
	{ 264022, 94222, 5541, 6518, 164, 10 },
	{ 264023, 94223, 15869, 19666, 164, 10 },
	{ 264024, 94224, 3491, 3296, 164, 10 },
	{ 264025, 94225, 2865, 2668, 164, 10 },
	{ 264026, 94226, 3485, 3336, 164, 10 },
	{ 264027, 94227, 3848, 3491, 164, 10 },
	{ 264028, 94228, 3484, 3334, 164, 10 },
	{ 264038, 94238, 18662, 23190, 165, 10 },
	{ 264039, 94239, 5958, 7133, 165, 10 },
	{ 264040, 94240, 7349, 9146, 165, 10 },
	{ 264041, 94241, 2317, 2169, 165, 10 },
	{ 264042, 94242, 7358, 9148, 165, 10 },
	{ 264043, 94243, 7371, 9193, 165, 10 },
	{ 264044, 94244, 4252, 3769, 165, 10 },
	{ 264045, 94245, 4254, 3771, 165, 10 },
	{ 264046, 94246, 7284, 9072, 165, 10 },
	{ 264011, 94004, 3391, 3188, 171, 10 },
	{ 264012, 94212, 3383, 3171, 171, 10 },
	{ 264013, 94213, 3385, 3173, 171, 10 },
	{ 264014, 94214, 6048, 7256, 171, 10 },
	{ 264015, 94215, 5634, 6624, 171, 10 },
	{ 264016, 94216, 3390, 2333, 171, 10 },
	{ 264017, 94217, 3388, 3176, 171, 10 },
	{ 264018, 94218, 8951, 11450, 171, 10 },
	{ 264019, 94219, 5996, 7179, 171, 10 },
	{ 264047, 94247, 5766, 6690, 197, 10 },
	{ 264048, 94248, 6263, 7639, 197, 10 },
	{ 264049, 94249, 7048, 8760, 197, 10 },
	{ 264050, 94250, 4245, 3813, 197, 10 },
	{ 264051, 94251, 4317, 3851, 197, 10 },
	{ 264052, 94252, 4313, 3847, 197, 10 },
	{ 264053, 94253, 10048, 12047, 197, 10 },
	{ 264054, 94254, 6264, 7643, 197, 10 },
	{ 264055, 94255, 4321, 3856, 197, 10 },
	{ 264029, 94229, 5507, 6458, 202, 10 },
	{ 264030, 94230, 4384, 3955, 202, 10 },
	{ 264031, 94231, 4383, 3954, 202, 10 },
	{ 264032, 94232, 4381, 3952, 202, 10 },
	{ 264033, 94233, 6712, 8334, 202, 10 },
	{ 264034, 94234, 4373, 3940, 202, 10 },
	{ 264035, 94235, 7506, 9269, 202, 10 },
	{ 264036, 94236, 4380, 3950, 202, 10 },
	{ 264037, 94237, 8069, 3947, 202, 10 },
	{ 264068, 94268, 7922, 9935, 164, 20 },
	{ 264069, 94269, 9060, 11454, 164, 20 },
	{ 264070, 94270, 6041, 7224, 164, 20 },
	{ 264071, 94271, 7928, 9952, 164, 20 },
	{ 264072, 94272, 7942, 9995, 164, 20 },
	{ 264073, 94273, 3853, 3496, 164, 20 },
	{ 264074, 94274, 3837, 3503, 164, 20 },
	{ 264075, 94275, 7964, 9918, 164, 20 },
	{ 264076, 94276, 7943, 9997, 164, 20 },
	{ 264077, 94277, 11144, 14380, 164, 20 },
	{ 264078, 94278, 9366, 11643, 164, 20 },
	{ 264079, 94279, 7941, 9993, 164, 20 },
	{ 264092, 94292, 8174, 10490, 165, 20 },
	{ 264093, 94293, 5965, 7153, 165, 20 },
	{ 264094, 94294, 7378, 9201, 165, 20 },
	{ 264095, 94295, 8214, 10546, 165, 20 },
	{ 264096, 94296, 8210, 10529, 165, 20 },
	{ 264097, 94297, 8217, 14930, 165, 20 },
	{ 264098, 94298, 7391, 9208, 165, 20 },
	{ 264099, 94299, 8192, 10516, 165, 20 },
	{ 264100, 94300, 8201, 10531, 165, 20 },
	{ 264101, 94301, 8200, 10520, 165, 20 },
	{ 264102, 94302, 8189, 10511, 165, 20 },
	{ 264103, 94303, 8218, 14932, 165, 20 },
	{ 264056, 94256, 6050, 7258, 171, 20 },
	{ 264057, 94257, 3823, 3448, 171, 20 },
	{ 264058, 94258, 4623, 4942, 171, 20 },
	{ 264059, 94259, 6052, 7259, 171, 20 },
	{ 264060, 94260, 10592, 12609, 171, 20 },
	{ 264061, 94261, 5633, 6618, 171, 20 },
	{ 264062, 94262, 3827, 3452, 171, 20 },
	{ 264063, 94263, 6049, 7257, 171, 20 },
	{ 264064, 94264, 3824, 3449, 171, 20 },
	{ 264065, 94265, 9061, 11456, 171, 20 },
	{ 264066, 94266, 8949, 11449, 171, 20 },
	{ 264067, 94267, 9144, 11458, 171, 20 },
	{ 264104, 94304, 10050, 12065, 197, 20 },
	{ 264105, 94305, 10023, 12071, 197, 20 },
	{ 264106, 94306, 7063, 8802, 197, 20 },
	{ 264107, 94307, 10004, 12055, 197, 20 },
	{ 264108, 94308, 22246, 27658, 197, 20 },
	{ 264109, 94309, 4329, 3864, 197, 20 },
	{ 264110, 94310, 9998, 12048, 197, 20 },
	{ 264111, 94311, 10009, 12060, 197, 20 },
	{ 264112, 94312, 10052, 12064, 197, 20 },
	{ 264113, 94313, 10008, 12059, 197, 20 },
	{ 264114, 94314, 10042, 12069, 197, 20 },
	{ 264115, 94315, 7061, 8797, 197, 20 },
	{ 264080, 94280, 4396, 3969, 202, 20 },
	{ 264081, 94281, 4392, 3965, 202, 20 },
	{ 264082, 94282, 4393, 3966, 202, 20 },
	{ 264083, 94283, 4395, 3968, 202, 20 },
	{ 264084, 94284, 10501, 12607, 202, 20 },
	{ 264085, 94285, 10560, 12591, 202, 20 },
	{ 264086, 94286, 4852, 8243, 202, 20 },
	{ 264087, 94287, 10500, 12594, 202, 20 },
	{ 264088, 94288, 10514, 12603, 202, 20 },
	{ 264089, 94289, 10498, 12590, 202, 20 },
	{ 264090, 94290, 11590, 15255, 202, 20 },
	{ 264091, 94291, 16005, 19799, 202, 20 },
	{ 264125, 94325, 12417, 16659, 164, 35 },
	{ 264126, 94326, 12416, 16645, 164, 35 },
	{ 264127, 94327, 7929, 9957, 164, 35 },
	{ 264128, 94328, 7969, 9964, 164, 35 },
	{ 264129, 94329, 12422, 16663, 164, 35 },
	{ 264130, 94330, 20549, 24912, 164, 35 },
	{ 264131, 94331, 12775, 16971, 164, 35 },
	{ 264132, 94332, 15872, 19669, 164, 35 },
	{ 264133, 94333, 7947, 10013, 164, 35 },
	{ 264143, 94343, 15087, 19083, 165, 35 },
	{ 264145, 94345, 15053, 19076, 165, 35 },
	{ 264146, 94346, 15094, 19082, 165, 35 },
	{ 264147, 94347, 15084, 19052, 165, 35 },
	{ 264148, 94348, 15075, 19081, 165, 35 },
	{ 264149, 94349, 15080, 19088, 165, 35 },
	{ 264150, 94350, 15092, 19065, 165, 35 },
	{ 264151, 94351, 15071, 19066, 165, 35 },
	{ 264116, 94316, 9224, 11477, 171, 35 },
	{ 264117, 94317, 12190, 15833, 171, 35 },
	{ 264118, 94318, 13457, 17574, 171, 35 },
	{ 264119, 94319, 9233, 11478, 171, 35 },
	{ 264120, 94320, 9088, 11466, 171, 35 },
	{ 264121, 94321, 13513, 17638, 171, 35 },
	{ 264122, 94322, 3387, 3175, 171, 35 },
	{ 264123, 94323, 18253, 22732, 171, 35 },
	{ 264124, 94324, 246948, 1244421, 171, 35 },
	{ 264144, 94344, 18258, 22813, 197, 35 },
	{ 264152, 94352, 14130, 18450, 197, 35 },
	{ 264153, 94353, 14046, 18405, 197, 35 },
	{ 264154, 94354, 13864, 18423, 197, 35 },
	{ 264155, 94355, 10036, 12093, 197, 35 },
	{ 264156, 94356, 14108, 18437, 197, 35 },
	{ 264157, 94357, 22251, 27724, 197, 35 },
	{ 264158, 94358, 10025, 12086, 197, 35 },
	{ 264159, 94359, 14141, 18416, 197, 35 },
	{ 264160, 94360, 21340, 26085, 197, 35 },
	{ 264134, 94334, 16023, 19814, 202, 35 },
	{ 264135, 94335, 10504, 12622, 202, 35 },
	{ 264136, 94336, 15996, 19793, 202, 35 },
	{ 264137, 94337, 18645, 23096, 202, 35 },
	{ 264138, 94338, 18587, 23078, 202, 35 },
	{ 264139, 94339, 18232, 22704, 202, 35 },
	{ 264140, 94340, 18631, 23071, 202, 35 },
	{ 264141, 94341, 10548, 12620, 202, 35 },
	{ 264142, 94342, 21277, 26011, 202, 35 },
}
-- end of generated: writs

WR.TIERS = { [10] = L["Journeyman"], [20] = L["Expert"], [35] = L["Artisan"] } -- (by the level to use one: the sealed Writs' names)
WR.GAP = 0.2 -- (s between two quests asked of the game)

----------------------------------------------------------------------
-- What the game says of a Writ's quest: how many it asks for
----------------------------------------------------------------------

--- How many a quest asks for, or nil while the game hasn't loaded it.
function WR.Need(quest)
	local f = C_QuestLog and C_QuestLog.GetQuestObjectives
	local objs = f and Safe(f, quest)
	local n = type(objs) == "table" and type(objs[1]) == "table" and Num(objs[1].numRequired)
	return n and n > 0 and n or nil
end

-- (asked once each a session, one every WR.GAP s; the list is made again at the end when one asks for more than one)
local asked, asking = {}, false
function WR.AskAll()
	local ask = C_QuestLog and C_QuestLog.RequestLoadQuestByID
	if asking or not ask then return end
	local queue = {}
	for _, w in ipairs(WR.DATA) do
		if not asked[w[2]] and not WR.Need(w[2]) then queue[#queue + 1] = w[2] end
	end
	if #queue == 0 then return end
	asking = true
	local i = 0
	local function Step()
		i = i + 1
		if queue[i] then
			asked[queue[i]] = true
			Safe(ask, queue[i])
			return C_Timer.After(WR.GAP, Step)
		end
		asking = false
		local got, more = 0, false
		for _, id in ipairs(queue) do
			local n = WR.Need(id)
			if n then got, more = got + 1, more or n > 1 end
		end
		ns:Trace(("writs: the game gave %d of %d quests asked"):format(got, #queue))
		if more then ns:Changed("writ") end
	end
	C_Timer.After(WR.GAP, Step)
end
function WR.ForgetAsked() asked, asking = {}, false end -- (tests)

----------------------------------------------------------------------
-- The cheapest way to have it
----------------------------------------------------------------------

local function Count(id, bank)
	local f = (C_Item and C_Item.GetItemCount) or _G.GetItemCount
	return f and Num(Safe(f, id, bank)) or 0
end

--- Your recipes by the spell that makes them.
local function Known()
	local by = {}
	local p = ns.providers.recipes
	for _, r in ipairs(p and ns:GetEntries(p) or {}) do if r.recipeID then by[r.recipeID] = r end end
	return by
end

--- How to have what it asks for now: { need (nil: not known yet, one counted), have, miss, craft (what the mats come to,
--- when you know the recipe), buy, vendor (true: `buy` is a vendor's price), cost (the least of them; 0: you have it) }.
function WR.Fill(w, recipe)
	local AN, CP, P = ns.Auctionator, ns.CraftProfit, ns.Pipes
	local f = { need = WR.Need(w[2]), have = Count(w[3], true) }
	f.miss = math.max(0, (f.need or 1) - f.have)
	if f.miss == 0 then f.cost = 0 return f end
	if not (AN and AN.On()) then return f end
	local each, vendor = AN.CostOf(w[3])
	if each then f.buy, f.vendor = each * f.miss, vendor end
	local mats = recipe and CP and CP.Cost(recipe)
	if mats then f.craft = mats * math.ceil(f.miss / P.MadeCount(w[4])) end
	f.cost = f.craft and f.buy and math.min(f.craft, f.buy) or f.craft or f.buy
	return f
end

--- What one costs you, for sort:buycost and buycost:<1g (BestConsumables.lua).
function WR.Cost(e) return rawget(e, "fillCost") end

----------------------------------------------------------------------
-- The rows
----------------------------------------------------------------------

local nameWait = ns.NameWait("writ")
WR.names = nameWait -- (tests)
local LinkOf = function(e) return (ns.ItemLink and ns.ItemLink(e.itemID)) or e.name end

--- Who takes it, as an NPC's row (Questie), or nil: a few are left at an object.
function WR.Taker(quest)
	local QD, I = ns.QuestieData, ns.Integrations
	local DB = QD and QD.DB and QD.DB()
	local by = DB and DB.QueryQuestSingle and Safe(DB.QueryQuestSingle, quest, "finishedBy")
	local id = type(by) == "table" and type(by[1]) == "table" and by[1][1]
	return id and I and I.NpcRow and I.NpcRow(id) or nil
end

-- Shift+Enter: who takes it on the map (the game opens it, as for any NPC's row), else what it asks for in the chat box
local function OnMap(e)
	local r = WR.Taker(e.questID)
	return r and r.mapTarget and r or nil
end
local TAKER = { macro = function(e)
	local r = OnMap(e)
	if not r then return ns.ChatBoxMacro(LinkOf(e)) end
	local s = ns.Maps.SecureFor(r)
	return s.macro and s.macro(r) or nil
end }
local function TakerShown(e) local r = OnMap(e) return r ~= nil and ns.Maps.IsOpenFor(r) end
local function TakerAfter(e) local r = OnMap(e) if r and r.after then r.after(r) end end
local function ToTaker(e) -- (no press possible, in a fight)
	local r = WR.Taker(e.questID)
	if r and r.activate then return r.activate(r) end
	ns.LinkInChat(LinkOf(e))
end

local function Tooltip(e, t)
	local w = e.writ
	local f = WR.Fill(w, e.recipe)
	local AN, CP, QT, QR = ns.Auctionator, ns.CraftProfit, ns.QuestTip, ns.QuestRewards
	t:AddLine(" ")
	t:AddLine(ns.Detail(L["Craftsman's Writ"], WR.TIERS[w[6]], L["Requires level %d"]:format(w[6])), 1, 0.82, 0)
	t:AddLine(L["Asks for %s"]:format(L["%d x %s"]:format(f.need or 1, e.name)), 1, 1, 1, true)
	if not f.need then t:AddLine(L["(the game hasn't said how many yet: one counted)"], 0.62, 0.62, 0.62, true) end
	local have = ns.Lockboxes.HaveLine(w[3])
	if have then t:AddLine(have, 0.4, 1, 0.4) end
	if f.buy then t:AddLine((f.vendor and L["vendor sells at %s"] or L["AH %s"]):format(ns.Money(f.buy)), 0.8, 0.8, 0.8) end
	if f.craft then
		t:AddLine(ns.Join(SEP, L["you can craft it yourself"], CP.CostNote(e.recipe)), 0.8, 0.8, 0.8, true)
	end
	local own = AN and AN.On() and AN.Price(w[1])
	if own then t:AddLine(L["The Writ itself: %s"]:format(ns.Money(own)), 0.8, 0.8, 0.8) end
	local money = QT and QT.Money(w[2])
	if money then t:AddLine(L["Rewards"] .. ": " .. ns.Money(money), 1, 1, 1) end
	for _, r in ipairs(QR and QR.RepRewards and QR.RepRewards(w[2]) or {}) do
		t:AddLine(("+%d %s"):format(r[2], QR.FactionName(r[1]) or L["reputation"]), 0.5, 0.5, 1)
	end
	local taker = WR.Taker(w[2])
	if taker then
		local map = taker.npcID and ns.Integrations._.NpcLocation(taker.npcID)
		local info = map and C_Map and C_Map.GetMapInfo and Safe(C_Map.GetMapInfo, map)
		t:AddLine(L["Turn in: %s"]:format(ns.Join(", ", tostring(taker.name), type(info) == "table" and Str(info.name) or nil)), 1, 1, 1, true)
	end
end

--- What a row says: where you stand with it, then its tier and profession.
local function Detail(e, f)
	local how
	if e.isDone then how = L["done"]
	elseif f.miss == 0 then how = Count(e.itemID) >= (f.need or 1) and L["in your bags"] or L["bank"]
	elseif f.craft and f.craft == f.cost then how = L["mats %s"]:format(ns.Money(f.craft))
	elseif f.buy then how = (f.vendor and L["vendor sells at %s"] or L["AH %s"]):format(ns.Money(f.buy))
	elseif e.known then how = L["you can craft it yourself"] end
	-- (how many: "asks for 5"; "2/5" with some of them yours. "x5" says what you have, on every other row)
	local need, some = f.need or 1, (f.need or 1) - f.miss
	return ns.Join(SEP, need > 1 and (some > 0 and some < need and some .. "/" .. need or L["asks for %d"]:format(need)) or nil, how, e.carried and not e.isDone and L["you have the Writ"] or nil,
		ns.Join(", ", WR.TIERS[e.writ[6]], e.profName))
end

--- @writ's rows: one a Writ, those you have first, then by the level they need; what's done last.
function WR.Rows()
	local out, known, profs = {}, Known(), {}
	local getIcon = C_Item and C_Item.GetItemIconByID
	local flagged = C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted
	local TS = C_TradeSkillUI
	for i, w in ipairs(WR.DATA) do
		local item, line = w[3], w[5]
		local name = nameWait.Known(item)
		if name then
			if profs[line] == nil then profs[line] = Str(Safe(TS and TS.GetTradeSkillDisplayName, line)) or false end
			local recipe = known[w[4]]
			local f = WR.Fill(w, recipe)
			local done
			if flagged then done = Safe(flagged, w[2]) == true end
			local e = {
				key = w[1], kind = "writ", name = name, _lname = Lower(name), itemID = item, link = "item:" .. item,
				icon = (getIcon and Safe(getIcon, item)) or "Interface\\Icons\\INV_Scroll_03", writ = w, questID = w[2],
				profName = profs[line] or nil, isDone = done, carried = Count(w[1]) > 0, known = recipe ~= nil, recipe = recipe,
				reagents = recipe and recipe.reagents or nil, fillable = f.miss == 0, fillCost = f.cost,
				tipMore = Tooltip, secondary = ToTaker, secondarySecure = TAKER, secondaryIsOpen = TakerShown, secondaryAfter = TakerAfter,
			}
			-- (what it asks for in your bags: they're closed, the game's press opens them; else where to get it: Lockboxes.lua)
			if Count(item) > 0 then ns.Bags.Pressed(e, ns.Lockboxes.Show) else e.activate, e.staysOpen = ns.Lockboxes.Show, true end
			e.order = (done and 2000 or e.carried and 0 or 1000) + i
			e.detail = Detail(e, f)
			e.text = Lower(table.concat({ "craftsmans craftsman's writ writs", L["Craftsman's Writ"], WR.TIERS[w[6]] or "", profs[line] or "" }, " "))
			out[#out + 1] = e
		end
	end
	table.sort(out, function(a, b) return a.order < b.order end)
	WR.AskAll()
	return out
end

ns:RegisterProvider("writ", {
	label = L["Craftsman's Writ"], color = "ffd8a0c8",
	aliases = { "writ", "writs" },
	namesOnly = true, -- (a search that doesn't name it: by the items' names only, Scan.NameMode)
	lazy = true, refreshOnOpen = 60, -- (auction prices come in with no event: made again when older than a minute)
	-- (an item made, bought or banked; a Writ handed in; a recipe learned)
	events = { "BAG_UPDATE_DELAYED", "BANKFRAME_CLOSED", "QUEST_TURNED_IN", "NEW_RECIPE_LEARNED" }, guard = 1,
	busy = nameWait.Busy,
	collect = WR.Rows,
})
if ns.QuestieData then ns.QuestieData.OnReady(function() ns:Changed("writ") end) end -- (its names, for those the game never sent)

----------------------------------------------------------------------
-- "craftsman's writs", "writs i can craft", "cheapest writs", "alchemy writs", "my writs"
----------------------------------------------------------------------

local WRIT = { writ = true, writs = true }
local CUE = { craft = "craft", make = "craft", crafted = "craft", cheap = "cheap", cheapest = "cheap", easiest = "cheap", easy = "cheap",
	cost = "cheap", costs = "cheap", price = "cheap", least = "cheap", fill = "fill", finish = "fill", complete = "fill", turn = "fill",
	mats = "mats", materials = "mats", my = "mine", carry = "mine", carrying = "mine", bags = "mine", have = "mine", got = "mine",
	done = "done", finished = "done", completed = "done", all = "all", every = "all" }
local PROF = { alchemy = 171, alchemist = 171, blacksmithing = 164, blacksmith = 164, engineering = 202, engineer = 202,
	leatherworking = 165, leatherworker = 165, tailoring = 197, tailor = 197 }
local ASK = {}
for w in ([[craftsman craftsmans i im do the a an to where are is what which show list me of for in on at can could any still that how
	many much need needs needed left todo not yet havent n t now with by does ask asks want wants forever first left get and
	hand item items quest quests]]):gmatch("%S+") do ASK[w] = true end

--- The question: { craft, cheap, fill, mats, mine, done, all, prof (a skill line), words }, or nil: no Writ said.
function WR.Question(text)
	if not ns.providers.writ then return nil end
	local t = ns.QuestionText(text)
	if not t then return nil end
	local about, q = false, { words = {} }
	for w in t:gmatch("%S+") do
		if WRIT[w] then about = true
		elseif PROF[w] then q.prof = PROF[w]
		elseif CUE[w] then q[CUE[w]] = true
		elseif not ASK[w] then q.words[#q.words + 1] = w end
	end
	if not about then return nil end
	-- ("writs i haven't done": not those done)
	if (" " .. t):find(" havent ", 1, true) or (" " .. t):find(" not ", 1, true) then q.done, q.mine = nil, nil end
	if q.done then q.mine = nil end -- ("writs i have done")
	-- other words: only those naming what one asks for, or a tier ("expert writs", "catseye draught writ")
	if #q.words > 0 then
		local any = false
		for _, e in ipairs(ns:GetEntries(ns.providers.writ)) do
			if ns.OneForAll and ns.OneForAll.Has(e, q.words) then any = true break end
		end
		if not any then return nil end
	end
	return q
end

--- (docs/QUESTIONS.md 4.1: the line is the answer and its Alt+`)
function WR.Line(q)
	q = q or {}
	local parts = { "@writ" }
	-- (one named: said whatever its state)
	if q.done then parts[#parts + 1] = "is:done" elseif not q.all and #(q.words or {}) == 0 then parts[#parts + 1] = "is:todo" end
	if q.mine then parts[#parts + 1] = q.mats and "is:craftable" or "is:carried"
	elseif q.mats then parts[#parts + 1] = "is:craftable"
	elseif q.craft then parts[#parts + 1] = "is:learned" end
	if q.fill then parts[#parts + 1] = "is:fillable" end
	if q.prof then
		local TS = C_TradeSkillUI
		local name = Str(Safe(TS and TS.GetTradeSkillDisplayName, q.prof))
		if name then parts[#parts + 1] = "prof:" .. Lower(name):gsub(" ", "_") end
	end
	for _, w in ipairs(q.words or {}) do parts[#parts + 1] = w end
	parts[#parts + 1] = "sort:buycost"
	return table.concat(parts, " ") .. " "
end

--- The footer: the cheapest first, and whose prices they are.
function WR.Footer()
	local AN = ns.Auctionator
	if not AN.On() then return nil end
	return L["cheapest first"] .. SEP .. L["prices: %s"]:format(AN.Said())
end
function WR.None() return { ns.NoteRow(L["No Craftsman's Writ like that: \"craftsman's writs\" lists all still to do"]) } end
