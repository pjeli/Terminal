local ns = select(2, ...)
local L = ns.L
local I = ns.Integrations
local OA = ns.OneForAll

-- @leyline: where the Skyborne draw their racial's power (1.10.2, the player's pick from the 2026-12-01 addon survey;
-- @skyborne until 1.10.7, the player: "@leyline instead, more direct and correct": @skyborne still reaches it).
-- The High Order (the Alliance's Skyborne) read Ley Lines (Read Leyline: health and mana regeneration, an hour near
-- one); the Windshapers (the Horde's) feel Elemental Convergences (Skysight: movement speed, an hour near one). The
-- spots are OneForAll's (its Data/SkyborneSpots.lua: tr0tsky's "Skyborne Leyline & Convergence Marker", MIT, and the
-- spots Wowhead lists, with its own corrections), read while it's installed, never copied: { mapID, x, y } in percent.
-- Your faction's kind, as OneForAll's map shows them; both when the game doesn't say your faction. Enter opens the map
-- on the spot with its pin, Shift+Enter only pins it; the racial's text is the game's (its spell), and whether its
-- blessing is on you, and for how long, the game's too (your aura).
--   "nearest leyline", "leylines in ashenvale", "where are the convergences", "skyborne spots"   (SK.Question)

local SK = {}
OA.Skyborne = SK
ns.Skyborne = SK
local Lower, Num, Str, Safe = ns.Lower, ns.Num, ns.Str, ns.Safe
local SEP = ns.DETAIL_SEP

-- the two kinds: OneForAll's key, the faction whose Skyborne use them, the racial, its blessing when one was near (an
-- hour) and when none was (a short one): the client's spells (SpellName 1259705 "Read Leyline", 1259691 "Energized";
-- 1259686 "Skysight", 1270893 "Elemental Blessing")
SK.KINDS = {
	ley = { side = "A", label = L["Ley Line"], spell = 1259705, found = 1259691, short = 1270842,
		icon = "Interface\\Icons\\Spell_Arcane_Arcane04", words = "ley line leyline leylines lines high order alliance skyborne" },
	conv = { side = "H", label = L["Elemental Convergence"], spell = 1259686, found = 1270893, short = 1259688,
		icon = "Interface\\Icons\\Spell_Nature_EarthElemental_Totem", words = "elemental convergence convergences windshaper windshapers horde skyborne" },
}

--- Its spots, checked: { { kind = "ley" | "conv", ui, x, y } }, or nil.
function SK.Spots()
	return OA.Part("skyborne", "SKYBORNE_SPOTS", L["Its Ley Lines and Convergences (@leyline) are unavailable."], function(raw)
		local out = {}
		for kind in pairs(SK.KINDS) do
			for _, p in ipairs(type(raw[kind]) == "table" and raw[kind] or {}) do
				local ui, x, y = type(p) == "table" and Num(p[1]), type(p) == "table" and Num(p[2]), type(p) == "table" and Num(p[3])
				if ui and x and y then out[#out + 1] = { kind = kind, ui = ui, x = x, y = y } end
			end
		end
		if #out == 0 then return nil, "OneForAll.SKYBORNE_SPOTS: no spot in the shape expected" end
		table.sort(out, function(a, b)
			if a.kind ~= b.kind then return a.kind == "ley" end
			if a.ui ~= b.ui then return a.ui < b.ui end
			if a.x ~= b.x then return a.x < b.x end
			return a.y < b.y
		end)
		return out
	end, true)
end

--- The kinds for you: your faction's ("ley" for the Alliance, "conv" for the Horde), both when it isn't known.
function SK.Mine()
	local side = OA.Side()
	if side == "A" then return { ley = true } end
	if side == "H" then return { conv = true } end
	return { ley = true, conv = true }
end

--- Are you Skyborne (the race whose racial these are)?
function SK.IsSkyborne()
	if not UnitRace then return false end
	local _, race = Safe(UnitRace, "player") -- (two values: never "x and f()", which keeps one)
	return Str(race) == "Skyborne"
end

--- Your blessing of a kind: the seconds left and whether a spot was near (the hour-long one), or nil when it's not on
--- you (or the game keeps it secret: in a fight).
function SK.Blessing(kind)
	local k = SK.KINDS[kind]
	local A = _G.C_UnitAuras
	if not (k and A and A.GetPlayerAuraBySpellID) then return nil end
	local now = GetTime and GetTime() or 0
	for _, id in ipairs({ k.found, k.short }) do
		local a = Safe(A.GetPlayerAuraBySpellID, id)
		if type(a) == "table" then
			local ends = Num(a.expirationTime)
			if ends and ends > now then return ends - now, id == k.found end
		end
	end
	return nil
end

--- The blessing as a line: "Energized: 42 min left" (the hour-long one's name when a spot was near), or nil when it's
--- not on you.
function SK.BlessingLine(kind)
	local left, found = SK.Blessing(kind)
	if not left then return nil end
	local k = SK.KINDS[kind]
	local name = ns.SpellName(found and k.found or k.short) or k.label
	local mins = math.max(1, math.floor(left / 60 + 0.5))
	return L["%s: %d min left"]:format(name, mins)
end

local function SpellText(id)
	local S = _G.C_Spell
	local f = (S and S.GetSpellDescription) or _G.GetSpellDescription
	local d = f and Str(Safe(f, id))
	return d ~= "" and d or nil
end

local function Tooltip(e, t)
	local k = SK.KINDS[e.skyKind]
	t:SetText(e.name, 1, 0.82, 0)
	if e.zone then t:AddLine(e.zone .. "  " .. ("%.1f, %.1f"):format(e.px, e.py), 1, 1, 1) end
	t:AddLine(k.side == "A" and L["The High Order's (Alliance Skyborne)"] or L["The Windshapers' (Horde Skyborne)"],
		k.side == "A" and 0.4 or 1, k.side == "A" and 0.6 or 0.4, k.side == "A" and 1 or 0.4)
	local spell = ns.SpellName(k.spell)
	local text = SpellText(k.spell)
	if spell then
		t:AddLine(" ")
		t:AddLine(spell, 1, 1, 1)
		if text then t:AddLine(text, 0.8, 0.8, 0.8, true) end
	end
	local on = SK.BlessingLine(e.skyKind)
	if on then t:AddLine(on, 0.4, 1, 0.4) end
	t:AddLine(L["Spots from OneForAll"], 0.5, 0.5, 0.5)
end

--- @leyline's rows: a spot each, of your faction's kind, by zone (the game's names: your client's language).
function SK.Rows()
	local out = {}
	local mine = SK.Mine()
	for _, s in ipairs(SK.Spots() or {}) do
		if mine[s.kind] then
			local k = SK.KINDS[s.kind]
			local zone = I.ZoneName and I.ZoneName(s.ui)
			local name = zone and L["%s: %s"]:format(k.label, zone) or k.label
			local row = {
				key = s.kind .. ":" .. s.ui .. ":" .. s.x .. ":" .. s.y, kind = "leyline", name = name, _lname = Lower(name),
				skyKind = s.kind, zone = zone, ui = s.ui, px = s.x, py = s.y, icon = k.icon,
				tooltip = Tooltip, generic = false, pinName = name,
				detail = "", -- (the zone is in its name, the spot in its tooltip; near you, how far: I.NearView)
				text = Lower(k.words .. " " .. L["skyborne"] .. " " .. k.label .. " " .. (zone or "") .. " " .. (zone or ""):gsub("'", "")),
			}
			if I.SpotXY then row.wcont, row.wx, row.wy = I.SpotXY(s.ui, { s.x, s.y }) end
			out[#out + 1] = I.SpotRow(row)
		end
	end
	table.sort(out, function(a, b)
		if (a.zone or "") ~= (b.zone or "") then return (a.zone or "") < (b.zone or "") end
		if a.px ~= b.px then return a.px < b.px end
		return a.py < b.py
	end)
	for i, e in ipairs(out) do e.order = i end
	return out
end

OA.AddSetup(function()
	if not SK.Spots() or ns.providers.leyline then return end
	-- (the kind's name as your faction's spots are: the Horde's are Elemental Convergences)
	local mine = SK.Mine()
	ns:RegisterProvider("leyline", {
		label = (mine.conv and not mine.ley) and L["Elemental Convergence"] or L["Ley Line"], color = "ffb058c8",
		aliases = { "leyline", "leylines", "convergence", "convergences", "ley", "skyborne" }, -- (@skyborne: its name until 1.10.7)
		namesOnly = true, -- (a search that doesn't name it: by the spots' names only, Scan.NameMode)
		lazy = true, collect = SK.Rows,
		-- (a blessing gained or run out: the tooltip and the footer say it, read when shown)
	})
end)
OA.AddStatus(function()
	local s = SK.Spots()
	return s and L["%d Ley Lines and Convergences (@leyline)"]:format(#s) or nil
end)

----------------------------------------------------------------------
-- "nearest leyline", "leylines in ashenvale", "where are the convergences", "skyborne spots"
----------------------------------------------------------------------

local NEAR = { nearest = true, closest = true, nearby = true, near = true }
local ASK = { i = true, im = true, ["do"] = true, the = true, a = true, an = true, to = true, where = true, are = true,
	is = true, what = true, which = true, show = true, list = true, me = true, of = true, ["for"] = true, ["in"] = true,
	at = true, can = true, find = true, all = true, my = true, there = true, any = true, here = true, spots = true,
	spot = true, places = true, locations = true, map = true, on = true, read = true, use = true, get = true }
local CUE = { leyline = "ley", leylines = "ley", convergence = "conv", convergences = "conv", skyborne = "any", conflux = "ley" }

--- The question: { kind ("ley", "conv" or nil: yours), words (a zone) }, or nil when the line isn't about them.
function SK.Question(text)
	if not ns.providers.leyline then return nil end
	local t = ns.QuestionText(text)
	if not t then return nil end
	local words = {}
	for w in t:gmatch("%S+") do words[#words + 1] = w end
	local q, about, skip = { words = {} }, false, {}
	for i, w in ipairs(words) do
		local c = CUE[w]
		-- ("ley lines" in two words)
		if w == "ley" and (words[i + 1] == "line" or words[i + 1] == "lines") then c = "ley"; skip[i + 1] = true end
		if w == "elemental" and (words[i + 1] == "convergence" or words[i + 1] == "convergences") then skip[i] = true end
		if c then
			about = true
			if c ~= "any" then q.kind = c end
		elseif NEAR[w] then -- (said: its line sorts by distance anyway)
		elseif not (skip[i] or ASK[w]) then q.words[#q.words + 1] = w end
	end
	if not about then return nil end
	-- other words: only those naming a spot's zone ("leylines in ashenvale"), else not this question
	if #q.words > 0 then
		local any = false
		for _, e in ipairs(ns:GetEntries(ns.providers.leyline)) do
			if OA.Has(e, q.words) then any = true break end
		end
		if not any then return nil end
	end
	return q
end

--- The question as Advanced syntax (its answer and its Alt+`): your faction's spots, the nearest first.
function SK.Line(q)
	q = q or {}
	local parts = { "@leyline" }
	for _, w in ipairs(q.words or {}) do parts[#parts + 1] = w end
	parts[#parts + 1] = "sort:distance"
	return table.concat(parts, " ") .. " "
end
SK.ToAdvanced = SK.Line

--- The footer: whose they are, and your blessing (or that only the Skyborne can draw on them).
function SK.Footer(q, rows)
	local mine = SK.Mine()
	local kind = (mine.ley and not mine.conv and "ley") or (mine.conv and not mine.ley and "conv") or nil
	local parts = { kind and (kind == "ley" and L["Ley Lines (the High Order's)"] or L["Elemental Convergences (the Windshapers')"])
		or L["Skyborne spots"] }
	if q and q.kind and kind and q.kind ~= kind then parts[#parts + 1] = L["the other faction's aren't listed"] end
	if kind then
		local on = SK.BlessingLine(kind)
		if on then parts[#parts + 1] = on
		elseif not SK.IsSkyborne() then parts[#parts + 1] = L["only the Skyborne can draw on them"] end
	end
	return table.concat(parts, SEP)
end

function SK.None() return { ns.NoteRow(L["OneForAll knows no Skyborne spot there"]) } end
