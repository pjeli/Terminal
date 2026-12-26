-- What your alts can craft (1.15.10): db.recipes' other characters as @altrecipe, and its questions.
local T = ...
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local AR, L = ns.AltRecipes, ns.L
local function Names(rows)
	local t = {}
	for i, e in ipairs(rows) do t[i] = tostring(e.name) .. " (" .. tostring(e.crafter) .. ")" end
	table.sort(t) -- (a tie's order isn't the point)
	return table.concat(t, " | ")
end
io.write("[what your alts can craft]\n")
do
	local me, guidWas = "Player-1-ME", _G.UnitGUID
	_G.UnitGUID = function() return me end
	local save = { recipes = ns.db.recipes, xp = ns.db.xpChars, easy = ns.db.easyMode }
	local own = { [197] = { name = "Tailoring", list = { { id = 9009, name = "Runed Robe", learned = true } } } }
	ns.db.recipes = { [me] = own,
		["Player-1-AAA"] = { [164] = { name = "Blacksmithing", skillLine = 164, fromList = true, list = {
			{ id = 9001, name = "Runed Belt", item = 77001, reagents = { { 2589, 4 } }, learned = true },
			{ id = 9002, name = "Runed Boots", item = 77002, learned = true }, { id = 9003, name = "Forgotten Belt", learned = false } } } },
		["Player-1-BBB"] = { ["spell:Smelting"] = { name = "Smelting", parent = "Mining", list = { { id = 9004, name = "Smelt Runes", learned = true } } },
			[164] = { name = "Blacksmithing", list = { { id = 9001, name = "Runed Belt", item = 77001, reagents = { { 2589, 4 } }, learned = true } } } },
		["Player-1-CCC"] = {} }
	ns.db.xpChars = { ["Player-1-AAA"] = { name = "Plamen Warr", level = 40 }, ["Player-1-BBB"] = { name = "Cai Te", level = 30 } }
	ns:Changed("altrecipe")
	local ok, err = pcall(function()
		ns.db.easyMode = false; UI:EasyChanged()
		check(Names(UI:SearchText("@altrecipe runed belt")) == "Runed Belt (Cai Te) | Runed Belt (Plamen Warr)", "each alt that knows it: " .. Names(UI:SearchText("@altrecipe runed belt")))
		check(Names(UI:SearchText("@altrecipe prof:mining")) == "Smelt Runes (Cai Te)", "prof: its profession, Smelting's is Mining's: " .. Names(UI:SearchText("@altrecipe prof:mining")))
		local plain = Names(UI:SearchText("runed belt"))
		check(not plain:find("Cai Te", 1, true), "a plain search is about this character: " .. plain)
		check(#UI:SearchText("@altrecipe") == 4, "none unlearned, none of yours: " .. Names(UI:SearchText("@altrecipe")))
		ns.db.easyMode = true; UI:EasyChanged()
		for _, q in ipairs({ "which alt can make runed belt", "which of my characters can craft a runed belt", "who can craft runed belt", "can any of my alts make runed belt",
			"which alt knows runed belt" }) do
			check(Names(UI:SearchText(q)) == "Runed Belt (Cai Te) | Runed Belt (Plamen Warr)", q .. ": " .. Names(UI:SearchText(q)))
		end
		-- (more than one word for making: 1.15.18)
		for _, q in ipairs({ "what recipes do my alts know", "what recipes can my alts craft", "which recipes can my alts make", "what recipes does my alt know",
			"list of recipes my alts can craft", "recipes known by my alts" }) do
			check(#UI:SearchText(q) == 4 and not UI:SearchText(q)[1].noActivate, q .. ": every one: " .. Names(UI:SearchText(q)))
		end
		for _, q in ipairs({ "which alts know how to craft runed belt", "who knows how to make runed belt", "which alt knows the recipe for runed belt", "which character can make runed belt" }) do
			check(Names(UI:SearchText(q)) == "Runed Belt (Cai Te) | Runed Belt (Plamen Warr)", q .. ": " .. Names(UI:SearchText(q)))
		end
		check(AR.Line(AR.Question("which alt can enchant bracer")) == "@altrecipe bracer " and AR.Line(AR.Question("which alt can make enchant bracer")) == "@altrecipe enchant bracer ",
			"an enchant's own word stays in its name")
		check(#UI:SearchText("what can my alts craft") == 4 and #UI:SearchText("my alts recipes") == 4, "what can my alts craft: every one")
		check(Names(UI:SearchText("what can cai te craft")) == "Runed Belt (Cai Te) | Smelt Runes (Cai Te)" and #UI:SearchText("what can plamen make") == 2,
			"one named: " .. Names(UI:SearchText("what can cai te craft")) .. " / " .. Names(UI:SearchText("what can plamen make")))
		for _, q in ipairs({ "what can i craft", "which alt has linen", "who can i invite", "who needs fortitude", "recipes i can learn now", "make leather", "my alts",
			"what can i craft for my alt", "what can i make for my alts", "create a character", "can my character make a macro", "who can make a group", "who can create a guild" }) do
			check(AR.Question(q) == nil, q .. ": not this question")
		end
		local res = UI:SearchText("which alt can make a flying carpet")
		check(#res == 1 and res[1].noActivate, "none: said: " .. Names(res))
		-- Enter: its mats
		local walked, was = nil, UI.WalkTo
		UI.WalkTo = function(_, text) walked = text end
		local e = UI:SearchText("which alt can make runed belt")[1]
		e.activate(e)
		UI.WalkTo = was
		check(walked == ns.Pipes.Phrase("Runed Belt", "mats") and not walked:find(">", 1, true) and e.staysOpen, "Enter: its mats: " .. tostring(walked))
		-- one you know too: said
		ns:Changed("recipes")
		check(AR.Footer({ words = { "runed", "robe" } }):find(L["you can craft it yourself"], 1, true) and not AR.Footer({ words = { "runed", "belt" } }):find(L["you can craft it yourself"], 1, true),
			"yours too: said in the footer: " .. AR.Footer({ words = { "runed", "robe" } }))
		-- no alt read yet
		ns.db.recipes = { [me] = own }
		ns:Changed("altrecipe")
		res = UI:SearchText("what can my alts craft")
		check(#res == 1 and res[1].noActivate and res[1].name:find(L["No alt's recipes known yet: open its professions once on each character"], 1, true) ~= nil,
			"none kept: what to do: " .. tostring(res[1] and res[1].name))
	end)
	check(ok, "ran: " .. tostring(err))
	_G.UnitGUID = guidWas
	ns:Changed("recipes")
	ns.db.recipes, ns.db.xpChars, ns.db.easyMode = save.recipes, save.xp, save.easy
	ns:Changed("altrecipe"); UI:EasyChanged()
	UI:Hide(); FlushAll()
end
