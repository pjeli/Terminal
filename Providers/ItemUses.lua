-- Items by what they do (1.16.12, the player's pick from the 2026-12-29 addon survey): walk on water, turn invisible,
-- teleport, cure poison, break a stun... "items that let me walk on water" found nothing: no item's name says so, and its
-- text comes from the game one item at a time.
--   which   from the client's own data: the effects of the spell an item casts or gives while worn, not its name or text
--           (tests/gen_data.py uses, docs/DATA_SOURCES.md); what each does in full is its own tooltip
--   where   as @supply says it (Consumables.lua's CN.From): with Questie, only what can be had; and what you carry
--   does:   the filter, on your own lists too ("@item does:teleport")
-- Rows: @itemuse, one an item and thing it does; Enter as @supply's, Shift+Enter links the item.
--   "items that let me walk on water", "how can i breathe underwater", "what cures poison", "trinkets that break fear",
--   "do i have anything that teleports", "disguises"   (IU.Question)

local ns = select(2, ...)
local L = ns.L
local CN, LB = ns.Consumables, ns.Lockboxes
local Safe, Str, Num, Lower = ns.Safe, ns.Str, ns.Num, ns.Lower
local SEP = ns.DETAIL_SEP

local IU = {}
ns.ItemUses = IU

-- generated: tests/gen_data.py uses (do not edit by hand)
-- 264 items: item:level:extra (w: while worn; d: lasts, s; n: per cent; m: crafted; c: conjured; z: another season's; s: skill.rank; k: classes; a, h: a side's)
IU.DATA = {
	{ "waterwalk", "8827:24:d1800/m 259890:0:d60 276274:1:d300 " },
	{ "waterbreath", "5996:8:d1800/m 18294:35:d3600/m 19979:0: " },
	{ "swim", "6372:10:d20/n100/m 7052:30:w/n15/m 19979:0:n25 " },
	{ "slowfall", "8529:35: 10518:0:d10/m/s202.225 10684:0:d10 21171:0:d30 260810:1:d10/m 274616:0:d45 275729:0:d15 " },
	{ "run", "2459:5:d15/n50/m 2820:0:d10/n40 4984:0:d10/n60 7189:0:d20/n70/m 7391:35:d15/n40/m "
		.. "10724:0:d20/n50/m/s202.225 20048:58:w/n8/a 20049:58:w/n8/a 20050:58:w/n8/a 20051:58:w/n8/a "
		.. "20052:58:w/n8/a 20053:58:w/n8/a 20054:58:w/n8/a 20081:55:d7200/n20 20091:48:w/n8/a 20092:40:w/n8/a "
		.. "20093:28:w/n8/a 20094:48:w/n8/a 20095:38:w/n8/a 20096:28:w/n8/a 20100:48:w/n8/a 20101:38:w/n8/a "
		.. "20102:28:w/n8/a 20109:48:w/n8/a 20110:40:w/n8/a 20111:28:w/n8/a 20112:48:w/n8/a 20113:38:w/n8/a "
		.. "20114:28:w/n8/a 20121:48:w/n8/a 20122:40:w/n8/a 20123:28:w/n8/a 20127:48:w/n8/a 20128:40:w/n8/a "
		.. "20129:28:w/n8/a 20154:58:w/n8/h 20155:48:w/n8/h 20156:40:w/n8/h 20157:28:w/n8/h 20159:58:w/n8/h "
		.. "20160:48:w/n8/h 20161:38:w/n8/h 20162:28:w/n8/h 20167:58:w/n8/h 20168:38:w/n8/h 20169:28:w/n8/h "
		.. "20170:48:w/n8/h 20181:58:w/n8/h 20182:28:w/n8/h 20183:40:w/n8/h 20185:48:w/n8/h 20186:58:w/n8/h "
		.. "20187:38:w/n8/h 20188:28:w/n8/h 20189:48:w/n8/h 20199:58:w/n8/h 20200:40:w/n8/h 20201:28:w/n8/h "
		.. "20202:48:w/n8/h 20208:58:w/n8/h 20209:40:w/n8/h 20210:28:w/n8/h 20211:48:w/n8/h 23796:55:d7200/n20 "
		.. "280766:1:d15/n50 287975:1:d15/n50 288898:1:d15/n50 289330:1:d30/n50 " },
	{ "teleport", "6948:0: 17191:0: 18984:0:m/s202.260 18986:0:m/s202.260 260819:55:m 260820:55:m 260821:60:m "
		.. "260823:60:m/s202.300 " },
	{ "invisible", "3823:23:d15/m 4397:0:d10/m/s202.200 9172:37:d18/m 260806:1:d10/m 260827:55:d60/m/s202.250 " },
	{ "seestealth", "10501:0:w/m/s202.220 10592:30:d600/m 16397:58:w/k1024/a 16448:60:w/k1024/a 16496:58:w/k1024/h "
		.. "16555:60:w/k1024/h 18645:0:m/s202.265 19998:60:w/m/s202.300 22863:60:w/k1024/h 23280:60:w/k1024/a "
		.. "250327:45:d90/m 272464:55:w/k1024 272520:60:w/k1024/h 272614:55:w/k1024 272709:55:w/k1024 "
		.. "272757:60:w/k1024/a 273368:55:w/k1024 273377:55:w/k1024 273382:55:w/k1024 273391:60:w/k1024/a "
		.. "273399:60:w/k1024/a 273411:60:w/k1024/h 273419:60:w/k1024/h 275671:0:d10 " },
	{ "seeinvisible", "3828:29:d600/m 18645:0:m/s202.265 " },
	{ "track", "9154:36:d3600/m 9233:40:d3600/m " },
	{ "disguise", "5462:0:d180 6657:1:d3600/m 6698:1:w 6707:1:w 6708:1:w 6711:1:w 6724:1:w 6728:1:w 8529:35: 17142:60:w "
		.. "18258:55:d600/m 19979:0: 23716:0:d600 228189:0:d3600/z 251525:1:d3600/m 269902:1:d1200/m 276242:1:d180 " },
	{ "revive", "5232:0:c 7148:0:m/s202.165 8546:0:s129.200 16892:0:c 16893:0:c 16895:0:c 16896:0:c 18587:0:m/s202.265 "
		.. "211800:12:z/k128 " },
	{ "unlock", "4367:0:m/s202.100 4398:0:m/s202.200 15869:0:m/s164.75 15870:0:m/s164.125 15871:0:m/s164.175 "
		.. "15872:0:m/s164.250 18594:0:m/s202.275 221325:0:z 277492:25:k128 " },
	{ "stun", "2091:10:d30 3434:0:d20 4360:0:d1/m/s202.30 4370:0:d1/m/s202.105 4374:0:d2/m/s202.120 4380:0:d2/m/s202.140 "
		.. "4390:0:d3/m/s202.175 4394:0:d3/m/s202.190 4403:0:d2/m/s202.165 10514:0:d2/m/s202.205 "
		.. "10562:0:d3/m/s202.235 10577:0:d3/m/s202.205 10586:0:d5/m/s202.225 10588:0:d30/m/s202.235 10830:0:d3 "
		.. "11905:0:d2 15993:0:d3/m/s202.260 16005:0:d4/m/s202.285 213550:16:d20/z/k128 260793:1:d1/m 260795:1:d1/m "
		.. "260797:1:d2/m 260802:1:d2/m 260805:1:d3/m 260809:1:d2/m 260816:1:d3/m 260817:1:d4/m 275347:0:d6 " },
	{ "root", "835:2:d10 4941:0:d10 10720:0:m/s202.210 20084:0:d10 219345:50:d6/z 274917:2:d10 " },
	{ "fear", "4852:27:d10/m 275633:0:d10 276337:0:d6 " },
	{ "freestun", "5634:20:d30/m 18834:0:k1/h 18845:0:k64/h 18846:0:k4/h 18851:0:k16/h 18853:0:k1024/h 18854:0:k1/a "
		.. "18856:0:k4/a 18862:0:k16/a 18863:0:k1024/a 18864:0:k2/a 20008:47:d5/m 209611:0:z/k4/a 209613:0:z/k16/a "
		.. "209614:0:z/k2/a 209616:0:z/k1/a 209617:0:z/k1024/a 209619:0:z/k1/h 209621:0:z/k16/h 209624:0:z/k1024/h "
		.. "209625:0:z/k64/h 209626:0:z/k4/h 287976:1:d30 " },
	{ "freesnare", "4328:31:d5/m 5634:20:d30/m 7936:44:d5/m 18834:0:k1/h 18845:0:k64/h 18846:0:k4/h 18850:0:k128/h "
		.. "18854:0:k1/a 18856:0:k4/a 18859:0:k128/a 20008:47:d5/m 209611:0:z/k4/a 209616:0:z/k1/a 209618:0:z/k128/a "
		.. "209619:0:z/k1/h 209623:0:z/k128/h 209625:0:z/k64/h 209626:0:z/k4/h 287976:1:d30 " },
	{ "freefear", "10418:0:d30/s164.225 18849:0:k8/h 18850:0:k128/h 18851:0:k16/h 18852:0:k256/h 18853:0:k1024/h "
		.. "18857:0:k8/a 18858:0:k256/a 18859:0:k128/a 18862:0:k16/a 18863:0:k1024/a 18864:0:k2/a 209612:0:z/k8/a "
		.. "209613:0:z/k16/a 209614:0:z/k2/a 209615:0:z/k256/a 209617:0:z/k1024/a 209618:0:z/k128/a 209620:0:z/k256/h "
		.. "209621:0:z/k16/h 209622:0:z/k8/h 209623:0:z/k128/h 209624:0:z/k1024/h " },
	{ "freecharm", "18849:0:k8/h 18852:0:k256/h 18853:0:k1024/h 18857:0:k8/a 18858:0:k256/a 18863:0:k1024/a 209612:0:z/k8/a "
		.. "209615:0:z/k256/a 209617:0:z/k1024/a 209620:0:z/k256/h 209622:0:z/k8/h 209624:0:z/k1024/h 274444:0:h "
		.. "274445:0:a " },
	{ "freepolymorph", "4381:0:m/s202.140 18637:0:m/s202.275 18849:0:k8/h 18850:0:k128/h 18851:0:k16/h 18852:0:k256/h "
		.. "18857:0:k8/a 18858:0:k256/a 18859:0:k128/a 18862:0:k16/a 18864:0:k2/a 209612:0:z/k8/a 209613:0:z/k16/a "
		.. "209614:0:z/k2/a 209615:0:z/k256/a 209618:0:z/k128/a 209620:0:z/k256/h 209621:0:z/k16/h 209622:0:z/k8/h "
		.. "209623:0:z/k128/h " },
	{ "immune", "3387:45:d6/m 5816:0:d10 13506:50:d60/m " },
	{ "reflect", "18634:47:d5/m/s202.260 18638:53:d5/m/s202.290 18639:55:d5/m/s202.300 " },
	{ "curepoison", "1851:0: 2633:22: 3386:14:m 5613:0: 6452:0:m 6453:0:m 8095:1: 8432:1: 9030:32:m 12586:0: 13462:47:m "
		.. "19440:0:m/s2942.300 255715:0:m 275647:0:w " },
	{ "curedisease", "1851:0: 2633:22: 5613:0: 9030:32:m 13462:47:m 255716:0:m 255717:0:m 255718:0:m 255719:0:m 274918:0: " },
	{ "curecurse", "9030:32:m 13462:47:m 274918:0: " },
	{ "curemagic", "9030:32:m " },
	{ "curebleed", "19141:0: 255720:0:m 255721:0:m 255722:0:m " },
}
-- end of generated: uses

IU.LABEL = {
	waterwalk = L["Walk on water"], waterbreath = L["Breathe underwater"], swim = L["Swim faster"], slowfall = L["Fall slowly"],
	run = L["Run faster"], teleport = L["Teleport"], invisible = L["Turn invisible"], seestealth = L["See stealth"],
	seeinvisible = L["See invisible"], track = L["Track on the minimap"], disguise = L["Disguise"], revive = L["Bring back the dead"],
	unlock = L["Open locks"], stun = L["Stun"], root = L["Hold in place"], fear = L["Frighten"], freestun = L["Break stuns"],
	freesnare = L["Break snares"], freefear = L["Break fear"], freecharm = L["Break charm"], freepolymorph = L["Break polymorph"],
	immune = L["Immunity"], reflect = L["Reflect spells"], curepoison = L["Cure poison"], curedisease = L["Cure disease"],
	curecurse = L["Cure curses"], curemagic = L["Remove magic"], curebleed = L["Stop bleeding"],
}

-- (one that keeps it off you while it lasts, Free Action Potion: it frees you of nothing already on you, 1.16.18)
IU.WARDS = { freestun = L["Prevent stuns"], freesnare = L["Prevent snares"], freefear = L["Prevent fear"] }
IU.WARD_LASTS = 10

local items, byID -- { { id, does, level, lasts, percent, worn, crafted, conjured, season, class, skill, rank, side } }, { [id] = { [does] = true } }
function IU.Items()
	if items then return items end
	items, byID = {}, {}
	for at, block in ipairs(IU.DATA) do
		for id, level, extra in block[2]:gmatch("(%d+):(%d+):(%S*)") do
			local it = { id = tonumber(id), does = block[1], at = at, level = tonumber(level) }
			for f in extra:gmatch("[^/]+") do
				local c, rest = f:sub(1, 1), f:sub(2)
				if c == "w" then it.worn = true
				elseif c == "d" then it.lasts = tonumber(rest)
				elseif c == "n" then it.percent = tonumber(rest)
				elseif c == "m" then it.crafted = true
				elseif c == "c" then it.conjured = true
				elseif c == "z" then it.season = true
				elseif c == "k" then it.class = tonumber(rest)
				elseif c == "a" then it.side = "Alliance"
				elseif c == "h" then it.side = "Horde"
				elseif c == "s" then it.skill, it.rank = tonumber(rest:match("^%d+")), tonumber(rest:match("%d+$")) end
			end
			items[#items + 1] = it
			byID[it.id] = byID[it.id] or {}
			byID[it.id][it.does] = true
		end
	end
	return items
end
--- Does this item do that ("teleport")?
function IU.Does(id, does)
	IU.Items()
	return byID[id] ~= nil and byID[id][does] == true
end

local nameWait = ns.NameWait("itemuse")
local EASE = { conjured = 1, vendor = 2, crafted = 3, quest = 4, drops = 5, holiday = 6 }
local function Lasts(n)
	return Str(Safe(_G.SecondsToTime, n)) or (n >= 60 and L["%d min"]:format(math.floor(n / 60 + 0.5)) or n .. "s")
end
local function Link(e) return ns.ItemLink and ns.ItemLink(e.itemID) or e.link end
local function LinkInChat(e) ns.LinkInChat(Link(e)) end
local CHATBOX
local function Tooltip(e, t)
	local have = LB.HaveLine(e.itemID)
	if have then t:AddLine(have, 0.8, 0.8, 0.8) end
	if e.needs then t:AddLine(e.needs, 1, 0.3, 0.3) end
end

--- Which of two rows of one name says more (a battleground's boots, one a level range; an insignia, one a class): the one
--- you have, can use, then of the higher level (you can't: the lower).
local function Better(a, b)
	if (a.have > 0) ~= (b.have > 0) then return a.have > 0 end
	if a.usableNow ~= b.usableNow then return a.usableNow end
	if a.level ~= b.level then return (a.level > b.level) == a.usableNow end
	return a.itemID < b.itemID
end
local function First(a, b)
	if a.at ~= b.at then return a.at < b.at end
	if a.ward ~= b.ward then return b.ward end
	if (a.have > 0) ~= (b.have > 0) then return a.have > 0 end
	if a.usableNow ~= b.usableNow then return a.usableNow end
	if a.percent ~= b.percent then return a.percent > b.percent end -- (the faster first)
	if a.ease ~= b.ease then return a.ease < b.ease end
	if a.level ~= b.level then return a.level > b.level end
	return a.itemID < b.itemID
end

-- the heaviest armor each class wears (a mage no plate: the client's class for it); the rest wear cloth
local ARMOR = { WARRIOR = 4, PALADIN = 4, HUNTER = 3, SHAMAN = 3, ROGUE = 2, DRUID = 2 }
local function Wearable(id, class)
	local _, _, _, _, _, kind, sub = Safe(C_Item and C_Item.GetItemInfoInstant, id)
	return not (kind == 4 and Num(sub) and sub >= 1 and sub <= 4 and class and sub > (ARMOR[class] or 1))
end

function IU.Rows()
	CHATBOX = CHATBOX or ns.ChatBoxSpec(Link)
	local me = CN.Me()
	local side = Str(Safe(_G.UnitFactionGroup, "player"))
	local getIcon = C_Item and C_Item.GetItemIconByID
	local out, named = {}, {}
	for _, it in ipairs(IU.Items()) do
		local bags, bank = LB.Counts(it.id)
		local have = bags + bank
		local source = it.conjured and "conjured" or CN.From(it)
		if source == "conjured" and me.class ~= "WARLOCK" then source = false end -- (a soulstone is its warlock's to make)
		local mine = not (it.side and side and it.side ~= side) and not (it.class and me.classID and math.floor(it.class / 2 ^ (me.classID - 1)) % 2 == 0)
		local name = (have > 0 or mine and (source or (source == nil and not it.season)))
			and nameWait.Known(it.id)
		if name then
			local now, needs = CN.Usable(it, me)
			now = now and Wearable(it.id, me.class)
			local ward = IU.WARDS[it.does] ~= nil and (it.lasts or 0) >= IU.WARD_LASTS
			local label = ward and IU.WARDS[it.does] or IU.LABEL[it.does]
			local row = {
				key = it.id .. ":" .. it.does, kind = "itemuse", name = name, _lname = Lower(name), itemID = it.id, link = "item:" .. it.id,
				icon = getIcon and Safe(getIcon, it.id) or nil, does = it.does, at = it.at, ward = ward, level = it.level, lasts = it.lasts, percent = it.percent or 0,
				gotBy = source or nil, ease = EASE[source] or 9, usableNow = now, needs = needs, carried = bags > 0, have = have,
				text = Lower(label), tipMore = Tooltip,
				secondary = LinkInChat, secondarySecure = CHATBOX, secondaryIsOpen = ns.ChatBoxNeverOpen,
			}
			row.detail = ns.Join(SEP, label .. (it.percent and " +" .. it.percent .. "%" or ""),
				it.worn and L["while worn"] or it.lasts and Lasts(it.lasts) or nil, needs, not needs and it.level > 1 and L["Lv %d"]:format(it.level) or nil,
				have > 0 and "x" .. have .. (bags > 0 and "" or SEP .. L["bank"]) or nil, source and CN.FROM[source] or nil)
			if bags > 0 then row = ns.Bags.Pressed(row, LB.Show) else row.activate, row.staysOpen = LB.Show, true end
			local k = it.does .. ":" .. name
			local was = named[k]
			if not was then out[#out + 1] = row; named[k] = #out
			elseif Better(row, out[was]) then out[was] = row end
		end
	end
	table.sort(out, First)
	return out
end
function IU.Forget() items, byID = nil, nil; wipe(nameWait.asked) end -- (tests)

ns:RegisterProvider("itemuse", {
	label = L["Item use"], color = "ff8ad0b0",
	aliases = { "itemuse", "itemuses" },
	explicit = true, lazy = true, idleDrop = 600,
	events = { "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED", "BAG_UPDATE_DELAYED", "BANKFRAME_CLOSED" }, guard = 1,
	busy = nameWait.Busy,
	collect = IU.Rows,
})
ns:AfterWarm("questie", function() ns:Changed("itemuse") end)

do
	local F = ns.Filters
	local names = {}
	for _, block in ipairs(IU.DATA) do names[#names + 1] = block[1] end
	F._.KEYS.does = function(v)
		if not IU.LABEL[v] then return nil end
		return function(e)
			if e.kind == "itemuse" then return rawget(e, "does") == v end
			local id = Num(e.itemID)
			return id ~= nil and IU.Does(id, v)
		end
	end
	F.VALUES.does = names
	F.APPLIES.does = { ["*"] = { "itemuse", "items", "gear", "consumables", "mats", "bank", "stored", "supply", "loot" } }
	F.HELP[#F.HELP + 1] = { "does:waterwalk", L["@itemuse, and the lists of items: what using or wearing it does: waterwalk, teleport, invisible, disguise, curepoison, freestun... (\"items that let me walk on water\" in plain words)"] }
end

----------------------------------------------------------------------
-- In plain words
----------------------------------------------------------------------

-- what each is called; the longest found in the line is it
local SAYS = {
	waterwalk = "walk on water|walk across water|walk over water|walk on top of water|walking on water|water walk|water walking|waterwalk|waterwalking",
	waterbreath = "breathe water|breathes water|breathe under water|breathe underwater|breathing underwater|breathing under water|breath underwater|breath under water|underwater breathing|water breathing|waterbreathing",
	swim = "swim faster|swim speed|swimming speed|swimming faster|faster swimming|swim fast|swim quicker",
	slowfall = "slow fall|slow falling|slowfall|slow my fall|slow your fall|fall slowly|fall slower|fall damage|falling damage|fall speed|parachute|parachutes",
	run = "increase run speed|increases run speed|increase movement speed|increase my speed|run faster|run fast|move faster|running speed|run speed|movement speed|move speed|speed boost|speed me up|faster running|sprint",
	teleport = "teleport|teleports|teleporting|teleportation|teleporter|teleporters|teleport me",
	invisible = "invisible|invisibility|turn invisible|go invisible|become invisible|make me invisible|makes me invisible",
	seestealth = "see stealth|see stealthed|detect stealth|detect stealthed|detects stealth|stealth detection|see rogues|detect rogues|find rogues|spot rogues",
	seeinvisible = "see invisible|see invisibility|detect invisible|detect invisibility|detects invisibility|invisibility detection",
	track = "track|tracks|tracking",
	disguise = "disguise|disguises|disguise me|disguise myself|disguised|costume|costumes|transform me|transforms me|change my appearance|change how i look",
	revive = "revive|revives|resurrect|resurrects|resurrection|rez|bring back the dead|bring people back|bring someone back|battle rez",
	unlock = "open locks|opens locks|open locked doors|unlock doors|unlocks doors|open doors|pick locks|unlock|unlocks",
	stun = "stun|stuns|stunning|knock out|put to sleep",
	root = "root|roots|hold in place|immobilize|immobilise|net|nets",
	fear = "fear|fears|frighten|scare|scares",
	immune = "immune|immunity|invulnerable|invulnerability|make me immune",
	reflect = "reflect|reflects|reflect spells|spell reflection|spell reflect|reflect magic",
}
local FREE = { freestun = "stun|stuns", freesnare = "snare|snares|root|roots|slow|slows|slowing effects|movement impairing effects",
	freefear = "fear|fears", freecharm = "charm|charms|mind control|mind controls", freepolymorph = "polymorph|polymorphs|sheep" }
local CURE = { curepoison = "poison|poisons", curedisease = "disease|diseases", curecurse = "curse|curses", curemagic = "magic|magic effects|magic debuffs",
	curebleed = "bleed|bleeds|bleeding" }
local BREAK = "break|breaks|remove|removes|escape|escapes|get out of|gets out of|get me out of|free me from|immune to|protect from|protects from|against|counter|counters|stop|stops"
local CLEAN = "cure|cures|curing|remove|removes|removing|cleanse|cleanses|dispel|dispels|get rid of|clear|clears|stop|stops|heal"
local PHRASES = {} -- { " walk on water ", does }, the longest first
for does, all in pairs(SAYS) do for p in all:gmatch("[^|]+") do PHRASES[#PHRASES + 1] = { " " .. p .. " ", does } end end
for _, set in ipairs({ { FREE, BREAK }, { CURE, CLEAN } }) do
	for does, all in pairs(set[1]) do
		for p in all:gmatch("[^|]+") do for v in set[2]:gmatch("[^|]+") do PHRASES[#PHRASES + 1] = { " " .. v .. " " .. p .. " ", does } end end
	end
end
-- (their first words: a line with none of them is no such question, and is not held against every phrase; 1.16.21)
local FIRST = {}
for _, p in ipairs(PHRASES) do FIRST[p[1]:match("%S+")] = true end
table.sort(PHRASES, function(a, b) if #a[1] ~= #b[1] then return #a[1] > #b[1] end return a[1] < b[1] end)

local function Words(s) local t = {} for w in s:gmatch("%S+") do t[w] = true end return t end
local THING = Words("item items something anything thing things consumable consumables gear equipment stuff gadget gadgets toy toys")
-- (what kind of thing: its filter)
local SORT = { trinket = "slot:trinket", trinkets = "slot:trinket", potion = "type:potion", potions = "type:potion", boots = "slot:feet",
	cloak = "slot:back", cloaks = "slot:back", helmet = "slot:head", helmets = "slot:head", helm = "slot:head", ring = "slot:finger", rings = "slot:finger", belt = "slot:waist", belts = "slot:waist", gloves = "slot:hands", goggles = "slot:head" }
local LETS = Words("that which to let lets letting makes make gives give")
local MINE = { have = "owned", own = "owned", mine = "owned", bank = "owned", carry = "carried", carrying = "carried", bags = "carried", bag = "carried" }
local CAN = Words("use usable")
local FILL = Words([[what whats is are there the a an any some i me you can could how do does of in for with on from and or when while while be am
	find get list show all need way ways best good my your it them where effect effects
	people person someone player players dead enemy enemies mob mobs target targets spell spells quickly fast]])
-- (asked without a word for an item: "how can i walk on water". The rest a class's own spells do, "how do i stun")
local HOW = Words([[waterwalk waterbreath swim slowfall run invisible seestealth seeinvisible disguise teleport unlock curepoison curedisease curecurse
	curebleed freestun freesnare freefear freecharm freepolymorph]])
-- (a list by its own name)
local ALONE = Words("disguise disguises costume costumes parachutes")

--- The question: { does, sort = "slot:trinket", mine, can, words }, or nil.
function IU.Question(text)
	local t = ns.QuestionText(text)
	if not t then return nil end
	local any = false
	for w in t:gmatch("%S+") do if FIRST[w] then any = true break end end
	if not any then return nil end
	t = (" " .. t .. " "):gsub("%s+", " "):gsub(" an? ", " "):gsub(" the ", " ") -- ("get rid of a curse")
	for _, p in ipairs(PHRASES) do
		local a, b = t:find(p[1], 1, true)
		if a then
			local q = { does = p[2], words = {} }
			local rest = t:sub(1, a) .. t:sub(b)
			-- ("what spell cures poison": your spells', not an item's)
			if rest:find(" spells? ") and q.does ~= "reflect" and q.does ~= "immune" then return nil end
			local thing, lets, how = false, false, rest:find(" how ", 1, true) ~= nil or rest:find(" what ", 1, true) ~= nil or rest:find(" ways? to ") ~= nil
			for w in rest:gmatch("%S+") do
				if THING[w] then thing = true
				elseif SORT[w] then q.sort = SORT[w]
				elseif LETS[w] then lets = true
				elseif MINE[w] then q.mine = q.mine == "carried" and q.mine or MINE[w]
				elseif CAN[w] then q.can = true
				elseif not FILL[w] then q.words[#q.words + 1] = w end
			end
			-- ("helm that increases run speed": what gear gives while worn is Bonus.lua's)
			if p[1]:find("^ increase") and q.does == "run" and (tostring(q.sort):find("^slot:") or #q.words > 0) then return nil end
			-- ("what cures poison": the verb itself says it of a thing)
			-- ("bombs that stun": a word of the items' own names; "how do i sprint" is a rogue's)
			local asked = thing or (lets and (q.sort or #q.words > 0)) or (how and HOW[q.does] and p[1] ~= " sprint ") or (#q.words == 0 and ALONE[p[1]:match("%S+")])
			if not asked then return nil end
			-- (a word left over is of an item doing it: "items that track undead")
			local p = ns.providers.itemuse
			for i, w in ipairs(q.words) do
				local any, one = false, w:gsub("s$", "") -- ("demons": Draught of Detect Demon)
				for _, e in ipairs(p and ns:GetEntries(p) or {}) do
					if e.does == q.does and e._lname:find(one, 1, true) then any = true break end
				end
				if not any then return nil end
				q.words[i] = one
			end
			return q
		end
	end
	return nil
end
function IU.Line(q)
	local parts = { "@itemuse", "does:" .. q.does, q.sort }
	if q.mine then parts[#parts + 1] = "is:" .. q.mine end
	if q.can then parts[#parts + 1] = "is:usable" end
	for _, w in ipairs(q.words) do parts[#parts + 1] = w end
	parts[#parts + 1] = "sort:list"
	return table.concat(parts, " ") .. " "
end
function IU.Footer(q)
	return ns.Join(SEP, IU.LABEL[q.does], not CN.Sure() and L["without Questie, some may be impossible to get"] or nil)
end
function IU.None(q)
	return { ns.NoteRow(q and q.mine == "carried" and L["Nothing you carry does that"] or q and q.mine and L["Nothing you have does that"] or L["No item known to do that can be had"]) }
end
