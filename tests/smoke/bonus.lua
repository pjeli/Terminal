-- (1.8.1, the player: "find bonuses for biomes as well as against creature types; filter-able and group-able") an item's
-- bonus by area type or creature, read from its tooltip: bonus:haunted, bonus:undead, is:bonus, | group by bonus.
local T = ...
local ns, check, FlushAll = T.ns, T.check, T.FlushAll
local F, BN, A, E = ns.Filters, ns.Bonus, ns.Aggregate, ns.Easy

io.write("[bonus: area types and creatures from the tooltip]\n")

local function Read(line)
	local areas, foes = {}, {}
	BN.ReadLine(line, areas, foes)
	local out = {}
	for _, a in ipairs(BN.AREAS) do if areas[a.key] then out[#out + 1] = a.key end end
	local fk = {}
	for k in pairs(foes) do fk[#fk + 1] = k end
	table.sort(fk)
	for _, k in ipairs(fk) do out[#out + 1] = "vs " .. k end
	return table.concat(out, ",")
end

do -- the wordings
	local CASES = {
		{ "Equip: +14 Attack Power. This effect is tripled in Forest and Grassland areas.", "forest" },
		{ "Use: Restores 63 Mana every 1 sec for 10 sec. This effect is doubled in Wasteland and Haunted areas.", "wasteland,haunted" },
		{ "Healing is doubled in Strongholds and Cities.", "stronghold" },
		{ "This effect is doubled in swamps while swimming.", "swamp" },
		{ "Increases damage and healing done by magical spells and effects by up to 15. This effect is doubled in Marsh and Swamp areas.", "swamp" },
		{ "Equip: Increases Spirit by 16 in Cavernous or Underground areas.", "cavern" },
		{ "Damage is doubled in Forest areas and Swamp areas.", "forest,swamp" },
		{ "|cff00ff00Equip: Restores 9 Mana per 5 sec in Haunted areas.|r", "haunted" },
		{ "Can only be used in Stormwind City.", "" },
		{ "In Haunted areas, your spells cost 5% less mana.", "haunted" },
		{ "Forged in the city of Ironforge.", "" },
		{ "\"Found deep in the swamps.\"", "" },
		{ "Equip: +45 Attack Power when fighting Undead.", "vs undead" },
		{ "Equip: Increases damage done to Demons by magical spells and effects by up to 30.", "vs demon" },
		{ "(3) Set: Increases your damage against undead by 2%.", "vs undead" },
		{ "Equip: +18 Attack Power against Beasts.", "vs beast" },
		{ "Use: An extended effect against the Naga.", "vs naga" },
		{ "Equip: Increases your damage against Trolls by 3%.", "vs troll" },
		{ "Equip: +20 Attack Power against Harpies in Desert areas.", "desert,vs harpy" },
		{ "Equip: Increases your armor against ranged attacks.", "" },
		{ "Reduces the damage done to you by 5.", "" },
		{ "Increases your resistance against Fire by 10.", "" },
	}
	for _, c in ipairs(CASES) do
		local got = Read(c[1])
		check(got == c[2], "bonus read of \"" .. c[1] .. "\": " .. got .. " (wanted " .. c[2] .. ")")
	end
end

-- items: their tooltips, class and whether the client has them
local save = { tti = _G.C_TooltipInfo, inst = C_Item.GetItemInfoInstant, cached = C_Item.IsItemDataCachedByID,
	req = C_Item.RequestLoadItemDataByID, loading = F.loading }
local TIPS = {
	[501] = { "Rune of the Dead", "Equip: Restores 9 Mana per 5 sec in Haunted areas." },
	[502] = { "Seal of Dawn", "Equip: +45 Attack Power when fighting Undead." },
	[503] = { "Graveyard Charm", "Use: Doubled in Wasteland and Haunted areas.", "(3) Set: Increases your damage against undead by 2%." },
	[504] = { "Troll Bane", "Equip: Increases your damage against Trolls by 3%." },
	[505] = { "Plain Ring", "Equip: +5 Stamina." },
	[506] = { "Linen Cloth", "This effect is doubled in Haunted areas." }, -- (trade goods: never read)
	[507] = { "Coming Soon", "Equip: in Haunted areas." },
}
local CLASS = { [501] = 4, [502] = 4, [503] = 4, [504] = 2, [505] = 4, [506] = 7, [507] = 4 }
local reads, uncached, asked = 0, {}, 0
_G.C_TooltipInfo = { GetItemByID = function(id)
	reads = reads + 1
	local t = TIPS[id]
	if not t then return nil end
	local lines = {}
	for i, s in ipairs(t) do lines[i] = { leftText = s } end
	return { lines = lines }
end }
C_Item.GetItemInfoInstant = function(id) return id, "Armor", "Misc", "INVTYPE_TRINKET", 0, CLASS[id] or 4, 0 end
C_Item.IsItemDataCachedByID = function(id) return not uncached[id] end
C_Item.RequestLoadItemDataByID = function() asked = asked + 1 end
BN.ForgetForTests()
F.ResetAsks()

local function Row(id) return { kind = "items", name = TIPS[id][1], itemID = id } end
local rows = {}
for _, id in ipairs({ 501, 502, 503, 504, 505, 506 }) do rows[#rows + 1] = Row(id) end
local function Names(word)
	local f = F.Parse(word)
	if not f then return "(no filter)" end
	local out = {}
	for _, e in ipairs(rows) do if F.Pass(e, { f }) then out[#out + 1] = e.itemID end end
	return table.concat(out, ",")
end

do -- the filter
	check(Names("bonus:haunted") == "501,503", "bonus:haunted: " .. Names("bonus:haunted"))
	check(Names("bonus:undead") == "502,503", "bonus:undead (a set bonus too): " .. Names("bonus:undead"))
	check(Names("bonus:troll") == "504", "bonus:troll finds \"against Trolls\": " .. Names("bonus:troll"))
	check(Names("bonus:trolls") == "504", "bonus:trolls (plural typed): " .. Names("bonus:trolls"))
	check(Names("bonus:und") == "502,503", "bonus:und (a start): " .. Names("bonus:und"))
	check(Names("bonus:area") == "501,503", "bonus:area: any area type: " .. Names("bonus:area"))
	check(Names("bonus:creature") == "502,503,504", "bonus:creature: any creature: " .. Names("bonus:creature"))
	check(Names("bonus:waste") == "503", "bonus:waste (an area type's start): " .. Names("bonus:waste"))
	check(Names("is:bonus") == "501,502,503,504", "is:bonus: either: " .. Names("is:bonus"))
	check(Names("-is:bonus") == "505,506", "-is:bonus: " .. Names("-is:bonus"))
	check(Names("bonus:haunted|troll") == "501,503,504", "bonus:haunted|troll: " .. Names("bonus:haunted|troll"))
	local before = reads
	Names("bonus:haunted")
	check(reads == before, "each tooltip read once: " .. (reads - before) .. " more")
	-- (trade goods and the like: their tooltip never read)
	BN.ForgetForTests(); reads = 0
	BN.Of(506)
	check(reads == 0 and BN.Of(506) == false, "a trade good's tooltip isn't read: " .. reads)
	-- (1.8.5, the player: "why can I not look at @loot that has bonuses against trolls / biome?") an item the client
	-- hasn't got yet: queued and asked of the server in the background, read once it's in
	uncached[507] = true; F.loading, F.bonusLoading = false, nil
	check(BN.Of(507) == nil and F.bonusLoading == true and not F.loading and BN.Left() == 1,
		"an item still coming: queued (searched again as they come in, not every 1.1 s): " .. BN.Left())
	FlushAll()
	check(asked == 1 and BN.Left() == 1, "...asked of the server in the background: " .. asked)
	uncached[507] = nil
	T.Fire("ITEM_DATA_LOAD_RESULT", 507, true)
	check(BN.Of(507) and BN.Of(507)[1].key == "haunted" and BN.Left() == 0, "once it's in: read, none left: " .. BN.Left())
	FlushAll()
	BN.ForgetForTests()
end

do -- (1.12.7, the player: "searching for 'reduces chance to be dodged and parried' style gear, and also for gear that gives
	-- weapon skill bonuses") gear effects from the same tooltips: stat:expertise, stat:weaponskill, stat:daggerskill
	local function Gear(line)
		local fx = {}
		BN.ReadGear(line, fx)
		local out = {}
		if fx.x then out[#out + 1] = "x" .. fx.x end
		local ks = {}
		for k, n in pairs(fx.s or {}) do ks[#ks + 1] = k .. n end
		table.sort(ks)
		for _, k in ipairs(ks) do out[#out + 1] = k end
		return table.concat(out, ",")
	end
	local CASES = {
		{ "Equip: Reduces the chance for your attacks to be dodged or parried by 2%.", "x2" },
		{ "(4) Set: Reduces the chance for your melee attacks to be Dodged or Parried by 1.2%.", "x1.2" },
		{ "Equip: Increased Daggers +7.", "dagger7" },
		{ "Equip: Increased Two-handed Swords +4.", "2hsword4" },
		{ "Equip: Increased Fist Weapons +5.", "fist5" },
		{ "Equip: +5 Dagger skill.", "dagger5" },
		{ "Equip: Increased Defense +7.", "" },
		{ "Permanently enchants a melee weapon. When you are parried or dodged, heals you for 5% of your maximum health.", "" },
		{ "Equip: Increases your chance to dodge an attack by 1%.", "" },
		{ "\"Increased Daggers +7, they say.\"", "" },
	}
	for _, c in ipairs(CASES) do
		local got = Gear(c[1])
		check(got == c[2], "gear read of \"" .. c[1] .. "\": " .. got .. " (wanted " .. c[2] .. ")")
	end
	BN.ForgetForTests()
	TIPS[510] = { "Edgemaster's Handguards", "Equip: Increased Axes +7.", "Equip: Increased Daggers +7.", "Equip: Increased Swords +7." }
	TIPS[511] = { "Glory Helm", "(4) Set: Reduces the chance for your melee attacks to be Dodged or Parried by 1.2%." }
	TIPS[512] = { "Hand of Edward", "Equip: Increased Two-handed Swords +4." }
	TIPS[513] = { "Deep Gloves", "Equip: Reduces the chance for your attacks to be dodged or parried by 2%. This effect is doubled in Haunted areas." }
	local mine = {}
	for _, id in ipairs({ 505, 510, 511, 512, 513 }) do mine[#mine + 1] = Row(id) end
	local function Ids(word)
		local f = F.Parse(word)
		if not f then return "(no filter)" end
		local out = {}
		for _, e in ipairs(mine) do if F.Pass(e, { f }) then out[#out + 1] = e.itemID end end
		return table.concat(out, ",")
	end
	check(Ids("stat:expertise") == "511,513", "stat:expertise: " .. Ids("stat:expertise"))
	check(Ids("stat:expertise>=2") == "513", "stat:expertise>=2 (percent): " .. Ids("stat:expertise>=2"))
	check(Ids("stat:weaponskill") == "510,512", "stat:weaponskill: any: " .. Ids("stat:weaponskill"))
	check(Ids("stat:skill") == "510,512", "stat:skill: any: " .. Ids("stat:skill"))
	check(Ids("stat:daggerskill") == "510", "stat:daggerskill: " .. Ids("stat:daggerskill"))
	check(Ids("stat:swordskill") == "510,512", "stat:swordskill: one- and two-handed: " .. Ids("stat:swordskill"))
	check(Ids("stat:twohandswordskill") == "512", "stat:twohandswordskill: two-handed only: " .. Ids("stat:twohandswordskill"))
	check(Ids("stat:swordsskill>=5") == "510", "stat:swordsskill>=5 (plural, a number): " .. Ids("stat:swordsskill>=5"))
	check(Ids("stat:stamina") ~= "(no filter)", "stat:stamina still a stat")
	check(Ids("bonus:haunted") == "513", "the bonus on the same line still read: " .. Ids("bonus:haunted"))
	check(F.Parse("stat:bananaskill") ~= nil and Ids("stat:bananaskill") == "", "not a weapon: nothing found")
	-- kept for the next session with the bonuses
	local dbWas = ns.db.bonusIndex
	BN.SaveKept()
	local items = ns.db.bonusIndex and ns.db.bonusIndex.items or ""
	check(items:find("510=k:axe:7,k:dagger:7,k:sword:7", 1, true) and items:find("513=haunted,x:2", 1, true),
		"kept: " .. items)
	BN.ForgetForTests()
	reads = 0
	check(Ids("stat:daggerskill") == "510" and Ids("stat:expertise>=2") == "513" and reads == 0,
		"the next session: from what was kept, no tooltip read: " .. reads)
	-- what an older Terminal kept (no gear effects in it): read again
	ns.db.bonusIndex = { build = (BN.Build():gsub("/%d+$", "")), items = "510=" }
	BN.ForgetForTests()
	check(Ids("stat:daggerskill") == "510", "an older saved format: read again, found: " .. Ids("stat:daggerskill"))
	ns.db.bonusIndex = dbWas
	-- said, and Simple mode's words
	local E = ns.Easy
	local said = tostring(E.Explain("@items stat:daggerskill"))
	check(said:find("with Daggers skill", 1, true), "said: " .. said)
	said = tostring(E.Explain("@items stat:expertise>=2"))
	check(said:find("dodged or parried", 1, true), "said: " .. said)
	check(E.WORDS["dodged or parried"] == "stat:expertise" and E.WORDS["dagger skill"] == "stat:daggerskill"
		and E.WORDS["weapon skill"] == "stat:weaponskill", "Simple mode's words")
	for id = 510, 513 do TIPS[id] = nil end
	BN.ForgetForTests()
end

do -- (1.12.7) said as a sentence in Simple mode: the words it was said with aren't looked for in names
	BN.ForgetForTests()
	local UI = ns.UI
	local lists = { providers = ns.providers, order = ns.providerOrder, easy = ns.db.easyMode }
	ns.providers, ns.providerOrder = {}, {}
	TIPS[7400] = { "Glory Helm", "(4) Set: Reduces the chance for your melee attacks to be Dodged or Parried by 1.2%." }
	TIPS[7401] = { "Edgemaster's Helm", "Equip: Increased Daggers +7." }
	TIPS[7402] = { "Plain Helm", "Equip: +5 Stamina." }
	ns:RegisterProvider("loot", { label = "Loot", aliases = { "loot" }, collect = function()
		local list = {}
		for id = 7400, 7402 do list[#list + 1] = { name = TIPS[id][1], itemID = id, key = "l" .. id } end
		return list
	end })
	ns:AliasesChanged() -- ("loot" read as this list's name)
	ns.db.easyMode = true; UI:EasyChanged()
	local function Ids(line)
		UI.lastScan = nil
		UI:Open(line); FlushAll()
		local t = {}
		for _, e in ipairs(UI.Results()) do if e.itemID then t[#t + 1] = e.itemID end end
		table.sort(t)
		UI:Hide(); FlushAll()
		return table.concat(t, ",")
	end
	-- ("gear" is what you wear in Simple mode: not said here)
	local got = Ids("helm that reduces the chance to be dodged or parried")
	check(got == "7400", "\"helm that reduces the chance to be dodged or parried\": " .. got)
	got = Ids("reduces your chance to be dodged or parried")
	check(got == "7400", "\"reduces your chance to be dodged or parried\": " .. got)
	got = Ids("helm with dagger skill")
	check(got == "7401", "\"helm with dagger skill\": " .. got)
	ns.db.easyMode = lists.easy; UI:EasyChanged()
	ns.providers, ns.providerOrder = lists.providers, lists.order
	ns:AliasesChanged()
	UI.lastScan = nil
	for id = 7400, 7402 do TIPS[id] = nil end
	BN.ForgetForTests()
end

do -- (1.12.9, the player: "build for all of those") procs, Use: effects and moving faster, from the same tooltips:
	-- is:proc, is:onuse, is:speed
	local function Gear(line)
		local fx = {}
		BN.ReadGear(line, fx)
		local out = {}
		if fx.p then out[#out + 1] = "p" end
		if fx.u then out[#out + 1] = "u" end
		if fx.m then out[#out + 1] = "m" .. fx.m end
		return table.concat(out, ",")
	end
	local CASES = {
		{ "Chance on hit: Blasts your enemy with lightning, dealing 50 Nature damage.", "p" },
		{ "Equip: Chance on melee attack to restore 20 Energy.", "p" },
		{ "Equip: When struck in combat has a 2% chance of freezing the attacker in place.", "p" },
		{ "Equip: 2% chance on hit to gain 1 extra attack.", "p" },
		{ "Equip: Your spells have a chance to restore 120 mana.", "p" },
		{ "Equip: When struck in combat, has a 5% chance to increase your movement speed by 30% for 6 sec.", "p,m30" },
		{ "Use: Increases run speed by 40% for 10 sec.", "u,m40" },
		{ "Equip: Increases run speed by 8%.", "m8" },
		{ "Equip: Minor Mount Speed Increase", "m0" },
		{ "Equip: Increases your movement speed by 15% while in Bear, Cat, or Travel Form.", "m15" },
		{ "Chance on hit: Wounds the target for 20 damage and reduces movement speed by 50% for 9 sec.", "p" },
		{ "Equip: Improves your chance to hit by 1%.", "" },
		{ "Equip: Increases your chance to dodge an attack by 1%.", "" },
		{ "Equip: Reduces the chance for your attacks to be dodged or parried by 2%.", "" },
		{ "Equip: Increases your attack speed by 5%.", "" },
		{ "\"Use: it runs fast, they say.\"", "" },
	}
	for _, c in ipairs(CASES) do
		local got = Gear(c[1])
		check(got == c[2], "gear read of \"" .. c[1] .. "\": " .. got .. " (wanted " .. c[2] .. ")")
	end
	BN.ForgetForTests()
	TIPS[520] = { "Thunder Blade", "Chance on hit: Blasts your enemy with lightning, dealing 50 Nature damage." }
	TIPS[521] = { "Nifty Watch", "Use: Increases run speed by 40% for 10 sec." }
	TIPS[522] = { "Swift Boots", "Equip: Increases run speed by 8%." }
	TIPS[523] = { "Swiftness Potion", "Use: Increases run speed by 50% for 15 sec." } -- (a consumable: a Use: of course)
	TIPS[524] = { "Shadow Oil", "Use: When applied to a melee weapon it gives a 15% chance of casting Shadow Bolt." }
	CLASS[523], CLASS[524] = 0, 0
	local mine = {}
	for _, id in ipairs({ 505, 520, 521, 522, 523, 524 }) do mine[#mine + 1] = Row(id) end
	local function Ids(word)
		local f = F.Parse(word)
		if not f then return "(no filter)" end
		local out = {}
		for _, e in ipairs(mine) do if F.Pass(e, { f }) then out[#out + 1] = e.itemID end end
		return table.concat(out, ",")
	end
	check(Ids("is:proc") == "520", "is:proc (not a consumable's chance): " .. Ids("is:proc"))
	check(Ids("is:onuse") == "521", "is:onuse: gear's Use:, not a potion's: " .. Ids("is:onuse"))
	check(Ids("is:speed") == "521,522,523", "is:speed (a potion of it too): " .. Ids("is:speed"))
	check(Ids("-is:proc") == "505,521,522,523,524", "-is:proc: " .. Ids("-is:proc"))
	-- kept for the next session
	local dbWas = ns.db.bonusIndex
	BN.SaveKept()
	local items = ns.db.bonusIndex and ns.db.bonusIndex.items or ""
	check(items:find("520=p", 1, true) and items:find("521=u,m:40", 1, true) and items:find("523=m:50", 1, true), "kept: " .. items)
	BN.ForgetForTests()
	reads = 0
	check(Ids("is:proc") == "520" and Ids("is:onuse") == "521" and Ids("is:speed") == "521,522,523" and reads == 0,
		"the next session: from what was kept, no tooltip read: " .. reads)
	ns.db.bonusIndex = dbWas
	-- said, and Simple mode's words
	local E = ns.Easy
	local said = tostring(E.Explain("@items is:proc"))
	check(said:find("with a proc", 1, true), "said: " .. said)
	said = tostring(E.Explain("@items is:speed"))
	check(said:find("move faster", 1, true), "said: " .. said)
	check(E.WORDS["chance on hit"] == "is:proc" and E.WORDS.procs == "is:proc" and E.WORDS["run speed"] == "is:speed"
		and E.WORDS["on use"] == "is:onuse", "Simple mode's words")
	for id = 520, 524 do TIPS[id], CLASS[id] = nil, nil end
	BN.ForgetForTests()
end

do -- (1.12.9) said as a sentence in Simple mode
	BN.ForgetForTests()
	local UI = ns.UI
	local lists = { providers = ns.providers, order = ns.providerOrder, easy = ns.db.easyMode }
	ns.providers, ns.providerOrder = {}, {}
	TIPS[7410] = { "Thunder Helm", "Chance on hit: Blasts your enemy with lightning." }
	TIPS[7411] = { "Swift Helm", "Equip: Increases run speed by 8%." }
	TIPS[7412] = { "Watch Helm", "Use: Restores 100 health." }
	ns:RegisterProvider("loot", { label = "Loot", aliases = { "loot" }, collect = function()
		local list = {}
		for id = 7410, 7412 do list[#list + 1] = { name = TIPS[id][1], itemID = id, key = "l" .. id } end
		return list
	end })
	ns:AliasesChanged()
	ns.db.easyMode = true; UI:EasyChanged()
	local function Ids(line)
		UI.lastScan = nil
		UI:Open(line); FlushAll()
		local t = {}
		for _, e in ipairs(UI.Results()) do if e.itemID then t[#t + 1] = e.itemID end end
		table.sort(t)
		UI:Hide(); FlushAll()
		return table.concat(t, ",")
	end
	local got = Ids("helm with a proc")
	check(got == "7410", "\"helm with a proc\": " .. got)
	got = Ids("helm that increases run speed")
	check(got == "7411", "\"helm that increases run speed\": " .. got)
	got = Ids("helm with a use effect")
	check(got == "7412", "\"helm with a use effect\": " .. got)
	ns.db.easyMode = lists.easy; UI:EasyChanged()
	ns.providers, ns.providerOrder = lists.providers, lists.order
	ns:AliasesChanged()
	UI.lastScan = nil
	for id = 7410, 7412 do TIPS[id] = nil end
	BN.ForgetForTests()
end

do -- (1.12.10, the player: "build for all of those") gear that improves a spell: affects:renew, affects:mine
	local function Names(line)
		local fx = {}
		BN.ReadGear(line, fx)
		return table.concat(fx.a or {}, ",")
	end
	local CASES = {
		{ "Equip: Increases the duration of your Renew spell by 3 sec.", "renew" },
		{ "(8) Set: Increases the damage of Multi-shot and Volley by 5%.", "multishot,volley" },
		{ "Equip: Increases damage done by Shadow spells and effects by up to 20.", "shadow" },
		{ "Equip: Increases your movement speed by 15% while in Bear, Cat, or Travel Form. Only active outdoors.", "bear,cat,travelform" },
		{ "Equip: Your Sunder Armor ability generates more threat.", "sunderarmor" },
		{ "Equip: Increases the healing of your Healing Touch spell by 22.", "healingtouch" },
		{ "Use: Summons a Kitten to fight for you.", "kitten" },
		{ "Equip: +28 Attack Power.", "" },
		{ "Equip: +45 Attack Power when fighting Undead.", "" },
		{ "Equip: Restores 9 Mana per 5 sec in Haunted areas.", "" },
		{ "Equip: Increased Daggers +7.", "" },
		{ "Chance on hit: Blasts your enemy with lightning, dealing 50 Nature damage.", "" },
		{ "Equip: When struck in combat has a 2% chance of casting Frost Nova.", "" },
		{ "Equip: Chance on hit to deal 50 Fire damage.", "" },
		{ "Increases the damage of your Fireball by 5.", "" }, -- (not an Equip:, Set: or Use: line)
	}
	for _, c in ipairs(CASES) do
		local got = Names(c[1])
		check(got == c[2], "names read of \"" .. c[1] .. "\": " .. got .. " (wanted " .. c[2] .. ")")
	end
	BN.ForgetForTests()
	TIPS[530] = { "Robe of Faith", "Equip: Increases the duration of your Renew spell by 3 sec." }
	TIPS[531] = { "Shadow Hood", "Equip: Increases damage done by Shadow spells and effects by up to 20." }
	TIPS[532] = { "Beastmaster Belt", "(8) Set: Increases the damage of Multi-shot and Volley by 5%." }
	local mine = {}
	for _, id in ipairs({ 505, 530, 531, 532 }) do mine[#mine + 1] = Row(id) end
	local function Ids(word)
		local f = F.Parse(word)
		if not f then return "(no filter)" end
		local out = {}
		for _, e in ipairs(mine) do if F.Pass(e, { f }) then out[#out + 1] = e.itemID end end
		return table.concat(out, ",")
	end
	check(Ids("affects:renew") == "530", "affects:renew: " .. Ids("affects:renew"))
	check(Ids("affects:multi-shot") == "532" and Ids("affects:multishot") == "532", "affects:multi-shot: " .. Ids("affects:multi-shot"))
	check(Ids("affects:shadow_bolt") == "531", "affects:shadow_bolt: Shadow spells: " .. Ids("affects:shadow_bolt"))
	check(Ids("affects:any") == "530,531,532", "affects:any: " .. Ids("affects:any"))
	check(Ids("affects:fireball") == "", "affects:fireball: none: " .. Ids("affects:fireball"))
	-- affects:mine: your spellbook's names (@spell)
	local had = ns.providers.spells
	ns.providers.spells = { id = "spells", _entries = { { name = "Renew" }, { name = "Mind Blast" }, { name = "Shadow Word: Pain" } } }
	check(Ids("affects:mine") == "530,531", "affects:mine (a priest): " .. Ids("affects:mine"))
	ns.providers.spells = had
	-- kept for the next session
	local dbWas = ns.db.bonusIndex
	BN.SaveKept()
	local items = ns.db.bonusIndex and ns.db.bonusIndex.items or ""
	check(items:find("530=a:renew", 1, true) and items:find("532=a:multishot/volley", 1, true), "kept: " .. items)
	BN.ForgetForTests()
	reads = 0
	check(Ids("affects:volley") == "532" and reads == 0, "the next session: from what was kept, no tooltip read: " .. reads)
	ns.db.bonusIndex = dbWas
	-- said, and Simple mode's words
	local E = ns.Easy
	local said = tostring(E.Explain("@items affects:healing_touch"))
	check(said:find("that improve healing touch", 1, true), "said: " .. said)
	check(E.WORDS["improves renew"] == "affects:renew" and E.WORDS["improves my renew"] == "affects:renew"
		and E.WORDS["boosts healing touch"] == "affects:healing_touch" and E.WORDS["improves my spells"] == "affects:mine",
		"Simple mode's words: " .. tostring(E.WORDS["improves renew"]) .. " " .. tostring(E.WORDS["improves my spells"]))
	check(E.WORDS["improves stamina"] == nil and E.WORDS["improves my chance"] == nil and E.WORDS["improves attack power"] == nil
		and E.WORDS["that improves"] == nil and E.WORDS["improves renew and flash"] == nil, "not a spell: a stat: " .. tostring(E.WORDS["improves stamina"]))
	for id = 530, 532 do TIPS[id] = nil end
	BN.ForgetForTests()
end

do -- (1.12.10) said as a sentence in Simple mode
	BN.ForgetForTests()
	local UI = ns.UI
	local lists = { providers = ns.providers, order = ns.providerOrder, easy = ns.db.easyMode }
	ns.providers, ns.providerOrder = {}, {}
	TIPS[7420] = { "Faith Helm", "Equip: Increases the duration of your Renew spell by 3 sec." }
	TIPS[7421] = { "Plain Helm", "Equip: +5 Stamina." }
	ns:RegisterProvider("loot", { label = "Loot", aliases = { "loot" }, collect = function()
		local list = {}
		for id = 7420, 7421 do list[#list + 1] = { name = TIPS[id][1], itemID = id, key = "l" .. id } end
		return list
	end })
	ns:AliasesChanged()
	ns.db.easyMode = true; UI:EasyChanged()
	local function Ids(line)
		UI.lastScan = nil
		UI:Open(line); FlushAll()
		local t = {}
		for _, e in ipairs(UI.Results()) do if e.itemID then t[#t + 1] = e.itemID end end
		table.sort(t)
		UI:Hide(); FlushAll()
		return table.concat(t, ",")
	end
	local got = Ids("helm that improves renew")
	check(got == "7420", "\"helm that improves renew\": " .. got)
	got = Ids("helm that improves my renew spell")
	check(got == "7420", "\"helm that improves my renew spell\": " .. got)
	ns.db.easyMode = lists.easy; UI:EasyChanged()
	ns.providers, ns.providerOrder = lists.providers, lists.order
	ns:AliasesChanged()
	UI.lastScan = nil
	for id = 7420, 7421 do TIPS[id] = nil end
	BN.ForgetForTests()
end

do -- (1.8.5) thousands of them (AtlasLoot's): a batch at a time, the search shown run again as they come in, the
	-- footer saying how many are left; kept for the next session of this client build
	BN.ForgetForTests(); F.ResetAsks()
	asked = 0
	for id = 7000, 7099 do uncached[id] = true; TIPS[id] = { "Far Charm " .. id, "Equip: +5 Attack Power against Trolls." } end
	local UI = ns.UI
	local redone, shows = 0, nil
	local redoWas, shownWas, editWas = UI.QuietRedo, UI.IsShown, UI.edit
	UI.QuietRedo = function(_, sh) redone = redone + 1; shows = sh end
	UI.IsShown = function() return true end
	UI.edit = { GetText = function() return "@loot bonus:troll" end }
	local f = F.Parse("bonus:troll")
	local passed = 0
	for id = 7000, 7099 do if F.Pass({ itemID = id }, { f }) then passed = passed + 1 end end
	check(passed == 0 and BN.Left() == 100 and asked == 0, "a hundred not loaded: none yet, all queued, none asked in the search: " .. asked)
	check(tostring(BN.Note()):find("100", 1, true), "the footer says how many are left: " .. tostring(BN.Note()))
	T.Flush()
	check(asked == BN.BATCH, "asked a batch at a time: " .. asked)
	FlushAll()
	check(asked == 100, "...then the rest: " .. asked)
	for id = 7000, 7099 do uncached[id] = nil; T.Fire("ITEM_DATA_LOAD_RESULT", id, true) end
	FlushAll()
	passed = 0
	for id = 7000, 7099 do if F.Pass({ itemID = id }, { f }) then passed = passed + 1 end end
	check(passed == 100 and BN.Left() == 0 and BN.Note() == nil, "all in: every one found, the footer's note gone: " .. passed)
	check(redone >= 1 and shows == true, "the search shown was run again as they came in, what it finds put up (no F5): " .. redone)
	-- a line typed since: not run again for it
	redone = 0
	UI.edit = { GetText = function() return "something else" end }
	uncached[7100] = true; TIPS[7100] = TIPS[7000]
	BN.Of(7100); FlushAll(); uncached[7100] = nil; T.Fire("ITEM_DATA_LOAD_RESULT", 7100, true); FlushAll()
	check(redone == 0, "another line typed meanwhile: not run again: " .. redone)
	-- (1.8.8, review) an item the server never answers: let go after a while, not asked again, the note gone
	local clockWas, t = _G.GetTime, 5000
	_G.GetTime = function() return t end
	UI.edit = { GetText = function() return "@loot bonus:troll" end }
	BN.wantedText = "@loot bonus:troll"
	uncached[7200] = true; TIPS[7200] = TIPS[7000]
	asked = 0
	BN.Of(7200); T.Flush()
	check(asked == 1 and BN.Left() == 1, "asked once: " .. asked)
	t = t + BN.GIVE_UP + 1
	FlushAll()
	check(BN.Left() == 0 and BN.Note() == nil, "never answered: let go, the note gone: " .. BN.Left())
	check(BN.Of(7200) == nil and BN.Left() == 0, "...and not queued again this session")
	FlushAll()
	check(asked == 1, "...nor asked again: " .. asked)
	_G.GetTime = clockWas
	uncached[7200] = nil
	-- kept for the next session: read again from what was kept, not from the tooltips
	local dbWas = ns.db.bonusIndex
	BN.SaveKept()
	local x = ns.db.bonusIndex
	check(type(x) == "table" and x.build == BN.Build() and x.items:find("7000=f:troll:Trolls", 1, true), "kept by build: "
		.. tostring(x and x.items and x.items:sub(1, 60)))
	BN.ForgetForTests()
	reads = 0
	check(F.Pass({ itemID = 7042 }, { F.Parse("bonus:troll") }) and reads == 0, "the next session: from what was kept, no tooltip read: " .. reads)
	check(BN.Labels({ itemID = 7042 })[1] == "Against Trolls", "its label kept too: " .. tostring(BN.Labels({ itemID = 7042 })[1]))
	-- another client build: read again
	ns.db.bonusIndex.build = "0.0.0.1"
	BN.ForgetForTests()
	BN.Of(7042)
	check(reads == 1, "a new client build: read again: " .. reads)
	-- (1.8.10, review) written at logout only when something new was read: the saved copy left as it is otherwise
	BN.ForgetForTests()
	local sentinel = { build = BN.Build(), items = "7042=f:troll:Trolls" }
	ns.db.bonusIndex = sentinel
	BN.Of(7042) -- (from the saved copy: nothing new)
	BN.SaveKept()
	check(ns.db.bonusIndex == sentinel, "nothing new read: not written again at logout")
	-- the bar's Group menu: only what's kept is said, no tooltip read for a row not read yet
	reads = 0
	check(BN.KnownLabels({ itemID = 7042 }) == "Against Trolls" and BN.KnownLabels({ itemID = 7001 }) == nil and reads == 0,
		"what's kept only, nothing read: " .. reads)
	check(A.FIELDS.bonus.peek ~= nil, "Group by bonus's menu check reads what's kept (peek)")
	-- (1.8.8, review) .saved clear bonuses: what was read this session goes too, not written back at logout
	ns:FindCommand("saved").run("clear bonuses")
	BN.SaveKept()
	check(ns.db.bonusIndex == nil, ".saved clear bonuses sticks: " .. tostring(ns.db.bonusIndex))
	-- recipes and materials (skipped by their class): not written to the saved file
	BN.ForgetForTests()
	BN.Of(506); BN.Of(7042)
	BN.SaveKept()
	check(ns.db.bonusIndex and not ns.db.bonusIndex.items:find("506=", 1, true) and ns.db.bonusIndex.items:find("7042=", 1, true),
		"a trade good skipped by its class isn't saved: " .. tostring(ns.db.bonusIndex and ns.db.bonusIndex.items))
	ns.db.bonusIndex = dbWas
	for id = 7000, 7100 do TIPS[id] = nil end
	UI.QuietRedo, UI.IsShown, UI.edit = redoWas, shownWas, editWas
	-- (1.8.8, review) a new search starts with no line wanted (a bonus: filter, or an item queued, sets it again)
	BN.wantedText = "@loot bonus:troll"
	UI:Search("@items linen")
	check(BN.wantedText == nil and not F.bonusLoading, "a new search: no line wanted yet: " .. tostring(BN.wantedText))
	BN.ForgetForTests()
end

do -- (1.8.8, review) on screen, while tooltips load: no rows without the bonus as "the closest", and what comes in
	-- put up without F5
	BN.ForgetForTests()
	local UI = ns.UI
	local lists = { providers = ns.providers, order = ns.providerOrder, easy = ns.db.easyMode }
	ns.providers, ns.providerOrder = {}, {}
	for id = 7300, 7319 do uncached[id] = true; TIPS[id] = { "Troll Charm " .. id, "Equip: +5 Attack Power against Trolls." }; CLASS[id] = 4 end
	for id = 7320, 7339 do TIPS[id] = { "Plain Charm " .. id, "Equip: +5 Stamina." }; CLASS[id] = 4 end
	ns:RegisterProvider("loot", { label = "Loot", aliases = { "loot" }, collect = function()
		local list = {}
		for id = 7300, 7339 do list[#list + 1] = { name = TIPS[id][1], itemID = id, key = "l" .. id } end
		return list
	end })
	ns.db.easyMode = true; UI:EasyChanged()
	UI.lastScan = nil
	UI:Open("charm against trolls"); T.Flush()
	local function Ids()
		local t = {}
		for _, e in ipairs(UI.Results()) do if e.itemID then t[#t + 1] = e.itemID end end
		return t
	end
	check(#Ids() == 0, "nothing read yet: no plain charms listed as the closest: " .. #Ids())
	for id = 7300, 7319 do uncached[id] = nil; T.Fire("ITEM_DATA_LOAD_RESULT", id, true) end
	FlushAll()
	check(#Ids() == 20 and not UI.held, "they came in: put up, not held for F5: " .. #Ids())
	UI:Hide(); FlushAll()
	ns.db.easyMode = lists.easy; UI:EasyChanged()
	ns.providers, ns.providerOrder = lists.providers, lists.order
	ns:AliasesChanged()
	UI.lastScan = nil
	for id = 7300, 7339 do TIPS[id], CLASS[id] = nil, nil end
	BN.ForgetForTests()
end

do -- the group
	local spec = A.Parse({ "group by bonus" }, "@items")
	check(not spec.bad, "group by bonus reads: " .. tostring(spec.bad))
	local out = A.Apply(spec, rows, spec.base)
	local got = {}
	for _, r in ipairs(out) do got[#got + 1] = tostring(r.name) .. "=" .. tostring(r.groupN) end
	local said = table.concat(got, " | ")
	check(said == "Against Undead=2 | Haunted=2 | Against Trolls=1 | Wasteland=1",
		"grouped by bonus, an item with two in both: " .. said)
	local haunted
	for _, r in ipairs(out) do if r.name == "Haunted" then haunted = r end end
	check(haunted and haunted.drillTo and haunted.drillTo:find("bonus:haunted", 1, true), "Enter on Haunted: bonus:haunted: " .. tostring(haunted and haunted.drillTo))
	local undead
	for _, r in ipairs(out) do if r.name == "Against Undead" then undead = r end end
	check(undead and undead.drillTo and undead.drillTo:find("bonus:undead", 1, true), "Enter on Against Undead: bonus:undead: " .. tostring(undead and undead.drillTo))
	-- a keeping step by it: any of the row's bonuses
	spec = A.Parse({ "bonus:haunted" }, "@items")
	out = A.Apply(spec, rows, spec.base)
	local ids = {}
	for _, e in ipairs(out) do ids[#ids + 1] = e.itemID end
	check(table.concat(ids, ",") == "501,503", "| bonus:haunted keeps either: " .. table.concat(ids, ","))
	check(A.FieldOf("biome") == "bonus" and A.FieldOf("bonuses") == "bonus", "group by biome: the same field")
	local inMenu = false
	for _, id in ipairs(ns.Bar.GROUPS) do if id == "bonus" then inMenu = true end end
	check(inMenu, "the bar's Group menu offers bonus")
	BN.ForgetForTests()
end

do -- Simple mode's words, and how the filter is said
	check(E.WORDS["against undead"] == "bonus:undead", "against undead: " .. tostring(E.WORDS["against undead"]))
	check(E.WORDS["vs beasts"] == "bonus:beast", "vs beasts: " .. tostring(E.WORDS["vs beasts"]))
	check(E.WORDS["swamp bonus"] == "bonus:swamp", "swamp bonus: " .. tostring(E.WORDS["swamp bonus"]))
	check(E.WORDS["city areas"] == "bonus:stronghold", "city areas: " .. tostring(E.WORDS["city areas"]))
	-- (1.8.11, review) an area type's word alone isn't one: names have them ("Volcanic Leggings", "The Haunted Isle")
	check(rawget(E.WORDS, "haunted") == nil and rawget(E.WORDS, "volcanic") == nil and E.WORDS["haunted gear"] == "bonus:haunted"
		and E.WORDS["biome"] == "bonus:area", "haunted alone a word, haunted gear the bonus, biome alone too")
	check(rawget(E.WORDS, "swamp") == nil and rawget(E.WORDS, "forest") == nil, "a zone's word alone stays a word (Swamp of Sorrows, Elwynn Forest)")
	local said = E.SayFilter("bonus:haunted") or ""
	check(said:find("Haunted", 1, true), "bonus:haunted said: " .. said)
	said = E.SayFilter("bonus:undead") or ""
	check(said:find("undead", 1, true), "bonus:undead said: " .. said)
	check(F.IsKey("bonus") and F.IsKey("biome"), "bonus: and biome: are filter keys")
	-- (1.8.8, review) said as the filter reads it: an area type's start is that area type
	said = E.SayFilter("bonus:mount") or ""
	check(said:find("Mountainous", 1, true), "bonus:mount said as Mountainous: " .. said)
	local specs = BN.Take({ "rewards", "against", "the", "naga" })
	check(specs[1] == "bonus:naga", "\"against the naga\" in plain words: " .. tostring(specs[1]))
	local helped = false
	for _, h in ipairs(F.HELP) do if h[1] == "bonus:haunted" then helped = true end end
	check(helped, ".filters lists bonus:")
end

do -- (review, 1.12.10's gear effects) what the build is kept by, and edge cases of the reading
	-- the build number counts: a client hotfix reads the tooltips again ("x and GetBuildInfo()" kept the version only)
	local had = _G.GetBuildInfo
	_G.GetBuildInfo = function() return "1.60.1", "70532", "Nov 1 2026", 120100 end
	local a = BN.Build()
	_G.GetBuildInfo = function() return "1.60.1", "70600", "Nov 9 2026", 120100 end
	local b = BN.Build()
	_G.GetBuildInfo = had
	check(a ~= b and a:find("70532", 1, true), "a new client build is a new build: " .. a .. " / " .. b)
	-- procs, Use: and speed
	local function Gear(line)
		local fx = {}
		BN.ReadGear(line, fx)
		local out = {}
		if fx.p then out[#out + 1] = "p" end
		if fx.u then out[#out + 1] = "u" end
		if fx.m then out[#out + 1] = "m" .. fx.m end
		return table.concat(out, ",")
	end
	local CASES = {
		{ "Equip: +5% chance to resist Fear.", "" },
		{ "Equip: 1% chance to dodge.", "" },
		{ "Equip: Gives a 2% chance to hit with spells.", "" },
		{ "Equip: 2% chance to stun your target for 3 sec.", "p" },
		{ "Equip: Your melee attacks have a chance to stun the target.", "p" },
		{ "Equip: 2% chance on hit to gain 1 extra attack.", "p" },
		{ "Use: Reduces the movement speed of nearby enemies by 50%. Increases your run speed by 40% for 10 sec.", "u,m40" },
		{ "Equip: Increases the speed of your mount by 3%.", "m3" },
		{ "Chance on hit: Wounds the target for 20 damage and reduces movement speed by 50% for 9 sec.", "p" },
	}
	for _, c in ipairs(CASES) do
		local got = Gear(c[1])
		check(got == c[2], "gear read of \"" .. c[1] .. "\": " .. got .. " (wanted " .. c[2] .. ")")
	end
	-- a Use:'s cooldown names nothing
	local function Names(line)
		local fx = {}
		BN.ReadGear(line, fx)
		return table.concat(fx.a or {}, ",")
	end
	check(Names("Use: Restores 375 to 625 mana. (2 Min Cooldown)") == "", "\"(2 Min Cooldown)\" isn't a name: " .. Names("Use: Restores 375 to 625 mana. (2 Min Cooldown)"))
	check(Names("Use: Summons a Kitten to fight for you. (30 Sec Cooldown)") == "kitten", "the name kept, the cooldown not: " .. Names("Use: Summons a Kitten to fight for you. (30 Sec Cooldown)"))
	-- what an older format kept ("cooldown" as a name) is read again
	BN.ForgetForTests()
	TIPS[540] = { "Mana Gem Charm", "Use: Restores 375 to 625 mana. (2 Min Cooldown)" }
	local dbWas = ns.db.bonusIndex
	ns.db.bonusIndex = { build = (BN.Build():gsub("/%d+$", "/4")), items = "540=u,a:cooldown" }
	BN.ForgetForTests()
	local f = F.Parse("affects:cool")
	check(f and not F.Pass(Row(540), { f }), "what format 4 kept is read again: affects:cool no longer every on-use item")
	f = F.Parse("is:onuse")
	check(f and F.Pass(Row(540), { f }), "(its Use: still read)")
	ns.db.bonusIndex = dbWas
	TIPS[540] = nil
	BN.ForgetForTests()
	-- is:use is is:usable again (1.12.9 made it is:onuse); is:onuse is the Use: line
	check(F._.IS.use == F._.IS.usable and BN.GEAR_IS.use == nil and BN.SayIs("use") == nil, "is:use: is:usable")
	-- "dodge or parry" is your own (stat:dodge, stat:parry), not your attacks dodged less (stat:expertise)
	check(E.WORDS["dodge or parry"] == nil and E.WORDS["dodge and parry"] == nil and BN.GearWord("dodgeparry") == nil,
		"\"dodge or parry\" isn't expertise: " .. tostring(E.WORDS["dodge or parry"]))
	check(E.WORDS["dodged or parried"] == "stat:expertise", "\"dodged or parried\" still is")
	-- Simple mode's "improves <spell>": the spell, not what of it, nor a class, slot, profession or kind
	local W = {
		{ "improves the duration of renew", "affects:renew" }, { "improves the effect of your renew", "affects:renew" },
		{ "improves the cooldown of evocation", "affects:evocation" }, { "improves the mana cost of renew", "affects:renew" },
		{ "improves the cast time of frostbolt", "affects:frostbolt" }, { "improves the duration", nil },
		{ "improves the effect", nil }, { "improves duration", nil }, { "enhance shaman trinkets", nil },
		{ "enhance shaman", nil }, { "enhances shaman trinkets", nil }, { "improve cooking", nil },
		{ "boost reputation", nil }, { "improves renew helm", nil }, { "improves holy paladin", nil },
		{ "improves renew", "affects:renew" }, { "improves my renew spell", "affects:renew" },
		{ "boosts my healing touch", "affects:healing_touch" }, { "improves my spells", "affects:mine" },
		{ "improves lightning shield", "affects:lightning_shield" }, { "improves healing", nil },
	}
	for _, c in ipairs(W) do
		check(E.WORDS[c[1]] == c[2], "\"" .. c[1] .. "\": " .. tostring(E.WORDS[c[1]]) .. " (wanted " .. tostring(c[2]) .. ")")
	end
end

do -- (review) said as a sentence in Simple mode: "ranged" and "melee" are what's asked for; the spell after "the duration of"
	BN.ForgetForTests()
	local UI = ns.UI
	local lists = { providers = ns.providers, order = ns.providerOrder, easy = ns.db.easyMode }
	ns.providers, ns.providerOrder = {}, {}
	TIPS[7430] = { "Ranged Weapons Thunderbow", "Chance on hit: Blasts your enemy with lightning." }
	TIPS[7431] = { "Melee Weapons Thunderblade", "Chance on hit: Blasts your enemy with lightning." }
	TIPS[7432] = { "Faith Helm", "Equip: Increases the duration of your Renew spell by 3 sec." }
	TIPS[7433] = { "Glory Helm", "(4) Set: Reduces the chance for your melee attacks to be Dodged or Parried by 1.2%." }
	ns:RegisterProvider("loot", { label = "Loot", aliases = { "loot" }, collect = function()
		local list = {}
		for id = 7430, 7433 do list[#list + 1] = { name = TIPS[id][1], itemID = id, key = "l" .. id } end
		return list
	end })
	ns:AliasesChanged()
	ns.db.easyMode = true; UI:EasyChanged()
	local function Ids(line)
		UI.lastScan = nil
		UI:Open(line); FlushAll()
		local t = {}
		for _, e in ipairs(UI.Results()) do if e.itemID then t[#t + 1] = e.itemID end end
		table.sort(t)
		UI:Hide(); FlushAll()
		return table.concat(t, ",")
	end
	local got = Ids("ranged weapons with a proc")
	check(got == "7430", "\"ranged weapons with a proc\": " .. got)
	got = Ids("melee weapons with a proc")
	check(got == "7431", "\"melee weapons with a proc\": " .. got)
	got = Ids("helm that improves the duration of renew")
	check(got == "7432", "\"helm that improves the duration of renew\": " .. got)
	got = Ids("helm that reduces the chance for your melee attacks to be dodged or parried")
	check(got == "7433", "\"... your melee attacks to be dodged or parried\": the phrase's melee goes: " .. got)
	ns.db.easyMode = lists.easy; UI:EasyChanged()
	ns.providers, ns.providerOrder = lists.providers, lists.order
	ns:AliasesChanged()
	UI.lastScan = nil
	for id = 7430, 7433 do TIPS[id] = nil end
	BN.ForgetForTests()
end

_G.C_TooltipInfo, C_Item.GetItemInfoInstant, C_Item.IsItemDataCachedByID = save.tti, save.inst, save.cached
C_Item.RequestLoadItemDataByID, F.loading = save.req, save.loading
BN.ForgetForTests()
F.ResetAsks()
