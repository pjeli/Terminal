local ns = select(2, ...)
local L = ns.L

-- Experience (@experience, @exp, @xp; Simple mode: "xp", under Character): your character's experience and rested
-- experience, read live, and your alts' as they were when you last played them. No bag addon records experience, so
-- Terminal keeps its own note per character (db.xpChars, by GUID): an alt shows up once you've logged in on it with
-- Terminal. An alt's rested experience is worked out from that note: it keeps filling while you're away, as the game
-- fills it (5% of a level per 8 hours resting in an inn or city, a quarter of that elsewhere, up to a level and a
-- half), marked "~" as the estimate it is. Alts your bag addon knows of (Syndicator, BagBrother: as @stored and the
-- gold list read them) that Terminal has no note of yet are listed too, saying to log in on them once.
--
--   Enter        every character's experience in chat (only you see it)
--   Shift+Enter  the row in the chat box ("Plamen Warr: level 23, 41% (rested 57%)"), to send

local X = {}
ns.Experience = X

local Safe, Num, Str = ns.Safe, ns.Num, ns.Str

X.RESTED_PER_HOUR = 0.05 / 8 -- (of a level, resting; a quarter of it elsewhere)
X.AWAY_SHARE = 0.25
X.RESTED_CAP = 1.5 -- (levels)

local Now = ns.Now

local function Chars() return ns.DbTable("xpChars") end

-- the cap as the game works it out (GameRulesUtil.GetEffectiveMaxLevelForPlayer: the lower of the expansion's cap and
-- this player's)
local function MaxLevel()
	local exp, player = Num(Safe(_G.GetMaxLevelForPlayerExpansion)), Num(Safe(_G.GetMaxPlayerLevel))
	if exp and player then return math.min(exp, player) end
	return exp or player or (_G.MAX_PLAYER_LEVEL or 60)
end

local MyKey = ns.PlayerGUID

--- Your character as it is now: { name, realm, class, level, xp, max, rested, resting, maxed, t }; nil when the game
--- won't say (secret values, no player yet).
function X.ReadMe()
	local level = Num(Safe(UnitLevel, "player"))
	if not level or level < 1 then return nil end
	local max = MaxLevel()
	local disabled = _G.IsXPUserDisabled and Safe(_G.IsXPUserDisabled) == true
	-- (the game's own word first: GetMaxLevelForPlayerExpansion may give the retail cap on WoW Forever)
	local atMax = _G.IsLevelAtEffectiveMaxLevel and Safe(_G.IsLevelAtEffectiveMaxLevel, level)
	local maxed = atMax == true or (max and level >= max) or false
	local xp, xpMax = Num(Safe(UnitXP, "player")), Num(Safe(UnitXPMax, "player"))
	if not xpMax or xpMax <= 0 then xp, xpMax = nil, nil end -- (0 at logout and early in a login: not an answer)
	local rested = Num(Safe(GetXPExhaustion)) or 0
	local realm = Str(Safe(GetRealmName))
	return {
		name = ns.CharacterName() or Str(Safe(UnitName, "player")) or L["You"], realm = realm,
		class = Str(select(2, Safe(UnitClass, "player"))), level = level,
		xp = (not maxed) and xp or nil, max = (not maxed) and xpMax or nil, rested = (not maxed) and rested or 0,
		resting = Safe(IsResting) == true, maxed = maxed, disabled = disabled or nil, t = Now(),
	}
end

--- Keeps a reading in the note: a whole one replaces it; one without experience (the game answers 0 at logout and
--- for a moment at login) only moves the time and the resting place on, keeping the last real numbers.
function X.Keep(chars, key, me)
	local old = chars[key]
	if me.maxed or me.max or type(old) ~= "table" or old.level ~= me.level then
		chars[key] = me
		return me
	end
	old.t, old.resting, old.name, old.realm, old.class = me.t, me.resting, me.name, me.realm, me.class
	return old
end

--- Writes down where your character is (on every experience change, and at logout: the time and the resting
--- place the estimate goes from).
function X.Record()
	local key, chars = MyKey(), Chars()
	if not (key and chars) then return nil end
	local me = X.ReadMe()
	if not me then return nil end
	me = X.Keep(chars, key, me)
	ns:Changed("experience")
	return me
end

--- An alt's rested experience now: its note's, plus what filled while away (capped); estimated = true when it grew.
function X.RestedNow(c, now)
	if c.maxed or not c.max or c.max <= 0 then return 0, false end
	local base = tonumber(c.rested) or 0
	local hours = math.max(0, ((now or Now()) - (c.t or 0)) / 3600)
	local rate = X.RESTED_PER_HOUR * (c.resting and 1 or X.AWAY_SHARE)
	local cap = c.max * X.RESTED_CAP
	local r = math.min(cap, base + c.max * rate * hours)
	if r < base then r = base end
	return math.floor(r), r > base + 0.5
end

----------------------------------------------------------------------
-- Rows
----------------------------------------------------------------------

local Thousands = ns.Thousands
local function Pct(a, b) return (b and b > 0) and math.floor(a / b * 100 + 0.5) or 0 end

local function Ago(t) return ns.Ago(Now() - (t or 0)) end -- (Util.lua: said as the loot and combat logs say it)

local list -- (the last collect's rows: Enter lists them all)

--- "level 23, 41% (rested 57%)", "level 60 (max)": what's sent and printed; `short`: the row's own ("Lv 23, 41%...").
local function Summary(e, plain, short)
	if e.unknown then return short and L["not noted yet: log in on it once"] or L["experience not noted yet (log in on it once)"] end
	if e.maxed then return (short and L["Lv %d (max)"] or L["level %d (max)"]):format(e.level) end
	local s = (short and L["Lv %d"] or L["level %d"]):format(e.level)
	if e.xpMax then s = s .. (", %d%%"):format(Pct(e.xp or 0, e.xpMax)) end
	if (e.rested or 0) > 0 and e.xpMax then -- (no experience read yet: no "rested 0%")
		s = s .. " " .. L["(%srested %d%%)"]:format(e.estimated and "~" or "", Pct(e.rested, e.xpMax))
	end
	if e.disabled and not plain then s = s .. " " .. L["(experience turned off)"] end
	return s
end

local function ShareText(e) return e.who .. ": " .. Summary(e, true) end

local function Lines()
	local out = {}
	for _, e in ipairs(list or {}) do
		out[#out + 1] = "  " .. (e.color or "") .. e.who .. (e.color and "|r" or "") .. (e.mine and (" " .. L["(you)"]) or "")
			.. ":  " .. Summary(e) .. ((not e.mine and e.seen) and ("  |cff9d9d9d(" .. Ago(e.seen) .. ")|r") or "")
	end
	return out
end

local function PrintAll() ns:Output(Lines()) end
local CHATBOX, ToChatBox = ns.ChatBoxPair(ShareText)

local function Tooltip(e, t)
	t:SetText(e.who, 1, 0.82, 0)
	if e.unknown then
		t:AddLine(L["Terminal hasn't seen this character's experience yet: log in on it once and it's noted."], 1, 1, 1, true)
		t:AddLine(L["(Known from your bag addon's records.)"], 0.6, 0.6, 0.6, true)
		return
	end
	t:AddLine(L["Level %d"]:format(e.level), 1, 1, 1)
	if e.maxed then
		t:AddLine(L["Max level"], 0.6, 0.6, 0.6)
	elseif e.xpMax then
		t:AddDoubleLine(L["Experience"], ("%s / %s (%d%%)"):format(Thousands(e.xp or 0), Thousands(e.xpMax), Pct(e.xp or 0, e.xpMax)), 1, 1, 1, 1, 1, 1)
		t:AddDoubleLine(L["To level"], Thousands(math.max(0, e.xpMax - (e.xp or 0))), 1, 1, 1, 1, 1, 1)
		t:AddDoubleLine(L["Rested"] .. (e.estimated and (" " .. L["(estimated)"]) or ""),
			("%s (%d%%)"):format(Thousands(e.rested or 0), Pct(e.rested or 0, e.xpMax)), 1, 1, 1, 0.4, 0.6, 1)
	end
	if e.resting then t:AddLine(e.mine and L["Resting now"] or L["Logged out resting (inn or city)"], 0.4, 0.6, 1) end
	if not e.mine then t:AddLine(L["Last played %s"]:format(Ago(e.seen)), 0.6, 0.6, 0.6) end
	ns.KeyHints(t, L["Enter: show every character in chat    Shift+Enter: put it in the chat box"], 0.6, 0.6, 0.6, true)
end

local ICON_ME, ICON_ALT = "Interface\\Icons\\Spell_Holy_SurgeOfLight", "Interface\\Icons\\INV_Misc_Book_09"

-- (a character's name alone: names are unique across WoW Forever's realms, and since its November 20, 2026 hotfix the
-- game gives no realm name; a "-Realm" kept from before would set alts apart from you)
local function Row(key, c, mine, now)
	local rested, estimated = c.rested or 0, false
	if not mine then rested, estimated = X.RestedNow(c, now) end
	local who = c.name or "?"
	local e = {
		key = key, name = who, who = who, mine = mine or nil, level = c.level, xp = c.xp,
		xpMax = (tonumber(c.max) or 0) > 0 and c.max or nil, -- (0: a note from before 0.43.23, read at logout)
		rested = rested, estimated = estimated or nil, maxed = c.maxed or nil, resting = c.resting or nil,
		disabled = c.disabled, seen = c.t,
		color = ns.ClassHex(c.class), icon = mine and ICON_ME or ICON_ALT,
		text = "experience exp xp level " .. (rested > 0 and "rested " or "") .. (mine and "you me mine" or "alt alts character"),
		tooltip = Tooltip, activate = PrintAll,
		secondary = ToChatBox, secondarySecure = CHATBOX, secondaryIsOpen = ns.ChatBoxNeverOpen, shareLink = ShareText,
	}
	local d = { Summary(e, false, true) }
	if mine then d[#d + 1] = "|cff9d9d9d" .. L["(you)"] .. "|r" else d[#d + 1] = "|cff9d9d9d" .. Ago(c.t) .. "|r" end
	e.detail = table.concat(d, ns.DETAIL_SEP)
	return e
end

--- A character's name to match by: lowercase, without a "-Realm" (or the bag addon's "-PvP" ruleset) after it, and its
--- first word. By the name alone: names are unique across WoW Forever's realms, and since its November 20, 2026 hotfix
--- the game gives no realm name (1.8.4). Two names are one character when they're the same, or when one of them has no
--- surname (a bag addon keeping the first name only) and the first words are the same: "Plamen Warr" and "Plamen Mage"
--- are two (1.8.7, review: matched by the first word, noting one hid the other).
local function Who(name)
	name = ns.Lower(tostring(name or ""))
	name = (name:match("^(.-)%-[^%-]*$") or name):gsub("^%s+", ""):gsub("%s+$", "")
	return name, (name:match("^(%S+)") or name)
end
--- A set of names (Who's), and whether `name` is one of them: by the whole name, or the first word when either side has
--- no surname.
local function Names(list)
	local set = { full = {}, first = {}, bare = {} }
	for n in pairs(list) do
		local full, first = Who(n)
		set.full[full], set.first[first] = true, true
		if full == first then set.bare[first] = true end
	end
	return set
end
local function InNames(set, name)
	local full, first = Who(name)
	return set.full[full] or set.bare[first] or (full == first and set.first[first]) or false
end
--- Alts forgotten with .forget <name>, by Who's whole name: not listed again as unnoted while the bag addon still knows
--- them; noted again once you log in on one. (Kept before 1.8.4 as "name|realm": read as the name. The old keys are
--- gathered first and moved after: a key added while walking the table broke the walk, and @xp listed nothing; 1.8.7.)
local function Forgotten()
	local db = ns.db
	if type(db) ~= "table" then return {} end
	if type(db.xpForgotten) ~= "table" then db.xpForgotten = {} end
	local f = db.xpForgotten
	local old
	for k in pairs(f) do
		if type(k) == "string" and k:find("|", 1, true) then old = old or {}; old[#old + 1] = k end
	end
	for _, k in ipairs(old or {}) do
		f[k] = nil
		local n = k:match("^(.-)|")
		if n and n ~= "" then f[n] = true end
	end
	return f
end

--- The bag addon's alts with no note of their experience (ns.Gold.Alts): { { who, class } }.
function X.Unnoted(chars, myKey)
	local G = ns.Gold
	local ok, alts = pcall(function() return G and G.Alts and G.Alts() end)
	if not ok or type(alts) ~= "table" then return {} end
	local names = {}
	for _, c in pairs(chars or {}) do
		if type(c) == "table" and c.name then names[c.name] = true end
	end
	local noted, gone = Names(names), Names(Forgotten())
	local out = {}
	for _, a in ipairs(alts) do
		if a.who and not InNames(noted, a.who) and not InNames(gone, a.who) then out[#out + 1] = a end
	end
	table.sort(out, function(x, y) return x.who < y.who end)
	return out
end

function X.Collect()
	local chars = Chars() or {}
	local myKey = MyKey()
	local me = X.ReadMe()
	local now = Now()
	local rows = {}
	if me then
		if myKey then me = X.Keep(chars, myKey, me) end -- (kept fresh while you play)
		-- (logged in on a forgotten one: noted again; a first name kept alone before 1.8.7 too)
		local f, full, first = Forgotten(), Who(me.name)
		f[full], f[first] = nil, nil
		rows[1] = Row(myKey or "me", me, true, now)
	end
	local alts = {}
	for key, c in pairs(chars) do
		if key ~= myKey and type(c) == "table" and type(c.level) == "number" then alts[#alts + 1] = Row(key, c, false, now) end
	end
	-- the highest level first, then the closest to the next one, then by name
	table.sort(alts, function(a, b)
		if a.level ~= b.level then return a.level > b.level end
		local pa, pb = Pct(a.xp or 0, a.xpMax), Pct(b.xp or 0, b.xpMax)
		if pa ~= pb then return pa > pb end
		return a.who < b.who
	end)
	for _, e in ipairs(alts) do rows[#rows + 1] = e end
	-- alts the bag addon knows of with no note yet: listed, last, saying to log in on them once
	for _, a in ipairs(X.Unnoted(chars, myKey)) do
		rows[#rows + 1] = {
			key = "stored:" .. a.who, name = a.who, who = a.who, unknown = true, color = ns.ClassHex(a.class), icon = ICON_ALT,
			detail = "|cff9d9d9d" .. Summary({ unknown = true }, false, true) .. "|r",
			text = "experience exp xp level alt alts character", tooltip = Tooltip, activate = PrintAll,
			secondary = ToChatBox, secondarySecure = CHATBOX, secondaryIsOpen = ns.ChatBoxNeverOpen, shareLink = ShareText,
		}
	end
	ns.RankInOrder(rows) -- (this order among equal matches)
	list = rows
	return rows
end

ns:RegisterProvider("experience", {
	label = L["Experience"],
	color = "ff8a6cff", -- (the XP bar's purple)
	aliases = { "experience", "exp", "xp", "rested" },
	refreshOnOpen = 60, -- (alts' rested keeps filling: ~5% in 8 h, read again a minute on, not on every open)
	events = { "PLAYER_XP_UPDATE", "UPDATE_EXHAUSTION", "PLAYER_LEVEL_UP", "PLAYER_UPDATE_RESTING", "PLAYER_ENTERING_WORLD" },
	guard = 1,
	collect = function() return X.Collect() end,
})

----------------------------------------------------------------------
-- "my alts", "which alt has the most rested xp", "my highest level alt" (1.16.9): @experience's rows, the alts'
----------------------------------------------------------------------

local XA = {}
ns.AltsXp = XA
local ALT = { alt = "alt", alts = "alt", twink = "alt", twinks = "alt", toon = "all", toons = "all", characters = "all", chars = "all" }
local ASK = { rested = "rested", rest = "rested", level = "level", levels = "level", highest = "level", lowest = "lowest", least = "lowest" }
local ONE = { character = "all", char = "all" } -- (said with "rested" or a level only: "character" is the window)
local FILL = {}
for w in ([[my which what who is are the all list show me of have has got with most much how many do i any a an xp exp experience
	on right now other each]]):gmatch("%S+") do FILL[w] = true end
--- { all (you too), rested, level, lowest }, or nil: no character said, or a word that asks for something else.
function XA.Question(text)
	local t = ns.QuestionText(text)
	if not t then return nil end
	local q, who = {}, nil
	for w in t:gmatch("%S+") do
		if ALT[w] or ONE[w] then who = ALT[w] or who or "one"
		elseif ASK[w] then q[ASK[w]] = true
		elseif not FILL[w] then return nil end
	end
	if not who or t:find("^how many ") then return nil end
	local asked = q.rested or q.level or q.lowest
	if who == "one" then
		if not asked then return nil end
		who = "all"
	end
	-- ("what is on my alts", "what do my alts have": their things)
	if not asked and (t:find(" on ") or t:find("alts have") or t:find("alts got")) then return nil end
	q.all = who == "all" or nil
	return q
end
function XA.Line(q)
	return "@experience " .. (q.all and "" or "alts ") .. (q.rested and (q.lowest and "sort:-rested " or "sort:rested ") or q.lowest and "sort:level " or q.level and "sort:-level " or "")
end
function XA.Footer(q) return q.rested and L["Rested"] or nil end
function XA.None() return { ns.NoteRow(L["No other character noted yet: log in on each of them once"]) } end

--- An alt forgotten (`.forget <name>`, Saved.lua): not listed again as unnoted while the bag addon still knows it.
function X.Forget(name)
	Forgotten()[(Who(name))] = true -- (as Unnoted reads it)
	ns:Changed("experience")
end

-- This session's experience: what you gained since you logged in, a level's rollover counted, kept in memory only. {
-- since (Now), gained, level, xp, max } of the last read.
X.session = nil
--- Notes what changed since the last read (called on every experience event).
function X.SessionTick(me)
	me = me or X.ReadMe()
	if not (me and me.xp and me.max) then return end
	local s = X.session
	if not s then X.session = { since = Now(), gained = 0, level = me.level, xp = me.xp, max = me.max } return end
	if me.level == s.level then
		if me.xp > s.xp then s.gained = s.gained + (me.xp - s.xp)
		elseif me.xp < s.xp then
			-- (a level's rollover read before the level: UnitLevel catches up a moment after PLAYER_LEVEL_UP. Counted
			-- now, once: the level's own reading then adds only what came since)
			s.gained = s.gained + math.max(0, s.max - s.xp) + me.xp
			s.rolled = true
		end
	elseif me.level == s.level + 1 then
		if s.rolled then
			if me.xp > s.xp then s.gained = s.gained + (me.xp - s.xp) end
		else
			s.gained = s.gained + math.max(0, s.max - s.xp) + me.xp -- (the rest of the old level, then the new one's)
		end
	end
	s.rolled = me.level == s.level and s.rolled or nil
	s.level, s.xp, s.max = me.level, me.xp, me.max
end
--- Experience an hour this session, the seconds it's been, and your xp and the level's (nil: not read yet). (At the
--- level cap: nil, the seconds, you: the answer says so. Under a minute: as if a minute had gone, not "none gained".)
function X.Rate()
	local s = X.session
	local me = X.ReadMe()
	if not (s and me) then return nil end
	local secs = Now() - s.since
	if me.maxed or not (me.xp and me.max) then return nil, secs, me end
	return s.gained / math.max(secs, 60) * 3600, secs, me
end

-- the note on each change, and at logout (the time and whether you're resting: the estimate starts there)
local ev = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_XP_UPDATE", "UPDATE_EXHAUSTION", "PLAYER_LEVEL_UP",
	"PLAYER_UPDATE_RESTING", "PLAYER_LOGOUT" }) do
	pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LEVEL_UP" then
		C_Timer.After(0.5, function() pcall(X.Record) end) -- (UnitLevel catches up a moment later)
	elseif event == "PLAYER_ENTERING_WORLD" then
		pcall(X.Record)
		C_Timer.After(3, function() pcall(X.Record) end) -- (the experience may not be in yet)
	else
		pcall(X.Record)
	end
	if event ~= "PLAYER_LOGOUT" then pcall(X.SessionTick) end
end)
