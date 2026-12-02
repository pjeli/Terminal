local ns = select(2, ...)
local L = ns.L

-- @minimap: the addons' buttons around the minimap, shown or hidden in one go (1.10.5, the player: "a 'hide all minimap
-- buttons' query that will go through each minimap button and hide them; preferably by their add-on options so they
-- don't show up again"). Each is hidden the way that lasts, where there is one:
--   LibDBIcon's (most addons: Questie, AtlasLoot, DBM, TSM...): the addon's own saved setting the library keeps with the
--     button (its `db.hide`, what the addon's "show minimap button" option sets), then the library's Hide; so it stays
--     hidden after a reload, and the addon's own option shows it again
--   OneForAll's own button: its "hide the minimap button" setting (QoL mmHide), then its own refresh
--   any other addon's (a named button on the minimap, made by an addon: issecurevariable says which): hidden for this
--     session only, and said so: its addon's options keep it hidden
-- Blizzard's own minimap buttons (tracking, the calendar, mail, zoom) are never touched. Nothing is protected here:
-- they're addons' own frames, hidden and shown by their own libraries' functions or settings.
--   "hide all minimap buttons", "show all minimap buttons", "minimap buttons"; .minimap hide|show|list; @minimap

local Safe, Str, Lower = ns.Safe, ns.Str, ns.Lower
local SEP = ns.DETAIL_SEP

local MB = {}
ns.MinimapButtons = MB

--- LibDBIcon-1.0, the newest an addon brought (LibStub), or nil.
function MB.Lib()
	local stub = rawget(_G, "LibStub")
	if type(stub) ~= "table" and type(stub) ~= "function" then return nil end
	local ok, lib = pcall(stub, "LibDBIcon-1.0", true)
	return ok and type(lib) == "table" and type(lib.GetButtonList) == "function" and lib or nil
end

--- The addon a global frame name was made by (the game's issecurevariable), or nil for Blizzard's own.
local function OwnerOf(name)
	local f = rawget(_G, "issecurevariable")
	if not f then return nil end
	local ok, secure, owner = pcall(f, name)
	if not ok or secure then return nil end
	return Str(owner)
end

--- An addon's title as the AddOns list shows it (no colours), else its folder's name.
local function Title(addon)
	local meta = C_AddOns and C_AddOns.GetAddOnMetadata or rawget(_G, "GetAddOnMetadata")
	local t = meta and Str(Safe(meta, addon, "Title"))
	t = t and ns.Plain(t):gsub("^%s+", ""):gsub("%s+$", "") or nil
	return (t and t ~= "") and t or addon
end

-- the buttons hidden for this session (not kept by any setting): shown again by "show all"
MB.hiddenNow = setmetatable({}, { __mode = "k" })

local function Shown(f)
	local ok, v = pcall(f.IsShown, f)
	return ok and v == true
end

--- Every addon's minimap button: { key, name, how ("ldb" | "oneforall" | "other"), shown, lasts (kept hidden after a
--- reload), hide(), show() }, by name.
function MB.Buttons()
	local out, taken = {}, {}
	-- OneForAll's own button: its setting (its LibDBIcon one too, made with another addon's button bag: the same setting decides it)
	local OA = ns.OneForAll
	local ofa = OA and OA.Lib and OA.Lib()
	local qol = ofa and type(ofa.QoL) == "table" and ofa.QoL
	-- (its button collector on: the button lives in the collector, and the collector wins over mmHide: left alone)
	if qol and type(qol.Get) == "function" and type(qol.Set) == "function" and (ofa.minimapButton or ofa.ldbIcon)
		and not Safe(qol.Get, "mmCollect") then
		local function Refresh() if type(ofa.MinimapCollectorRefresh) == "function" then pcall(ofa.MinimapCollectorRefresh) end end
		out[#out + 1] = { key = "oneforall", name = "OneForAll", how = "oneforall", lasts = true,
			shown = not Safe(qol.Get, "mmHide"),
			hide = function() pcall(qol.Set, "mmHide", true); Refresh() end,
			show = function() pcall(qol.Set, "mmHide", false); Refresh() end }
		taken.OneForAll = true
		if ofa.minimapButton then taken[ofa.minimapButton] = true end
	end
	-- LibDBIcon's: the addon's own saved db.hide, then the library's Hide / Show
	local lib = MB.Lib()
	for _, name in ipairs(lib and Safe(lib.GetButtonList, lib) or {}) do
		local b = type(name) == "string" and not taken[name] and Safe(lib.GetMinimapButton, lib, name)
		if type(b) == "table" then
			taken[b] = true
			local db = type(b.db) == "table" and b.db or nil
			out[#out + 1] = { key = "ldb:" .. name, name = name, how = "ldb", lasts = db ~= nil,
				shown = not (db and db.hide) and Shown(b),
				hide = function() if db then db.hide = true end; pcall(lib.Hide, lib, name) end,
				show = function() if db then db.hide = false end; pcall(lib.Show, lib, name) end }
		end
	end
	-- any other addon's: a named button on the minimap (for this session)
	for _, parent in ipairs({ rawget(_G, "Minimap"), rawget(_G, "MinimapBackdrop") }) do
		-- (no pcall around GetChildren: one with hundreds of results crashed the client, tests/smoke/consistency.lua)
		local kids = type(parent) == "table" and type(parent.GetChildren) == "function" and { parent:GetChildren() } or {}
		for _, f in ipairs(kids) do
			local okN, fname = pcall(f.GetName, f)
			fname = okN and Str(fname) or nil
			local l = fname and Lower(fname) or ""
			if fname and not taken[f] and not l:find("^libdbicon") and l:find("button", 1, true)
				and (l:find("minimap", 1, true) or l:find("mmb", 1, true)) then
				local owner = OwnerOf(fname)
				if owner and owner ~= ns.name then
					taken[f] = true
					out[#out + 1] = { key = "frame:" .. fname, name = Title(owner), how = "other", lasts = false,
						shown = Shown(f), ours = MB.hiddenNow[f] == true, -- (hidden by Terminal: "show all" shows only those)
						hide = function() pcall(f.Hide, f); MB.hiddenNow[f] = true end,
						show = function() pcall(f.Show, f); MB.hiddenNow[f] = nil end }
				end
			end
		end
	end
	table.sort(out, function(a, b) return Lower(a.name) < Lower(b.name) end)
	return out
end

--- Does "hide all" (or "show all") change this one? Shown ones are hidden; hidden ones shown, but another addon's
--- button only when Terminal hid it (one its addon keeps hidden stays so: review 1.10.6).
function MB.Acts(b, hide)
	if b.shown ~= hide then return false end
	return hide or b.how ~= "other" or b.ours == true
end

--- Hide (or show) every button: how many changed, how many of them only for this session.
function MB.All(hide)
	local n, session = 0, 0
	for _, b in ipairs(MB.Buttons()) do
		if MB.Acts(b, hide) then
			if hide then b.hide() else b.show() end
			n = n + 1
			if not b.lasts then session = session + 1 end
		end
	end
	ns:Changed("minimap")
	return n, session
end

--- What was done, said in a line.
function MB.Said(hide, n, session)
	if n == 0 then return hide and L["No minimap button to hide."] or L["No hidden minimap button to show."] end
	local s = hide and L["Hid %d minimap buttons."]:format(n) or L["Showed %d minimap buttons."]:format(n)
	if hide and session > 0 then
		s = s .. " " .. L["%d of them only until you reload: their addons' options keep them hidden."]:format(session)
	end
	return s
end

local function Redo()
	local UI = ns.UI
	if UI and UI.QuietRedo then UI:QuietRedo(true) end
end

local function Toggle(e)
	local b = e.button
	if b.shown then b.hide() else b.show() end
	ns:Print((b.shown and L["%s: minimap button hidden"] or L["%s: minimap button shown"]):format(b.name)
		.. ((b.shown and not b.lasts) and (" " .. L["(until you reload: its addon's options keep it hidden)"]) or ""))
	ns:Changed("minimap")
	Redo()
end

local HOW = { ldb = L["kept hidden by its addon's setting"], oneforall = L["kept hidden by OneForAll's setting"],
	other = L["hidden for this session only"] }

local function Tooltip(e, t)
	local b = e.button
	t:SetText(b.name, 1, 0.82, 0)
	t:AddLine(b.shown and L["Shown at the minimap"] or L["Hidden"], 1, 1, 1)
	t:AddLine(HOW[b.how], 0.8, 0.8, 0.8, true)
	if b.how == "ldb" then t:AddLine(L["Its addon's \"show minimap button\" option shows it again too."], 0.6, 0.6, 0.6, true) end
end

--- @minimap's rows: a button each, shown or hidden; Enter turns it round.
function MB.Rows()
	local out = {}
	for _, b in ipairs(MB.Buttons()) do
		out[#out + 1] = {
			key = b.key, kind = "minimap", name = b.name, _lname = Lower(b.name), button = b, shown = b.shown,
			icon = "Interface\\Icons\\INV_Misc_Map_01",
			color = b.shown and nil or "|cff808080",
			detail = ns.Join(SEP, b.shown and L["shown"] or L["hidden"], b.how == "other" and L["for this session"] or nil),
			text = Lower("minimap button icon " .. L["minimap button"] .. " " .. b.name),
			tooltip = Tooltip, activate = Toggle, staysOpen = true,
		}
	end
	return out
end

ns:RegisterProvider("minimap", {
	label = L["Minimap button"], color = "ff9ad07a",
	aliases = { "minimap", "minimapbutton", "minimapbuttons", "mmb" },
	explicit = true, -- (only asked for: a search for "questie" isn't one for its button)
	refreshOnOpen = true, -- (an addon's own option, a reload: no event says)
	collect = MB.Rows,
})

ns:RegisterCommand("minimap", {
	desc = L["Hide or show every addon's minimap button: hide (kept by each addon's own setting where it has one), show, list"],
	aliases = { "minimapbuttons", "mmb" },
	complete = function()
		return { { "hide", L["hide every addon's minimap button"] }, { "show", L["show them again"] }, { "list", L["each button, shown or hidden"] } }
	end,
	run = function(args)
		local a = Lower(strtrim(args or ""))
		if a == "hide" or a == "show" then
			local hide = a == "hide"
			return { MB.Said(hide, MB.All(hide)) }
		end
		local lines = {}
		for _, b in ipairs(MB.Buttons()) do
			lines[#lines + 1] = "  " .. b.name .. ": " .. (b.shown and L["shown"] or L["hidden"]) .. (b.how == "other" and (" (" .. L["for this session"] .. ")") or "")
		end
		if #lines == 0 then return { L["No addon has a minimap button Terminal can find."] } end
		table.insert(lines, 1, L["Minimap buttons (.minimap hide, .minimap show):"])
		return lines
	end,
})

----------------------------------------------------------------------
-- "hide all minimap buttons", "show all minimap buttons", "minimap buttons"
----------------------------------------------------------------------

local HIDE = { hide = true, remove = true, clear = true, clean = true, cleanup = true, declutter = true, rid = true, disable = true }
local SHOW = { show = true, unhide = true, restore = true, bring = true, back = true, enable = true }
local ASK = { all = true, every = true, the = true, my = true, of = true, from = true, ["on"] = true, ["in"] = true,
	around = true, addon = true, addons = true, me = true, list = true, which = true, what = true, are = true, i = true,
	have = true, get = true, up = true, them = true, a = true, ["do"] = true, how = true, can = true }

--- The question: { hide | show } (nil: the list), or nil when the line isn't about minimap buttons.
function MB.Question(text)
	local t = ns.QuestionText(text)
	if not t then return nil end
	local minimap, button, q = false, false, {}
	for w in t:gmatch("%S+") do
		if w == "minimap" then minimap = true
		elseif w == "button" or w == "buttons" or w == "icon" or w == "icons" then button = true
		elseif HIDE[w] then q.hide = true
		elseif SHOW[w] then q.show = true
		elseif not ASK[w] then return nil end
	end
	if not (minimap and button) then return nil end
	if q.hide and q.show then return nil end
	return q
end

--- The answer: the row that does it (hide, or show, all of them), then each button as it is now.
function MB.Answer(q)
	q = q or {}
	local rows = MB.Rows()
	local title = L["Minimap buttons"]
	if #rows == 0 then return { ns.NoteRow(L["No addon has a minimap button Terminal can find."]) }, title end
	local want = q.hide and true or (q.show and false) or nil
	if want ~= nil then
		local n = 0
		for _, e in ipairs(rows) do if MB.Acts(e.button, want) then n = n + 1 end end
		local act = {
			key = "minimap:all", kind = "minimap", icon = "Interface\\Icons\\Spell_Nature_Invisibilty", staysOpen = true,
			name = want and L["Hide all %d minimap buttons"]:format(n) or L["Show all %d hidden minimap buttons"]:format(n),
			actionVerb = want and L["hide them"] or L["show them"],
			detail = want and L["each by its addon's own setting where it has one"] or "",
			activate = function()
				ns:Print(MB.Said(want, MB.All(want)))
				Redo()
			end,
		}
		if n > 0 then table.insert(rows, 1, act) end
	end
	return rows, title
end

function MB.ToAdvanced(q)
	q = q or {}
	if q.hide then return ".minimap hide" end
	if q.show then return ".minimap show" end
	return "@minimap "
end
