-- @leyline (1.10.2; @skyborne until 1.10.7, the player's pick from the 2026-12-01 addon survey; Providers/Integrations/OneForAll/Skyborne.lua):
-- OneForAll's Skyborne spots, your faction's kind (the High Order's Ley Lines, the Windshapers' Elemental Convergences),
-- on the map with Enter, the nearest first for "nearest leyline", the racial's blessing said in the footer; without
-- OneForAll, or its table changed: none, said.
local T = ...
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local I, OA, L = ns.Integrations, ns.OneForAll, ns.L
local SK = ns.Skyborne

local function Names(rows)
	local t = {}
	for i, e in ipairs(rows) do t[i] = tostring(e.name) end
	return table.concat(t, " | ")
end

io.write("[oneforall: Skyborne ley lines and convergences]\n")
do
	local KINDS = { "leyline" }
	local save = { providers = ns.providers, order = ns.providerOrder, print = ns.Print, lib = rawget(_G, "OneForAll"),
		here = I.Here, spot = I.SpotXY, zone = I.ZoneName, failed = I.failed, on = OA.on, side = _G.UnitFactionGroup,
		race = rawget(_G, "UnitRace"), auras = rawget(_G, "C_UnitAuras"), spellName = ns.SpellName, easy = ns.db.easyMode }
	local said = {}
	ns.Print = function(_, m) said[#said + 1] = m end
	local function Said(s) for _, m in ipairs(said) do if m:find(s, 1, true) then return m end end end
	local function Fresh()
		for _, id in ipairs(KINDS) do
			ns.providers[id] = nil
			for i = #ns.providerOrder, 1, -1 do if ns.providerOrder[i] == id then table.remove(ns.providerOrder, i) end end
		end
		I.failed, OA.on = {}, nil
		OA.Forget()
		I._.SetupOneForAll()
		ns:AliasesChanged()
	end
	local ok, err = pcall(function()
		ns.providers, ns.providerOrder = {}, {}
		for _, id in ipairs(save.order) do
			if id ~= "leyline" then ns.providers[id] = save.providers[id]; ns.providerOrder[#ns.providerOrder + 1] = id end
		end
		local side = "Alliance"
		_G.UnitFactionGroup = function() return side end
		I.ZoneName = function(ui) return ({ [1440] = "Ashenvale", [1437] = "Wetlands", [1413] = "The Barrens" })[ui] end
		I.SpotXY = function(ui, c) return ({ [1440] = 1, [1437] = 2, [1413] = 1 })[ui], c[1] * 10, c[2] * 10 end
		ns.SpellName = function(id) return ({ [1259705] = "Read Leyline", [1259691] = "Energized", [1270842] = "Energized" })[id] end
		_G.OneForAll = {
			SKYBORNE_SPOTS = {
				ley = { { 1440, 40, 50 }, { 1437, 50, 50 }, { 1440, 80, 20 }, { "bad", 1, 1 } },
				conv = { { 1413, 45, 15.7 } },
			},
		}
		Fresh()
		check(ns.providers.leyline and not Said(L["Its Ley Lines and Convergences (@leyline) are unavailable."])
			and ns.providers.leyline.label == L["Ley Line"] and ns:ResolveProvider("skyborne") == ns.providers.leyline and ns:ResolveProvider("leyline") == ns.providers.leyline,
			"its table as expected: @leyline (the Alliance's: \"Ley Line\", @skyborne still reaches it)")
		local rows = ns:GetEntries(ns.providers.leyline)
		check(#rows == 3 and rows[1].name == L["%s: %s"]:format(L["Ley Line"], "Ashenvale") and rows[1].skyKind == "ley" and rows[1].wcont == 1,
			"the Alliance: the Ley Lines only (the bad spot left out): " .. Names(rows))
		check(ns.Easy.Verbs(rows[1]) == ns.Easy.Verbs({ kind = "transport" }) and rows[1].secure ~= nil and rows[1].pinName,
			"Enter: the map on it, its pin (a spot's row)")
		-- (the player, 1.11.x: "allow @convergence as an alias to @leyline": typed whole, or its start)
		local UI = ns.UI
		for _, typed in ipairs({ "@convergence", "@convergences", "@conv", "@ley" }) do
			UI:Open(typed)
			local first = UI.Results()[1]
			check(first and first.kind == "leyline", typed .. ": the Ley Lines and Convergences: " .. tostring(first and first.kind))
			UI:Hide()
		end
		side = "Horde"
		ns:Changed("leyline")
		rows = ns:GetEntries(ns.providers.leyline)
		check(#rows == 1 and rows[1].skyKind == "conv" and rows[1].name:find("The Barrens", 1, true), "the Horde: the Convergences: " .. Names(rows))
		side = nil
		ns:Changed("leyline")
		check(#ns:GetEntries(ns.providers.leyline) == 4, "no faction known: both kinds")
		side = "Alliance"
		ns:Changed("leyline")

		-- the question
		local Q = SK.Question
		check(SK.Line(Q("nearest leyline")) == "@leyline sort:distance ", "nearest leyline: " .. SK.Line(Q("nearest leyline")))
		check(SK.Line(Q("where are the ley lines in ashenvale")) == "@leyline ashenvale sort:distance ", "ley lines in a zone, said in two words")
		check(Q("skyborne spots") and Q("elemental convergences").kind == "conv", "skyborne spots; elemental convergences")
		check(Q("leylines in durotar") == nil and Q("nearest boat") == nil and Q("line") == nil, "a zone with none, or not about them: not this question")
		I.Here = function() return { cont = 1, x = 790, y = 210 } end
		UI:Open("nearest leyline"); FlushAll()
		local r = UI.Results()
		check(r[1] and r[1].ui == 1440 and r[1].px == 80 and (r[1].detail or ""):find("yd", 1, true), "nearest leyline: the closest, how far: " .. Names(r))
		UI:Hide(); FlushAll()

		-- the footer: whose, the blessing on you, or that only the Skyborne draw on them
		_G.UnitRace = function() return "Human", "Human" end
		_G.C_UnitAuras = { GetPlayerAuraBySpellID = function() return nil end }
		local f = SK.Footer({}, rows)
		check(f:find(L["Ley Lines (the High Order's)"], 1, true) and f:find(L["only the Skyborne can draw on them"], 1, true), "not Skyborne: said: " .. f)
		_G.UnitRace = function() return "Skyborne", "Skyborne" end
		local now = GetTime()
		_G.C_UnitAuras = { GetPlayerAuraBySpellID = function(id) if id == 1259691 then return { expirationTime = now + 42 * 60 } end end }
		f = SK.Footer({}, rows)
		check(f:find(L["%s: %d min left"]:format("Energized", 42), 1, true) and not f:find(L["only the Skyborne can draw on them"], 1, true),
			"Skyborne, blessed: how long it lasts: " .. f)
		f = SK.Footer({ kind = "conv" }, rows)
		check(f:find(L["the other faction's aren't listed"], 1, true), "the other faction's asked for: said: " .. f)
		rows = ns:GetEntries(ns.providers.leyline)
		local tip = { lines = {} }
		function tip:SetText(s) self.lines[#self.lines + 1] = s end
		function tip:AddLine(s) self.lines[#self.lines + 1] = s end
		rows[1].tooltip(rows[1], tip)
		local text = table.concat(tip.lines, "\n")
		check(text:find("Read Leyline", 1, true) and text:find(L["The High Order's (Alliance Skyborne)"], 1, true) and text:find(L["Spots from OneForAll"], 1, true),
			"its tooltip: the zone, whose, the racial, the source: " .. text)
		local lines = table.concat(ns.commands.integrations.run(""), "\n")
		check(lines:find(L["%d Ley Lines and Convergences (@leyline)"]:format(4), 1, true), ".integrations: " .. lines)

		-- its table changed: said, none; without OneForAll: none
		said = {}
		OneForAll.SKYBORNE_SPOTS = "moved"
		Fresh()
		check(Said(L["Its Ley Lines and Convergences (@leyline) are unavailable."]) and not ns.providers.leyline and SK.Question("nearest leyline") == nil,
			"its table changed: said, no @leyline")
		_G.OneForAll = nil
		Fresh()
		check(not ns.providers.leyline, "without OneForAll: none")
	end)
	_G.OneForAll = save.lib
	ns.providers, ns.providerOrder = save.providers, save.order
	ns:AliasesChanged()
	ns.Print, I.Here, I.SpotXY, I.ZoneName, ns.SpellName = save.print, save.here, save.spot, save.zone, save.spellName
	I.failed, OA.on, _G.UnitFactionGroup, _G.UnitRace, _G.C_UnitAuras = save.failed, save.on, save.side, save.race, save.auras
	ns.db.easyMode = save.easy
	OA.Forget()
	UI:Hide(); FlushAll()
	if not ok then check(false, "oneforall_leyline: " .. tostring(err)) end
end
