local ns = select(2, ...)
local L = ns.L

-- Small helpers every provider needs: guarded calls, values that may be "secret" on this
-- client, and the two routines the character window's lists share (reading a list with its
-- collapsed headers opened, pointing at a row in a scrolling list).

--- fn(...) in a pcall: all its results, or nothing when it isn't a function or errors.
local function Results(ok, ...)
	if ok then return ... end
end
function ns.Safe(fn, ...)
	if type(fn) ~= "function" then return nil end
	return Results(pcall(fn, ...))
end

--- Whether the value is one of this client's secret values (quest text, health...): never compared.
function ns.Secret(v)
	return issecretvalue and issecretvalue(v) or false
end

--- A yes/no the game said, as true or false: a secret one is false (testing a secret value is an error on this client).
function ns.Bool(v)
	if issecretvalue and issecretvalue(v) then return false end
	return v and true or false
end

--- A table the game handed back that can be read: not secret, not one this client keeps from addons (1.12.5: the
--- guild's member list came back secret, and walking it was an error); else nil.
function ns.Readable(t)
	if type(t) ~= "table" then return nil end
	if issecretvalue and issecretvalue(t) then return nil end
	if issecrettable and issecrettable(t) then return nil end
	if canaccesstable and not canaccesstable(t) then return nil end
	return t
end

--- A usable string: not empty, not secret; else nil. (Secret first: comparing a secret value, even with "", is an
--- error on this client.)
function ns.Str(v)
	if type(v) ~= "string" then return nil end
	if issecretvalue and issecretvalue(v) then return nil end
	if v == "" then return nil end
	return v
end

--- The given strings that are there (nil and "" left out), joined with `sep`: built by count, as a table with nils in
--- it would stop table.concat (or make it error) at the first hole.
function ns.Join(sep, ...)
	local out = {}
	for i = 1, select("#", ...) do
		local v = select(i, ...)
		if type(v) == "string" and v ~= "" then out[#out + 1] = v end
	end
	return table.concat(out, sep)
end

--- A row's detail from its parts (nil and "" left out), joined as every list's are: "Lv 20  ·  Elwynn Forest  ·  grey".
--- Not the distance in front ("80 yd  ..."), which the list reads, nor Items' "x5  Backpack".
ns.DETAIL_SEP = "  ·  "
function ns.Detail(...) return ns.Join(ns.DETAIL_SEP, ...) end

--- A tooltip's key hints, each on a line of its own: "Enter: show on map    Shift+Enter: set waypoint" (the four spaces
--- every language's text keeps between them) is two lines.
function ns.KeyHints(t, text, r, g, b)
	if type(text) ~= "string" then return end
	for part in (text:gsub("%s%s%s%s+", "\n") .. "\n"):gmatch("([^\n]*)\n") do
		if part:find("%S") then t:AddLine(part, r, g, b, true) end
	end
end

--- A row's detail with how far it is said first: "80 yd  Sells it". Always the English "N yd": the list reads it back
--- into its distance column (List.lua FillRow, translated there) and keeps it up to date as you walk; the rest is
--- `nearRest`.
function ns.NearDetail(d, rest)
	return ("%.0f yd"):format(d) .. ((rest and rest ~= "") and ("  " .. rest) or "")
end

--- An answer's rows scored in the order given (the first on top): no search scored them. Returns them.
function ns.ScoreInOrder(rows)
	for i, e in ipairs(rows) do e._score = 1e6 - i end
	return rows
end

--- A list's rows ranked by their own order, kept among equally good matches (the rank is under 1, a score's tie-break):
--- `scale` (0.5 by default) how much it may count. Returns them.
function ns.RankInOrder(rows, scale)
	local n, k = #rows, scale or 0.5
	for i, e in ipairs(rows) do e._rank = (n - i + 1) / (n + 1) * k end
	return rows
end

--- A line in a list saying why it lists nothing ("No mail kept yet: ..."): not a result, nothing to run or send.
function ns.NoteRow(text, detail)
	return { name = text, raw = true, icon = false, noActivate = true, kindLabel = "", detail = detail or "",
		_pos = ns.UI and ns.UI.NO_POS or nil }
end

--- A list's leadRow saying `text` when the list has nothing at all (asked for by name: @mail, its Simple category);
--- `empty(p)` tells, after the list is made.
function ns.EmptyLead(text, empty)
	return function(p, _, res)
		if res and #res > 0 then return nil end
		ns:GetEntries(p)
		if not empty(p) then return nil end
		if type(text) == "function" then return ns.NoteRow(text()) end -- (a function: the text and its detail)
		return ns.NoteRow(text)
	end
end

--- A usable number: not secret; else nil.
function ns.Num(v)
	if type(v) ~= "number" then return nil end
	if issecretvalue and issecretvalue(v) then return nil end
	return v
end

--- A frame's (or any object's) name when it has a string one; else nil. Never errors.
local function NameOf(f) return f:GetName() end -- (one function for every call: walks over UIParent's children made a closure per frame)
function ns.FrameName(f)
	local ok, n = pcall(NameOf, f)
	return ok and type(n) == "string" and n or nil
end

--- The texts a row shows: its own GetText (when it has one and it's a string), then every FontString region's text, in
--- that order. Each caller compares them in its own way. A secret text is left out (comparing it errors: the row
--- counted as no match whatever its other texts said), as is an empty one.
function ns.FrameTexts(f)
	local texts = {}
	if f.GetText then
		local ok, t = pcall(f.GetText, f)
		if ok and ns.Str(t) then texts[#texts + 1] = t end
	end
	for _, r in ipairs({ f:GetRegions() }) do
		if r.GetObjectType and r:GetObjectType() == "FontString" then
			local t = ns.Str(r:GetText())
			if t then texts[#texts + 1] = t end
		end
	end
	return texts
end

--- Does a row show exactly `name` (its own text or one of its FontStrings; `prefix`: or a text starting with it,
--- "Swords 150/300")? Secret texts never compared (FrameTexts). One test for the lists that point at their row in a
--- game window.
function ns.HasText(f, name, prefix)
	if type(name) ~= "string" or name == "" then return false end
	for _, t in ipairs(ns.FrameTexts(f)) do
		if t == name or (prefix and t:sub(1, #name) == name) then return true end
	end
	return false
end

-- An item's quality, kept once the game has said it: the game lets go of items it loaded a while ago, and asked again
-- for one it no longer has it says nothing. Kept between sessions too (ItemStore.lua): after a /reload the loot list
-- has its colours from the first search.
local qualityOf = {}
local function Keep(id, q)
	if qualityOf[id] == q then return end
	qualityOf[id] = q
	if ns.ItemStore then ns.ItemStore.Put("quality", id, q) end
end
--- An item's type and subtype as the game names them, lowercase ("recipe tailoring", "armor cloth"), for a row's
--- searchable text, as @item's rows have them: GetItemInfoInstant, the client's own data (no server ask, cheap).
--- "" when the client doesn't know the item. (1.7.10: "@faction cenarion tailoring")
function ns.ItemTypeText(id)
	if type(id) ~= "number" then return "" end
	local get = C_Item and C_Item.GetItemInfoInstant
	local iid, itemType, subType = ns.Safe(get, id)
	if iid ~= id then return "" end
	itemType, subType = ns.Str(itemType), ns.Str(subType)
	return ns.Lower(((itemType or "") .. " " .. (subType or "")):gsub("^%s+", ""):gsub("%s+$", ""))
end

function ns.ItemQuality(id)
	if type(id) ~= "number" then return nil end
	local get = C_Item and C_Item.GetItemQualityByID
	local q = get and ns.Safe(get, id)
	if type(q) == "number" and not ns.Secret(q) then Keep(id, q) return q end
	q = qualityOf[id]
	if q == nil then -- (looked up once a session; false: none kept)
		q = ns.ItemStore and ns.ItemStore.Get("quality", id)
		q = type(q) == "number" and q or false
		qualityOf[id] = q
	end
	return q or nil
end
--- What the game said of an item's quality elsewhere (GetItemInfo), kept as ns.ItemQuality keeps it.
function ns.NoteQuality(id, q)
	if type(id) == "number" and type(q) == "number" and not ns.Secret(q) then Keep(id, q) end
end
--- (tests: a new session, what was kept between sessions still there)
function ns.ForgetSessionQualities() qualityOf = {} end

--- The colour code of an item quality ("|cffa335ee"), or nil.
function ns.QualityHex(q)
	local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
	return c and c.hex
end

--- The colour code of a class ("|cffc79c6e" for "WARRIOR"), or nil. Takes the class file name.
function ns.ClassHex(class)
	local c = type(class) == "string" and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
	if not c then return nil end
	if c.colorStr then return "|c" .. c.colorStr end
	return ("|cff%02x%02x%02x"):format(math.floor((c.r or 1) * 255), math.floor((c.g or 1) * 255), math.floor((c.b or 1) * 255))
end

--- Every row of a list whose headers can be collapsed (reputations, skills): collapsed headers are expanded for the
--- read and collapsed again afterwards, last first (indexes shift as headers close). Game state only; no window is
--- touched. api: count, row(i) -> { name, header, ... } or nil, collapsed(row), expand(i), collapse(i); guard: at most
--- this many rows looked at while expanding.
function ns.ReadExpanded(api, guard)
	local opened = {}
	local i, n = 1, 0
	while i <= api.count() and n < guard do
		local r = api.row(i)
		if r and r.header and r.name and api.collapsed(r) then
			api.expand(i)
			opened[#opened + 1] = r.name
			ns.firedOwn = true -- (the list's own events come from this: Core drops them, and only then)
		end
		i, n = i + 1, n + 1
	end
	local rows = {}
	for j = 1, api.count() do
		local r = api.row(j)
		if r and r.name then rows[#rows + 1] = r end
	end
	for k = #opened, 1, -1 do
		for j = api.count(), 1, -1 do
			local r = api.row(j)
			if r and r.header and r.name == opened[k] and not api.collapsed(r) then
				api.collapse(j)
				break
			end
		end
	end
	return rows
end

--- Scrolls a ScrollBox to the element whose data `pred` accepts (a row not scrolled into view
--- doesn't exist yet). True when the box could be asked.
function ns.ScrollBoxTo(box, pred)
	if not (box and box.ScrollToElementDataByPredicate) then return false end
	return (pcall(box.ScrollToElementDataByPredicate, box, function(node)
		local d = type(node) == "table" and (node.GetData and node:GetData() or node)
		return type(d) == "table" and pred(d) or false
	end))
end

--- Once `o.frame` gives a showing frame: `o.find(frame)` its row; not there, `o.scroll(frame)` once (the row may be
--- further down the list) and look again; then `o.show(row)` (default: the highlight). o.tries looks a tenth of a
--- second apart; o.fail when none found.
function ns.PointAtRow(o)
	local H = ns.Highlight
	local scrolled = false
	H:When(function()
		local f = o.frame()
		if not f then return nil end
		local row = o.find(f)
		if not row and not scrolled and o.scroll then
			scrolled = true
			o.scroll(f)
			row = o.find(f)
		end
		return row
	end, o.show or function(row) H:Show(row) end, o.tries or 20, o.fail)
end

-- the game's own words for each equipment slot (INVTYPE_x: "Main Hand", "Finger"...; English when the client lacks one)
local SLOT_INVTYPE = { "INVTYPE_HEAD", "INVTYPE_NECK", "INVTYPE_SHOULDER", "INVTYPE_BODY", "INVTYPE_CHEST", "INVTYPE_WAIST",
	"INVTYPE_LEGS", "INVTYPE_FEET", "INVTYPE_WRIST", "INVTYPE_HAND", "INVTYPE_FINGER", "INVTYPE_FINGER", "INVTYPE_TRINKET",
	"INVTYPE_TRINKET", "INVTYPE_CLOAK", "INVTYPE_WEAPONMAINHAND", "INVTYPE_WEAPONOFFHAND", "INVTYPE_RANGED", "INVTYPE_TABARD" }
local SLOT_ENGLISH = { L["Head"], L["Neck"], L["Shoulder"], L["Shirt"], L["Chest"], L["Waist"], L["Legs"], L["Feet"], L["Wrist"],
	L["Hands"], L["Finger"], L["Finger"], L["Trinket"], L["Trinket"], L["Back"], L["Main Hand"], L["Off Hand"], L["Ranged"], L["Tabard"] }
--- An equipment slot's name (1-19), as the game says it.
function ns.SlotText(slot)
	local g = SLOT_INVTYPE[slot] and _G[SLOT_INVTYPE[slot]]
	return (type(g) == "string" and g ~= "") and g or SLOT_ENGLISH[slot]
end

--- What you wear, slot by slot over `names` (the game's slot names, "HeadSlot"...): for each slot with an item,
--- slotName, slotId, link, slotText (where it's worn as the game says it: "Finger", "Off Hand"), itemID. A slot name
--- this client doesn't know is left out. (One walk: @items' and @durability's each had one.)
function ns.WornSlots(names)
	local i = 0
	return function()
		while true do
			i = i + 1
			local slotName = names[i]
			if not slotName then return nil end
			local ok, slotId = pcall(GetInventorySlotInfo, slotName)
			if ok and type(slotId) == "number" then
				local link = ns.Str(ns.Safe(GetInventoryItemLink, "player", slotId))
				if link then
					local itemID, _, _, equipLoc
					if C_Item and C_Item.GetItemInfoInstant then itemID, _, _, equipLoc = ns.Safe(C_Item.GetItemInfoInstant, link) end
					local slotText = (ns.Str(equipLoc) and ns.Str(_G[equipLoc])) or ns.SlotText(slotId) or (slotName:gsub("Slot", ""))
					return slotName, slotId, link, slotText, tonumber(link:match("item:(%d+)")) or ns.Num(itemID)
				end
			end
		end
	end
end

--- How long is left, said one way everywhere (the mail's days, a cooldown's seconds): "3 days", "1 day", "5 h", "20
--- min", "35 s". (The collections' cooldowns said "4m", the mail "20 min": review.)
function ns.Left(seconds)
	local s = math.max(0, tonumber(seconds) or 0)
	if s >= 2 * 86400 then return L["%d days"]:format(math.floor(s / 86400)) end
	if s >= 86400 then return L["1 day"] end
	if s >= 3600 then return L["%d h"]:format(math.floor(s / 3600)) end
	if s >= 60 then return L["%d min"]:format(math.floor(s / 60)) end
	return L["%d s"]:format(math.ceil(s))
end

--- How long ago, said one way everywhere: "just now" (under a minute), "12 min ago", "3 h ago", "2 d ago".
function ns.Ago(seconds)
	local d = math.max(0, tonumber(seconds) or 0)
	if d < 60 then return L["just now"] end
	if d < 3600 then return L["%d min ago"]:format(math.floor(d / 60)) end
	if d < 86400 then return L["%d h ago"]:format(math.floor(d / 3600)) end
	return L["%d d ago"]:format(math.floor(d / 86400))
end

--- The words for the mode the player is in: Simple mode's (no @kind, key:value or >>), else Advanced's.
function ns.Said(simple, advanced)
	if ns.Easy and ns.Easy.On and ns.Easy.On() then return simple end
	return advanced
end

--- This character's name as the game keys per-character settings (the AddOn list's on/off): on clients
--- where characters have a surname (RegionalUniqueNamesEnabled: "Plamen Warr"), UnitName gives the two
--- apart and only "Plamen" alone named another character (an old one called just Plamen), so the AddOn
--- list Terminal read and changed was that character's. Joined with the game's own separator, as Syndicator does.
function ns.CharacterName()
	local name, surname = UnitName("player")
	name, surname = ns.Str(name), ns.Str(surname)
	if not name then return nil end
	local sep = ns.SurnameSeparator()
	return (surname and sep) and (name .. sep .. surname) or name
end

--- What joins a name and its surname, where characters have one (RegionalUniqueNamesEnabled: the game's own
--- separator, " " when it doesn't say), else nil: UnitName's second answer is then the realm. (One copy: the AddOn
--- list's key, a group member's name and a whisper's target each had their own.)
function ns.SurnameSeparator()
	if not (_G.RegionalUniqueNamesEnabled and ns.Safe(_G.RegionalUniqueNamesEnabled)) then return nil end
	local C = _G.Constants and _G.Constants.CharacterNameSeparatorConsts
	return C and C.CHARACTERNAME_SURNAME_SEPARATOR or " "
end

--- The text cut to at most n bytes, never in the middle of a letter (UTF-8: a letter's bytes go whole or not at all).
function ns.Cut(s, n)
	s = tostring(s or "")
	if #s <= n then return s end
	local cut = s:sub(1, math.max(0, n))
	local lead = cut:match("()[\192-\255][\128-\191]*$")
	if lead then
		local b = cut:byte(lead)
		local need = (b >= 240 and 4) or (b >= 224 and 3) or 2
		if #cut - lead + 1 < need then cut = cut:sub(1, lead - 1) end
	end
	return cut
end

--- The game's way to send a chat line (C_ChatInfo's, else the old global), and whether chat is held back from addons
--- now (in combat in an instance). One copy: Share's lines and the games' scores to the guild had one each.
function ns.ChatSender() return (C_ChatInfo and C_ChatInfo.SendChatMessage) or _G.SendChatMessage end
--- A text as a Lua pattern that matches it as it is: its magic characters escaped. One copy.
function ns.EscapePattern(s) return (tostring(s or ""):gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")) end

--- A line that carries a secret (Terminal: Share's ".share join <group> <code>", and a password typed out of habit,
--- ".share password ...", as 0.69 and before took): never in the history, a tab, or anything saved. Here, not in
--- Terminal: Share, so the line stays out whether that addon is loaded or not.
function ns.SecretLine(text)
	if type(text) ~= "string" then return false end
	local l = ns.Lower(text)
	-- (a code anywhere in it, however the console runs it: "/bin/share join TS1-...", "true && share join ...", "echo
	-- TS1-... | xargs share join")
	if l:find("ts[1il]%-%w%w%w%w%w") then return true end
	-- (typed without its dashes, or with spaces: SSH.ReadCode reads "TS1ABCDE..." and "TS1 ABCDE ..." too; a word
	-- starting "ts1" followed by 20 letters or digits once spaces and dashes are squashed.)
	local at = 1
	while true do
		local s = l:find("ts[1il]", at)
		if not s then break end
		if s == 1 or not l:sub(s - 1, s - 1):find("%w") then
			local tail = l:sub(s + 3, s + 70):gsub("[%s%-_]", "")
			if tail:find("^" .. ("%w"):rep(20)) then return true end
		end
		at = s + 1
	end
	-- (any "." line: the command search finds .share by a shortened or misspelt name too, ".shar pw ...", ".hare pass
	-- ...", so a command line whose next word is a password word is one whatever its first.)
	local rest = l:match("^%s*%.%s*%S+%s+(.*)$") or l:match("^%s*share%s+(.*)$") or l:match("^%s*ssh%s+(.*)$")
	if not rest then return false end
	-- (".share join <group> <password>": a group's password) (any "join ...": a password typed without its group is
	-- still a password)
	return rest:find("^pass") ~= nil or rest:find("^pw%s") ~= nil or rest == "pw" or rest:find("^join%s+%S") ~= nil
end

--- The line as the prompt shows it: a secret line's code or password as *s, a * a byte (so every place in it is where
--- it was: the caret, a selection). Anything else as it is.
function ns.MaskSecret(text)
	if not ns.SecretLine(text) then return text end
	local head, rest
	-- (.share join <group> <code>: the group's name shown, its code not; .share join <code>, no group: all of it hidden)
	local l = ns.Lower(text)
	local third = l:match("^%s*%.?%s*%S+%s+join%s+(%S+)")
	if l:find("^%s*%.?%s*%S+%s+join%s") and not (third and #third > 8 and third:find("^ts[1il]")) then
		head, rest = text:match("^(%s*%.?%s*%S+%s+%S+%s+%S+%s?)(.*)$")
	end
	if not head then head, rest = text:match("^(%s*%.?%s*%S+%s+%S+%s?)(.*)$") end
	if not head then return text end
	return head .. (rest:gsub(".", "*"))
end

function ns.ChatLocked()
	local lock = C_ChatInfo and C_ChatInfo.InChatMessagingLockdown
	return lock ~= nil and ns.Safe(lock) == true
end

--- Reputation standings 1-8 (Hated .. Exalted) in English, and a standing's name: the game's (your character's gender's
--- form where it differs), else English; nil for none. (One copy since 1.0.44: Reputation.lua, Armory.lua, Aggregate.lua
--- and the standing: filter each had their own; the player's ask.)
ns.STANDING_ENGLISH = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }
function ns.StandingName(n)
	n = tonumber(n)
	if not n then return nil end
	local sex = _G.UnitSex and ns.Safe(_G.UnitSex, "player") or nil
	local label = _G.GetText and ns.Safe(_G.GetText, "FACTION_STANDING_LABEL" .. n, sex)
	label = ns.Str(label) or ns.Str(rawget(_G, "FACTION_STANDING_LABEL" .. n))
	return label or ns.STANDING_ENGLISH[n]
end

--- ns.db[name] as a table (made when it isn't one), or nil before the saved variables are there. (Mail's and
--- MissingRecipes' copies: review.)
function ns.DbTable(name)
	local db = ns.db
	if not db then return nil end
	if type(db[name]) ~= "table" then db[name] = {} end
	return db[name]
end

--- A frame that's there to use: shown, and not one the game forbids addons to touch.
function ns.Usable(f)
	return type(f) == "table" and not (f.IsForbidden and f:IsForbidden()) and f.IsVisible and f:IsVisible() or false
end

--- The windows on screen (UIParent's children) whose name holds `word` (plain), not Terminal's own and not one `skip`
--- says no to: { { frame, name } } in the game's order. (The quest log's and the talents' finders had one each:
--- review.)
function ns.VisibleWindows(word, skip)
	local out = {}
	for _, f in ipairs({ UIParent:GetChildren() }) do
		local name = ns.FrameName(f)
		if name and name:find(word, 1, true) and not name:find("^Terminal") and not (skip and skip(name)) and ns.Usable(f) then
			out[#out + 1] = { f, name }
		end
	end
	return out
end

--- The game's call `method` of the table `ctable` (C_Reputation...), else the old global one (`global`, or `method`),
--- guarded: its results, or nothing. Looked up at each call (the skills' and reputations' wrappers: review).
function ns.ApiCall(ctable, method, global, ...)
	local C = _G[ctable]
	local fn = type(C) == "table" and C[method] or nil
	return ns.Safe(fn or _G[global or method], ...)
end

-- Small helpers several lists had a copy of each

--- The clock's time in seconds (time), or 0.
function ns.Now() return (_G.time and _G.time()) or 0 end

--- This character's GUID: the key its saved records are kept under.
function ns.PlayerGUID() return ns.Str(ns.Safe(_G.UnitGUID, "player")) end

--- A spell's name by its id, or nil: the game's own (C_Spell.GetSpellName, else GetSpellInfo's first), never an error,
--- a secret or "". One place for it (1.4.1: six files each had their own).
function ns.SpellName(id)
	if type(id) ~= "number" or id == 0 then return nil end
	local C = rawget(_G, "C_Spell")
	return ns.Str(ns.Safe(C and C.GetSpellName, id)) or ns.Str((ns.Safe(rawget(_G, "GetSpellInfo"), id)))
end

--- An item's name by its id while the client has it, or nil. Nothing is asked of the server (a list that must wait for
--- names uses ns.NameWait).
function ns.ItemName(id)
	if type(id) ~= "number" or id == 0 then return nil end
	local C = rawget(_G, "C_Item")
	return ns.Str(ns.Safe(C and C.GetItemNameByID, id))
end

--- Your class's token ("WARRIOR": the same in every language), or nil.
function ns.ClassToken()
	return ns.Str((select(2, ns.Safe(rawget(_G, "UnitClass"), "player"))))
end

--- Runs of spaces made one, none at either end.
function ns.Squeeze(s) return (s:gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")) end

local COPPER_PER_GOLD, COPPER_PER_SILVER = 10000, 100
local MONEY_ICON = {
	gold = "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t",
	silver = "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t",
	copper = "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t",
}

--- 1234567 -> "1,234,567" (no %d: past 2^31 it overflows on this client).
function ns.Thousands(n)
	local s = ("%.0f"):format(math.floor(n))
	local sep = _G.LARGE_NUMBER_SEPERATOR
	if type(sep) ~= "string" or sep == "" then sep = "," end
	local out = s:reverse():gsub("(%d%d%d)", "%1" .. sep:reverse()):reverse()
	return (out:gsub("^%" .. sep, ""))
end

--- Copper as gold, silver and copper: with coin icons (`plain` false), or "1,234g 5s 6c" for chat (and copied).
function ns.Money(copper, plain)
	copper = math.max(0, math.floor(tonumber(copper) or 0))
	local g = math.floor(copper / COPPER_PER_GOLD)
	local s = math.floor((copper % COPPER_PER_GOLD) / COPPER_PER_SILVER)
	local c = copper % COPPER_PER_SILVER
	local parts = {}
	if g > 0 then parts[#parts + 1] = plain and L["%sg"]:format(ns.Thousands(g)) or (ns.Thousands(g) .. MONEY_ICON.gold) end
	if s > 0 or (g > 0 and c > 0) then parts[#parts + 1] = plain and L["%ss"]:format(s) or (s .. MONEY_ICON.silver) end
	if c > 0 or #parts == 0 then parts[#parts + 1] = plain and L["%sc"]:format(c) or (c .. MONEY_ICON.copper) end
	return table.concat(parts, " ")
end


--- An item's link as the game makes it ("|cff...|Hitem:..|h[Name]|h|r"), or nil while the client doesn't have it (and
--- for a secret one). One copy: the tooltip's and the chat lines'.
function ns.ItemLink(id)
	local get = C_Item and C_Item.GetItemInfo
	if not (get and id) then return nil end
	local ok, _, link = pcall(get, id)
	return ok and type(link) == "string" and not ns.Secret(link) and link:find("|H", 1, true) and link or nil
end

--- The enchant an item link (or item string, "item:1234:1897:...", BagBrother's "1234:1897:...") carries: its id, 0 for
--- none, or nil when there's no link to read.
function ns.LinkEnchant(link)
	if type(link) ~= "string" or ns.Secret(link) then return nil end
	local ench = link:match("item:%-?%d+:(%-?%d*)") or link:match("^%d+:(%-?%d*)")
	if ench == nil then return nil end
	return tonumber(ench) or 0
end

--- An item's name as its link says it ("|h[Linen Cloth]|h"), or nil (none, empty, secret).
function ns.LinkName(link)
	if not ns.Str(link) then return nil end
	return ns.Str(link:match("|h%[(.-)%]|h"))
end

-- Item names the game hasn't loaded yet (right after login an item's info can come without its name: a link reads
-- "[]"). One wait per list (ns.NameWait(id)): `w.Name(id, link, given)` gives the name now, or asks for it (twice at
-- most: some never come) and gives nil; once every name asked for is in, or after ns.NAME_GIVE_UP s, the list is marked
-- changed (ns:Changed). The game's events are listened to only while names are awaited.
ns.NAME_GIVE_UP = 10
local NAME_EVENTS = { "GET_ITEM_INFO_RECEIVED", "ITEM_DATA_LOAD_RESULT" }
function ns.NameWait(listId)
	-- (gen: which wait the give-up timer belongs to; lacks: those awaited that nothing else names, w.Known)
	local w = { ids = {}, count = 0, asked = {}, gen = 0, lacks = {} }
	local frame = CreateFrame("Frame")
	w.frame = frame
	local function Listen(on)
		for _, ev in ipairs(NAME_EVENTS) do
			if on then pcall(frame.RegisterEvent, frame, ev) else pcall(frame.UnregisterEvent, frame, ev) end
		end
	end
	local function Done()
		for k in pairs(w.ids) do w.ids[k] = nil end
		for k in pairs(w.lacks) do w.lacks[k] = nil end
		w.count = 0
		w.gen = w.gen + 1 -- (a wait that ended early and a new one begun: the old one's timer does nothing)
		Listen(false)
		ns:Changed(listId)
	end
	--- Ask for an item's name: the list is made again once it's in.
	function w.Ask(id)
		local C = _G.C_Item
		if not id or w.ids[id] or (w.asked[id] or 0) >= 2 or not (C and C.RequestLoadItemDataByID) then return end
		w.asked[id] = (w.asked[id] or 0) + 1
		if w.count == 0 then
			Listen(true)
			local gen = w.gen
			C_Timer.After(ns.NAME_GIVE_UP, function() if w.gen == gen and w.count > 0 then Done() end end)
		end
		w.ids[id] = true
		w.count = w.count + 1
		pcall(C.RequestLoadItemDataByID, id)
		ns:Trace(("%s: waiting for the name of item %s"):format(listId, tostring(id)))
	end
	--- The name: `given`, else the link's, else the game's by id; else nil, and it's asked for.
	function w.Name(id, link, given)
		local name = ns.Str(given) or ns.LinkName(link)
		if name then return name end
		local C = _G.C_Item
		name = id and C and C.GetItemNameByID and ns.Str(ns.Safe(C.GetItemNameByID, id))
		if name then return name end
		w.Ask(id)
		return nil
	end
	--- The name for a list of items you needn't have: the game's, else Questie's meanwhile (@writ and @lockbox were empty
	--- till the last name was in, ten seconds when one never came, and didn't say so: a player's self-test, 1.16.14).
	function w.Known(id)
		local name = w.Name(id)
		if name then w.lacks[id] = nil return name end
		local I = ns.Integrations
		name = I and I.ItemField and ns.Str(I.ItemField(id, "name"))
		if name then w.lacks[id] = nil return name end
		if w.ids[id] then w.lacks[id] = true end
		return nil
	end
	--- A provider's `busy`: rows are left out till their names are in.
	function w.Busy() return next(w.lacks) ~= nil and ns.L["Loading item names..."] or nil end
	frame:SetScript("OnEvent", function(_, _, id)
		if w.count == 0 then return end
		if id ~= nil then
			if not w.ids[id] then return end -- (someone else's item)
			w.ids[id] = nil
			w.count = w.count - 1
		else
			-- (a client that doesn't say which: whatever has a name now has arrived)
			local C = _G.C_Item
			for k in pairs(w.ids) do
				if C and C.GetItemNameByID and ns.Str(ns.Safe(C.GetItemNameByID, k)) then
					w.ids[k] = nil
					w.count = w.count - 1
				end
			end
		end
		if w.count <= 0 then Done() end
	end)
	return w
end

----------------------------------------------------------------------
-- The terminal's own key (0.65.1, a player on CurseForge: "how can I keybind the terminal when using the QWERTZ/German
-- layout?"). ` is the default, but some keyboards have no plain ` (on a German one it's a dead key on Shift+´), so a
-- player binds another: ^ (a German keyboard's key under Esc), ² (a French one's), Ctrl+Space. The key bound to the
-- terminal does in it what ` does (closes it; Alt+ and Tab+ with it too), and the hints say that key, not `.
----------------------------------------------------------------------

-- symbol keys that may stand alone as the terminal's key: the ones under Esc (^ German, ² French, § Nordic, º Spanish,
-- ½ Danish, ¬ British...) and others no search needs. Letters, digits and Space never (they type), nor a character of
-- Terminal's syntax (. @ - | : < > " ! & = and the like: a search needs them).
local SYMBOL_KEYS = { ["^"] = true, ["~"] = true, ["#"] = true, ["$"] = true, ["["] = true, ["]"] = true, ["{"] = true,
	["}"] = true, [";"] = true, ["\\"] = true, ["²"] = true, ["³"] = true, ["§"] = true, ["°"] = true, ["´"] = true,
	["¨"] = true, ["½"] = true, ["¬"] = true, ["º"] = true, ["ª"] = true, ["¦"] = true }
local MODIFIER = "^[ACMS]%a+%-" -- (ALT-, CTRL-, META-, SHIFT-: a key with a modifier, the game's way)

--- A key the game names in a binding that's a key alone, pressed without a modifier ("^", "²"), and that may close the
--- terminal from inside it: not a letter, digit or Space (they type), not Enter, Esc or Tab (the terminal's own).
local function PlainSymbol(k)
	if type(k) ~= "string" or k == "" or k:find(MODIFIER) then return false end
	return SYMBOL_KEYS[k] == true
end
ns.PlainSymbolKey = PlainSymbol

--- The keys bound to the terminal (TERMINAL_TOGGLE), as the game names them ("`", "CTRL-SPACE", "^"): none, one or two.
function ns.ToggleBindings()
	local f = _G.GetBindingKey
	if not f then return {} end
	local ok, a, b = pcall(f, "TERMINAL_TOGGLE")
	if not ok then return {} end
	local out = {}
	if type(a) == "string" and a ~= "" then out[#out + 1] = a end
	if type(b) == "string" and b ~= "" then out[#out + 1] = b end
	return out
end

-- the modifiers a binding names, in the game's order
local MODS = { ALT = "Alt", CTRL = "Ctrl", SHIFT = "Shift", META = "Cmd" }

--- A binding's key without its modifiers, and the modifiers' words: "CTRL-SPACE" -> "SPACE", { "Ctrl" }.
local function Base(binding)
	local words, rest = {}, binding
	while true do
		local mod, after = rest:match("^(%u+)%-(.+)$")
		if not (mod and MODS[mod]) then break end
		words[#words + 1] = MODS[mod]
		rest = after
	end
	return rest, words
end

--- The key with the modifiers held now, as the game names a binding ("CTRL-SPACE"), and whether Alt, Ctrl or Meta is.
local function ChordNow(key)
	local alt = IsAltKeyDown and IsAltKeyDown() or false
	local ctrl = IsControlKeyDown and IsControlKeyDown() or false
	local shift = IsShiftKeyDown and IsShiftKeyDown() or false
	local meta = IsMetaKeyDown and IsMetaKeyDown() or false
	-- (Shift too: Shift+Space bound was named in the hints and typed a space; 0.65.x review)
	return (alt and "ALT-" or "") .. (ctrl and "CTRL-" or "") .. (shift and "SHIFT-" or "") .. (meta and "META-" or "") .. key,
		alt or ctrl or shift or meta, alt
end

--- Is this key press (as the game names the key: "`", "^", "SPACE") the terminal's own: ` always; a symbol key bound to
--- the terminal by itself; or the chord held now when that's bound to it (Ctrl+Space, F9), so in an app (the changelog,
--- a game) it closes as ` does rather than reaching the game's binding.
function ns.IsTickKey(key)
	if key == "`" then return true end
	if type(key) ~= "string" or key == "" then return false end
	local binds = ns.ToggleBindings()
	if #binds == 0 then return false end
	if PlainSymbol(key) then
		for _, k in ipairs(binds) do if k == key then return true end end
	end
	local chord, modded = ChordNow(key)
	if not (modded or key:find("^F%d+$")) then return false end
	for _, k in ipairs(binds) do if k == chord then return true end end
	return false
end

--- Is this typed character the one the terminal's own key types as it opens (or closes) it: ` or a key bound to it
--- alone (IsTickKey), ~ (Shift+`), or, with a Shift chord on a symbol key bound to it and Shift still held, the symbol it
--- types (Shift+^ on a German keyboard: °). Only ever dropped just after the key was pressed (UI.swallowTick). (1.2.1, a
--- player on CurseForge: Shift+~ bound, Terminal opened on a kept search typed a ~ after it.)
function ns.IsToggleChar(ch)
	if ch == "~" or ns.IsTickKey(ch) then return true end
	if type(ch) ~= "string" or ch == "" or #ch > 2 then return false end
	-- a chord bound to it types its own key's character on some clients: Ctrl+Space a space, Shift+Q a Q (1.7.2, a
	-- player on CurseForge: "the space used to open the terminal shouldn't become part of the input"). Asked only of the
	-- first character after the key's press (OnChar's swallowTick), so a space typed after it is typed
	-- (its modifiers still held, the chord as it's bound: on a client that types nothing for Ctrl+Space, your own quick
	-- first space after opening was dropped; release review)
	for _, k in ipairs(ns.ToggleBindings()) do
		local base, mods = Base(k)
		if #mods > 0 and ((base == "SPACE" and ch == " ") or (#base == 1 and base:find("%w") and ns.Lower(ch) == ns.Lower(base)))
			and ChordNow(base) == k then
			return true
		end
	end
	if ch:find("[%w%s]") then return false end
	if not (IsShiftKeyDown and IsShiftKeyDown()) then return false end
	for _, k in ipairs(ns.ToggleBindings()) do
		local base, mods = Base(k)
		if #mods > 0 and k:find("SHIFT%-") and (base == "`" or PlainSymbol(base)) then return true end
	end
	return false
end

--- Is this key, with Alt held, the terminal's key itself (Alt+Q bound to it): it closes the terminal, not Alt+`'s
--- Advanced mode (0.65.x review: Alt+Q bound was named in the hints, and switched modes with a q typed).
function ns.IsAltBoundKey(key)
	if type(key) ~= "string" or key == "" then return false end
	local chord, _, alt = ChordNow(key)
	if not alt then return false end
	for _, k in ipairs(ns.ToggleBindings()) do if k == chord then return true end end
	return false
end
--- Is one of the terminal's keys an Alt chord (Alt+Q)? Then Alt held opens it (UI:Toggle).
function ns.AltBound()
	for _, k in ipairs(ns.ToggleBindings()) do if k:find("ALT%-") then return true end end
	return false
end

--- The key as a key table names it: "`" for the terminal's own key (whichever), else the key itself.
function ns.TickAs(key) return ns.IsTickKey(key) and "`" or key end

-- the game's key names, as a hint says them (English, as every key hint is: "Ctrl+Space", "F12")
local KEY_WORDS = { CTRL = "Ctrl", ALT = "Alt", SHIFT = "Shift", META = "Cmd", SPACE = "Space", BACKSPACE = "Backspace",
	ESCAPE = "Esc", ENTER = "Enter", TAB = "Tab", DELETE = "Delete", INSERT = "Insert", HOME = "Home", END = "End",
	PAGEUP = "Page Up", PAGEDOWN = "Page Down", UP = "Up", DOWN = "Down", LEFT = "Left", RIGHT = "Right",
	NUMLOCK = "Num Lock", CAPSLOCK = "Caps Lock", PRINTSCREEN = "Print Screen", PAUSE = "Pause" }

--- A binding as a hint says it: "CTRL-SPACE" -> "Ctrl+Space", "NUMPAD5" -> "Numpad5", "^" -> "^".
function ns.KeyLabel(binding)
	if type(binding) ~= "string" or binding == "" then return "" end
	local parts = {}
	local rest = binding
	while true do
		local mod, after = rest:match("^(%u+)%-(.+)$")
		if not (mod and KEY_WORDS[mod] and (mod == "CTRL" or mod == "ALT" or mod == "SHIFT" or mod == "META")) then break end
		parts[#parts + 1] = KEY_WORDS[mod]
		rest = after
	end
	local word = KEY_WORDS[rest]
	if not word and rest:find("^%u[%u%d]+$") then word = rest:sub(1, 1) .. rest:sub(2):lower() end
	parts[#parts + 1] = word or rest
	return table.concat(parts, "+")
end

--- What a hint calls the terminal's key: ` while ` is one of them, with a modifier or not (` itself always closes the
--- open terminal), or none is bound; else the first that does what ` does in it ("^", "Ctrl+Space", "F9"), never a key
--- that types (Numpad5, a letter: they type in the prompt).
function ns.ToggleLabel()
	local keys = ns.ToggleBindings()
	for _, k in ipairs(keys) do if Base(k) == "`" then return "`" end end
	for _, k in ipairs(keys) do
		local base, mods = Base(k)
		if #mods > 0 or base:find("^F%d+$") or PlainSymbol(base) then return ns.KeyLabel(k) end
	end
	return "`"
end

--- A hint with ` in it says the terminal's key instead ("Esc or ` close" -> "Esc or ^ close"); as it is when that's `.
--- A modifier the key has already is said once: "Ctrl+`" -> "Ctrl+Space", not "Ctrl+Ctrl+Space".
function ns.KeyHint(s)
	if type(s) ~= "string" or ns.Secret(s) or not s:find("`", 1, true) then return s end
	local label = ns.ToggleLabel()
	if label == "`" then return s end
	for word in label:gmatch("(%a+)%+") do s = s:gsub(word .. "%+`", "`") end
	return (s:gsub("`", (label:gsub("%%", "%%%%"))))
end

----------------------------------------------------------------------
-- Which addon answers first where two can (1.12.12, the player: "allow users to specify which sources they prefer for
-- priority in Terminal; can be a dot setting"): .sources (Providers/Integrations/Setup.lua). Each topic is registered by
-- the file that asks (its sources, first to last by default; what to forget when the order changes); the player's
-- order is kept in the settings (sourceOrder), one not installed passed over: the next one answers.
----------------------------------------------------------------------

local SRC = { topics = {}, list = {} }
ns.Sources = SRC
SRC.NAMES = { oneforall = "OneForAll", atlasloot = "AtlasLoot", tsm = "TSM", auctionator = "Auctionator", pawn = "Pawn",
	questiedb = "QuestieDB" }
-- (the words an addon may be said as)
SRC.WORDS = { oneforall = "oneforall", ofa = "oneforall", atlasloot = "atlasloot", atlas = "atlasloot", al = "atlasloot",
	tsm = "tsm", tradeskillmaster = "tsm", auctionator = "auctionator", atr = "auctionator", pawn = "pawn",
	questiedb = "questiedb", questie = "questiedb" }

--- A topic: `t` = { label (its syntax: "@bis"), words (what else it may be called), sources (ids, first to last),
--- there (fn(id): is it installed with something to give), changed (fn: the order changed) }.
-- (a topic's order worked out from the player's: kept per topic against the saved list it came from, so a list put in
-- its place, SRC.Set's or a forgotten settings file's, is read again; review: AN.Price asked on every price not kept)
local orderKept = {}
function SRC.Register(id, t)
	t.id = id
	if not SRC.topics[id] then SRC.list[#SRC.list + 1] = id end
	SRC.topics[id] = t
	orderKept[id] = nil
end

--- A topic's sources, first to last: the player's order (only its own sources; any left out after, in their order).
--- (The same table while the order stands: read it, don't change it.)
function SRC.Order(id)
	local t = SRC.topics[id]
	if not t then return {} end
	local saved = ns.db and type(ns.db.sourceOrder) == "table" and ns.db.sourceOrder[id]
	if type(saved) ~= "table" then return t.sources end
	local kept = orderKept[id]
	if kept and kept.saved == saved then return kept.out end
	local out, seen, own = {}, {}, {}
	for _, s in ipairs(t.sources) do own[s] = true end
	for _, s in ipairs(saved) do
		if own[s] and not seen[s] then seen[s] = true out[#out + 1] = s end
	end
	for _, s in ipairs(t.sources) do
		if not seen[s] then out[#out + 1] = s end
	end
	orderKept[id] = { saved = saved, out = out }
	return out
end

--- Does `a` come before `b` in the topic's order?
function SRC.Before(id, a, b)
	for _, s in ipairs(SRC.Order(id)) do
		if s == a then return true end
		if s == b then return false end
	end
	return false
end

--- The source that answers now: the first installed, or nil.
function SRC.Now(id)
	local t = SRC.topics[id]
	if not t then return nil end
	for _, s in ipairs(SRC.Order(id)) do
		if not t.there or ns.Safe(t.there, s) then return s end
	end
	return nil
end

--- Puts `first` ahead of the topic's others (nil: back to its own order); what the topic keeps is forgotten.
function SRC.Set(id, first)
	local t = SRC.topics[id]
	if not (t and ns.db) then return end
	orderKept[id] = nil
	ns.db.sourceOrder = type(ns.db.sourceOrder) == "table" and ns.db.sourceOrder or {}
	if first then
		local order = { first }
		for _, s in ipairs(SRC.Order(id)) do if s ~= first then order[#order + 1] = s end end
		ns.db.sourceOrder[id] = order
	else
		ns.db.sourceOrder[id] = nil
	end
	if next(ns.db.sourceOrder) == nil then ns.db.sourceOrder = nil end
	if t.changed then
		local ok, err = pcall(t.changed)
		if not ok then ns:Trace("sources: " .. id .. "'s change failed: " .. tostring(err)) end
	end
end

--- The topic a word names ("bis", "@bis", "prices"), or nil.
function SRC.TopicOf(word)
	word = ns.Lower(tostring(word or "")):gsub("^@", "")
	for _, id in ipairs(SRC.list) do
		if id == word then return id end
		for w in (SRC.topics[id].words or ""):gmatch("%S+") do if w == word then return id end end
	end
	return nil
end
