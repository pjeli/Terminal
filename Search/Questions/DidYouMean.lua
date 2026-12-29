local ns = select(2, ...)
local L = ns.L

-- "Did you mean...?": when a plain-words search finds nothing at all ("Nothing has that"), the phrases Terminal
-- understands that are closest to it come under the note, each a row Enter searches:
--
--   a spelling put right   "nearest inkeeper"         -> nearest innkeeper (each word not known, the closest known word)
--   a phrase it's like     "flight paths i dont have" -> unlearned flight paths (the examples, by the words they share)
--   a category named       "commands reload"          -> Look in Commands: reload (a category's name searched as a
--                                                        word; only when the category has it)
--
-- The words it knows: Simple mode's examples (those whose addon is there, and the ones made for your character), the
-- questions' (Scan.ANSWERS' `examples`, those answered here), its everyday words (Easy.WORDS) and the categories' names.
-- A line put right is offered only when it leads to an answer (DYM.Leads): "how do i enchant my weapon" isn't "how do i
-- merchant my weapon". Shift+Left comes back to what you typed.
--
-- .missed: the searches that found nothing, kept here (TerminalDB.missed, never sent anywhere) so you can see which
-- words you reach for: one is kept when Terminal closes on "Nothing has that", or when a suggestion is taken (and
-- which). `.missed <search>` tries one again; `.missed clear` forgets them.

local DYM = {}
ns.DidYouMean = DYM

local Lower = ns.Lower
DYM.MAX = 3 -- suggestions under the note
DYM.KEEP = 50 -- searches kept by .missed
DYM.MIN_SCORE = 0.5 -- a phrase shares at least half of the words (of the longer one)

-- (words that say little: left out when phrases are compared)
local STOP = {}
for w in ("the a an of to for is are do does i me can in on at"):gmatch("%S+") do STOP[w] = true end
-- (words a phrase may share, but not on their own: "my atunements" isn't "my mail")
local WEAK = {}
-- ("nearest" too: "nearest inkeeper" isn't "nearest dungeon"; release review)
-- (and the questions' own little words: "how many slots do i have" isn't "how many linen do i have")
for w in ("my what whats where how who which when should could will get nearest nearby closest farthest furthest many much have need did"):gmatch("%S+") do WEAK[w] = true end

local function Words(s)
	local out = {}
	for w in Lower(tostring(s or "")):gsub("'", ""):gmatch("[^%s%p]+") do out[#out + 1] = w end
	return out
end
DYM.Words = Words
-- (a phrase's words, and those of them that say something, split once: every phrase is compared on a keystroke that finds
-- nothing)

local split = {}
-- (and what a typed word was found to be: close to a phrase's word or not, its nearest known word; most of the line is the
-- same on the next keystroke. Forgotten with the phrases, and past 100 words)
local closeTo, nearest, typedWords = {}, {}, 0
local function Forget() split, closeTo, nearest, typedWords = {}, {}, {}, 0 end
local function Split(phrase)
	local s = split[phrase]
	if not s then
		s = { all = Words(phrase), said = {} }
		for _, w in ipairs(s.all) do if not STOP[w] then s.said[#s.said + 1] = w end end
		split[phrase] = s
	end
	return s
end

--- The edit distance between two words (letters added, dropped, changed or two swapped), or `cap` + 1 past `cap`.
--- (Fuzzy.distance's, the close spellings': one algorithm; it runs for every known word on a keystroke that found
--- nothing. a copy of it was kept here, a quarter slower)
local function Distance(a, b, cap)
	return ns.Fuzzy.distance(a, b, 1, #b, cap) or cap + 1
end
DYM.Distance = Distance

-- (how many letters a word may be off by: none under 5 letters, one up to 6, two from 7)
local function Allowed(w) return (#w >= 7 and 2) or (#w >= 5 and 1) or 0 end
local function Single(w) return (#w > 3 and w:sub(-1) == "s") and w:sub(1, -2) or w end

--- Do these two words say the same (the same, a plural, or a close spelling)?
local function Close(a, b)
	if a == b then return true end
	local sa, sb = Single(a), Single(b)
	if sa == sb then return true end
	local cap = Allowed(#sa >= #sb and sa or sb) -- (by the longer: "levl" is "level", "dont" isn't "done")
	return cap > 0 and math.abs(#sa - #sb) <= cap and Distance(sa, sb, cap) <= cap
end
DYM.Close = Close
local function CloseKept(typed, w)
	local of = closeTo[typed]
	if not of then
		if typedWords >= 100 then closeTo, nearest, typedWords = {}, {}, 0 end
		of = {}
		closeTo[typed], typedWords = of, typedWords + 1
	end
	local got = of[w]
	if got == nil then got = Close(typed, w); of[w] = got end
	return got
end

----------------------------------------------------------------------
-- What Terminal understands
----------------------------------------------------------------------

-- (in the terminal's own search, and its share of the frame spent: the rest in the next frame. Never under a pcall)
local function Pause()
	local UI = ns.UI
	if UI and UI.sliceUntil and debugprofilestop and coroutine.running() and debugprofilestop() > UI.sliceUntil then coroutine.yield(UI.Results()) end
end

-- a question's example -> the question's entry, and whether it takes the example now
local entryOf, takes = {}, {}
--- The phrases to suggest: Simple mode's examples you could use now (their addon there), your own, and the questions'
--- examples (whether the question takes one now, a list or an addon it needs there, is asked when it's about to be
--- offered, DYM.Taken: asking all of them read every quest's reputation, giver and boss on a keystroke; 1.14.10).
function DYM.Phrases()
	local E = ns.Easy
	local out, seen = {}, {}
	entryOf, takes = {}, {}
	local function add(s)
		if type(s) ~= "string" or seen[s] then return end
		seen[s] = true
		out[#out + 1] = s
	end
	local has = E and E.HasForExample or function() return true end
	for _, x in ipairs(E and E.SIMPLE or {}) do
		if not x.tip and has(x[2]) then add(x[1]) end
	end
	local ok, mine = pcall(function() return E and E.PersonalTagged and E.PersonalTagged(false) end)
	for _, x in ipairs(ok and type(mine) == "table" and mine or {}) do add(x[1]) end
	local Scan = ns.UI and ns.UI._Scan
	for _, a in ipairs(Scan and Scan.ANSWERS or {}) do
		for _, s in ipairs(not a.namesExamples and a.examples or {}) do
			if not s:find("[>@|:]") and not seen[s] then entryOf[s] = a; add(s) end
		end
	end
	return out
end

--- Is a phrase one to offer now? A question's example only while the question takes it.
function DYM.Taken(phrase)
	local a = entryOf[phrase]
	if not a then return true end
	if takes[phrase] == nil then
		local ok, q = pcall(a.ask, phrase)
		takes[phrase] = ok and q and true or false
	end
	return takes[phrase]
end

--- Every word Terminal knows: the phrases' words and Simple mode's everyday words. A set. (Not the categories' names:
--- searched, they find nothing; "Look in" says them, DYM.Categories.)
function DYM.Vocabulary(phrases)
	local E = ns.Easy
	local set = {}
	for i, p in ipairs(phrases or DYM.Phrases()) do
		if i % 64 == 0 then Pause() end -- (a frame's share each: hundreds of examples, 1.16.21)
		for _, w in ipairs(Words(p)) do set[w] = true end
	end
	Pause()
	for w in pairs(E and E.WORDS or {}) do
		if type(w) == "string" and not w:find("%s") then set[Lower(w)] = true end
	end
	return set
end

----------------------------------------------------------------------
-- The suggestions
----------------------------------------------------------------------

--- The line with each word Terminal doesn't know put right (the closest known word, none too far off), or nil when
--- nothing changed or a word is still unknown.
function DYM.Corrected(text, vocab)
	local words = Words(text)
	local changed = false
	for i, w in ipairs(words) do
		-- (a plural of a known word, or its singular, is no slip: "do i have a mount")
		Pause()
		if not vocab[w] and not vocab[Single(w)] and not vocab[w .. "s"] and #w >= 5 then -- (shorter ones: too many words are a letter apart, "dont" and "done")
			local kept = nearest[w]
			local best, bestD = kept and kept.of == vocab and kept.best or nil, nil
			local cap = Allowed(w)
			local n = 0
			for v in pairs(not (kept and kept.of == vocab) and vocab or {}) do
				n = n + 1
				if n % 64 == 0 then Pause() end
				if #v >= 5 and math.abs(#v - #w) <= cap then
					local d = Distance(w, v, cap)
					if d <= cap and (not bestD or d < bestD or (d == bestD and v < best)) then best, bestD = v, d end
				end
			end
			nearest[w] = { of = vocab, best = best }
			if best then words[i] = best; changed = true end
		end
	end
	-- (only a line Terminal would understand every word of: "wher should i levl" is no better than what was typed)
	for _, w in ipairs(words) do if not (vocab[w] or STOP[w] or vocab[Single(w)] or vocab[w .. "s"]) then return nil end end
	return changed and table.concat(words, " ") or nil
end

--- The phrase that is the line with a letter wrong in one short word ("free kyes": free keys; "xp per hor", "what did i
--- sel"), or nil. DYM.Corrected leaves words under five letters alone: too many are a letter apart; a whole phrase with
--- every other word the same (one of them saying something, or three of them) is no accident.
function DYM.ShortSlip(typed, phrases)
	local tw = Words(typed)
	if #tw < 2 then return nil end
	for _, p in ipairs(phrases) do
		local pw = Split(p).all
		if #pw == #tw then
			local slips, strong, same = 0, false, 0
			for i, t in ipairs(tw) do
				local w = pw[i]
				if t == w then same = same + 1; strong = strong or not (STOP[w] or WEAK[w])
				elseif slips == 0 and #t >= 3 and #w >= 3 and #t <= 5 and Distance(t, w, 1) <= 1 then slips = 1
				else slips = 2 break end
			end
			if slips == 1 and (strong or same >= 3) and DYM.Taken(p) then return p end
		end
	end
	return nil
end

-- (a search of its own, the terminal's left as it was: what Core/Ask.lua's answers search with)
local view
local function View()
	local fresh = {}
	for _, k in ipairs(ns.Ask and ns.Ask.FRESH or {}) do fresh[k] = true end
	local meta = { __index = function(_, k) if not fresh[k] then return ns.UI[k] end end }
	view = function() return setmetatable({ results = {}, RetryWhenLoaded = function() end }, meta) end
	return view()
end
local leadsOf, looking = { text = nil, gen = nil, yes = false }, false
-- what a search leaves for its own footer and retry, outside the view: { loading, fitMade, bonusLoading, wantedText }
local function Left()
	local F, BN = ns.Filters or {}, ns.Bonus or {}
	return { F.loading, F.fitMade, F.bonusLoading, BN.wantedText }
end
local function PutLeft(l)
	local F, BN = ns.Filters, ns.Bonus
	if F then F.loading, F.fitMade, F.bonusLoading = l[1], l[2], l[3] end
	if BN then BN.wantedText = l[4] end
end
--- Does searching this line find something, or does a question answer it? The last line asked of is kept while the lists
--- stay the same. Asked by the terminal's own search, it pauses when that would, a frame's share at a time (1.14.10:
--- done in one go it held a frame for up to 90 ms).
function DYM.Leads(text)
	local UI = ns.UI
	if looking or not (UI and UI.SearchText and ns.Ask) then return false end
	if leadsOf.text == text and leadsOf.gen == ns.entriesGen then return leadsOf.yes end
	local v = view and view() or View()
	local left = Left()
	local ok, rows
	if UI.sliceUntil and debugprofilestop and coroutine.running() then
		-- (a coroutine of its own: its pauses are passed on as the terminal's search's, not its rows, and an error ends it
		-- alone. While it waits all is as the terminal's search left it: typed on, it's never gone on with)
		local co, own = coroutine.create(function() return UI.SearchText(v, text) end), nil
		while true do
			looking = true
			if own then PutLeft(own) end
			ok, rows = coroutine.resume(co)
			looking = false
			if not ok or coroutine.status(co) == "dead" then break end
			own = Left()
			PutLeft(left)
			coroutine.yield(UI.Results())
			left = Left()
		end
	else
		local slice = UI.sliceUntil
		UI.sliceUntil, looking = nil, true
		ok, rows = pcall(UI.SearchText, v, text)
		UI.sliceUntil, looking = slice, false
	end
	PutLeft(left)
	local yes = false
	if ok and type(rows) == "table" then
		-- (a question's answer may be a line saying why it has none, "No quest in your log is ready to turn in", or its
		-- footer alone; not a chain's "Nothing called ...")
		local c = ns.Questions and ns.Questions.Ranked(text)[1]
		local none = rows[1] and rows[1].missedText ~= nil
		yes = UI._Scan.AnyReal(rows) or (c ~= nil and c.a.id ~= "Chains" and not none and (rows[1] ~= nil or v.answerNote ~= nil))
	end
	leadsOf.text, leadsOf.gen, leadsOf.yes = text, ns.entriesGen, yes
	return yes
end

--- How alike a phrase is to what was typed: the share of words they have in common (of the longer one's).
function DYM.Score(typed, phrase)
	local tw, pw = typed, Split(phrase).said -- (typed: its words already, DYM.Rows', or the line)
	if type(typed) == "string" then
		tw = {}
		for _, w in ipairs(Words(typed)) do if not STOP[w] then tw[#tw + 1] = w end end
	end
	if #tw == 0 or #pw == 0 then return 0 end
	local hit, strong = 0, false
	for _, t in ipairs(tw) do
		for _, p in ipairs(pw) do
			if CloseKept(t, p) then
				hit = hit + 1
				if not WEAK[p] then strong = true end
				break
			end
		end
	end
	if not strong then return 0 end
	return hit / math.max(#tw, #pw)
end

--- Does the category have a row named with every one of these words (its lists, by name)?
function DYM.HasIn(cat, words)
	if #words == 0 then return false end
	for _, id in ipairs(cat.kinds or {}) do
		local p = ns.providers[id]
		-- (Questie's lists: by their name index, as the overview counts them; never read whole for this)
		if p and p.hintFind then
			local ok, first, n = pcall(p.hintFind, p, words, function() end)
			if ok and (first or (tonumber(n) or 0) > 0) then return true end
			p = nil
		end
		local ok, rows = false, nil
		if p then ok, rows = pcall(ns.GetEntries, ns, p) end
		for _, e in ipairs(ok and type(rows) == "table" and rows or {}) do
			local n = type(e) == "table" and (rawget(e, "_lname") or (type(e.name) == "string" and Lower(e.name)))
			if type(n) == "string" then
				local all = true
				for _, w in ipairs(words) do if not n:find(w, 1, true) then all = false break end end
				if all and (not cat.keep or cat.keep(e)) then return true end
			end
		end
	end
	return false
end

--- The categories a typed word names ("emotes", "colections") that have the rest of the words: { cat, rest }.
function DYM.Categories(text)
	local E = ns.Easy
	local words = Words(text)
	local out = {}
	if #words < 2 then return out end -- (a category alone: nothing to look for in it)
	for _, c in ipairs(E and E.Visible and E.Visible() or {}) do
		local names = Words(c.label)
		if #names == 1 then -- ("Bank & alts", "Guild & friends": two words each, said as a phrase, not a word)
			for i, w in ipairs(words) do
				if Close(w, names[1]) then
					local rest = {}
					for k, x in ipairs(words) do if k ~= i then rest[#rest + 1] = x end end
					if DYM.HasIn(c, rest) then out[#out + 1] = { cat = c, rest = table.concat(rest, " ") } end
					break
				end
			end
		end
	end
	return out
end

local ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

--- Take a suggestion: kept by .missed (what was typed and what was taken), then searched; Shift+Left comes back.
local function Take(e)
	DYM.Record(e.missedFrom, e.took)
	local UI = ns.UI
	if not UI then return end
	UI:WalkTo(e.searchText)
	if e.catId then UI:SetCategory(e.catId) end
end

local function Row(name, searchText, from, detail, catId)
	return { kind = "suggestion", kindLabel = "", name = name, icon = ICON, detail = detail, key = "dym:" .. name,
		searchText = searchText, missedFrom = from, took = name, catId = catId, raw = true,
		activate = Take, staysOpen = true, actionVerb = L["search this"], _score = 0 }
end

-- What Terminal understands, made once a while (DYM.Rows runs on every keystroke that finds nothing; release review:
-- the phrases and the words were made again each time): kept CACHE_FOR seconds, or till your level changes.
DYM.CACHE_FOR = 30
local cache
local function Known()
	local now = (type(GetTime) == "function" and GetTime()) or 0
	local level = type(UnitLevel) == "function" and UnitLevel("player") or 0
	if cache and cache.level == level and now - cache.at < DYM.CACHE_FOR then return cache.phrases, cache.vocab end
	local phrases = DYM.Phrases()
	Forget() -- (what was kept of the last phrases)
	cache = { at = now, level = level, phrases = phrases, vocab = DYM.Vocabulary(phrases) }
	return cache.phrases, cache.vocab
end
function DYM.Forget() cache = nil; leadsOf.text = nil end -- (tests)

--- The line with its slips put right, as rows: a phrase a letter off in a short word, each word not known put right.
function DYM.Slips(text)
	if looking or type(text) ~= "string" or not text:find("%a") then return {} end
	local phrases, vocab = Known()
	local typed = Lower(text):gsub("^%s+", ""):gsub("%s+$", "")
	Pause()
	local slip, fixed = DYM.ShortSlip(typed, phrases), DYM.Corrected(typed, vocab)
	local out = {}
	if slip then out[1] = Row(slip, slip, text, L["Did you mean this?"]) end
	if fixed and fixed ~= slip and fixed ~= typed and DYM.Leads(fixed) then out[#out + 1] = Row(fixed, fixed, text, L["Did you mean this?"]) end
	return out
end

--- The suggestion rows for a search that found nothing (at most DYM.MAX), the closest first.
function DYM.Rows(text)
	if looking or type(text) ~= "string" or not text:find("%a") then return {} end
	local phrases = Known()
	local typed = Lower(text):gsub("^%s+", ""):gsub("%s+$", "")
	local out, seen = {}, { [typed] = true }
	local function add(r) if not seen[r.searchText] and #out < DYM.MAX then seen[r.searchText] = true; out[#out + 1] = r end end
	for _, r in ipairs(DYM.Slips(text)) do add(r) end
	Pause()
	local scored, said = {}, {}
	for _, w in ipairs(Words(typed)) do if not STOP[w] then said[#said + 1] = w end end
	for i, p in ipairs(phrases) do
		if i % 2 == 0 then Pause() end -- (each may be measured letter by letter: eight ran a frame over, 1.16.5)
		-- (one much shorter or longer than the line can't share half of the longer: not compared, most of the work)
		local n = #Split(p).said
		local s = (n < #said * DYM.MIN_SCORE or #said < n * DYM.MIN_SCORE) and 0 or DYM.Score(said, p)
		if s >= DYM.MIN_SCORE then scored[#scored + 1] = { p, s } end
	end
	table.sort(scored, function(a, b)
		if a[2] ~= b[2] then return a[2] > b[2] end
		if #a[1] ~= #b[1] then return #a[1] < #b[1] end
		return a[1] < b[1]
	end)
	for _, x in ipairs(scored) do
		if #out >= DYM.MAX then break end
		if not seen[x[1]] and DYM.Taken(x[1]) then add(Row(x[1], x[1], text, L["Did you mean this?"])) end
	end
	for _, x in ipairs(DYM.Categories(typed)) do
		local r = Row(L["Look in %s: %s"]:format(x.cat.label, x.rest), x.rest, text, L["Its category's name, searched as a word"], x.cat.id)
		r.key = "dym:cat:" .. x.cat.id
		if #out < DYM.MAX then out[#out + 1] = r end
	end
	return out
end

----------------------------------------------------------------------
-- .missed: the searches that found nothing
----------------------------------------------------------------------

local function Store()
	local db = ns.db
	if not db then return nil end
	db.missed = type(db.missed) == "table" and db.missed or {}
	return db.missed
end
local function Now() return (type(time) == "function" and time()) or 0 end

--- Keep a search that found nothing (and the suggestion taken for it, if any): once per search, the newest first.
function DYM.Record(text, took)
	local list = Store()
	text = type(text) == "string" and text:gsub("^%s+", ""):gsub("%s+$", "") or ""
	if not list or text == "" or (ns.SecretLine(text)) then return end
	local at
	for i, m in ipairs(list) do if m.t == text then at = i break end end
	local m = at and table.remove(list, at) or { t = text, n = 0 }
	m.n, m.at = (m.n or 0) + 1, Now()
	if took then m.took = took end
	table.insert(list, 1, m)
	while #list > DYM.KEEP do table.remove(list) end
end

--- The terminal closing on "Nothing has that": what was typed is kept (once).
function DYM.NoteClosed(results)
	local e = results and results[1]
	if type(e) == "table" and rawget(e, "missedText") and not rawget(e, "missedKept") then
		e.missedKept = true
		DYM.Record(e.missedText)
	end
end

local function Said(m)
	local parts = { (m.n or 1) == 1 and L["once"] or L["%d times"]:format(m.n) }
	if (m.at or 0) > 0 and Now() > 0 then parts[#parts + 1] = ns.Ago(Now() - m.at) end
	if m.took then parts[#parts + 1] = L["you took: %s"]:format(m.took) end
	return table.concat(parts, ns.DETAIL_SEP or " · ")
end

ns:RegisterCommand("missed", {
	desc = L["The searches that found nothing, kept here to try again (.missed clear forgets them)"],
	-- (the list and clear: said in the chat window, Terminal closed as after any command; one picked to try again: it
	-- stays open on that search. Enter on ".missed" printed and stayed open)
	argStaysOpen = function(v) return Lower(tostring(v or "")) ~= "clear" end,
	complete = function()
		local out = {}
		for _, m in ipairs(Store() or {}) do out[#out + 1] = { m.t, Said(m) } end
		out[#out + 1] = { "clear", L["forget them all"] }
		return out
	end,
	run = function(args)
		local list = Store() or {}
		local a = tostring(args or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if Lower(a) == "clear" then
			for i = #list, 1, -1 do list[i] = nil end
			return { L["Forgot the searches that found nothing."] }
		end
		if a ~= "" then
			local UI = ns.UI
			if UI and UI.SetQuery then UI:SetQuery(a, #a) end
			return nil
		end
		if #list == 0 then return { L["No search has come up empty yet."] } end
		local lines = { L["Searches that found nothing, newest first (.missed <search> tries one again):"] }
		for _, m in ipairs(list) do lines[#lines + 1] = ("  %s  (%s)"):format((m.t:gsub("|", "||")), Said(m)) end
		return lines
	end,
})
