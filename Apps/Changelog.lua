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
		v = "1.16.23", when = "in testing",
		items = {
			"New: \"what should i cook for profit\" puts the best dish to cook from your recipes on top in gold, with what one and 20 of them bring. Your Legacy Tree's Master Chef and Bartering, the mats and the auction house's cut are counted; its tooltip has the whole sum and what more ranks would bring.",
			"\"What can i craft for profit\" and \"mats for ...\" know what vendors ask for thread, vials, flux and spices, and one overpriced auction no longer makes a craft look rich.",
			"\"Where to learn swords\" or \"who teaches staves\" lists the weapon masters who teach it, the nearest first.",
			"\"Fishing skill for feralas\" or \"what can i fish here\" says the skill a zone needs beside yours; \"where to fish stonescale eel\" says where it's caught.",
			"\"What can i buy with undermine reals\", Merchant's Favor or prize tickets lists it all, the cheapest first. Each row says the cost, in any search, and Sort has \"What it costs\".",
			"\"Onyxia abilities\", \"hyjal boss abilities\", \"who casts flame breath\": what the raid bosses cast (with OneForAll).",
			"\"Craftsman's writs\", \"writs i can craft\", \"cheapest writs\": what each Writ asks for and the cheapest way to have it, buying it or crafting it. Shift+Enter shows who takes it.",
			"\"My alts\", \"which alt has the most rested xp\" and \"argent dawn reputation\" (a faction you have not met: the quests that begin it) are answered.",
			"\"Where can i level lockpicking\", \"nearest footlocker\": the locked chests of the world that give you a skill point, and where they stand (with Questie).",
			"\"Camp features\", \"which camp feature gives crit\", \"what does the fish bowl do\": every camp feature and what it gives at your level, known or not. Enter on one you do not know shows where to learn it.",
			"\"Items that let me walk on water\", \"what cures poison\", \"items that teleport\", \"disguises\": items by what they do, with where each comes from. (New file: restart the game once.)",
			"\"Looks im missing from scarlet monastery\", \"missing transmog\", \"uncollected appearances in my bags\": gear whose look you have not collected yet and your class can. (New file: restart the game once.)",
			"Craftsmans Writs and lockboxes no longer come up empty the first time you look: names come from Questie until the game sends its own, and a list still waiting says so.",
			"Loot lists are complete sooner: WoW Forevers new dungeon items were left out until the server sent their names. They now show by Questies name until then.",
			"Damage rotations for every spec: \"my rotation\", \"fury warrior rotation\", \"frost mage aoe rotation\", \"combat rogue opener\". What to cast first and when, after Wowheads guides; Enter gives the guide. (New file: restart the game once.)",
			"Rotations: more ways to ask (mage aoe, how to play fury warrior), my rotation follows your talents when your weights are your own, and clearer demon steps for warlocks.",
			"Items by what they do: your side, your armor and your class only, your bank counted too, and more ways to ask. Missing looks: by boss, and lines like \"i need to look at my quests\" are left alone.",
			"Writs say how many they ask for in words and open the map on who takes them; camp features by any stat and tier; more ways to ask where to level lockpicking.",
			"Leaving a word out (\"boat -darkshore\") works on boats, camp features, footlockers and Writs; item names correct themselves as the game sends them.",
			"Plain searches a little faster.",
			"The loading wheel's tooltip no longer says the same thing twice.",
			"Rotations are listed in sections: before the pull, opener, one target, cooldowns, several targets, with shorter rows.",
		},
	},
	{
		v = "1.16.0", when = "released December 2026",
		items = {
			"New: \"best consumables\" lists the whole set to be prepared with for your spec: flask, elixirs, food, weapon stone and more, all counting together, with one or two others beside each. Only what gives you stats, and what can be had now.",
			"\"Cheap consumables\" picks the most for your money, with TradeSkillMaster or Auctionator. \"Best healing potion\", \"best agility food\" or \"cheap flask\" list one kind.",
			"\"Mats for thorium belt\" says what each mat costs and what the craft comes to. \"Mats for 5 thorium belts\" counts them together; \"raw mats for arcanite reaper\" goes down to the ore and herbs.",
			"\"Mats for enchant boots agility\" lists what an enchant takes, and \"what uses strange dust\" the enchants that take it. Find mats is in the right-click menu of enchants and crafted items.",
			"\"What can i craft for profit\" and \"cheapest boots enchant\" weigh the mats against auction house prices.",
			"\"Which alt can make thorium belt\" and \"what can my alts craft\" list your other characters' recipes.",
			"\"What quest needs wool cloth\" lists every quest that asks for an item, \"what quests does marshal dughan give\" an NPC's, \"what quest does an unsent letter start\" the one an item starts.",
			"\"What is in big-mouth clam\" lists what a clam, a lockbox or a chest can hold.",
			"Fixed: \"quest items i no longer need\" could name an item another quest still asks for.",
			"Fixed: \"who teaches fishing\" in Advanced mode showed an enchanting formula; \"legacy rewards\" and the PvP ranks' rewards were missing from their lists.",
		},
	},
	{
		v = "1.15.0", when = "released December 2026",
		items = {
			"New questions: \"how do i get to hyjal\" (its map, flight points and entrance) and \"vendor sells refreshing\" (the nearest vendors, with Questie).",
			"Many questions work in more wordings: \"what level does priest get fortitude\", \"what level for deadmines\", \"how much xp do i need\", \"how do i raise my rep with timbermaw\", \"where does <quest> start\".",
			"\"How many iron bars do i have\" counts them, singular or plural; \"where to get ...\" finds items only Questie knows from part of their name; \"raid quests\" lists quests for raids (\"my raid's quests\" is still your group's).",
			"\"Did you mean\" knows every question Terminal answers and catches slips in short words: \"free kyes\".",
			"A step after a | takes any filter: | q:rare+, | is:boe, | -q:poor. Searching by quality knows an item's colour sooner, and the footer says when item data is still missing.",
			"Smoother: no more hitch in the first seconds after login with Attune or AtlasLoot, nor at the first question about a reputation or a quest giver, nor when grouping a very long list.",
			"\"Quests to drop\" says which quests really left your log. Enter on an addon (@addon) no longer opens another addon's minimap button. \"Instant spells\" and the like follow your talents and level.",
			"The game's data is read from the current client: a beta-only Legacy challenge is no longer listed as to do, and Duskwood no longer counts as a swamp for area bonuses.",
			"Flight paths work in every language of the game: \"flight paths i don't know\" found none in French, German and others.",
			"Share: moving one item no longer sends your friends your whole list again, a friend who's gone leaves within two minutes, and making or joining a group says what you share there. \".share settings invites off\" ignores invites.",
			"When a search needs another addon, the footer names every one that would do; what a new version of AtlasLoot, QuestieDB or OneForAll moved is said, not quietly empty.",
			"New: .selftest checks that the game gives Terminal everything it needs, for when something seems broken. \".report\" holds the errors Terminal caught, and never another player's name.",
			"Fixed: \".forget\" with your own character's name dropped its mail and auctions; \".theme reset\" reset every setting, not just the look; \".bind\" took a key without saying what it did already; type:bow listed crossbows.",
			"New players: Enter on the first hint starts the tour. \".help advanced\" and \".filters\" open in a window you can scroll.",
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
