-- An addon reached for that isn't installed (0.50.2, the player's ask): @questie, @npc, @loot, @attune, their chains,
-- filters and plain words add a footer line saying which addon to install (Setup.lua's MissingHint, List.lua's
-- SetStatus); the footer grows a line for it and shrinks back.
local T = ...
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local I = ns.Integrations

io.write("[addon hint: Questie, AtlasLoot, Attune not installed]\n")
do
	local save = { questie = ns.providers.questie, npc = ns.providers.npc, loot = ns.providers.loot, attune = ns.providers.attune,
		mailbox = ns.providers.mailbox, easy = ns.db.easyMode, failed = I.failed.Attune }
	I.failed.Attune = nil -- (not installed: nothing failed)
	ns.providers.questie, ns.providers.npc, ns.providers.loot, ns.providers.attune, ns.providers.mailbox = nil, nil, nil, nil, nil
	ns:AliasesChanged()
	ns.db.easyMode = false
	I.ForgetHint()
	local function For(s)
		local a = I.MissingFor(s)
		if a and a.name == "AtlasLoot" and ns.LootLog.Question(s) then a = nil end
		return a and a.name or "none"
	end
	local cases = {
		{ "@questie seeking the blade", "Questie" }, { "@npc ratchet", "Questie" }, { "@vendor", "Questie" },
		{ "@loot thunderfury", "AtlasLoot" }, { "@atlasloot", "AtlasLoot" }, { "@attune", "Attune" }, { "@attunements", "Attune" },
		{ "seeking the blade > chain", "Questie" }, { "molten core > steps", "Attune" }, { "attunement to the core > attunement", "Attune" },
		{ "@quest reward:outlaw_sabre", "Questie" }, { "@item sells:linen", "Questie" },
		{ "copper ore", "none" }, { "thorium belt > mats", "none" },
		-- (Advanced mode's plain words are a search: no hint for them; review, 0.50.2)
		{ "molten core loot", "none" }, { "auto loot", "none" }, { "how do i get into molten core", "none" }, { "my attunements", "none" },
		{ "quest chain for the missing diplomat", "none" }, { "innkeeper", "none" },
	}
	for _, c in ipairs(cases) do
		check(For(c[1]) == c[2], c[1] .. ": " .. c[2] .. " (" .. For(c[1]) .. ")")
	end
	ns.db.easyMode = true
	local simple = {
		{ "nearest innkeeper", "Questie" }, { "enchanting trainer", "Questie" }, { "linen cloth", "none" },
		{ "molten core loot", "AtlasLoot" }, { "loot from brd", "AtlasLoot" }, { "dungeon loot", "AtlasLoot" },
		{ "what did i loot", "none" }, { "auto loot", "none" }, { "loot window", "none" },
		{ "quest chain for the missing diplomat", "Questie" }, { "how do i get into molten core", "Attune" },
		{ "what quest needs wool cloth", "Questie" }, { "what is in my bank", "none" }, { "warlock quests", "none" },
		{ "how do i get into stormwind", "none" }, { "mc attunement", "Attune" }, { "my attunements", "Attune" },
		{ "attunement to the core", "none" }, { "steps for molten core", "Attune" }, { "dance steps", "none" },
	}
	for _, c in ipairs(simple) do
		check(For(c[1]) == c[2], "Simple mode: " .. c[1] .. ": " .. c[2] .. " (" .. For(c[1]) .. ")")
	end
	ns.db.easyMode = false

	-- the footer: a line of its own, the frame one line taller; gone again for a line that doesn't need it
	I.ForgetHint()
	UI:Hide(); FlushAll()
	-- (a search that finds something: one that finds nothing has .report on that line, 0.67.11)
	UI:Open("hearthstone"); FlushAll()
	local base = UI.footerH
	check(not UI.footExtra:IsShown(), "nothing missing: no extra line")
	UI:Hide(); FlushAll()
	UI:Open("@attune"); FlushAll()
	local said = tostring(UI.footExtra:GetText())
	check(UI.footExtra:IsShown() and said:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") == "Install Attune or OneForAll for this." -- (1.0.7: either makes @attune)
		and UI.footerH > base and not tostring(UI.status:GetText()):find("Install", 1, true),
		"@attune without Attune: the extra line says to install it, in few words: " .. said)
	-- (0.50.6, the player's screenshot: the line was above the status, in the font's yellow)
	check(not said:find("|cffffd200", 1, true), "not in a notice's gold: " .. said)
	check(UI.footExtra.lastPoint[5] < UI.status.lastPoint[5] and UI.status.lastPoint[5] < UI.footerH,
		"under the status line: " .. tostring(UI.footExtra.lastPoint[5]) .. " < " .. tostring(UI.status.lastPoint[5]))
	local colour
	UI.footExtra.SetTextColor = function(_, r, g, b) colour = { r, g, b } end
	UI:ApplyTheme()
	local dr, dg, db = ns.Theme.RGB(ns.Theme.Get().dim)
	check(colour and colour[1] == dr and colour[2] == dg and colour[3] == db, "in the footer's own dim colour")
	UI.footExtra.SetTextColor = nil
	UI:Hide(); FlushAll()
	UI:Open("hearthstone"); FlushAll()
	check(not UI.footExtra:IsShown() and UI.footerH == base, "then a search that needs nothing: the line goes, the footer as it was")
	-- (0.67.11) a search that found nothing: that line says where to report it
	UI:Hide(); FlushAll()
	UI:Open("zzqqxxww"); FlushAll()
	check(UI.footExtra:IsShown() and tostring(UI.footExtra:GetText()):find(".report", 1, true),
		"found nothing: the extra line points to .report: " .. tostring(UI.footExtra:GetText()))
	UI:Hide(); FlushAll()

	-- (1.14.1) every addon that would do is named, and one that's installed all the same is said to be unusable, not to be
	-- installed again
	do
		local QD, OA = ns.QuestieData, ns.OneForAll
		local was = { refused = QD.Refused, questie = QD.HasQuestie, lib = QD.Lib, loaded = OA.Loaded, core = _G.C_AddOns }
		local Lists = T.KeepLists()
		for _, k in ipairs({ "crate", "leyline", "bossability", "bis", "enchant", "transport", "book", "itemset" }) do
			ns.providers[k] = nil
			for i = #ns.providerOrder, 1, -1 do if ns.providerOrder[i] == k then table.remove(ns.providerOrder, i) end end
		end
		ns:AliasesChanged()
		local pending = ns.LibraryBooks.Pending
		ns.LibraryBooks.Pending = function() return false end
		local core -- (AtlasLoot's addon loaded)
		_G.C_AddOns = setmetatable({ IsAddOnLoaded = function(n) return n == core end }, { __index = was.core })
		QD.Refused, QD.HasQuestie, QD.Lib = function() return nil end, function() return false end, function() return nil end
		OA.Loaded = function() return false end
		local function Hint(s)
			I.ForgetHint()
			return (tostring(I.MissingHint(s)):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
		end
		local function Is(s, want) local got = Hint(s) check(got == want, s .. ": " .. want .. " (" .. got .. ")") end
		Is("@npc hogger", "Install QuestieDB or Questie for this.")
		Is("@book", "Install OneForAll, QuestieDB or Questie for this.")
		Is("@crate", "Install OneForAll for this.")
		Is("@leyline", "Install OneForAll for this.")
		Is("@bis", "Install OneForAll or AtlasLoot for this.")
		Is("@enchant agility", "Install AtlasLoot or OneForAll for this.")
		Is("crates i can fill", "nil") -- (Advanced mode's words are a search)
		ns.db.easyMode = true
		for _, s in ipairs({ "waylaid crates", "crates i can fill", "cheapest crate for favor", "plan for 1000 favor", "nearest leyline",
			"leylines in ashenvale", "ley lines", "where are the convergences", "nearest boat", "zeppelin to orgrimmar", "boats", "hyjal boss abilities",
			"when does the next boat to auberdine leave" }) do Is(s, "Install OneForAll for this.") end
		Is("best in slot trinkets", "Install OneForAll or AtlasLoot for this.")
		Is("my bis", "Install OneForAll or AtlasLoot for this.")
		Is("what enchants are there for bracers", "Install AtlasLoot or OneForAll for this.")
		Is("enchant for my weapon", "Install AtlasLoot or OneForAll for this.")
		for _, s in ipairs({ "supply crate", "toy boat", "disenchant", "enchanted thorium", "best axe", "favor recipes" }) do Is(s, "nil") end
		Is("nearest zeppelin master", "Install QuestieDB or Questie for this.") -- (an NPC)
		-- "nearest boat" with no NPCs to look in: the row names OneForAll, not Questie
		_G.C_AddOns = was.core
		UI:Open("nearest boat"); FlushAll()
		local row = UI.Results()[1]
		check(row and row.name == "Install OneForAll for this.", "\"nearest boat\": its row names OneForAll: " .. tostring(row and row.name))
		UI:Hide(); FlushAll()
		UI:Open("nearest innkeeper"); FlushAll()
		row = UI.Results()[1]
		check(row and row.name:find("QuestieDB", 1, true), "\"nearest innkeeper\": still Questie's: " .. tostring(row and row.name))
		UI:Hide(); FlushAll()
		_G.C_AddOns = setmetatable({ IsAddOnLoaded = function(n) return n == core end }, { __index = was.core })
		-- installed, and unusable
		QD.Refused = function() return "contract 7" end
		Is("@npc hogger", "Terminal can't use your QuestieDB for this: .integrations says why.")
		Is("@book", "Terminal can't use your QuestieDB for this: install OneForAll.")
		OA.Loaded = function() return true end
		Is("@crate", "Terminal can't use your OneForAll for this: .integrations says why.")
		Is("@bis", "Terminal can't use your OneForAll for this: install AtlasLoot.")
		core = "AtlasLootClassic"
		Is("@bis", "Terminal can't use your OneForAll for this: .integrations says why.")
		OA.Loaded = function() return false end
		I.failed.Attune = { { what = "x" } }
		Is("@attune", "Terminal can't use your Attune for this: install OneForAll.")
		I.failed.Attune = nil
		QD.Refused, QD.HasQuestie, QD.Lib, OA.Loaded, _G.C_AddOns = was.refused, was.questie, was.lib, was.loaded, was.core
		ns.LibraryBooks.Pending = pending
		Lists()
		ns.db.easyMode = false
		I.ForgetHint()
	end

	-- your alts' things (0.50.6, the player): Syndicator or BagBrother, said only with neither
	do
		local St, B = ns.Stored, ns.Bags
		local sv = { api = St.SyndicatorAPI, bb = St.BrotherBags, bagnon = B.Bagnon }
		St.SyndicatorAPI, St.BrotherBags, B.Bagnon = function() return nil end, function() return nil end, function() return nil end
		for _, c in ipairs({ { "@stored linen", "Syndicator" }, { "@alts", "Syndicator" }, { "@bank", "Syndicator" },
			{ "linen on:bob", "Syndicator" }, { "linen in:bank", "Syndicator" }, { "linen in:guild", "Syndicator" },
			{ "linen in:bags", "none" }, { "linen", "none" } }) do
			check(For(c[1]) == c[2], c[1] .. ": " .. c[2] .. " (" .. For(c[1]) .. ")")
		end
		ns.db.easyMode = true
		check(For("bank") == "none", "Simple mode: \"bank\" is the banker, no hint")
		ns.db.easyMode = false
		I.ForgetHint()
		local said = tostring(I.MissingHint("@stored linen")):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
		check(said == "Install Syndicator or BagBrother for this.", "both named: " .. said)
		St.SyndicatorAPI = function() return {} end
		check(For("@stored") == "none", "Syndicator there: no hint")
		St.SyndicatorAPI, St.BrotherBags = sv.api, function() return { x = 1 } end
		check(For("@stored") == "none", "BagBrother's records there: no hint")
		St.BrotherBags, B.Bagnon = function() return nil end, function() return true end
		check(For("@stored") == "none", "Bagnon there (its records to come): no hint")
		St.SyndicatorAPI, St.BrotherBags, B.Bagnon = sv.api, sv.bb, sv.bagnon
		I.ForgetHint()
	end

	-- installed: no hint
	ns.providers.questie, ns.providers.npc, ns.providers.loot, ns.providers.mailbox = save.questie or {}, save.npc or {}, save.loot or {}, save.mailbox
	ns.providers.attune = save.attune or {}
	local alOn = I.loot.on
	I.loot.on = true -- (AtlasLoot's own: OneForAll's @loot alone is no AtlasLoot, 1.0.38)
	I.ForgetHint()
	check(For("@questie x") == "none" and For("@loot x") == "none" and For("@attune") == "none" and For("molten core loot") == "none",
		"with the addons: no hint")
	I.loot.on = alOn
	ns.providers.questie, ns.providers.npc, ns.providers.loot, ns.providers.attune, ns.providers.mailbox = save.questie, save.npc, save.loot, save.attune, save.mailbox
	ns:AliasesChanged()
	ns.db.easyMode = save.easy
	I.failed.Attune = save.failed
	I.ForgetHint()
end
