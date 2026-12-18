local ns = select(2, ...)
local L = ns.L

-- .changelog: what changed, newest first, in a window where the terminal sits (like .atop).
-- Arrows, Page Up/Down, Home/End and the mouse wheel scroll; Esc or ` closes. Only those keys are
-- taken: any other key still reaches the game. Choosing which keys pass on isn't allowed in combat,
-- so it doesn't open in combat and closes when combat starts.
--
-- Kept up to date with every change: the top entry is the version in testing (its v is the TOC's
-- version); a release gets its date. The newest four versions are kept.

local CL = {}
ns.Changelog = CL

CL.LOG = {
	{
		v = "1.13.14", when = "in testing",
		items = {
			"Copy keybinds from another character: \"copy keybinds from <name>\" lists what differs, Enter copies one, the top row all of them; \"undo keybind copy\" puts yours back. Each character's keybinds are kept from its next login.",
			"Broken macros: \"broken macros\", \"macros that don't work\" (@macro is:broken) list the macros that cast or use something you don't know or don't have, each row saying which line (\"line 2: Pyroblast isn't a spell you know or an item you have\").",
			"\"Will my quests level me?\": your quest log, the most experience first, and what they give together against your next level (\"Ready to turn in: 2 give 1,650 xp, 1,350 short of level 31 · Your quests: 3 give 5,100 xp, enough for level 31\").",
			"Your statistics since you logged in: \"today's stats\", \"stats this session\", \"what have i done today\" list what moved, the most first (\"Creatures killed: +212 since login\"); every statistic's row says it too.",
			"Quests by the experience they give you: \"best xp quests\" (the ones you can take now, the most first, each saying \"+3,450 xp\"), \"my best xp quests\", \"quests that pay the most\"; xp:>2000, sort:xp, pays:>1g, sort:pays.",
			"The empty prompt's \"try:\" hints know the new features: today's stats, best xp quests, will my quests level me, spells without a key, broken macros, copying keybinds; each only when it's of use to you.",
			"A keybinding helper: \"free keys\" (\"free ctrl keys\") lists the keys nothing is bound to, Enter starts Quick Keybind Mode; \"what's on f\" says what F, Ctrl-F, Shift-F and Alt-F do; \"spells on my bars without a key\". Action buttons' keybinds say what the button holds (\"Action Button 3: Fireball\"), so @keybind fireball finds its key.",
			"Your statistics, as the Statistics tab of your character window counts them (@stat): \"how many times have i died\", \"how much gold have i looted\", \"my statistics\"; each with its count, Enter points at the tab, Shift+Enter puts \"Total deaths: 42\" in the chat box.",
			"Hide the minimap buttons after every login too: \".minimap hide always\" (or the setting \"Hide minimap buttons at login\"); \".minimap show\" turns it off. Buttons their addon can't keep hidden (ItemSwap's, GlowingBars') no longer come back at each login.",
			"Questie's data is asked of QuestieDB the way its author asks addons to (by name, for the version Terminal is written for), ready for when QuestieDB stops sharing it the old way.",
			"Fixed (a review of everything since 1.13.0): statistics: Enter no longer closes the character window open on its first tab, finds a statistic further down the tab, numbers with thousands marks; \"since login\" counts from this login at once; \"how much gold do i have\" is your gold again, not a statistic; copying keybinds no longer loses keys moved between actions, leaves alone actions the other character doesn't have, and undo only goes back to this session's copy; \"open keybinds\" opens them again; \"best xp quests for my level\" lists quests you can take, not your log; sorting by experience is faster; broken macros: conditions with commas, an item name with a comma, your pet's spells, toys by id; the minimap setting hides them when turned on, never in a fight.",
		},
	},
	{
		v = "1.13.0", when = "released December 2026",
		items = {
			"Pre-raid BiS lists (@bis), OneForAll's, else AtlasLoot's: \"my bis\", \"bis i'm missing\", \"bis trinkets\", \"bis for fire mage\"; the picks first, then the alternatives; each item says its slot, where it drops and whether you have it. Your spec is the one picked in .weights, else your talents'; is:bis keeps any list's items on yours (\"@loot is:bis\").",
			"Gear by what it does, read from its tooltip: \"dodged or parried\" and weapon skills (stat:expertise, stat:daggerskill), procs (is:proc), Use: effects (is:onuse), run speed (is:speed), and the spell it improves: \"helm that improves renew\", \"gear that improves my spells\" (affects:renew, affects:mine).",
			"Pick which addon answers first where two can (.sources): BiS lists, AH prices, upgrades, item sets and Library Books; \".sources bis atlasloot\", \".sources prices auctionator\", \".sources reset\".",
			"With OneForAll: a boat's, zeppelin's or the tram's row says when it leaves or comes in, counting down (\"when does the next boat to auberdine leave\", @transport).",
			"Fixed: @guild lists your guild again; @loot no longer lists AtlasLoot's BiS lists as drops; and the fixes of a review of the whole addon: upgrades, questions with apostrophes, lockboxes, quest tracking, What's Training, mailboxes on other languages, Attune's percent, big .share snapshots, privacy in .report, faster @loot searches.",
		},
	},
	{
		v = "1.12.0", when = "released December 2026",
		items = {
			"\"Quest chain for <quest>\" shows the whole chain from any step: the quests before it and after it, each saying whether it's done, in your log, one you can take now, or what it waits for; how far you are and the best upgrade ahead. \"Quests before <quest>\" lists the ones before it alone.",
			"\"My quest chains\": where each quest in your log stands in its chain; Enter shows the whole chain.",
			"A recipe's tooltip shows the item it makes in a second tooltip below, in \"recipes i'm missing\" and on every row of \"where to learn ...\".",
			"\"Where to learn ...\" and \"where to get ...\" list a quest that rewards it before the random chests it's found in.",
			"A list's other names work typed in part too: @conv is @convergence (the Ley Lines and Convergences), as @ley already was.",
			"Fixed: a recipe's chests, quests and mobs no longer say \"always in stock\"; and the fixes of a review.",
		},
	},
	{
		v = "1.11.0", when = "released December 2026",
		items = {
			"Lockboxes: \"lockboxes i can open\", \"lockpicking skill ups\", \"my lockboxes\" (@lockbox): every box Pick Lock opens, the skill it needs and its colour at yours; Shift+Enter picks the lock of one you carry.",
			"\"Quest items i no longer need\": your bags' and bank's quest items whose every quest is done or shut to you (is:unneeded); hovering one you hold says whether it's still needed.",
			"With OneForAll: \"nearest leyline\", \"leylines in ashenvale\" (@leyline): where your faction's Skyborne read Ley Lines or feel Elemental Convergences, on the map, and how long your blessing lasts.",
			"With OneForAll: Waylaid Crates (@crate): what fills each and whether your bags do, \"cheapest crate for favor\", and \"plan for 1000 favor\" from its planner.",
			"\"Hide all minimap buttons\" (or .minimap hide): every addon's minimap button hidden by its own setting, so it stays hidden; \"show all minimap buttons\" brings them back.",
			"The empty prompt's \"try:\" hints know the new things, for your character: a rogue's lockboxes, a Skyborne's nearest leyline, crates you can fill, quest items you no longer need, a crowded minimap.",
			"Fixed: a mouse resting where the list opens no longer picks the row under it (Enter takes the first row until you move the mouse); and the fixes of a review.",
		},
	},
}

local Theme = ns.Theme
local Panel = ns.Panel
local W_MIN, H = 520, 420
local STEP = 40 -- pixels a line of scrolling moves

local frame, title, versionText, box, scroll, content, body, thumb, footer

local Text = Panel.Text
local Hex = Panel.Hex

--- The whole log as one text with colour codes: each version's number in the accent colour, when it
--- came dimmed, then its changes.
function CL.Text()
	local t = Theme.Get()
	local acc, dim, txt = Hex(t.accent), Hex(t.dim), Hex(t.text)
	local out = {}
	for i, entry in ipairs(CL.LOG) do
		if i > 1 then out[#out + 1] = "" end
		out[#out + 1] = ("|cff%s%s|r   |cff%s%s|r"):format(acc, entry.v, dim, entry.when or "")
		for _, item in ipairs(entry.items) do
			out[#out + 1] = ("|cff%s-|r |cff%s%s|r"):format(acc, txt, (item:gsub("|", "||")))
		end
	end
	return table.concat(out, "\n")
end

local sc -- (the scrolling box: Panel.Scroller)

--- Scroll to `to` pixels from the top (kept inside the text), and move the thumb.
function CL.ScrollTo(to) if sc then sc.ScrollTo(to) end end
function CL.Offset() return sc and sc.offset or 0 end

local KEYS -- (the scroller's, and Esc / ` close: made with it)

--- Its keys are kept; any other key goes on to the game.
function CL.KeyDown(self, key)
	local fn = KEYS and KEYS[ns.TickAs(key)] -- (the terminal's key, whichever: 0.65.1)
	if fn then fn() end
	Panel.Propagate(self, fn)
end

local function Build()
	if frame then return end
	frame = Panel.Build("TerminalChangelog", CL)
	frame:SetScript("OnKeyDown", function(self, key) CL.KeyDown(self, key) end)

	title, versionText = Panel.Header(frame)

	sc = Panel.Scroller(frame, -32, STEP)
	box, scroll, content, thumb = sc.box, sc.scroll, sc.content, sc.thumb
	KEYS = Panel.Keys(sc, { ESCAPE = function() CL.Close() end, ["`"] = function() CL.Close() end })
	body = Text(content, 12)
	body:SetPoint("TOPLEFT")
	body:SetWordWrap(true) -- (the one text that wraps)
	body:SetJustifyV("TOP")
	if body.SetSpacing then body:SetSpacing(3) end

	footer = Panel.Footer(frame, 10, L["Up/Down, PgUp/PgDn, mouse wheel scroll"] .. "  ·  " .. Panel.CLOSE)
	CL.frame = frame
end

local function Layout()
	local W = math.max(W_MIN, Theme.Get().width or 640)
	local t = Panel.Layout(frame, W, H)
	local br, bg, bb = Theme.RGB(t.border)
	box:SetBackdropBorderColor(br, bg, bb, 1)
	local ar, ag, ab = Theme.RGB(t.accent)
	thumb:SetColorTexture(ar, ag, ab, 0.8)
	local dr, dg, db = Theme.RGB(t.dim)
	footer:SetTextColor(dr, dg, db)
	versionText:SetTextColor(dr, dg, db)
	local version = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ns.name, "Version")
	title:SetText(Theme.FixColors(("|cff%s%s|r"):format(Hex(t.accent), L["changelog"])))
	versionText:SetText(ns.name .. " " .. tostring(version or CL.LOG[1].v))
	-- the text wraps at the box's width; the scroll child is as tall as it
	local width = W - 20 - 24
	body:SetWidth(width)
	body:SetText(Theme.FixColors(CL.Text()))
	content:SetWidth(width)
	local h = body:GetStringHeight()
	content:SetHeight(math.max(1, (type(h) == "number" and h or 0) + 6))
end

function CL.IsShown() return Panel.Shown(frame) end
function CL.Parts() return scroll, content, body end -- (tests)

function CL.Open()
	if not Panel.CanOpen(L["The changelog takes the arrow keys while open, which the game doesn't allow in combat."]) then return false end
	CL.NewsDone() -- (read: the empty prompt's "what's new" goes)
	Build()
	Layout()
	Panel.Opening(CL) -- (straight in, where the terminal was: it and the other panels go)
	frame:Show()
	CL.ScrollTo(0) -- the newest at the top
	return true
end

function CL.Close(why)
	Panel.Close(frame, why, L["Changelog"])
end

ns:RegisterCommand("changelog", {
	desc = L["What changed in Terminal, newest first (scroll back through the last few versions; Esc closes)"],
	aliases = { "changes", "news", "whatsnew" },
	run = function() CL.Open() end,
})

--- After an update: the first login on a new version says so, once, in one line: how many things the version's entry
--- lists and where to read them. A fresh install says nothing (its first open offers the tour). The version seen is
--- kept (db.versionSeen); one who used Terminal before that was kept (0.69 and before) counts as updating, so the
--- release that brings this says it too.
function CL.Announce()
	local db = ns.db
	local now = ns.version
	if type(db) ~= "table" or type(now) ~= "string" or now == "dev" then return false end
	local seen = db.versionSeen
	db.versionSeen = now
	if seen == now then return false end
	if seen == nil and not (db.tourOffered or (type(db.history) == "table" and #db.history > 0)) then return false end
	db.newsFor = now -- (the empty prompt says so too, until read: CL.NewsLine)
	local top = CL.LOG[1]
	local n = top and top.v == now and type(top.items) == "table" and #top.items or 0
	if n > 0 then
		ns:Print(L["Updated to %s: %d new things. .changelog shows them"]:format(now, n))
	else
		ns:Print(L["Updated to %s. .changelog shows what's new"]:format(now))
	end
	return true
end
--- (1.7.5) After an update the empty prompt says what's new, the first suggestion, until you open the changelog
--- (Enter on that empty prompt does, Shift+Right writes .changelog) or start typing in a prompt that showed it: the
--- chat line at login is easily lost among the game's and other addons'. Not on a fresh install (CL.Announce: the tour
--- comes first there). nil when there's nothing new to say.
function CL.NewsLine()
	local db = ns.db
	local now = ns.version
	if type(db) ~= "table" or type(now) ~= "string" or db.newsFor ~= now or db.newsSeen == now then return nil end
	return "try: .changelog (" .. L["what's new in %s"]:format(now) .. ")"
end
--- What's new read (the changelog opened) or passed over (typed over): not said again for this version.
function CL.NewsDone()
	local db = ns.db
	if type(db) == "table" and db.newsFor ~= nil then db.newsSeen = db.newsFor end
	if ns.Easy then ns.Easy.newsShown = nil end
end
do
	-- (a few seconds in: after the game's and other addons' login lines, not lost among them)
	local f = CreateFrame("Frame")
	f:RegisterEvent("PLAYER_LOGIN")
	f:SetScript("OnEvent", function(self)
		self:UnregisterAllEvents()
		if C_Timer and C_Timer.After then C_Timer.After(4, CL.Announce) else CL.Announce() end
	end)
end
