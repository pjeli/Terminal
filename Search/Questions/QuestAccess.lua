local ns = select(2, ...)
local L = ns.L

-- Can you take a quest, by QuestieDB's quest fields (QuestieDB/src/meta/questMeta.lua), read through LibQuestieDB's
-- public Quest.Get (Core/QuestieData.lua's QD.DB), never Questie's own QuestieDB.IsDoable. What each field asks, as
-- Questie reads it:
--
--   preQuestSingle (13)        any one of them done
--   preQuestGroup (12)         every one done (read only when there's no preQuestSingle, as Questie does); a positive id:
--                              it, or one of its own exclusiveTo, done; a negative id: that quest done
--   exclusiveTo (16)           none of them done or in your log ("one or the other")
--   requiredMaxLevel (32)      your level at most that
--   nextQuestInChain (22)      that quest not done or in your log (you're past this one)
--   parentQuest (25)           that quest in your log
--   breadcrumbForQuestId (27)  a breadcrumb whose quest is done or in your log leads nowhere
--   breadcrumbs (28)           none of this quest's breadcrumbs in your log (turn it in first)
--   requiredSpell (30)         known (a negative id: not known)
--   requiredMaxRep (20)        your reputation under it
--
-- What's done is the game's (C_QuestLog.IsQuestFlaggedCompleted, GetLogIndexForQuestID), as the rest of Terminal asks.
-- Z.QuestFitter ("where should i quest", the zones' quest counts, "quests near me"), is:cantake ("quests here",
-- sort:cantake) and "quest upgrades" leave out the quests that fail it. "why can't i take <quest>" says each reason;
-- "<quest> > unlocks" ("what does <quest> unlock", "what comes after <quest>") lists the quests it opens up; "<quest> >
-- chain" ("quest chain for <quest>") the whole chain it's a step of, each step where you stand; "my quest chains" where
-- each quest in your log stands in its chain (1.11.2).

local QA = {}
ns.QuestAccess = QA

local Safe, Str, Num, Lower = ns.Safe, ns.Str, ns.Num, ns.Lower
local SEP = ns.DETAIL_SEP

local function DB()
	local QD = ns.QuestieData
	local db = QD and QD.Ready() and QD.DB()
	return db and db.QueryQuestSingle and db or nil
end

-- a field as a list of quest ids (nil: none); one as a number (nil: none, or 0)
local function IdList(db, id, field)
	local v = Safe(db.QueryQuestSingle, id, field)
	if type(v) == "number" then return v ~= 0 and { v } or nil end
	if type(v) ~= "table" then return nil end
	local out
	for _, x in pairs(v) do
		if type(x) == "number" and x ~= 0 then out = out or {}; out[#out + 1] = x end
	end
	if out then table.sort(out) end
	return out
end
local function IdOne(db, id, field)
	local v = tonumber((Safe(db.QueryQuestSingle, id, field)))
	return v and v ~= 0 and v or nil
end
local function Pair(t) if type(t) == "table" and tonumber(t[1]) and tonumber(t[2]) then return { tonumber(t[1]), tonumber(t[2]) } end end

----------------------------------------------------------------------
-- A quest's fields, read once (they don't change in a session)
----------------------------------------------------------------------

local fieldsOf, fieldsCount = {}, 0
--- { single, group, excl, crumbs = { ids }, maxLevel, nextQ, parent, crumbFor, spell = number, maxRep = { factionId,
--- value } }: what QuestieDB says stands in the way of taking it, or nil when nothing does (or Questie isn't ready).
function QA.Fields(id)
	if type(id) ~= "number" then return nil end
	local kept = fieldsOf[id]
	if kept ~= nil then return kept or nil end
	local okDB, db = pcall(DB)
	db = okDB and db or nil
	if not db then return nil end -- (not ready: nothing kept, asked again)
	local r = {
		single = IdList(db, id, "preQuestSingle"), group = IdList(db, id, "preQuestGroup"),
		excl = IdList(db, id, "exclusiveTo"), crumbs = IdList(db, id, "breadcrumbs"),
		maxLevel = IdOne(db, id, "requiredMaxLevel"), nextQ = IdOne(db, id, "nextQuestInChain"),
		parent = IdOne(db, id, "parentQuest"), crumbFor = IdOne(db, id, "breadcrumbForQuestId"),
		spell = IdOne(db, id, "requiredSpell"), maxRep = Pair(Safe(db.QueryQuestSingle, id, "requiredMaxRep")),
	}
	-- (OneForAll's prerequisites QuestieDB lacks, each needed: "> chain" used them alone until 1.6.3)
	local ofa = ns.OneForAll and ns.OneForAll.Attunements
	local before = ofa and ofa.Before and ofa.Before(id)
	if type(before) == "table" and #before > 0 then r.ofa = before end
	if next(r) == nil then r = false end -- (most quests: one false kept, not a table)
	if fieldsCount > 20000 then fieldsOf, fieldsCount = {}, 0 end
	fieldsOf[id], fieldsCount = r, fieldsCount + 1
	return r or nil
end
function QA.Forget() fieldsOf, fieldsCount = {}, 0; QA.rev, QA.revOf = nil, nil end -- (tests: Questie's data read again)

----------------------------------------------------------------------
-- What you've done: the game's, asked once per quest per pass (`m`: one list's quests share it)
----------------------------------------------------------------------

local function Memo(m)
	m = m or {}
	if not m.qaDone then m.qaDone, m.qaLog, m.qaSpell = {}, {}, {} end
	return m
end
local function Done(id, m)
	local v = m.qaDone[id]
	if v == nil then
		local Q = C_QuestLog
		local f = (Q and Q.IsQuestFlaggedCompleted) or rawget(_G, "IsQuestFlaggedCompleted")
		v = f ~= nil and Safe(f, id) == true
		m.qaDone[id] = v
	end
	return v
end
local function InLog(id, m)
	local v = m.qaLog[id]
	if v == nil then
		local f = C_QuestLog and C_QuestLog.GetLogIndexForQuestID
		v = f ~= nil and Num(Safe(f, id)) ~= nil
		m.qaLog[id] = v
	end
	return v
end
local function Known(spell, m)
	local v = m.qaSpell[spell]
	if v == nil then
		local CS = ns.ClassSpells
		if CS and CS.Known then v = CS.Known(spell) and true or false
		else
			local f = rawget(_G, "IsPlayerSpell")
			v = f ~= nil and Safe(f, spell) == true
		end
		m.qaSpell[spell] = v
	end
	return v
end
local function MyLevel()
	if ns.Asker then return ns.Asker.level end -- (a !t question: the asker's level, Core/Ask.lua)
	local l = Num(Safe(UnitLevel, "player"))
	return l and l > 0 and l or nil
end

-- of a list of quests, those your race, class and side can take (all of them when none is)
local function Yours(ids)
	local QR = ns.QuestRewards
	if not (QR and QR.ForYou) then return ids end
	local out = {}
	for _, x in ipairs(ids) do if QR.ForYou(x) then out[#out + 1] = x end end
	return #out > 0 and out or ids
end

--- The fields' test: true when nothing in them stops you. `out`: a list each reason is added to ({ what, ids, n }),
--- every one; without it, false at the first.
local function Check(id, level, m, out)
	local r = QA.Fields(id)
	if not r then return true end
	local blocked = false
	-- (true: stop now, the first reason is enough)
	local function Block(what, ids, n)
		blocked = true
		if not out then return true end
		out[#out + 1] = { what = what, ids = ids, n = n }
		return false
	end
	if r.maxLevel and level and level > r.maxLevel and Block("maxlevel", nil, r.maxLevel) then return false end
	-- (someone else's !t question: what you've done isn't what they have)
	if ns.Asker then return not blocked end
	if r.single then
		local any = false
		for _, p in ipairs(r.single) do if Done(math.abs(p), m) then any = true break end end
		if not any and Block("pre", Yours(r.single)) then return false end
	elseif r.group then
		for _, p in ipairs(r.group) do
			local missing
			if p < 0 then missing = not Done(-p, m)
			elseif not Done(p, m) then
				missing = true
				local pf = QA.Fields(p)
				for _, x in ipairs(pf and pf.excl or {}) do if Done(x, m) then missing = false break end end
			end
			if missing and Block("pre", { math.abs(p) }) then return false end
		end
	end
	for _, p in ipairs(r.ofa or {}) do
		if not Done(p, m) and Block("pre", { p }) then return false end
	end
	for _, x in ipairs(r.excl or {}) do
		if Done(x, m) then if Block("excl", { x }) then return false end break end
		if InLog(x, m) then if Block("exclLog", { x }) then return false end break end
	end
	if r.nextQ then
		if Done(r.nextQ, m) then if Block("past", { r.nextQ }) then return false end
		elseif InLog(r.nextQ, m) and Block("pastLog", { r.nextQ }) then return false end
	end
	if r.parent and not InLog(r.parent, m) and Block("parent", { r.parent }) then return false end
	if r.crumbFor then
		if Done(r.crumbFor, m) then if Block("crumbDone", { r.crumbFor }) then return false end
		elseif InLog(r.crumbFor, m) and Block("crumbLog", { r.crumbFor }) then return false end
	end
	for _, c in ipairs(r.crumbs or {}) do
		if InLog(c, m) then if Block("crumbIn", { c }) then return false end break end
	end
	if r.spell then
		if r.spell > 0 and not Known(r.spell, m) and Block("spell", nil, r.spell) then return false end
		if r.spell < 0 and Known(-r.spell, m) and Block("nospell", nil, -r.spell) then return false end
	end
	if r.maxRep then
		local QR = ns.QuestRewards
		local mine = QR and QR.MyRep and QR.MyRep(r.maxRep[1])
		-- (not known: not held against it)
		if mine and mine >= r.maxRep[2] and Block("maxrep", nil, r.maxRep) then return false end
	end
	return not blocked
end

--- Can you take it, by QuestieDB's fields (prerequisites, exclusive quests, its level cap, breadcrumbs, spell,
--- reputation cap)? true when nothing there stops you, or Questie can't say. `level`: yours when nil. `memo`: a table
--- kept across one list's quests (the game is asked once per quest done or in your log).
function QA.CanTake(id, level, memo)
	if type(id) ~= "number" then return true end
	-- (most quests have none of these fields: said before a memo or your level is made, 1.3.13, review: is:cantake and
	-- the quest upgrades ask it once a row)
	if not QA.Fields(id) then return true end
	return Check(id, level or MyLevel(), Memo(memo), nil)
end

--- Every reason it stops you: { { what, ids, n } } (empty: none).
function QA.Reasons(id, level, memo)
	local out = {}
	if type(id) == "number" then Check(id, level or MyLevel(), Memo(memo), out) end
	return out
end

local function QuestName(id)
	local db = DB()
	return (db and Str(Safe(db.QueryQuestSingle, id, "name"))) or ("#" .. tostring(id))
end
local function SpellName(id) return ns.SpellName(id) or ("#" .. tostring(id)) end

--- A reason in plain words.
function QA.Say(r)
	local w, ids = r.what, r.ids
	local first = ids and ids[1] and QuestName(ids[1])
	if w == "maxlevel" then return L["Only up to level %d"]:format(r.n) end
	-- (any one of several: "Needs A / B first"; a breadcrumb of it in your log: turn that in first, "Needs <it> first")
	if w == "pre" or w == "crumbIn" then
		local names = {}
		for i, x in ipairs(ids) do names[i] = QuestName(x) end
		return L["Needs %s first"]:format(table.concat(names, " / "))
	end
	-- (done or in your log: "took", one text each)
	if w == "excl" or w == "exclLog" then return L["You took %s: it's one or the other"]:format(first) end
	if w == "past" or w == "pastLog" then return L["You took %s, which comes after it"]:format(first) end
	if w == "parent" then return L["Only while %s is in your log"]:format(first) end
	if w == "crumbDone" or w == "crumbLog" then return L["A breadcrumb to %s, which you've taken"]:format(first) end
	if w == "spell" then return L["Needs %s learned"]:format(SpellName(r.n)) end
	if w == "nospell" then return L["Not once you know %s"]:format(SpellName(r.n)) end
	if w == "maxrep" then
		local QR = ns.QuestRewards
		local st = QR and QR.StandingOfValue and QR.StandingOfValue(r.n[2])
		local fname = QR and QR.FactionName and QR.FactionName(r.n[1]) or tostring(r.n[1])
		return L["Only under %s with %s"]:format(ns.StandingName(st) or tostring(r.n[2]), fname)
	end
	return tostring(w)
end

----------------------------------------------------------------------
-- "why can't i take <quest>", "can i take <quest>", "why isn't <quest> offered"
----------------------------------------------------------------------

local WHY = { "^why cant i take (.+)$", "^why cant i get (.+)$", "^why cant i pick up (.+)$", "^why cant i do (.+)$",
	"^why cant i accept (.+)$", "^why cant i start (.+)$", "^why cant i see (.+)$", "^why dont i see (.+)$",
	"^can i take (.+)$", "^can i do (.+)$", "^can i pick up (.+)$", "^can i accept (.+)$", "^can i start (.+)$",
	"^why isnt (.+) offered$", "^why isnt (.+) available$", "^why is (.+) not offered$", "^why is (.+) not available$",
	"^why doesnt (.+) show up$", "^why doesnt (.+) show$" }
local ALLOW = { ["not"] = true } -- ("why is <quest> not offered": the question reads "not" itself)
local Plain = ns.Squeeze

function QA.Question(text)
	-- (someone's !t question: what you've done, your log, race and skills aren't theirs, so "can i take X" isn't
	-- answered for them: 1.3.13, review)
	if ns.Asker then return nil end
	local t = ns.QuestionText(text, ALLOW)
	if not t then return nil end
	t = Plain(t)
	local w = t:match("^(%S+)")
	if w ~= "why" and w ~= "can" then return nil end -- (cheap first: every line asks every question)
	local QP = ns.QuestPeople
	if not (QP and QP.Named) then return nil end
	for _, pat in ipairs(WHY) do
		local rest = t:match(pat)
		if rest then
			rest = rest:gsub(" yet$", ""):gsub(" now$", ""):gsub(" anymore$", ""):gsub(" any more$", "")
			local q = QP.Named(rest)
			if q then return { id = q.id, ids = q.ids, name = q.name } end
		end
	end
	return nil
end

-- a reason as a row: the quest it names (Enter, Shift+Enter and its tooltip are that quest's), its words the reason
local function Through(f) return function(v, ...) local b = rawget(v, "_of") local fn = b and b[f] if fn then return fn(b, ...) end end end
local PASS_ACTIVATE, PASS_SECONDARY, PASS_TIP = Through("activate"), Through("secondary"), Through("tooltip")
local function ReasonRow(text, qid)
	local I = ns.Integrations
	local base = qid and I and I.QuestRow and I.QuestRow(qid)
	if not base then return ns.NoteRow(text) end
	local own = base.detail
	local v = { name = text, _of = base, _pos = ns.UI and ns.UI.NO_POS or nil,
		detail = tostring(base.name) .. ((own and own ~= "") and (SEP .. own) or "") }
	if base.activate then v.activate = PASS_ACTIVATE end
	if base.secondary then v.secondary = PASS_SECONDARY end
	if base.tooltip then v.tooltip = PASS_TIP end
	return setmetatable(v, { __index = base })
end

--- Every reason you can't take a quest now, in words: { { text, qid (the quest it names, or nil) } } (empty: nothing
--- stops you). One list for "why can't i take <quest>" and a chain's locked steps (QA.ChainRows).
function QA.WhyNot(id, level, m)
	local db = DB()
	local out = {}
	if not (db and type(id) == "number") then return out end
	m = Memo(m)
	level = level or MyLevel()
	local QR = ns.QuestRewards
	local function Add(text, qid) out[#out + 1] = { text, qid } end
	if QR and QR.ForYou and not QR.ForYou(id) then Add(L["Not for your race, class or faction"], id) end
	local need = Num(Safe(db.QueryQuestSingle, id, "requiredLevel"))
	if need and level and need > level then Add(L["Requires level %d"]:format(need), id) end
	if QR and QR.RequiresSaid then
		local said, met = QR.RequiresSaid(id)
		for i, s in ipairs(said) do if met[i] == false then Add(s, nil) end end
	end
	for _, r in ipairs(QA.Reasons(id, level, m)) do Add(QA.Say(r), r.ids and r.ids[1] or nil) end
	return out
end

function QA.Answer(q)
	local title = tostring(q.name)
	local db = DB()
	if not db then return { ns.NoteRow(L["Needs Questie: it knows every quest and where it starts"]) }, title end
	local QP = ns.QuestPeople
	local m = Memo()
	-- (of a name's quests: yours, then the first not done: a chain's parts and the other side's twin share a name)
	local ids = (QP and QP.Which and QP.Which(q.ids or { q.id })) or q.ids or { q.id }
	local id = ids[1]
	for _, x in ipairs(ids) do if not Done(x, m) then id = x break end end
	local rows = {}
	local function Add(text, qid) rows[#rows + 1] = ReasonRow(text, qid) end
	if Done(id, m) then Add(ns.UpperFirst(L["done"]), id)
	elseif InLog(id, m) then Add(ns.UpperFirst(L["in log"]), id)
	else
		for _, r in ipairs(QA.WhyNot(id, nil, m)) do Add(r[1], r[2]) end
		if #rows == 0 then Add(L["Nothing stops you: you can take it"], id) end
	end
	ns.ScoreInOrder(rows)
	return rows, title
end

----------------------------------------------------------------------
-- What a quest unlocks: the quests whose prerequisites name it (a reverse index made once from Questie's quest list),
-- its nextQuestInChain, its childQuests, the quest it is a breadcrumb to
----------------------------------------------------------------------

local PRE_FIELDS = { "preQuestSingle", "preQuestGroup" }
--- quest id -> { the quests whose preQuestSingle or preQuestGroup name it }, made once per quest list; nil without it.
function QA.Reverse()
	local p = ns.providers.questie
	local list = p and ns:GetEntries(p)
	if type(list) ~= "table" or #list == 0 then return nil end
	if QA.revOf == list then return QA.rev end
	local db = DB()
	if not db then return nil end
	local rev = {}
	for _, e in ipairs(list) do
		local id = rawget(e, "key")
		if type(id) == "number" then
			-- (OneForAll's prerequisites too, 1.6.3: its chain first to last, so only its last step unlocks this one; every
			-- step was said to, release review: step 1 of three "unlocked" the dungeon quest itself)
			local ofa = ns.OneForAll and ns.OneForAll.Attunements
			local before = ofa and ofa.Before and ofa.Before(id)
			local x = type(before) == "table" and before[#before]
			if type(x) == "number" then
				local t = rev[x]
				if not t then t = {}; rev[x] = t end
				if t[#t] ~= id then t[#t + 1] = id end
			end
			for _, f in ipairs(PRE_FIELDS) do
				local v = Safe(db.QueryQuestSingle, id, f)
				if type(v) == "table" then
					for _, x in pairs(v) do
						if type(x) == "number" and x ~= 0 then
							x = math.abs(x)
							local t = rev[x]
							if not t then t = {}; rev[x] = t end
							if t[#t] ~= id then t[#t + 1] = id end
						end
					end
				end
			end
		end
	end
	QA.rev, QA.revOf = rev, list
	return rev
end

--- The quests this one opens up: { { id, how } }, the next in its chain first; yours (your race, class, side) when
--- some are.
function QA.Unlocks(id)
	local db = DB()
	if not (db and type(id) == "number") then return {} end
	local out, seen = {}, { [id] = true }
	local function Add(x, how) if x and not seen[x] then seen[x] = true; out[#out + 1] = { id = x, how = how } end end
	local r = QA.Fields(id)
	-- (what it leads to itself: the next in its chain, the quest it is a breadcrumb to, its child quests)
	if r and r.nextQ then Add(r.nextQ, L["next in its chain"]) end
	if r and r.crumbFor then Add(r.crumbFor, L["next in its chain"]) end
	for _, c in ipairs(IdList(db, id, "childQuests") or {}) do Add(c, L["next in its chain"]) end
	local after = {}
	for _, x in ipairs((QA.Reverse() or {})[id] or {}) do
		-- (one of several will do, every one of a group, or it alone: each said "needs it")
		after[#after + 1] = { id = x, how = L["needs it"], lv = tonumber((Safe(db.QueryQuestSingle, x, "questLevel"))) or 0 }
	end
	table.sort(after, function(a, b) if a.lv ~= b.lv then return a.lv < b.lv end return a.id < b.id end)
	for _, a in ipairs(after) do Add(a.id, a.how) end
	local QR = ns.QuestRewards
	if QR and QR.ForYou then
		local mine = {}
		for _, u in ipairs(out) do if QR.ForYou(u.id) then mine[#mine + 1] = u end end
		if #mine > 0 then out = mine end
	end
	return out
end

local function UnlockView(row, how)
	local m = Memo()
	local st = Done(row.qid or rawget(row, "key"), m) and L["done"] or (InLog(row.qid or rawget(row, "key"), m) and L["in log"]) or nil
	local d = row.detail
	local parts = { how }
	if st then parts[#parts + 1] = st end
	if d and d ~= "" then parts[#parts + 1] = d end
	return setmetatable({ detail = table.concat(parts, SEP) }, { __index = row })
end

if ns.RegisterRelation then
	-- "the missing diplomat > unlocks", "what does the missing diplomat unlock", "what comes after the missing diplomat"
	-- (Chains.lua's phrases): the quests it opens up, Questie's
	ns:RegisterRelation("unlocks", {
		aliases = { "unlock", "next", "after", "followups", "leadsto" },
		desc = L["the quests a quest opens up (Questie)"],
		available = function() return ns.providers.questie ~= nil end, addon = "Questie",
		seedKinds = { "questie" },
		applies = function(e) local QR = ns.QuestRewards return QR ~= nil and QR.QuestIdOf(e) ~= nil end,
		run = function(rows)
			local I, QR = ns.Integrations, ns.QuestRewards
			local out, seen = {}, {}
			for _, e in ipairs(rows) do
				local qid = QR.QuestIdOf(e)
				for _, u in ipairs(qid and QA.Unlocks(qid) or {}) do
					local row = not seen[u.id] and I and I.QuestRow and I.QuestRow(u.id)
					if row then seen[u.id] = true; out[#out + 1] = UnlockView(row, u.how) end
				end
			end
			return out
		end,
	})
	if ns.Pipes then ns.Pipes.LABELS.unlocks = "unlocks" end
end

----------------------------------------------------------------------
-- The whole chain (1.11.2, the player: "provide users a list of the quest chain from any step in the chain", after
-- looking at the QuestChain addon): from any step, the quests before it (QR.Chain: every one of a group, of "any one"
-- the one you can take), it, and every quest it leads to on and on (QA.Unlocks: the next in its chain, what needs it,
-- a breadcrumb's quest), yours only. Each step where you stand: done, in your log, one you can take now, or what it
-- waits for (QA.WhyNot, "why can't i take"'s own reasons). The first step's breadcrumbs are its optional lead-ins,
-- listed until the chain is begun; two steps where taking one shuts the other say so. A last row says how far you
-- are, what's next and the best upgrade still ahead.
----------------------------------------------------------------------

QA.CHAIN_AFTER_DEPTH = 30 -- (steps followed after the quest at most, on any one branch)

--- The chain quest `id` is a step of: { steps = { { id, crumb (an optional lead-in), asked (this quest), oneOf (the
--- step taking which shuts this one) } }, more (true: cut at QR.MAX_CHAIN) }, in order.
function QA.Whole(id, memo)
	local QR = ns.QuestRewards
	local m = Memo(memo)
	local max = (QR and QR.MAX_CHAIN) or 40
	local before = (QR and QR.Chain and QR.Chain(id)) or { id }
	local steps, seen, more = {}, {}, false
	local function Add(x, t)
		if seen[x] then return true end
		if #steps >= max then more = true return false end
		seen[x] = true
		t = t or {}
		t.id = x
		steps[#steps + 1] = t
		return true
	end
	local function Mine(x) return not (QR and QR.ForYou) or QR.ForYou(x) end
	-- (where it begins: its breadcrumbs, until the chain's first step is done or in your log)
	local first = before[1]
	if first and not (Done(first, m) or InLog(first, m)) then
		local f = QA.Fields(first)
		for _, c in ipairs(f and f.crumbs or {}) do
			if c ~= id and Mine(c) then Add(c, { crumb = true }) end
		end
	end
	for i, x in ipairs(before) do
		Add(x, x == id and { asked = true } or nil)
		-- (a choice before it: QR.Chain takes one of "any one" of them; the other, which taking this one shuts and which
		-- leads on to the next step as well, is beside it: asked of the last step, "Choose Fire" was missing)
		local nxt = before[i + 1]
		local f = nxt and QA.Fields(x)
		if f and f.excl then
			local nf = QA.Fields(nxt)
			local alt = {}
			for _, a in ipairs(nf and nf.single or {}) do alt[a] = true end
			for _, o in ipairs(f.excl) do
				if alt[o] and not seen[o] and Mine(o) then Add(o) end
			end
		end
	end
	-- (on from the quest: what each step leads to, on and on; `edges` what leads to what among them)
	local firstAfter, edges = #steps + 1, {}
	local function Walk(x, depth)
		if depth > QA.CHAIN_AFTER_DEPTH then return true end
		for _, u in ipairs(QA.Unlocks(x)) do
			if Mine(u.id) then
				edges[#edges + 1] = { x, u.id }
				if not seen[u.id] then
					if not Add(u.id) then return false end
					if not Walk(u.id, depth + 1) then return false end
				end
			end
		end
		return true
	end
	Walk(id, 1)
	-- (in the order they open up: by how many steps after the quest each is at most, then its level. Walked depth
	-- first, "pick one of two" read one, the quest after both, then the other)
	if #steps > firstAfter then
		local layer, after = { [id] = 0 }, {}
		for i = firstAfter, #steps do after[steps[i].id] = true end
		for _ = 1, #steps do
			local moved = false
			for _, e in ipairs(edges) do
				local a, b = layer[e[1]], e[2]
				if a and after[b] and (layer[b] or 0) < a + 1 and a + 1 <= QA.CHAIN_AFTER_DEPTH then layer[b] = a + 1; moved = true end
			end
			if not moved then break end
		end
		local db = DB()
		local lv = {}
		for i = firstAfter, #steps do
			local x = steps[i].id
			lv[x] = db and tonumber((Safe(db.QueryQuestSingle, x, "questLevel"))) or 0
		end
		local tail = {}
		for i = firstAfter, #steps do tail[#tail + 1] = steps[i] end
		table.sort(tail, function(a, b)
			local la, lb = layer[a.id] or 0, layer[b.id] or 0
			if la ~= lb then return la < lb end
			if lv[a.id] ~= lv[b.id] then return lv[a.id] < lv[b.id] end
			return a.id < b.id
		end)
		for i, s in ipairs(tail) do steps[firstAfter + i - 1] = s end
	end
	-- (one or the other: a step whose exclusive quests are steps too)
	for _, s in ipairs(steps) do
		local f = QA.Fields(s.id)
		for _, x in ipairs(f and f.excl or {}) do
			if seen[x] then s.oneOf = x break end
		end
	end
	return { steps = steps, more = more }
end

--- Where you stand on a step: "done", "log", "can" (you can take it now), or "locked" with the first reason why.
function QA.StepState(id, level, memo)
	local m = Memo(memo)
	if Done(id, m) then return "done" end
	if InLog(id, m) then return "log" end
	local QR = ns.QuestRewards
	if QR and QR.CanTakeAll and QR.CanTakeAll(id, level, m) then return "can" end
	local why = QA.WhyNot(id, level, m)[1]
	return "locked", why and why[1] or nil
end

-- the best upgrade in the steps still to do: { gain, item, step }, or nil (the rewards still being read: asked again)
local function BestAhead(steps, states)
	local QR, F, I = ns.QuestRewards, ns.Filters, ns.Integrations
	if not (QR and QR.Index and F and F.GearFit and F.GainOf and I and I.QuestRow) then return nil end
	if not QR.Index() then
		if QR.Build then QR.Build() end
		if QR.Building and QR.Building() and ns.Pipes then ns.Pipes.loading = true end
		return nil
	end
	QR.RewardsOf(0) -- (the quests' rewards made, once)
	local fit = F.GearFit()
	local best
	for i, s in ipairs(steps) do
		if states[i] ~= "done" and not s.crumb then
			local row = I.QuestRow(s.id)
			if row and fit(row) then
				local g = F.GainOf(row)
				if g and g.gain and (not best or g.gain > best.gain) then best = { gain = g.gain, item = g.item, step = s.n } end
			end
		end
	end
	return best
end

local function StepView(row, s, n, how)
	local parts = { s.crumb and L["optional lead-in"] or L["step %d of %d"]:format(s.n, n) }
	if s.asked then parts[#parts + 1] = L["the quest itself"] end
	if s.oneOf then parts[#parts + 1] = L["one or the other with %s"]:format(QuestName(s.oneOf)) end
	local d = row.detail -- (its level, zone, and "done" or "in log": Questie's quest row)
	if d and d ~= "" then parts[#parts + 1] = d end
	if s.state == "can" then parts[#parts + 1] = L["can take now"]
	elseif s.state == "locked" and s.why then parts[#parts + 1] = s.why end
	return setmetatable({ detail = table.concat(parts, SEP), pipeHow = how, chainStep = s.n }, { __index = row })
end

--- A quest's whole chain as rows: each step (its own row, seen as a step), then the row saying how far you are. Empty
--- when it isn't part of a chain (nothing before or after it).
function QA.ChainRows(id)
	local I = ns.Integrations
	if not (I and I.QuestRow and type(id) == "number") then return {} end
	local m = Memo()
	local level = MyLevel()
	local whole = QA.Whole(id, m)
	local steps = whole.steps
	local real = 0
	for _, s in ipairs(steps) do if not s.crumb then real = real + 1 end end
	if real < 2 then return {} end
	local states, n, done, inLog, nextStep = {}, 0, 0, 0, nil
	for i, s in ipairs(steps) do
		if not s.crumb then n = n + 1; s.n = n end
		s.state, s.why = QA.StepState(s.id, level, m)
		states[i] = s.state
		if not s.crumb then
			if s.state == "done" then done = done + 1
			elseif s.state == "log" then inLog = inLog + 1 end
			if not nextStep and s.state ~= "done" then nextStep = s end
		end
	end
	local how = L["chain of %s"]:format(QuestName(id))
	local rows = {}
	for _, s in ipairs(steps) do
		local row = I.QuestRow(s.id)
		if row then rows[#rows + 1] = StepView(row, s, real, how) end
	end
	-- (how far you are: "3 of 9 done, 1 in your log"; what's next, the best upgrade still ahead)
	local said = { L["%d of %d done"]:format(done, real) }
	if inLog > 0 then said[#said + 1] = L["%d in your log"]:format(inLog) end
	if whole.more then said[#said + 1] = L["more after these"] end
	local d = {}
	if nextStep then d[#d + 1] = L["next: %s"]:format(QuestName(nextStep.id)) else d[#d + 1] = L["Chain done"] end
	local best = BestAhead(steps, states)
	if best and best.item then d[#d + 1] = L["best for you: %s (step %d)"]:format(best.item, best.step or 0) end
	local sum = ns.NoteRow(table.concat(said, SEP), table.concat(d, SEP))
	sum.chainSummary = true
	rows[#rows + 1] = sum
	return rows
end

----------------------------------------------------------------------
-- "my quest chains", "quest chains in my log": each quest in your log that's a step of a chain, where it stands
-- ("step 3 of 9, 2 done"); Enter lists its whole chain (P.Phrase: "quest chain for <it>", or "<it> > chain")
----------------------------------------------------------------------

local QC = {}
ns.QuestChains = QC
local MINE = { my = true, mine = true, current = true, active = true, log = true, ["in"] = true, ["of"] = true }
local CHAIN = { chain = true, chains = true, questline = true, questlines = true }
local QUESTW = { quest = true, quests = true }

--- "my quest chains": true; nil when the line is something else. (A quest word or "questline" needed: "my chains" is
--- Simple mode's search for chain items, mail and the like)
function QC.Question(text)
	if ns.Asker then return nil end -- (your log, not theirs)
	local t = ns.QuestionText(text)
	if not t then return nil end
	local mine, chain, quest, other = false, false, false, false
	for w in t:gmatch("%S+") do
		if CHAIN[w] then chain = true; if w ~= "chain" and w ~= "chains" then quest = true end
		elseif w == "my" or w == "log" then mine = true
		elseif QUESTW[w] then quest = true
		elseif not (MINE[w] or w == "where" or w == "am" or w == "i" or w == "show" or w == "the") then other = true end
	end
	return (chain and mine and quest and not other) or nil
end

local function OpenChain(v)
	local P, UI = ns.Pipes, ns.UI
	local name = tostring(v.chainOf or v.name)
	local line = P and P.Phrase and P.Phrase(name, "chain") or (name .. " > chain")
	if UI and UI.WalkTo then UI:WalkTo(line, v) end
end
-- (Shift+Enter: the log row's own Enter, as a chain's rows do: ChainRun.lua's P.WalkView)
local function OwnEnter(v, ...)
	local o = rawget(v, "chainRow")
	if o and o.activate then return o.activate(o, ...) end
end

function QC.Answer()
	local title = L["Your quest chains"]
	if not DB() then return { ns.NoteRow(L["Needs Questie: it knows every quest and where it starts"]) }, title end
	local p = ns.providers.quests
	local I = ns.Integrations
	local m = Memo()
	local level = MyLevel()
	local rows = {}
	for _, e in ipairs(p and ns:GetEntries(p) or {}) do
		local id = rawget(e, "questID") or e.questID
		if type(id) == "number" and I and I.QuestRow then
			local whole = QA.Whole(id, m)
			local n, at, done = 0, nil, 0
			for _, s in ipairs(whole.steps) do
				if not s.crumb then
					n = n + 1
					if s.id == id then at = n end
					if Done(s.id, m) then done = done + 1 end
				end
			end
			if n >= 2 and at then
				local d = { L["step %d of %d"]:format(at, n), L["%d of %d done"]:format(done, n) }
				local last = whole.steps[#whole.steps]
				if last and last.id ~= id then d[#d + 1] = L["ends with %s"]:format(QuestName(last.id)) end
				-- (Enter walks to its chain, never the log row's own press: the game's, which opens the quest log)
				rows[#rows + 1] = setmetatable({ detail = table.concat(d, SEP), chainOf = e.name, chainRow = e, activate = OpenChain,
					staysOpen = true, actionVerb = L["show its chain"], secure = false, isOpen = false, after = false,
					secondary = OwnEnter, secondarySecure = e.secure or false, secondaryIsOpen = e.isOpen or false,
					secondaryAfter = e.after or false, _left = n - done }, { __index = e })
			end
		end
	end
	if #rows == 0 then return { ns.NoteRow(L["No quest in your log is part of a chain"]) }, title end
	-- (nearest the end first: the chains you can finish soonest)
	table.sort(rows, function(a, b) if a._left ~= b._left then return a._left < b._left end return tostring(a.name) < tostring(b.name) end)
	ns.ScoreInOrder(rows)
	return rows, title
end
