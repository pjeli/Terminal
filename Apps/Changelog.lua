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
		v = "1.14.13", when = "in testing",
		items = {
			"The game's data is read from the current client: a beta-only Legacy challenge is no longer listed as to do, Duskwood no longer counts as a swamp for area bonuses, and @cvar lists each setting once.",
			"New: .selftest checks that the game gives Terminal everything it needs, for when something seems broken.",
			"\"Quests to drop\" says which quests really left your log, and names any the game kept.",
			"Enter on an addon (@addon) no longer opens another addon's minimap button: Atlas opened AtlasLoot.",
			"\"Instant spells\", \"spells with no cooldown\" and the like go by your spells' current numbers after a talent, a respec or a level.",
			"Statistics since login no longer count what the game sent late, and include your first seconds.",
			"Smoother: reputation searches no longer remake every reward after a kill, nor searches every keybind when an action bar changes.",
			"\"Where to get ...\" finds items only Questie knows, from part of their name, and lets you pick when several fit.",
			"A step after a | takes any filter: | q:rare+, | q:rare|epic, | is:boe, | -q:poor.",
			"Searching by quality knows an item's colour before the game has sent the item, \"not rare\" leaves out what it can't judge yet, and the footer says when item data is still missing.",
			"\"How do i get timbermaw rep\", or a quest like \"Gathering Materials\", is searched instead of ending at \"Nothing called ...\".",
			"Fixed: type:bow listed crossbows; within:, dist: and bonus:here didn't follow you as you typed on; grouping or summing a very long list held the game for a moment.",
			"Share: moving one item no longer sends your friends your whole list again, and a friend who logs out or crashes goes within two minutes, not thirty.",
			"Share: making, joining or inviting to a group says what you share there, your location too, and how to change it.",
			"Share: a declined invite stays quiet for ten minutes, and \".share settings invites off\" ignores them all.",
			"Console: grep, sed and awk read \\b and {2,3} right, and awk, sort and the other pipe commands no longer hold the game on long lists.",
			"Flight paths work in every language of the game: \"flight paths i don't know\" found none in French, German and others.",
			"When a search needs another addon, the footer names every one that would do, and says when the one you have can't be used.",
			"An AtlasLoot module that couldn't be read is said in .integrations and tried again at your next login, and drop chances are there right after login.",
			"When a new version of QuestieDB or OneForAll moves something Terminal reads, Terminal says what's unavailable instead of finding nothing.",
			"Fixed: \".forget\" with your own character's name dropped its mail and auctions. It never touches the character you're on now, and drops everything kept of an alt.",
			"\".theme reset\" resets the look only and keeps your other settings; the options panel's reset asks first.",
			"\".bind\" says what a key already does before taking it: run the line again to bind it anyway.",
			"\".report\" holds the errors Terminal caught, and never another player's name.",
			"\".help advanced\" and \".filters\" open in a window you can scroll.",
			"New players: Enter on the first hint starts the tour. A character with its own key bindings gets Terminal's key too, when it's free.",
			"New questions: \"how do i get to hyjal\" (its map, flight points and entrance) and \"vendor sells refreshing\" (the nearest vendors, with Questie).",
			"Many questions work in more wordings: \"what level does priest get fortitude\", \"what level for deadmines\", \"how much xp do i need\", \"how do i raise my rep with timbermaw\", \"where does <quest> start\".",
			"\"How many iron bars do i have\" counts them, singular or plural, and \"you don't carry ...\" is said only of real items.",
			"\"Raid quests\" lists quests for raids; \"my raid's quests\" is still your group's.",
			"\"Did you mean\" knows every question Terminal answers and catches slips in short words: \"free kyes\".",
			"A search that finds nothing no longer stutters while \"Did you mean\" looks for its suggestions.",
			"The first question about a faction's reputation or who gives a quest no longer stutters.",
			"With Attune or AtlasLoot installed, there is no more hitch in the first seconds after login while their data is read.",
		},
	},
	{
		v = "1.14.0", when = "released December 2026",
		items = {
			"Your statistics, as the Statistics tab of your character window counts them (@stat): \"how many times have i died\", \"how much gold have i looted\"; Enter points at the tab. And what moved since you logged in: \"today's stats\", \"what have i done today\" (\"Creatures killed: +212 since login\").",
			"A keybinding helper: \"free keys\" lists the keys nothing is bound to, Enter starts Quick Keybind Mode; \"what's on f\" says what F, Ctrl-F, Shift-F and Alt-F do; \"spells on my bars without a key\"; @keybind fireball finds the key Fireball's button is on.",
			"Copy keybinds from another character: \"copy keybinds from <name>\" lists what differs, Enter copies one, the top row all of them; \"undo keybind copy\" puts yours back.",
			"Broken macros: \"broken macros\" (@macro is:broken) lists the macros that cast or use something you don't know or don't have, each saying which line.",
			"Quests by the experience they give you: \"best xp quests\", \"my best xp quests\", \"quests that pay the most\" (sort:xp, sort:pays); \"will my quests level me\" adds up what your quest log gives against your next level.",
			"\".minimap hide always\" (or the setting \"Hide minimap buttons at login\") hides every minimap button after every login too; Questie's data is asked of QuestieDB by name, as its author asks.",
			"Fixed: the fixes of a review of everything new: statistics, copying keybinds without losing keys, \"best xp quests for my level\", broken macros with commas or pet spells, the minimap setting; the empty prompt's \"try:\" hints know the new features.",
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
