local ns = select(2, ...)
local L = ns.L

-- Quests to drop: "quests to drop" (both modes; Advanced: @quest is:drop, or is:grey / is:leftbehind) lists the quests
-- in your log the game shows grey for your level, and those in zones you've left behind (Quests.lua marks each row:
-- `grey`, `behind`, `complete`, `drop`; complete ones never count: turn them in). Shift+Enter on one opens Terminal's own
-- confirmation naming it (QD.Confirm, as for several).
--
-- Several at once: the answer's top row "Drop all N", the right-click menu's "Drop all N quests", or Advanced
-- ">>> drop" after any quest search (">> drop" drops the selected one, asked the same way). The game's own dialog asks
-- about one quest at a time, so a group gets Terminal's own confirmation naming every quest (Enter drops them, Esc
-- keeps them); then each is dropped as the game's dialog would (C_QuestLog.SetAbandonQuest / AbandonQuest: C calls,
-- not protected on this client), a moment apart, and a chat line says which went.

local QD = {}
ns.QuestDrop = QD

local Lower = ns.Lower
local Call = ns.Safe

----------------------------------------------------------------------
-- The question
----------------------------------------------------------------------

-- a line of these words, "quest(s)" and a word that asks for ones to drop among them; any other words narrow the
-- answer by the quest's name, zone and text ("westfall quests to drop")
local ASK = {}
for w in ([[to i can could should would which what my the show list all me in log questlog quest log that are is am
	have ive gone for level levels lvl my of a an up any some do now still please help get rid off clean these those
	from zone zones left low here there ones one theyre them it its more]]):gmatch("%a+") do ASK[w] = true end
local SUBJECT = { quest = true, quests = true }
-- what the word asks for: any to drop, grey ones, or those in zones left behind
local CUE = { drop = "all", abandon = "all", dump = "all", remove = "all", delete = "all", cleanup = "all", clean = "all",
	old = "all", droppable = "all", grey = "grey", gray = "grey", trivial = "grey", behind = "behind",
	outleveled = "behind", outlevelled = "behind", outgrown = "behind" }

-- cue words that ask on their own; the others ("old", "grey", "remove", "drop" alone) are a quest's name as often
local PLAIN = { abandon = true, droppable = true, outleveled = true, outlevelled = true, outgrown = true, cleanup = true }
--- Whether the line plainly asks for quests to drop: such a word, or "to <cue>" ("quests to drop", "to clean up").
function QD.Plain(t)
	for w in t:gmatch("%S+") do if PLAIN[w] then return true end end
	for w in t:gmatch("to (%a+)") do if CUE[w] then return true end end
	return false
end

--- The question: { words = the words that narrow it, grey = only grey ones, behind = only zones left behind }, or
--- nil when the line isn't it.
function QD.Question(text)
	local t = ns.QuestionText(text)
	if not t then return nil end
	local subject, cues, rest = false, {}, {}
	for w in t:gmatch("%S+") do
		if SUBJECT[w] then subject = true
		elseif CUE[w] then cues[CUE[w]] = true
		elseif not ASK[w] then rest[#rest + 1] = w end
	end
	if not subject or not next(cues) then return nil end
	local only = not cues.all
	local q = { words = rest, grey = only and cues.grey and not cues.behind or nil, behind = only and cues.behind and not cues.grey or nil }
	-- other words: only when they name one of the quests it would list, unless the line plainly asks ("raptor quests to
	-- drop", "abandon", "outleveled": then "none of those" is the answer). "old blanchy quest", "grey wolf quest",
	-- "remove curse quest", "quest item drop" were taken, an empty answer where the quest was searched for
	if #rest > 0 and not QD.Plain(t) and not QD.AnyFor(q) then return nil end
	return q
end

----------------------------------------------------------------------
-- The answer
----------------------------------------------------------------------

local function Matches(e, words)
	if not words or #words == 0 then return true end
	local hay = (rawget(e, "_lname") or Lower(e.name or "")) .. " " .. (rawget(e, "_ltext") or Lower(e.zone or ""))
	for _, w in ipairs(words) do if not hay:find(w, 1, true) then return false end end
	return true
end

--- Whether some quest in your log is one the question would list (its words named in it).
function QD.AnyFor(q)
	local p = ns.providers.quests
	for _, e in ipairs(p and ns:GetEntries(p) or {}) do
		local which = (q.grey and e.grey) or (q.behind and e.behind) or (not q.grey and not q.behind and (e.grey or e.behind))
		if which and Matches(e, q.words) then return true end
	end
	return false
end

--- The rows a group drop takes from a list: quests in your log, each once; `explicit` (">>> drop": the player named
--- them) takes any that isn't complete, else only those to drop. The second result: how many complete ones were left.
function QD.GroupRows(list, explicit)
	local out, seen, kept = {}, {}, 0
	for _, e in ipairs(list or {}) do
		local o = type(e) == "table" and (rawget(e, "pipeOf") or e) or nil
		if o and o.kind == "quests" and type(o.questID) == "number" and not seen[o.questID] then
			seen[o.questID] = true
			if o.complete then kept = kept + 1
			elseif o.drop or explicit then out[#out + 1] = o end
		end
	end
	return out, kept
end

local DropAllRow
DropAllRow = function(rows)
	local list = {}
	for i, e in ipairs(rows) do list[i] = e end
	return {
		name = L["Drop all %d"]:format(#list), kind = "dropall", kindLabel = "|cffffd200" .. L["quests"] .. "|r", raw = true, lead = true,
		icon = "Interface\\Buttons\\UI-GroupLoot-Pass-Up", detail = L["you'll see them all and be asked first"],
		actionVerb = L["drop them all"], activate = function() QD.Confirm(list) end, _pos = ns.UI and ns.UI.NO_POS or {},
		-- (a filter after the question left some: those alone)
		replan = function(kept)
			local left = {}
			for _, e in ipairs(kept) do if type(e) == "table" and e.kind == "quests" then left[#left + 1] = e end end
			return #left >= 2 and DropAllRow(left) or nil
		end,
	}
end

QD.NOTE = L["Quests to drop: grey, or in a zone you've left behind"]
QD.NOTE_GREY = L["Grey quests"]
QD.NOTE_BEHIND = L["Quests in zones you've left behind"]

--- The quests to drop (or only the grey ones, or only those in zones left behind), narrowed by the question's other
--- words, grey first and then by level (sort:grey), as Advanced syntax: its answer and its Alt+` (docs/QUESTIONS.md
--- 4.1); "Drop all N" on top when there are two or more (QD.Lead); the footer says how many complete ones were left out.
function QD.Line(q)
	local which = (q.grey and "is:grey -is:complete") or (q.behind and "is:leftbehind -is:complete") or "is:drop"
	local parts = { "@questlog", which } -- (as Alt+` names the quest log: one line either way)
	for _, w in ipairs(q.words or {}) do parts[#parts + 1] = w end
	parts[#parts + 1] = "sort:grey"
	return table.concat(parts, " ") .. " "
end
--- The complete ones the question's words name that it leaves out (turn them in).
local function Kept(q)
	local p = ns.providers.quests
	local kept = 0
	for _, e in ipairs(p and ns:GetEntries(p) or {}) do
		local which = (q.grey and e.grey) or (q.behind and e.behind) or (not q.grey and not q.behind and (e.grey or e.behind))
		if which and e.complete and Matches(e, q.words) then kept = kept + 1 end
	end
	return kept
end
function QD.Footer(q, rows)
	local kept = Kept(q)
	if #rows == 0 then
		return (kept > 0 and L["Nothing to drop: the only ones are complete, turn them in"])
			or ((q.words and #q.words > 0) and L["None of those quests is one to drop"])
			or (q.grey and L["No grey quests in your log"]) or (q.behind and L["No quests in zones you've left behind"])
			or L["Nothing to drop: no grey quests, none in zones you've left behind"]
	end
	local note = (q.grey and QD.NOTE_GREY) or (q.behind and QD.NOTE_BEHIND) or QD.NOTE
	if kept > 0 then note = note .. ns.DETAIL_SEP .. (kept == 1 and L["%d complete left out: turn it in"] or L["%d complete left out: turn them in"]):format(kept) end
	return note
end
function QD.None() return {} end
function QD.Lead(_, rows)
	if #rows < 2 then return nil end
	local top = DropAllRow(rows)
	top._score = 2e6
	return { top }
end


----------------------------------------------------------------------
-- Dropping several: Terminal's confirmation, then the game drops each
----------------------------------------------------------------------

QD.STEP = 0.15 -- (s between two quests dropped)
QD.LOOK = 0.5 -- (s between two looks at the log after the last one: is each quest gone?)
QD.LOOKS = 6 -- (looks before a quest still there is said as not dropped)
QD.SHOW_MAX = 12 -- (names the confirmation lists; the rest are counted)
QD.ENTER_WAIT = 0.4 -- (s an Enter is ignored after the confirmation shows: a held key's repeats don't answer it)

--- Drops one quest the way the game's dialog does once you say yes (its selection put back after). False when it's no
--- longer in your log, or the game refused.
function QD.DropOne(id)
	local Q = C_QuestLog
	if not (Q and Q.SetAbandonQuest and Q.AbandonQuest and Q.SetSelectedQuest) then return false end
	if Q.GetLogIndexForQuestID and not Call(Q.GetLogIndexForQuestID, id) then return false end
	if Q.CanAbandonQuest and Call(Q.CanAbandonQuest, id) == false then return false end -- (the game says it can't be)
	local before = Q.GetSelectedQuest and Call(Q.GetSelectedQuest)
	local ok = ns.Guarded("abandonquest", function()
		Q.SetSelectedQuest(id)
		Q.SetAbandonQuest()
		Q.AbandonQuest()
	end)
	if type(before) == "number" and before ~= id then pcall(Q.SetSelectedQuest, before) end
	return ok and true or false
end

--- Drops every quest in `list` ({ { questID, name } }), one each QD.STEP; says in chat which went. A call the game took
--- isn't a quest gone (the server answers a moment later, or not at all): the log is looked at until each has left it,
--- QD.LOOKS times at most, and one still in it is named as not dropped.
function QD.DropAll(list)
	local asked = {} -- (quest id -> the game took the call)
	local i, looks = 0, 0
	local function InLog(id)
		local get = C_QuestLog and C_QuestLog.GetLogIndexForQuestID
		local at = get and Call(get, id)
		return at ~= nil and at ~= false and at ~= 0
	end
	local function Say()
		local gone, failed = {}, {}
		for _, q in ipairs(list) do
			local into = asked[q.questID] and not InLog(q.questID) and gone or failed
			into[#into + 1] = q.name
		end
		local lines = {}
		if #gone > 0 then lines[#lines + 1] = (#gone == 1 and L["Dropped %d quest: %s"] or L["Dropped %d quests: %s"]):format(#gone, table.concat(gone, ", ")) end
		if #failed > 0 then lines[#lines + 1] = L["Not dropped (no longer in your log, or the game refused): %s"]:format(table.concat(failed, ", ")) end
		ns:Trace(("quests: dropped %d of %d, after %d looks at the log"):format(#gone, #list, looks))
		ns:Output(lines)
	end
	local function Look()
		looks = looks + 1
		local still = false
		for _, q in ipairs(list) do if asked[q.questID] and InLog(q.questID) then still = true break end end
		if still and looks < QD.LOOKS then C_Timer.After(QD.LOOK, Look) return end
		Say()
	end
	local function Step()
		i = i + 1
		local q = list[i]
		if not q then return Look() end
		asked[q.questID] = QD.DropOne(q.questID) or nil
		C_Timer.After(QD.STEP, Step)
	end
	Step()
end

local dialog, pending
local app = {}
function app.IsShown() return dialog and dialog:IsShown() or false end
function app.Close(why)
	if dialog and dialog:IsShown() then
		dialog:Hide()
		pending = nil
		if why == "combat" then ns:Print(L["Dropping quests: closed, combat started. Nothing was dropped."]) end
	end
end
QD.app = app -- (tests)

local function Decide(yes)
	local list = pending
	pending = nil
	if dialog then dialog:Hide() end
	if yes and list and #list > 0 then QD.DropAll(list) end
end
QD.Decide = Decide -- (tests: as Enter / Esc would)

local function Button(parent, label, x, onClick)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetSize(170, 24)
	b:SetPoint("BOTTOM", parent, "BOTTOM", x, 14)
	b:SetText(label)
	b:SetScript("OnClick", onClick)
	return b
end

QD.CONFIRM_W = 460

--- The confirmation for dropping several quests (`rows`: quest log rows): it names them all (QD.SHOW_MAX, then a
--- count), Enter or "Drop them" drops them, Esc or "Keep them" keeps them. Not in combat.
function QD.Confirm(rows)
	local P = ns.Panel
	local list = {}
	for _, e in ipairs(rows or {}) do
		if type(e.questID) == "number" then list[#list + 1] = { questID = e.questID, name = tostring(e.name) } end
	end
	if #list == 0 then ns:Print(L["Nothing to drop."]) return end
	if not (P and P.CanOpen(#list == 1 and L["In combat: drop it once the fight is over."] or L["In combat: drop them once the fight is over."])) then return end
	if not dialog then
		dialog = P.Build("TerminalDropQuests", app)
		dialog.title = P.Text(dialog, 15, "CENTER")
		dialog.title:SetPoint("TOP", 0, -14)
		dialog.body = dialog:CreateFontString(nil, "OVERLAY")
		dialog.body:SetFontObject(ns.Theme.fonts.small)
		dialog.body:SetJustifyH("LEFT")
		dialog.body:SetWordWrap(true)
		dialog.body:SetPoint("TOP", 0, -40)
		dialog.body:SetWidth(QD.CONFIRM_W - 40)
		dialog.yes = Button(dialog, L["Drop them"], -92, function() Decide(true) end)
		dialog.no = Button(dialog, L["Keep them"], 92, function() Decide(false) end)
		dialog:SetScript("OnKeyDown", function(_, key)
			if key == "ENTER" then
				if GetTime() - (dialog.shownAt or 0) >= QD.ENTER_WAIT then Decide(true) end
			elseif key == "ESCAPE" or ns.IsTickKey(key) then Decide(false) end
		end)
	end
	pending = list
	P.Opening(app)
	local t = P.Layout(dialog)
	local one = #list == 1
	dialog.title:SetText(one and ("|cff%s%s|r"):format(t.text, L["Drop %s?"]:format(list[1].name))
		or ("|cff%s%s|r"):format(t.text, L["Drop %d quests?"]:format(#list)))
	dialog.yes:SetText(one and L["Drop it"] or L["Drop them"])
	dialog.no:SetText(one and L["Keep it"] or L["Keep them"])
	local names = {}
	for i = 1, math.min(#list, QD.SHOW_MAX) do names[i] = list[i].name end
	local more = #list - #names
	dialog.body:SetText(one and ("|cff%s%s|r"):format(t.dim, L["It goes from your quest log, and so do the quest items it gave you."])
		or ("|cff%s%s%s.\n\n%s|r"):format(t.dim, table.concat(names, ", "), more > 0 and (", " .. L["+%d more"]:format(more)) or "",
		L["They go from your quest log at once: the game won't ask again for each."]))
	local h = dialog.body:GetStringHeight()
	h = type(h) == "number" and h > 0 and h or 42
	dialog:SetSize(QD.CONFIRM_W, math.floor(40 + h + 14 + 24 + 14 + 4))
	dialog.shownAt = GetTime()
	dialog:Show()
	ns:Trace(("quests: asked to drop %d"):format(#list))
end

--- The confirmation's list while it shows (tests), else nil.
function QD.Pending() return pending end
