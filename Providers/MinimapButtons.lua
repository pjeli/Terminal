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

--- LibDBIcon-1.0, the newest an addon brought (LibStub, as Addons.lua reads it), or nil.
function MB.Lib()
	local lib = ns.LibStubLib and ns.LibStubLib("LibDBIcon-1.0")
	return type(lib) == "table" and type(lib.GetButtonList) == "function" and lib or nil
end

--- The addon a global frame name was made by (the game's issecurevariable), or nil for Blizzard's own.
local function OwnerOf(name)
	local f = rawget(_G, "issecurevariable")
	if not f then return nil end
	local ok, secure, owner = pcall(f, name)
	if not ok or secure then return nil end
	return Str(owner)
end
MB.OwnerOf = OwnerOf -- (Addons.lua: whose button an addon's row opens)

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
	-- any other addon's: a named button on the minimap, its cluster or backdrop (Addons.lua's walk), for this session
	for _, c in ipairs(ns.MinimapChildren and ns.MinimapChildren() or {}) do
		local f, fname = c.button, Str(c.name)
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

-- how hiding it lasts (said whether it's shown or not: what Enter would do)
local HOW = { ldb = L["Hiding it: kept by its addon's setting"], oneforall = L["Hiding it: kept by OneForAll's setting"],
	other = L["Hiding it: until you reload (its addon's options keep it hidden)"] }
local ON, OFF = "|cff40ff40", "|cffff6060" -- (on/off as the settings rows say them: AddonOptions.lua, Options.lua)

local function Tooltip(e, t)
	local b = e.button
	t:SetText(b.name, 1, 0.82, 0)
	t:AddDoubleLine(L["Now"], b.shown and L["shown"] or L["hidden"], 1, 1, 1, b.shown and 0.25 or 1, b.shown and 1 or 0.4, b.shown and 0.25 or 0.4)
	t:AddLine(HOW[b.how], 0.8, 0.8, 0.8, true)
	if b.how == "ldb" then t:AddLine(L["Its addon's \"show minimap button\" option shows it again too."], 0.6, 0.6, 0.6, true) end
	ns.KeyHints(t, L["Enter: hide it or show it"], 0.6, 0.6, 0.6)
end

--- A button's state for a row or a line: shown, or hidden (and only until a reload, when no setting keeps it).
local function StateSaid(b, colour)
	if b.shown then return colour and (ON .. L["shown"] .. "|r") or L["shown"] end
	local s = colour and (OFF .. L["hidden"] .. "|r") or L["hidden"]
	return (b.how == "other") and (s .. " (" .. L["until you reload"] .. ")") or s
end

--- @minimap's rows: a button each, shown or hidden; Enter turns it round.
function MB.Rows()
	local out = {}
	for _, b in ipairs(MB.Buttons()) do
		out[#out + 1] = {
			key = b.key, kind = "minimap", name = b.name, _lname = Lower(b.name), button = b, shown = b.shown,
			icon = "Interface\\Icons\\INV_Misc_Map_01",
			color = b.shown and nil or "|cff808080",
			detail = StateSaid(b, true),
			text = Lower("minimap button icon " .. L["minimap button"] .. " " .. b.name),
			tooltip = Tooltip, activate = Toggle, staysOpen = true,
		}
	end
	return out
end

ns:RegisterProvider("minimap", {
	label = L["Minimap button"], color = "ffc0f8e8",
	aliases = { "minimap", "minimapbutton", "minimapbuttons", "mmb" },
	explicit = true, -- (only asked for: a search for "questie" isn't one for its button)
	refreshOnOpen = true, -- (an addon's own option, a reload: no event says)
	collect = MB.Rows,
})

ns:RegisterCommand("minimap", {
	desc = L["Hide or show every addon's minimap button: hide (kept by each addon's own setting where it has one), show, list"],
	aliases = { "minimapbuttons", "mmb" },
	complete = function()
		return { { "hide", L["hide every addon's minimap button"] }, { "hide always", L["hide them now and after every login"] },
			{ "show", L["show them again"] }, { "list", L["each button, shown or hidden"] } }
	end,
	run = function(args)
		local a = Lower(strtrim(args or "")):gsub("%s+", " ")
		-- (1.13.2, the player: ".minimap hide always ... on start-up of Terminal it will always auto-hide the minimap
		-- buttons") the setting minimapHide: hidden now, and after every login (MB.AtLogin)
		if a == "hide always" or a == "always" or a == "always hide" then
			MB.SetAlways(true)
			return { MB.Said(true, MB.All(true)), L["They're hidden after every login too (.minimap show stops that)."] }
		end
		if a == "hide" or a == "show" then
			local hide = a == "hide"
			local lines = { MB.Said(hide, MB.All(hide)) }
			if not hide and MB.Always() then
				MB.SetAlways(false)
				lines[#lines + 1] = L["No longer hidden after every login."]
			end
			return lines
		end
		local lines = {}
		for _, b in ipairs(MB.Buttons()) do
			lines[#lines + 1] = "  " .. b.name .. ": " .. StateSaid(b)
		end
		if #lines == 0 then return { L["No addon has a minimap button Terminal can find."] } end
		table.insert(lines, 1, L["Minimap buttons (.minimap hide, .minimap show):"])
		return lines
	end,
})

----------------------------------------------------------------------
-- Hidden after every login (1.13.2): the setting minimapHide (.minimap hide always, .set minimapHide on, the settings
-- rows). Each login, a few passes of "hide all" once addons have made their buttons (some make theirs seconds after
-- login), and LibDBIcon's own word when it makes one later (its LibDBIcon_IconCreated callback). Quiet: nothing said.
-- Another addon's button (no setting of its own Terminal can reach, GlowingBars') is hidden again by each pass;
-- LibDBIcon's and OneForAll's stay hidden by their own settings anyway. .minimap show turns it off.
----------------------------------------------------------------------

MB.LOGIN_PASSES = { 2, 8, 20 } -- (seconds after login)
local lastAlways -- (the setting as last seen: turned on from the options, the buttons hidden then too)

function MB.Always()
	local T = ns.Theme
	return T and T.Get and T.Get().minimapHide == true or false
end
function MB.SetAlways(on)
	local T = ns.Theme
	if T and T.Set then T.Set("minimapHide", on and "on" or "off", true) end
	if on then MB.Hook() end -- (turned on after login: LibDBIcon's later buttons too; review 1.13.13)
	lastAlways = on and true or false
	-- (quiet: no new look to draw; the options panel's checkbox all the same)
	if ns.Options and ns.Options.Refresh then pcall(ns.Options.Refresh) end
end

-- (in a fight other addons' frames aren't hidden from here: after it; review 1.13.13)
local afterFight = CreateFrame("Frame")
afterFight:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_REGEN_ENABLED")
	MB.Pass()
end)
--- One quiet pass: every shown button hidden, while the setting is on (after a fight, in one).
function MB.Pass()
	if not MB.Always() then return 0 end
	if InCombatLockdown and InCombatLockdown() then
		pcall(afterFight.RegisterEvent, afterFight, "PLAYER_REGEN_ENABLED")
		return 0
	end
	local n = MB.All(true)
	if n > 0 then ns:Trace(("minimap: %d buttons hidden (minimapHide)"):format(n)) end
	return n
end

local passQueued = false
local function PassSoon()
	if passQueued then return end
	passQueued = true
	C_Timer.After(0.5, function() passQueued = false; MB.Pass() end)
end

local hooked -- (LibDBIcon's callback, registered once)
function MB.ForgetHook() hooked = nil end -- (tests)
--- LibDBIcon's "a button was made" callback, once: the setting on, it's hidden too.
function MB.Hook()
	local lib = MB.Lib()
	if lib and not hooked and type(lib.RegisterCallback) == "function" then
		hooked = true
		pcall(lib.RegisterCallback, MB, "LibDBIcon_IconCreated", function() if MB.Always() then PassSoon() end end)
	end
end
function MB.AtLogin()
	lastAlways = MB.Always()
	for _, s in ipairs(MB.LOGIN_PASSES) do C_Timer.After(s, MB.Pass) end
	MB.Hook()
end
--- A setting changed (Theme.lua's T.Changed): minimapHide turned on from the options or .set hides them now, as
--- ".minimap hide always" does (review 1.13.13: it waited for the next login).
function MB.SettingChanged()
	local now = MB.Always()
	if now and lastAlways == false then MB.Hook() MB.Pass() end
	if lastAlways ~= nil then lastAlways = now end
end
local loginFrame = CreateFrame("Frame")
loginFrame:RegisterEvent("PLAYER_LOGIN")
loginFrame:SetScript("OnEvent", function() MB.AtLogin() end)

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

-- (a search question, docs/QUESTIONS.md 4.1: @minimap is its answer and its Alt+`; the row that hides or shows them all
-- leads it, as "quests to drop"'s "Drop all N" does: QuestDrop.lua)
function MB.Line() return "@minimap " end
MB.ToAdvanced = MB.Line

local function Want(q) return q and (q.hide and true or (q.show and false)) end
local function Acting(rows, want)
	local n = 0
	for _, e in ipairs(rows) do
		local b = type(e) == "table" and rawget(e, "button")
		if b and MB.Acts(b, want) then n = n + 1 end
	end
	return n
end

local AllRow
AllRow = function(want, n)
	return {
		name = want and L["Hide all %d minimap buttons"]:format(n) or L["Show all %d hidden minimap buttons"]:format(n),
		kind = "minimapall", kindLabel = L["Minimap button"], raw = true, lead = true, staysOpen = true,
		icon = "Interface\\Icons\\Spell_Nature_Invisibilty", _pos = ns.UI and ns.UI.NO_POS or {},
		actionVerb = want and L["hide them"] or L["show them"],
		detail = want and L["each by its addon's own setting where it has one"] or "",
		activate = function()
			ns:Print(MB.Said(want, MB.All(want)))
			Redo()
		end,
		-- (a filter after the question left some: still all of them, hidden or shown by MB.All)
		replan = function(kept)
			local m = Acting(kept, want)
			return m >= 2 and AllRow(want, m) or nil
		end,
	}
end
--- "Hide all N" (or "Show all N") on top, when two or more would change; one alone: its own row's Enter.
function MB.Lead(q, rows)
	local want = Want(q)
	if want == nil then return nil end
	local n = Acting(rows, want)
	if n < 2 then return nil end
	local top = AllRow(want, n)
	top._score = 2e6
	return { top }
end
function MB.Footer(q, rows)
	local shown, hidden = 0, 0
	for _, e in ipairs(rows or {}) do
		local b = type(e) == "table" and rawget(e, "button")
		if b then if b.shown then shown = shown + 1 else hidden = hidden + 1 end end
	end
	local want = Want(q)
	local nothing = want ~= nil and Acting(rows or {}, want) == 0 and MB.Said(want, 0) or nil
	return ns.Join(SEP, L["Minimap buttons"], L["%d shown, %d hidden"]:format(shown, hidden), nothing)
end
function MB.None() return { ns.NoteRow(L["No addon has a minimap button Terminal can find."]) } end
