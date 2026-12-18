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

-- the slash words that cast or use (the game's own, other languages too; English), and those taking a list
local castWords, listWords
local function Words()
	if castWords then return castWords, listWords end
	castWords, listWords = { cast = true, use = true, castsequence = true, castrandom = true, userandom = true },
		{ castsequence = true, castrandom = true, userandom = true }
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

local known -- lowercase names you know or have: { [name] = true }, made when asked, forgotten when that changes
--- The spells you know (your spellbook's list), your mounts', pets' and toys' names (lowercase).
local function Known()
	if known then return known end
	known = {}
	for _, id in ipairs({ "spells", "mounts", "pets", "toys" }) do
		local p = ns.providers[id]
		for _, e in ipairs(p and ns:GetEntries(p) or {}) do
			local n = type(e.name) == "string" and e.name
			if n then known[ns.Lower(n)] = true end
		end
	end
	return known
end
local forget = CreateFrame("Frame")
for _, ev in ipairs({ "SPELLS_CHANGED", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "UPDATE_MACROS", "NEW_MOUNT_ADDED", "NEW_PET_ADDED", "NEW_TOY_ADDED" }) do
	pcall(forget.RegisterEvent, forget, ev)
end
local kept = {} -- body -> its problems, until something changes
forget:SetScript("OnEvent", function() known, kept = nil, {} end)
MA.forget = forget -- (tests)

--- Do you know or have it? A spell of yours (or your pet's: the game's own answer by name), an item you carry or wear
--- (by name or item:<id>), a mount, pet or toy.
function MA.Have(name)
	local id = tonumber(name:match("^item:(%d+)"))
	local count = (C_Item and C_Item.GetItemCount) or _G.GetItemCount
	if id then return (count and (ns.Num(ns.Safe(count, id)) or 0) > 0) or false end
	local l = ns.Lower(name)
	if Known()[l] then return true end
	if count and (ns.Num(ns.Safe(count, name)) or 0) > 0 then return true end
	local equipped = (C_Item and C_Item.IsEquippedItem) or _G.IsEquippedItem
	if equipped and ns.Safe(equipped, name) == true then return true end
	local info = C_Spell and C_Spell.GetSpellInfo and ns.Safe(C_Spell.GetSpellInfo, name)
	return type(info) == "table" and ns.Lower(tostring(info.name or "")) == l
end

--- A macro's lines that cast or use something you don't know or have: { { line, name } }, in its order.
function MA.Problems(body)
	if type(body) ~= "string" or body == "" or ns.Secret(body) then return {} end
	local got = kept[body]
	if got then return got end
	local words, lists = Words()
	local out = {}
	local n = 0
	for line in (body .. "\n"):gmatch("([^\n]*)\n") do
		n = n + 1
		local cmd, args = line:match("^%s*/(%S+)%s+(.+)$")
		cmd = cmd and ns.Lower(cmd)
		if cmd and words[cmd] then
			args = args:gsub("reset=%S+", "")
			local seps = lists[cmd] and "[^;,]+" or "[^;]+"
			for part in args:gmatch(seps) do
				local name = part:gsub("%b[]", ""):gsub("^%s*!?%s*", ""):gsub("%s*%(.-%)%s*$", ""):gsub("%s+$", "")
				-- (an equipment slot or a bag and slot: "13", "0 3"; nothing named)
				if name ~= "" and not name:match("^%d+$") and not name:match("^%d+%s+%d+$") and not MA.Have(name) then
					out[#out + 1] = { n, name }
					break
				end
			end
		end
	end
	kept[body] = out
	return out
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
local BROKEN = { broken = true, work = true, working = true, invalid = true, bad = true, fix = true, failing = true }
function MA.Question(text)
	local t = ns.QuestionText(text, { ["not"] = true })
	if not t then return nil end
	local macro, broken = false, false
	for w in t:gmatch("%S+") do
		if w == "macro" or w == "macros" then macro = true
		elseif BROKEN[w] then broken = true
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
