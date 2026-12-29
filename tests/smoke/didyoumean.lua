-- "Did you mean...?" (0.56.2, the player's ask): a plain-words search that finds nothing offers the closest phrases
-- Terminal understands, or the category a word names; .missed keeps the searches that found nothing (Search/Questions/DidYouMean.lua).
local T = ...
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local L, DYM = ns.L, ns.DidYouMean

local function Rows()
	local t = {}
	for _, e in ipairs(UI.Results()) do t[#t + 1] = tostring(e.name) .. "/" .. tostring(e.kind) end
	return table.concat(t, " | ")
end

io.write("[didyoumean: suggestions when nothing is found, .missed]\n")
do
	local save = { easy = ns.db.easyMode, missed = ns.db.missed }
	ns.db.missed = nil
	check(DYM.Distance("inkeeper", "innkeeper", 2) == 1 and DYM.Distance("hearhtstone", "hearthstone", 2) == 1
		and DYM.Distance("abc", "xyz", 1) == 2, "the edit distance (a letter added, two swapped; past the cap: cap + 1)")
	check(DYM.Close("innkeepers", "innkeeper") and DYM.Close("durabilty", "durability") and not DYM.Close("dont", "done")
		and not DYM.Close("mail", "main"), "close words: plurals and a letter or two off; short words exactly")
	ns.db.easyMode = true; UI:EasyChanged()

	-- a misspelt word Terminal knows: the line put right, selected for Enter
	UI:Open("durabilty"); FlushAll()
	local res = UI.Results()
	check(res[1] and res[1].noActivate and res[2] and res[2].kind == "suggestion" and res[2].name == "durability",
		"durabilty: nothing, and durability offered: " .. Rows())
	check(UI.sel == 2, "the suggestion is selected (Enter takes it): " .. tostring(UI.sel))
	-- taken: searched, kept by .missed (what was typed and what was taken); Shift+Left back to what was typed
	res[2].activate(res[2]); FlushAll()
	check(UI.edit:GetText() == "durability", "Enter: its search: " .. UI.edit:GetText())
	local m = ns.db.missed and ns.db.missed[1]
	check(m and m.t == "durabilty" and m.took == "durability" and m.n == 1, ".missed keeps it and what was taken: " .. tostring(m and m.t))
	UI:WalkBack(); FlushAll()
	check(UI.edit:GetText() == "durabilty", "Shift+Left: back to what was typed: " .. UI.edit:GetText())
	UI:Hide(); FlushAll()
	check(#ns.db.missed == 1 and ns.db.missed[1].n == 2, "closed on it again: counted, not kept twice: " .. #ns.db.missed)

	-- a phrase it's like, by the words they share
	UI:Open("flight paths i dont have"); FlushAll()
	-- (1.0.54, the reach audit: "i dont have" reads as not learned, so the flight paths themselves, not a suggestion)
	check(Rows():find("/flight", 1, true) and not Rows():find("suggestion", 1, true) and not Rows():find("done", 1, true),
		"flight paths i dont have: the unlearned flight paths: " .. Rows():sub(1, 120))
	-- a word every phrase has isn't enough
	UI:SetQuery("my atunements"); FlushAll()
	check(not Rows():find("my mail", 1, true), "my atunements: not my mail: " .. Rows())
	-- a category's name searched as a word: that category, with the rest (only one that has it)
	UI:SetQuery("commands reload"); FlushAll()
	local look
	for _, e in ipairs(UI.Results()) do if e.catId then look = e end end
	check(look and look.name == L["Look in %s: %s"]:format(L["Commands"], "reload"), "commands reload: look in Commands: " .. Rows())
	look.activate(look); FlushAll()
	check(UI.edit:GetText() == "reload" and UI.category == "commands", "Enter: reload, in Commands: " .. UI.edit:GetText() .. " " .. tostring(UI.category))
	UI:SetQuery("settings qwzx"); FlushAll()
	for _, e in ipairs(UI.Results()) do check(not e.catId, "settings qwzx: no Look in Settings (nothing there)") end
	-- nothing near: the note alone; closed on it: kept
	UI:SetQuery("qwzx"); FlushAll()
	check(#UI.Results() == 1, "qwzx: the note alone: " .. Rows())
	UI:Hide(); FlushAll()
	check(ns.db.missed[1].t == "qwzx" and ns.db.missed[1].n == 1, "closed on nothing found: kept, the newest first")

	-- Advanced mode: no suggestions (its words are its syntax)
	ns.db.easyMode = false; UI:EasyChanged()
	UI:Open("durabilty"); FlushAll()
	for _, e in ipairs(UI.Results()) do check(e.kind ~= "suggestion", "Advanced mode: no suggestions") end
	UI:Hide(); FlushAll()

	-- .missed: the list, each with how often; one tried again; clear
	local c = ns.commands.missed
	local list = c.complete("")
	check(list[1][1] == "qwzx" and list[3][1] == "durabilty" and tostring(list[3][2]):find(L["%d times"]:format(2), 1, true)
		and tostring(list[3][2]):find("durability", 1, true) and list[#list][1] == "clear", ".missed lists them: " .. tostring(list[3][2]))
	-- (0.56.4, the player: Enter on ".missed" printed and stayed open) Enter: the list in the chat window, Terminal closed;
	-- a search picked from its list: Terminal stays open on it
	local said = {}
	local outWas = ns.Output
	ns.Output = function(_, l) said[#said + 1] = l end
	UI:Open(".missed"); FlushAll()
	UI:Activate(1); FlushAll()
	check(#said == 1 and not UI:IsShown(), ".missed: said, and closed: " .. #said .. " " .. tostring(UI:IsShown()))
	UI:Open(".missed "); FlushAll()
	local qi
	for i, e in ipairs(UI.Results()) do if e.argLine == "qwzx" then qi = i end end
	if qi then UI:Activate(qi); FlushAll() end
	check(qi and UI:IsShown() and UI.edit:GetText() == "qwzx", "a search from its list: open on it: " .. tostring(qi) .. " " .. UI.edit:GetText())
	UI:Hide(); FlushAll()
	ns.Output = outWas
	local lines = c.run("")
	check(lines[2]:find("qwzx", 1, true) and #lines == 4, ".missed alone: the lines: " .. #lines)
	UI:Open(""); FlushAll()
	c.run("durabilty"); FlushAll()
	check(UI.edit:GetText() == "durabilty", ".missed <search>: tried again: " .. UI.edit:GetText())
	UI:Hide(); FlushAll()
	c.run("clear")
	check(#ns.db.missed == 0 and c.run("")[1] == L["No search has come up empty yet."], ".missed clear: forgotten")

	ns.db.easyMode, ns.db.missed = save.easy, save.missed
	UI:EasyChanged()
end

io.write("[didyoumean: \"nearest\" alone is no likeness (release review)]\n")
do
	local DYM = T.ns.DidYouMean
	T.check(DYM.Score("nearest inkeeper", "nearest dungeon") == 0 and DYM.Score("newest mail", "nearest dungeon") == 0,
		"\"nearest inkeeper\" isn't like \"nearest dungeon\" for sharing nearest alone")
	T.check(DYM.Distance("nearset", "nearest", 2) == 1 and DYM.Distance("kitten", "sitting", 3) == 3 and DYM.Distance("abc", "abc", 1) == 0,
		"the distance, its rows used again, still right")
end
io.write("[didyoumean: the questions' examples, short slips, only a line that leads somewhere]\n")
do
	local save = { easy = ns.db.easyMode, missed = ns.db.missed, xp = ns.XpRate.Question }
	ns.db.easyMode = true; UI:EasyChanged()
	DYM.Forget()
	local known = {}
	for _, p in ipairs(DYM.Phrases()) do known[p] = true end
	check(known["free keys"] and known["what did i sell"] and known["my corpse"] and known["xp per hour"], "the questions' examples are phrases")
	check(not known["copy keybinds from plamen"] and not known["thorium belt > mats"], "not the ones naming a character, nor a chain's syntax")
	-- (an example whose question doesn't take it here isn't offered)
	ns.XpRate.Question = function() return nil end
	DYM.Forget()
	local offered = {}
	for _, r in ipairs(DYM.Rows("xp per hor")) do offered[r.name] = true end
	ns.XpRate.Question = save.xp
	DYM.Forget()
	check(not offered["xp per hour"], "an example its question doesn't take now: not offered")
	-- (1.14.10) the questions aren't asked their examples to know the phrases, only those about to be offered
	local asked, was = 0, {}
	for _, a in ipairs(UI._Scan.ANSWERS) do was[a] = a.ask; a.ask = function(...) asked = asked + 1 return was[a](...) end end
	DYM.Phrases()
	local all = asked
	asked = 0
	DYM.Forget(); DYM.ShortSlip("free kyes", DYM.Phrases())
	local slip = asked
	for a, f in pairs(was) do a.ask = f end
	DYM.Forget()
	check(all == 0 and slip == 1, "no question asked for the phrases, one for the slip offered: " .. all .. ", " .. slip)
	local function Offered(line)
		UI:Open(""); UI:SetQuery(line); FlushAll()
		local t = {}
		for _, e in ipairs(UI.Results()) do if e.kind == "suggestion" then t[#t + 1] = tostring(e.name) end end
		return table.concat(t, " | ")
	end
	for line, want in pairs({ ["free kyes"] = "free keys", ["xp per hor"] = "xp per hour", ["what did i sel"] = "what did i sell",
		["where should i levl"] = "where should i level", ["lockboxs i can open"] = "lockboxes i can open" }) do
		check(Offered(line):find(want, 1, true) == 1, line .. ": " .. want .. " offered: " .. Offered(line))
	end
	check(Offered("where is my corps"):find("corpse", 1, true), "where is my corps: under a \"where\" that finds nothing too: " .. Offered("where is my corps"))
	check(DYM.Corrected("do i have a mount", { have = true, mounts = true }) == nil and DYM.Corrected("do i have a muont", { have = true, mount = true }) ~= nil,
		"a word whose plural is known isn't a slip")
	-- a line put right that finds nothing: not offered
	for line, not_ in pairs({ ["how do i enchant my weapon"] = "merchant", ["how do i level faster"] = "master", ["how do i level fishing"] = "missing" }) do
		check(not Offered(line):find(not_, 1, true), line .. ": not \"" .. not_ .. "\": " .. Offered(line))
	end
	check(DYM.Leads("durability") and not DYM.Leads("how do i merchant my weapon") and not DYM.Leads("qwzx"), "leads somewhere: a question; not a line of words nothing has")
	check(DYM.ShortSlip("my bat", { "my bag" }) == nil and DYM.ShortSlip("free kyes", { "free keys" }) == "free keys", "a short word's slip: not in \"my bat\", nothing else said")
	-- looking whether it leads somewhere leaves the terminal's own search as it was
	UI:Open(""); UI:SetQuery("qwzx"); FlushAll()
	local was = { UI.whyQ, UI.category, UI.answerNote, ns.Filters.loading, UI.sliceUntil }
	DYM.Forget(); DYM.Leads("durability")
	check(UI.whyQ == was[1] and UI.category == was[2] and UI.answerNote == was[3] and ns.Filters.loading == was[4] and UI.sliceUntil == was[5],
		"the terminal's own search left as it was")
	-- a keystroke more: only what changed is compared again
	local n = 0
	local old, mask, count = debug.gethook()
	local function Cost(f) n = 0; debug.sethook(function() n = n + 1000 end, "", 1000); f(); debug.sethook(old, mask, count) return n end
	DYM.Forget(); DYM.Rows("how do i enchant my weapon")
	local again = Cost(function() DYM.Rows("how do i enchant my weapon") end)
	check(again < 200000, "asked again: " .. again .. " instructions")
	UI:Hide(); FlushAll()
	ns.db.easyMode, ns.db.missed = save.easy, save.missed
	UI:EasyChanged()
	DYM.Forget()
end

io.write("[didyoumean: whether a line put right finds something, a frame's share at a time (1.14.10)]\n")
do
	local save = { easy = ns.db.easyMode, missed = ns.db.missed, create = coroutine.create, prof = _G.debugprofilestop, step = UI.StepSearch }
	local back = T.KeepLists()
	local rows = {}
	for i = 1, 6000 do rows[i] = { name = "Zorbel " .. i, key = i, text = "a row of many " .. i % 50 } end
	ns:RegisterProvider("zorb", { label = "Zorb", aliases = { "zorb" }, collect = function() return rows end })
	ns:GetEntries(ns.providers.zorb)
	ns.db.easyMode = true; UI:EasyChanged()
	-- the line put right, "merchant dungeon weapon": every list searched for it
	local LINE = "merchnat dungeon weapon"
	DYM.Forget()
	local known = {}
	for _, r in ipairs(DYM.Rows(LINE)) do known[#known + 1] = r.name end
	-- (a clock of instructions: 1000 of them are 0.1 ms, so a slice of 6 ms is 60,000; the coroutines in it too)
	local ticks = 0
	coroutine.create = function(fn)
		local co = save.create(fn)
		debug.sethook(co, function() ticks = ticks + 1; if ticks > 200000 then error("INSTRUCTION LIMIT HIT", 2) end end, "", 1000)
		return co
	end
	_G.debugprofilestop = function() return ticks / 10 end
	local longest, slices, leads, looks = 0, 0, DYM.Leads, 0
	DYM.Leads = function(...) looks = looks + 1 return leads(...) end
	UI.StepSearch = function(self, job)
		local at = ticks
		local a, b = save.step(self, job)
		longest, slices = math.max(longest, ticks - at), slices + 1
		return a, b
	end
	DYM.Forget(); ns.entriesGen = ns.entriesGen + 1
	UI:Open(""); FlushAll(); longest, slices = 0, 0
	UI:SetQuery(LINE); FlushAll()
	local got = {}
	for _, e in ipairs(UI.Results()) do if e.kind == "suggestion" then got[#got + 1] = e.name end end
	check(looks > 0, "(the line put right was looked at)")
	-- (1.16.21) what Terminal understands is gathered with pauses too: it was one stretch, over a frame when it began late
	do
		local paused, until_ = 0, UI.sliceUntil
		DYM.Forget()
		UI.sliceUntil = -1
		local co = save.create(function() return DYM.Vocabulary() end)
		while coroutine.status(co) ~= "dead" do
			local fine = coroutine.resume(co)
			if not fine then break end
			paused = paused + 1
		end
		UI.sliceUntil = until_
		check(paused > 5, "the words known gathered in parts: " .. paused)
	end
	check(longest <= 80 and slices > 1, "no frame far over its share (60 thousand instructions): " .. longest .. " in " .. slices .. " frames")
	check(table.concat(got, "|") == table.concat(known, "|"), "the suggestions made all at once: " .. table.concat(got, "|") .. " / " .. table.concat(known, "|"))
	-- typed on while it looks: dropped, nothing of it left behind, and the next line's own look works
	local paused
	for frames = 1, 40 do
		DYM.Forget(); ns.entriesGen = ns.entriesGen + 1; looks = 0
		UI:SetQuery(""); FlushAll()
		UI:SetQuery(LINE)
		for _ = 1, frames do T.Flush() end
		if looks > 0 and UI.searchJob then paused = true break end
	end
	check(paused, "(caught while it looks)")
	check(not ns.Filters.loading and UI.sliceUntil == nil, "while it waits: the terminal's own search as it was")
	UI:SetQuery("free kyes"); FlushAll()
	check(UI.Results()[2] and UI.Results()[2].name == "free keys", "typed on: the new line's suggestion: " .. tostring(UI.Results()[2] and UI.Results()[2].name))
	-- an error in its search ends it alone
	local real = UI.SearchText
	UI.SearchText = function(self, text, ...) if rawget(self, "results") and self ~= UI then error("made up") end return real(self, text, ...) end
	DYM.Forget(); ns.entriesGen = ns.entriesGen + 1
	UI:SetQuery(LINE); FlushAll()
	UI.SearchText = real
	check(UI.Results()[1] and UI.Results()[1].missedText == LINE, "an error in it: nothing found is still said: " .. tostring(UI.Results()[1] and UI.Results()[1].name))
	UI:Hide(); FlushAll()
	DYM.Leads, UI.StepSearch, coroutine.create, _G.debugprofilestop = leads, save.step, save.create, save.prof
	back()
	ns.entriesGen = ns.entriesGen + 1
	ns.db.easyMode, ns.db.missed = save.easy, save.missed
	UI:EasyChanged()
	DYM.Forget()
end
