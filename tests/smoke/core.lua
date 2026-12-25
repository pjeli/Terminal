-- Core, UI, Fuzzy, Highlight, Secure and Debug review fixes (0.36.x): allocation and repaint
-- savings that must not change what shows, and a few behaviours they touched.
local T = ...
local ns, UI, S, F, check, log = T.ns, T.UI, T.S, T.F, T.check, T.log
local Fuzzy, H = ns.Fuzzy, ns.Highlight

do -- rows listed without a search share one empty position table (no table per row)
	local NO = UI.NO_POS
	check(type(NO) == "table" and next(NO) == nil, "UI.NO_POS is an empty table")
	local out = UI:WordSearch(UI:CommandEntries(), "")
	local shared = #out > 1
	for _, e in ipairs(out) do if e._pos ~= NO then shared = false end end
	check(shared, "a mode's whole list (no word yet): every row's _pos is the shared table")
	UI:Open("@item")
	shared = #UI.Results() > 0
	for _, e in ipairs(UI.Results()) do if not e.raw and e._pos ~= NO then shared = false end end
	check(shared, "@kind alone: every row's _pos is the shared table")
	UI:Hide()
	ns:Bump("items:6948") -- (a recent pick: Down on the bare prompt lists it)
	UI:Open(""); UI.lastQuery = nil; UI:Down()
	shared = false
	for _, e in ipairs(UI.Results()) do if e.freqKey == "items:6948" then shared = e._pos == NO end end
	check(shared, "the empty terminal's recent picks: _pos is the shared table")
	check(next(NO) == nil, "nothing wrote into the shared table")
	UI:Hide()
end

do -- (1.10.13, a CurseForge report) the list drawn under a resting pointer doesn't move the selection; moving it does
	local was = _G.GetCursorPosition
	local px, py = 300, 200
	_G.GetCursorPosition = function() return px, py end
	local over = {}
	for i, r in ipairs(UI.rows) do r.IsMouseOver = function() return over[i] == true end end
	local ok, err = pcall(function()
		UI:Open("e")
		check(#UI.Results() > 3 and UI.Selected() == 1, "enough results, the first selected")
		local r3 = UI.rows[3]
		over[3] = true
		r3.scripts.OnEnter(r3) -- (the game: the pointer entered row 3, the rows having come in under it)
		check(UI.Selected() == 1, "the rows came in under a resting pointer: the first stays selected, Enter picks it")
		check(UI.pointerWatch:IsShown(), "waiting for the pointer to move")
		UI.pointerWatch.scripts.OnUpdate(UI.pointerWatch, UI.POINTER_POLL)
		check(UI.Selected() == 1 and UI.pointerWatch:IsShown(), "still resting: still the first")
		px = px + 3
		-- (review) read a few times a second, not every frame: a resting pointer kept it reading the whole session
		local reads, get = 0, _G.GetCursorPosition
		_G.GetCursorPosition = function() reads = reads + 1 return get() end
		UI.pointerWatch.scripts.OnUpdate(UI.pointerWatch, 0.01)
		check(reads == 0 and UI.Selected() == 1, "a frame later: the pointer not read yet")
		UI.pointerWatch.scripts.OnUpdate(UI.pointerWatch, UI.POINTER_POLL)
		_G.GetCursorPosition = get
		check(reads == 1 and UI.Selected() == 3 and not UI.pointerWatch:IsShown(), "the pointer moved: the row it's on is picked")
		over[3], over[2] = nil, true
		py = py + 14
		local r2 = UI.rows[2]
		r2.scripts.OnEnter(r2)
		check(UI.Selected() == 2, "moved onto another row: it's picked at once")
		UI:Open("ea") -- (typed on: the list drawn again under the pointer, now resting on row 2)
		UI.sel = 1; UI:SelectionChanged()
		r3.scripts.OnEnter(r3)
		check(UI.Selected() == 1, "typed on with the pointer resting: the keyboard's row stays")
	end)
	_G.GetCursorPosition = was
	for _, r in ipairs(UI.rows) do r.IsMouseOver = nil end
	UI.pointerWatch:Hide()
	UI:Hide()
	if not ok then check(false, "pointer: " .. tostring(err)) end
end

do -- moving the selection repaints only the selection, not every row; the tooltip isn't rebuilt
	UI:Open("e")
	check(#UI.Results() > 2, "enough results to move through")
	local renders = 0
	local realRender = UI.Render
	UI.Render = function(...) renders = renders + 1; return realRender(...) end
	UI:Move(1)
	check(renders == 0 and UI.Selected() == 2, "Down: no full render, selection on row 2 (" .. renders .. " renders)")
	check(UI.selBar.shown ~= false, "the selection band is placed")
	if ns.Theme.Animation() then check(UI.motion.shown == true, "the band glides (the motion loop runs)") end
	local r2 = UI.rows[3]
	r2.scripts.OnEnter(r2)
	check(renders == 0 and UI.Selected() == 3, "hovering a row: selection follows without a full render")
	UI:Move(100)
	check(renders == 1, "a move that scrolls the list still redraws the rows")
	UI.Render = realRender
	UI:Hide()
	-- tooltip: the same row still selected and its tooltip up: SetHyperlink isn't called again
	UI:Open("hearthstone")
	local tt = _G.TerminalTooltip
	local sets = 0
	local base = tt.SetHyperlink
	tt.SetHyperlink = function(_, l) sets = sets + 1 end
	UI:UpdateTooltip(); UI:UpdateTooltip()
	check(tt.shown == true and sets == 0, "an unchanged tooltip isn't rebuilt (" .. sets .. " SetHyperlink calls)")
	UI:Open("linen")
	check(sets == 1, "another row: the tooltip is built again")
	-- an item the client hasn't loaded ("Retrieving item information"): redrawn once its data is in (0.44.1)
	UI:Hide()
	local cachedWas = C_Item.IsItemDataCachedByID
	local loaded = false
	C_Item.IsItemDataCachedByID = function() return loaded end
	sets = 0
	UI:Open("linen")
	check(sets == 1 and tt.waitID ~= nil, "an item not loaded yet: shown, and waited on: " .. tostring(tt.waitID))
	loaded = true
	T.FlushAll()
	check(sets == 2 and tt.waitID == nil, "its data in: the tooltip is drawn again (" .. sets .. " SetHyperlink calls)")
	-- an item the server doesn't have: its "no" ends the wait, and it isn't asked for again at once (0.44.10)
	UI:Hide()
	local reqWas = C_Item.RequestLoadItemDataByID
	local asks = 0
	C_Item.IsItemDataCachedByID = function() return false end
	C_Item.RequestLoadItemDataByID = function() asks = asks + 1 end
	UI:Open("linen")
	local w, waited = UI.tipWaiter, tt.waitID
	check(w and waited and asks == 1, "waiting on it, asked once: " .. asks)
	if w and waited then w.scripts.OnEvent(w, "ITEM_DATA_LOAD_RESULT", waited, false) end
	check(tt.waitID == nil and asks == 1, "the server's no: not waited on, not asked again: " .. asks)
	T.FlushAll()
	UI:Hide(); UI:Open("linen")
	check(asks == 1, "back on the row a moment later: still not asked again: " .. asks)
	-- (0.44.16) the item-data events (they fire for everything) are heard only while a tooltip waits on an item
	local heard = {}
	w.RegisterEvent = function(_, ev) heard[ev] = true end
	w.UnregisterEvent = function(_, ev) heard[ev] = nil end
	C_Item.IsItemDataCachedByID = function() return false end
	UI:Hide(); T.FlushAll()
	UI:Open("hearthstone")
	check(tt.waitID ~= nil and heard.GET_ITEM_INFO_RECEIVED and heard.ITEM_DATA_LOAD_RESULT, "waiting on an item: its data events heard")
	C_Item.IsItemDataCachedByID = function() return true end
	w.scripts.OnEvent(w, "GET_ITEM_INFO_RECEIVED", tt.waitID, true)
	check(tt.waitID == nil and not heard.GET_ITEM_INFO_RECEIVED and not heard.ITEM_DATA_LOAD_RESULT, "it came in: not heard any more")
	C_Item.IsItemDataCachedByID = function() return false end
	UI:Hide(); T.FlushAll(); UI:Open("hearthstone")
	check(heard.GET_ITEM_INFO_RECEIVED, "(waiting again)")
	local resWas, selWas = UI.results, UI.sel
	UI.results, UI.sel = { { name = "Nothing to show", kind = "slash" } }, 1
	UI:UpdateTooltip()
	check(tt.waitID == nil and not heard.GET_ITEM_INFO_RECEIVED, "moved to a row with no tooltip: the item isn't waited on")
	UI.results, UI.sel = resWas, selWas
	UI:UpdateTooltip()
	check(heard.GET_ITEM_INFO_RECEIVED, "(back on it: waiting again)")
	UI:Hide()
	check(not heard.GET_ITEM_INFO_RECEIVED and not heard.ITEM_DATA_LOAD_RESULT, "the tooltip put away: not heard")
	-- (0.46.15) a spell (another class's talent) whose text isn't in yet ("Improved Frostbolt  Passive"): asked for, and
	-- the tooltip drawn again once it is; its kind's events heard only while waiting
	local CS = C_Spell
	local cachedSpell, descSpell, reqSpell = CS.IsSpellDataCached, CS.GetSpellDescription, CS.RequestLoadSpellData
	local spellIn, spellAsks = false, 0
	CS.IsSpellDataCached = function() return true end
	CS.GetSpellDescription = function() return spellIn and "Increases the damage of your Frostbolt." or "" end
	CS.RequestLoadSpellData = function() spellAsks = spellAsks + 1 end
	C_Item.IsItemDataCachedByID = function() return true end
	local frost = { name = "Improved Frostbolt", kind = "talents", key = "MAGE:1", spellID = 16763,
		getLink = function() return "|cff71d5ff|Hspell:16763:0|h[Improved Frostbolt]|h|r" end }
	UI:Hide(); T.FlushAll()
	UI:Open("hearthstone")
	UI.results, UI.sel = { frost }, 1
	sets = 0
	UI:UpdateTooltip()
	check(sets == 1 and tt.waitKind == "spell" and tt.waitID == 16763 and spellAsks == 1 and heard.SPELL_DATA_LOAD_RESULT
		and heard.SPELL_TEXT_UPDATE and not heard.GET_ITEM_INFO_RECEIVED, "a spell whose text isn't in: shown, asked for, waited on")
	w.scripts.OnEvent(w, "SPELL_TEXT_UPDATE", 999)
	check(sets == 1 and tt.waitID == 16763, "another spell's text: nothing redrawn")
	spellIn = true
	w.scripts.OnEvent(w, "SPELL_TEXT_UPDATE", 16763)
	check(sets == 2 and tt.waitID == nil and not heard.SPELL_TEXT_UPDATE, "its text in: drawn again (" .. sets .. "), not heard any more")
	-- no event: the retries see it come in
	spellIn = false
	tt.entry = nil; UI:UpdateTooltip()
	spellIn = true
	T.FlushAll()
	check(sets == 4 and tt.waitID == nil, "no event, the retries see it in: drawn again (" .. sets .. ")")
	-- already in: nothing waited on
	sets = 0
	tt.entry = nil; UI:UpdateTooltip()
	check(sets == 1 and tt.waitID == nil and spellAsks == 2, "already in: not waited on, not asked: " .. spellAsks)
	-- right after a /reload: a spell the client hasn't loaded gives no link at all, so no tooltip showed until the
	-- terminal was opened again (the player's screenshot): asked for, and drawn once it's in
	local linkIn = false
	CS.IsSpellDataCached = function() return linkIn end
	local rend = { name = "Improved Rend", kind = "talents", key = "WARRIOR:2", spellID = 12286,
		getLink = function() return linkIn and "|cff71d5ff|Hspell:12286:0|h[Improved Rend]|h|r" or nil end }
	UI.results, UI.sel = { rend }, 1
	sets, spellAsks = 0, 0
	tt.entry = nil; UI:UpdateTooltip()
	check(sets == 0 and not tt.shown and tt.waitKind == "spell" and tt.waitID == 12286 and spellAsks >= 1,
		"no link yet: nothing shown, the spell asked for and waited on: " .. spellAsks)
	linkIn = true
	w.scripts.OnEvent(w, "SPELL_DATA_LOAD_RESULT", 12286, true)
	check(sets == 1 and tt.shown and tt.entry == rend and tt.waitID == nil, "it came in: the tooltip shows (" .. sets .. ")")
	-- moved off it before it came in: nothing drawn for it
	linkIn = false
	local other = { name = "Hearthstone", kind = "slash" }
	UI.results, UI.sel = { rend, other }, 1
	tt.entry = nil; UI:UpdateTooltip()
	UI.sel = 2; UI:UpdateTooltip()
	linkIn = true
	w.scripts.OnEvent(w, "SPELL_DATA_LOAD_RESULT", 12286, true)
	check(tt.entry ~= rend, "moved off it before it came in: not drawn for it")
	-- the rows on screen: each spell not loaded asked for once (ready by the time you get to it)
	local asked = {}
	CS.IsSpellDataCached = function(id) return id == 3 end
	CS.RequestLoadSpellData = function(id) asked[#asked + 1] = id end
	UI.results, UI.sel, UI.offset = { { name = "A", spellID = 1 }, { name = "B", spellID = 2 }, { name = "C", spellID = 3 }, { name = "D" } }, 4, 0
	local n1 = UI.PrefetchTips()
	local n2 = UI.PrefetchTips()
	check(n1 == 2 and n2 == 0 and asked[1] == 1 and asked[2] == 2 and #asked == 2,
		"the rows on screen: each spell not loaded asked for once: " .. table.concat(asked, ","))
	CS.IsSpellDataCached, CS.GetSpellDescription, CS.RequestLoadSpellData = cachedSpell, descSpell, reqSpell
	UI.results, UI.sel = resWas, selWas
	UI:Hide()
	w.RegisterEvent, w.UnregisterEvent = nil, nil
	C_Item.RequestLoadItemDataByID = reqWas
	C_Item.IsItemDataCachedByID = cachedWas
	tt.SetHyperlink = base
	UI:Hide()
	check(tt.shown == false, "and it hides with the terminal")
end

do -- the click catcher: an unchanged hover keeps its macros (no recompute per render), quiet tracing
	local calls = 0
	local realCM = S.ClickMacro
	S.ClickMacro = function(...) calls = calls + 1; return realCM(...) end
	UI:Open("wolves across")
	local row = UI.rows[1]
	row.GetLeft, row.GetBottom, row.GetEffectiveScale = function() return 100 end, function() return 300 end, function() return 1 end
	UIParent.GetEffectiveScale = function() return 1 end
	UI:PlaceCatcher(1)
	local c = UI.catcher
	check(c and c.shown == true and c.entry == UI.Results()[1], "catcher laid over the quest row")
	local after = calls
	check(after > 0, "the row's click macro was worked out")
	UI:PlaceCatcher(1)
	UI:Render()
	check(calls == after and c.shown == true and c.entry == UI.Results()[1], "the same row again (hover, render): macros kept, only re-anchored (" .. (calls - after) .. " recomputes)")
	c.lastPoint = nil
	UI:PlaceCatcher(1)
	check(c.lastPoint ~= nil, "it still follows its row")
	S.ClickMacro = realCM
	row.GetLeft, row.GetBottom, row.GetEffectiveScale = nil, nil, nil
	UIParent.GetEffectiveScale = nil
	UI:Hide(); T.FlushAll()
	-- character tabs: traced when armed or clicked, not while the pointer rests on a row
	local savedCF, savedMicro = _G.CharacterFrame, _G.CharacterMicroButton
	_G.CharacterMicroButton = _G.CharacterMicroButton or T.Obj("Button")
	_G.CharacterFrame = T.Obj("Frame"); CharacterFrame.shown = false
	CharacterFrame.ModeTabs = { Tabs = { { frameName = "ReputationFrame" } } }
	local trace = ns.Debug.trace
	-- (by the last line, not the count: the trace keeps 200 lines, full by now in a whole run)
	local n, last = #trace, trace[#trace]
	local m = S.ClickMacro({ click = S.REP_CLICK }, nil, true)
	check(m == nil, "quiet: worked out (a plain-frame tab: no click route, no /run line): " .. tostring(m))
	check(trace[#trace] == last and S.quiet == nil, "quiet: no trace lines for a resting pointer (" .. (#trace - n) .. ")")
	S.ClickMacro({ click = S.REP_CLICK }, nil)
	check(trace[#trace] ~= last, "a press traces the tab's steps as before")
	_G.CharacterFrame, _G.CharacterMicroButton = savedCF, savedMicro
end

do -- narrowing: one more word still scores only the last matches; stale scans are dropped
	UI.lastScan = nil
	UI:Search("wolves"); UI:Search("wolves")
	check(UI.lastSearchNarrowed, "the same words again: narrowed from the last scan")
	local fresh = T.names(UI:Search("wolves across"))
	UI.lastScan = nil
	local full = T.names(UI:Search("wolves across"))
	local same = true
	for k in pairs(fresh) do if not full[k] then same = false end end
	for k in pairs(full) do if not fresh[k] then same = false end end
	check(same and fresh["Wolves Across the Border"], "an added word: the same results either way")
	UI:Search("wolves")
	UI:Search("wolves across")
	check(UI.lastSearchNarrowed, "an added word narrows (every match had the first word)")
	UI:Search("wolves acrozz")
	check(not UI.lastSearchNarrowed, "a different second word: a full scan")
	UI:Search("wolves")
	ns.entriesGen = ns.entriesGen + 1 -- (a list was rebuilt or freed)
	UI:Search("wolvesa")
	check(not UI.lastSearchNarrowed and UI.lastScan and UI.lastScan.gen == ns.entriesGen, "a stale scan isn't reused, and is replaced")
	UI:Open("wolves")
	check(UI.lastScan ~= nil, "a search keeps its scan")
	UI:Hide()
	check(UI.lastScan == nil, "closing drops it (its rows may be freed lists')")
	check(UI:Completion() == nil or true, "the completion memo survives a hide without error")
end

do -- Tab completion of a shared start never cuts inside a letter (Cyrillic shares lead bytes)
	local a, b = "рыбалка", "рыбак"
	ns:RegisterCommand(a, { desc = "x", run = function() return {} end })
	ns:RegisterCommand(b, { desc = "x", run = function() return {} end })
	UI:Open(".ры")
	local got = UI:Completion()
	check(got == ".рыба", "the shared start is whole letters: " .. tostring(got))
	UI:Hide()
	for _, name in ipairs({ a, b }) do
		ns.commands[name] = nil
		for i = #ns.commandOrder, 1, -1 do if ns.commandOrder[i] == name then table.remove(ns.commandOrder, i) end end
	end
end

do -- @kind lookup: one lowercase map, not every alias lowercased per call; kept up to date
	local items = ns.providers.items
	check(ns:ResolveProvider("ITEM") == items and ns:ResolveProvider("items") == items, "aliases and ids resolve")
	local lowers = 0
	local realLower = ns.Lower
	ns.Lower = function(...) lowers = lowers + 1; return realLower(...) end
	ns:ResolveProvider("item")
	check(lowers == 1, "a lookup lowercases only the token (" .. lowers .. " calls)")
	ns.Lower = realLower
	table.insert(items.aliases, "zzalias")
	ns:AliasesChanged()
	check(ns:ResolveProvider("ZZALIAS") == items, "an alias added later is found after AliasesChanged")
	table.remove(items.aliases)
	ns:AliasesChanged()
	check(ns:ResolveProvider("zzalias") == nil, "and gone once removed")
	check(ns:ResolveProvider("ite") == items, "a prefix of an id still resolves")
end

do -- compact rows of a kind never picked aren't read for their kind while scoring
	local kindReads = 0
	local p = { label = "CK", aliases = { "ck" }, explicit = true }
	local mt = ns:CompactMeta(p)
	local inner = mt.__index
	mt.__index = function(t, k) if k == "kind" then kindReads = kindReads + 1 end return inner(t, k) end
	p.collect = function()
		local out = {}
		for i = 1, 50 do out[i] = setmetatable({ name = "Compact Foo " .. i, key = i, _compact = true }, mt) end
		return out
	end
	ns:RegisterProvider("ck", p)
	ns:GetEntries(p)
	kindReads = 0
	local res = UI:Search("@ck foo")
	check(#res >= 50, "the compact rows match")
	check(kindReads == 0, "scoring them read no row's kind (" .. kindReads .. " reads)")
	ns.providers.ck = nil
	for i = #ns.providerOrder, 1, -1 do if ns.providerOrder[i] == "ck" then table.remove(ns.providerOrder, i) end end
	ns:AliasesChanged()
end

do -- the letters lit up are the ones that ranked the row: a needle found as-is is that run
	local s, pos = Fuzzy.match("ab", "xab a-b")
	check(pos and pos[1] == 2 and pos[2] == 3, "the substring's letters, not a scattered match's: " .. tostring(pos and pos[1]) .. "," .. tostring(pos and pos[2]))
	check(s and math.abs(s - Fuzzy.score("ab", "xab a-b")) < 1e-9, "and its score is the ranking score")
	local s2, pos2 = Fuzzy.match("wolf", "wolf")
	check(s2 == 100 and pos2 and #pos2 == 4, "an exact match still scores 100")
	check(Fuzzy.match("wolf", "woof") == nil, "no match stays nil")
	local s3, pos3 = Fuzzy.match("wf", "wolf")
	check(s3 and pos3 and pos3[1] == 1 and pos3[2] == 4 and math.abs(s3 - Fuzzy.score("wf", "wolf")) < 1e-9, "a scattered match still finds its letters, with the ranking score")
end

do -- highlights: one update function for all, and a target already glowing gets no second glow
	local t1, t2 = T.Obj("Frame"), T.Obj("Frame")
	t1.shown, t2.shown = true, true
	H:Clear()
	local g1 = H:Show(t1)
	local again = H:Show(t1)
	check(g1 and again == g1, "the same target: the one glow starts over, no second one")
	local g2 = H:Show(t2)
	check(g2 ~= g1 and g1.scripts.OnUpdate == g2.scripts.OnUpdate, "glows share their OnUpdate")
	H:Clear()
	check(g1.shown == false and g2.shown == false, "cleared")
end

do -- a proxy button clicks the current button of that name, not the one from when it was made
	_G.ZzProxyTarget = T.Obj("Button")
	local p = S.Proxy("ZzProxyTarget")
	check(p and p.attrs.clickbutton == _G.ZzProxyTarget, "proxy clicks the button")
	local old = _G.ZzProxyTarget
	_G.ZzProxyTarget = T.Obj("Button")
	check(S.Proxy("ZzProxyTarget") == p and p.attrs.clickbutton == _G.ZzProxyTarget and p.attrs.clickbutton ~= old, "the button made anew: the proxy points at it")
	check(S.Arm({ button = "ZzProxyTarget" }) and S.armed == "ZzProxyTarget", "and arms")
	S.Disarm()
	_G.ZzProxyTarget = nil
end

do -- Terminal's own blocked call repeating: one record with a count, one chat line
	local D = ns.Debug
	for i = #D.events, 1, -1 do D.events[i] = nil end
	local f = D.frame
	local mark = #log
	for _ = 1, 50 do f.scripts.OnEvent(f, "ADDON_ACTION_BLOCKED", ns.name, "ZzBlocked()") end
	check(#D.events == 1 and D.events[1].times == 50 and D.events[1].stack ~= nil, "50 blocks of one call: one record (x50) with its stack")
	local printed = 0
	for i = mark + 1, #log do if log[i]:find("Blocked ZzBlocked()", 1, true) then printed = printed + 1 end end
	check(printed == 1, "the chat line is printed once (" .. printed .. ")")
	check(table.concat(D.Describe(D.events[1]), " "):find("(x50)", 1, true) ~= nil, "the log says how many")
	f.scripts.OnEvent(f, "ADDON_ACTION_BLOCKED", ns.name, "ZzOther()")
	check(#D.events == 2, "another call: its own record")
	for i = #D.events, 1, -1 do D.events[i] = nil end
end

do -- prewarm: a provider registered after the queue was made is queued too (AtlasLoot, late)
	local W = ns.warm
	local savedQ, savedSeen, savedDone, savedTries = W.queue, W.seen, W.done, W.tries
	W.queue, W.tries, W.seen, W.done = {}, {}, #ns.providerOrder, true
	ns:RegisterProvider("warmlate", { label = "WL", aliases = { "warmlate" }, explicit = true,
		collect = function() return { { name = "Late thing" } } end })
	UI:Hide(); T.FlushAll()
	ns.background = 0
	ns:PrewarmStep()
	check(ns.providers.warmlate._entries and ns.providers.warmlate._entries[1].name == "Late thing", "the late list is built by the prewarm")
	ns.providers.warmlate = nil
	for i = #ns.providerOrder, 1, -1 do if ns.providerOrder[i] == "warmlate" then table.remove(ns.providerOrder, i) end end
	ns:AliasesChanged()
	W.queue, W.seen, W.done, W.tries = savedQ, savedSeen, savedDone, savedTries
end

do -- keys shared by the drawn prompt and the real box: Ctrl+U clears through SetQuery, deletes over a selection
	UI:Open("hearthstone")
	UI.anchor, UI.cursor = 0, 6
	T.key("BACKSPACE")
	check(T.query() == "stone" and UI.cursor == 0 and UI.anchor == nil, "Backspace over a selection removes it: " .. T.query())
	UI:SetQuery("hearthstone", 11)
	UI.anchor, UI.cursor = 6, 11
	T.key("DELETE")
	check(T.query() == "hearth" and UI.cursor == 6, "Delete over a selection removes it: " .. T.query())
	T.withCtrl(function() T.key("N") end)
	check(UI.Selected() == 2 or #UI.Results() < 2, "Ctrl+N moves down")
	T.withCtrl(function() T.key("P") end)
	check(UI.Selected() == 1, "Ctrl+P moves up")
	-- the real text box: the same keys
	UI:EnterEdit()
	T.withCtrl(function() UI.edit.scripts.OnKeyDown(UI.edit, "J") end)
	check(UI.Selected() == 2 or #UI.Results() < 2, "box: Ctrl+J moves down")
	UI.edit.scripts.OnKeyDown(UI.edit, "PAGEUP")
	check(UI.Selected() == 1, "box: PageUp moves to the top")
	T.withCtrl(function() UI.edit.scripts.OnKeyDown(UI.edit, "U") end)
	check(T.query() == "" and UI.cursor == 0, "box: Ctrl+U clears the query through SetQuery")
	UI:Hide(); T.FlushAll()
end

do -- the click catcher and the row menu don't outlive the terminal when the game closes it (a window, Esc)
	local check, logHas = T.check, T.logHas
	local row = UI.rows[1]
	row.GetLeft, row.GetBottom, row.GetEffectiveScale = function() return 100 end, function() return 300 end, function() return 1 end
	UIParent.GetEffectiveScale = function() return 1 end
	local f = _G.TerminalFrame
	local function OpenOver()
		if _G.ForeverClassicUIQuestLog then ForeverClassicUIQuestLog.shown = false end
		if _G.QuestMapFrame then QuestMapFrame.shown = false end
		UI:Open("wolves across")
		UI:PlaceCatcher(1)
		return UI.catcher
	end
	-- the game hides the terminal (no UI:Hide): a frame later the catcher is gone
	local c = OpenOver()
	check(c and c.shown == true, "catcher laid over the quest row")
	f.shown = false; f.scripts.OnHide(f)
	T.FlushAll()
	check(not c.shown and c.entry == nil, "closed by the game: the catcher goes with it")
	-- UI:Hide() after the game already hid it (the early return): the catcher still goes
	c = OpenOver()
	f.shown = false
	UI:Hide()
	check(not c.shown, "Hide on a terminal already gone: the catcher goes")
	f.scripts.OnHide(f); T.FlushAll()
	-- a click on the catcher that opens a window which closes the terminal mid-press: the press still finishes
	c = OpenOver()
	local mark = #T.log
	f.shown = false; f.scripts.OnHide(f) -- (the window the game's click opened closed it)
	if _G.ForeverClassicUIQuestLog then ForeverClassicUIQuestLog.shown = true end
	c.scripts.PostClick(c, "LeftButton")
	T.FlushAll()
	check(logHas("SelectQuest 33", mark + 1), "the click's after-step still runs (the quest selected in the log)")
	check(not c.shown, "and the catcher is gone")
	-- (review, 0.53.6) the list made again after the pointer came to rest (the same row, a new table): the click the game
	-- pressed still finishes
	c = OpenOver()
	local mark2 = #T.log
	local copy = {}
	for k, v in pairs(UI.results[1]) do copy[k] = v end
	UI.results[1] = setmetatable(copy, getmetatable(c.entry))
	c.scripts.PostClick(c, "LeftButton")
	T.FlushAll()
	check(logHas("SelectQuest 33", mark2 + 1), "the list made again: the click's after-step still runs")
	UI:Hide(); T.FlushAll()
	-- the row menu too
	UI:Open("hearthstone")
	UI:ShowRowMenu(1)
	local menu = _G.TerminalRowMenu
	check(menu and menu.shown == true, "the row menu is up")
	f.shown = false; f.scripts.OnHide(f); T.FlushAll()
	check(not menu.shown, "closed by the game: the row menu goes too")
	row.GetLeft, row.GetBottom, row.GetEffectiveScale = nil, nil, nil
	UIParent.GetEffectiveScale = nil
	UI:Hide(); T.FlushAll()
end

do -- compact rows get no new fields from a search with no words, a close spelling, or a big list's few rows
	local p = { label = "CK2", aliases = { "ck2" }, explicit = true }
	local mt = ns:CompactMeta(p)
	local list = {}
	for i = 1, 3 do list[i] = setmetatable({ name = "Zqcompact Thing " .. i, key = i, _compact = true }, mt) end
	p.collect = function() return list end
	ns:RegisterProvider("ck2", p)
	local res = UI:Search("@ck2")
	local clean = #res == 3
	for _, e in ipairs(res) do if rawget(e, "_pos") ~= nil then clean = false end end
	check(clean, "@kind alone: no _pos written on compact rows")
	res = UI:Search("@ck2 zqcopmact")
	clean = #res == 3 and UI.closeSpellings
	for _, e in ipairs(res) do if rawget(e, "_nameHit") ~= nil or rawget(e, "_pos") ~= nil then clean = false end end
	check(clean, "close spellings: no _nameHit written on compact rows (" .. #res .. ")")
	ns.providers.ck2 = nil
	for i = #ns.providerOrder, 1, -1 do if ns.providerOrder[i] == "ck2" then table.remove(ns.providerOrder, i) end end
	ns:AliasesChanged()
	-- a big list (only searched with @kind) with one or two matches lists them: no _nameHit on them either
	local savedStored = ns.providers.stored
	local few = { setmetatable({ name = "Zqbiglist One", key = 1, _compact = true }, mt),
		setmetatable({ name = "Zqbiglist Two", key = 2, _compact = true }, mt) }
	ns.providers.stored = { id = "stored", label = "Stored", explicit = true, collect = function() return few end }
	local fewWas = UI.HINT_FEW
	UI.HINT_FEW = 2
	UI.lastScan = nil
	res = UI:Search("zqbiglist")
	local got = 0
	clean = true
	for _, e in ipairs(res) do
		if e == few[1] or e == few[2] then got = got + 1 end
		if rawget(e, "_compact") and rawget(e, "_nameHit") ~= nil then clean = false end
	end
	check(got == 2 and clean, "a big list's few rows: listed, no _nameHit written (" .. got .. ")")
	UI.HINT_FEW = fewWas
	ns.providers.stored = savedStored
end

do -- Tab completion: candidates that differ only by case are one (non-English letters too)
	ns:RegisterCommand("zzacc", { desc = "x", run = function() return {} end, complete = function() return { "\195\137quipe", "\195\169quipe" } end })
	UI:Open(".zzacc \195\169")
	check(UI:Completion() == ".zzacc \195\137quipe ", "one candidate in any case: completed with a space: " .. tostring(UI:Completion()))
	UI:Hide(); T.FlushAll()
	ns.commands.zzacc = nil
	for i = #ns.commandOrder, 1, -1 do if ns.commandOrder[i] == "zzacc" then table.remove(ns.commandOrder, i) end end
end

-- An empty prompt's hint (an example, "fzf") starts a little after the cursor; a completion of typed text doesn't.
io.write("[hint gap]\n")
do
	local ns, UI, check = T.ns, T.UI, T.check
	UI:Open("")
	UI:FuzzyOnce()
	local g = UI.ghost
	check(g:IsShown() and g.lastPoint and g.lastPoint[4] == select(1, UI:PromptXY(0)) + UI.HINT_GAP,
		"the empty prompt's hint sits HINT_GAP px after the cursor: " .. tostring(g.lastPoint and g.lastPoint[4]))
	UI:Hide(); T.FlushAll()
	ns.db.easyMode = false; UI:EasyChanged()
	UI:Open(".hel")
	local x0 = select(1, UI:PromptXY(4))
	check(not g:IsShown() or (g.lastPoint and g.lastPoint[4] == x0), "a completion of typed text carries straight on: " .. tostring(g.lastPoint and g.lastPoint[4]))
	UI:Hide(); T.FlushAll()
end

-- Shift+Enter's view never runs the row's own Enter steps: an NPC's target press pinned it on the map too (its
-- `after` came through __index from Enter's)
do
	local pinned = false
	local e = { name = "Hogger", kind = "npc", secure = { macro = function() return "/run C_Test.X()" end },
		isOpen = function() return true end, after = function() pinned = true end,
		secondarySecure = { macro = function() return "/targetexact Hogger" end }, secondary = function() end }
	local v = UI.SecureView(e, true)
	check(v and v.secure == e.secondarySecure and not v.after and not (v.isOpen and v.isOpen(v)),
		"Shift+Enter's view: no Enter after-step or isOpen through the row")
	local w = UI.SecureView(e, false)
	check(w == e, "Enter's view is the row itself")
end

-- .fzf (an alias) runs fuzzy finding like .fuzzy, and an exact alias is the top row whatever else matches
do
	local r = UI:ExactCommandFirst({ { cmd = ns.commands.help }, { cmd = ns:FindCommand("fuzzy") } }, "fzf")
	check(r[1].cmd == ns:FindCommand("fuzzy"), "an exact command alias comes first")
	UI:Open("")
	T.typeText(".fzf")
	T.key("ENTER")
	T.FlushAll()
	check(UI.fzf and UI:IsShown(), ".fzf opens fuzzy finding")
	UI:Hide(); T.FlushAll()
end

-- fuzzy finding's glow: a style and a colour of its own (0.43.6)
do
	local Th = ns.Theme
	check(Th.Get().fzfGlow == "breathe" and Th.Get().fzfColor == false, "glow defaults: breathing, the selection colour")
	UI:Open("")
	UI:FuzzyOnce("")
	check(UI.glow and UI.glow:IsShown(), "the glow shows in fuzzy finding")
	check(Th.Set("fzfColor", "ff00ff") and Th.Get().fzfColor == "ff00ff", ".set fzfColor ff00ff")
	local tx = UI.glow.tex[1]
	check(tx.color and math.abs(tx.color[1] - 1) < 0.01 and tx.color[2] < 0.01, "the glow takes its own colour")
	check(Th.Set("fzfColor", "accent") and Th.Get().fzfColor == false and Th.Format("fzfColor", false) == "accent", ".set fzfColor accent: back to the selection colour")
	check(Th.Set("fzfGlow", "bright") and UI.GlowStyle()[1] > 0.5, "bright: stronger rings")
	check(Th.Set("fzfGlow", "off") and not UI.glow:IsShown(), "off: no glow, even in fuzzy finding")
	check(not Th.Set("fzfGlow", "sparkly"), "an unknown glow style is refused")
	Th.Set("fzfGlow", "breathe")
	check(UI.glow:IsShown(), "back on while fuzzy finding")
	UI:Hide(); T.FlushAll()
end

do -- (0.47.0 review) one pointing at a time, and a finder can end it; hidden parts of a window aren't walked
	local H = ns.Highlight
	local foundA, foundB, triesA = false, false, 0
	H:When(function() triesA = triesA + 1 return nil end, function() foundA = true end, 50)
	H:When(function() return {} end, function() foundB = true end, 50)
	T.FlushAll()
	check(foundB and not foundA and triesA == 0, "a newer pointing ends the older one (it never looked again): " .. triesA)
	local looks, gaveUp = 0, false
	H:When(function() looks = looks + 1 if looks == 2 then return false end return nil end, function() end, 50, function() gaveUp = true end)
	T.FlushAll()
	check(looks == 2 and not gaveUp, "a finder saying false ends it at once: " .. looks)
	-- ns.FindFrame: a hidden frame's children aren't asked for (they're hidden too)
	local walked = 0
	local leaf = T.Obj("Frame"); leaf.shown = true
	local hidden = T.Obj("Frame"); hidden.shown = false
	hidden.GetChildren = function() walked = walked + 1 return leaf end
	local root = T.Obj("Frame"); root.shown = true
	root.GetChildren = function() return hidden end
	check(ns.FindFrame(root, function(f) return f == leaf end, 5) == nil and walked == 0, "under a hidden frame: not walked")
end

do -- (1.4.1) the shared name helpers: one place for a spell's name, an item's name, your class, squeezed spaces
	local saveSpell, saveItem, saveClass, saveInfo = _G.C_Spell, _G.C_Item, _G.UnitClass, _G.GetSpellInfo
	_G.C_Spell = { GetSpellName = function(id) if id == 7 then error("boom") end return id == 5 and "Frostbolt" or (id == 6 and "" or nil) end }
	_G.GetSpellInfo = function(id) return id == 9 and "Old Spell" or nil end
	check(ns.SpellName(5) == "Frostbolt", "a spell's name by its id")
	check(ns.SpellName(6) == nil and ns.SpellName(7) == nil, "an empty name or an erroring call is no name")
	check(ns.SpellName(9) == "Old Spell", "no C_Spell name: GetSpellInfo's")
	check(ns.SpellName(0) == nil and ns.SpellName(nil) == nil and ns.SpellName("5") == nil, "0, nil or a string id: no name")
	_G.C_Spell = nil
	check(ns.SpellName(9) == "Old Spell" and ns.SpellName(5) == nil, "no C_Spell at all: still no error")
	_G.C_Item = { GetItemNameByID = function(id) return id == 100 and "Flint" or nil end }
	check(ns.ItemName(100) == "Flint" and ns.ItemName(101) == nil and ns.ItemName(0) == nil, "an item's name by its id, nil when the client has none")
	_G.UnitClass = function() return "Mage", "MAGE", 8 end
	check(ns.ClassToken() == "MAGE", "your class's token")
	_G.UnitClass = nil
	check(ns.ClassToken() == nil, "no UnitClass: nil, no error")
	check(ns.Squeeze("  a   b \t c  ") == "a b c", "runs of spaces made one, none at the ends")
	local seen
	local saveLink = ns.LinkInChat
	ns.LinkInChat = function(t) seen = t end
	local spec, fallback = ns.ChatBoxPair(function(e) return "[" .. e.name .. "]" end)
	fallback({ name = "Flint" })
	check(seen == "[Flint]" and type(spec) == "table" and type(spec.macro) == "function", "ChatBoxPair: the spec and Terminal's own fallback from one text function")
	check(tostring(spec.macro({ name = "Flint" })):find("[Flint]", 1, true) ~= nil, "the spec's line carries the text")
	ns.LinkInChat = saveLink
	_G.C_Spell, _G.C_Item, _G.UnitClass, _G.GetSpellInfo = saveSpell, saveItem, saveClass, saveInfo
end

do -- (1.4.2) the four largest files split: each part loads right after the file it came from, and what it reads of that
	-- file's own was handed over (a name left behind would be a nil global, which Lua never reports)
	local toc = io.open("Terminal/Terminal.toc"):read("*a"):gsub("\r", "")
	local function After(first, nexts)
		local at = toc:find(first .. "\n" .. table.concat(nexts, "\n") .. "\n", 1, true)
		check(at ~= nil, first .. " is followed by " .. table.concat(nexts, ", ") .. " in the TOC")
	end
	After("Providers\\Mail.lua", { "Providers\\MailRows.lua" })
	After("Search\\Steps\\Chains.lua", { "Search\\Steps\\ChainLearn.lua", "Search\\Steps\\ChainRun.lua" })
	After("Search\\Questions\\Rewards.lua", { "Search\\Questions\\QuestUpgrades.lua", "Search\\Questions\\QuestFacts.lua" })
	After("UI\\Bar.lua", { "UI\\BarMenu.lua" })
	local function Handed(what, t, names)
		local missing = {}
		for _, n in ipairs(names) do if type(t) ~= "table" or t[n] == nil then missing[#missing + 1] = n end end
		check(#missing == 0, what .. " hands over everything its parts read (missing: " .. table.concat(missing, ", ") .. ")")
	end
	Handed("Mail.lua", ns.Mail._, { "Boxes", "Dirty", "Store", "NotificationKind" })
	Handed("Chains.lua", ns.Pipes._, { "Entries", "ItemOf", "ItemName", "Icon", "AtlasCraft", "LootIndex", "OwnRecipes", "StoredByID",
		"SOURCE_LABEL", "REAGENT_LABEL", "ShowItem", "View", "NearSaid", "AddQuestie", "SimpleOn" })
	Handed("Rewards.lua", ns.QuestRewards._, { "DB", "QuestIdOf", "QuestsOf", "QUEST", "FILLER", "ForYou" })
	Handed("Bar.lua", ns.Bar._, { "state", "ById", "SortParts", "Real" })
	check(type(ns.QuestRewards.ForYouIn) == "function" and type(ns.Mail.SendCancelled) == "function", "what the parts ask of each other by name is there")
	check(type(ns.Pipes.relations.learn) == "table" and type(ns.Pipes.Run) == "function" and type(ns.Bar.Update) == "function"
		and type(ns.Mail.OnEvent) == "function" and type(ns.QuestRewards.Chain) == "function", "every part's own is still on its module")
end

do -- (1.4.4) ns:AfterWarm: what's registered for a list runs once the idle warm-up has built it, with its rows
	local W = ns.warm
	local got, calls = nil, 0
	ns:RegisterProvider("warmhook", { label = "WHk", aliases = { "warmhook" }, lazy = true,
		collect = function() return { { name = "Hooked thing" } } end })
	ns:AfterWarm("warmhook", function() error("one that fails doesn't stop the others or the warm-up") end)
	ns:AfterWarm("warmhook", function(list) calls = calls + 1; got = list end)
	local was = { queue = W.queue, done = W.done, seen = W.seen, tries = W.tries, bg = ns.background }
	W.queue, W.done, ns.background = nil, nil, 0
	UI:Hide(); T.FlushAll()
	local steps = 0
	while steps < 400 and not ns.providers.warmhook._entries do ns:PrewarmStep(); steps = steps + 1 end
	-- (1.14.11) one a step, each after the last one's slices: started together they shared no frame's milliseconds
	check(calls == 0 and #W.after >= 2, "what waits on it isn't run in the frame that built it: " .. calls .. ", " .. #W.after)
	ns.background = 1
	ns:PrewarmStep(); ns:PrewarmStep(); ns:PrewarmStep()
	check(calls == 0 and #W.after >= 2, "nor while another reads ahead: " .. calls)
	ns.background = 0
	ns:PrewarmStep()
	local one = #W.after
	ns:PrewarmStep()
	check(#W.after == one - 1, "one a step: " .. one .. " -> " .. #W.after)
	while steps < 800 and calls == 0 do ns:PrewarmStep(); steps = steps + 1 end
	check(calls == 1 and got ~= nil and got == ns.providers.warmhook._entries and got[1].name == "Hooked thing",
		"after the warm-up builds a list, what waits on it is run with its rows, once: " .. calls)
	while steps < 800 and not W.done do ns:PrewarmStep(); steps = steps + 1 end
	check(calls == 1, "and not again while the list stays built: " .. calls)
	ns.providers.warmhook, ns.afterWarm.warmhook = nil, nil
	for i = #ns.providerOrder, 1, -1 do if ns.providerOrder[i] == "warmhook" then table.remove(ns.providerOrder, i) end end
	ns:AliasesChanged()
	W.queue, W.done, W.seen, W.tries, ns.background = was.queue, was.done, was.seen, was.tries, was.bg
	T.FlushAll()
end

do -- (1.5.5, the player's trace: the recipes to learn took 200 ms in one frame) a list's `prewarm`: the warm-up starts
	-- its read-ahead, waits while it runs (ns.background), and builds the list after it
	local W = ns.warm
	local started, built = 0, 0
	ns:RegisterProvider("warmahead", { label = "WA", aliases = { "warmahead" }, lazy = true,
		prewarm = function() started = started + 1; ns.background = (ns.background or 0) + 1; return true end,
		collect = function() built = built + 1 return { { name = "Ahead thing" } } end })
	ns:RegisterProvider("warmbehind", { label = "WB", aliases = { "warmbehind" }, lazy = true, collect = function() return {} end })
	local was = { queue = W.queue, done = W.done, seen = W.seen, tries = W.tries, bg = ns.background }
	W.queue, W.done, ns.background = nil, nil, 0
	UI:Hide(); T.FlushAll()
	local steps = 0
	while steps < 400 and started == 0 do ns:PrewarmStep(); steps = steps + 1 end
	check(started == 1 and built == 0, "its read-ahead started; the list isn't built in that step: " .. started .. ", " .. built)
	check(W.queue[1] == "warmahead", "it's next in line, before a list made from it: " .. tostring(W.queue[1]))
	for _ = 1, 5 do ns:PrewarmStep() end
	check(built == 0, "nor while the read-ahead runs: " .. built)
	ns.background = 0 -- (it's done)
	while steps < 800 and not ns.providers.warmahead._entries do ns:PrewarmStep(); steps = steps + 1 end
	check(built == 1 and started == 1 and ns.providers.warmahead._entries and ns.providers.warmahead._entries[1].name == "Ahead thing",
		"built after it, the read-ahead run once: " .. started .. ", " .. built)
	ns.providers.warmahead, ns.providers.warmbehind, W.prepared.warmahead = nil, nil, nil
	for i = #ns.providerOrder, 1, -1 do if ns.providerOrder[i] == "warmahead" or ns.providerOrder[i] == "warmbehind" then table.remove(ns.providerOrder, i) end end
	ns:AliasesChanged()
	W.queue, W.done, W.seen, W.tries, ns.background = was.queue, was.done, was.seen, was.tries, was.bg
	T.FlushAll()
end

do -- (1.4.17, the release review) a list a search built before the warm-up came to it: what waits on it still runs, once
	local W = ns.warm
	local calls = 0
	ns:RegisterProvider("warmearly", { label = "WE", aliases = { "warmearly" }, lazy = true,
		collect = function() return { { name = "Early thing" } } end })
	ns:AfterWarm("warmearly", function() calls = calls + 1 end)
	ns:GetEntries(ns.providers.warmearly) -- (a search built it first)
	local was = { queue = W.queue, done = W.done, seen = W.seen, tries = W.tries, bg = ns.background }
	W.queue, W.done, ns.background = nil, nil, 0
	UI:Hide(); T.FlushAll()
	local steps = 0
	while steps < 800 and not W.done do ns:PrewarmStep(); steps = steps + 1 end
	check(calls == 1, "built before the warm-up reached it: what waits on it run all the same, once: " .. calls)
	W.queue, W.done = nil, nil
	steps = 0
	while steps < 800 and not W.done do ns:PrewarmStep(); steps = steps + 1 end
	check(calls == 1, "and not again on another pass: " .. calls)
	ns.providers.warmearly, ns.afterWarm.warmearly, W.hooked.warmearly = nil, nil, nil
	for i = #ns.providerOrder, 1, -1 do if ns.providerOrder[i] == "warmearly" then table.remove(ns.providerOrder, i) end end
	ns:AliasesChanged()
	W.queue, W.done, W.seen, W.tries, ns.background = was.queue, was.done, was.seen, was.tries, was.bg
	T.FlushAll()
end

io.write("[core: review: the chat box's macro is one line; a command named with an accented capital found]\n")
do
	-- (a line break split the macro: what followed it was sent as a /say line)
	local m = ns.ChatBoxMacro("first\nsecond\r\nthird")
	check(m and not m:find("[\r\n]") and m:find("first second third", 1, true), "a line break in the text: one /run line: " .. tostring(m))
	-- (RegisterCommand folded names with :lower(), ASCII only; FindCommand with ns.Lower: "Été" was never found)
	ns:RegisterCommand("Ét\195\169zzq", { desc = "test", run = function() return {} end })
	check(ns:FindCommand("\195\137T\195\137ZZQ") ~= nil and ns:FindCommand("\195\169t\195\169zzq") ~= nil, "found by any case")
	ns:UnregisterCommand("\195\137t\195\169zzq")
	check(ns:FindCommand("\195\169t\195\169zzq") == nil and ns.commands["\195\169t\195\169zzq"] == nil, "and dropped again")
end
