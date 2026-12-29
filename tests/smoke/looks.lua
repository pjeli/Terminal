-- is:newlook (1.16.13, the player's pick from the 2026-12-29 addon survey): gear whose look you don't have yet, by the
-- game's own appearance collection; "looks i'm missing from deadmines", "missing transmog", "uncollected appearances in my
-- bags" (Search/Questions/Looks.lua).
local T = ...
local ns, UI, check = T.ns, T.UI, T.check
local LK, F, L = ns.Looks, ns.Filters, ns.L
io.write("[looks: the appearances you don't have yet]\n")

local was = { T = rawget(_G, "C_TransmogCollection"), instant = C_Item.GetItemInfoInstant, cached = C_Item.IsItemDataCachedByID, easy = ns.db.easyMode, loading = F.loading }
local back = T.KeepLists()

-- items: 1 a look you have; 2 one you don't; 3 another item of 1's look; 4 another class's armor; 5 a ring; 6 not loaded;
-- 7 a potion; 8 no look at all
local LOC = { "INVTYPE_CHEST", "INVTYPE_HEAD", "INVTYPE_CHEST", "INVTYPE_HEAD", "INVTYPE_FINGER", "INVTYPE_HEAD", "", "INVTYPE_HEAD" }
local VISUAL = { 10, 20, 10, 40, 50, 60, 70 }
local collected = { [1] = true }
local loaded, asks = {}, 0
C_Item.GetItemInfoInstant = function(id)
	local n = type(id) == "number" and id - 770000 or 0
	if LOC[n] then return id, "Armor", "Mail", LOC[n], 1, n == 7 and 0 or 4, 3 end
	return was.instant(id)
end
C_Item.IsItemDataCachedByID = function(id) return not (id == 770006 and not loaded[6]) end
local function Collection(bySource)
	local C = {
		GetItemInfo = function(id) asks = asks + 1 local v = VISUAL[id - 770000] if v then return v, id end end,
		PlayerCanCollectSource = function(id) local n = id - 770000 if n == 6 and not loaded[6] then return false, false end return true, n ~= 4 end,
		PlayerHasTransmogItemModifiedAppearance = function(id) return collected[id - 770000] == true end,
		GetAllAppearanceSources = function(v) local out = {} for n, w in ipairs(VISUAL) do if w == v then out[#out + 1] = 770000 + n end end return out end,
	}
	if bySource then
		C.GetAppearanceInfoBySource = function(id)
			local n, has = id - 770000, false
			for m, w in ipairs(VISUAL) do if w == VISUAL[n] and collected[m] then has = true end end
			return { appearanceIsCollected = has, isAnySourceValidForPlayer = n ~= 4 }
		end
	end
	return C
end
local function New(n) return LK.New(770000 + n) end

local ok, err = pcall(function()
	for _, bySource in ipairs({ true, false }) do
		_G.C_TransmogCollection = Collection(bySource)
		LK.Forget(); loaded = {}
		local how = bySource and " (by its look)" or " (by its sources)"
		check(LK.On() and New(1) == false and New(2) == true, "one you have, one you don't" .. how)
		check(New(3) == false, "another item of a look you have: you have it" .. how)
		check(New(4) == false, "another class's armor isn't yours to collect" .. how)
		check(New(5) == false and New(7) == false and New(8) == false, "a ring, a potion, an item without a look" .. how)
		F.loading = nil
		local early = New(6)
		check((bySource and early == true or early == nil) and F.loading == true, "not loaded: shown when its look is some of yours, else waited for" .. how .. ": " .. tostring(early))
		loaded[6] = true
		check(New(6) == true, "...and once it's in" .. how)
	end
	F.loading = nil
	-- asked once an item, till the collection changes
	_G.C_TransmogCollection = Collection(true)
	LK.Forget(); asks = 0
	New(2); New(2); New(1); New(1)
	check(asks == 2, "the game asked once an item: " .. asks)
	collected[2] = true
	check(New(2) == true, "(kept)")
	-- (not in yet: shown, and the collection not asked again on every key; an item it knew nothing of isn't kept as without a look)
	LK.Forget(); loaded = {}; F.ResetAsks(); New(6); asks = 0
	New(6); New(6)
	check(asks == 0 and New(6) == true, "not in: asked once, not on every key: " .. asks)
	loaded[6] = true
	local hers = _G.C_TransmogCollection.PlayerCanCollectSource
	_G.C_TransmogCollection.PlayerCanCollectSource = function() return true, false end
	check(New(6) == false, "in, and not yours to collect: withdrawn")
	_G.C_TransmogCollection.PlayerCanCollectSource = hers
	LK.Forget(); loaded = {}
	local look = VISUAL[6]
	VISUAL[6] = nil
	F.ResetAsks()
	check(New(6) == nil, "not in, no look said: waited for")
	VISUAL[6], loaded[6] = look, true
	check(New(6) == true, "...not kept as one without a look")
	local gen = ns.entriesGen
	LK.watch.scripts.OnEvent(LK.watch, "TRANSMOG_COLLECTION_SOURCE_ADDED", 770002)
	check(New(2) == false and ns.entriesGen > gen, "a look collected: asked again")
	collected[2] = nil
	LK.Forget()

	-- the filter on a list, and the questions
	ns:RegisterProvider("loot", { label = "Loot", aliases = { "loot" }, collect = function()
		local out = {}
		for n = 1, 8 do out[n] = { key = n, name = "Piece " .. n, itemID = 770000 + n, detail = (n < 5 and "VanCleef" or "Mograine") .. "  " .. (n < 5 and "Deadmines" or "Scarlet Monastery"),
			text = n < 5 and "deadmines" or "scarlet monastery" } end
		return out
	end })
	local function Names(line)
		UI.lastScan = nil
		local t = {}
		for i, e in ipairs(UI:SearchText(line)) do t[i] = e.name end
		return table.concat(t, ", ")
	end
	for _, easy in ipairs({ true, false }) do
		ns.db.easyMode = easy; UI:EasyChanged()
		check(Names("looks im missing from deadmines") == "Piece 2", "a place's: " .. Names("looks im missing from deadmines"))
		check(Names("what appearances havent i collected in scarlet monastery") == "Piece 6", "said otherwise: " .. Names("what appearances havent i collected in scarlet monastery"))
	end
	check(Names("@loot is:newlook") == "Piece 2, Piece 6", "is:newlook: " .. Names("@loot is:newlook"))
	local function Line(text) local q = LK.Question(text) return q and LK.Line(q) or "none" end
	for text, want in pairs({
		["missing transmog"] = "@loot is:newlook | group by dungeon ", ["which raid has the most looks im missing"] = "@loot is:newlook | group by raid ",
		["uncollected appearances in my bags"] = "@item in:bags is:newlook ", ["new looks in my bank"] = "@bank is:newlook ",
		["new look"] = "@loot is:newlook | group by dungeon ",
		["missing transmog by boss"] = "@loot is:newlook | group by boss ", ["which instance has the most looks im missing"] = "@loot is:newlook | group by instance ",
		["transmogs left to collect"] = "@loot is:newlook | group by dungeon ", ["unowned transmog"] = "@loot is:newlook | group by dungeon ",
		["i need to look at my quests"] = "none", ["look up new recipes"] = "none", ["what level do i need to skin devilsaurs"] = "none", ["do i need a knife to skin"] = "none",
		["look for new mail"] = "none", ["new skin for terminal"] = "none", ["my looks"] = "none", ["missing buffs"] = "none", ["how do i look"] = "none",
	}) do check(Line(text) == want, text .. ": " .. Line(text)) end
	check(Line("which boss in scarlet monastery has the most looks im missing"):find("is:newlook | group by boss ", 1, true) ~= nil, "a place's, by boss: " .. Line("which boss in scarlet monastery has the most looks im missing"))
	local step = ns.Questions.StepLine("which dungeon has the most looks im missing")
	check(step ~= nil, "by dungeon: counted by the steps")
	-- a client that can't say
	_G.C_TransmogCollection = nil
	LK.Forget()
	check(not LK.On() and New(2) == false and LK.None()[1].name == L["The game doesn't say which looks you have"], "no collection to ask: said")
end)

_G.C_TransmogCollection, C_Item.GetItemInfoInstant, C_Item.IsItemDataCachedByID, ns.db.easyMode, F.loading = was.T, was.instant, was.cached, was.easy, was.loading
LK.Forget()
if type(back) == "function" then back() end
UI:EasyChanged()
UI.lastScan = nil
UI:SearchText("")
-- (what the searches started in the background, finished: else the next file keeps a count that never comes down)
T.FlushAll()
UI.lastScan = nil
check((ns.background or 0) == 0, "nothing left reading in the background: " .. tostring(ns.background))
check(ok, "looks: " .. tostring(err))
