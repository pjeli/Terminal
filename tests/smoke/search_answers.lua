-- What a search answers when it can't know yet, or was asked in a way it read wrong (the pass after 1.14.0): items the
-- game hasn't sent under q: and a "not", type:bow and the crossbows, a "|" step that is a filter, filters that change
-- as you walk by all their names, the everyday words' own tests, items only Questie knows in "where to get x", plain
-- words that only look like a chain; and the longest a frame gets while the steps after a "|" are worked out.
local T = ...
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local L = ns.L
local F, A, P, E = ns.Filters, ns.Aggregate, ns.Pipes, ns.Easy
local Scan = UI._Scan

-- each block: an error is a failure, and what it swapped is put back whatever happens
local saved
local function Run(title, fn)
	io.write("[search answers: " .. title .. "]\n")
	saved = { providers = ns.providers, order = ns.providerOrder, easy = ns.db.easyMode, clock = _G.debugprofilestop,
		gii = C_Item.GetItemInfo, inst = C_Item.GetItemInfoInstant, qual = C_Item.GetItemQualityByID, cached = C_Item.IsItemDataCachedByID,
		name = C_Item.GetItemNameByID, store = ns.ItemStore, db = ns.QuestieData.DB, create = coroutine.create, step = UI.StepSearch,
		sliced = ns.Integrations.RunSliced, here = ns.Integrations.Here, yards = ns.Integrations.RowYards,
		isName = ns.Integrations.IsName, zoneText = A.FIELDS.zone.text, hereSet = ns.Biome and ns.Biome.HereSet }
	local ok, err = pcall(fn)
	UI:HideNow(); FlushAll()
	ns.providers, ns.providerOrder, _G.debugprofilestop = saved.providers, saved.order, saved.clock
	C_Item.GetItemInfo, C_Item.GetItemInfoInstant, C_Item.GetItemQualityByID = saved.gii, saved.inst, saved.qual
	C_Item.IsItemDataCachedByID, C_Item.GetItemNameByID, ns.ItemStore = saved.cached, saved.name, saved.store
	ns.QuestieData.DB, coroutine.create, UI.StepSearch = saved.db, saved.create, saved.step
	local I = ns.Integrations
	I.RunSliced, I.Here, I.RowYards, I.IsName = saved.sliced, saved.here, saved.yards, saved.isName
	A.FIELDS.zone.text = saved.zoneText
	if ns.Biome then ns.Biome.HereSet = saved.hereSet end
	ns:AliasesChanged()
	ns.ForgetSessionQualities()
	F.ClearCache(); P.ClearSteps()
	F.loading = nil
	UI.lastScan, UI.lastExtra, UI.dataRetry, UI.dataNote = nil, nil, nil, nil
	ns.db.easyMode = saved.easy; UI:EasyChanged()
	if not ok then check(false, title .. ": " .. tostring(err)) end
end
--- Only these lists: { id = rows ... }.
local function Lists(lists)
	ns.providers, ns.providerOrder = {}, {}
	for id, rows in pairs(lists) do
		ns:RegisterProvider(id, { label = id, aliases = { id }, collect = function() return rows end })
	end
	ns:AliasesChanged()
	P.ClearSteps()
	UI.lastScan, UI.lastExtra = nil, nil
end
local function Mode(easy) ns.db.easyMode = easy; UI:EasyChanged() end
local function Rows(text)
	UI:Open(text); FlushAll()
	return UI.Results()
end
local function Names(rows)
	local out = {}
	for _, e in ipairs(rows) do out[#out + 1] = e.name end
	table.sort(out)
	return table.concat(out, ",")
end

Run("items the game hasn't sent", function()
	Mode(false)
	ns.ItemStore = nil
	local rows, sent = {}, false
	for i = 1, 200 do rows[i] = { name = "Thing " .. i, key = i, itemID = 880000 + i } end
	Lists({ zz = rows })
	local function Quality(id) return id % 4 == 0 and 3 or 1 end
	C_Item.GetItemInfo = function(id) if sent then return "Thing", "l", Quality(id), 1, 1, "Weapon", "Bows", 1, "", 1, 1, 2, 2 end end
	C_Item.IsItemDataCachedByID = function() return sent end
	C_Item.GetItemQualityByID = function() return nil end
	F.ClearCache(); ns.ForgetSessionQualities()
	-- no word of their quality: a "not" doesn't list them as if it knew
	local r = UI:Search("@zz -q:rare")
	check(#r == 0 or r[1].noActivate, "-q:rare: an item not loaded isn't listed as not rare: " .. #r)
	check(#UI:Search("@zz q:rare") == 0 or UI:Search("@zz q:rare")[1].noActivate, "q:rare: nor as rare")
	check(#UI:Search("@zz -q:rare|epic") <= 1 and #UI:Search("@zz -q:rare&-q:epic") <= 1, "...in a list of them neither")
	local n = F.loading
	check(n == true, "(it's asked for again in a moment)")
	-- said: in the footer, and on a count
	UI:Open("@zz -q:rare")
	UI:SetStatus()
	check(UI.status:GetText():find(L["item data still coming in"], 1, true), "the footer says data is still coming in: " .. tostring(UI.status:GetText()))
	UI.dataRetry = { text = "@zz -q:rare", tries = UI.DATA_RETRIES, typed = UI.edit:GetText() }
	UI:Search("@zz -q:rare"); UI:SetStatus()
	check(UI.status:GetText():find(L["some item data never came: rows may be missing"], 1, true),
		"...and once it's no longer asked for, that rows may be missing: " .. tostring(UI.status:GetText()))
	UI:HideNow(); FlushAll()
	UI:Open("@zz -q:rare | count")
	r = UI.Results()
	check(r[1] and r[1].detail:find(L["item data still coming in"], 1, true), "| count: data still coming in: " .. tostring(r[1] and r[1].detail))
	UI:HideNow(); FlushAll()
	-- the client knows an item's colour before it has the item: no need to wait
	C_Item.GetItemQualityByID = Quality
	F.ClearCache(); F.loading = nil
	r = Rows("@zz q:rare | count")
	check(r[1].name == L["%s results"]:format(50) and not F.loading and not r[1].detail:find(L["item data still coming in"], 1, true),
		"q:rare by the colour the client knows: " .. r[1].name .. " / " .. r[1].detail)
	r = Rows("@zz | group by quality")
	check(#r == 2 and r[1].detail:find("50", 1, true), "| group by quality: by it too: " .. #r)
	check(Rows("@zz -q:rare | count")[1].name == L["%s results"]:format(150), "-q:rare: the rest")
	-- all in: nothing said
	sent = true
	F.ClearCache()
	UI:Open("@zz -q:rare"); FlushAll()
	check(not UI.dataNote and #UI.Results() == 100, "all loaded: no note")
end)

Run("type: by the game's own numbers", function()
	local ITEMS = { [881001] = { "Weapon", "Bows", 2, 2 }, [881002] = { "Weapon", "Crossbows", 2, 18 }, [881003] = { "Trade Goods", "Cloth", 7, 5 },
		[881004] = { "Armor", "Cloth", 4, 1 }, [881005] = { "Weapon", "Two-Handed Swords", 2, 8 } }
	C_Item.GetItemInfoInstant = function(id) local t = ITEMS[id]; if t then return id, t[1], t[2], "", 1, t[3], t[4] end end
	C_Item.GetItemInfo = function() return nil end
	F.ClearCache()
	local function Is(w, id) return F.Parse(w)({ itemID = id }) and true or false end
	check(Is("type:bow", 881001) and not Is("type:bow", 881002), "type:bow: no crossbow (\"Bows\" is in \"Crossbows\")")
	check(Is('type:"Bows"', 881001) and not Is('type:"Bows"', 881002), "a Bows group's Enter: no crossbow")
	check(Is("type:crossbow", 881002) and not Is("type:crossbow", 881001), "type:crossbow: those")
	check(Is("type:cloth", 881003) and Is("type:cloth", 881004), "type:cloth: the armor and the trade goods, as before")
	check(Is("type:weapon", 881002) and Is("type:sword", 881005) and Is("type:two-handed", 881005), "the class, a kind, a word of the name")
end)

Run("a | step that is a filter", function()
	Mode(false)
	Lists({ zz = { { name = "Grey", key = 1, quality = 0, zone = "Westfall" }, { name = "White", key = 2, quality = 1, zone = "Duskwood" },
		{ name = "Green", key = 3, quality = 2, zone = "Westfall" }, { name = "Blue", key = 4, quality = 3, zone = "Ashenvale" },
		{ name = "Purple", key = 5, quality = 4, zone = "Ashenvale" } } })
	for _, c in ipairs({ { "q:rare+", "Blue,Purple" }, { "q:rare|epic", "Blue,Purple" }, { "-q:poor", "Blue,Green,Purple,White" },
		{ "q:common", "White" }, { "q:rare", "Blue" }, { 'q:"Rare"', "Blue" }, { "zone:westfall|zone:duskwood", "Green,Grey,White" },
		{ "is:boe", "" }, { "-blue", "Green,Grey,Purple,White" }, { "zone:west", "Green,Grey" }, { "q:rare+ zone:ashenvale", "Blue,Purple" } }) do
		local got = Names(Rows("@zz | " .. c[1]))
		check(got == c[2] or (c[2] == "" and not Scan.AnyReal(UI.Results())), "| " .. c[1] .. ": " .. c[2] .. ": " .. got)
	end
	check(Rows("@zz | q:uncommon+ | count")[1].name == L["%s results"]:format(3), "| q:uncommon+ | count")
	check(A.ParseStep("zzz:x").bad and A.ParseStep("lvl:abc").bad and A.ParseStep("frob").bad, "what is neither still says so")
	local st = A.ParseStep("standing:friendly+")
	check(st.test and st.test(5) and st.test(7) and not st.test(4), "| standing:friendly+: that standing and better")
	check(E.Explain("@zz | q:rare|epic"):find("q:rare|epic", 1, true) ~= nil, "explained as typed: " .. tostring(E.Explain("@zz | q:rare|epic")))
end)

Run("filters that change as you walk, by every name", function()
	local V = Scan.Volatile
	check(V("near:50") and V("within:50") and V("dist:50") and V("bonus:here") and V("biome:here"), "near:, its other names, bonus:here")
	check(V("is:ready") and V("is:offcooldown") and V("is:here") and V("is:nearby") and V("is:tracked") and V("is:untracked")
		and V("is:watched") and V("-is:tracked") and V("is:passive|ready"), "what was one still is")
	check(not V("bonus:haunted") and not V("is:boe") and not V("q:rare") and not V("in:here") and not V("#npcs"), "the others aren't")
	Mode(false)
	local rows, me = {}, 0
	for i = 0, 9 do rows[i + 1] = { name = "Kobold " .. i, key = i, wcont = 1, wx = i * 100, wy = 0 } end
	Lists({ zz = rows })
	ns.Integrations.Here = function() return { cont = 1, x = me, y = 0 } end
	ns.Integrations.RowYards = function(e, h) return math.abs(e.wx - h.x) end
	for _, k in ipairs({ "near", "within", "dist" }) do
		me = 0
		check(Names(UI:Search("@zz " .. k .. ":150 ko")) == "Kobold 0,Kobold 1", k .. ":150 where you stand")
		me = 800
		check(Names(UI:Search("@zz " .. k .. ":150 kob")) == "Kobold 7,Kobold 8,Kobold 9", k .. ":150 a letter more, after walking: "
			.. Names(UI:Search("@zz " .. k .. ":150 kob")))
	end
end)

Run("an everyday word's own test", function()
	Mode(true)
	-- a trainer's word takes one word's test away: the words after it keep theirs
	local function Read(text)
		local s = {}
		local q = Scan.Parse(s, text); Scan.ActionAndPlace(s, q); Scan.Prepare(s, q)
		return q
	end
	local q = Read("mining trainer shield")
	check(#(q.softs or {}) < #(q.softWords or {}), "(a test was taken out, its word stays)")
	local ok = true
	for i, w in ipairs(q.softWords or {}) do
		local spec = q.softTests and q.specOf[q.softTests[i]]
		if w == "shield" and spec ~= "type:shield" then ok = false end
	end
	check(ok, "shield is still type:shield's word")
	local adv = E.ToAdvanced("mining trainer shield")
	check(not adv:find("trainer|", 1, true) and adv:find("shield|type:shield", 1, true), "Alt+`: each word with its own filter: " .. adv)
end)

Run("the longest frame while the steps are worked out", function()
	Mode(false)
	local rows, other = {}, {}
	for i = 1, 4000 do rows[i] = { name = "Row " .. i, key = i, itemID = 890000 + i, count = i % 7, zone = "Zone " .. i % 40 } end
	for i = 1, 3000 do other[i] = { name = "Row " .. i, key = i, itemID = 890000 + i * 2 } end
	Lists({ zz = rows, yy = other })
	ns:GetEntries(ns.providers.zz); ns:GetEntries(ns.providers.yy)
	-- (a clock of instructions: 1000 of them are 0.1 ms, so a slice of 6 ms is 60,000)
	local ticks = 0
	coroutine.create = function(fn)
		local co = saved.create(fn)
		debug.sethook(co, function()
			ticks = ticks + 1
			if ticks > 20000 then error("INSTRUCTION LIMIT HIT", 2) end
		end, "", 1000)
		return co
	end
	_G.debugprofilestop = function() return ticks / 10 end
	local longest, slices = 0, 0
	UI.StepSearch = function(self, job)
		local at = ticks
		local a, b = saved.step(self, job)
		longest, slices = math.max(longest, ticks - at), slices + 1
		return a, b
	end
	local atOnce = 0 -- (rows whose zone is read outside the search's own coroutine: its first look, in one frame)
	A.FIELDS.zone.text = function(...)
		if not coroutine.running() then atOnce = atOnce + 1 end
		return saved.zoneText(...)
	end
	for _, line in ipairs({ "group by zone", "zone:\"Zone 7\"", "sum count by zone", "except @yy", "also @yy", "except @yy | group by zone" }) do
		longest, slices, atOnce, ticks = 0, 0, 0, 0
		UI.lastScan, UI.lastExtra = nil, nil
		A.OtherRows("", {}); ns.entriesGen = ns.entriesGen + 1 -- (nothing kept of an earlier comparison)
		local got = Rows("@zz | " .. line)
		check(longest <= 90, "| " .. line .. ": no frame far over its share (60 thousand instructions): " .. longest .. " in " .. slices .. " frames")
		check(atOnce <= A.FIRST_ROWS, "| " .. line .. ": the first look sums up no more than " .. A.FIRST_ROWS .. " rows: " .. atOnce)
		-- the same rows as all at once
		local parts = {}
		for part in (line .. " | "):gmatch("(.-)%s+|%s+") do parts[#parts + 1] = part end
		local spec = A.Parse(parts, "@zz")
		local want = A.Apply(spec, rows, spec.base)
		local same = #want == #got
		for i, e in ipairs(want) do same = same and got[i].name == e.name and got[i].detail == e.detail end
		if #parts == 1 and parts[1]:find("^%a+ @") then same = #want == #got end -- (rows listed: a search's own order)
		check(same and #got > 0, "| " .. line .. ": what it gives all at once: " .. #got .. " / " .. #want)
	end
end)

Run("what only Questie knows, and plain words that aren't a chain", function()
	local NAMES = { [1] = "Peacebloom", [2] = "Briarthorn", [3] = "Large Briarthorn", [4] = "Black Lotus", [5] = "Thorn of the Briar" }
	local reads = 0
	local DB = { ItemIds = function() return { 1, 2, 3, 4, 5 } end, QueryItemSingle = function(id, f)
		reads = reads + 1
		if f == "name" then return NAMES[id] end
	end }
	ns.QuestieData.DB = function() return DB end
	C_Item.GetItemNameByID = function(id) return NAMES[id] end
	F.ClearSold()
	Lists({ items = { { name = "Linen Cloth", key = 9, itemID = 9, activate = function() end } },
		questie = { { name = "Gathering Materials", key = 21, activate = function() end }, { name = "The Defias Brotherhood", key = 22, activate = function() end } },
		reputation = { { name = "Timbermaw Hold", key = 23, text = "reputation rep", activate = function() end } } })
	local function First(text) return UI:SearchText(text)[1] or {} end
	for _, easy in ipairs({ true, false }) do
		Mode(easy)
		local mode = easy and "Simple: " or "Advanced: "
		UI:SearchText("where to get black lotu")
		check(UI.pipeTrail and UI.pipeTrail:find("black lotu > sources", 1, true), mode .. "the one item with those words: its sources: " .. tostring(UI.pipeTrail))
		local r = UI:SearchText("where to get briarthor")
		check(r[1].name == L["%d names have \"%s\": pick one"]:format(2, "briarthor") and r[2].name == "Briarthorn" and r[3].name == "Large Briarthorn"
			and r[2].completion == P.Phrase("Briarthorn", "sources"), mode .. "several: pick one: " .. tostring(r[1].name) .. " / " .. tostring(r[2] and r[2].name))
		-- the name read out of a sentence is something else's: searched
		check(First("where do i get the defias brotherhood").name == "The Defias Brotherhood", mode .. "a quest asked for as an item: "
			.. tostring(First("where do i get the defias brotherhood").name))
		check(First("how do i get timbermaw rep").name == "Timbermaw Hold", mode .. "timbermaw rep: " .. tostring(First("how do i get timbermaw rep").name))
		-- nothing at all: said, not an empty list
		r = UI:SearchText("where to get zzqxv")
		check(#r == 1 and r[1].noActivate and r[1].name == L["Nothing called \"%s\" in your bags, recipes, alts, AtlasLoot or Questie"]:format("zzqxv"),
			mode .. "nothing called that: said: " .. #r .. " " .. tostring(r[1] and r[1].name))
	end
	Mode(true)
	UI:Open("where do i get the defias brotherhood"); FlushAll()
	check(not E.ToAdvanced("where do i get the defias brotherhood"):find(">", 1, true), "Alt+`: what was searched, no chain that finds nothing: "
		.. E.ToAdvanced("where do i get the defias brotherhood"))
	UI:HideNow(); FlushAll()
	-- a quest whose whole name ends as a phrase does
	ns.Integrations.IsName = function(t) return ns.Lower(t) == "gathering materials" end
	check(P.Canonical("Gathering Materials") == nil and P.Canonical("linen materials") == "linen > mats", "Gathering Materials: the quest's name")
	check(First("gathering materials").name == "Gathering Materials", "...and found")
	-- a typed chain still says it
	local r = P.Search("zzqxv > sources")
	check(#r == 1 and r[1].name:find("zzqxv", 1, true), "a > chain with no start says so")
	-- the names are read ahead, a slice a frame; what's left at once when asked sooner
	F.ClearSold()
	local each, done, n
	ns.Integrations.RunSliced = function(_, k, e, d) n, each, done = k, e, d end
	F.WarmItemNames()
	check(n == 5 and each and done, "read ahead: every item, in slices")
	reads = 0
	each(1); each(2)
	check(reads == 2 and F.QuestieItemIds("black lotus")[1] == 4 and reads == 5, "asked half way: the rest read then, none twice: " .. reads)
	each(3); done()
	check(reads == 5 and F.QuestieItemIds("peacebloom")[1] == 1, "...and the read-ahead left with nothing to do")
	each = nil
	F.WarmItemNames()
	check(each == nil, "read once a session")
	-- Questie's items not in yet: asked again, not taken for none
	local idsWas = DB.ItemIds
	F.ClearSold()
	DB.ItemIds = function() return {} end
	check(#F.QuestieItemIds("peacebloom") == 0, "(nothing yet)")
	DB.ItemIds = idsWas
	check(F.QuestieItemIds("peacebloom")[1] == 1, "...then there")
end)
