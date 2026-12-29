-- The Lua half of tests/real_addons.py (local only: run that, not this): the installed addons loaded into the smoke tests'
-- stand-in for the game, Terminal's own set-up run on them, and what each part got printed.
debug.sethook() -- (no instruction limit: these are the real, big tables)
local T = ...
local ns, FlushAll = T.ns, T.FlushAll
local I, QD, OA = ns.Integrations, ns.QuestieData, ns.OneForAll
local REAL = REAL
local function Say(...) REAL.say("  " .. table.concat({ ... })) end

----------------------------------------------------------------------
-- What of the game these addons need and the smoke tests' stand-in hasn't
----------------------------------------------------------------------

-- C_EncodingUtil (QuestieDB's tables are base64, deflated, CBOR): the text stays base64 until it's read
do
	local value = {}
	local ABC = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, 64 do value[ABC:byte(i)] = i - 1 end
	local char, floor = string.char, math.floor
	local function FromBase64(s)
		local out, n = {}, 0
		for i = 1, #s, 4 do
			local a, b, c, d = s:byte(i, i + 3)
			local v = value[a] * 262144 + value[b] * 4096 + (value[c] or 0) * 64 + (value[d] or 0)
			n = n + 1
			out[n] = char(floor(v / 65536), floor(v / 256) % 256, v % 256):sub(1, (value[d] and 3) or (value[c] and 2) or 1)
		end
		return table.concat(out)
	end
	local function Float(s, p, size, expBits, manBits) -- (IEEE 754, big-endian)
		local v = 0
		for i = 0, size - 1 do v = v * 256 + s:byte(p + i) end
		-- (a double's 64 bits don't fit a number: its low half is read apart)
		if size == 8 then
			local hi, lo = 0, 0
			for i = 0, 3 do hi = hi * 256 + s:byte(p + i); lo = lo * 256 + s:byte(p + 4 + i) end
			local e, f = floor(hi / 2 ^ 20) % 2048, (hi % 2 ^ 20) * 2 ^ 32 + lo
			local r = e == 0 and f * 2 ^ -1074 or (1 + f / 2 ^ 52) * 2 ^ (e - 1023)
			return hi >= 2 ^ 31 and -r or r
		end
		local bias = 2 ^ (expBits - 1) - 1
		local e, f = floor(v / 2 ^ manBits) % 2 ^ expBits, v % 2 ^ manBits
		local r = e == 0 and f * 2 ^ (1 - bias - manBits) or (1 + f / 2 ^ manBits) * 2 ^ (e - bias)
		return floor(v / 2 ^ (expBits + manBits)) == 1 and -r or r
	end
	local function Cbor(s)
		local p, Item = 1, nil
		local function Num(k)
			if k < 24 then return k end
			local size, v = 2 ^ (k - 24), 0
			for i = 0, size - 1 do v = v * 256 + s:byte(p + i) end
			p = p + size
			return v
		end
		function Item()
			local h = s:byte(p)
			p = p + 1
			local major, k = floor(h / 32), h % 32
			if major == 0 then return Num(k) elseif major == 1 then return -1 - Num(k)
			elseif major == 2 or major == 3 then
				local n = Num(k)
				p = p + n
				return s:sub(p - n, p - 1)
			elseif major == 4 then
				local t = {}
				for i = 1, Num(k) do t[i] = Item() end
				return t
			elseif major == 5 then
				local t = {}
				for _ = 1, Num(k) do
					local key = Item()
					t[key] = Item()
				end
				return t
			elseif major == 7 then
				if k == 20 or k == 21 then return k == 21 elseif k == 22 or k == 23 then return nil end
				local size = 2 ^ (k - 24)
				p = p + size
				if k == 25 then return Float(s, p - 2, 2, 5, 10) elseif k == 26 then return Float(s, p - 4, 4, 8, 23)
				elseif k == 27 then return Float(s, p - 8, 8) end
			end
			error("CBOR: a kind of value this reader doesn't know: " .. h)
		end
		return Item()
	end
	_G.C_EncodingUtil = { DecodeBase64 = function(s) return s end, DecompressString = function(s) return REAL.inflate(s) end,
		DeserializeCBOR = function(s) return Cbor(FromBase64(s)) end }
end

local GameFrame = _G.CreateFrame
-- the game's own names for Lua's functions, and the small ones the libraries call while they load
local function Default(name, v) if rawget(_G, name) == nil then _G[name] = v end end
for name, f in pairs({ strmatch = string.match, strfind = string.find, strsub = string.sub, strlower = string.lower,
	strupper = string.upper, strlen = string.len, strrep = string.rep, strbyte = string.byte, strchar = string.char,
	strrev = string.reverse, gsub = string.gsub, gmatch = string.gmatch, format = string.format, tremove = table.remove,
	tconcat = table.concat, sort = table.sort, floor = math.floor, ceil = math.ceil, min = math.min, max = math.max,
	abs = math.abs, mod = math.fmod, sqrt = math.sqrt, random = math.random, date = os.date, time = os.time,
	GetServerTime = os.time, GetBuildInfo = function() return "1.16.1", "71091", "Oct 1 2026", 16001 end,
	GetLocale = function() return "enUS" end, GetRealmName = function() return "" end, UnitName = function() return "Tester" end,
	IsLoggedIn = function() return true end, GetNumCompanions = function() return 0 end, IsSpellKnown = function() return false end,
	IsPlayerSpell = function() return false end, GetFactionInfoByID = function() return nil end,
	GetQuestDifficultyColor = function() return { r = 1, g = 1, b = 1 } end, GetCurrentRegion = function() return 1 end, UnitGUID = function() return "Player-1-1" end,
	UnitLevel = function() return 30 end, hooksecurefunc = function() end, geterrorhandler = function() return error end,
	securecallfunction = function(f, ...) return f(...) end, InCombatLockdown = function() return false end,
	UnitPosition = function() return nil end, GetCVar = function() return "0" end, GetCVarBool = function() return false end,
	GetFileIDFromPath = function() return 1 end, GetNormalizedRealmName = function() return "" end,
	FONT_COLOR_CODE_CLOSE = "|r", HIGHLIGHT_FONT_COLOR_CODE = "|cffffffff", NORMAL_FONT_COLOR_CODE = "|cffffd200",
	GREEN_FONT_COLOR_CODE = "|cff20ff20", RED_FONT_COLOR_CODE = "|cffff2020", GRAY_FONT_COLOR_CODE = "|cff808080",
	tDeleteItem = function(t, v) for i = #t, 1, -1 do if t[i] == v then table.remove(t, i) end end end,
	tContains = function(t, v) for _, x in ipairs(t) do if x == v then return true end end return false end,
	strsplit = function(sep, s, n)
		local out, at = {}, 1
		while true do
			local a = (not n or #out + 1 < n) and s:find("[" .. sep:gsub("%W", "%%%0") .. "]", at) or nil
			out[#out + 1] = s:sub(at, (a or 0) - 1)
			if not a then return unpack(out) end
			at = a + 1
		end
	end,
	strjoin = function(sep, ...) return table.concat({ ... }, sep) end,
	EventUtil = { ContinueOnAddOnLoaded = function() end, ContinueOnPlayerLogin = function() end, RegisterOnceFrameEventAndCallback = function() end },
	UnitSex = function() return 2 end, GetItemIcon = function() return 1 end, RunNextFrame = function(f) f() end,
	CreateVector2D = function(x, y) return { x = x, y = y, GetXY = function(p) return p.x, p.y end } end,
	IsInGuild = function() return false end, GetGuildInfo = function() return nil end,
}) do Default(name, f) end
Default("Mixin", function(o, ...)
	for _, m in ipairs({ ... }) do for k, v in pairs(m) do o[k] = v end end
	return o
end)
Default("CreateFromMixins", function(...) return Mixin({}, ...) end)
Default("CreateColor", function(r, g, b, a)
	return { r = r, g = g, b = b, a = a, GetRGB = function() return r, g, b end, GetRGBA = function() return r, g, b, a or 1 end,
		WrapTextInColorCode = function(_, s) return s end, GenerateHexColor = function() return "ffffffff" end }
end)
do -- (the game's tables of functions: those missing answer nothing)
	local function Lenient(name)
		local t = rawget(_G, name) or {}
		_G[name] = t
		if not getmetatable(t) then setmetatable(t, { __index = function(_, k) return type(k) == "string" and function() end or nil end }) end
	end
	for _, name in ipairs({ "C_ChatInfo", "C_Seasons", "C_Map", "C_Spell", "C_Item", "C_CurrencyInfo", "C_SpellBook", "ScrollUtil" }) do Lenient(name) end
	-- (a widget or a list these make for their windows: a frame does)
	for _, name in ipairs({ "CreateScrollBoxListLinearView", "CreateFramePool", "CreateDataProvider", "CreateScrollBoxListGridView" }) do
		Default(name, function() return GameFrame("Frame") end)
	end
	local CLASSES = {}
	for _, c in ipairs({ "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }) do
		CLASSES[c] = c:sub(1, 1) .. c:sub(2):lower()
	end
	local colors = {}
	for c in pairs(CLASSES) do colors[c] = { r = 1, g = 1, b = 1, colorStr = "ffffffff" } end
	Default("RAID_CLASS_COLORS", colors)
	C_CurrencyInfo.GetCoinTextureString = function(n) return tostring(n) end
	Default("LOCALIZED_CLASS_NAMES_MALE", CLASSES)
	Default("LOCALIZED_CLASS_NAMES_FEMALE", CLASSES)
	C_Timer.NewTicker = C_Timer.NewTicker or function() return { Cancel = function() end } end
	-- the game's texts, by their names; its slots, as numbers
	setmetatable(_G, { __index = function(_, k)
		if type(k) ~= "string" then return nil end
		if k:find("^INVSLOT_") then return #k * 100 + k:byte(-1) + k:byte(9) end
		if k:find("^INVTYPE_") or k:find("^FACTION_") or k:find("^PVP") or k == "HONOR" or k == "GENERAL" or k == "YES" or k == "NO" or k == "UNKNOWN" then return k end
	end })
	Enum = Enum or {}
	Enum.ItemClass = Enum.ItemClass or {}
	for i, k in ipairs({ "Consumable", "Container", "Weapon", "Gem", "Armor", "Reagent", "Projectile", "Tradegoods", "ItemEnhancement",
		"Recipe", "CurrencyTokenObsolete", "Quiver", "Questitem", "Key", "PermanentObsolete", "Miscellaneous", "Glyph" }) do
		Enum.ItemClass[k] = Enum.ItemClass[k] or i - 1
	end
	-- (its other lists of numbers: each name a number of its own)
	setmetatable(Enum, { __index = function(e, list)
		local n = 0
		local t = setmetatable({}, { __index = function(l, k) n = n + 1; l[k] = n; return n end })
		rawset(e, list, t)
		return t
	end })
	for name, f in pairs({ GetItemSubClassInfo = function(c, s) return "class " .. c .. "." .. s end, GetItemClassInfo = function(c) return "class " .. c end,
		GetItemInventorySlotInfo = function(s) return "slot " .. s end, GetItemIconByID = function() return 1 end,
		GetItemQualityByID = function() return 3 end, GetItemQualityColor = function() return 1, 1, 1, "ffffffff" end,
		IsItemDataCachedByID = function() return true end, DoesItemExistByID = function() return true end }) do
		if rawget(C_Item, name) == nil then C_Item[name] = f end
	end
	C_Map.GetAreaInfo = rawget(C_Map, "GetAreaInfo") or function(id) return "Area " .. tostring(id) end
	C_Spell.IsSpellDataCached = function() return true end
	C_Spell.GetSpellName = function(id) return "Spell " .. tostring(id) end
	C_Spell.GetSpellInfo = function(id) return { name = "Spell " .. tostring(id), iconID = 1, spellID = id } end
	-- an item's or a spell's data: there at once
	local function Loader(from) return { [from] = function(_, id)
		return { ContinueOnLoad = function(_, f) f() end, GetSpellID = function() return id end, GetSpellSubtext = function() return "" end,
			GetSpellName = function() return "Spell " .. id end, GetItemID = function() return id end }
	end } end
	Default("Spell", Loader("CreateFromSpellID"))
	Default("Item", Loader("CreateFromItemID"))
	-- the bit library, on unsigned 32-bit numbers
	local function Bits(pick)
		return function(first, ...)
			local r = first % 2 ^ 32
			for _, b in ipairs({ ... }) do
				local a, out, at = r, 0, 1
				b = b % 2 ^ 32
				while a > 0 or b > 0 do
					if pick(a % 2, b % 2) then out = out + at end
					a, b, at = math.floor(a / 2), math.floor(b / 2), at * 2
				end
				r = out
			end
			return r
		end
	end
	Default("bit", { band = Bits(function(a, b) return a + b == 2 end), bor = Bits(function(a, b) return a + b > 0 end),
		bxor = Bits(function(a, b) return a ~= b end), bnot = function(a) return 2 ^ 32 - 1 - a % 2 ^ 32 end,
		lshift = function(a, n) return a * 2 ^ n % 2 ^ 32 end, rshift = function(a, n) return math.floor(a % 2 ^ 32 / 2 ^ n) end })
	Default("strsplittable", function(...) return { strsplit(...) } end)
end
for _, c in ipairs({ "GREEN", "RED", "GRAY", "HIGHLIGHT", "NORMAL", "WHITE", "YELLOW", "ORANGE", "BLUE", "DISABLED" }) do
	Default(c .. "_FONT_COLOR", { r = 1, g = 1, b = 1, GetRGB = function() return 1, 1, 1 end, GetRGBA = function() return 1, 1, 1, 1 end,
		WrapTextInColorCode = function(_, s) return s end, GenerateHexColor = function() return "ffffffff" end })
end

_G.WorldMapFrame = rawget(_G, "WorldMapFrame") or GameFrame("Frame")
WorldMapFrame.ScrollContainer, WorldMapFrame.pinPools = GameFrame("Frame"), {}
_G.Minimap = rawget(_G, "Minimap") or GameFrame("Frame")
for k, v in pairs({ GetFrameLevel = 1, GetZoom = 0, GetWidth = 140, GetHeight = 140, GetEffectiveScale = 1 }) do Minimap[k] = function() return v end end

local loaded = {} -- addon -> true
local frames = {} -- the frames these addons made: the game's events are sent to them alone
local function Send(event, ...)
	for _, f in ipairs(frames) do
		local h = f.sent and f.sent[event] and f.scripts and f.scripts.OnEvent
		if h then
			local ok, err = pcall(h, f, event, ...)
			if not ok then Say(tostring(event), " handler didn't run here: ", tostring(err):sub(1, 150)) end
		end
	end
end
local function AddonFrame(...)
	local f = GameFrame(...)
	-- (what the stand-in's frames answer with themselves, and these addons count with)
	for _, k in ipairs({ "GetFrameLevel", "GetEffectiveScale", "GetScale", "GetLeft", "GetTop", "GetRight", "GetBottom", "GetNumPoints" }) do
		f[k] = function() return 1 end
	end
	f.GetCenter = function() return 1, 1 end
	f.IsVisible = function() return false end
	local texture = f.CreateTexture
	f.CreateTexture = function(...)
		local t = texture(...)
		if type(t) == "table" and t ~= f then t.GetParent = function() return f end end
		return t
	end
	f.IsEventRegistered = function(self, ev) return self.sent[ev] == true end
	f.sent = {}
	f.RegisterEvent = function(self, ev) self.sent[ev] = true end
	f.UnregisterEvent = function(self, ev) self.sent[ev] = nil end
	f.UnregisterAllEvents = function(self) self.sent = {} end
	frames[#frames + 1] = f
	return f
end
local function LoadAddon(name)
	if loaded[name] then return true end
	loaded[name] = true
	local space, bad, first, n = {}, 0, nil, 0
	_G.CreateFrame = AddonFrame
	for _, path in ipairs({ unpack(REAL.files(name)) }) do
		n = n + 1
		local src = REAL.read(path)
		local chunk, err = src and loadstring(src, "@" .. path:sub(#REAL.folder + 2))
		local ok = chunk ~= nil
		if chunk then ok, err = pcall(chunk, name, space) end
		if not ok then
			bad = bad + 1
			if REAL.verbose then Say("   ", tostring(err):sub(1,220)) end
			first = first or tostring(err or ("no file " .. path))
		end
	end
	Send("ADDON_LOADED", name)
	_G.CreateFrame = GameFrame
	Say(("%s %s: %d files%s"):format(name, tostring(REAL.meta(name, "Version")), n,
		bad > 0 and (", %d didn't load here (%s)"):format(bad, first:sub(1, 160)) or ""))
	return true
end
_G.UnitFactionGroup = function() return "Alliance", "Alliance" end
_G.UnitClass = function() return "Warrior", "WARRIOR", 1 end
_G.UnitClassBase = function() return "WARRIOR", 1 end
_G.UnitRace = function() return "Human", "Human", 1 end
C_AddOns.GetAddOnMetadata = function(a, k) return REAL.meta(a, k) end
C_AddOns.IsAddOnLoaded = function(n) if type(n) == "number" then n = REAL.names[n] end return loaded[n] == true end
C_AddOns.GetNumAddOns = function() local n = 0 for _ in ipairs(REAL.names) do n = n + 1 end return n end
C_AddOns.GetAddOnInfo = function(n) if type(n) == "number" then n = REAL.names[n] end return n, n, "", true, "DEMAND_LOADED" end
C_AddOns.GetAddOnEnableState = function() return 2 end
C_AddOns.LoadAddOn = function(n) return LoadAddon(n) end
for _, a in ipairs({ unpack(REAL.addons) }) do LoadAddon(a) end
Send("PLAYER_LOGIN")
Send("PLAYER_ENTERING_WORLD", true, false)

----------------------------------------------------------------------
-- Terminal's own set-up, as at login, and the time after it
----------------------------------------------------------------------

-- a clock of its own: what waits runs in its order, the waiting itself skipped
local waiting, now, seq = {}, 5000, 0
_G.GetTime = function() return now end
_G.debugprofilestop = function() return os.clock() * 1000 end
C_Timer.After = function(d, f) seq = seq + 1; waiting[#waiting + 1] = { at = now + (d or 0), n = seq, f = f } end
local function Pass(seconds)
	local stop = now + seconds
	while #waiting > 0 do
		local k = 1
		for i = 2, #waiting do
			local a, b = waiting[i], waiting[k]
			if a.at < b.at or (a.at == b.at and a.n < b.n) then k = i end
		end
		if waiting[k].at > stop then break end
		local w = table.remove(waiting, k)
		now = math.max(now, w.at)
		local ok, err = pcall(w.f)
		if not ok then Say("a timer failed: ", tostring(err):sub(1, 200)) end
	end
	now = stop
end
C_Item.GetItemNameByID = function(id) return "Item " .. tostring(id) end
C_Item.GetItemInfo = function(id) return "Item " .. tostring(id) end
_G.InCombatLockdown = function() return false end

local broken = 0
local function Broken(...) broken = broken + 1; Say("BROKEN  ", ...) end

local ok, err = pcall(function()
	-- as after a login: what the smoke tests' own start left of these put away
	_G.Questie, _G.QuestieLoader = nil, nil
	for _, k in ipairs({ "npc", "questie", "mailbox", "forge", "anvil", "cookingfire", "moonwell", "book", "itemset", "transport",
		"crate", "leyline", "enchant", "bis", "bossability", "attune", "loot", "training" }) do
		ns.providers[k] = nil
		for i = #ns.providerOrder, 1, -1 do if ns.providerOrder[i] == k then table.remove(ns.providerOrder, i) end end
	end
	ns.db.lootCache, ns.db.objectIndex = nil, nil
	I.failed, I.absent = {}, {}
	I.npc.on, I.loot.on, OA.on, I.attune.on, I.whatstraining.on = false, false, nil, false, false
	QD.ResetForTests(); QD.ForgetLibrary(); I.ResetObjectsForTests(); I.ResetPlacesForTests()
	OA.Forget()
	ns.Print = function(_, s) Say("chat    ", ns.Plain(tostring(s))) end
	local trace = ns.Trace
	ns.Trace = function(_, s)
		if tostring(s):find("fail", 1, true) then Say("trace   ", tostring(s)) end
	end
	I.Setup()
	Pass(120)

	local function Rows(kind)
		local p = ns.providers[kind]
		if not p then return nil end
		local list = ns:GetEntries(p)
		if #list == 0 or p.busy and p.busy(p) then Pass(60); list = ns:GetEntries(p) end
		return #list
	end
	local function Count(t)
		local n = 0
		for _ in pairs(type(t) == "table" and t or {}) do n = n + 1 end
		return n
	end
	local W = ns.OneForAllWorld
	-- each part: what it is, the addons it comes from (any of them), how many it has
	local PARTS = {
		{ "@npc", "QuestieDB", function() return Rows("npc") end },
		{ "@questie", "QuestieDB", function() return Rows("questie") end },
		{ "@mailbox", "QuestieDB", function() return Rows("mailbox") end },
		{ "zones (areas on a map)", "QuestieDB", function() local z = QD.Zones() return z and Count(z.map) end },
		{ "zones (parts of a zone)", "QuestieDB", function() local z = QD.Zones() return z and Count(z.sub) end },
		{ "@loot", "AtlasLootClassic", function() return #I.loot.rows end },
		{ "@loot: drop rates kept", "AtlasLootClassic", function()
			local n = 0
			for _, g in ipairs(I.loot.groups) do for _ in tostring(g[10] or ""):gmatch("[%d%.]+") do n = n + 1 end end
			return n
		end },
		{ "@itemset", "OneForAll AtlasLootClassic", function() return Rows("itemset") end },
		{ "@enchant", "OneForAll AtlasLootClassic", function() return Rows("enchant") end },
		{ "@bis", "OneForAll AtlasLootClassic", function() return Rows("bis") end },
		{ "@book", "OneForAll QuestieDB", function() return Rows("book") end },
		{ "@attune", "Attune OneForAll", function() return Rows("attune") end },
		{ "@training", "WhatsTraining", function() return Rows("training") end },
		{ "@crate", "OneForAll", function() return Rows("crate") end },
		{ "@leyline", "OneForAll", function() return Rows("leyline") end },
		{ "Writs whose item Questie names too", "QuestieDB", function()
			local DB, n = QD.DB(), 0
			for _, w in ipairs(ns.Writs.DATA) do
				local o = DB.QueryQuestSingle(w[2], "objectives")
				for _, it in ipairs(type(o) == "table" and type(o[3]) == "table" and o[3] or {}) do if it[1] == w[3] then n = n + 1 end end
			end
			if n < #ns.Writs.DATA then Say("Writs: ", #ns.Writs.DATA - n, " differ from Questie's") end
			return n
		end },
		{ "@bossability", "OneForAll", function() return Rows("bossability") end },
		{ "@transport", "OneForAll", function() return Rows("transport") end },
		{ "Library Book rewards", "OneForAll", function() return Count(ns.LibraryBooks.Rewards()) end },
		{ "attunement keys", "OneForAll", function() return Count(OA.Attunements.Data()) end },
		{ "enchants", "OneForAll", function() return Count(ns.Enchants.OFAData()) end },
		-- (what each takes, 1.15.4: from the two together, then each addon's own, and where those differ)
		{ "enchants with mats", "OneForAll AtlasLootClassic", function()
			local have, list, differ, both = 0, ns:GetEntries(ns.providers.enchant), {}, 0
			local Pr = _G.AtlasLoot and _G.AtlasLoot.Data and _G.AtlasLoot.Data.Profession
			for _, e in ipairs(list) do
				if ns.Pipes.Reagents(e) then have = have + 1 elseif e.spell then Say("no mats ", e.name, " ", e.spell) end
				local a, o = e.spell and Pr and Pr.GetProfessionData(e.spell), e.spell and OA.Reagents.Craft(e.spell)
				if type(a) == "table" and a[6] and o then
					both = both + 1
					local by, same = {}, #a[6] == #o
					for i, id in ipairs(a[6]) do by[id] = a[7][i] end
					for _, m in ipairs(o) do same = same and by[m[1]] == m[2] end
					if not same then differ[#differ + 1] = e.name end
				end
			end
			Say("        ", ("enchants: %d of %d with mats; both addons have %d, %d differ here (AtlasLoot's Forever counts come in with its crafting pages)%s"):format(have, #list, both, #differ, #differ > 0 and (": " .. table.concat(differ, ", ")) or ""))
			return have
		end },
		{ "item sets", "OneForAll", function() return Count(ns.Armory.OFASets()) end },
		{ "reputation rewards", "OneForAll", function() return Count(ns.Armory.Factions()) end },
		{ "bosses", "OneForAll", function() return Count(ns.OneForAllBosses.Data()) end },
		{ "drop chances", "OneForAll", function() return Count(W.DropChances()) end },
		{ "weapon masters", "OneForAll", function() return Count(W.WeaponMasters()) end },
		{ "Merchant's Favor recipes", "OneForAll", function() local f = W.FavorData() return f and #f.recipes end },
		{ "reagent sources", "OneForAll", function() local r = OA.Reagents.Data() return r and r.n end },
		{ "pet families", "OneForAll", function() return Count(ns.HunterPets.Families()) end },
		{ "pet abilities", "OneForAll", function() return Count(ns.HunterPets.Abilities()) end },
		{ "rare beasts", "OneForAll", function() return Count(ns.HunterPets.Rares()) end },
		{ "its window's tabs", "OneForAll", function() return Count(OA.Tabs()) end },
	}
	Say("")
	Say("What each part has:")
	for _, p in ipairs(PARTS) do
		local from = {}
		for a in p[2]:gmatch("%S+") do if loaded[a] then from[#from + 1] = a end end
		if #from > 0 then
			local fine, n = pcall(p[3])
			local said = ("%-26s %7s   %s"):format(p[1], fine and tostring(n or 0) or "error", table.concat(from, ", "))
			if fine and (n or 0) > 0 then Say("ok      ", said) else Broken(said, fine and "" or (": " .. tostring(n))) end
		end
	end
	Say("")
	for name, list in pairs(I.failed) do
		for _, f in ipairs(list) do Broken("not as expected: ", name, ": ", f.what, " (", tostring(f.why), ")") end
	end
	for name, list in pairs(I.absent) do
		for _, lost in ipairs(list) do Broken("not in the version installed: ", name, ": ", lost) end
	end
	if I.LootMissing() ~= "" then Broken("AtlasLoot modules not read: ", I.LootMissing()) end
	-- the size of what AtlasLoot's index adds to the saved file, as it's saved
	local c = ns.db.lootCache
	if type(c) == "table" and type(c.groups) == "table" then
		local bare = {}
		for i, g in ipairs(c.groups) do bare[i] = { g[1], g[2], g[3], g[4], g[5], g[6], g[7], g[8] } end
		Say(("AtlasLoot's saved index: %d KB, %d KB of it the bosses' NPCs and drop rates"):format(
			math.floor((#ns.Saved.Pack(c.groups) + #c.enchants + #c.sets) / 1024 + 0.5),
			math.floor((#ns.Saved.Pack(c.groups) - #ns.Saved.Pack(bare)) / 1024 + 0.5)))
	end
	Say(".integrations:")
	for _, l in ipairs(ns.commands.integrations.run("")) do Say(ns.Plain(l)) end
	ns.Trace = trace
end)
if not ok then Broken("the check stopped: ", tostring(err)) end
REAL.broken = broken
