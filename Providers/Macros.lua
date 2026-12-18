local ns = select(2, ...)
local L = ns.L
local H = ns.Highlight
local MACRO_WINDOW, MacroWindowOpen = ns.MACRO_WINDOW, ns.MacroWindowOpen -- (Panels.lua)

----------------------------------------------------------------------
-- Macros
----------------------------------------------------------------------

-- Your macros: search by name or by what they say. Enter (or a click) runs the macro through
-- the game's own secure button, like pressing it on an action bar, so nothing runs as
-- Terminal. Shift+Enter opens the Macros window (`/macro`, also run by the game) and points
-- at it. Macros can't be run in combat from here (Enter can't be re-bound then).

--- The macro's current text: macros can be edited or reordered after the list was built.
local function MacroBody(e)
	local name, _, body = GetMacroInfo(e.index)
	if name ~= e.name and GetMacroIndexByName then
		local idx = GetMacroIndexByName(e.name)
		if idx and idx > 0 then name, _, body = GetMacroInfo(idx) end
	end
	if name == e.name and type(body) == "string" and body ~= "" then return body end
end

local MACRO_RUN = { macro = MacroBody }

--- Points at the macro's button once the window is up (reading only; the game selects nothing).
local function ShowInMacroWindow(e)
	H:When(function()
		local root = _G.MacroFrame
		if not (root and root:IsVisible()) then return nil end
		return ns.FindByText(root, e.name)
	end, function(row) H:Show(row) end, 20)
end

local function ShowMacroText(e)
	local body = MacroBody(e)
	if body and ns.ShowText then ns:ShowText(e.name, body) end
end

local function OneLine(body)
	-- (#show and #showtooltip, any case, as the game takes them)
	local line = body:gsub("^#[Ss][Hh][Oo][Ww]%a*[^\n]*\n?", ""):gsub("\n.*", "")
	if line == "" then line = body:gsub("\n.*", "") end
	return (line:gsub("|", "||"))
end

-- the account's macros take the first slots, the character's come after them (the game's number) (read when the list is
-- made: the macro window's code may set it later than this file loads)
local ACCOUNT_SLOTS = 120

----------------------------------------------------------------------
-- Broken macros (1.13.8, the player's pick): a /cast or /use line naming something you neither know nor have
----------------------------------------------------------------------

local MA = {}
ns.Macros = MA

local known, knownOf -- lowercase spell names you know (yours and your pet's): made from the spell list it was made from
--- The spells you know (your spellbook's list) and your pet's (lowercase), made again when the spell list is.
local function Known()
	local p = ns.providers.spells
	local list = p and ns:GetEntries(p) or {}
	if known and knownOf == list then return known end
	known, knownOf = {}, list
	for _, e in ipairs(list) do
		local n = type(e.name) == "string" and e.name
		if n then known[ns.Lower(n)] = true end
	end
	-- (your pet's: a hunter's Claw, a warlock's Spell Lock; while it's out. 1.13.13)
	local SB = C_SpellBook
	local pets = SB and SB.HasPetSpells and ns.Num(ns.Safe(SB.HasPetSpells))
	local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Pet
	for i = 1, pets and bank and SB.GetSpellBookItemName and pets or 0 do
		local n = ns.Str(ns.Safe(SB.GetSpellBookItemName, i, bank))
		if n then known[ns.Lower(n)] = true end
	end
	return known
end
local collected -- your mounts' and toys' names: read only when a name is nothing else (building those lists costs)
local function Collected(l)
	if not collected then
		collected = {}
		for _, id in ipairs({ "mounts", "toys" }) do
			local p = ns.providers[id]
			for _, e in ipairs(p and ns:GetEntries(p) or {}) do
				local n = type(e.name) == "string" and e.name
				if n then collected[ns.Lower(n)] = true end
			end
		end
	end
	return collected[l] == true
end
local forget = CreateFrame("Frame")
for _, ev in ipairs({ "SPELLS_CHANGED", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "UPDATE_MACROS", "NEW_MOUNT_ADDED",
	"NEW_TOY_ADDED", "UNIT_PET", "PET_BAR_UPDATE" }) do
	pcall(forget.RegisterEvent, forget, ev)
end
local kept, keptOf = {}, nil -- body -> its problems, until something changes (or the spell list is made again)
forget:SetScript("OnEvent", function(_, event)
	kept = {}
	if event == "UNIT_PET" or event == "PET_BAR_UPDATE" then known = nil end
	if event == "NEW_MOUNT_ADDED" or event == "NEW_TOY_ADDED" then collected = nil end
end)
MA.forget = forget -- (tests)

--- Do you know or have it? A spell of yours or your pet's (else the game's own answer by name), an item you carry or
--- wear (by name or item:<id>, a toy by its id), a mount or toy of yours.
function MA.Have(name)
	local count = (C_Item and C_Item.GetItemCount) or _G.GetItemCount
	local equipped = (C_Item and C_Item.IsEquippedItem) or _G.IsEquippedItem
	local id = tonumber(name:match("^item:(%d+)"))
	if id then
		if count and (ns.Num(ns.Safe(count, id)) or 0) > 0 then return true end
		if equipped and ns.Safe(equipped, id) == true then return true end
		local toy = _G.PlayerHasToy
		return toy ~= nil and ns.Safe(toy, id) == true
	end
	local l = ns.Lower(name)
	if Known()[l] then return true end
	if count and (ns.Num(ns.Safe(count, name)) or 0) > 0 then return true end
	if equipped and ns.Safe(equipped, name) == true then return true end
	local info = C_Spell and C_Spell.GetSpellInfo and ns.Safe(C_Spell.GetSpellInfo, name)
	local n = type(info) == "table" and ns.Str(info.name)
	if n and ns.Lower(n) == l then return true end
	return Collected(l)
end

--- A macro's lines that cast or use something you don't know or have: { { line, name } }, the first of each line.
function MA.Problems(body)
	if type(body) ~= "string" or body == "" or ns.Secret(body) then return {} end
	local list = ns.providers.spells and rawget(ns.providers.spells, "_entries")
	if keptOf ~= list then kept, keptOf = {}, list end -- (the spell list made again: judged again)
	local got = kept[body]
	if got then return got end
	local out, bad = {}, nil
	local SP = ns.Spells
	if SP and SP.MacroCasts then
		SP.MacroCasts(body, function(n, name)
			-- (an equipment slot or a bag and slot: "13", "0 3"; nothing named)
			if n ~= bad and not name:match("^%d+$") and not name:match("^%d+%s+%d+$") and not MA.Have(name) then
				out[#out + 1] = { n, name }
				bad = n
			end
		end)
	end
	kept[body] = out
	return out
end

--- Can macros be judged without making the mount or toy list (a hint's question: the prompt's "try:", Examples.lua)?
function MA.Cheap()
	for _, id in ipairs({ "mounts", "toys" }) do
		local p = ns.providers[id]
		if p and not rawget(p, "_entries") and not collected then return false end
	end
	return true
end

--- What's wrong with a macro, said ("line 2: Fire Blast isn't a spell you know or an item you have"), or nil.
function MA.Why(e)
	local p = MA.Problems(MacroBody(e))
	local first = p[1]
	return first and L["line %d: %s isn't a spell you know or an item you have"]:format(first[1], first[2]) or nil
end

-- a row's detail: where it's kept and its first line; a broken one says what doesn't work instead (red)
local function MacroDetail(e)
	local why = MA.Why(e)
	if why then return ns.Detail(rawget(e, "scope"), "|cffff6060" .. why .. "|r") end
	return ns.Detail(rawget(e, "scope"), rawget(e, "first"))
end
local function MacroTipMore(e, t)
	local p = MA.Problems(MacroBody(e))
	if #p == 0 then return end
	t:AddLine(" ")
	for _, x in ipairs(p) do t:AddLine(L["line %d: %s isn't a spell you know or an item you have"]:format(x[1], x[2]), 1, 0.38, 0.38, true) end
end
local ROW_META = { __index = function(t, k) if k == "detail" then return MacroDetail(t) end end }

ns:RegisterProvider("macros", {
	-- (a spell learned, an item picked up: what's broken is said again; the list keeps its rows, MA.forget)
	label = L["Macro"],
	color = "ffffa040",
	aliases = { "macro", "macros" },
	events = { "UPDATE_MACROS" },
	noCombat = true,
	collect = function()
		local out = {}
		local numAccount, numChar = GetNumMacros()
		ACCOUNT_SLOTS = tonumber(_G.MAX_ACCOUNT_MACROS) or 120
		local function add(index)
			local name, icon, body = GetMacroInfo(index)
			if name and name ~= "" then
				body = type(body) == "string" and body or ""
				out[#out + 1] = setmetatable({
					key = name, -- (by name, not slot: a macro moved in the window keeps its history)
					index = index,
					name = name,
					icon = icon,
					text = body, -- what the macro says is searchable too
					-- (the detail when asked: a broken macro says what doesn't work, MacroDetail)
					scope = index > ACCOUNT_SLOTS and L["Character"] or L["General"], first = body ~= "" and OneLine(body) or nil,
					tip = body:gsub("|", "||"), tipMore = MacroTipMore,
					secure = MACRO_RUN,
					secondary = ShowMacroText, -- without the secure route: its text in a copyable window
					secondarySecure = MACRO_WINDOW,
					secondaryIsOpen = MacroWindowOpen,
					secondaryAfter = ShowInMacroWindow,
					noCombatSecondary = true,
				}, ROW_META)
			end
		end
		for i = 1, numAccount do add(i) end
		for i = ACCOUNT_SLOTS + 1, ACCOUNT_SLOTS + numChar do add(i) end
		return out
	end,
})

-- "broken macros", "macros that don't work", "which macros are broken" (a search question: @macro is:broken)
local BROKEN = { broken = true, invalid = true, bad = true, fix = true, failing = true }
-- ("work" only said with a "not": "macros that work" aren't broken ones; review 1.13.13)
local NEGATION = { dont = true, doesnt = true, ["not"] = true, no = true, isnt = true, arent = true, cant = true }
function MA.Question(text)
	local t = ns.QuestionText(text, { ["not"] = true })
	if not t then return nil end
	local macro, broken, negated = false, false, false
	for w in t:gmatch("%S+") do
		if w == "macro" or w == "macros" then macro = true
		elseif BROKEN[w] then broken = true
		elseif NEGATION[w] then negated = true
		elseif (w == "work" or w == "working") then broken = broken or negated
		elseif not (w == "my" or w == "which" or w == "what" or w == "are" or w == "is" or w == "that" or w == "dont" or w == "doesnt"
			or w == "show" or w == "list" or w == "me" or w == "any" or w == "the" or w == "to" or w == "need" or w == "not"
			or w == "do" or w == "does"
			or w == "anymore" or w == "no" or w == "longer") then return nil end
	end
	return (macro and broken) and {} or nil
end
function MA.Line() return "@macro is:broken sort:list " end
MA.ToAdvanced = MA.Line
function MA.Footer() return L["Macros that cast or use something you don't know or don't have"] end
function MA.None() return { ns.NoteRow(L["Every macro casts or uses something you have"]) } end
