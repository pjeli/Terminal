-- @statistic (1.13.3, the player's pick from the 2026-12-01 addon survey's gaps): your statistics as the Character
-- window's Statistics tab counts them (Providers/Statistics.lua): one row each with its value, read when drawn and
-- forgotten when a count moves; Enter points at the tab, Shift+Enter "Total deaths: 42" in the chat box; "how many
-- times have i died", "how much gold have i looted", "my statistics".
local T = ...
local ns, check = T.ns, T.check
local ST, L = ns.Statistics, ns.L

io.write("[statistics: the Statistics tab's counts]\n")

-- the game as the tests have it: two categories (Deaths inside Character), four statistics
local GOLD = "12 |TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t 34 |TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t 5 |TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t"
local CATS = { [130] = { "Character", -1 }, [122] = { "Deaths", 130 } }
local LISTED = { [130] = { 328 }, [122] = { 60, 107, 112 } }
local NAMES = { [60] = "Total deaths", [107] = "Deaths from drowning", [112] = "Deaths from falling", [328] = "Gold looted" }
local VALUES = { [60] = "42", [107] = "--", [112] = "3", [328] = GOLD }
local asked = 0
local was = { list = rawget(_G, "GetStatisticsCategoryList"), info = _G.GetCategoryInfo, num = _G.GetCategoryNumAchievements,
	stat = rawget(_G, "GetStatistic"), ach = _G.GetAchievementInfo, print = ns.Print }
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

	do -- Shift+Enter: "Total deaths: 42" in the chat box; Enter: the character key, the tab pointed at
		local r = Rows()
		check(ST.ChatText(r[60]) == "Total deaths: 42" and ST.ChatText(r[328]) == "Gold looted: 12g 34s 5c",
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
end)

_G.GetStatisticsCategoryList, _G.GetCategoryInfo, _G.GetCategoryNumAchievements = was.list, was.info, was.num
_G.GetStatistic, _G.GetAchievementInfo, ns.Print = was.stat, was.ach, was.print
ns:Changed("statistics")
check(ok, "statistics tests ran: " .. tostring(err))
