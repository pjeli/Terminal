-- @rotation (1.16.16, the player's ask): what each damage spec casts first, kept by hand from Wowhead's guides; its spells
-- from the client's data; "fury warrior rotation", "frost mage aoe rotation"; part:, build:, spec: (Providers/Rotations.lua).
local T = ...
local ns, UI, check = T.ns, T.UI, T.check
local RO, F, L, CS = ns.Rotations, ns.Filters, ns.L, ns.ClassSpells
io.write("[rotations: every damage spec's, in order]\n")

local was = { class = _G.UnitClass, name = C_Spell.GetSpellName, known = CS.Known, roles = F.MyRoles, tree = F.TalentTree, easy = ns.db.easyMode, show = ns.ShowText }

do -- the lists: each damage spec once with its usual way, each step a spell of the client's and words for when
	local usual, bad = {}, {}
	for _, l in ipairs(RO.LISTS) do
		local at = l.class .. " " .. l.spec .. " " .. (l.build or "main")
		if usual[at] then bad[#bad + 1] = at .. ": twice" end
		usual[at] = true
		if not (l.single and l.page and l.date:find("^20%d%d%-%d%d%-%d%d$")) then bad[#bad + 1] = at .. ": no list, page or date" end
		if l.build and not (RO.BUILDS[l.build] and RO.BUILD_ASK[l.build] and RO.Spell(RO.BUILDS[l.build])) then bad[#bad + 1] = at .. ": its build has no name" end
		local mine = false
		for _, r in ipairs(F.ROLES[l.class]) do if r[1] == l.spec then mine = true end end
		if not mine then bad[#bad + 1] = at .. ": not a spec of the class" end
		for _, part in ipairs(RO.PARTS) do
			for _, step in ipairs(l[part] or {}) do
				local name, conds = step:match("^([^|]+)|?(.*)$")
				if not RO.Spell(name) then bad[#bad + 1] = at .. ": no ids for " .. name end
				for c in conds:gmatch("[^|]+") do
					local ok, said = pcall(RO.When, c)
					if not ok or not said or said:find("%%[ds]") then bad[#bad + 1] = at .. ": " .. c end
					local named = c:match("^%a+ [%d ]*(%u.*)$")
					if named and not RO.Spell(named) then bad[#bad + 1] = at .. ": no ids for " .. named end
				end
			end
		end
	end
	check(#bad == 0, "every step has its spell and its words: " .. table.concat(bad, "; "))
	local n, none = 0, {}
	for class, list in pairs(F.ROLES) do
		for _, r in ipairs(list) do
			if usual[class .. " " .. r[1] .. " main"] then n = n + 1 else none[#none + 1] = r[1] end
		end
	end
	table.sort(none)
	check(n == 20 and table.concat(none, " ") == "bear discipline holy holy protection protection restoration restoration", "the 20 damage specs, no tank or healer: " .. n .. ", without: " .. table.concat(none, " "))
end

local class, known, tree, picked = "WARRIOR", {}, nil, nil
_G.UnitClass = function() return class, class, 1 end
C_Spell.GetSpellName = function(id) return id == 1680 and "Wirbelwind" or nil end
CS.Known = function(id) return known[id] == true end
F.MyRoles = function() return picked end
F.TalentTree = function() return tree end
local function Again() ns:Changed("rotation"); UI.lastScan = nil end
local function Steps(rows) -- (the rows less the headings over each part, and those)
	local out, heads = {}, {}
	for _, e in ipairs(rows) do if rawget(e, "heading") then heads[#heads + 1] = e else out[#out + 1] = e end end
	return out, heads
end
local function Ask(line)
	Again()
	local rows, note = ns.Questions.Answer(line)
	return Steps(type(rows) == "table" and rows or {}), note
end
local function First(rows) return rows[1] and tostring(rawget(rows[1], "classFile")) .. " " .. tostring(rawget(rows[1], "specName")) .. " " .. tostring(rawget(rows[1], "build")) .. " " .. #rows or "none" end
local function Lists(line, want) -- every row one list's, at least three of them
	local rows = Ask(line)
	local ok = #rows >= 1
	for _, e in ipairs(rows) do
		if rawget(e, "classFile") .. " " .. rawget(e, "specName") .. " " .. rawget(e, "build") ~= want then ok = false end
	end
	check(ok, line .. ": " .. want .. ", not " .. First(rows))
	return rows
end

local ok, err = pcall(function()
	-- the rows: in order, said by the game's name; what you lack marked, on your own class's only
	known[1680], known[78], known[284] = true, true, true
	local rows = Lists("fury warrior rotation", "WARRIOR fury main")
	local at = {}
	for i, e in ipairs(rows) do at[rawget(e, "part") .. rawget(e, "step")] = i end
	check(at.single1 == 1 and at.single11 == 11 and at.cooldown1 == 12 and at.aoe1 == 14, "one target, cooldowns, several targets, in order")
	local ww, bt, hs = rows[3], rows[5], rows[10]
	check(ww.name == "Wirbelwind" and rawget(ww, "shownName") == "3. Wirbelwind" and rawget(ww, "lacks") == nil and rawget(ww, "known") == true,
		"the game's own name, its place in the order: " .. tostring(rawget(ww, "shownName")))
	check(bt.name == "Bloodthirst" and rawget(bt, "lacks") == L["needs a talent"] and rawget(rows[1], "lacks") == L["not learned"], "what you lack")
	check(hs.spellID == 284 and hs.detail:find(L["above %d rage"]:format(65), 1, true), "the highest rank you have, when it's cast: " .. tostring(hs.detail))
	check(rawget(rows[14], "shownName") == "1. Battle Shout" and rows[14].detail:find(L["several targets"], 1, true) == 1 and rows[12].detail:find(L["cooldown"], 1, true) == 1, "each part said")
	do -- (1.16.23, the player: "could be a bit better organized") a heading over each part, the rows under it short
		Again()
		local all = UI:SearchText("fury warrior rotation")
		local _, heads = Steps(all)
		local said = {}
		for i, h in ipairs(heads) do said[i] = h.name end
		check(table.concat(said, "|") == table.concat({ L["One target"], L["Cooldowns"], L["Several targets"] }, "|") and all[1] == heads[1] and all[13] == heads[2] and all[16] == heads[3],
			"a heading over each part: " .. table.concat(said, "|"))
		local was, sel = UI.results, UI.sel
		UI.results, UI.sel = all, 1
		check(all[2].shownDetail(all[2]) == L["keep it up"] .. ns.DETAIL_SEP .. L["not learned"] or all[2].shownDetail(all[2]) == L["keep it up"], "a row under a heading doesn't say the part and spec again: " .. tostring(all[2].shownDetail(all[2])))
		local enter, shift = ns.Easy.Verbs(all[1])
		check(enter == L["Wowhead link"] and shift == nil, "a heading's keys: " .. tostring(enter) .. ", " .. tostring(shift))
		local lines = {}
		all[1].tooltip(all[1], { SetText = function(_, s) lines[#lines + 1] = s end, AddLine = function(_, s) lines[#lines + 1] = s end })
		check(lines[1] and lines[1]:find("Fury", 1, true) and #lines >= 3, "a heading's tooltip: " .. table.concat(lines, "|"))
		check(UI.RealCount(all) == #all - #heads, "the headings aren't counted")
		UI.results = { all[2] }
		check(all[2].shownDetail(all[2]) == nil, "no heading over it: its whole detail")
		UI.results, UI.sel = was, sel
		-- several specs: each heading says whose; another order: none
		local easy = ns.db.easyMode
		ns.db.easyMode = false; UI:EasyChanged(); Again()
		_, heads = Steps(UI:SearchText("@rotation class:mage part:aoe sort:list"))
		check(#heads == 3 and heads[1].name:find(L["Several targets"], 1, true) and heads[1].name ~= heads[2].name, "several specs: whose each is: " .. tostring(heads[1] and heads[1].name))
		_, heads = Steps(UI:SearchText("@rotation class:mage part:aoe sort:name"))
		check(#heads == 0, "sorted by name: no headings")
		ns.db.easyMode = easy; UI:EasyChanged(); Again()
		UI:Open("fury warrior rotation"); T.FlushAll()
		check((UI.status.text or ""):find(L["%s results"]:format(#all - 3), 1, true), "the footer counts the steps: " .. tostring(UI.status.text))
		UI:Hide(); T.FlushAll()
	end
	for _, e in ipairs((Ask("arcane mage rotation"))) do if rawget(e, "lacks") then check(false, "another class's spell isn't yours to lack") break end end

	-- whose: yours by .weights, then your talents, then the class's usual one; a healer's or tank's tree isn't one of these
	Lists("my rotation", "WARRIOR arms main")
	tree = "fury"; Lists("what is my dps rotation", "WARRIOR fury main")
	picked = { "arms" }; Lists("my rotation", "WARRIOR arms main")
	picked = { "protection" }; Lists("my rotation", "WARRIOR fury main") -- (a tank's: your talents' then)
	picked = { "custom" }; Lists("my rotation", "WARRIOR fury main") -- (weights of your own say no tree)
	picked, tree = nil, nil

	-- said in words
	Lists("rotation for shadow priest", "PRIEST shadow main")
	Lists("shadow priest priority", "PRIEST shadow main")
	Lists("how do i dps as a rogue", "ROGUE combat main")
	Lists("bm rotation", "HUNTER beastmastery main"); Lists("beast mastery hunter rotation", "HUNTER beastmastery main")
	Lists("frost rotation", "MAGE frost main"); Lists("ret pally rotation", "PALADIN retribution main")
	Lists("frostfire rotation", "MAGE fire frostfire"); Lists("shadow demonology rotation", "WARLOCK demonology shadowbolt")
	Lists("fire demo lock rotation", "WARLOCK demonology main"); Lists("cat druid rotation", "DRUID feral main")
	for _, l in ipairs(RO.LISTS) do -- (the footer's own words for a spec's other ways find them)
		if l.build then Lists(RO.BUILD_ASK[l.build], l.class .. " " .. l.spec .. " " .. l.build) end
	end
	Lists("fire warlock rotation", "WARLOCK destruction main"); Lists("destro ruin warlock rotation", "WARLOCK destruction main")
	Lists("shadow bolt warlock rotation", "WARLOCK affliction ruin"); Lists("demo ruin warlock rotation", "WARLOCK demonology main")
	Lists("melee hunter rotation", "HUNTER survival main"); Lists("melee weaving rotation", "HUNTER survival weaving")
	for line, want in pairs({ ["how to play fury warrior"] = "WARRIOR fury main", ["affliction warlock dps"] = "WARLOCK affliction main", ["warrior dps guide"] = "WARRIOR fury main",
		["what should i cast as a frost mage"] = "MAGE frost main", ["leveling rotation for rogues"] = "ROGUE combat main", ["my rotation at level 40"] = "WARRIOR fury main" }) do
		picked = { "fury" }; Lists(line, want); picked = nil
	end
	-- one part of it
	for line, want in pairs({ ["frost mage aoe rotation"] = "aoe", ["fire mage aoe"] = "aoe", ["mage aoe"] = "aoe", ["fury aoe"] = "aoe", ["rogue rotation on 3 targets"] = "aoe", ["fire mage opener"] = "before", ["enhancement shaman burst"] = "cooldown", ["combat rogue opener"] = "opener", ["arms warrior cooldowns"] = "cooldown",
		["feral rotation single target"] = "single" }) do
		local r = Ask(line)
		local good = #r > 0
		for _, e in ipairs(r) do good = good and rawget(e, "part") == want end
		check(good, line .. ": only " .. want .. ", " .. #r)
	end
	check(#(Ask("rotation for every spec")) > 250, "every spec's")
	-- nothing to say, said
	local r = Ask("holy paladin rotation")
	check(#r == 1 and r[1].name == L["Only the damage specs have a rotation here"], "a healer: " .. tostring(r[1] and r[1].name))
	r = Ask("tank rotation")
	check(#r == 1 and r[1].name == L["Only the damage specs have a rotation here"], "a tank: " .. tostring(r[1] and r[1].name))
	r = Ask("arcane mage rotation is:known")
	check(r[1] == nil or r[1].name ~= L["Only the damage specs have a rotation here"], "a filter that leaves nothing isn't a missing spec")
	r = Ask("assassination rogue aoe rotation")
	check(#r == 1 and r[1].name == L["Nothing of its own for several targets: as on one target"], "no list for several targets: " .. tostring(r[1] and r[1].name))
	-- not its lines
	for _, line in ipairs({ "rotation of the moon", "shadow priest", "priority mail", "fire mage bis", "cooldowns", "frost resistance", "fire aoe", "fury mage rotation", "druid spells", "mage guide", "frost mage", "play dead" }) do
		check(RO.Question(line) == nil, "not a rotation: " .. line)
	end
	-- the footer: whose, when the guide was written, the other way
	local _, note = Ask("fire mage rotation")
	check(tostring(note):find("2026-12-13", 1, true) and tostring(note):find("frostfire mage rotation", 1, true), "the footer: " .. tostring(note))

	-- only when asked for: a spell's name typed alone finds no step of it, in either mode
	for _, easy in ipairs({ true, false }) do
		ns.db.easyMode = easy; UI:EasyChanged(); Again()
		local found = 0
		for _, e in ipairs(UI:SearchText("frostbolt")) do if e.kind == "rotation" then found = found + 1 end end
		check(found == 0, "a plain search leaves the rotations out: " .. found)
	end

	-- the filters, and Enter
	ns.db.easyMode = false; UI:EasyChanged(); Again()
	local function Count(line) UI.lastScan = nil return #(Steps(UI:SearchText(line))) end
	check(Count("@rotation spec:bm part:cooldown") == 2 and Count("@rotation spec:beast_mastery part:cooldown") == 2 and Count("@rotation build:frostfire") == 8,
		"spec:, part:, build:: " .. Count("@rotation spec:bm part:cooldown") .. " " .. Count("@rotation build:frostfire"))
	check(Count("@rotation spec:elem") > 0 and Count("@rotation spec:fur") == Count("@rotation spec:fury"), "spec:'s start will do, as @bis's")
	known[133], known[25306] = true, true
	for _, e in ipairs(UI:SearchText("@rotation spec:arcane class:mage part:single")) do
		if e.name == "Fireball" then check(e.spellID == 133, "Fireball Rank 1 is that rank's: " .. tostring(e.spellID)) end
	end
	check(Count("@rotation spec:fury is:known") > 0 and Count("@rotation class:mage is:unknown") == 0, "is:known, is:unknown: your class's")
	local shown
	ns.ShowText = function(_, _, text) shown = text end
	rows = UI:SearchText("@rotation spec:bm part:cooldown")
	check(rawget(rows[1], "heading") and not rawget(rows[2], "heading"), "the heading first")
	rows[1].activate(rows[1])
	check(shown and shown:find("beast-mastery", 1, true), "Enter on a heading: the guide too: " .. tostring(shown))
	shown = nil
	rows[2].activate(rows[2])
	check(shown == "https://www.wowhead.com/forever/guide/classes/hunter/beast-mastery/rotation-cooldowns-pve-dps", "Enter: the guide: " .. tostring(shown))
end)
check(ok, "rotations: " .. tostring(err))

_G.UnitClass, C_Spell.GetSpellName, CS.Known, F.MyRoles, F.TalentTree, ns.ShowText = was.class, was.name, was.known, was.roles, was.tree, was.show
ns.db.easyMode = was.easy; UI:EasyChanged(); ns:Changed("rotation"); UI.lastScan = nil
T.FlushAll()
