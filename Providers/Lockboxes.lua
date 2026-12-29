local ns = select(2, ...)
local L = ns.L

-- @lockbox: the items Pick Lock opens (lockboxes, junkboxes, the locked chests fished up), each with the Lockpicking it
-- needs, from the client's own tables (tests/gen_data.py locks: ItemSparse's lock, Lock's skill; docs/DATA_SOURCES.md),
-- and what that means at your skill now (1.10.1, the player's pick from the 2026-12-01 addon survey):
--   red     your Lockpicking is below it: it can't be picked yet
--   orange  a skill point every time; yellow often; green seldom; grey never (the gathering skills' rule, the lock's
--           skill +25, +50, +100: CMaNGOS Player::UpdateGatherSkill; a lock needing 1 counts as 5)
-- Your rank is the game's (C_SkillInfo.GetSkillLineInfoByID on Lockpicking's skill line); how many you carry, have in
-- your bank and your alts hold (@stored). Enter shows one you carry in your bags, else where to get it (its sources
-- chain); Shift+Enter picks the lock of one you carry (the game's press: Pick Lock cast on it), or opens it once it's
-- unlocked. is:openable, is:carried, is:skillup and is:orange... judge them; sort:need is by the skill needed.
--   "lockboxes i can open", "lockpicking skill ups", "my lockboxes", "lockpicking"   Simple mode's questions (LB.Question)

-- And @footlocker (1.16.10, the player's pick from the 2026-12-29 addon survey): the locked chests that stand in the
-- world, a row a chest and zone with its nearest spot (QuestieDB's spawns), coloured the same way:
--   "where can i level lockpicking", "footlockers", "nearest footlocker", "footlockers in wetlands"   (FL.Question)

local Safe, Str, Num, Lower = ns.Safe, ns.Str, ns.Num, ns.Lower
local SEP = ns.DETAIL_SEP

local LB = {}
ns.Lockboxes = LB

-- generated: tests/gen_data.py locks (do not edit by hand)
-- 24 items; LockType 1 "Pick Lock", opened by spell 1804 "Pick Lock" of skill line 633 "Lockpicking"
LB.SKILL_LINE, LB.PICK_LOCK = 633, 1804
-- { item, Lockpicking needed }, in pairs, by the skill needed
LB.BOXES = {
	4632, 1, 6354, 1, 6712, 1, 7209, 1, 16882, 1, 208838, 1, 4633, 25, 4634, 70, 5046, 70, 6355, 70, 7869, 70,
	16883, 70, 4636, 125, 4637, 175, 13875, 175, 16884, 175, 227937, 175, 4638, 225, 5758, 225, 5759, 225, 5760,
	225, 13918, 250, 16885, 250, 12033, 275,
}
-- 30 chests of the world locked so: { object, Lockpicking needed }, in pairs, by the skill needed
LB.CHESTS = {
	3714, 1, 75295, 1, 123330, 1, 123331, 1, 123332, 1, 123333, 1, 178244, 1, 178245, 1, 178246, 1, 181665, 1,
	4095, 25, 74447, 25, 75296, 70, 105570, 70, 179486, 70, 179487, 70, 179488, 110, 179489, 110, 75297, 125,
	179490, 150, 179491, 150, 131978, 175, 179492, 175, 179493, 175, 179494, 200, 179496, 225, 179497, 225,
	153468, 250, 179498, 250, 153469, 275,
}
-- end of generated: locks

----------------------------------------------------------------------
-- Your skill, and what a lock means at it
----------------------------------------------------------------------

--- Your Lockpicking: its rank (what skill-ups count), the rank with gear's bonus (what opens a lock), its cap; nil when
--- this character has none (only rogues learn it).
local traced
function LB.Skill()
	local S = _G.C_SkillInfo
	local d = S and S.GetSkillLineInfoByID and Safe(S.GetSkillLineInfoByID, LB.SKILL_LINE)
	if type(d) == "table" then
		-- (SkillLineAttributes as the client's API documentation names them: rank, modifier, maxRank)
		local rank, max = Num(d.rank or d.skillRank), Num(d.maxRank or d.skillMaxRank)
		if rank and (rank > 0 or (max or 0) > 0) then
			return rank, rank + (Num(d.modifier or d.skillModifier) or 0), max
		end
		if not traced then
			traced = true
			local keys = {}
			for k in pairs(d) do keys[#keys + 1] = tostring(k) end
			table.sort(keys)
			ns:Trace("lockbox: GetSkillLineInfoByID(633) gave no rank; its fields: " .. table.concat(keys, ","))
		end
	end
	-- (else the Skills list's row for it, as the Skills tab reads it: Skills.lua)
	local p = ns.providers.skills
	for _, e in ipairs(p and ns:GetEntries(p) or {}) do
		if rawget(e, "key") == LB.SKILL_LINE and Num(rawget(e, "rank")) then
			local rank = Num(rawget(e, "rank"))
			return rank, rank + (Num(rawget(e, "bonus")) or 0), Num(rawget(e, "maxRank"))
		end
	end
	return nil
end

--- Does this character know Pick Lock?
function LB.KnowsPick()
	local known = _G.IsPlayerSpell or _G.IsSpellKnown
	return known ~= nil and Safe(known, LB.PICK_LOCK) == true
end

-- the colours, as the profession window draws a recipe's (Recipes.lua), red as the quest log's hardest
LB.HEX = { red = "|cffff2020", orange = "|cffff8040", yellow = "|cffffff00", green = "|cff40c040", grey = "|cff808080" }

--- A lock's colour at a skill: "red" (too hard yet), "orange", "yellow", "green", "grey"; nil when no skill is known.
--- `rank`: your Lockpicking without gear (skill-ups); `total`: with it (what opens the lock).
function LB.Colour(need, rank, total)
	if not (need and rank) then return nil end
	if (total or rank) < need then return "red" end
	local red = need == 1 and 5 or need -- (CMaNGOS: "stuff that starts at 1 should stop at 105 not 101")
	if rank < red + 25 then return "orange" end
	if rank < red + 50 then return "yellow" end
	if rank < red + 100 then return "green" end
	return "grey"
end

LB.SAID = {
	red = L["too hard for you yet"], orange = L["a skill point every time"], yellow = L["a skill point often"],
	green = L["a skill point seldom"], grey = L["no skill point any more"],
}

----------------------------------------------------------------------
-- Where you have them
----------------------------------------------------------------------

local function Count(id, bank)
	local f = (C_Item and C_Item.GetItemCount) or _G.GetItemCount
	local n = f and Num(Safe(f, id, bank))
	return n or 0
end

--- How many: in your bags, in your bank; with `alts`, your alts' too (@stored, when it knows the item: the tooltip's
--- alone, review 1.10.6: every row made read the whole of @stored once a box).
function LB.Counts(id, alts)
	local bags = Count(id)
	local bank = math.max(0, Count(id, true) - bags)
	if not alts then return bags, bank, 0 end
	local P = ns.Pipes
	local st = P and P.StoredByID and P.StoredByID()[id]
	local all = math.max(bags + bank, (st and Num(st.total)) or 0)
	return bags, bank, all - bags - bank
end

--- "3 in your bags, 2 with your alts", or nil: a tooltip's line (@supply's too, Consumables.lua).
function LB.HaveLine(id)
	local bags, bank, alts = LB.Counts(id, true)
	local have = {}
	if bags > 0 then have[#have + 1] = L["%d in your bags"]:format(bags) end
	if bank > 0 then have[#have + 1] = L["%d in your bank"]:format(bank) end
	if alts > 0 then have[#have + 1] = L["%d with your alts"]:format(alts) end
	return #have > 0 and table.concat(have, ", ") or nil
end

--- Where the first one you carry is: bag, slot; nil when you carry none.
function LB.Where(id)
	local B = ns.Bags
	local locs = B and B.Locations and B.Locations(id)
	local first = locs and locs[1]
	if first then return first[1], first[2] end
	return nil
end

--- Is the box in this bag slot still locked (its tooltip says "Locked", the game's own word)? nil when it can't tell.
function LB.Locked(bag, slot)
	local T = _G.C_TooltipInfo
	local data = T and T.GetBagItem and Safe(T.GetBagItem, bag, slot)
	if type(data) ~= "table" or type(data.lines) ~= "table" then return nil end
	local word = ns.GameText("LOCKED", "Locked")
	for _, line in ipairs(data.lines) do
		if Str(line.leftText) == word then return true end
	end
	return false
end

----------------------------------------------------------------------
-- The rows
----------------------------------------------------------------------

local nameWait = ns.NameWait("lockbox")
LB.names = nameWait -- (tests)

--- Shift+Enter's press: Pick Lock cast on the first one you carry, or that one opened once it's unlocked; nil when
--- there's nothing for the game to do (none carried, no Pick Lock, the lock too hard: LB.WhyNot says why).
function LB.Macro(e)
	local bag, slot = LB.Where(e.itemID)
	if not bag then return nil end
	local use = ("/use %d %d"):format(bag, slot)
	if LB.Locked(bag, slot) == false then return use end
	if not LB.KnowsPick() then return nil end
	local _, total = LB.Skill()
	if not total or total < e.need then return nil end
	local spell = ns.SpellName(LB.PICK_LOCK)
	if not spell then return nil end
	return "/cast " .. spell .. "\n" .. use
end

--- Why Shift+Enter did nothing: said in chat (in a fight, none carried, no Pick Lock, the lock too hard).
function LB.WhyNot(e)
	local _, total = LB.Skill()
	local msg
	if InCombatLockdown and InCombatLockdown() then msg = L["Can't pick a lock from Terminal in combat."]
	elseif not LB.Where(e.itemID) then msg = L["You don't carry %s."]:format(tostring(e.name))
	elseif not LB.KnowsPick() then msg = L["You don't know Pick Lock (rogues learn it)."]
	elseif not total or total < e.need then msg = L["%s needs Lockpicking %d (yours: %d)."]:format(tostring(e.name), e.need, total or 0)
	else msg = L["Can't pick %s right now."]:format(tostring(e.name)) end
	ns:Print(msg)
end

-- Enter: the one you carry in your bags (the game's press opens them: Bags.Pressed), else where to get it
local function Show(e)
	local B = ns.Bags
	if B and B.ShowItem and B.ShowItem(e.itemID, e.link, e.name) then return end
	local UI, P = ns.UI, ns.Pipes
	-- (Simple mode's words, "where to get Iron Lockbox"; the chain in Advanced: P.Phrase, as the recipes' "where to learn")
	local line = P and P.Phrase and P.Phrase(tostring(e.name), "sources") or (tostring(e.name) .. " > sources")
	if UI and UI.WalkTo then UI:WalkTo(line, e) elseif UI and UI.SetQuery then UI:SetQuery(line, #line) end
end

LB.Show = Show -- (@supply's rows do the same: Consumables.lua)

local function Tooltip(e, t)
	t:AddLine(" ")
	t:AddLine(L["Lockpicking %d to open"]:format(e.need), 1, 0.82, 0)
	local rank, total = LB.Skill()
	if rank then
		local c = LB.Colour(e.need, rank, total)
		local yours = total ~= rank and L["Your Lockpicking: %d (%d with gear)"]:format(rank, total) or L["Your Lockpicking: %d"]:format(rank)
		t:AddLine(yours, 1, 1, 1)
		if c then t:AddLine(LB.HEX[c] .. LB.SAID[c] .. "|r") end
	else
		t:AddLine(L["You have no Lockpicking (rogues pick locks)"], 0.62, 0.62, 0.62)
	end
	local have = LB.HaveLine(e.itemID)
	if have then t:AddLine(have, 0.8, 0.8, 0.8) end
	t:AddLine(L["Locks from the game's own tables"], 0.5, 0.5, 0.5)
end

local ICON = "Interface\\Icons\\INV_Misc_Bag_10_Black"
local WORDS = "lockbox lock box junkbox locked chest lockpicking pick lock"

-- Shift+Enter's press, one for every row (Skills.lua's SKILL_SECURE, Crates.lua's CHATBOX)
local PICK = { macro = function(e) return LB.Macro(e) end }

--- @lockbox's rows: one an item, by the skill it needs; drawn in its colour at your skill now.
function LB.Rows()
	local out = {}
	local rank, total = LB.Skill()
	local boxes = LB.BOXES or {}
	local getIcon = C_Item and C_Item.GetItemIconByID
	for i = 1, #boxes - 1, 2 do
		local id, need = boxes[i], boxes[i + 1]
		local name = nameWait.Known(id)
		if name then
			local colour = LB.Colour(need, rank, total)
			local bags, bank = LB.Counts(id)
			local have = bags + bank
			local d = { L["Lockpicking %d"]:format(need) }
			if colour == "red" then d[#d + 1] = L["needs %d more"]:format(need - (total or 0)) end
			-- (counts as @bank's rows say them: "x2 · bank", Stored.lua)
			if bags > 0 then d[#d + 1] = "x" .. bags elseif bank > 0 then d[#d + 1] = "x" .. bank .. SEP .. L["bank"] end
			local row = {
				key = id, kind = "lockbox", name = name, _lname = Lower(name), itemID = id, link = "item:" .. id,
				icon = (getIcon and Safe(getIcon, id)) or ICON, need = need, order = i,
				colourNow = colour, color = colour and LB.HEX[colour] or nil, carried = bags > 0, have = have,
				openable = colour ~= nil and colour ~= "red",
				detail = table.concat(d, SEP),
				text = Lower(WORDS .. " " .. L["lockbox"] .. " " .. (colour or "")),
				tipMore = Tooltip,
				secondarySecure = PICK, secondaryIsOpen = ns.Never, secondary = LB.WhyNot,
			}
			-- (one you don't carry has no bags to press open: Enter walks to where to get it, the terminal kept up. Through
			-- Bags.Pressed its "nothing to press" read as "already open", hid the terminal, then walked in it: review)
			if bags > 0 then out[#out + 1] = ns.Bags.Pressed(row, Show)
			else row.activate, row.staysOpen = Show, true; out[#out + 1] = row end
		end
	end
	return out
end

ns:RegisterProvider("lockbox", {
	label = L["Lockbox"], color = "ffc08a5a",
	aliases = { "lockbox", "lockboxes", "lockpicking", "junkbox", "junkboxes", "lockpick" },
	namesOnly = true, -- (a search that doesn't name it: by the boxes' names only, Scan.NameMode)
	lazy = true,
	-- (a skill point, a box picked up, banked or opened)
	events = { "SKILL_LINES_CHANGED", "CHAT_MSG_SKILL", "BAG_UPDATE_DELAYED", "BANKFRAME_CLOSED" }, guard = 1,
	busy = nameWait.Busy,
	collect = LB.Rows,
})
if ns.QuestieData then ns.QuestieData.OnReady(function() ns:Changed("lockbox") end) end -- (its names, for those the game never sent)

----------------------------------------------------------------------
-- "lockboxes i can open", "lockpicking skill ups", "my lockboxes", "lockpicking"
----------------------------------------------------------------------

local BOX = { lockbox = true, lockboxes = true, junkbox = true, junkboxes = true, lockpicking = true, lockpick = true }
local CUE = { open = "open", opened = "open", pick = "open", picked = "open", unlock = "open", openable = "open",
	skillup = "up", skillups = "up", up = "up", ups = "up", level = "up", levelling = "up", leveling = "up", raise = "up",
	grind = "up", points = "up", point = "up", -- (not "train": "where to train lockpicking" is where to learn it)
	my = "mine", carry = "mine", carrying = "mine", bags = "mine", bag = "mine", have = "mine", got = "mine", inventory = "mine" }
local ASK = { i = true, im = true, ["do"] = true, the = true, a = true, an = true, to = true, where = true, are = true,
	is = true, what = true, which = true, show = true, list = true, me = true, of = true, ["for"] = true, ["in"] = true,
	at = true, can = true, could = true, all = true, any = true, skill = true, ["with"] = true, still = true, give = true,
	gives = true, that = true, how = true, many = true, need = true, needed = true, needs = true, lock = true, locks = true,
	box = true, boxes = true, locked = true, chests = true, chest = true, now = true }

--- The question: { open, up, mine, words (a box's name) }, or nil when the line isn't about lockboxes.
function LB.Question(text)
	if not ns.providers.lockbox then return nil end
	local t = ns.QuestionText(text)
	if not t then return nil end
	local about, q = false, { words = {} }
	local words = {}
	for w in t:gmatch("%S+") do words[#words + 1] = w end
	for i, w in ipairs(words) do
		-- ("lock boxes", "locked chests" said in two words)
		if BOX[w] or ((w == "lock" or w == "locked") and (words[i + 1] == "box" or words[i + 1] == "boxes")) then about = true end
		local c = CUE[w]
		if c then q[c] = true
		elseif not (BOX[w] or ASK[w]) then q.words[#q.words + 1] = w end
	end
	if not about then return nil end
	-- other words: only those naming a box ("heavy bronze lockbox lockpicking"), else not this question
	if #q.words > 0 then
		local any = false
		for _, e in ipairs(ns:GetEntries(ns.providers.lockbox)) do
			if ns.OneForAll and ns.OneForAll.Has(e, q.words) then any = true break end
		end
		if not any then return nil end
	end
	return q
end

--- The question as Advanced syntax: its answer and its Alt+` (a search question).
function LB.Line(q)
	q = q or {}
	local parts = { "@lockbox" }
	if q.mine then parts[#parts + 1] = "is:carried" end
	if q.up then parts[#parts + 1] = "is:skillup" elseif q.open then parts[#parts + 1] = "is:openable" end
	for _, w in ipairs(q.words or {}) do parts[#parts + 1] = w end
	parts[#parts + 1] = "sort:need"
	return table.concat(parts, " ") .. " "
end
LB.ToAdvanced = LB.Line

--- The footer: your Lockpicking, and how many of the boxes you could open.
function LB.Footer(q, rows)
	local rank, total = LB.Skill()
	if not rank then return L["You have no Lockpicking (rogues pick locks)"] end
	local open = 0
	for _, e in ipairs(rows or {}) do if rawget(e, "openable") then open = open + 1 end end
	local yours = total ~= rank and L["Your Lockpicking: %d (%d with gear)"]:format(rank, total) or L["Your Lockpicking: %d"]:format(rank)
	return yours .. SEP .. L["%d you can open"]:format(open)
end

function LB.None(q)
	q = q or {}
	local rank = LB.Skill()
	-- ("my lockboxes i can open": you carry some, none you can open; the open/skill-up texts say so)
	if q.mine then
		local any = false
		for _, e in ipairs(ns.providers.lockbox and ns:GetEntries(ns.providers.lockbox) or {}) do
			if rawget(e, "carried") then any = true break end
		end
		if not any or not (q.up or q.open) then return { ns.NoteRow(L["You carry no lockbox"]) } end
	end
	if not rank then return { ns.NoteRow(L["You have no Lockpicking (rogues pick locks)"]) } end
	if q.up then return { ns.NoteRow(L["No lockbox gives a skill point at Lockpicking %d"]:format(rank)) } end
	return { ns.NoteRow(L["No lockbox you can open yet"]) }
end

----------------------------------------------------------------------
-- The locked chests of the world: where a rogue levels Lockpicking (@footlocker, 1.16.10)
----------------------------------------------------------------------

local FL = {}
ns.Footlockers = FL
FL.SPOTS_SAID = 8 -- (a tooltip lists this many spots)

local function ChestTip(e, t)
	t:SetText(e.name, 1, 0.82, 0)
	t:AddLine(ns.Join(SEP, e.zone, #e.spots > 1 and L["%d spots"]:format(#e.spots) or nil), 1, 1, 1)
	t:AddLine(L["Lockpicking %d to open"]:format(e.need), 1, 1, 1)
	local rank, total = LB.Skill()
	if rank then
		local c = LB.Colour(e.need, rank, total)
		t:AddLine(total ~= rank and L["Your Lockpicking: %d (%d with gear)"]:format(rank, total) or L["Your Lockpicking: %d"]:format(rank), 1, 1, 1)
		if c then t:AddLine(LB.HEX[c] .. LB.SAID[c] .. "|r") end
	else
		t:AddLine(L["You have no Lockpicking (rogues pick locks)"], 0.62, 0.62, 0.62)
	end
	local at = {}
	for i = 1, math.min(#e.spots, FL.SPOTS_SAID) do at[i] = ("%.1f, %.1f"):format(e.spots[i][1], e.spots[i][2]) end
	t:AddLine(table.concat(at, "   ") .. (#e.spots > #at and " ..." or ""), 0.8, 0.8, 0.8, true)
	ns.KeyHints(t, ns.Maps.KeysHint(), 0.6, 0.6, 0.6, true)
end

--- @footlocker's rows: one a kind of chest (its name and the skill it needs) and zone, at its spot nearest to you, else
--- the first; by the skill needed, then the zone with the most of them.
function FL.Rows()
	local I, QD = ns.Integrations, ns.QuestieData
	local DB = QD and QD.DB and QD.DB()
	local out = {}
	if not (I and I._ and I._.EachSpot and QD.Ready() and DB and DB.QueryObjectSingle) then return out end
	local here = I.Here and I.Here() or nil
	local rank, total = LB.Skill()
	local by = {}
	for i = 1, #LB.CHESTS - 1, 2 do
		local id, need = LB.CHESTS[i], LB.CHESTS[i + 1]
		local name
		I._.EachSpot(Safe(DB.QueryObjectSingle, id, "spawns"), function(cont, x, y, ui, c)
			name = name or Str(Safe(DB.QueryObjectSingle, id, "name")) or L["Footlocker"]
			local key = need .. ":" .. name .. ":" .. ui
			local row = by[key]
			local d = here and x and cont == here.cont and math.sqrt((x - here.x) ^ 2 + (y - here.y) ^ 2) or nil
			if not row then
				local colour, zone = LB.Colour(need, rank, total), I.ZoneName(ui)
				row = { key = key, kind = "footlocker", name = name, _lname = Lower(name), zone = zone, ui = ui, need = need, spots = {},
					icon = ICON, colourNow = colour, color = colour and LB.HEX[colour] or nil,
					openable = colour ~= nil and colour ~= "red", tooltip = ChestTip, generic = false, pinName = name }
				by[key] = row
				out[#out + 1] = row
			end
			row.spots[#row.spots + 1] = { c[1], c[2] }
			if not row.px or (d and (not row.d or d < row.d)) then
				row.px, row.py, row.wcont, row.wx, row.wy, row.d = c[1], c[2], cont, x, y, d
			end
		end, true)
	end
	table.sort(out, function(a, b)
		if a.need ~= b.need then return a.need < b.need end
		if #a.spots ~= #b.spots then return #a.spots > #b.spots end
		return a.key < b.key
	end)
	for i, e in ipairs(out) do
		e.order = i
		e.distNote = ns.Join(SEP, L["Lockpicking %d"]:format(e.need), e.colourNow == "red" and L["needs %d more"]:format(e.need - (total or 0)) or nil,
			e.zone, #e.spots > 1 and L["%d spots"]:format(#e.spots) or nil)
		e.detail = e.distNote
		e.text = Lower("footlocker footlockers strongbox locked chest lockpicking " .. (e.zone or "") .. " " .. (e.zone or ""):gsub("'", ""))
		out[i] = I.SpotRow(e)
	end
	return out
end

ns:RegisterProvider("footlocker", {
	label = L["Footlocker"], color = "ffb0a070",
	aliases = { "footlocker", "footlockers" },
	namesOnly = true, lazy = true, refreshOnOpen = 60, -- (the nearest spot is where you were)
	events = { "SKILL_LINES_CHANGED", "CHAT_MSG_SKILL" }, guard = 1,
	collect = FL.Rows,
})
if ns.QuestieData then ns.QuestieData.OnReady(function() ns:Changed("footlocker") end) end

local CHEST = { footlocker = true, footlockers = true, strongbox = true, strongboxes = true }
local SKILL = { lockpicking = true, lockpick = true, lockpicks = true, locks = true, lock = true }
local LEARN = { level = true, levelling = true, leveling = true, skill = "skill", skillup = true, skillups = true, raise = true, practice = true,
	practise = true, grind = true, farm = true, up = true, increase = true, improve = true }
local OPEN = { open = true, pick = true, unlock = true, openable = true }
-- (where: "how do i level lockpicking" is answered by the places; "lockpicking spots" says it alone)
local WHERE = { where = true, how = true, way = true, ways = true, place = "place", places = "place", spot = "place", spots = "place", zone = "place", zones = "place", route = "place" }
local NEAR = { nearest = true, closest = true, nearby = true, near = true }
local FILL = {}
for w in ([[where what which is are the a an my me i im can could do should to go at in on of for with now best fastest quickest
	all list show find there any good next chests chest need needs much from that]]):gmatch("%S+") do FILL[w] = true end

--- The question: { level (where to level), near, words (a chest's or a zone's name) }, or nil.
function FL.Question(text)
	if not ns.providers.footlocker then return nil end
	local t = ns.QuestionText(text)
	if not t then return nil end
	local q, about, skill, learn, where = { words = {} }, false, false, false, false
	for w in t:gmatch("%S+") do
		if WHERE[w] then where = where == "place" and where or WHERE[w]
		elseif CHEST[w] then about = true
		elseif SKILL[w] then skill = true
		elseif LEARN[w] then learn = learn == true or LEARN[w]
		elseif OPEN[w] then q.open = true
		elseif w:find("^%d+$") then -- ("where to level lockpicking 80": your skill is known)
		elseif NEAR[w] then q.near = true
		elseif not FILL[w] then q.words[#q.words + 1] = w end
	end
	-- ("where can i level lockpicking"; "lockpicking skill ups" alone is the lockboxes', Lockboxes.lua)
	if not about and not (skill and where and (learn or where == "place")) then return nil end
	-- ("what skill do footlockers need": asked of the chests, not a place to level)
	q.level = not q.open and (learn == true or (not about and (learn or where) and true)) or nil
	if #q.words > 0 then
		local any = false
		for _, e in ipairs(ns:GetEntries(ns.providers.footlocker)) do
			if ns.OneForAll and ns.OneForAll.Has(e, q.words) then any = true break end
		end
		if not any then return nil end
	end
	return q
end

--- Its Advanced line: to level, the ones giving skill at your Lockpicking (green too: between two kinds there's nothing
--- better), the hardest, the surest point, first.
function FL.Line(q)
	q = q or {}
	local parts = { "@footlocker" }
	if q.open then parts[#parts + 1] = "is:openable" elseif q.level and LB.Skill() then parts[#parts + 1] = "is:skillup|green" end
	for _, w in ipairs(q.words or {}) do parts[#parts + 1] = w end
	parts[#parts + 1] = q.near and "sort:distance" or q.level and LB.Skill() and "sort:-need" or "sort:need"
	return table.concat(parts, " ") .. " "
end
FL.Footer = LB.Footer

--- None giving a point now: the next one to come, else that there's none.
function FL.None(q)
	local rows = ns:GetEntries(ns.providers.footlocker)
	local QD = ns.QuestieData
	if #rows == 0 and QD and not QD.Ready() and (QD.HasQuestie() or QD.Lib()) then return { ns.NoteRow(L["Questie's data is still loading"]) } end
	if #rows == 0 then return { ns.NoteRow(L["Needs Questie: it knows where the footlockers are"]) } end
	local rank, total = LB.Skill()
	if q and q.open and not rank then return { ns.NoteRow(L["You have no Lockpicking (rogues pick locks)"]) } end
	if not (q and q.level and rank) then return { ns.NoteRow(L["Nothing has that. Check the spelling, or try other words."]) } end
	local out = { ns.NoteRow(L["No footlocker gives a skill point at Lockpicking %d"]:format(rank)) }
	local need
	for _, e in ipairs(rows) do
		if e.need > (total or rank) and (not need or e.need == need) then need = e.need; out[#out + 1] = e end
	end
	return out
end
