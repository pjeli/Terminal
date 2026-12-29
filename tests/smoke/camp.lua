-- @camp (1.16.11, the player's pick from the 2026-12-29 addon survey): every camp feature, known or not, with what it
-- gives in the game's own words at your level; Enter on one you don't know: its blueprint's sources, or who teaches it;
-- "camp features", "which camp feature gives crit", "what does the fish bowl do" (Providers/Camping.lua).
local T = ...
local ns, check, UI, FlushAll = T.ns, T.check, T.UI, T.FlushAll
local CF, L, P = ns.CampFeatures, ns.L, ns.Professions

io.write("[camp: every camp feature and what it gives]\n")

local was = { index = P.NameIndex, desc = C_Spell.GetSpellDescription, after = C_Timer.After, easy = ns.db.easyMode, walk = UI.WalkTo,
	side = _G.UnitFactionGroup, item = C_Item.GetItemNameByID, loc = _G.GetLocale, spell = ns.SpellName, ask = C_Spell.RequestLoadSpellData }
local TEXT = { [1307392] = "Constructs a sharpening wheel that grants you and others sitting nearby 20 increased Strength, mutually exclusive with Strength of Earth Totem.\r\n\r\nRequires a Campfire nearby.",
	[1307175] = "Places an anvil, and provides all of the benefits of a Sharpening Wheel." }
local index = { ["camp chair"] = { r = { id = 1229517, name = "Camp Chair", learned = true }, profID = 393, pdata = { name = "Skinning", skillLine = 393, spell = "Skinning" } } }
P.NameIndex = function() return index end
C_Spell.GetSpellDescription = function(id) return TEXT[id] or "" end
C_Spell.RequestLoadSpellData = function() end
local later = {}
C_Timer.After = function(_, f) later[#later + 1] = f end

local function Rows()
	ns:Changed("camp")
	local out, list = {}, {}
	for _, e in ipairs(ns:GetEntries(ns.providers.camp)) do out[e.def.name] = e; list[#list + 1] = e end
	return out, list
end

do -- the rows
	CF.Forget()
	local r, list = Rows()
	check(#list == 38 and list[1].name == "Camp Chair" and list[1].known, "33 features and Cooking's five, yours first: " .. #list)
	check(list[2].def.tier == nil and r["Loom"].order > r["Fish Bowl"].order, "then the campfires and the first tiers, what gives the buffs")
	check(r["Sharpening Wheel"].detail:find("+20 " .. L["Strength"], 1, true) == 1, "how much at your level, from the game's text: " .. r["Sharpening Wheel"].detail)
	check(r["Anvil"].detail:find("+20 " .. L["Strength"] .. ", " .. L["for recipes that need it"], 1, true) == 1, "the second tier gives the first's too: " .. r["Anvil"].detail)
	check(r["Mana Well"].detail:find(L["Mana regeneration"], 1, true) == 1, "no text yet: what, without how much: " .. r["Mana Well"].detail)
	check(r["Tanning Rack"].detail:find("(125)", 1, true) and r["Repair Bot"].detail:find(L["Reagent vendor and repairs"], 1, true) == 1,
		"the skill its blueprint needs, from the client; the Repair Bot's own: " .. r["Tanning Rack"].detail .. " / " .. r["Repair Bot"].detail)
	check(CF.watcher ~= nil and #later == 0, "the game's texts still to come: waited for, nothing made again meanwhile")
	TEXT[1307259] = "Places a mana well that restores 12 mana every 5 seconds."
	CF.watcher.scripts.OnEvent(CF.watcher, "SPELL_DATA_LOAD_RESULT", 5, true)
	check(#later == 0, "another spell's data: not ours")
	CF.watcher.scripts.OnEvent(CF.watcher, "SPELL_DATA_LOAD_RESULT", 1307259, true)
	check(#later == 1, "one of them in: the list made again a moment later")
	later[1]()
	local well
	for _, e in ipairs(ns:GetEntries(ns.providers.camp)) do if e.def.name == "Mana Well" then well = e end end
	check(well.detail:find("+12 " .. L["Mana regeneration"], 1, true) == 1, "...with how much: " .. well.detail)
end

do -- the tooltip: the game's words, and where it's learned
	local r = Rows()
	local function Tip(e)
		local tip = { lines = {} }
		function tip:SetText(s) self.lines[1] = s end
		function tip:AddLine(s) self.lines[#self.lines + 1] = tostring(s) end
		e.tooltip(e, tip)
		return table.concat(tip.lines, "\n")
	end
	C_Item.GetItemNameByID = function(id) return id == 273086 and "Blueprint: Anvil" or nil end
	local anvil, wheel, chair = Tip(r["Anvil"]), Tip(r["Sharpening Wheel"]), Tip(r["Camp Chair"])
	check(anvil:find("all of the benefits of a Sharpening Wheel", 1, true) and anvil:find(L["Not known yet: taught by %s"]:format("Blueprint: Anvil"), 1, true),
		"its text and its blueprint: " .. anvil)
	check(wheel:find("mutually exclusive with Strength of Earth Totem", 1, true) and wheel:find("\nRequires a Campfire", 1, true)
		and wheel:find(L["Not known yet: taught by %s trainers"]:format(r["Sharpening Wheel"].profSaid), 1, true), "a first tier: its trainers: " .. wheel)
	check(not chair:find("Not known yet", 1, true), "one you know: nothing to learn")
end

do -- Enter on one you don't know
	local r = Rows()
	local walked
	UI.WalkTo = function(_, line) walked = line end
	ns.db.easyMode = true
	r["Anvil"].activate(r["Anvil"])
	check(walked == "where to get Blueprint: Anvil", "its blueprint's sources: " .. tostring(walked))
	local show = ns.Bags.ShowItem
	ns.Bags.ShowItem = function() return true end -- (one in your bags: they may be closed, and nothing opens them here)
	walked = nil
	r["Anvil"].activate(r["Anvil"])
	ns.Bags.ShowItem = show
	check(walked == "where to get Blueprint: Anvil" and r["Anvil"].secondarySecure and r["Anvil"].secondarySecure.macro(r["Anvil"]), "carried: the same; Shift+Enter the game's press")
	r["Fish Bowl"].activate(r["Fish Bowl"])
	check(walked == "where to learn " .. ns.Lower(r["Fish Bowl"].profSaid), "a first tier: who teaches the profession: " .. tostring(walked))
	local a, b = ns.Easy.Verbs(r["Anvil"])
	local c = ns.Easy.Verbs(r["Fish Bowl"])
	local d, e = ns.Easy.Verbs(r["Camp Chair"])
	check(a == L["where to get it"] and b == L["link in chat"] and c == L["who teaches it"] and d == L["show recipe"] and e == L["make / use"], "the verbs say so: " .. table.concat({ tostring(a), tostring(b), tostring(c), tostring(d), tostring(e) }, " / "))
end

do -- your side's banner; another language: its recipe's name, known by its recipe's id
	_G.UnitFactionGroup = function() return "Alliance" end
	local ally = Rows()["Faction Banner"].featureItem
	_G.UnitFactionGroup = function() return "Horde" end
	check(ally == 279973 and Rows()["Faction Banner"].featureItem == 279972, "your side's Faction Banner")
	_G.GetLocale = function() return "deDE" end
	ns.SpellName = function(id) return id == 1229517 and "Campingstuhl" or nil end
	index = { ["campingstuhl"] = { r = { id = 1229517, name = "Campingstuhl", learned = true }, profID = 393, pdata = { name = "Skinning", skillLine = 393, spell = "Skinning" } } }
	local e = Rows()["Camp Chair"]
	check(e.known and e.name == "Campingstuhl" and ns.Camp.IsCamp({ id = 1229517, name = "Campingstuhl" }) and not ns.Camp.IsCamp({ id = 5, name = "Lederhose" }),
		"in German: known by its recipe's id, said in German: " .. e.name)
	_G.GetLocale, ns.SpellName, _G.UnitFactionGroup = was.loc, was.spell, was.side
	index = { ["camp chair"] = { r = { id = 1229517, name = "Camp Chair", learned = true }, profID = 393, pdata = { name = "Skinning", skillLine = 393, spell = "Skinning" } } }
end

do -- the questions, in both modes
	Rows()
	local function Names(line)
		UI.lastScan = nil
		local out = {}
		for i, e in ipairs(UI:Search(line)) do if i <= 4 then out[#out + 1] = e.name end end
		return table.concat(out, ", ")
	end
	for _, easy in ipairs({ true, false }) do
		ns.db.easyMode = easy
		check(Names("which camp feature gives crit") == "Camp Chair, Field Guide, Trapper's Workbench", "by what it gives: " .. Names("which camp feature gives crit"))
		check(Names("what does the fish bowl do") == "Fish Bowl" and Names("camp chair") == "Camp Chair" and Names("what do trappers workbenches do") ~= "Fish Bowl", "by name: " .. Names("camp chair"))
		check(Names("my camp features") == "Camp Chair" and Names("camp features i dont know"):find("Camp Chair", 1, true) == nil, "yours, and not yours: " .. Names("my camp features"))
		check(Names("camp features"):find("Camp Chair, Basic Campfire", 1, true) == 1, "all of them: " .. Names("camp features"))
		check(Names("@camp"):find("Camp Chair, Basic Campfire", 1, true) == 1, "@camp alone: the same order: " .. Names("@camp"))
		check(Names("which camp feature gives strength"):find("Sharpening Wheel", 1, true) and Names("camp features that give mana"):find("Mana Well", 1, true), "a stat's own word: "
			.. Names("which camp feature gives strength") .. " / " .. Names("camp features that give mana"))
		check(Names("camp strength") == Names("which camp feature gives strength") and Names("camp crit") == Names("which camp feature gives crit"), "said short: " .. Names("camp strength"))
		check(Names("who teaches fish bowl") == "Fish Bowl" and Names("how do i learn the fish bowl") == "Fish Bowl" and Names("where to learn camp chair") == "Camp Chair", "how one is learned: "
			.. Names("who teaches fish bowl"))
		local three = CF.Line(CF.Question("tier 3 camp features"))
		check(three == '@camp "tier 3" sort:list ' and Names("tier 3 camp features") ~= "" and not Names("tier 3 camp features"):find("Camp Chair", 1, true), "by tier: " .. Names("tier 3 camp features"))
		check(CF.Line(CF.Question("what camp features can i learn")) == "@camp is:unknown sort:list ", "still to learn")
	end
	check(CF.Question("anvil") == nil and CF.Question("nearest anvil") == nil and CF.Question("loom") == nil and CF.Question("camp taurajo") == nil and CF.Question("camp narache") == nil and CF.Question("base camp") == nil
		and CF.Question("camp features in winterspring") == nil, "an anvil, a loom and a place aren't theirs")
	-- a search that isn't about camping: by their names as they are, not by what they give
	ns.db.easyMode = false
	local function Finds(line, name) return (", " .. Names(line) .. ","):find(", " .. name .. ",", 1, true) ~= nil end
	check(Finds("toxin study", "Toxin Study") and not Finds("party", "Plague Doctor's Laboratory") and not Finds("poultices", "Plague Doctor's Laboratory"),
		"no letters scattered through a name, no word of what it gives")
	check(not Finds("poultices|type:zorb", "Plague Doctor's Laboratory") and Finds("toxin|type:zorb", "Toxin Study")
		and Finds("@camp poultices|type:zorb", "Plague Doctor's Laboratory"), "...nor by a word inside a filter, unless @camp is named")
	index = {}
	Rows()
	check(#UI:Search("@camp is:known") == 0 and CF.None({ mine = true })[1].name:find("20", 1, true), "none known: where the first is learned")
end

P.NameIndex, C_Spell.GetSpellDescription, C_Timer.After, ns.db.easyMode, UI.WalkTo = was.index, was.desc, was.after, was.easy, was.walk
C_Item.GetItemNameByID, C_Spell.RequestLoadSpellData = was.item, was.ask
CF.Forget()
ns:Changed("camp")
UI.lastScan = nil
FlushAll()
