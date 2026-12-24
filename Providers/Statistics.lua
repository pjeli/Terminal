local ns = select(2, ...)
local L = ns.L

-- @stat: your character's statistics, as the Character window's Statistics tab counts them (Total deaths, Creatures
-- killed, Gold looted, Largest hit dealt, a boss's kills...), each a row with its value (1.13.3, the player's pick from
-- the 2026-12-01 addon survey's gaps). The list is the game's own: GetStatisticsCategoryList, GetCategoryNumAchievements
-- and GetStatistic(category, index), read as Forever's own tab reads them (Blizzard_Statistics/Camelot/
-- StatisticsFrame.lua, 1.60.1). The values are read when a row is drawn or judged, kept until the game says a count
-- moved (CRITERIA_UPDATE fires on every kill: the list isn't made again for it, only the values forgotten).
-- Enter opens the Character window and points at the Statistics tab (no key or call opens that tab: the game's own
-- press opens the window, the tab is pointed at), or at the statistic's row once the tab shows; Shift+Enter puts
-- "Total deaths: 42" in the chat box.
--   "how many times have i died", "how much gold have i looted", "my statistics", "deaths statistics"   (ST.Question)
-- Since login (1.13.6, the player's pick): at each login (not a /reload) every statistic's number is kept for the
-- character (statsAtLogin, its own saved group); a statistic that moved since says so on its row ("+212 since login"),
-- is:changed and since:login keep those, sort:change puts the biggest first. "today's stats", "stats this session".

local Safe, Str, Num, Lower = ns.Safe, ns.Str, ns.Num, ns.Lower
local SEP = ns.DETAIL_SEP

local ST = {}
ns.Statistics = ST

----------------------------------------------------------------------
-- The values
----------------------------------------------------------------------

local where = {} -- statistic id -> { category, index, category's name, its parent's } (GetStatistic's two-argument form, the tab's)
local values = {} -- statistic id -> its value as the game writes it (false: none yet), until a count moves
local numbers = {} -- statistic id -> ST.Number's answer, forgotten with the values (review 1.13.10: per row, per filter)

--- A value as plain text: the game writes money with coin icons ("12 |T...GoldIcon...|t"), letters instead; other
--- icons and colours dropped.
function ST.Plain(s)
	if type(s) ~= "string" then return nil end
	s = s:gsub("|T[^|]-GoldIcon[^|]-|t", "g"):gsub("|T[^|]-SilverIcon[^|]-|t", "s"):gsub("|T[^|]-CopperIcon[^|]-|t", "c")
	-- (the same coins as atlas icons, "|A:coin-gold:...|a", as other windows of this client write them; 1.14.2)
	s = s:gsub("|A[^|]-[Gg]old[^|]-|a", "g"):gsub("|A[^|]-[Ss]ilver[^|]-|a", "s"):gsub("|A[^|]-[Cc]opper[^|]-|a", "c"):gsub("|A.-|a", "")
	s = s:gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	s = s:gsub("(%d)%s+([gsc])%f[%A]", "%1%2"):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
	return s ~= "" and s or nil
end

--- What the game answered as a statistic's text, or nil when it has none yet ("--", 0, one the tab leaves out).
local function Shown(q, skip)
	-- (a number as the value, as Forever's own tab takes it with tonumber: kept as text)
	if type(q) == "number" and not ns.Secret(q) then q = tostring(q) end
	q = (not skip) and Str(q) or nil
	if q and (q == "--" or tonumber(q) == 0) then q = nil end
	return q
end

--- A statistic's value as the game writes it, or nil when it has none yet (the tab's "--": never counted, or 0).
function ST.Value(id)
	local kept = values[id]
	if kept ~= nil then return kept or nil end
	local at = where[id]
	local q, skip, got
	if at then q, skip, got = Safe(_G.GetStatistic, at[1], at[2]) end
	-- (moved in the list: by its id; the other statistic's skip not kept, review 1.13.10)
	if not at or (got ~= nil and got ~= id) then skip = nil q = Safe(_G.GetStatistic, id) end
	q = Shown(q, skip)
	values[id] = q or false
	return q
end

--- The number a value starts with (money in copper), for sorting and is:counted; 0 when none yet.
function ST.Number(id)
	local kept = numbers[id]
	if kept then return kept end
	local n = ST.Parse(ST.Value(id))
	numbers[id] = n
	return n
end

--- A value's number: money in copper ("12g 34s 5c"), a count ("1,234" or "1.234": thousands marked either way), a
--- fraction ("1.5"); 0 when none.
function ST.Parse(q)
	if not q then return 0 end
	local plain = ST.Plain(q) or ""
	-- (thousands marks: groups of three after the first, either mark; "1.5" is a fraction)
	plain = plain:gsub("(%d)[,%.](%d%d%d)%f[%D]", "%1%2"):gsub("(%d)[,%.](%d%d%d)%f[%D]", "%1%2")
	local g, s, c = plain:match("^(%d+)g"), plain:match("(%d+)s"), plain:match("(%d+)c")
	-- (the value is text: tonumber, never ns.Num, which takes numbers only)
	if g or s or c then return (tonumber(g) or 0) * 10000 + (tonumber(s) or 0) * 100 + (tonumber(c) or 0) end
	return tonumber(plain:match("^%-?%d+%.?%d*")) or 0
end

----------------------------------------------------------------------
-- Since login: each statistic's number when you logged in, kept for the character
----------------------------------------------------------------------

-- The game sends the numbers a moment after login, perhaps not all at once, and you may be killing things already: they
-- are read several times, a few a frame, each statistic's first number kept. One that comes in late is then its start,
-- not a gain; one that moves while they are read keeps the number it had. Done once a reading brings no new statistic.
ST.START_DELAY = 1 -- (s after login before the first reading)
ST.PASS_GAP = 2 -- (s between two readings)
ST.PASSES = 3 -- (readings at least, so the last is 5 s after login or later...)
ST.PASSES_MAX = 10 -- (...and at most)
ST.SLICE_MS = 2 -- (ms a frame a reading takes: it runs in a fight too, waiting would miss what you do in it)
ST.RETRY = 2 -- (s: while nothing is counted yet, one more try this long after a count moves, not one a kill)
local waitingStart = false -- (taken when nothing was counted yet: tried again after the next CRITERIA_UPDATE)
local taking -- the readings under way: { guid, at, v = { [id] = its first number } }; another login's replace them
local retrying = false

--- This character's numbers at login: { at = time, v = { [id] = number } }, or nil when not taken yet.
-- (your GUID, read once it's known: every row's detail asks, review 1.13.10)
local myGuid
local function Guid()
	myGuid = myGuid or ns.PlayerGUID()
	return myGuid
end
function ST.ForgetGuid() myGuid = nil end -- (tests: another character)
function ST.Start()
	local guid = Guid()
	local all = guid and ns.DbTable("statsAtLogin")
	local s = all and all[guid]
	return type(s) == "table" and type(s.v) == "table" and s or nil
end

--- One reading of every statistic into `t.v`, a few a frame (the list itself isn't made: the game gives the number and
--- the id together); then done(how many are counted that weren't before).
local function ReadAll(t, done)
	local cats = _G.GetStatisticsCategoryList and _G.GetCategoryNumAchievements and _G.GetStatistic and ST.Categories() or {}
	local ci, i, n, new = 1, 0, nil, 0
	local now = _G.debugprofilestop or function() return GetTime() * 1000 end
	local function Step()
		if taking ~= t then return end -- (another login's, or dropped)
		local stop = now() + ST.SLICE_MS
		while cats[ci] do
			local c = cats[ci].id
			n = n or Num(Safe(_G.GetCategoryNumAchievements, c)) or 0
			while i < n do
				i = i + 1
				local q, skip, id = Safe(_G.GetStatistic, c, i)
				id = Num(id)
				if id and not t.v[id] then
					local x = ST.Parse(Shown(q, skip))
					-- (only the counted ones kept: one not here is 0, ST.Change)
					if x ~= 0 then t.v[id] = x new = new + 1 end
				end
				if now() > stop then C_Timer.After(0, Step) return end
			end
			ci, i, n = ci + 1, 0, nil
		end
		done(new)
	end
	Step()
end

--- Reads every statistic's number as this session's start (see above). Nothing counted yet: tried again after the next
--- count.
function ST.TakeStart()
	local guid = Guid()
	if not guid or taking then return end
	local t = { guid = guid, at = ns.Now(), v = {} }
	taking, waitingStart = t, false
	local pass = 0
	local function Pass()
		if taking ~= t then return end
		ReadAll(t, function(new)
			pass = pass + 1
			if pass < ST.PASSES or (new > 0 and pass < ST.PASSES_MAX) then C_Timer.After(ST.PASS_GAP, Pass) return end
			taking = nil
			if next(t.v) == nil then waitingStart = true return end
			local all = ns.DbTable("statsAtLogin")
			if all then all[guid] = { at = t.at, v = t.v } end
			values, numbers = {}, {} -- (a row drawn before the game sent them said "none yet")
			ns.entriesGen = ns.entriesGen + 1 -- (is:changed can answer now)
			local n = 0
			for _ in pairs(t.v) do n = n + 1 end
			ns:Trace(("statistics: %d numbers kept as this session's start, after %d readings"):format(n, pass))
		end)
	end
	Pass()
end

--- How much a statistic moved since login (0 when it didn't), or nil when the start wasn't taken.
function ST.Change(id)
	local s = ST.Start()
	if not s then return nil end
	return ST.Number(id) - (tonumber(s.v[id]) or 0)
end

--- Is a statistic's value money ("12g 34s 5c")?
function ST.IsMoney(id)
	local plain = ST.Plain(ST.Value(id))
	return plain ~= nil and plain:match("%d[gsc]$") ~= nil
end

--- "+212", "+4g 10s": a change as its statistic says its value.
function ST.ChangeText(id, d)
	if ST.IsMoney(id) then return "+" .. ns.Money(d, true) end
	return "+" .. ns.Thousands(d)
end

local watch = CreateFrame("Frame")
pcall(watch.RegisterEvent, watch, "CRITERIA_UPDATE")
pcall(watch.RegisterEvent, watch, "PLAYER_ENTERING_WORLD")
--- A login: the last session's start forgotten at once (review 1.13.10: until the new one was taken, rows counted
--- from it, and a /reload in those seconds kept it all session).
function ST.ForgetStart()
	local guid = Guid()
	local all = guid and ns.DbTable("statsAtLogin")
	if all then all[guid] = nil end
end

watch:SetScript("OnEvent", function(_, event, isLogin)
	if event == "PLAYER_ENTERING_WORLD" then
		-- (a login starts a new session; a /reload keeps the one it was in, unless none was taken yet)
		if isLogin == true then ST.ForgetStart() taking = nil end
		if not ST.Start() then C_Timer.After(ST.START_DELAY, function() ST.TakeStart() end) end
		return
	end
	if next(values) then values, numbers = {}, {} end
	if waitingStart and not retrying then
		retrying = true
		C_Timer.After(ST.RETRY, function() retrying = false if waitingStart then ST.TakeStart() end end)
	end
end)
ST.watch = watch -- (tests)

----------------------------------------------------------------------
-- Opening the tab
----------------------------------------------------------------------

local TAB = "StatisticsFrame"

--- The Character window's Statistics tab (this client's ModeTabs, each with its page's frameName), or nil.
function ST.Tab()
	local cf = _G.CharacterFrame
	local mt = cf and rawget(cf, "ModeTabs")
	local tabs = type(mt) == "table" and rawget(mt, "Tabs")
	for _, t in ipairs(type(tabs) == "table" and tabs or {}) do
		if type(t) == "table" and rawget(t, "frameName") == TAB then return t end
	end
	return nil
end

local function TabShown()
	local f = _G[TAB]
	return f ~= nil and f.IsVisible ~= nil and f:IsVisible() == true
end
--- Enter's "already open": the character window on any tab (review 1.13.10: the character key on its Character tab
--- closed it; no key opens the Statistics tab, it's pointed at instead).
local function WindowShown()
	if TabShown() then return true end
	local cf = _G.CharacterFrame
	return cf ~= nil and cf.IsVisible ~= nil and cf:IsVisible() == true
end
ST.WindowShown = WindowShown

-- the game's press: the character key's binding (its micro button), the tab's /click where the tab is a button
local function TabClick() return ns.Secure.CharTabMacro(TAB, { Str(_G.STATISTICS) or "Statistics", "Statistics" }) end
ST.SECURE = { binding = "TOGGLECHARACTER0", buttons = { "CharacterMicroButton" }, click = TabClick, opensWindow = true }

--- After the press: the statistic's row when the tab shows, else the tab to open (pointed at).
function ST.PointAt(e)
	if TabShown() then
		-- (a statistic further down the tab: its list scrolled to it once, by its id; review 1.13.10)
		ns.PointAtRow({
			frame = function() local f = _G[TAB] return f and f:IsVisible() and f or nil end,
			find = function(f) return ns.FindByText(f, e.name) end,
			scroll = function(f) return ns.ScrollBoxTo(rawget(f, "ScrollBox"), function(d) return d.statID == e.key end) end,
			fail = function() ns:Trace("statistics: no row for " .. tostring(e.name) .. " (its category folded?)") end,
		})
		return
	end
	ns.Highlight:Find(function()
		local cf = _G.CharacterFrame
		if not (cf and cf.IsVisible and cf:IsVisible()) then return nil end
		local t = ST.Tab()
		return t and t.IsVisible and t:IsVisible() and t or nil
	end)
end

-- no press (a fight): said, nothing opened from Terminal's own code (the character window would hold what it wrote)
local function OpenYourself(e)
	ns:Print(L["%s: %s (the Statistics tab of your character window)."]:format(tostring(e.name), ST.Value(e.key) and ST.Plain(ST.Value(e.key)) or L["none yet"]))
end

--- "Total deaths: 42", for the chat box.
function ST.ChatText(e)
	local v = ST.Value(e.key)
	if v and ST.IsMoney(e.key) then return tostring(e.name) .. ": " .. ns.Money(ST.Number(e.key), true) end
	return tostring(e.name) .. ": " .. (v and ST.Plain(v) or "0")
end
local CHATBOX, ToChatBox = ns.ChatBoxPair(ST.ChatText)

----------------------------------------------------------------------
-- The rows
----------------------------------------------------------------------

local ICON = "Interface\\Icons\\INV_Misc_Book_09"
local statMeta

--- The game's statistic categories in the tab's order, each { id, name, parent name }.
function ST.Categories()
	local raw = Safe(_G.GetStatisticsCategoryList)
	if type(raw) ~= "table" then return {} end
	local order = {}
	for k, id in pairs(raw) do if type(k) == "number" and Num(id) then order[#order + 1] = { k, id } end end
	table.sort(order, function(a, b) return a[1] < b[1] end)
	local names, out = {}, {}
	for _, o in ipairs(order) do
		local name, parent = Safe(_G.GetCategoryInfo, o[2])
		names[o[2]] = Str(name)
		out[#out + 1] = { id = o[2], name = Str(name), parentID = Num(parent) }
	end
	for _, c in ipairs(out) do c.parent = c.parentID and names[c.parentID] or nil end
	return out
end

--- A statistic's category and the one it's in ("Deaths", "Combat"), from where it was read.
function ST.CategoryOf(id)
	local at = where[id]
	if not at then return nil end
	return at[3], at[4]
end

local function Detail(t)
	local id = rawget(t, "key")
	local v = ST.Value(id)
	local d = ST.Change(id)
	local moved = d and d > 0 and L["%s since login"]:format(ST.ChangeText(id, d)) or nil
	return ns.Detail(v or L["none yet"], moved, (ST.CategoryOf(id)))
end
local function Color(t) return not ST.Value(rawget(t, "key")) and "|cff8a8a8a" or nil end
local function Tip(t)
	local d = Str((select(8, Safe(_G.GetAchievementInfo, rawget(t, "key")))))
	local cat, parent = ST.CategoryOf(rawget(t, "key"))
	local path = parent and cat and (parent .. " > " .. cat) or cat
	return ns.Join("\n", d ~= rawget(t, "name") and d or nil, path)
end

function ST.Collect()
	local out = {}
	if not (_G.GetStatisticsCategoryList and _G.GetCategoryNumAchievements and _G.GetStatistic) then return out end
	where, values, numbers = {}, {}, {}
	for _, c in ipairs(ST.Categories()) do
		for i = 1, Num(Safe(_G.GetCategoryNumAchievements, c.id)) or 0 do
			local _, skip, id = Safe(_G.GetStatistic, c.id, i)
			id = Num(id)
			local name = id and not skip and Str((select(2, Safe(_G.GetAchievementInfo, id))))
			if name and not where[id] then
				where[id] = { c.id, i, c.name, c.parent }
				-- (four raw fields, six once the search has made _lname and _ltext)
				out[#out + 1] = setmetatable({
					_compact = true, key = id, name = name,
					text = Lower("statistic statistics stat stats " .. (c.parent or "") .. " " .. (c.name or "")),
				}, statMeta)
			end
		end
	end
	return out
end

ns:RegisterProvider("statistics", {
	label = L["Statistic"],
	color = "ff9fd4ff",
	aliases = { "statistic", "statistics", "stat", "stats" },
	namesOnly = true, -- (a search that doesn't name the list: by the statistics' names only)
	lazy = true,
	noCombat = true, -- (Enter opens the character window)
	-- (a new statistic shows when a category does: the list made again; a count moving only forgets the values)
	events = { "ACHIEVEMENT_EARNED" }, guard = 2,
	collect = function() return ST.Collect() end,
})

statMeta = ns:CompactMeta(ns.providers.statistics, {
	icon = ICON,
	secure = ST.SECURE, isOpen = WindowShown, after = ST.PointAt, activate = OpenYourself,
	secondary = ToChatBox, secondarySecure = CHATBOX, secondaryIsOpen = ns.ChatBoxNeverOpen,
	noPlace = true,
}, { detail = Detail, color = Color, tip = Tip, count = function(t) return ST.Number(rawget(t, "key")) end,
	-- (since:login: a statistic that moved since counts as now: Others.lua's F.RowTime)
	change = function(t) return ST.Change(rawget(t, "key")) end })

----------------------------------------------------------------------
-- "how many times have i died", "how much gold have i looted", "my statistics", "deaths statistics"
----------------------------------------------------------------------

-- the question's words as the statistics' names say them ("died" -> death, "killed" -> kill)
local SAME = { died = "death", die = "death", dead = "death", dying = "death", deaths = "death", killed = "kill",
	kills = "kill", killing = "kill", slain = "kill", slew = "kill", won = "victor", win = "victor", wins = "victor",
	victories = "victor", victory = "victor", lost = "lost", looted = "loot", loots = "loot", hearthstoned = "hearth",
	hearths = "hearth", hearthed = "hearth", caught = "caught", fished = "fish", hugged = "hug", hugs = "hug",
	ate = "food", eaten = "food", eat = "food", drank = "beverage", drunk = "beverage", drink = "beverage",
	flown = "flight", flew = "flight", fly = "flight", flights = "flight", quest = "quest", abandoned = "abandon",
	earned = "gold", earn = "gold", made = "gold", make = "gold", spent = "spent", spend = "spent", posted = "post", bought = "purchase",
	duel = "duel", duels = "duel", dueled = "duel", respecced = "respec", respecs = "respec", camped = "camp",
	summoned = "summon", summons = "summon", resurrected = "resurrect", rezzed = "resurrect", res = "resurrect",
	disenchanted = "disenchant", healed = "heal", heals = "heal", healing = "heal", hit = "hit", hits = "hit",
	damage = "damage", times = false, time = false }
local ASK = { how = true, many = true, much = true, have = true, has = true, i = true, ive = true, did = true, ["do"] = true,
	my = true, me = true, what = true, whats = true, is = true, are = true, the = true, a = true, an = true, of = true,
	["in"] = true, ["for"] = true, show = true, list = true, all = true, so = true, far = true, ever = true, total = true,
	statistic = true, statistics = true, stat = true, stats = true, count = true, counts = true, number = true,
	been = true, got = true, gotten = true, get = true, to = true, by = true, at = true, on = true, with = true }
local STAT_WORD = { statistic = true, statistics = true, stat = true, stats = true }
-- "today's stats", "stats this session", "what have i done today": since login (ST.Question's `session`)
local SESSION = { today = true, todays = true, session = true, login = true, tonight = true }
local SESSION_ASK = { this = true, since = true, ["done"] = true, did = true, ["do"] = true, so = true, far = true,
	logged = true, ["in"] = true, have = true, i = true, what = true, whats = true, my = true }

--- A word as compared: its own meaning (SAME), else without a plural's or past tense's ending.
function ST.Stem(w)
	local s = SAME[w]
	if s ~= nil then return s end
	if #w > 4 and w:sub(-3) == "ies" then return w:sub(1, -4) .. "y" end
	if #w > 4 and w:sub(-2) == "ed" then return w:sub(1, -3) end
	if #w > 3 and w:sub(-1) == "s" and w:sub(-2) ~= "ss" then return w:sub(1, -2) end
	return w
end

--- Does a statistic's name say every one of `stems` (a name's word starting with it)?
local stemmed = setmetatable({}, { __mode = "k" }) -- (a row's name's stems, made once: every keystroke asks)
local function NameSays(e, stems)
	local words = stemmed[e]
	if not words then
		words = {}
		for w in ns.QuestionName(tostring(e.name)):gmatch("%S+") do words[#words + 1] = ST.Stem(w) end
		stemmed[e] = words
	end
	for _, s in ipairs(stems) do
		local found = false
		for _, w in ipairs(words) do
			if w == s or (#s >= 3 and w:sub(1, #s) == s) then found = true break end
		end
		if not found then return false end
	end
	return true
end

--- The question: { words = the stems to find in a name }, or nil when the line isn't about statistics. It takes a line
--- that says "statistics" (or "stats" with "my": "my stats" is the character sheet's too, so not alone), or asks "how
--- many / how much" of something a statistic's name says ("how many times have i died": Total deaths and the rest).
function ST.Question(text)
	local p = ns.providers.statistics
	if not p then return nil end
	local t = ns.QuestionText(text)
	if not t then return nil end
	local words = {}
	for w in t:gmatch("%S+") do words[#words + 1] = w end
	-- since login: "today's stats", "stats this session", "what have i done today", "what did i do this session"
	local session, statSaid, done, others = false, false, false, false
	for _, w in ipairs(words) do
		if SESSION[w] then session = true
		elseif STAT_WORD[w] then statSaid = true
		elseif w == "done" or w == "did" then done = true
		elseif not SESSION_ASK[w] then others = true end
	end
	if session and not others and (statSaid or (done and (words[1] == "what" or words[1] == "whats"))) then
		return { session = true, words = {} }
	end
	local said, howMany, own, today = false, false, false, false
	for i, w in ipairs(words) do
		if w == "statistic" or w == "statistics" then said = true end
		if STAT_WORD[w] and (words[i - 1] == "my" or words[i + 1] == "statistics") then said = true end
		if w == "how" and (words[i + 1] == "many" or words[i + 1] == "much") then howMany = true end
		-- (what you have now, "how much gold do i have", "how many quests have i got": not a statistic, the items' and
		-- gold's questions; review 1.13.10)
		if (w == "have" or w == "own" or w == "carry") and (words[i - 2] == "do" or words[i - 1] == "do") then own = true end
		if w == "got" and words[i - 2] == "have" then own = true end
		if SESSION[w] then today = true end
	end
	if not (said or howMany) or (own and not said) then return nil end
	local stems = {}
	for _, w in ipairs(words) do
		if not (ASK[w] or SESSION[w] or (today and (w == "this" or w == "since"))) then
			local s = ST.Stem(w)
			if s then stems[#stems + 1] = s end
		end
	end
	if not said and #stems == 0 then return nil end
	if #stems > 0 then
		-- (other words: only those a statistic's name says, else not this question: "how many linen do i have")
		local any = false
		for _, e in ipairs(ns:GetEntries(p)) do
			if NameSays(e, stems) then any = true break end
		end
		if not any and not said then return nil end
	end
	-- ("how many times have i died today": what moved since login, by those words)
	return { words = stems, session = today or nil }
end

--- The question as Advanced syntax: its answer and its Alt+` (a search question).
function ST.Line(q)
	local parts = { "@statistic" }
	if q and q.session then parts[#parts + 1] = "is:changed" end
	for _, w in ipairs(q and q.words or {}) do parts[#parts + 1] = w end
	if q and q.session then parts[#parts + 1] = "sort:change" end
	return table.concat(parts, " ") .. " "
end
ST.ToAdvanced = ST.Line

function ST.Footer(q, rows)
	local s = ST.Start()
	if q and q.session and s then
		return L["What moved since you logged in (%s), the most first"]:format(ns.Ago(ns.Now() - (tonumber(s.at) or ns.Now())))
	end
	return L["Your statistics, as the Statistics tab of your character window counts them"]
end

function ST.None(q)
	if q and q.session then
		if not ST.Start() then return { ns.NoteRow(L["Terminal takes your statistics a moment after you log in: not yet."]) } end
		return { ns.NoteRow(L["Nothing counted since you logged in"]) }
	end
	if not _G.GetStatisticsCategoryList then return { ns.NoteRow(L["This client has no statistics."]) } end
	return { ns.NoteRow(L["No statistic like that"]) }
end
