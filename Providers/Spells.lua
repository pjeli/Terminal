local ns = select(2, ...)
local L = ns.L
local H = ns.Highlight

-- Spells (@spell): every spell in your spellbook.
--   Enter        opens the spellbook on the spell and points at it. The game's own book: opened by its
--                micro button and turned to the spell's tab and page by the game's own clicks in the same
--                press (Secure.lua's "Turning a window", NAV below), so nothing runs tainted; with that
--                turned off (.nav), opened with your Spellbook key and the spell pointed at once it shows.
--                ClassicUIForever's classic book: turned to the spell's tab and page, as you would,
--                through the parts its public API (ClassicUIForeverAPI) hands out, and the highest
--                rank shown is pointed at.
--   Shift+Enter  casts it: a /cast line on the secure macro button, pressed by the game. Passive
--                spells can't be cast. In combat Enter can't be handed to the game, so neither works.

local SP = {}
ns.Spells = SP

local BANK = Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
local ITEM_SPELL = Enum.SpellBookItemType and Enum.SpellBookItemType.Spell or 1

local Secret, Call = ns.Secret, ns.Safe -- (Util.lua)

----------------------------------------------------------------------
-- What a spell does (0.68.8, the player's pick: "my spells that stun", "instant spells", "spells that cost no mana",
-- "30 yard spells", cast:/cost:/range:/cd: in Search/Filters/Others.lua). Its facts as the game gives them, and its
-- description for the search's words: your spellbook's and every class's (@classspell). Kept for the session only:
-- the game has them each session again, and the saved file stays as it was.
----------------------------------------------------------------------

SP.DESC_ASK = 100 -- (spells asked to load each time a list is made; the rest the next time)
SP.DESC_WAIT = 2 -- (s after descriptions arrive before the lists are made again: they come in bursts)
local facts, descs, asked = {}, {}, {}

--- A spell's facts, or nil when the game can't say: { cast = seconds (0: instant or channeled), channeled, passive,
--- cost (of its first power; 0: none), costPercent (a cost given as a share of your mana: that share; cost then about
--- that much of yours), power ("mana", "rage", "energy"), range (yards, its longest; 0: on yourself),
--- cd (its own cooldown, seconds) }. A fact the game doesn't give is nil (a filter on it then passes no spell).
function SP.Facts(id)
	if type(id) ~= "number" then return nil end
	local f = facts[id]
	if f then return f end
	local S = C_Spell
	local info = S and S.GetSpellInfo and Call(S.GetSpellInfo, id)
	if type(info) ~= "table" then return nil end -- (not kept: asked again next time)
	local function N(x) return type(x) == "number" and not Secret(x) and x or nil end
	f = { passive = S.IsSpellPassive and Call(S.IsSpellPassive, id) == true or false }
	local ct = N(info.castTime)
	f.cast = ct and ct / 1000 or nil
	f.range = N(info.maxRange)
	-- (a channeled spell has no cast time either: its tooltip's line says "Channeled", the game's own word)
	local word = _G.SPELL_CAST_CHANNELED
	if f.cast == 0 and type(word) == "string" and C_TooltipInfo and C_TooltipInfo.GetSpellByID then
		local tip = Call(C_TooltipInfo.GetSpellByID, id)
		for _, l in ipairs(type(tip) == "table" and type(tip.lines) == "table" and tip.lines or {}) do
			if type(l) == "table" and (l.leftText == word or l.rightText == word) then f.channeled = true break end
		end
	end
	f.channeled = f.channeled or false
	local get = (S.GetSpellPowerCost) or _G.GetSpellPowerCost
	local costs = get and Call(get, id)
	if type(costs) == "table" then
		f.cost = 0
		for _, c in ipairs(costs) do
			local n, pct = type(c) == "table" and N(c.cost), type(c) == "table" and N(c.costPercent)
			if (n and n > 0) or (pct and pct > 0) then
				f.cost = n or 0
				-- (a share of your mana alone, cost 0: costing all the same. It went in as 0, so cost:free listed it and
				-- cost:mana left it out: review. About that share of your mana now, at least 1)
				if pct and pct > 0 then
					f.costPercent = pct
					if f.cost == 0 then
						local max = _G.UnitPowerMax and N(Call(_G.UnitPowerMax, "player", N(c.type)))
						f.cost = max and max > 0 and math.max(1, math.floor(max * pct / 100 + 0.5)) or pct
					end
				end
				f.power = type(c.name) == "string" and not Secret(c.name) and ns.Lower(c.name) or nil
				break
			end
		end
	end
	local cd = _G.GetSpellBaseCooldown and N(Call(_G.GetSpellBaseCooldown, id))
	f.cd = cd and cd / 1000 or nil
	facts[id] = f
	return f
end

--- A spell's description, lowercase, one line ("" for one with none), kept in `store`; nil while the game hasn't sent it
--- (asked for, noted in `asked`, when `budget` has room: { n = how many more may be asked }). Talents.lua's too.
function SP.DescOf(id, budget, store, asked)
	if type(id) ~= "number" then return "" end
	local got = store and store[id]
	if got then return got end
	local S = C_Spell
	if not (S and S.GetSpellDescription) then return "" end
	local ok, d = pcall(S.GetSpellDescription, id)
	if ok and type(d) == "string" and not Secret(d) then
		local cached = S.IsSpellDataCached and select(2, pcall(S.IsSpellDataCached, id)) == true
		if d ~= "" or cached or asked[id] == "in" then -- (its data in: no description is none)
			got = ns.Lower(ns.Plain(d)):gsub("%s+", " ")
			if store then store[id] = got end
			return got
		end
	end
	if not asked[id] and S.RequestLoadSpellData and (not budget or budget.n > 0) then
		asked[id] = true
		if budget then budget.n = budget.n - 1 end
		pcall(S.RequestLoadSpellData, id)
	end
	return nil
end
function SP.Desc(id, budget) return SP.DescOf(id, budget, descs, asked) end
function SP.ForgetFacts() facts, descs, asked = {}, {}, {} end -- (tests)
-- (a talent, another spec, a level or a new rank: a spell's cast time, cost, range and cooldown may be others now; they
-- stayed the first ones read, all session. Read again when a filter next asks; the words of its description stay)
local factsWatch = CreateFrame("Frame")
for _, ev in ipairs({ "SPELLS_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE", "PLAYER_TALENT_UPDATE", "ACTIVE_PLAYER_SPECIALIZATION_CHANGED",
	"TRAIT_CONFIG_UPDATED", "PLAYER_LEVEL_UP" }) do
	pcall(factsWatch.RegisterEvent, factsWatch, ev)
end
factsWatch:SetScript("OnEvent", function()
	if next(facts) == nil then return end
	facts = {}
	ns.entriesGen = ns.entriesGen + 1 -- (a search narrowed from the last one judged by the old numbers)
end)

--- A frame that waits for the spell data SP.DescOf asked for (`Asked()`: its asked table): once one comes in, `done()`
--- after `Wait()` seconds (they come in bursts). Its `due` is true while that's pending.
function SP.WatchDescs(Asked, Wait, done)
	local f = CreateFrame("Frame")
	pcall(f.RegisterEvent, f, "SPELL_DATA_LOAD_RESULT")
	f:SetScript("OnEvent", function(_, _, id)
		-- (only one asked for and not in yet: the event comes for every spell anything loads, again for one in already)
		local waiting = Asked()
		if waiting[id] ~= true then return end
		waiting[id] = "in"
		if f.due then return end
		f.due = true
		C_Timer.After(Wait(), function()
			f.due = false
			done()
		end)
	end)
	return f
end
SP.descFrame = SP.WatchDescs(function() return asked end, function() return SP.DESC_WAIT end, function()
	local CS = ns.ClassSpells
	if CS and CS.ForgetRows then CS.ForgetRows() end -- (another class's rows are made once: made again with them)
	ns:Changed("spells")
	ns:Changed("classspells")
end)

--- One spellbook slot's spell: id, passive, rank text; nil for anything else (flyouts, future
--- spells, empty slots). This client can give no item info for a slot it lists, so then the
--- slot's type and id are asked instead (as ClassicUIForever's book does).
local function SlotSpell(slot)
	local it = Call(C_SpellBook.GetSpellBookItemInfo, slot, BANK)
	if type(it) == "table" then
		if Secret(it.itemType) or it.itemType ~= ITEM_SPELL or it.isOffSpec == true then return nil end
		local id = it.spellID or it.actionID
		if type(id) ~= "number" or Secret(id) or id <= 0 then return nil end
		local passive = it.isPassive
		return id, (not Secret(passive)) and passive == true, (not Secret(it.subName)) and it.subName or nil
	end
	if not C_SpellBook.GetSpellBookItemType then return nil end
	local ok, kind, id = pcall(C_SpellBook.GetSpellBookItemType, slot, BANK)
	if not ok or Secret(kind) or Secret(id) or kind ~= ITEM_SPELL or type(id) ~= "number" or id <= 0 then return nil end
	local passive = C_Spell.IsSpellPassive and Call(C_Spell.IsSpellPassive, id)
	local sub = C_Spell.GetSpellSubtext and Call(C_Spell.GetSpellSubtext, id)
	return id, (not Secret(passive)) and passive == true, (type(sub) == "string" and not Secret(sub)) and sub or nil
end

--- ClassicUIForever's API when its spellbook stands in for the client's, else nil.
local function CUF()
	local A = _G.ClassicUIForeverAPI
	if type(A) == "table" and type(A.GetFrame) == "function" and Call(A.IsOn, "spellBook") then return A end
end

--- The spellbook showing now (ClassicUIForever's, the client's, a classic one), or nil.
function SP.Book()
	local A = CUF()
	if A then
		local f = Call(A.GetFrame, "spellBook")
		return f and f:IsVisible() and f or nil
	end
	local p = _G.PlayerSpellsFrame
	local book = p and p.SpellBookFrame
	if book and book:IsVisible() then return book end
	local s = _G.SpellBookFrame
	if s and s:IsVisible() then return s end
end

local function BookOpen() return SP.Book() ~= nil end

-- The game's own spellbook (no ClassicUIForever) is turned to the spell by the game's own clicks (0.46.18, Secure.lua's
-- "Turning a window"): the press opens it with its micro button when it's closed, then each step clicks the search
-- box's clear button, the spell's tab or a page arrow, picked by reading the book (its categories, its pages' element
-- lists); the book's own code does the turning, untainted. Then Terminal points at the spell. Until 0.46.2 the game
-- pressed /run ... SpellBookFrame:GoToSpell(id), but a /run line runs tainted, and the book's items set up by it held
-- tainted slots (a click on a spell there, C_SpellBook.CastSpellBookItem, could be blocked).46.17 only opened it and
-- pointed. Turned off (.nav) or not possible: opened with your spellbook key and pointed at.

--- The game's own book (PlayerSpellsFrame.SpellBookFrame), shown or not; nil without it.
local function GameBook()
	local p = _G.PlayerSpellsFrame
	return p and p.SpellBookFrame or nil
end

--- The spell's slot in the book (its own rank: the entry keeps the highest known).
local function SlotOf(e)
	if not C_SpellBook.FindSpellBookSlotForSpell then return nil end
	local ok, s, b = pcall(C_SpellBook.FindSpellBookSlotForSpell, e.spellID, false, true, false, false)
	if ok and type(s) == "number" then return s, b end
end

--- One step toward the spell in the game's own book: the button to click, and why; nil when it shows (or can't be
--- reached by a click). Reads only: the book's categories, its tab buttons, its pages' element lists, its page arrows.
function SP.NavStep(e)
	local book = GameBook()
	if not (book and book:IsVisible()) then return nil, "the book isn't showing" end
	local search = book.SearchBox
	if search and search.GetText then
		local ok, t = pcall(search.GetText, search)
		if ok and type(t) == "string" and t ~= "" then
			return search.clearButton, "clear the book's search"
		end
	end
	local slot, bank = SlotOf(e)
	if not slot then return nil, "no spellbook slot for " .. tostring(e.name) end
	local cat
	for _, c in ipairs(rawget(book, "categoryMixins") or {}) do
		local ok, has = pcall(c.ContainsSlot, c, slot, bank)
		if ok and has then cat = c break end
	end
	if not cat then return nil, "no tab holds slot " .. slot end
	local tabs = rawget(book, "CategoryTabSystem") or rawget(book, "TabSystem")
	local okID, tabID = pcall(cat.GetTabID, cat)
	local okCur, cur = pcall(book.GetTab, book)
	if okID and okCur and tabID ~= cur then
		if not (tabs and tabs.GetTabButton) then return nil, "no tab system to switch with" end
		local okB, btn = pcall(tabs.GetTabButton, tabs, tabID)
		return okB and btn or nil, "the spell's tab"
	end
	local paged = rawget(book, "PagedSpellsFrame")
	local list = paged and rawget(paged, "viewDataList")
	local pc = paged and rawget(paged, "PagingControls")
	if type(list) ~= "table" or not pc then return nil, "the book's pages aren't laid out" end
	local perPage = tonumber(rawget(paged, "viewsPerPage")) or 1
	local at
	for vi, view in ipairs(list) do
		for _, el in ipairs(view) do
			if type(el) == "table" and not el.isSpacer and el.slotIndex == slot and (bank == nil or el.spellBank == nil or el.spellBank == bank) then
				at = vi break
			end
		end
		if at then break end
	end
	if not at then return nil, "the spell isn't on any page of its tab" end
	local page, now = math.ceil(at / perPage), tonumber(rawget(pc, "currentPage")) or 1
	if page > now then return rawget(pc, "NextPageButton"), ("page %d, from %d"):format(page, now) end
	if page < now then return rawget(pc, "PrevPageButton"), ("page %d, from %d"):format(page, now) end
	return nil, "on its page"
end

-- what the clicks write, read after the press (Secure.lua): the page the book shows
local NAV = {
	route = "spellbook", step = SP.NavStep,
	watch = { function()
		local book = GameBook()
		local paged = book and rawget(book, "PagedSpellsFrame")
		return paged and rawget(paged, "PagingControls"), "currentPage"
	end },
	watchName = function() return L["the spellbook's page"] end,
}

--- Whether the press turns the game's own book (else ClassicUIForever's route, or the key and pointing).
local function Turns()
	if CUF() or not ns.Secure.NavOn("spellbook") then return false end
	-- your spellbook key taken by another addon's book (ClassicUIForever's): its route
	if ns.Secure.EffectiveAction("TOGGLESPELLBOOK") ~= "TOGGLESPELLBOOK" then return false end
	return true
end

local function NavMacro(e)
	-- (a spell's row only: the Spellbook panel row shares this spec, and turning nothing would still clear the book's
	-- search)
	if type(e) ~= "table" or not e.spellID or not Turns() then return nil end
	local book = GameBook()
	local open
	if not (book and book:IsVisible()) then
		open = ns.Secure.ClickLine("SpellbookMicroButton")
		if not open then return nil end
	end
	return (ns.Secure.NavMacro(NAV, e, open))
end

-- open = nothing to press (the spellbook key would toggle an open book shut): only turned (ClassicUIForever's) or
-- pointed at; the game's own book being turned is always pressed (its macro opens it only when it's closed)
local function IsOpen(e) return BookOpen() and not Turns() end
SP.IsOpen = IsOpen -- (tests)

--- The game's own book (turned by the press): the spell's item there, found by its spellbook slot
--- (only read: its items keep slotIndex/spellBank). The entry's id is its highest rank's.
function SP.ClientButton(book, e)
	local paged = book.PagedSpellsFrame or book
	local slot, bank = SlotOf(e)
	local item = ns.FindFrame(paged, function(f)
		if slot then return f.slotIndex == slot and (bank == nil or f.spellBank == bank) end
		return type(f.spellBookItemInfo) == "table" and f.spellBookItemInfo.spellID == e.spellID
	end, 8)
	if item then return item.Button or item end
end

SP.SECURE = { macro = NavMacro, binding = "TOGGLESPELLBOOK", buttons = { "SpellbookMicroButton" } }

--- The page's button for the spell: its own (highest known) rank, else the highest rank of it shown.
local function OnPage(A, book, e)
	local best, bestSlot
	for _, btn in ipairs(book.Buttons or {}) do
		local id = Call(A.SpellOnButton, btn)
		if id then
			if id == e.spellID then return btn, true end
			if Call(C_Spell.GetSpellName, id) == e.name and (not bestSlot or (btn.slot or 0) > bestSlot) then
				best, bestSlot = btn, btn.slot or 0
			end
		end
	end
	return best, false
end

local MAX_PAGES = 40

--- ClassicUIForever's book turned to the spell, as a player would: its tab (the spell's skill line),
--- then page by page from the first until it shows. Its tabs and page arrows are its own plain
--- buttons, which its API hands to other addons; the search box is left empty. Returns the button.
function SP.TurnTo(A, book, e)
	local btn, exact = OnPage(A, book, e)
	if exact then return btn end
	local search = book.Search
	if search and search.GetText and (search:GetText() or "") ~= "" then search:SetText("") end
	local tab
	for _, t in ipairs(book.SkillTabs or {}) do
		if t:IsShown() and t.line == e.line then tab = t break end
	end
	if tab then tab:Click() else ns:Trace("spells: no tab for skill line " .. tostring(e.line)) end
	local prev, nxt = book.PrevPage, book.NextPage
	for _ = 1, MAX_PAGES do
		if not (prev and prev:IsEnabled()) then break end
		prev:Click()
	end
	local page, fallbackPage = 1, nil
	for _ = 1, MAX_PAGES do
		local b, ex = OnPage(A, book, e)
		if ex then
			ns:Trace(("spells: %s on page %d"):format(e.name, page))
			return b
		end
		if b then fallbackPage = page end -- a lower rank of it: the last page with one is kept
		if not (nxt and nxt:IsEnabled()) then break end
		nxt:Click()
		page = page + 1
	end
	if not fallbackPage then
		ns:Trace("spells: " .. tostring(e.name) .. " isn't on any page of its tab")
		return nil
	end
	for _ = 1, page - fallbackPage do if prev then prev:Click() end end
	ns:Trace(("spells: %s (a lower rank shown) on page %d"):format(e.name, fallbackPage))
	return (OnPage(A, book, e))
end

SP.WATCH = 200 -- looks (a tenth of a second apart) for the spell in the game's own book: 20 seconds to turn to it
SP.HINT_AFTER = 8 -- looks before saying it isn't on the page showing

--- After the book opened: turn it to the spell (ClassicUIForever's) or point at it when it shows (the game's own).
local function PointAtSpell(e)
	local A = CUF()
	ns:Trace("spells: pointing at " .. tostring(e.name) .. (A and " (ClassicUIForever's book)" or " (client book)"))
	local turned, last, looks, seen = false, nil, 0, false
	H:When(function()
		local book = SP.Book()
		if not book then if seen then return false end return nil end -- (closed again after it showed: nothing more to look for)
		seen = true
		if A then
			-- turned once; after that only looked at (the highlight's retries don't turn it again)
			if turned then return (OnPage(A, book, e)) end
			turned = true
			return SP.TurnTo(A, book, e)
		end
		-- the game's book, opened by this press, fills its page in over its first frames: point only once the
		-- same frame shows the spell on two looks in a row (a tenth of a second apart). Not on this page: said once,
		-- and looked for until SP.WATCH runs out (pointed at as soon as you turn to it)
		local item = SP.ClientButton(book, e)
		if item and item == last then return item end
		last = item
		looks = looks + 1
		if looks == SP.HINT_AFTER and not item then
			ns:Print(L["%s isn't on this page of your spellbook: turn to it and Terminal points at it."]:format(tostring(e.name)))
		end
		return nil
	end, function(target) H:Show(target) end, A and 25 or SP.WATCH, function()
		-- for a .debug log: which step found nothing
		local book = SP.Book()
		local slot = SlotOf(e)
		ns:Trace(("spells: gave up pointing at %s (book shown: %s, its slot: %s, frame found: %s)"):format(
			tostring(e.name), book and "yes" or "no", tostring(slot), tostring(book and SP.ClientButton(book, e) ~= nil)))
	end)
end

-- Without the secure route (no binding, no button): try the book's own openers.
local function SpellLink(e) return Call(C_Spell.GetSpellLink, e.spellID) end

local function OpenSpellBook(e)
	local A = CUF()
	if A then
		Call(A.Open, "spellBook")
	else
		ns:Print(L["Couldn't open your spellbook from the terminal. Press your Spellbook key."])
		return
	end
	PointAtSpell(e)
end

-- Shift+Enter: cast it. The game presses the /cast line (Terminal's own code can't cast).
local function CastMacro(e) return not e.passive and ("/cast " .. e.name) or nil end
local CAST_SPEC = { macro = CastMacro }
local NeverOpen = ns.Never -- nothing to open first: always pressed
local function CastAfter(e) ns:Trace("spells: the game cast " .. tostring(e.name)) end
-- only when the game couldn't be handed the press: in combat, or a passive spell
local function CastFallback(e)
	if e.passive then
		ns:Print(L["%s is passive: there's nothing to cast."]:format(tostring(e.name)))
	elseif InCombatLockdown() then
		ns:Print(L["In combat: Terminal can't cast %s (the game doesn't allow it then)."]:format(tostring(e.name)))
	else
		ns:Trace("spells: no secure button to cast " .. tostring(e.name))
		ns:Print(L["Couldn't cast %s from the terminal."]:format(tostring(e.name)))
	end
end

----------------------------------------------------------------------
-- On your bars or not (is:unplaced; "spells not on my bars")
--
-- A spell is placed when a bar you have holds it (any rank, or a macro casting it), the stance bar has it, or a key is
-- bound to it ("SPELL <name>") or to a macro casting it. Which action slots are bars you have follows Blizzard's own
-- bar code (Forever's ActionButtonUtil.AddPlayerActionBarsContainingSlots): 12 slots a page; pages 1-2 the main bar,
-- 3-6 and 13-15 the side and bottom bars (only when shown: switched on in the settings), 7-10 the stance and form bars
-- (when you have stances or forms: you see each in its own). Not counted: the main bar's first page for a warrior with
-- stances (always in one, so its stance bar shows instead: seen in game, Overpower in slot 8 while in Berserker Stance),
-- and any slot outside those pages (vehicle, override, and slot 181, where Blood Fury sat unseen; the spellbook's own
-- tooltip said "You haven't added this to your action bars"). C_ActionBar.IsOnBarOrSpecialBar counts those hidden
-- slots, so it isn't used. As the spellbook does (Forever's SpellSearchUtil), passive spells and auto attacks (Attack,
-- Shoot, Auto Shot) are never "unplaced"; unlike it, a macro or a key counts, and so does another stance's bar.
----------------------------------------------------------------------

SP.SIDE_BARS = { [3] = "MultiBarRight", [4] = "MultiBarLeft", [5] = "MultiBarBottomRight", [6] = "MultiBarBottomLeft",
	[13] = "MultiBar5", [14] = "MultiBar6", [15] = "MultiBar7" }
SP.KEEP_PLACED = 2 -- (s the names are kept: a bar switched on or off in the settings shows by the next search)
local placedNames, placedAt -- { [lowercase name] = true } (nil: worked out again when asked)

--- Whether an action slot is on a bar you have (see above).
function SP.SlotCounts(slot)
	local page = math.floor((slot - 1) / 12) + 1
	if page == 1 then
		-- (a warrior is always in a stance once he has one: the first page never shows)
		local _, class = Call(_G.UnitClass, "player")
		return not (class == "WARRIOR" and (Call(_G.GetNumShapeshiftForms) or 0) > 0)
	end
	if page == 2 then return true end
	if page >= 7 and page <= 10 then return (Call(_G.GetNumShapeshiftForms) or 0) > 0 end -- (no stances or forms: never shown)
	local bar = SP.SIDE_BARS[page]
	if not bar then return false end
	local f = _G[bar]
	if not (f and f.IsShown) then return true end -- (no such frame here: not judged, counted)
	return Call(f.IsShown, f) and true or false
end

-- the slash words that cast or use something, the game's own (other languages) and English
-- (and those taking a list, split on commas: /cast and /use aren't, an item's name may have one: "Thunderfury,
-- Blessed Blade of the Windseeker"; 1.13.13)
local castWords, listWords
local function CastWords()
	if castWords then return castWords, listWords end
	castWords = { cast = true, use = true, castsequence = true, castrandom = true, userandom = true }
	listWords = { castsequence = true, castrandom = true, userandom = true }
	for _, k in ipairs({ "CAST", "USE", "CASTSEQUENCE", "CASTRANDOM", "USERANDOM" }) do
		for i = 1, 8 do
			local w = _G["SLASH_" .. k .. i]
			if type(w) == "string" then
				w = ns.Lower((w:gsub("^/", "")))
				castWords[w] = true
				if k ~= "CAST" and k ~= "USE" then listWords[w] = true end
			end
		end
	end
	return castWords, listWords
end

--- Each name a macro's text casts or uses, in order: fn(line number, name); fn giving true stops. Conditions, "!",
--- "(Rank 3)", reset= dropped, each ";" clause's conditions before a list is split on commas ("/castrandom
--- [flyable,nomounted] A, B"). One reading for every macro check (Spells' unplaced, Keybinds' is:nokey, Macros'
--- is:broken; 1.13.13, there were two that read them differently).
function SP.MacroCasts(body, fn)
	if type(body) ~= "string" or ns.Secret(body) then return end
	local words, lists = CastWords()
	local n = 0
	for line in (body .. "\n"):gmatch("([^\n]*)\n") do
		n = n + 1
		local cmd, args = line:gsub("\r$", ""):match("^%s*/(%S+)%s+(.+)$")
		cmd = cmd and ns.Lower(cmd)
		if cmd and words[cmd] then
			local list = lists[cmd]
			for clause in args:gmatch("[^;]+") do
				clause = clause:gsub("%b[]", ""):gsub("reset=%S+", "")
				for part in clause:gmatch(list and "[^,]+" or "[^\n]+") do
					local name = part:gsub("^%s*!?%s*", ""):gsub("%s*%(.-%)%s*$", ""):gsub("%s+$", "")
					if name ~= "" and fn(n, name) then return end
				end
			end
		end
	end
end

--- The spell names a macro's text casts or uses (lowercase -> true).
function SP.MacroSpellNames(body, into)
	into = into or {}
	SP.MacroCasts(body, function(_, name) into[ns.Lower(name)] = true end)
	return into
end

local function SpellNameOf(id)
	local n = type(id) == "number" and C_Spell and C_Spell.GetSpellName and Call(C_Spell.GetSpellName, id)
	return (type(n) == "string" and n ~= "" and not Secret(n)) and n or nil
end

-- a macro's spells by its index: what it casts now (GetMacroSpell) and every name its text casts
local function AddMacro(index, into)
	SP.MacroSpellNames(Call(_G.GetMacroBody, index), into)
	local n = SpellNameOf(Call(_G.GetMacroSpell, index))
	if n then into[ns.Lower(n)] = true end
end

--- Every spell name on your bars or keys (lowercase -> true), kept a moment and until something changes.
function SP.PlacedNames()
	local now = GetTime()
	if placedNames and now - (placedAt or 0) < SP.KEEP_PLACED then return placedNames end
	local into = {}
	local used, counted = 0, 0
	for slot = 1, 180 do
		local has = Call(_G.HasAction, slot)
		if has then used = used + 1 end
		if has and SP.SlotCounts(slot) then
			counted = counted + 1
			local kind, id, sub = Call(_G.GetActionInfo, slot)
			if Secret(kind) or Secret(id) or Secret(sub) then kind = nil end -- (never compared: a secret value errors)
			if kind == "spell" then
				local n = SpellNameOf(id)
				if n then into[ns.Lower(n)] = true end
			elseif kind == "macro" then
				-- (a macro's id is what it shows, not its number: a spell's id when it shows a spell, as Blizzard's
				-- action buttons read it; the macro itself found by its name, for every spell its text casts. the id
				-- was taken for the macro's number, another macro or none read)
				if sub == "spell" and type(id) == "number" then
					local n = SpellNameOf(id)
					if n then into[ns.Lower(n)] = true end
				end
				local text = Call(_G.GetActionText, slot)
				local index = type(text) == "string" and not Secret(text) and text ~= "" and Call(_G.GetMacroIndexByName, text)
				if type(index) == "number" and index > 0 then AddMacro(index, into) end
			end
		end
	end
	-- the stance bar
	for i = 1, Call(_G.GetNumShapeshiftForms) or 0 do
		local n = SpellNameOf(select(4, Call(_G.GetShapeshiftFormInfo, i)))
		if n then into[ns.Lower(n)] = true end
	end
	-- macros on a key of their own (character macros are numbered from 121)
	local global, perChar = Call(_G.GetNumMacros)
	local function Macro(i)
		local name = Call(_G.GetMacroInfo, i)
		if type(name) == "string" and name ~= "" and not Secret(name) and Call(_G.GetBindingKey, "MACRO " .. name) then AddMacro(i, into) end
	end
	for i = 1, tonumber(global) or 0 do Macro(i) end
	for i = 121, 120 + (tonumber(perChar) or 0) do Macro(i) end
	if used ~= SP.lastUsed or counted ~= SP.lastCounted then -- (traced when the bars change)
		ns:Trace(("spells: %d action slots in use, %d on bars you have (the first page %s)"):format(used, counted,
			SP.SlotCounts(1) and "counted" or "not counted: a warrior is always in a stance"))
	end
	SP.lastUsed, SP.lastCounted = used, counted
	placedNames, placedAt = into, now
	return into
end

-- the auto attack or a ranged one (Attack, Shoot, Auto Shot): the spellbook never calls those missing from your bars
local function AutoAttack(id)
	if type(id) ~= "number" or not C_Spell then return false end
	for i = 1, 2 do
		local f = C_Spell[i == 1 and "IsAutoAttackSpell" or "IsRangedAutoAttackSpell"]
		local yes = f and Call(f, id)
		if not Secret(yes) and yes == true then return true end -- (never compared while secret)
	end
	return false
end

--- A spell you can cast that isn't on any bar you have or a key; false for anything else (passives, auto attacks,
--- other rows).
function SP.Unplaced(e)
	if e.kind ~= "spells" or e.passive or e.ability or type(e.name) ~= "string" or AutoAttack(e.spellID) then return false end
	if SP.PlacedNames()[ns.Lower(e.name)] then return false end
	if Call(_G.GetBindingKey, "SPELL " .. e.name) then return false end
	return true
end

local placeEvents = CreateFrame("Frame")
SP.placeEvents = placeEvents -- (tests)
for _, ev in ipairs({ "ACTIONBAR_SLOT_CHANGED", "UPDATE_BINDINGS", "UPDATE_MACROS", "UPDATE_SHAPESHIFT_FORMS", "SPELLS_CHANGED",
	"PLAYER_ENTERING_WORLD" }) do
	pcall(placeEvents.RegisterEvent, placeEvents, ev)
end
placeEvents:SetScript("OnEvent", function() placedNames = nil end)

-- "spells not on my bars" (both modes; Advanced: @spell is:unplaced): a line of these words, a spell word and one
-- that says "not on a bar" among them; any other words narrow the answer by name ("frost spells not on my bars")
local QUESTION_WORDS = {}
for w in ([[spell spells ability abilities not on my any the action actionbar actionbars bar bars missing from off
	unplaced placed what which show me list all i have are arent isnt is that of keys key keybinds keybind binds hotkeys
	or and yet learned known a]]):gmatch("%a+") do QUESTION_WORDS[w] = true end
local SUBJECT = { spell = true, spells = true, ability = true, abilities = true }

--- The question's words to narrow by ({ ... }, maybe empty), or nil when the line isn't the question.
function SP.Question(text)
	local t = ns.QuestionText(text, { ["not"] = true })
	if not t then return nil end
	t = " " .. t:gsub("%s+", " ") .. " "
	local says = t:find(" not on [%a ]-bars? ") or t:find(" arent on [%a ]-bars? ") or t:find(" isnt on [%a ]-bars? ")
		or t:find(" missing from [%a ]-bars? ") or t:find(" off [%a ]-bars? ") or t:find(" unplaced ") or t:find(" not placed ")
	if not says then return nil end
	local subject, rest = false, {}
	for w in t:gmatch("%S+") do
		if SUBJECT[w] then subject = true
		elseif not QUESTION_WORDS[w] then rest[#rest + 1] = w end
	end
	if not subject then return nil end
	return rest
end

--- "spells not on my bars": the unplaced spells in the spellbook's order, narrowed by the question's other words, as
--- Advanced syntax: its answer and its Alt+` (docs/QUESTIONS.md 4.1); the footer.
function SP.UnplacedLine(words)
	local parts = { "@spell", "is:unplaced" }
	for _, w in ipairs(words or {}) do parts[#parts + 1] = w end
	parts[#parts + 1] = "sort:list"
	return table.concat(parts, " ") .. " "
end
function SP.UnplacedNote(words, rows)
	if #rows > 0 then return L["Spells not on your bars or keys"] end
	return (words and #words > 0) and L["None of those spells is off your bars"] or L["Every spell you can cast is on a bar or a key"]
end

ns:RegisterProvider("spells", {
	label = L["Spell"],
	color = "ff9d7bff",
	aliases = { "spell", "spells", "ability", "abilities", "spellbook", "classspell", "classspells", "allspells", "classabilities" },
	-- (LEARNED_SPELL_IN_SKILL_LINE: this client's name for it; LEARNED_SPELL_IN_TAB is gone and was never registered.)
	events = { "SPELLS_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE", "PLAYER_TALENT_UPDATE", "ACTIVE_PLAYER_SPECIALIZATION_CHANGED" },
	guard = 2,
	collect = function()
		local out, byName = {}, {}
		local budget = { n = SP.DESC_ASK }
		for line = 1, (Call(C_SpellBook.GetNumSpellBookSkillLines) or 0) do
			local li = Call(C_SpellBook.GetSpellBookSkillLineInfo, line)
			if type(li) == "table" and not li.shouldHide and type(li.itemIndexOffset) == "number" then
				local tab = (not Secret(li.name)) and li.name or ""
				for slot = li.itemIndexOffset + 1, li.itemIndexOffset + (li.numSpellBookItems or 0) do
					local id, passive, rank = SlotSpell(slot)
					local info = id and Call(C_Spell.GetSpellInfo, id)
					local name = type(info) == "table" and info.name
					if type(name) == "string" and name ~= "" and not Secret(name) then
						-- one row per spell: ranks of it share the name, the highest (listed last) is kept
						local e = byName[name]
						if not e then
							e = { name = name, activate = OpenSpellBook, secure = SP.SECURE, isOpen = IsOpen, after = PointAtSpell,
								getLink = SpellLink } -- (its link made when selected, not per spell on every rebuild)
							byName[name] = e
							out[#out + 1] = e
						end
						local rankText = type(rank) == "string" and rank ~= "" and rank or nil
						-- (every rank's id, for "spellid claw": Search/Questions/SpellIds.lua)
						e.ranks = e.ranks or {}
						e.ranks[#e.ranks + 1] = { id, rankText }
						-- known by its name: learning a new rank mustn't make it another row (its history kept)
						e.key, e.spellID, e.icon, e.passive, e.line = name, id, info.iconID, passive, line
						e.tab = tab
						e.detail = ns.Detail(passive and L["Passive"] or nil, rankText, tab)
						-- (and what it does: "spells that stun")
						e.text = tab .. (passive and " passive" or "") .. " " .. (SP.Desc(id, budget) or "")
						if passive then
							e.secondary, e.secondarySecure, e.secondaryIsOpen, e.secondaryAfter = CastFallback, nil, nil, nil
						else
							e.secondary, e.secondarySecure, e.secondaryIsOpen, e.secondaryAfter = CastFallback, CAST_SPEC, NeverOpen, CastAfter
						end
					end
				end
			end
		end
		-- (your spells: class:mine and class:<your class> keep them, as the spells of other classes have theirs)
		local okC, cname, cfile = pcall(UnitClass, "player")
		if okC and type(cfile) == "string" then
			for _, e in ipairs(out) do e.classFile, e.className = cfile, cname end
		end
		-- (a hunter with OneForAll: each rank of each pet ability, learned or not; is:ability. 1.0.37, was @tame's)
		local pets = ns.HunterPets
		if pets and pets.on and pets.AbilityRows then
			local ok, rows = pcall(pets.AbilityRows)
			if ok and type(rows) == "table" then for _, e in ipairs(rows) do out[#out + 1] = e end end
		end
		return out
	end,
})
