local ns = select(2, ...)
local L = ns.L

----------------------------------------------------------------------
-- CVars (@cvar): the game's console settings, with their value and default. Many settings the
-- options panel never shows live only here. Enter puts "/console <name> <value>" in the prompt to
-- edit; running that line has the game set it (see Slash.lua). Shift+Enter: the same with its default.
----------------------------------------------------------------------

local CHANGED = "|cffffd200"

--- A value as text (secret: nil): what a setting reads as, its default, a command's name or help.
local function ValueText(v)
	if v == nil or (issecretvalue and issecretvalue(v)) then return nil end
	return tostring(v)
end

-- Enum.ConsoleCategory's names, by number: "Graphics", "Sound"...
local categories
local function Category(n)
	if not categories then
		categories = {}
		for k, v in pairs(Enum.ConsoleCategory or {}) do categories[v] = k end
	end
	return categories[n]
end

local function CVarLine(e, value)
	local line = "/console " .. e.name .. " " .. (value or "")
	ns.UI:SetQuery(line, #line)
end
local function EditCVar(e) CVarLine(e, ValueText(C_CVar.GetCVar(e.name)) or e.value) end
local function DefaultCVar(e) CVarLine(e, e.default) end

--- A setting's words from Terminal's list: the options panel's label and tooltip, the game's own strings by their
--- global names ("AUTO_LOOT_DEFAULT_TEXT OPTION_TOOLTIP_AUTO_LOOT_DEFAULT" -> "Auto Loot: ..."), in its language.
local function Words(field)
	if not field or field == "" then return "" end
	local out = {}
	for g in field:gmatch("%S+") do
		local s = ns.GameText(g)
		if s then out[#out + 1] = s end
	end
	return table.concat(out, ": ")
end

-- Terminal's list of names (CVarList.lua), read once: name -> { category, words }, and the names in order
local known, knownOrder
local function Known()
	if not known then
		known, knownOrder = {}, {}
		for name, cat, help in (ns.CVAR_LIST or ""):gmatch("([^\t\n]+)\t([^\t\n]*)\t([^\n]*)") do
			known[name] = { tonumber(cat), help }
			knownOrder[#knownOrder + 1] = name
		end
		ns.CVAR_LIST = nil -- (read: its text not kept for the session)
	end
	return known, knownOrder
end

--- A setting's value and default, and whether it's read-only / protected; nil value: not a setting here.
local function Read(name)
	local value, default, readOnly, secure
	local info, get = C_CVar and C_CVar.GetCVarInfo, C_CVar and C_CVar.GetCVar
	if info then
		local ok, v, d, _, _, locked, sec, ro = pcall(info, name)
		if ok then value, default, readOnly, secure = ValueText(v), ValueText(d), (ro or locked) and true or false, sec and true or false end
	end
	if value == nil and get then
		local ok, v = pcall(get, name)
		value = ok and ValueText(v) or nil
	end
	if value ~= nil and default == nil and C_CVar.GetCVarDefault then
		local ok, d = pcall(C_CVar.GetCVarDefault, name)
		default = ok and ValueText(d) or nil
	end
	return value, default, readOnly, secure
end

--- The row's value, detail, colour and searchable text, from its current value.
local function Fill(e, value, default)
	e.value, e.default = value, default
	e.changed = value ~= nil and default ~= nil and value ~= default
	e.color = e.changed and CHANGED or nil
	e.detail = ns.Detail("= " .. (value or "?") .. (e.changed and (" " .. L["(default %s)"]:format(default)) or ""),
		e.readOnly and L["read-only"] or nil, e.cat)
	e._ltext = ns.Lower(e.help .. " " .. (e.cat or "") .. (e.changed and " changed" or ""))
end

-- the tooltip, made when hovered (not for every one of the rows up front)
local function Tooltip(e, t)
	t:SetText(e.name, 1, 1, 1)
	if e.help ~= "" then t:AddLine(e.help, 0.8, 0.8, 0.8, true) end
	t:AddDoubleLine(L["Value"], tostring(e.value or "?"), 1, 0.82, 0, 1, 1, 1)
	t:AddDoubleLine(L["Default"], tostring(e.default or "?"), 1, 0.82, 0, 1, 1, 1)
	if e.readOnly then t:AddLine(L["Read-only: the game won't let it be changed"], 1, 0.4, 0.4, true) end
	if e.protected then t:AddLine(L["Protected: can't be changed in combat"], 1, 0.6, 0.3, true) end
	t:AddLine(" ")
	ns.KeyHints(t, L["Enter: edit it    Shift+Enter: reset it to its default"], 0.6, 0.6, 0.6, true)
end

--- The names to look up: { name, category, help } each (the last two only from the game's list), where they came
--- from (for the trace), whether the game's own call worked, and Terminal's list (name -> { category, help }).
local function CVarNames()
	-- the game's own list, when it gives one (WoW Forever doesn't let addons have it)
	local ok, all = false, nil
	for _, fn in ipairs({ C_Console and C_Console.GetAllCommands or false, _G.ConsoleGetAllCommands or false }) do
		if fn then
			ok, all = pcall(fn)
			if ok and type(all) == "table" and #all > 0 then break end
		end
	end
	all = ok and type(all) == "table" and all or {}
	local kn, order = Known()
	local from = #all > 0 and "the game's list" or "Terminal's list"
	local names = {}
	if #all > 0 then
		for _, c in ipairs(all) do
			local name = type(c) == "table" and ValueText(c.command)
			if name then names[#names + 1] = { name, c.category, ValueText(c.help) } end
		end
	else
		-- otherwise the names Terminal knows, each looked up in the game below
		for _, name in ipairs(order) do names[#names + 1] = { name } end
	end
	return names, from, ok, kn
end

local byName = {} -- setting name -> its row (CVAR_UPDATE updates just that row)
ns.CVars = { Edit = EditCVar, Default = DefaultCVar }

local emptyNote -- (the last collect found nothing readable: why)
ns:RegisterProvider("cvars", {
	label = L["CVar"],
	color = "ff57abd9", -- (steel blue: apart from dungeons and reputation)
	aliases = { "cvar", "cvars", "console" }, -- ("settings" is the options panel's, GameOptions.lua)
	explicit = true, -- a few thousand: only with @cvar
	lazy = true,
	idleDrop = 600,
	onDrop = function() byName = {} end,
	-- nothing readable yet: a note saying so, on top
	leadRow = ns.EmptyLead(function() return L["No console settings could be read yet"], emptyNote end,
		function() return emptyNote ~= nil end),
	collect = function(p)
		local out = {}
		byName = {}
		local names, from, ok, kn = CVarNames()
		for _, n in ipairs(names) do
			local name = n[1]
			local key = ns.Lower(name)
			-- a setting is whatever has a value: the command type isn't trusted (ClassicUIForever doesn't
			-- either), and console commands (reloadui...) have none
			local value, default, readOnly, secure = Read(name)
			-- (one row a setting: the game takes a name in any case, and one spelled two ways was two rows; 1.14.1)
			if value ~= nil and not byName[key] then
				local k = kn[name]
				local help = (n[3] and n[3] ~= "" and n[3]) or (k and Words(k[2])) or ""
				local e = {
					key = name, name = name, help = help, cat = Category(n[2] or (k and k[1])),
					-- (not `secure`: that's a row's game-pressed action, and a protected setting's row read as one)
					readOnly = readOnly, protected = secure,
					icon = "Interface\\Icons\\INV_Misc_Gear_01",
					tooltip = Tooltip,
					staysOpen = true, -- only fills the prompt in: you edit, then Enter runs it
					activate = EditCVar,
					secondary = DefaultCVar,
				}
				Fill(e, value, default)
				out[#out + 1] = e
				byName[key] = e -- (a CVar's name is any case: CVAR_UPDATE may spell it otherwise)
			end
		end
		ns:Trace(("cvars: %s: %d names (the game's own call %s), %d settings this client has"):format(from, #names, ok and "ok" or "failed", #out))
		emptyNote = nil
		if #out == 0 then
			-- the list can come back empty early on: ask again on the next search, and say what happened (a note on
			-- top, as other lists say they're empty: not a row of the list, counted or picked)
			C_Timer.After(1, function() ns:Changed("cvars") end) -- (the note goes once it's read: an open list too)
			emptyNote = (from == "Terminal's list" and L["%d names from Terminal's list, none with a value"]
				or L["%d names from the game's list, none with a value"]):format(#names)
		end
		return out
	end,
})

-- A setting changed (yours, the options panel's, an addon's: the camera's change often): just its row is
-- updated, not the whole list made again. A change without a name marks the list to be made again.
local cvarWatch = CreateFrame("Frame")
ns.CVars.watch = cvarWatch
pcall(cvarWatch.RegisterEvent, cvarWatch, "CVAR_UPDATE")
cvarWatch:SetScript("OnEvent", function(_, _, name)
	local p = ns.providers.cvars
	if not (p and p._entries) then return end
	local e = type(name) == "string" and byName[ns.Lower(name)]
	if not e then
		if type(name) ~= "string" then ns:Changed("cvars") end
		return
	end
	local value, default = Read(e.name) -- (the row's own spelling)
	if value ~= e.value or default ~= e.default then
		Fill(e, value, default)
		ns.entriesGen = ns.entriesGen + 1 -- (searches narrowed from the last one see the new value)
		if ns.OnDirty then ns.OnDirty(p) end -- (an open list shows it: its row, not the list read again)
	end
end)
