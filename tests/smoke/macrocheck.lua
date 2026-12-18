-- Broken macros (1.13.8, the player's pick): a /cast or /use line naming something you neither know nor have
-- (@macro is:broken, the row saying which line; "broken macros", "macros that don't work": Providers/Macros.lua).
local T = ...
local ns, check = T.ns, T.check
local MA, F, L = ns.Macros, ns.Filters, ns.L

io.write("[macrocheck: macros that cast or use what you don't have]\n")

-- the game as the tests have it: Fireball known (the harness's spellbook), a Hearthstone carried, a trinket worn
local MACROS = {
	{ "Good", "#showtooltip\n/cast [@mouseover,help] Fireball\n/use 13\n/use 0 3" },
	{ "Bad", "/cast Fireball\n/cast !Pyroblast(Rank 2)" },
	{ "Potion", "/use Hearthstone\n/use [combat] Minor Healing Potion" },
	{ "Seq", "/castsequence reset=3 Fireball, Frostbolt" },
	{ "Worn", "/use [mod:shift] Shiny Trinket" },
	{ "ById", "/use item:6948" },
}
local CARRIED = { Hearthstone = 1, [6948] = 1 }
local was = { num = _G.GetNumMacros, info = _G.GetMacroInfo, count = C_Item.GetItemCount, equipped = rawget(C_Item, "IsEquippedItem") }
_G.GetNumMacros = function() return #MACROS, 0 end
_G.GetMacroInfo = function(i) local m = MACROS[i] if m then return m[1], 1, m[2] end end
C_Item.GetItemCount = function(x) return CARRIED[x] or 0 end
C_Item.IsEquippedItem = function(x) return x == "Shiny Trinket" end

local function Rows()
	T.Fire("BAG_UPDATE_DELAYED")
	ns:Changed("macros")
	local out = {}
	for _, e in ipairs(ns:GetEntries(ns.providers.macros)) do out[e.name] = e end
	return out
end

local ok, err = pcall(function()
	do -- what each line names, judged
		local function Problems(body)
			local out = {}
			for _, p in ipairs(MA.Problems(body)) do out[#out + 1] = p[1] .. ":" .. p[2] end
			return table.concat(out, ",")
		end
		check(Problems(MACROS[1][2]) == "", "a spell you know, conditions, a slot, a bag and slot: fine")
		check(Problems(MACROS[2][2]) == "2:Pyroblast", "a spell you don't know, its ! and rank dropped: " .. Problems(MACROS[2][2]))
		check(Problems(MACROS[3][2]) == "2:Minor Healing Potion", "an item you don't carry: " .. Problems(MACROS[3][2]))
		check(Problems(MACROS[4][2]) == "1:Frostbolt", "a sequence: each named (reset= dropped): " .. Problems(MACROS[4][2]))
		check(Problems(MACROS[5][2]) == "" and Problems(MACROS[6][2]) == "", "an item worn; item:<id> carried")
		check(Problems("/say hello\n/run print(1)") == "", "other lines aren't judged")
		-- (review 1.13.13) conditions with commas in a list's command; an item name with a comma; item:<id> worn or a toy
		check(Problems("/castsequence [@focus,harm] reset=target Fireball, Fireball") == "", "a condition's comma isn't a name: "
			.. Problems("/castsequence [@focus,harm] reset=target Fireball, Fireball"))
		CARRIED["Thunderfury, Blessed Blade of the Windseeker"] = 1
		check(Problems("/use Thunderfury, Blessed Blade of the Windseeker") == "", "an item's name with a comma: one name")
		local names = ns.Spells.MacroSpellNames("/use Thunderfury, Blessed Blade of the Windseeker\n/castrandom [flyable,nomounted] A, B")
		check(names["thunderfury, blessed blade of the windseeker"] and names.a and names.b and not names["[flyable"],
			"the spells' reading: the same rule (Spells.lua, Keybinds.lua)")
		CARRIED["Thunderfury, Blessed Blade of the Windseeker"] = nil
		local toy = rawget(_G, "PlayerHasToy")
		_G.PlayerHasToy = function(id) return id == 54452 end
		C_Item.IsEquippedItem = function(x) return x == "Shiny Trinket" or x == 18832 end
		T.Fire("BAG_UPDATE_DELAYED")
		check(Problems("/use item:54452\n/use item:18832") == "", "item:<id>: a toy, a worn item")
		_G.PlayerHasToy = toy
		-- your pet's spells while it's out
		local sb, bank = C_SpellBook, rawget(Enum, "SpellBookSpellBank")
		_G.C_SpellBook = setmetatable({ HasPetSpells = function() return 1 end, GetSpellBookItemName = function(i, b) if i == 1 and b == 2 then return "Claw" end end }, { __index = sb })
		Enum.SpellBookSpellBank = { Player = 1, Pet = 2 }
		T.Fire("UNIT_PET", "player")
		check(Problems("/cast Claw") == "", "a pet's spell: fine while it's out")
		_G.C_SpellBook, Enum.SpellBookSpellBank = sb, bank
		T.Fire("UNIT_PET", "player")
		check(Problems("/cast Claw") == "1:Claw", "dismissed: said")
	end

	do -- the rows, is:broken
		local r = Rows()
		check(r.Bad.detail:find(L["line %d: %s isn't a spell you know or an item you have"]:format(2, "Pyroblast"), 1, true),
			"a broken macro's row says which line: " .. tostring(r.Bad.detail))
		check(r.Good.detail == ns.Detail(L["General"], "/cast [@mouseover,help] Fireball"), "a good one as before: " .. tostring(r.Good.detail))
		local f = F.Parse("is:broken")
		local broken = {}
		for _, name in ipairs({ "Good", "Bad", "Potion", "Seq", "Worn", "ById" }) do if F.Pass(r[name], { f }) then broken[#broken + 1] = name end end
		check(table.concat(broken, ",") == "Bad,Potion,Seq", "is:broken: " .. table.concat(broken, ","))
		local tip = { lines = {} }
		function tip:AddLine(s) self.lines[#self.lines + 1] = s end
		r.Potion.tipMore(r.Potion, tip)
		check(table.concat(tip.lines, "\n"):find("Minor Healing Potion", 1, true), "its tooltip says it too")
		CARRIED["Minor Healing Potion"] = 2
		r = Rows()
		check(not F.Pass(r.Potion, { f }), "picked up: no longer broken (judged again on a bag change)")
		CARRIED["Minor Healing Potion"] = nil
		T.Fire("BAG_UPDATE_DELAYED")
	end

	do -- the question
		local function Line(text) local q = MA.Question(text) return q and MA.Line(q) end
		check(Line("broken macros") == "@macro is:broken sort:list " and Line("macros that dont work") == "@macro is:broken sort:list "
			and Line("which macros are broken") == "@macro is:broken sort:list " and Line("macros that do not work") == "@macro is:broken sort:list ",
			"broken macros: " .. tostring(Line("broken macros")))
		check(MA.Question("macros") == nil and MA.Question("broken gear") == nil and MA.Question("heal macro broken sword") == nil, "not its own")
		check(MA.Question("macros that work") == nil and MA.Question("which macros work") == nil, "(review 1.13.13) macros that work aren't broken ones")
		check(ns.Questions.Ranked("broken macros")[1].a.id == "Macros", "the registry gives it the line")
		local res = T.UI:Search("@macro is:broken sort:list")
		local names = {}
		for _, e in ipairs(res) do if ns.Bar.Real(e) then names[#names + 1] = tostring(e.name) end end
		check(table.concat(names, ",") == "Bad,Potion,Seq", "the search: the broken ones in the macros' order: " .. table.concat(names, ","))
	end
end)

_G.GetNumMacros, _G.GetMacroInfo, C_Item.GetItemCount, C_Item.IsEquippedItem = was.num, was.info, was.count, was.equipped
T.Fire("BAG_UPDATE_DELAYED")
ns:Changed("macros")
check(ok, "macrocheck tests ran: " .. tostring(err))
