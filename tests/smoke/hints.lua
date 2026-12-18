-- The prompt's "try:" hints for the newer features (1.10.12, the player: "give them some enhancements with all the new
-- features and capabilities now ... context bound (mostly) by what is valuable to the current player character"):
-- each made only for a character it's of use to, urgent (offered more often) when there's something to do now.
local T = ...
local ns, check = T.ns, T.check
local E, L = ns.Easy, ns.L

io.write("[hints: the newer features, made for the character]\n")

local LB, SK, QI, MB, BN = ns.Lockboxes, ns.Skyborne, ns.QuestItems, ns.MinimapButtons, ns.Bonus
local was = { knows = LB.KnowsPick, skill = LB.Skill, count = C_Item.GetItemCount, sky = SK.IsSkyborne, mine = SK.Mine,
	bless = SK.Blessing, unneeded = QI.Unneeded, buttons = MB.Buttons, area = BN.KnownArea, free = C_Container.GetContainerNumFreeSlots,
	leyline = ns.providers.leyline, crate = ns.providers.crate, items = ns.providers.items and rawget(ns.providers.items, "_entries"),
	on = ns.Auctionator.On, missing = ns.Integrations.AddonMissing, resolve = ns.ResolveProvider }

local function Hints(advanced)
	local by = {}
	for _, x in ipairs(E.PersonalTagged(advanced)) do by[x[1]] = x end
	return by
end
local function Find(by, start)
	for text, x in pairs(by) do if text:sub(1, #start) == start then return x end end
end

-- a rogue at Lockpicking 140 carrying two Iron Lockboxes (70); a Horde Skyborne whose blessing is off; a crate the bags
-- fill; three quest items no longer needed in nearly full bags; five minimap buttons shown; gear with an area bonus
LB.KnowsPick = function() return true end
LB.Skill = function() return 140, 140, 300 end
local held = { [4634] = 2 }
C_Item.GetItemCount = function(id) return held[id] or 0 end
SK.IsSkyborne = function() return true end
SK.Mine = function() return { conv = true } end
SK.Blessing = function() return nil end
ns.providers.leyline = { id = "leyline" }
ns.providers.crate = { id = "crate", _entries = { { kind = "crate", fillable = true } } }
local items = { { kind = "items", itemID = 1 }, { kind = "items", itemID = 2 }, { kind = "items", itemID = 3 }, { kind = "items", itemID = 4 } }
if ns.providers.items then ns.providers.items._entries = items end
QI.Unneeded = function(e) return e.itemID ~= 4 end
C_Container.GetContainerNumFreeSlots = function() return 0, 0 end
MB.Buttons = function() local t = {} for i = 1, 5 do t[i] = { shown = true } end return t end
BN.KnownArea = function(e) return e.itemID == 4 end
-- (OneForAll and Questie here; the lists named by @: the stand-ins above)
ns.Integrations.AddonMissing = function() return false end
ns.ResolveProvider = function(self, w) return ns.providers[w] or was.resolve(self, w) end

local ok, err = pcall(function()
	local s = Hints(false)
	local box = Find(s, "lockboxes i can open")
	check(box and box.todo and box[1]:find(L["%d in your bags"]:format(2), 1, true), "a box you can open: urgent, how many: " .. tostring(box and box[1]))
	check(s["nearest convergence"] and s["nearest convergence"].todo and s["nearest convergence"][3] == "field",
		"a Horde Skyborne, blessing off: nearest convergence, urgent, out in the world")
	check(s["crates i can fill"] and s["crates i can fill"].todo, "a crate your bags fill: urgent")
	local qi = Find(s, "quest items i no longer need")
	check(qi and qi.todo and qi[1]:find(L["%d items"]:format(3), 1, true), "3 quest items no longer needed, bags full: urgent: " .. tostring(qi and qi[1]))
	check(Find(s, "hide all minimap buttons") and s["gear with a bonus here"], "5 minimap buttons; area gear: gear with a bonus here")
	local a = Hints(true)
	check(a["@lockbox is:carried is:openable"] and a["@leyline sort:distance"] and a["@crate is:fillable"] and a["@minimap"]
		and a["@item bonus:here"] and (a["@item @bank is:unneeded"] or a["@item is:unneeded"]), "Advanced mode's, the same")

	-- the other side of each: nothing to do now, or not this character's
	held = {}
	SK.Blessing = function() return 1800, true end
	ns.providers.crate._entries = { { kind = "crate" } }
	ns.Auctionator.On = function() return true end
	C_Container.GetContainerNumFreeSlots = function() return 10, 0 end
	MB.Buttons = function() return { { shown = true }, { shown = false } } end
	s = Hints(false)
	check(s["lockpicking skill ups"] and not Find(s, "lockboxes i can open"), "none carried: what levels Lockpicking")
	check(s["nearest convergence"] and not s["nearest convergence"].todo, "blessed: still offered, not urgent")
	check(s["cheapest crate for favor"] and not s["crates i can fill"], "none to fill, prices there: the cheapest for Favor")
	check(not Find(s, "quest items i no longer need").todo and not Find(s, "hide all minimap buttons"), "bags with room: not urgent; few buttons: none")
	-- (review) a quiver's room isn't room for loot: bag type 0 only, as the junk check counts (the bag's type was dropped:
	-- `C and f()` keeps one value)
	C_Container.GetContainerNumFreeSlots = function(bag) if bag == 4 then return 20, 1 end return 0, 0 end
	s = Hints(false)
	check(Find(s, "quest items i no longer need").todo, "full bags beside an empty quiver: urgent")
	C_Container.GetContainerNumFreeSlots = function() return 10, 0 end
	LB.KnowsPick = function() return false end
	SK.IsSkyborne = function() return false end
	ns.providers.crate = nil
	QI.Unneeded = function() return false end
	s = Hints(false)
	check(not s["lockpicking skill ups"] and not s["nearest convergence"] and not s["cheapest crate for favor"]
		and not Find(s, "quest items i no longer need"), "not a rogue, not Skyborne, no OneForAll, nothing left over: none of them")

	-- (1.13.14) the 1.13.x features: statistics moved since login, ready quests that level you, spells with no key,
	-- a broken macro, another character's keybinds
	local ST, QX, K, MA, KC = ns.Statistics, ns.QuestXP, ns.Keybinds, ns.Macros, ns.KeybindCopy
	local w2 = { start = ST.Start, sum = QX.Sum, nokey = K.NoKey, cheap = MA.Cheap, why = MA.Why, others = KC.Others,
		stats = ns.providers.statistics and rawget(ns.providers.statistics, "_entries"),
		spells = ns.providers.spells and rawget(ns.providers.spells, "_entries"),
		macros = ns.providers.macros and rawget(ns.providers.macros, "_entries"), level = _G.UnitLevel }
	_G.UnitLevel = function() return 30 end
	ST.Start = function() return { at = 0, v = {} } end
	if ns.providers.statistics then ns.providers.statistics._entries = { { kind = "statistics", change = 3 } } end
	QX.Sum = function() return { ready = 2, readyXP = 5000, all = 3, allXP = 6000, need = 3000, next = 31 } end
	K.NoKey = function(e) return e.kind == "spells" end
	if ns.providers.spells then ns.providers.spells._entries = { { kind = "spells", name = "Frostbolt" } } end
	MA.Cheap = function() return true end
	MA.Why = function() return "line 1" end
	if ns.providers.macros then ns.providers.macros._entries = { { kind = "macros", name = "M" } } end
	KC.Others = function() return { { "g", "Lilo Pally", {} } } end
	s = Hints(false)
	check(s["todays stats"] and s["best xp quests"] and s["will my quests level me"] and s["will my quests level me"].todo
		and s["spells on my bars without a key"] and s["broken macros"] and not s["broken macros"].todo and s["copy keybinds from lilo pally"],
		"the 1.13.x features' hints, urgent when the quests level you")
	a = Hints(true)
	-- (@questie's needs Questie's list, not set up here)
	check(a["@statistic is:changed sort:change"] and a["@quest sort:xp"] and a["@spell is:nokey sort:list"]
		and a["@macro is:broken sort:list"], "Advanced mode's, the same: " .. (function() local t = {} for k in pairs(a) do t[#t + 1] = k end table.sort(t) return table.concat(t, " | ") end)())
	ST.Start = function() return nil end
	QX.Sum = function() return { ready = 0, readyXP = 0, all = 1, allXP = 100 } end
	K.NoKey = function() return false end
	MA.Cheap = function() return false end
	KC.Others = function() return {} end
	s = Hints(false)
	check(not s["todays stats"] and not s["will my quests level me"] and not s["spells on my bars without a key"] and not s["broken macros"]
		and not Find(s, "copy keybinds from"), "nothing moved, none ready, all keyed, macros not cheap to judge, no other character: none")
	ST.Start, QX.Sum, K.NoKey, MA.Cheap, MA.Why, KC.Others, _G.UnitLevel = w2.start, w2.sum, w2.nokey, w2.cheap, w2.why, w2.others, w2.level
	if ns.providers.statistics then ns.providers.statistics._entries = w2.stats end
	if ns.providers.spells then ns.providers.spells._entries = w2.spells end
	if ns.providers.macros then ns.providers.macros._entries = w2.macros end
end)
LB.KnowsPick, LB.Skill, C_Item.GetItemCount, SK.IsSkyborne, SK.Mine, SK.Blessing = was.knows, was.skill, was.count, was.sky, was.mine, was.bless
QI.Unneeded, MB.Buttons, BN.KnownArea, C_Container.GetContainerNumFreeSlots = was.unneeded, was.buttons, was.area, was.free
ns.providers.leyline, ns.providers.crate, ns.Auctionator.On = was.leyline, was.crate, was.on
ns.Integrations.AddonMissing, ns.ResolveProvider = was.missing, was.resolve
if ns.providers.items then ns.providers.items._entries = was.items end
if not ok then check(false, "hints: " .. tostring(err)) end
