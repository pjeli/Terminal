-- @statistic (1.13.3, the player's pick from the 2026-12-01 addon survey's gaps): your statistics as the Character
-- window's Statistics tab counts them (Providers/Statistics.lua): one row each with its value, read when drawn and
-- forgotten when a count moves; Enter points at the tab, Shift+Enter "Total deaths: 42" in the chat box; "how many
-- times have i died", "how much gold have i looted", "my statistics".
local T = ...
local ns, check = T.ns, T.check
local ST, L, F = ns.Statistics, ns.L, ns.Filters

io.write("[statistics: the Statistics tab's counts]\n")

-- the game as the tests have it: two categories (Deaths inside Character), four statistics
local GOLD = "12 |TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t 34 |TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t 5 |TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t"
local CATS = { [130] = { "Character", -1 }, [122] = { "Deaths", 130 } }
local LISTED = { [130] = { 328 }, [122] = { 60, 107, 112 } }
local NAMES = { [60] = "Total deaths", [107] = "Deaths from drowning", [112] = "Deaths from falling", [328] = "Gold looted" }
local VALUES = { [60] = "42", [107] = "--", [112] = "3", [328] = GOLD }
local asked = 0
local was = { list = rawget(_G, "GetStatisticsCategoryList"), info = _G.GetCategoryInfo, num = _G.GetCategoryNumAchievements,
	stat = rawget(_G, "GetStatistic"), ach = _G.GetAchievementInfo, print = ns.Print, start = ns.db.statsAtLogin,
	guid = rawget(_G, "UnitGUID") }
ns.db.statsAtLogin = nil
_G.UnitGUID = function() return "Player-1-0000STAT" end
ST.ForgetGuid()
_G.GetStatisticsCategoryList = function() return { 130, 122 } end
_G.GetCategoryInfo = function(c) local x = CATS[c] if x then return x[1], x[2] end end
_G.GetCategoryNumAchievements = function(c) return LISTED[c] and #LISTED[c] or 0 end
_G.GetStatistic = function(c, i)
	asked = asked + 1
	if i == nil then return VALUES[c] end -- (by its id)
	local id = LISTED[c] and LISTED[c][i]
	return id and VALUES[id], false, id
end
_G.GetAchievementInfo = function(id, i)
	if i then return was.ach(id, i) end
	if NAMES[id] then return id, NAMES[id], 0, false, 1, 1, 1, NAMES[id] .. ".", 0, 1 end
end
local said = {}
ns.Print = function(_, m) said[#said + 1] = m end

local function Rows()
	ns:Changed("statistics")
	local out = {}
	for _, e in ipairs(ns:GetEntries(ns.providers.statistics)) do out[e.key] = e end
	return out
end

local ok, err = pcall(function()
	do -- the rows: one a statistic, its value and category
		local r = Rows()
		check(r[60] and r[107] and r[112] and r[328] and r[60].name == "Total deaths", "one row a statistic, named as the game names it")
		check(r[60].detail == ns.Detail("42", "Deaths") and r[107].detail == ns.Detail(L["none yet"], "Deaths"),
			"its value and category; none yet for the tab's --: " .. tostring(r[60].detail) .. " / " .. tostring(r[107].detail))
		check(r[107].color ~= nil and r[60].color == nil, "never counted: greyed")
		check(r[60].count == 42 and r[328].count == 123405 and r[107].count == 0, "count: the number, money in copper: " .. tostring(r[328].count))
		check(ST.Plain(GOLD) == "12g 34s 5c", "money as plain text: " .. tostring(ST.Plain(GOLD)))
		check(ST.Plain("12 |A:coin-gold:12:12|a 34 |A:coin-silver:12:12|a 5 |A:coin-copper:12:12|a |A:other:1:1|a") == "12g 34s 5c",
			"coins as atlas icons too: " .. tostring(ST.Plain("12 |A:coin-gold:12:12|a 34 |A:coin-silver:12:12|a")))
		check(ns.Detail ~= nil and r[328].tip:find("Character", 1, true), "its tooltip: its category")
		local n = 0
		for _ in pairs(rawget(r[60], "_compact") and r[60] or {}) do n = n + 1 end
		check(n <= 7, "a compact row, seven raw fields at most: " .. n)
	end

	do -- values kept until a count moves
		local r = Rows()
		local _ = r[60].detail
		local before = asked
		_ = r[60].detail
		check(asked == before, "a value read once")
		VALUES[60] = "43"
		T.Fire("CRITERIA_UPDATE")
		check(r[60].detail == ns.Detail("43", "Deaths"), "a count moved: read again: " .. tostring(r[60].detail))
		VALUES[60] = "42"
		T.Fire("CRITERIA_UPDATE")
	end

	do -- (review 1.13.10) values: thousands marks either way, a number returned, a fraction
		check(ST.Parse("1,234") == 1234 and ST.Parse("1.234") == 1234 and ST.Parse("1.5") == 1.5 and ST.Parse("12,345,678") == 12345678
			and ST.Parse("1,234 |TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t 5 |TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t") == 12340500,
			"numbers: " .. ST.Parse("1,234") .. " " .. ST.Parse("1.5"))
		VALUES[112] = 7
		local r = Rows()
		check(r[112].detail == ns.Detail("7", "Deaths"), "a number returned: its value: " .. tostring(r[112].detail))
		VALUES[112] = "3"
		r = Rows()
		-- Enter's "open": the character window on any tab (the character key on its first tab closed it)
		local cf = rawget(_G, "CharacterFrame")
		_G.CharacterFrame = { IsVisible = function() return true end }
		check(r[60].isOpen(r[60]) == true, "the character window open: not pressed again")
		_G.CharacterFrame = { IsVisible = function() return false end }
		check(r[60].isOpen(r[60]) == false, "closed: pressed")
		_G.CharacterFrame = cf
	end

	do -- Shift+Enter: "Total deaths: 42" in the chat box; Enter: the character key, the tab pointed at
		local r = Rows()
		check(ST.ChatText(r[60]) == "Total deaths: 42" and ST.ChatText(r[328]) == "Gold looted: " .. ns.Money(123405, true),
			"the chat box's text: " .. ST.ChatText(r[328]))
		local spec = r[60].secondarySecure
		local m = spec and spec.macro(r[60])
		check(m and m:find("Total deaths: 42", 1, true), "Shift+Enter's press puts it in the chat box: " .. tostring(m))
		check(r[60].secure == ST.SECURE and ST.SECURE.binding == "TOGGLECHARACTER0" and r[60].noCombat, "Enter: the character key's press")
		r[60].activate(r[60])
		check(said[#said] == L["%s: %s (the Statistics tab of your character window)."]:format("Total deaths", "42"), "in a fight: said: " .. tostring(said[#said]))
		local enter, shift = ns.Easy.Verbs(r[60])
		check(enter == L["show"] and shift == L["put in the chat box"], "verbs: show, put in the chat box")
	end

	do -- the questions
		local function Line(text) local q = ST.Question(text) return q and ST.Line(q) end
		check(Line("how many times have i died") == "@statistic death ", "died: deaths: " .. tostring(Line("how many times have i died")))
		check(Line("how much gold have i looted") == "@statistic gold loot ", "gold looted: " .. tostring(Line("how much gold have i looted")))
		check(Line("my statistics") == "@statistic " and Line("my stats") == "@statistic " and Line("deaths statistics") == "@statistic death ",
			"statistics said: all of them, or those named")
		check(ST.Question("how many linen do i have") == nil and ST.Question("stats") == nil and ST.Question("agility stats") == nil,
			"not its question: how many of an item; stats alone or a gear stat")
		local top = ns.Questions.Ranked("how many times have i died")[1]
		check(top and top.a.id == "Statistics", "the registry gives it the line: " .. tostring(top and top.a.id))
		local f = ST.Footer({}, {})
		check(f == L["Your statistics, as the Statistics tab of your character window counts them"] and ST.None({})[1].name == L["No statistic like that"],
			"its footer, and none found")
	end

	do -- the search: by name, sort:count
		local rows = T.UI:Search("@statistic death sort:count")
		local names = {}
		for _, e in ipairs(rows) do names[#names + 1] = tostring(e.name) end
		check(#rows == 3 and rows[1].name == "Total deaths" and rows[2].name == "Deaths from falling",
			"@statistic death sort:count: the most first: " .. table.concat(names, ", "))
	end

	do -- since login (1.13.6): the numbers at login kept per character; what moved since, on its row
		local r = Rows()
		check(ST.Start() == nil and ST.Change(60) == nil and r[60].detail == ns.Detail("42", "Deaths"), "no start taken: nothing said")
		-- nothing counted yet at login: waits for the game's numbers
		local saved = { VALUES[60], VALUES[112], VALUES[328] }
		VALUES[60], VALUES[112], VALUES[328] = "--", "--", "--"
		T.Fire("PLAYER_ENTERING_WORLD", true, false)
		T.FlushAll()
		check(ST.Start() == nil, "nothing counted yet: not taken")
		VALUES[60], VALUES[112], VALUES[328] = saved[1], saved[2], saved[3]
		T.Fire("CRITERIA_UPDATE")
		T.Fire("CRITERIA_UPDATE") -- (one try for several counts: review 1.13.10)
		T.FlushAll()
		local s = ST.Start()
		check(s and s.v[60] == 42 and s.v[328] == 123405 and s.v[107] == nil, "taken once the game counts (no zeros kept): " .. tostring(s and s.v[60]))
		VALUES[60] = "45"
		VALUES[328] = GOLD:gsub("^12", "13")
		T.Fire("CRITERIA_UPDATE")
		r = Rows()
		check(ST.Change(60) == 3 and r[60].detail == ns.Detail("45", L["%s since login"]:format("+3"), "Deaths"),
			"what moved, on its row: " .. tostring(r[60].detail))
		check(r[328].detail:find(L["%s since login"]:format("+" .. ns.Money(10000, true)), 1, true), "money as money: " .. tostring(r[328].detail))
		check(r[112].detail == ns.Detail("3", "Deaths"), "not moved: nothing said")
		local function Pass(word, e) local f = F.Parse(word) return f ~= nil and F.Pass(e, { f }) end
		check(Pass("is:changed", r[60]) and not Pass("is:changed", r[112]), "is:changed")
		check(Pass("since:login", r[60]) and not Pass("since:login", r[112]), "since:login")
		check(not Pass("older:login", r[60]), "older:login: not one that moved")
		check(not Pass("since:1h", r[60]) and not Pass("since:today", r[60]), "(review 1.13.10) other times: a statistic's moves aren't dated")
		local rows = T.UI:Search("@statistic is:changed sort:change")
		check(#rows == 2 and rows[1].key == 328 and rows[2].key == 60, "sort:change: the most first: " .. tostring(rows[1] and rows[1].name))
		local at = s.at
		T.Fire("PLAYER_ENTERING_WORLD", false, true)
		T.FlushAll()
		check(ST.Start().at == at and ST.Start().v[60] == 42, "a /reload keeps the session's start")
		T.Fire("PLAYER_ENTERING_WORLD", true, false)
		check(ST.Start() == nil and ST.Change(60) == nil, "(review 1.13.10) a login forgets the last session's start at once")
		T.Fire("PLAYER_ENTERING_WORLD", false, true) -- (a /reload before the new one is taken: taken all the same)
		T.FlushAll()
		check(ST.Start().v[60] == 45 and ST.Change(60) == 0, "a login starts again")
		local function Line(text) local q = ST.Question(text) return q and ST.Line(q) end
		check(Line("todays stats") == "@statistic is:changed sort:change " and Line("stats this session") == "@statistic is:changed sort:change "
			and Line("what have i done today") == "@statistic is:changed sort:change " and Line("my stats since login") == "@statistic is:changed sort:change ",
			"since login, asked: " .. tostring(Line("todays stats")))
		check(ST.Question("what have i done") == nil and ST.Question("quests done today") == nil, "not its own: no session said; quests")
		check(Line("how many times have i died today") == "@statistic is:changed death sort:change ", "(review 1.13.10) today: what moved: "
			.. tostring(Line("how many times have i died today")))
		check(ST.Question("how much gold do i have") == nil and ST.Question("how many quests have i got") == nil
			and ST.Question("how much gold have i looted") ~= nil and Line("my statistics gold do i have") == "@statistic gold ",
			"(review 1.13.10) what you have now isn't a statistic, unless it's said")
		check(ST.Footer({ session = true }) == L["What moved since you logged in (%s), the most first"]:format(L["just now"]), "its footer")
		check(ST.None({ session = true })[1].name == L["Nothing counted since you logged in"], "none moved")
		VALUES[60], VALUES[328] = "42", GOLD
	end

	do -- the start is read several times, a few a frame, the list not made for it; no false gains
		local p, collect, made = ns.providers.statistics, ST.Collect, 0
		ST.Collect = function() made = made + 1 return collect() end
		p._dirty = true
		-- the game sends some of the numbers late, and you kill things from the first second
		VALUES[60], VALUES[112], VALUES[328] = "42", "--", "--"
		local after = C_Timer.After
		local stopWas, t = rawget(_G, "debugprofilestop"), 0
		_G.debugprofilestop = function() return 0 end -- (no time passes: a reading in one frame)
		local pending = {}
		C_Timer.After = function(s, f) pending[#pending + 1] = { s, f } end
		local function Next() local x = table.remove(pending, 1) if x then x[2]() end return x and x[1] end
		local function Event(...) ST.watch:GetScript("OnEvent")(ST.watch, ...) end -- (its own frame alone: other parts' timers aside)
		Event("PLAYER_ENTERING_WORLD", true, false)
		check(Next() == ST.START_DELAY and ST.Start() == nil, "read a moment after login, not taken from the first reading")
		VALUES[60] = "44" -- (two deaths since)
		Event("CRITERIA_UPDATE")
		VALUES[112], VALUES[328] = "3", GOLD -- (sent late)
		check(Next() == ST.PASS_GAP and ST.Start() == nil and ST.Change(328) == nil, "still reading: nothing said")
		while #pending > 0 do Next() end
		C_Timer.After = after
		check(ST.Start() ~= nil and ST.Change(328) == 0 and ST.Change(112) == 0, "numbers sent late are the start, not a gain: "
			.. tostring(ST.Change(328)) .. " / " .. tostring(ST.Change(112)))
		check(ST.Change(60) == 2, "what you did while they were read counts: " .. tostring(ST.Change(60)))
		check(made == 0, "the list isn't made for it: " .. made)
		-- a frame's share spent: the rest the next frame
		_G.debugprofilestop = function() t = t + 5 return t end
		local frames = 0
		C_Timer.After = function(s, f) if s == 0 then frames = frames + 1 end return after(s, f) end
		T.Fire("PLAYER_ENTERING_WORLD", true, false)
		T.FlushAll()
		C_Timer.After, _G.debugprofilestop = after, stopWas
		check(frames >= 3 and ST.Start().v[60] == 44, "spread over frames: " .. frames)
		ST.Collect = collect
		VALUES[60], VALUES[328] = "42", GOLD
	end
end)

ns.db.statsAtLogin = was.start
_G.UnitGUID = was.guid
ST.ForgetGuid()
_G.GetStatisticsCategoryList, _G.GetCategoryInfo, _G.GetCategoryNumAchievements = was.list, was.info, was.num
_G.GetStatistic, _G.GetAchievementInfo, ns.Print = was.stat, was.ach, was.print
ns:Changed("statistics")
check(ok, "statistics tests ran: " .. tostring(err))
