-- @lockbox (1.10.1, the player's pick from the 2026-12-01 addon survey): the items Pick Lock opens, from the client's
-- tables (tests/gen_data.py locks), each drawn in its colour at your Lockpicking (CMaNGOS' gathering rule), how many you
-- have, Enter showing it in your bags, Shift+Enter picking its lock (or opening it); is:openable, is:carried, is:skillup;
-- "lockboxes i can open", "lockpicking skill ups", "my lockboxes" (Providers/Lockboxes.lua).
local T = ...
local ns, check = T.ns, T.check
local LB, F, L = ns.Lockboxes, ns.Filters, ns.L

io.write("[lockbox: the items Pick Lock opens, at your Lockpicking]\n")

do -- the data: from the client's tables, by the skill needed
	local n, sorted, last = 0, true, 0
	local boxes = LB.BOXES
	for i = 1, #boxes - 1, 2 do
		n = n + 1
		if boxes[i + 1] < last then sorted = false end
		last = boxes[i + 1]
	end
	check(LB.SKILL_LINE == 633 and LB.PICK_LOCK == 1804 and n >= 20 and sorted and last <= 300,
		"Lockpicking's skill line, Pick Lock, the boxes by skill (none past 300): " .. n)
end

do -- the colours: the gathering skills' rule (CMaNGOS Player::UpdateGatherSkill)
	local C = LB.Colour
	check(C(125, 100, 100) == "red" and C(125, 120, 130) == "orange", "below the lock: red; gear's bonus opens it (the rank still counts skill-ups)")
	check(C(125, 125, 125) == "orange" and C(125, 149, 149) == "orange" and C(125, 150, 150) == "yellow"
		and C(125, 174, 174) == "yellow" and C(125, 175, 175) == "green" and C(125, 224, 224) == "green" and C(125, 225, 225) == "grey",
		"orange to +25, yellow to +50, green to +100, then grey")
	check(C(1, 29, 29) == "orange" and C(1, 30, 30) == "yellow" and C(1, 104, 104) == "green" and C(1, 105, 105) == "grey",
		"a lock needing 1 counts as 5 (\"should stop at 105 not 101\")")
	check(C(125, nil, nil) == nil, "no Lockpicking: no colour")
end

-- the game as the tests have it: three boxes named, one carried (two in bag 0 slot 3, one more in the bank), Lockpicking 140
local NAMES = { [4632] = "Ornate Bronze Lockbox", [4633] = "Heavy Bronze Lockbox", [4634] = "Iron Lockbox",
	[4636] = "Strong Iron Lockbox", [4637] = "Steel Lockbox" }
local was = { name = C_Item.GetItemNameByID, count = C_Item.GetItemCount, skill = rawget(_G, "C_SkillInfo"), known = rawget(_G, "IsPlayerSpell"),
	locs = ns.Bags.Locations, tip = rawget(_G, "C_TooltipInfo"), spell = ns.SpellName, combat = _G.InCombatLockdown, print = ns.Print }
local skill = { rank = 140, modifier = 0, maxRank = 300 }
local locked = true
C_Item.GetItemNameByID = function(id) return NAMES[id] end
C_Item.GetItemCount = function(id, bank) if id == 4634 then return bank and 3 or 2 end return 0 end
_G.C_SkillInfo = { GetSkillLineInfoByID = function(id) if id == 633 and skill then return skill end end }
_G.IsPlayerSpell = function(id) return id == 1804 end
ns.Bags.Locations = function(id) if id == 4634 then return { { 0, 3 } } end return {} end
_G.C_TooltipInfo = { GetBagItem = function() return { lines = { { leftText = "Iron Lockbox" }, { leftText = locked and "Locked" or "Unique" } } } end }
ns.SpellName = function(id) return id == 1804 and "Pick Lock" or nil end
local said = {}
ns.Print = function(_, m) said[#said + 1] = m end

local function Rows()
	ns:Changed("lockbox")
	local out = {}
	for _, e in ipairs(ns:GetEntries(ns.providers.lockbox)) do out[e.itemID] = e end
	return out
end

do -- the rows
	local r = Rows()
	local iron, heavy, strong, steel = r[4634], r[4633], r[4636], r[4637]
	check(iron and heavy and strong and steel and r[4632] and not r[16882], "the boxes the game names (the rest wait for their names)")
	check(heavy.colourNow == "grey" and iron.colourNow == "green" and strong.colourNow == "orange" and steel.colourNow == "red",
		"at Lockpicking 140: Heavy Bronze (25) grey, Iron (70) green, Strong Iron (125) orange, Steel (175) red: "
		.. tostring(heavy.colourNow) .. tostring(iron.colourNow) .. tostring(strong.colourNow) .. tostring(steel.colourNow))
	check(iron.color == LB.HEX.green and iron.need == 70 and iron.carried and iron.have == 3 and iron.detail:find("x2", 1, true),
		"drawn in its colour, the skill it needs, carried: " .. tostring(iron.detail))
	check(steel.detail:find(L["needs %d more"]:format(35), 1, true) and not steel.openable and strong.openable, "too hard: how much more it needs: " .. steel.detail)
	local function Pass(word)
		local f = F.Parse(word)
		local out = {}
		for _, id in ipairs({ 4632, 4633, 4634, 4636, 4637 }) do if f and F.Pass(r[id], { f }) then out[#out + 1] = id end end
		return table.concat(out, ",")
	end
	check(Pass("is:openable") == "4632,4633,4634,4636" and Pass("is:carried") == "4634" and Pass("is:skillup") == "4636"
		and Pass("is:red") == "4637" and Pass("is:grey") == "4632,4633" and Pass("is:orange") == "4636",
		"is:openable, is:carried, is:skillup, is:red, is:grey, is:orange: " .. Pass("is:openable") .. " / " .. Pass("is:skillup"))
	local tip = { lines = {} }
	function tip:AddLine(s) self.lines[#self.lines + 1] = s end
	iron.tipMore(iron, tip)
	local text = table.concat(tip.lines, "\n")
	check(text:find(L["Lockpicking %d to open"]:format(70), 1, true) and text:find(L["Your Lockpicking: %d"]:format(140), 1, true)
		and text:find(L["a skill point seldom"], 1, true) and text:find(L["%d in your bank"]:format(1), 1, true),
		"its tooltip: the skill, yours, the chance of a point, where yours are: " .. text)
	local enter, shift = ns.Easy.Verbs(iron)
	local enter2, shift2 = ns.Easy.Verbs(steel)
	check(enter == L["show in bags"] and shift == L["pick the lock / open"] and enter2 == L["where to get it"] and shift2 == nil,
		"verbs: carried, shown in bags and picked; not carried, where to get it: " .. tostring(enter) .. " / " .. tostring(enter2))
end

do -- (review 1.10.6) the rows don't read @stored (every alt's items) once a box: the tooltip alone does
	local P, calls = ns.Pipes, 0
	local sb = P.StoredByID
	P.StoredByID = function() calls = calls + 1 return {} end
	local r = Rows()
	local after = calls
	local tip = { lines = {} }
	function tip:AddLine(s) self.lines[#self.lines + 1] = s end
	r[4634].tipMore(r[4634], tip)
	P.StoredByID = sb
	check(after == 0 and calls == 1, "@stored read by the tooltip only: " .. after .. " / " .. calls)
end

do -- Shift+Enter: the game's press
	local r = Rows()
	check(LB.Macro(r[4634]) == "/cast Pick Lock\n/use 0 3", "locked, Pick Lock known, skill enough: cast on its slot: " .. tostring(LB.Macro(r[4634])))
	locked = false
	check(LB.Macro(r[4634]) == "/use 0 3", "unlocked: opened")
	locked = true
	check(LB.Macro(r[4637]) == nil, "one you don't carry: nothing pressed")
	_G.IsPlayerSpell = function() return false end
	check(LB.Macro(r[4634]) == nil, "no Pick Lock: nothing pressed")
	r[4634].secondary(r[4634])
	check(said[#said] == L["You don't know Pick Lock (rogues learn it)."], "and why said: " .. tostring(said[#said]))
	_G.IsPlayerSpell = function(id) return id == 1804 end
	skill.rank = 60
	r = Rows()
	check(LB.Macro(r[4634]) == nil and r[4634].colourNow == "red", "the lock too hard: nothing pressed")
	r[4634].secondary(r[4634])
	check(said[#said] == L["%s needs Lockpicking %d (yours: %d)."]:format("Iron Lockbox", 70, 60), "and why: " .. tostring(said[#said]))
	skill.rank = 140
end

do -- (1.10.8) Enter on a box you don't carry: where to get it, in Simple mode's words (no "> sources" in the prompt)
	local r = Rows()
	local walked
	local walk = ns.UI.WalkTo
	ns.UI.WalkTo = function(_, text) walked = text end
	local easy = ns.db.easyMode
	ns.db.easyMode = true
	r[4637].activate(r[4637])
	local simple = walked
	ns.db.easyMode = false
	r[4637].activate(r[4637])
	ns.db.easyMode, ns.UI.WalkTo = easy, walk
	check(simple == "where to get Steel Lockbox" and walked == "Steel Lockbox > sources", "Simple: " .. tostring(simple) .. " / Advanced: " .. tostring(walked))
	check(ns.Easy.KindNoun("lockbox") == L["lockboxes"], "explained: \"lockboxes\" (not the label)")
end

do -- (review) Enter through the terminal on a box you don't carry: the terminal stays up, walked to where to get it
	-- (it went through Bags.Pressed: "nothing to press" read as "already open", the terminal hid, then walked in it)
	local UI, FlushAll = T.UI, T.FlushAll
	local r = Rows()
	check(r[4637].secure == nil and r[4637].staysOpen and r[4634].secure == ns.Bags.SECURE,
		"not carried: no bag press, stays open; carried: the bags' press")
	local walked
	local walk = ns.UI.WalkTo
	ns.UI.WalkTo = function(self, text, e) walked = text; return walk(self, text, e) end
	UI:Open("@lockbox steel")
	FlushAll()
	local first = UI.Results()[1]
	UI:Activate(1)
	FlushAll()
	local shown = UI:IsShown()
	ns.UI.WalkTo = walk
	if UI:IsShown() then UI:Hide() end
	FlushAll()
	check(first and first.itemID == 4637 and shown and walked == "Steel Lockbox > sources",
		"shown after Enter, walked to its sources: " .. tostring(shown) .. " / " .. tostring(walked))
end

do -- the questions
	local Q = function(s) return LB.Question(s) end
	check(LB.Line(Q("lockboxes i can open")) == "@lockbox is:openable sort:need ", "lockboxes i can open: " .. tostring(LB.Line(Q("lockboxes i can open"))))
	check(LB.Line(Q("lockpicking skill ups")) == "@lockbox is:skillup sort:need ", "lockpicking skill ups")
	check(LB.Line(Q("my lockboxes")) == "@lockbox is:carried sort:need ", "my lockboxes")
	check(LB.Line(Q("lockpicking")) == "@lockbox sort:need ", "lockpicking alone: every box")
	check(LB.Line(Q("heavy bronze lockbox lockpicking")) == "@lockbox heavy bronze sort:need ", "a box by name")
	check(Q("where to train lockpicking") == nil, "where to train lockpicking: where to learn it, not the boxes")
	check(Q("what lock is on the door") == nil and Q("lockbox xyzzy") == nil and Q("pick up") == nil,
		"not about lockboxes, or words naming none: not this question")
	local r = Rows()
	local rows = {}
	for _, e in pairs(r) do rows[#rows + 1] = e end
	check(LB.Footer({}, rows) == L["Your Lockpicking: %d"]:format(140) .. ns.DETAIL_SEP .. L["%d you can open"]:format(4), "the footer: " .. LB.Footer({}, rows))
	skill = nil
	check(LB.Footer({}, rows) == L["You have no Lockpicking (rogues pick locks)"] and LB.None({})[1].name == L["You have no Lockpicking (rogues pick locks)"],
		"no Lockpicking: said")
	check(LB.None({ mine = true })[1].name == L["You carry no lockbox"], "none carried: said")
	-- (1.10.11) "my lockboxes i can open": you carry one, none you can open: that's what's said
	skill = { rank = 60, modifier = 0, maxRank = 300 }
	Rows()
	check(LB.None({ mine = true, open = true })[1].name == L["No lockbox you can open yet"], "carried, none openable: said so, not \"you carry none\"")
	skill = nil
end

C_Item.GetItemNameByID, C_Item.GetItemCount, ns.Bags.Locations, ns.SpellName, ns.Print = was.name, was.count, was.locs, was.spell, was.print
_G.C_SkillInfo, _G.IsPlayerSpell, _G.C_TooltipInfo = was.skill, was.known, was.tip
ns:Changed("lockbox")

-- @footlocker (1.16.10): the world's locked chests, a row a chest and zone at its spot nearest to you, coloured as the
-- boxes; "where can i level lockpicking"
do
	local FL, QD, I, UI = ns.Footlockers, ns.QuestieData, ns.Integrations, T.UI
	local ids = {}
	for i = 1, #LB.CHESTS - 1, 2 do ids[LB.CHESTS[i]] = LB.CHESTS[i + 1] end
	check(ids[179486] == 70 and ids[179488] == 110 and ids[179498] == 250 and not ids[129127], "the chests and their skill; none that's a quest's")
	local keep = { db = QD.DB, ready = QD.Ready, each = I._.EachSpot, here = I.Here, zone = I.ZoneName, skill = rawget(_G, "C_SkillInfo"), easy = ns.db.easyMode,
		print = ns.Print }
	local NAME = { [179486] = "Battered Footlocker", [179488] = "Battered Footlocker", [179498] = "Scarlet Footlocker", [178244] = "Practice Lockbox" }
	-- (map 11: two spots, the second nearer; map 25: one)
	local AT = { [179486] = { { 11, 20, 20, 1000 }, { 11, 60, 60, 100 }, { 25, 40, 40, 5000 } }, [179488] = { { 25, 41, 41, 5100 } }, [179498] = { { 22, 80, 30, 9000 } },
		[178244] = { { 49, 50, 40, 3000 } } }
	local ready = true
	QD.Ready = function() return ready end
	QD.DB = function() return { QueryObjectSingle = function(id, f) if f == "name" then return NAME[id] end return AT[id] end } end
	I._.EachSpot = function(spawns, fn) for _, s in ipairs(spawns or {}) do fn(0, s[4], 0, s[1], { s[2], s[3] }) end end
	I.Here = function() return { cont = 0, x = 0, y = 0, ui = 11 } end
	I.ZoneName = function(ui) return ({ [11] = "Wetlands", [25] = "Hillsbrad Foothills", [22] = "Western Plaguelands", [49] = "Redridge Mountains" })[ui] end
	local rank = 80
	_G.C_SkillInfo = { GetSkillLineInfoByID = function() return rank and { rank = rank, modifier = 0, maxRank = 300 } or nil end }
	local function Names(line)
		ns:Changed("footlocker")
		UI.lastScan = nil
		local out = {}
		for _, e in ipairs(UI:Search(line)) do out[#out + 1] = tostring(e.name):match("^%S+") .. " " .. tostring(e.zone and e.zone:match("^%S+")) end
		return table.concat(out, ", "), UI:Search(line)
	end
	for _, easy in ipairs({ true, false }) do
		ns.db.easyMode = easy
		local got, rows = Names("where can i level lockpicking")
		check(got == "Battered Wetlands, Battered Hillsbrad, Practice Redridge", "at 80: what gives a point, the hardest first: " .. got)
		check(rows[1] and #rows[1].spots == 2 and rows[1].px == 60 and rows[1].detail:find(L["%d spots"]:format(2), 1, true) and rows[1].color == LB.HEX.orange,
			"one row a zone, at the nearer of its two spots: " .. tostring(rows[1] and rows[1].detail))
		rank = 300
		got = Names("where can i level lockpicking")
		check(got == "Scarlet Western", "at 300 only Scarlet is left (green): " .. got)
		rank = 350
		_, rows = Names("where can i level lockpicking")
		check(rows[1] and rows[1].name == L["No footlocker gives a skill point at Lockpicking %d"]:format(350), "none: said: " .. tostring(rows[1] and rows[1].name))
		rank = 80
		check(Names("footlockers in hillsbrad") == "Battered Hillsbrad, Battered Hillsbrad", "a zone's, by the skill: " .. Names("footlockers in hillsbrad"))
		check(Names("nearest footlocker"):find("^Battered Wetlands"), "the nearest first: " .. Names("nearest footlocker"))
	end
	local function Line(s) local q = FL.Question(s) return q and FL.Line(q) or "none" end
	for s, want in pairs({
		["footlockers i can open"] = "@footlocker is:openable sort:need ", ["which footlockers can i pick"] = "@footlocker is:openable sort:need ",
		["what skill do footlockers need"] = "@footlocker sort:need ", ["how do i level lockpicking"] = "@footlocker is:skillup|green sort:-need ",
		["best way to level lockpicking"] = "@footlocker is:skillup|green sort:-need ", ["lockpicking spots"] = "@footlocker is:skillup|green sort:-need ",
		["where to level lockpicking 80"] = "@footlocker is:skillup|green sort:-need ", ["how do i pick locks"] = "none", ["how does lockpicking work"] = "none",
	}) do check(Line(s) == want, s .. ": " .. Line(s)) end
	rank = nil
	check(select(1, Names("where can i level lockpicking")):find("Scarlet", 1, true), "no rogue: every one listed")
	check(FL.Question("lockpicking skill ups") == nil and FL.Question("where to train lockpicking") == nil and FL.Question("where should i level") == nil,
		"the lockboxes', the trainer's and the zones' questions stay theirs")
	-- its tooltip, Enter and Shift+Enter: the map and the pin, as any spot's
	local e = FL.Rows()[2]
	local tip = { lines = {} }
	function tip:SetText(s) self.lines[1] = s end
	function tip:AddLine(s) self.lines[#self.lines + 1] = s end
	e.tooltip(e, tip)
	check(table.concat(tip.lines, "\n"):find("20.0, 20.0   60.0, 60.0", 1, true) and e.secure == ns.Maps.SECURE and e.secondary == I.PinObject, "its spots in the tooltip; Enter the map: "
		.. table.concat(tip.lines, " / "))
	-- Questie not ready: nothing kept, said
	ready = false
	local has = QD.HasQuestie
	QD.HasQuestie = function() return true end
	local _, rows = Names("footlockers")
	check(rows[1] and rows[1].name == L["Questie's data is still loading"], "Questie still starting: said: " .. tostring(rows[1] and rows[1].name))
	QD.HasQuestie = function() return false end
	local lib = QD.Lib
	QD.Lib = function() return nil end
	_, rows = Names("footlockers")
	QD.HasQuestie, QD.Lib = has, lib
	check(rows[1] and rows[1].name == L["Needs Questie: it knows where the footlockers are"], "without Questie: said")
	QD.DB, QD.Ready, I._.EachSpot, I.Here, I.ZoneName, _G.C_SkillInfo, ns.db.easyMode = keep.db, keep.ready, keep.each, keep.here, keep.zone, keep.skill, keep.easy
	ns:Changed("footlocker")
	UI.lastScan = nil
end
