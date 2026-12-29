-- @bossability (1.16.6; Providers/Integrations/OneForAll/Bosses.lua's ns.BossAbilities): what the raid bosses cast, from
-- OneForAll's list, each with the game's own name and text; asked by the boss, the raid or the ability; a boss it has
-- nothing of is said; without OneForAll, or its table changed: none, said.
local T = ...
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local I, OA, L, BA = ns.Integrations, ns.OneForAll, ns.L, ns.BossAbilities

io.write("[oneforall: raid boss abilities]\n")
local back = T.KeepLists()
local was = { print = ns.Print, lib = rawget(_G, "OneForAll"), failed = I.failed, on = OA.on, spell = _G.C_Spell, easy = ns.db.easyMode, show = ns.ShowText }
local function Names(rows) local t = {} for i, e in ipairs(rows) do t[i] = tostring(e.name) end return table.concat(t, ", ") end
local ok, err = pcall(function()
	local said, shown = {}, nil
	ns.Print = function(_, m) said[#said + 1] = tostring(m) end
	local function Said(s) for _, m in ipairs(said) do if m:find(s, 1, true) then return true end end return false end
	local function Fresh()
		for _, id in ipairs({ "bossability" }) do
			ns.providers[id] = nil
			for i = #ns.providerOrder, 1, -1 do if ns.providerOrder[i] == id then table.remove(ns.providerOrder, i) end end
		end
		I.failed, OA.on = {}, nil
		OA.Forget(); BA.ForgetTexts()
		I._.SetupOneForAll()
		ns:AliasesChanged()
	end
	-- the game's: one spell with a text there, one whose text comes later, one it has no name of
	local TEXT, asked = { [18435] = "Inflicts 3675 Fire damage to enemies in a cone in front of the caster, then some more." }, {}
	local NAME = { [18435] = "Flame Breath", [18500] = "Wing Buffet", [1250381] = "Entangling Roots", [1258277] = "Putrid Strike", [1289132] = "Astral Influence" }
	_G.C_Spell = setmetatable({ GetSpellName = function(id) return NAME[id] end, GetSpellDescription = function(id) return TEXT[id] or "" end,
		GetSpellTexture = function() return nil end, GetSpellLink = function(id) return "|Hspell:" .. id .. "|h[x]|h" end,
		IsSpellDataCached = function(id) return TEXT[id] ~= nil end, RequestLoadSpellData = function(id) asked[id] = (asked[id] or 0) + 1 end },
		{ __index = was.spell })
	_G.OneForAll = {
		DUNGEONS = { { name = "Onyxia's Lair", bosses = { { name = "Onyxia", npcID = 10184 } } },
			{ name = "Hyjal Summit", bosses = { { name = "Bandalar", npcID = 1 }, { name = "Ancient of Decay", npcID = 2 }, { name = "Council of Thorns", npcID = 5 }, { name = "Sonya Darkhallow", npcID = 3 } } },
			{ name = "The Deadmines", bosses = { { name = "Edwin VanCleef", npcID = 639 } } } },
		BOSS_LEVELS = { [10184] = "63" }, BOSS_TYPES = { [10184] = "Dragonkin" },
		BOSS_ABILITIES = {
			["Onyxia's Lair"] = { Onyxia = { { 18435, "Flame Breath", "spell_fire_fire" }, { 18500, "Wing Buffet", "x" }, { 99, "Heated Ground", "y" }, { "bad" } } },
			["Hyjal Summit"] = { Bandalar = { { 1250381, "Entangling Roots", "z" } }, ["Ancient of Decay"] = { { 1258277, "Putrid Strike", "z" } },
				["Council of Thorns"] = { { 1289132, "Astral Influence", "z" } }, Broken = "moved" },
		},
	}
	Fresh()
	check(ns.providers.bossability and #ns:GetEntries(ns.providers.bossability) == 6, "its list: one row per ability in the shape expected")
	for _, easy in ipairs({ false, true }) do
		ns.db.easyMode = easy; UI:EasyChanged()
		local mode = easy and "Simple: " or "Advanced: "
		for _, s in ipairs({ "onyxia abilities", "what does onyxia do", "What does Onyxia cast?", "what abilities does onyxia have", "ony abilities",
			"abilities of onyxia", "onyxia mechanics", "onyxia boss spell" }) do
			local r = UI:SearchText(s)
			check(Names(r) == "Flame Breath, Wing Buffet, Heated Ground", mode .. s .. ": hers, in OneForAll's order: " .. Names(r))
		end
		check(Names(UI:SearchText("hyjal boss abilities")) == "Putrid Strike, Entangling Roots, Astral Influence", mode .. "a raid's: " .. Names(UI:SearchText("hyjal boss abilities")))
		check(#UI:SearchText("raid boss abilities") == 6, mode .. "every raid's")
		check(Names(UI:SearchText("ancient of decay mechanics")) == "Putrid Strike", mode .. "a boss with \"of\" in its name")
		local who = UI:SearchText("who casts flame breath")
		check(who[1] and who[1].name == "Flame Breath" and who[1].boss == "Onyxia", mode .. "who casts one: " .. Names(who))
		for _, s in ipairs({ "vancleef abilities", "what does edwin vancleef do", "sonya darkhallow abilities" }) do
			local r = UI:SearchText(s)
			check(#r == 1 and r[1].name:find("^OneForAll doesn't list what "), mode .. s .. ": one it has nothing of: said: " .. Names(r))
		end
	end
	ns.db.easyMode = false; UI:EasyChanged()
	for _, s in ipairs({ "thorns spell", "druid spells", "cat abilities", "fire spells", "what does ctrl 2 do", "what do i do", "what can i do", "onyxia",
		"onyxia loot", "what does onyxia drop", "my abilities", "who casts fishing", "old spells", "boss", "raid lockouts", "abilities" }) do
		check(BA.Question(s) == nil, s .. ": not a boss's abilities")
	end
	check(#UI:SearchText("@bossability boss:hyjal") == 3 and #UI:SearchText("@bossability boss:onyxia") == 3 and #UI:SearchText("@bossability boss:nobody") == 0, "boss: in Advanced mode")
	local foot = BA.Footer(BA.Question("onyxia abilities"))
	check(foot:find("Onyxia", 1, true) and foot:find("Dragonkin", 1, true) and foot:find("63", 1, true), "the footer: her level and type: " .. foot)

	-- a row: the game's text, short; asked for once when it isn't in, the list made again when it comes
	local r = UI:SearchText("onyxia abilities")
	check(r[1].detail:find("Inflicts 3675 Fire damage", 1, true) and #r[1].detail <= 75 and r[1].detail:find("...", 1, true), "the boss and what it does, cut at a word: " .. r[1].detail)
	check(r[2].detail == "Onyxia" and asked[18500] == 1, "no text yet: the boss alone, asked for once: " .. r[2].detail .. " " .. tostring(asked[18500]))
	TEXT[18500] = "Knocks enemies back."
	T.Fire("SPELL_DATA_LOAD_RESULT", 18500, true); FlushAll()
	r = UI:SearchText("onyxia abilities")
	check(r[2].detail:find("Knocks enemies back.", 1, true) and asked[18500] == 1, "it's in: said: " .. r[2].detail)
	check(r[3].name == "Heated Ground" and r[3].icon:find("Icons\\y", 1, true), "one the game has no name of: OneForAll's name and icon")
	local tip = { lines = {} }
	function tip:SetHyperlink() error("no such spell") end
	function tip:SetText(s) self.lines[#self.lines + 1] = s end
	tip.AddLine = tip.SetText
	r[1].tooltip(r[1], tip)
	local text = table.concat(tip.lines, "\n")
	check(text:find("then some more", 1, true) and text:find("Onyxia's Lair", 1, true) and text:find(L["Listed by OneForAll"], 1, true), "its tooltip: all of its text: " .. text)
	ns.ShowText = function(_, _, url) shown = url end
	r[1].activate(r[1])
	check(shown and shown:find("spell=18435", 1, true), "Enter: its Wowhead page: " .. tostring(shown))
	check(table.concat(ns.commands.integrations.run(""), "\n"):find(L["%d raid boss abilities (@bossability)"]:format(6), 1, true), ".integrations says it")

	-- its table changed: said; without OneForAll: none
	said = {}
	OneForAll.BOSS_ABILITIES = "moved"
	Fresh()
	check(Said(L["Its raid boss abilities (@bossability) are unavailable."]) and not ns.providers.bossability and BA.Question("onyxia abilities") == nil, "its table changed: said, no list")
	_G.OneForAll = nil
	Fresh()
	check(not ns.providers.bossability, "without OneForAll: none")
end)
_G.OneForAll, ns.Print, _G.C_Spell, ns.ShowText, ns.db.easyMode = was.lib, was.print, was.spell, was.show, was.easy
I.failed, OA.on = was.failed, was.on
OA.Forget(); BA.ForgetTexts()
back(); ns:AliasesChanged(); UI:EasyChanged(); UI:Hide(); FlushAll()
if not ok then check(false, "oneforall_bossabilities: " .. tostring(err)) end
