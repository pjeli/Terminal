-- An Advanced line read back in plain words (0.66.9, the player: "the explain; reverse Alt+`"): .explain. Explain.lua
-- (E.Explain).
local T = ...
local ns, check = T.ns, T.check
local E = ns.Easy

io.write("[explain: an Advanced line in plain words]\n")
do
	local CASES = {
		{ "@npc is:vendor sells:arrow faction:friendly sort:distance", "Friendly vendors, that sell arrow, nearest first" },
		{ "@item q:rare+ lvl:20-30 sort:quality,-level", "Rare or better items, level 20-30, best quality first, then highest level first" },
		{ "@questie lvl:me+3 -is:done", "Quests, 3 levels above yours, not done" },
		{ "@mail older:20d", "Mail, older than 20 days" },
		{ "@drop since:yesterday older:today", "Loot you saw drop, since yesterday, from before today" },
		{ "@mailbox sort:distance | first 3", "Mailboxes, nearest first, the first 3" },
		{ "in:bags | sum value", "Everything, in bags, the value summed up" },
		{ "linen value:>1g", "Everything matching linen, worth over 1g" },
		{ "@item is:upgrade sort:best >> party", "Upgrades for you, biggest upgrades first, sent to party" },
		{ "@questie lvl:me-2..me+3", "Quests, from 2 levels below yours to 3 levels above yours" },
		{ "type:sword|type:axe", "Sword or axe" },
		-- (review) a time ago said as one: not "since 3 days", "since 1 hours"
		{ "@drop since:3d", "Loot you saw drop, in the last 3 days" },
		{ "@drop since:1h", "Loot you saw drop, in the last hour" },
		{ "@mail older:1d", "Mail, older than 1 day" },
		-- (1.0.86, review) the units .explain says are filters too
		{ "@mail older:2weeks", "Mail, older than 2 weeks" },
		-- (review) a "not" over a | list, each piece's own "-", and "&" parts, as the search reads them
		{ "-q:poor|type:sword", "Everything, not poor or sword" },
		{ "-is:boe|-is:soulbound", "Everything, not bind on equip or not soulbound" },
		{ "is:boe|-q:poor", "Everything, bind on equip or not poor" },
		{ "q:rare&type:sword|q:rare&type:axe", "Everything, rare and sword or rare and axe" },
	}
	check(E.SayFilter("q:rare&type:sword|q:epic&-type:axe") == "rare and sword or epic and not axe",
		"one filter said: & parts joined with and: " .. tostring(E.SayFilter("q:rare&type:sword|q:epic&-type:axe")))
	check(E.SayFilter("stat:|") == nil and E.SayFilter("stat:") == nil, "a filter with no value: nothing to say")
	for _, c in ipairs(CASES) do
		local got = E.Explain(c[1])
		check(got == c[2], ("%q:\n    want %q\n    got  %q"):format(c[1], c[2], tostring(got)))
	end
	check(E.Explain("") == nil and E.Explain("   ") == nil, "nothing typed: nothing to say")
	-- (0.68.9, review: a fuzz) a filter whose value is only bars has nothing to say, and no error
	local okBars, bars = pcall(E.Explain, "rare sword stat:||")
	check(okBars and type(bars) == "string" and E.SayFilter("stat:|") == nil, "stat:|| explained without an error: " .. tostring(bars))
	-- (review, 1.0.38) the newer filters said in words; @loot "loot"
	check(not E.SayFilter("source:quest"):find("source:", 1, true) and E.SayFilter("is:reward") ~= "reward" and E.SayFilter("is:canbuy") ~= "canbuy"
		and E.SayFilter("sort:standing") ~= nil and not tostring(E.KindNoun("loot")):find("dungeon", 1, true),
		"source:, is:reward, is:canbuy, sort:standing said; loot: " .. tostring(E.KindNoun("loot")))
	local sv = table.concat(ns.Filters.ValuesFor("sort", "@reputation ") or {}, " ")
	check(sv:find("standing", 1, true) and table.concat(ns.Filters.VALUES.source, " "):find("other", 1, true), "Tab: sort:standing for @reputation, source:other: " .. sv)
	-- (review, 1.0.32) as F.Parse reads them: "-a|b" neither, "-a|-b" each piece's own "not"
	local both, own = E.SayFilter("-is:quest|is:boe"), E.SayFilter("-is:quest|-is:boe")
	check(type(both) == "string" and type(own) == "string" and both ~= own and not own:find("-", 1, true)
		and select(2, own:gsub(ns.L["not %s"]:format(""), "")) == 2, "-a|b and -a|-b said apart: " .. tostring(both) .. " / " .. tostring(own))
	-- the command: a line, or the last one run
	local cmd = ns:FindCommand("explain")
	local out = cmd.run("@npc is:innkeeper sort:distance", ns)
	check(out[2] and out[2]:find("Innkeepers, nearest first", 1, true), ".explain <line>: " .. tostring(out[2]))
	ns:RecordHistory("@mail is:unread")
	out = cmd.run("", ns)
	check(out[1] == "@mail is:unread" and out[2]:find("Unread mail", 1, true), ".explain: the last line run: " .. tostring(out[2]))
	-- (review) the last line in plain words: explained as Advanced writes it, not word for word
	ns:RecordHistory("the 3 nearest mailboxes")
	out = cmd.run("", ns)
	check(out[1] ~= "the 3 nearest mailboxes" and not tostring(out[2]):find("matching the 3 nearest", 1, true),
		".explain: a Simple line as Advanced writes it: " .. tostring(out[1]) .. " / " .. tostring(out[2]))
	check(ns.Bar.SpecLabel("since:3d", "since:3d") == ns.L["In the last %s"]:format("3 " .. ns.L["days"]), "the bar says it so too: " .. tostring(ns.Bar.SpecLabel("since:3d", "since:3d")))
end

io.write("[explain: the pointer on an Advanced line]\n")
do
	local UI = T.UI
	UI:Open(""); T.FlushAll()
	UI:SetQuery("@npc is:innkeeper sort:distance"); T.FlushAll()
	local shown = {}
	-- (Terminal's own tooltip, never the game's GameTooltip: review)
	local tip = UI.BusyTip()
	local addLine = tip.AddLine
	tip.AddLine = function(_, l) shown[#shown + 1] = l end
	UI.hit.scripts.OnEnter(UI.hit)
	check(shown[1] == "Innkeepers, nearest first" and tip.text == ns.L["In plain words"], "hovered: said in plain words: " .. tostring(shown[1]))
	UI.hit.scripts.OnLeave(UI.hit)
	shown = {}
	UI:SetQuery("hogger"); T.FlushAll()
	UI.hit.scripts.OnEnter(UI.hit)
	check(#shown == 0, "plain words: nothing to say")
	-- (review) the line changed with the pointer still on it: said again
	UI:SetQuery("@mail is:unread"); T.FlushAll()
	UI.hit.scripts.OnEnter(UI.hit)
	shown = {}
	UI:SetQuery("@npc is:innkeeper sort:distance"); T.FlushAll()
	check(shown[1] == "Innkeepers, nearest first", "typed on with the pointer on it: said again: " .. tostring(shown[1]))
	UI.hit.scripts.OnLeave(UI.hit)
	tip.AddLine = addLine
	UI:Hide(); T.FlushAll()
end

io.write("[explain: the newest lists and filters]\n")
do
	local E, L = T.ns.Easy, T.ns.L
	for line, want in pairs({
		["@camp is:unknown sort:list"] = L["camp features"], ["@itemuse does:waterwalk"] = L["that do this: %s"]:format(T.ns.ItemUses.LABEL.waterwalk),
		["@rotation spec:fury"] = L["of the %s spec"]:format("fury"), ["@rotation part:aoe"] = L["several targets"], ["@rotation build:hemo"] = L["with %s"]:format("Slice and Dice"),
		["@writ buycost:<1g"] = L["costing %s"]:format(L["under %s"]:format("1g")), ["@footlocker sort:-need"] = L["the most skill needed first"],
		["@loot is:newlook"] = L["with a look you don't have"], ["@map fish:deviate"] = L["where you can fish %s"]:format("deviate"), ["@supply is:owned"] = L["you have"],
	}) do
		local said = E.Explain(line) or "nil"
		T.check(said:lower():find(want:lower(), 1, true) ~= nil and not said:find("%a:%S"), line .. ": " .. said)
	end
end
