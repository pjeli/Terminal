local ADDON, ns = ...
_G.Terminal = ns -- public API for other addons

ns.name = ADDON
ns.version = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version")) or "dev"

-- Translations: L[<an English text>] is the player's language's (Locales/<lang>.lua, loaded right after this file:
-- CurseForge's packager fills them in from its localization tool), else the English itself. Keys are the English texts;
-- a text with a value in it is a format string ("%s can't be shared."; translators may write %1$s / %2$s to change the
-- order). tests/gen_locale.py lists every key in Locales/enUS.lua (the file CurseForge imports).
ns.LOCALE = (GetLocale and GetLocale()) or "enUS"
ns.L = setmetatable({}, { __index = function(_, k) return k end })

local DEFAULTS = {
	freq = {}, -- usage counts, used to boost frequently picked results
	recent = {}, -- freqKeys of the last things picked, newest first (the terminal's history)
	debug = false, -- .debug on: print blocked actions and Terminal's own steps
	history = {}, -- lines run from the prompt, newest first (Up arrow on an empty prompt)
}

ns.providers = {}
ns.providerOrder = {}
ns.commands = {}
ns.commandOrder = {}

----------------------------------------------------------------------
-- Utilities
----------------------------------------------------------------------

--- Lines in the main chat window as system text (what terminal commands answer with). lines.window (a title): too many
--- for chat, which keeps the last hundred or so: a window to read, and one line in chat saying so.
function ns:Output(lines)
	if type(lines) ~= "table" then return end
	if lines.window and ns.ShowText then
		ns:ShowText(lines.window, lines, { read = true })
		lines = { ns.L["%s: in a window. Esc closes it."]:format(lines.window) }
	end
	local info = ChatTypeInfo and ChatTypeInfo.SYSTEM
	local r, g, b = 1, 1, 0
	if info then r, g, b = info.r or r, info.g or g, info.b or b end
	local chat = DEFAULT_CHAT_FRAME
	for _, line in ipairs(lines) do
		line = tostring(line)
		if chat and chat.AddMessage then chat:AddMessage(line, r, g, b) else print(line) end
	end
end

function ns:Print(...)
	local parts = {}
	for i = 1, select("#", ...) do
		parts[i] = tostring((select(i, ...)))
	end
	print("|cff33ff99Terminal|r: " .. table.concat(parts, " "))
end

function ns.LoadBlizz(addon)
	if C_AddOns.IsAddOnLoaded(addon) then return true end
	pcall(C_AddOns.LoadAddOn, addon)
	return C_AddOns.IsAddOnLoaded(addon)
end

--- What of this kind was ever picked: { [key] = times } (its freqKeys "kind:key", the key also as a number when it is
--- one, so a compact row's own key looks it up without building a string), or false. Lets scoring skip compact rows
--- of kinds nobody picked, and read the rest without making "kind:key" per row.
-- one pick count into the by-kind index: "kind:key" -> kinds[kind][key] (the key also as a number when it is one)
local function FreqNote(kinds, k, n)
	local id, key = nil, nil
	if type(k) == "string" then id, key = k:match("^([^:]+):(.*)$") end
	if not id then return end
	local t = kinds[id]
	if not t then t = {}; kinds[id] = t end
	t[key] = n
	local num = tonumber(key)
	if num and tostring(num) == key then t[num] = n end
end

function ns:FreqKind(kind)
	local kinds = self.freqKinds
	if not kinds then
		kinds = {}
		for k, n in pairs(self.db and self.db.freq or {}) do FreqNote(kinds, k, n) end
		self.freqKinds = kinds
	end
	return kinds[kind] or false
end

--- Put a link in the chat box: into the text being typed when the box is open, else the box opens with it.
function ns.LinkInChat(link)
	if type(link) ~= "string" or link == "" then return false end
	if ChatEdit_InsertLink and ChatEdit_InsertLink(link) then return true end
	if ChatFrame_OpenChat then ChatFrame_OpenChat(link) return true end
	return false
end

--- A line the game runs that opens the chat box with `text` a moment after the press ("|" written as \124), or nil
--- when too long (or nothing). Use it rather than ns.LinkInChat wherever a press can carry it: the chat box's code is
--- Blizzard Lua, and Terminal's code running it would taint what it writes (see CLAUDE.md, delayed taint).
function ns.ChatBoxMacro(text)
	if type(text) ~= "string" or text == "" then return nil end
	-- (a line break would end the /run line there, and the game send what follows as a /say line: a space instead,
	-- the chat box is one line anyway)
	local lit = text:gsub("[\r\n]+", " "):gsub("\\", "\\\\"):gsub("\"", "\\\""):gsub("|", "\\124")
	-- (into what's being typed when the box is open, as ns.LinkInChat does; else the box opened with it)
	local run = "/run C_Timer.After(.1,function() local t=\"" .. lit .. "\" if not ChatEdit_InsertLink(t) then ChatFrame_OpenChat(t) end end)"
	local max = ns.Secure and ns.Secure.MACRO_MAX or 255
	return #run <= max and run or nil
end

--- Always false: the `isOpen` of a result that is always pressed (nothing has to be open first), shared.
function ns.Never() return false end
ns.ChatBoxNeverOpen = ns.Never -- (the chat box spec's: always pressed)

--- A secure spec (Shift+Enter's) that has the game open the chat box with textOf(e): `secondarySecure = ns.ChatBoxSpec(f)`.
function ns.ChatBoxSpec(textOf)
	return { macro = function(e)
		local ok, t = pcall(textOf, e)
		return ok and ns.ChatBoxMacro(t) or nil
	end }
end
--- Both halves of a "link in chat" row from one text function: that spec, and what Terminal runs itself where no
--- press can carry it (a fight): `local CHATBOX, ToChatBox = ns.ChatBoxPair(ShareText)` for `secondarySecure` and
--- `secondary`.
function ns.ChatBoxPair(textOf)
	return ns.ChatBoxSpec(textOf), function(e) ns.LinkInChat(textOf(e)) end
end

function ns:Bump(freqKey)
	if not freqKey or not self.db then return end
	self.db.freq[freqKey] = (self.db.freq[freqKey] or 0) + 1
	-- (the index made already: this pick put in it, not the whole of db.freq read again by the next search)
	if self.freqKinds then FreqNote(self.freqKinds, freqKey, self.db.freq[freqKey]) end
	-- history: most recent first, each thing once
	local recent = self.db.recent
	if type(recent) ~= "table" then recent = {}; self.db.recent = recent end
	for i = #recent, 1, -1 do
		if recent[i] == freqKey then table.remove(recent, i) end
	end
	table.insert(recent, 1, freqKey)
	for i = #recent, 41, -1 do recent[i] = nil end
end

----------------------------------------------------------------------
-- Providers
--
-- ns:RegisterProvider("id", {
--     label    = "Items",              -- shown on the right of each row
--     color    = "ff7fb2ff",           -- label colour (AARRGGBB)
--     aliases  = { "item", "bag" },    -- accepted after @ in the terminal
--     events   = { "BAG_UPDATE_DELAYED" }, -- events that invalidate the cache
--     explicit = true,                 -- only searched with @kind (or a mode)
--     plain    = function(p, list) return rows end, -- what a search not naming it reads: a part of the list
--                                      -- (made once per list: achievements give only the earned ones)
--     more     = function(p) return rows end, -- rows made only when the list is named (@kind, a category, a question);
--                                      -- a plain search and the warm-up never make them (Keybinds: the free keys)
--     lazy     = true,                 -- skipped on empty queries (heavy index)
--     guard    = 1.0,                  -- events within N s of a collect wait until then
--     selfEvents = true,               -- ...or are ignored when collecting fired them itself (ns.firedOwn)
--     ignoreEvent = function(event) end, -- true: that event isn't a change for this list (Keybinds: Terminal's own Enter)
--     idleDrop = 600,                  -- free the entries after N s without a search
--     warmDirty = 2,                   -- read again N s after its events, terminal closed (a costly list in use)
--     onDrop   = function end,       -- ...and free whatever else the provider keeps
--     refreshOnOpen = true,            -- re-collect each time the terminal opens (a number: when older than that, s)
--     noCombat = true,                 -- Enter does nothing in combat (protected actions)
--     busy     = function return "Indexing..." end, -- still loading: the terminal shows a
--                                      -- spinner with this text on mouse-over (nil: ready)
--     collect  = function return { entry, ... } end,
-- })
--
-- Entry fields:
--   name (required), key, icon, detail, text (extra searchable text),
--   color (|cffrrggbb prefix for the name), link (hyperlink for tooltip),
--   tip (plain tooltip string), activate = function(entry, args) end,
--   secondary = function(entry, args) end  (Shift+Enter)
----------------------------------------------------------------------

local eventFrame = CreateFrame("Frame")
local watchers = {}

function ns:WatchEvent(event, provider)
	if not watchers[event] then
		watchers[event] = {}
		if not pcall(eventFrame.RegisterEvent, eventFrame, event) then
			watchers[event] = nil
			return
		end
	end
	table.insert(watchers[event], provider)
end

--- A kind's name in title case, as English titles are written ("Quest log" -> "Quest Log", "Crafting mat" -> "Crafting
--- Mat"; NPC, CVar, AddOn as they are): on an English client only, other languages keep their own rules (German's
--- nouns, French's sentence case). 1.0.23, the player's ask.
local SMALL_WORDS = { a = true, an = true, the = true, ["and"] = true, ["or"] = true, of = true, to = true, ["in"] = true,
	on = true, at = true, by = true, ["for"] = true }
function ns.TitleCase(s)
	if type(s) ~= "string" then return s end
	local loc = ns.LOCALE or (GetLocale and GetLocale())
	if loc ~= "enUS" and loc ~= "enGB" then return s end
	local first = true
	return (s:gsub("%S+", function(w)
		local small = not first and SMALL_WORDS[w:lower()]
		first = false
		if small then return w end
		return w:sub(1, 1):upper() .. w:sub(2)
	end))
end

function ns:RegisterProvider(id, def)
	def.id = id
	if ns.UI then ns.UI.kindsMeasured = nil end -- (its label in the kinds' column: measured again, UI/List.lua)
	def.label = ns.TitleCase(def.label or id)
	def.aliases = def.aliases or {}
	def._dirty = true
	if not self.providers[id] then
		table.insert(self.providerOrder, id)
	end
	self.providers[id] = def
	if ns.LocalizeKind then ns.LocalizeKind(def) end -- the game's words for @kind (Locale.lua)
	self:AliasesChanged()
	for _, ev in ipairs(def.events or {}) do
		self:WatchEvent(ev, def)
	end
	-- (a list another addon registers once Terminal has loaded: its Simple-mode category and verbs, Simple.lua; see
	-- docs/PROVIDERS.md)
	if ns.Easy and ns.Easy.Adopt then ns.Easy.Adopt(def) end
end

--- A list's rows changed in a way no game event of its `events` tells: it's made again the next time it's searched.
function ns:Changed(id)
	local p = self.providers[id]
	if p then
		p._dirty = true
		if ns.WarmLater then ns.WarmLater(p) end -- (a costly list: read again in the background, not in a keystroke)
	end
	-- (who else wants to know: Terminal: Share sends your bank again when @stored's records change)
	for i = 1, #ns.changedHooks do pcall(ns.changedHooks[i], id) end
end
ns.changedHooks = {}

--- Call after adding to a provider's aliases once it's registered: the @kind lookup is rebuilt.
function ns:AliasesChanged() self.aliasMap, self.prefixOf = nil, nil end

--- How a list is named to the player (.mem, traces, Alt+`): "@<its first alias>"; a list no @ names (`noKind`) by how a
--- search reaches it (its `reach`: "@recipe is:unknown"), else by its label.
function ns:KindName(p)
	if not p then return nil end
	if p.noKind then return p.reach or p.label end
	return "@" .. ((p.aliases and p.aliases[1]) or p.id)
end

--- Every lowercase word that names a provider after @ (its id, label and aliases), the first
--- registered keeping a word two of them share. Built once, not lowercased on every lookup.
local function AliasMap(self)
	local map = {}
	for _, id in ipairs(self.providerOrder) do
		local p = self.providers[id]
		local function put(word) word = ns.Lower(word); if not map[word] then map[word] = p end end
		if not p.noKind then -- (a list no @ names: only a filter reaches it, "@recipe is:unknown")
			put(id)
			put(p.label)
			for _, a in ipairs(p.aliases) do put(a) end
		end
	end
	self.aliasMap = map
	self.prefixOf = {} -- (a typed start's list, worked out once while the lists stay the same: ResolveProvider)
	return map
end

function ns:ResolveProvider(token)
	token = ns.Lower(token)
	-- (the map made first, even for "": ns:ResolveProvider("") is how others ask for it)
	local map = self.aliasMap or AliasMap(self)
	if token == "" then return nil end
	local p = map[token]
	if p then return p end
	local memo = self.prefixOf
	if not memo then memo = {}; self.prefixOf = memo end
	local kept = memo[token]
	if kept ~= nil then return kept or nil end
	-- (a kind named by the start of its id: the first in order, unless another's id is the start of that one's:
	-- "@loo" is @loot, not @lootlog, though the loot log registered first)
	local best
	for _, id in ipairs(self.providerOrder) do
		if not self.providers[id].noKind and id:sub(1, #token) == token and (not best or (#id < #best and best:sub(1, #id) == id)) then best = id end
	end
	-- (else by the start of another of its names, the same way: "@conv" is @leyline's @convergence, the player's ask
	-- after 1.11.0; only when no list's own name starts so, so "@loo" stays @loot)
	if not best then
		local word
		for _, id in ipairs(self.providerOrder) do
			local q = self.providers[id]
			if not q.noKind then
				for _, a in ipairs(q.aliases or {}) do
					a = ns.Lower(a)
					if a:sub(1, #token) == token and (not word or (#a < #word and word:sub(1, #a) == a)) then word, best = a, id end
				end
			end
		end
	end
	p = best and self.providers[best] or nil
	memo[token] = p or false
	return p
end

function ns:MarkAllDirty()
	for _, p in pairs(self.providers) do p._dirty = true end
end

ns.entriesGen = 0 -- bumped whenever any provider's entries are rebuilt

--- A list's name in its colour, as a row's kind column says it (`label`: another word in its place). One copy: five
--- places wrote it out.
function ns:KindLabel(p, label)
	return "|c" .. (p.color or "ff7fb2ff") .. tostring(label and ns.TitleCase(label) or p.label or p.id) .. "|r"
end
--- The key a row is counted under when picked ("<kind>:<key>"): Frequent's, the history's.
function ns:FreqKey(kind, key) return kind .. ":" .. tostring(key) end

--- Shared fields for compact entries (big lists): an entry holds only what differs (name,
--- id...), and kind, label, freqKey and anything in `proto` come from its metatable.
--- `lazy` fields are computed on first read (detail strings and the like).
function ns:CompactMeta(p, proto, lazy)
	local label
	return { __index = function(t, k)
		if k == "kind" then return p.id end
		if k == "kindLabel" then
			label = label or ns:KindLabel(p)
			return label
		end
		if k == "noCombat" then return p.noCombat end
		if k == "freqKey" then return ns:FreqKey(p.id, rawget(t, "key") or t.name) end
		local f = lazy and lazy[k]
		if f then return f(t) end
		return proto and proto[k]
	end }
end

--- A list's rows as the search reads them: those with a name, each with its kind, label and lowercase text.
local function Stamped(p, res, clean)
	local label = ns:KindLabel(p)
	for _, e in ipairs(res) do
		if type(e.name) == "string" and e.name ~= "" then
			if not rawget(e, "_compact") then
				e.kind = p.id
				if e.noCombat == nil then e.noCombat = p.noCombat end
				e.kindLabel = label
				e.freqKey = ns:FreqKey(p.id, e.key or e.name)
			end
			if not rawget(e, "_lname") then e._lname = ns.Lower(e.name) end
			-- searchable text is only ever matched in lowercase: keep just that copy
			local text = rawget(e, "text") -- (compact rows have none: no __index call)
			if text then
				e._ltext = ns.Lower(text)
				e.text = nil
			end
			clean[#clean + 1] = e
		end
	end
	return clean
end

--- A list's rows with those it only makes when it's named (`more`), put after them: made once per list.
local function WithMore(p)
	local list = p._entries
	if p._wholeOf ~= list then
		local whole = {}
		for i = 1, #list do whole[i] = list[i] end
		local ok, rows = pcall(p.more, p)
		if not ok then ns:Trace(p.id .. ": its further rows failed: " .. tostring(rows)) end
		p._whole, p._wholeOf = Stamped(p, ok and type(rows) == "table" and rows or {}, whole), list
	end
	return p._whole
end

--- A list's rows, made again when it changed. `basic`: without those it only makes when named (`more`).
function ns:GetEntries(p, basic)
	p._usedAt = GetTime()
	-- a list made from another one (@gear, @consumable, @mats from your items) is made again whenever
	-- that one was: its own events alone left it stale (gear in your bags missing, built before they loaded)
	if p.follows then
		local src = self.providers[p.follows]
		local list = src and self:GetEntries(src)
		if list ~= p._followed then p._dirty, p._followed = true, list end
	end
	if p._dirty or not p._entries then
		-- (a list built inside another's collect gives the outer one's flag back: review, 1.0.34, @loot built inside
		-- @reputation's lost its "my own header read fired UPDATE_FACTION", and it was made again 2 s later)
		local outer, depth = ns.firedOwn, ns.collecting or 0
		ns.firedOwn = false -- (set by a read that opens folded headers or journal filters: ns.ReadExpanded, Widened)
		ns.collecting = depth + 1
		local ok, res = pcall(p.collect, p)
		ns.collecting = depth
		p._firedOwn, ns.firedOwn = ns.firedOwn, depth > 0 and outer or false
		p._collectedAt = GetTime()
		p._dirty = false
		ns.entriesGen = ns.entriesGen + 1
		if ok and type(res) == "table" then
			p._entries = Stamped(p, res, {})
		else
			p._entries = p._entries or {}
			if not p._warned then
				p._warned = true
				p._error = tostring(res) -- (.selftest says it)
				self:Print(ns.L["%s: couldn't read the list: %s"]:format(p.label, tostring(res)))
			end
		end
	end
	if p.more and not basic then return WithMore(p) end
	return p._entries
end

----------------------------------------------------------------------
-- Terminal commands (the "." mode)
--
-- ns:RegisterCommand("name", {
--     desc = "what it does", aliases = { "n" },
--     run  = function(args, ns) return { "output line", ... } end, -- return lines to
-- })                                                                -- keep the terminal open
----------------------------------------------------------------------

-- (names folded as FindCommand folds them, ns.Lower: :lower() is ASCII only, and a name with an accented capital was
-- never found; Locale.lua loads after this file, so ASCII until it has)
local function CommandKey(name) return ns.Lower and ns.Lower(name) or name:lower() end

function ns:RegisterCommand(name, def)
	name = CommandKey(name)
	def.name = name
	def.aliases = def.aliases or {}
	if not self.commands[name] then
		table.insert(self.commandOrder, name)
	end
	self.commands[name] = def
	-- (the command rows are made again: a name registered over another, Terminal Extras' real commands over their
	-- stand-ins, kept running the old one)
	self.commandsGen = (self.commandsGen or 0) + 1
end

--- A command gone (the player's own aliases, Aliases.lua): its rows made again.
function ns:UnregisterCommand(name)
	name = CommandKey(name)
	if not self.commands[name] then return end
	self.commands[name] = nil
	for i = #self.commandOrder, 1, -1 do
		if self.commandOrder[i] == name then table.remove(self.commandOrder, i) end
	end
	self.commandsGen = (self.commandsGen or 0) + 1
end

--- The command a name or alias calls (any case), or nil. Next to the registry (it was History.lua's), aliases looked up
--- in a map made again only when a command is registered or dropped.
local cmdAliases, cmdAliasesGen
function ns:FindCommand(name)
	name = ns.Lower(name)
	local c = self.commands[name]
	if c then return c end
	if not cmdAliases or cmdAliasesGen ~= self.commandsGen then
		cmdAliases, cmdAliasesGen = {}, self.commandsGen
		for _, n in ipairs(self.commandOrder) do
			for _, a in ipairs(self.commands[n].aliases or {}) do
				local la = ns.Lower(a)
				if cmdAliases[la] == nil then cmdAliases[la] = self.commands[n] end -- (the first command saying it, as before)
			end
		end
	end
	return cmdAliases[name]
end

----------------------------------------------------------------------
-- Events / saved variables
----------------------------------------------------------------------

--- The first run's keys: ` (or CTRL-` if ` is taken) for the terminal, Alt+` for Advanced, each only on a free key. Not
--- in combat (SetBinding is blocked then): at the fight's end. Once for the account's key bindings, and once for each
--- character with its own ("Character Specific Key Bindings": the first character's keys aren't there).
function ns.FirstBindings()
	local guid = ns.PlayerGUID()
	local chars = guid and ns.DbTable("bindingChars")
	local mine = chars and chars[guid]
	if type(mine) ~= "table" then mine = {} end
	local done = (guid and GetCurrentBindingSet() == 2) and mine or ns.db
	local function Keep() if chars and next(mine) then chars[guid] = mine end end
	-- First run: bind ` (tilde key) to toggle the terminal, or CTRL-` if ` is taken.
	-- Change it any time with:  /term .bind <KEY>
	if not done.bindingTerminal then
		done.bindingTerminal = true
		if not GetBindingKey("TERMINAL_TOGGLE") then
			local chosen
			for _, key in ipairs({ "`", "CTRL-`" }) do
				local action = GetBindingAction(key)
				if (not action or action == "") and SetBinding(key, "TERMINAL_TOGGLE") then
					chosen = key
					break
				end
			end
			if chosen then
				SaveBindings(GetCurrentBindingSet())
				ns:Print(ns.L["Loaded. Press %s (or type /term) to open. Rebind with: /term .bind <KEY>"]:format(chosen))
			else
				ns:Print(ns.L["Loaded. Type /term to open. Both ` and CTRL-` are in use; bind a key with: /term .bind CTRL-SPACE"])
			end
			mine.told = true
		end
	-- (no key left, or none ever made it here: said once a character, nothing bound over what you chose)
	elseif chars and not mine.told and not GetBindingKey("TERMINAL_TOGGLE") then
		mine.told = true
		ns:Print(ns.L["No key opens Terminal on this character. Type /term to open it, or bind one: /term .bind CTRL-SPACE"])
	end
	-- Alt+`: open, it writes the search in Advanced syntax (the terminal reads that key itself); closed, nothing (it
	-- opened as ` did from 0.54.3). Only on a free key, never taking another action's.
	if not done.bindingAdvancedOnce then
		done.bindingAdvancedOnce = true
		local action = GetBindingAction("ALT-`")
		if not GetBindingKey("TERMINAL_ADVANCED_ONCE") and (not action or action == "")
			and SetBinding("ALT-`", "TERMINAL_ADVANCED_ONCE") then
			SaveBindings(GetCurrentBindingSet())
		end
	end
	Keep()
end

eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")

--- A list that costs a lot to read again (warmDirty = seconds: @stored, one item info per recorded item) and is in use
--- (built, not freed) is read again that long after it changed, out of combat with the terminal closed, not inside the
--- next keystroke's frame. Its last-used time stays as it was: an unused list is still freed. That long after the LAST
--- change, not the first: a stream of them (selling greys, emptying a mailbox, looting a run of mobs) is read once it's
--- over.
local Warm
local function WarmLater(p)
	if ns.OnDirty then ns.OnDirty(p) end -- (the terminal open on its rows: searched again in the background, UI.lua)
	Warm(p)
end
-- (the reading put off: not another change, so not searched again for it)
Warm = function(p)
	if not p.warmDirty or not p._entries then return end
	p._warmAsked = GetTime()
	if p._warmTimer then return end
	p._warmTimer = true
	local function Fire()
		local quiet = p.warmDirty - (GetTime() - (p._warmAsked or 0))
		if quiet > 0.05 then C_Timer.After(quiet, Fire) return end -- (changed again meanwhile: wait for it to settle)
		p._warmTimer = nil
		if not (p._dirty and p._entries) then return end
		if InCombatLockdown() or (ns.background or 0) > 0 then return Warm(p) end -- (later)
		if ns.UI and ns.UI.IsShown and ns.UI:IsShown() then return end -- (the search reads it anyway)
		local used = p._usedAt
		ns:GetEntries(p, true)
		p._usedAt = used
	end
	C_Timer.After(p.warmDirty, Fire)
end
ns.WarmLater = WarmLater -- (lists told of a change some other way than an event: Stored's Syndicator callbacks)

--- A list's own events: changed now, or once the guard after its last read is over (selfEvents: dropped when that read
--- fired them itself).
local function Watched(event)
	local list = watchers[event]
	if not list then return end
	local now = GetTime()
	for _, p in ipairs(list) do
		local wait = p.guard and p._collectedAt and (p.guard - (now - p._collectedAt)) or 0
		if p.onEvent then p.onEvent(event) end -- (what a list keeps beside its rows, forgotten: the talents' points)
		if p.ignoreEvent and p.ignoreEvent(event) then
			-- (a change that isn't one for this list: Keybinds' UPDATE_BINDINGS from Terminal's own Enter)
		elseif wait <= 0 then
			p._dirty = true
			WarmLater(p)
		elseif not (p.selfEvents and p._firedOwn) then -- (selfEvents: dropped only when the read did fire them)
			-- just after a collect: the change still counts, a moment later (a bag update
			-- right after a search used to be dropped, leaving stale counts)
			-- one timer per provider, however many events come in meanwhile
			p._pendingAt = now
			if not p._pendingTimer then
				p._pendingTimer = true
				C_Timer.After(wait, function()
					p._pendingTimer = nil
					if not p._collectedAt or p._collectedAt <= p._pendingAt then p._dirty = true; WarmLater(p) end
				end)
			end
		end
	end
end

eventFrame:SetScript("OnEvent", function(_, event, arg1)
	-- (a list watching ADDON_LOADED or PLAYER_LOGIN is told too: those two returned before the watchers)
	if event == "ADDON_LOADED" or event == "PLAYER_LOGIN" then Watched(event) end
	if event == "ADDON_LOADED" then
		if arg1 ~= ADDON then return end
		-- (the settings in TerminalDB, what's recorded in TerminalCacheDB, an old single-file save moved over: Saved.lua)
		TerminalDB = ns.Saved.Load()
		for k, v in pairs(DEFAULTS) do
			if TerminalDB[k] == nil then
				TerminalDB[k] = type(v) == "table" and CopyTable(v) or v
			end
		end
		ns.db = TerminalDB
		TerminalDB.easyMode, TerminalDB.advancedAsked, TerminalDB.historyAdv = nil, nil, nil
		return
	elseif event == "PLAYER_LOGIN" then
		ns:StartPrewarm(10) -- the lists, built ahead of their first search (see Prewarming)
		if InCombatLockdown and InCombatLockdown() then
			local wait = CreateFrame("Frame")
			wait:RegisterEvent("PLAYER_REGEN_ENABLED")
			wait:SetScript("OnEvent", function(self) self:UnregisterAllEvents(); ns.FirstBindings() end)
		else
			ns.FirstBindings()
		end
		return
	end

	Watched(event)
end)

-- Prewarming: after login, every list is built ahead of its first search, one per second while
-- nothing else is going on (out of combat, the terminal closed). A list still loading (Questie's
-- NPCs, AtlasLoot) waits its turn and is built once it's in. Lists freed when unused (idleDrop)
-- are built again only when next wanted.
local warm = {}
ns.warm = warm

--- fn(list) runs once the idle warm-up has built that list: for what a first question about it would otherwise read
--- in one go (the tokens among the loot, a hunter's pet foods), read ahead a slice at a time instead.
ns.afterWarm, warm.hooked = {}, {}
-- what waits on a list, run once it's built: by the warm-up, or (1.4.17, the release review) when the warm-up finds it
-- built already by a search, which skipped them before
-- (one a step, PrewarmStep, each once the last one's slices are done: started together, each took its milliseconds of
-- the same frames; 1.14.11)
warm.after = {}
local function RunAfterWarm(self, id)
	warm.hooked[id] = true
	for _, fn in ipairs(self.afterWarm[id] or {}) do warm.after[#warm.after + 1] = { id = id, fn = fn } end
end
function ns:AfterWarm(id, fn)
	local t = self.afterWarm[id] or {}
	self.afterWarm[id] = t
	t[#t + 1] = fn
end

local function Busy(p)
	if not p.busy then return nil end
	local ok, msg = pcall(p.busy, p)
	return ok and type(msg) == "string" and msg ~= "" and msg or nil
end

--- Builds the next list. True while there's more to do.
function ns:PrewarmStep()
	if not self.db then return true end
	if InCombatLockdown() or (self.UI and self.UI.IsShown and self.UI:IsShown()) then return true end -- later
	if (self.background or 0) > 0 then return true end -- (Questie's lists still indexing: not on top of that)
	local a = table.remove(warm.after, 1)
	if a then
		local p = self.providers[a.id]
		if p and p._entries then
			local ok, err = pcall(a.fn, p._entries)
			if not ok and self.Trace then self:Trace("prewarm: after " .. a.id .. ": " .. tostring(err)) end
		end
		return true
	end
	local q = warm.queue
	if not q then
		q, warm.tries, warm.seen = {}, {}, 0
		warm.queue = q
	end
	-- providers registered since the queue was made (AtlasLoot's, late) are queued too. Left out:
	-- lists that rebuild on every open anyway, and the huge ones freed when unused (Questie, NPCs,
	-- maps...: built at every login and thrown away 10 minutes later otherwise)
	local order = self.providerOrder
	for i = warm.seen + 1, #order do
		local p = self.providers[order[i]]
		if not p.refreshOnOpen and not p.idleDrop then q[#q + 1] = order[i] end
	end
	warm.seen = #order
	while #q > 0 do
		local id = table.remove(q, 1)
		local p = self.providers[id]
		if p and (p._dirty or not p._entries) then
			if Busy(p) then
				-- still loading: back of the queue (for a few minutes at most)
				warm.tries[id] = (warm.tries[id] or 0) + 1
				if warm.tries[id] < 300 then q[#q + 1] = id end
				return true
			end
			-- (a list that reads ahead of its build, a few milliseconds a frame: its `prewarm` starts that and says true;
			-- the warm-up waits for it (ns.background, above) and builds the list after, quickly. 1.5.5: the recipes to
			-- learn took 200 ms in one frame)
			if p.prewarm then
				warm.prepared = warm.prepared or {}
				if not warm.prepared[id] then
					warm.prepared[id] = true
					local ok, started = pcall(p.prewarm, p)
					-- (next in line, not last: a list made from it built both in its own frame; 1.14.13)
					if ok and started then table.insert(q, 1, id) return true end
				end
			end
			local t0 = debugprofilestop and debugprofilestop()
			self:GetEntries(p, true)
			-- your bags' consumables: their effect text asked for now, so "stamina food" has it at the first search
			if id == "items" and self.Filters and self.Filters.WarmEffects then pcall(self.Filters.WarmEffects, p._entries) end
			RunAfterWarm(self, id)
			if Busy(p) then q[#q + 1] = id end -- reading it started its loading (Questie's index): again once in
			if self.Trace then
				self:Trace(("prewarm: %s ready, %d entries%s"):format(self:KindName(p) or id, p._entries and #p._entries or 0,
					t0 and (", %.1f ms"):format(debugprofilestop() - t0) or ""))
			end
			local more = #q > 0 or #warm.after > 0
			if not more then warm.done = true end
			return more
		elseif p and p._entries and self.afterWarm[id] and not warm.hooked[id] then
			RunAfterWarm(self, id) -- (built by a search before the warm-up came to it)
		end
	end
	if #warm.after > 0 then return true end
	warm.done = true
	return false
end

function ns:StartPrewarm(delay)
	if warm.started then return end
	warm.started = true
	local function tick()
		if ns:PrewarmStep() then C_Timer.After(1, tick) end
	end
	C_Timer.After(delay or 10, tick)
end

-- Big lists nobody searched for a while are freed, and rebuilt when next wanted. (and data some part keeps of its own,
-- let go after a while unused: `ns.idleHolds`, functions(now) that do it; Questie's what-NPCs-sell index)
ns.idleHolds = ns.idleHolds or {}
function ns:DropIdle(now)
	now = now or GetTime()
	for _, f in ipairs(ns.idleHolds) do pcall(f, now) end
	for _, p in pairs(self.providers) do
		-- (held: a list a provider keeps itself, built in the background without a search: Questie's NPCs)
		local held = p._entries or (p.held and p.held(p))
		if p.idleDrop and held and p._usedAt and now - p._usedAt > p.idleDrop then
			p._entries, p._dirty = nil, true
			if p.onDrop then pcall(p.onDrop) end
			ns.entriesGen = ns.entriesGen + 1
			-- (a list made from this one keeps no hold on its rows: @bank's on @stored's)
			for _, f in pairs(self.providers) do if f.follows == p.id then f._followed = nil end end
		end
	end
end
if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(60, function() ns:DropIdle() end) end

----------------------------------------------------------------------
-- Slash commands
----------------------------------------------------------------------

SLASH_TERMINAL1 = "/term"
SlashCmdList.TERMINAL = function(msg)
	msg = strtrim(msg or "")
	if msg == "" then
		ns.UI:Toggle(true) -- (typed: opens in combat at once, no second press)
	else
		ns.UI:Open(msg)
	end
end
