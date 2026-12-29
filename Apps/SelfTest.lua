local ns = select(2, ...)
local L = ns.L

-- .selftest: what Terminal takes for granted about this client, asked of the game itself (1.14.2; tabled in October until
-- the game was live). The tests run against stand-ins, so what only the client can tell stayed "unverified in game": the
-- shape a statistic comes in, a font file, a window's button, each list's own reading. It only reads: nothing is opened,
-- pressed, sent or changed. One check at a time, a moment apart, never in a fight. The answers go in the copy window, what
-- failed first, and .report carries the failures. Written in English like .report (the author reads it); names of people
-- are never in it (a list says how many rows it has, not which).

local SE = {}
ns.SelfTest = SE
SE.GAP = 0.03 -- (s between two checks: a list built is a frame's work)
SE.SLOW = 50 -- (ms: a list slower than this is said)
SE.AGAIN, SE.TRIES = 0.25, 40 -- (a check whose list is still being read is asked again, s apart, so many times in all)

local Safe, Str, Num = ns.Safe, ns.Str, ns.Num

--- A check answers true or false (nil: can't be told now, and why), a few words, and true when what it asks for is still
--- being read (a big list is made over several frames: @npc was told as 0 NPCs, a failure, 1.15.1): it's asked again.
SE.CHECKS = {}
local function Check(name, run) SE.CHECKS[#SE.CHECKS + 1] = { name = name, run = run } end

-- codes spelled out, so they can be read in the window
local function Raw(s) return (tostring(s):gsub("|", "||")) end
local function Entries(id)
	local p = ns.providers[id]
	return p and ns:GetEntries(p) or {}
end

Check("statistics: the game's counts read", function()
	local list, counted, bad = Entries("statistics"), 0, nil
	if #list == 0 then return false, "no statistics listed" end
	local ST = ns.Statistics
	for _, e in ipairs(list) do
		local v = ST.Value(e.key)
		if v then
			counted = counted + 1
			-- (a coin icon or a colour code ST.Plain doesn't know would be left in the text)
			if not bad and tostring(ST.Plain(v)):find("|", 1, true) then bad = Raw(v) end
		end
	end
	if bad then return false, "a code not understood: " .. bad end
	if counted == 0 then return nil, #list .. " listed, nothing counted yet" end
	return true, counted .. " of " .. #list .. " counted"
end)
Check("statistics: money", function()
	-- (Gold looted: the raw text, to see how this client writes coins)
	local raw = _G.GetStatistic and Str((Safe(_G.GetStatistic, 328)))
	if not raw or raw == "--" or raw == "0" then return nil, "no gold looted yet" end
	local plain = ns.Statistics.Plain(raw)
	return ns.Statistics.Parse(plain) ~= nil and not plain:find("|", 1, true), Raw(raw) .. " read as " .. Raw(plain)
end)
Check("your spells", function()
	local n = #Entries("spells")
	return n > 0, n .. " spells"
end)
Check("your pet's spells", function()
	local SB = C_SpellBook
	local n = SB and SB.HasPetSpells and Num((Safe(SB.HasPetSpells)))
	if not n or n == 0 then return nil, "no pet out" end
	local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Pet
	local name = bank and SB.GetSpellBookItemName and Str((Safe(SB.GetSpellBookItemName, 1, bank)))
	return name ~= nil, n .. " spells, the first " .. (name and "named" or "without a name")
end)
Check("quests: your log", function()
	local Q = C_QuestLog
	local n = Q and Q.GetNumQuestLogEntries and Num((Safe(Q.GetNumQuestLogEntries)))
	if not n then return false, "GetNumQuestLogEntries gave no number" end
	for i = 1, n do
		local q = Safe(Q.GetInfo, i)
		if type(q) == "table" and not q.isHeader and Num(q.questID) then
			local id = q.questID
			local xp = _G.GetQuestLogRewardXP and Num((Safe(_G.GetQuestLogRewardXP, id)))
			return Str(q.title) ~= nil, ("%d lines; a title %s, its experience %s, CanAbandonQuest %s"):format(n, Str(q.title) and "read" or "not read",
				xp and "read" or "not read", type(Q.CanAbandonQuest) == "function" and tostring((Safe(Q.CanAbandonQuest, id))) or "not on this client")
		end
	end
	return nil, "no quests in your log"
end)
Check("items: a worn item's stats and tooltip", function()
	for slot = 1, 18 do
		local link = Str((Safe(_G.GetInventoryItemLink, "player", slot)))
		if link then
			local get = (C_Item and C_Item.GetItemStats) or _G.GetItemStats
			local stats = get and Safe(get, link)
			local tip = C_TooltipInfo and C_TooltipInfo.GetInventoryItem and Safe(C_TooltipInfo.GetInventoryItem, "player", slot)
			local lines = type(tip) == "table" and type(tip.lines) == "table" and #tip.lines or 0
			return type(stats) == "table" and lines > 0, ("slot %d: stats %s, %d tooltip lines"):format(slot, type(stats) == "table" and "read" or "not read", lines)
		end
	end
	return nil, "nothing worn"
end)
Check("items: the game's names for the stats", function()
	local F, missing = ns.Filters, {}
	-- (these three have no name of the game's: read from tooltips, or no stat at all)
	local none = { weapondamage = true, expertise = true, weaponskill = true }
	for _, w in ipairs(F.STATS) do
		if not none[w] and #F.StatGameNames(w) == 0 then missing[#missing + 1] = w end
	end
	return #missing == 0, #missing == 0 and (#F.STATS - 3) .. " found" or "none for " .. table.concat(missing, ", ")
end)
Check("keys: bindings and action buttons", function()
	local act = _G.GetBindingAction and Str((Safe(_G.GetBindingAction, "ESCAPE")))
	local n = #(ns.Keybinds.Buttons() or {})
	return act ~= nil and n >= 12, ("GetBindingAction %s, %d action buttons"):format(act and "answers" or "doesn't answer", n)
end)
Check("map: where you are", function()
	local map = C_Map and C_Map.GetBestMapForUnit and Num((Safe(C_Map.GetBestMapForUnit, "player")))
	if not map then return nil, "no map here" end
	local at = Safe(C_Map.GetPlayerMapPosition, map, "player")
	if not at then return nil, "map " .. map .. " gives no place (a dungeon?)" end
	local here = ns.Integrations.Here and Safe(ns.Integrations.Here)
	return type(here) == "table", ("map %d, %s; zone name %s"):format(map, type(here) == "table" and "in yards" or "no yards",
		_G.GetRealZoneText and Str((Safe(_G.GetRealZoneText))) and "read" or "not read")
end)
Check("map: flight points", function()
	local nodes, n = ns.Integrations.Flights and Safe(ns.Integrations.Flights.MapNodes), 0
	for _ in pairs(type(nodes) == "table" and nodes or {}) do n = n + 1 end
	return n > 0, n .. " matched by place"
end)
Check("Legacy: rank, tree, a challenge", function()
	local LG = ns.Legacy
	local mf, T = C_MajorFactions, C_Traits
	local rank = mf and mf.GetCurrentRenownLevel and Num((Safe(mf.GetCurrentRenownLevel, LG.LEGACY_FACTION)))
	local config = T and (T.GetConfigIDByTreeID and Num((Safe(T.GetConfigIDByTreeID, LG.TREES[1]))) or T.GetConfigIDBySystemID and Num((Safe(T.GetConfigIDBySystemID, LG.TREE_SYSTEM))))
	local id = LG.CHALLENGES[1][1]
	local _, name = Safe(_G.GetAchievementInfo, id)
	-- (the perks a craft's profit counts, 1.16.1)
	local function Perk(key) local n, max = LG.Perk(key) return n and n .. "/" .. max or "not read" end
	return rank ~= nil and Str(name) ~= nil and LG.Perk("chef") ~= nil, ("rank %s, tree config %s, challenge %d %s, Master Chef %s, Bartering %s"):format(tostring(rank), config and "found" or "not found", id, Str(name) and "named" or "not known", Perk("chef"), Perk("barter"))
end)
Check("Legacy: the reward tracks", function()
	-- (what the game gives for each level Terminal knows, and what of it is listed: with nothing given, or given in a
	-- shape Terminal doesn't read, the lists are empty and nothing else says so)
	local LG, said, good = ns.Legacy, {}, true
	for _, t in ipairs({ { "Legacy", LG.LEGACY_TRACK, LG.LEGACY_FACTION, "legacyreward" }, { "PvP", LG.PVP_TRACK, LG.PVP_FACTION, "pvprank" } }) do
		local levels, given, first, seen, listed = 0, 0, nil, {}, 0
		for _, r in ipairs(LG.REWARDS) do
			if r[2] == t[2] and not seen[r[3]] then
				seen[r[3]] = true
				levels = levels + 1
				local got = LG.GameRewards(t[3], r[3])
				given = given + #(got or {})
				first = first or (got and got[1])
			end
		end
		for _, e in ipairs(Entries(t[4])) do if e.key ~= "rank" then listed = listed + 1 end end
		local has = {}
		for _, k in ipairs({ "renownRewardID", "name", "description", "toastDescription", "itemID", "icon" }) do
			if first and first[k] ~= nil then has[#has + 1] = k end
		end
		said[#said + 1] = ("%s: %d levels, %d rewards given%s, %d listed"):format(t[1], levels, given, first and " (" .. table.concat(has, ", ") .. ")" or "", listed)
		if listed == 0 then good = false end
	end
	return good, table.concat(said, "; "), LG.names.count + LG.pvpNames.count > 0 or nil
end)
Check("enchants: what they take", function()
	-- (how many the game itself answers for, and any none of the sources know; Chains.lua's P.SpellReagents, 1.15.4)
	local n, game, none = 0, 0, {}
	for _, e in ipairs(Entries("enchant")) do
		if e.spell then
			n = n + 1
			local got = Safe(ns.Professions.ReagentsOf, e.spell)
			if got and #got > 0 then game = game + 1 end
			if not ns.Pipes.Reagents(e) then none[#none + 1] = tostring(e.name) end
		end
	end
	local p = ns.providers.enchant
	if p and p.busy and Safe(p.busy, p) then return nil, "the enchants are still being read", true end
	if n == 0 then return nil, "no enchants listed (AtlasLoot or OneForAll has them)" end
	return #none == 0, ("%d, %d answered by the game, %d with none known%s"):format(n, game, #none, none[1] and (" (" .. table.concat(none, ", ", 1, math.min(3, #none)) .. ")") or "")
end)
Check("writs: how many each asks for", function()
	-- (the first Writ's quest: loaded from the server, so asked again while it's on its way)
	local WR = ns.Writs
	local id = WR.DATA[1][2]
	local n = WR.Need(id)
	if n then
		local money = ns.QuestTip.Money(id)
		return true, ("quest %d asks for %d; money said: %s"):format(id, n, tostring(money or "none"))
	end
	if C_QuestLog and C_QuestLog.RequestLoadQuestByID then Safe(C_QuestLog.RequestLoadQuestByID, id) end
	return false, "quest " .. id .. ": no objective from the game", true
end)
Check("looks: which you have", function()
	-- (what you wear is a look you have: none of it may be said to be new. 1.16.13, the game's answers never seen by a test)
	local LK, T = ns.Looks, _G.C_TransmogCollection
	if not LK.On() then return nil, "this client has no appearance collection to ask" end
	LK.Forget()
	local worn, asked, new = 0, 0, {}
	for _, slot in ipairs({ 1, 3, 5, 6, 7, 8, 9, 10, 15, 16, 17, 18 }) do
		local id = Safe(_G.GetInventoryItemID, "player", slot)
		if ns.Num(id) then
			worn = worn + 1
			if ns.Num((Safe(T.GetItemInfo, id))) then asked = asked + 1 end
			if LK.New(id) then new[#new + 1] = id end
		end
	end
	local yes, no, wait = 0, 0, 0
	for i, e in ipairs(Entries("loot")) do
		if i % 40 == 0 and e.itemID then
			local n = LK.New(e.itemID)
			if n then yes = yes + 1 elseif n == nil then wait = wait + 1 else no = no + 1 end
		end
	end
	ns.Filters.loading = nil
	if worn == 0 then return nil, "nothing worn to compare" end
	return asked > 0 and #new == 0, ("%d worn, %d with a look; said to be new: %s; loot sampled: %d new, %d not, %d waiting"):format(worn, asked,
		#new > 0 and table.concat(new, ", ") or "none", yes, no, wait)
end)
Check("rotations: every spell in the game", function()
	-- (ids from the client's files; the game must know each, by the same name on an English client. 1.16.16)
	local RO, gone, other, n, mine, known = ns.Rotations, {}, {}, 0, 0, 0
	for name in pairs(RO.SPELLS) do
		n = n + 1
		local said = ns.SpellName(RO.Spell(name).ids[1])
		if not said then gone[#gone + 1] = name elseif said ~= name and GetLocale():sub(1, 2) == "en" then other[#other + 1] = name .. " = " .. said end
	end
	local me = ns.ClassToken()
	for _, e in ipairs(Entries("rotation")) do
		if e.classFile == me then mine = mine + 1; known = known + (rawget(e, "known") and 1 or 0) end
	end
	return #gone == 0 and #other == 0 and mine > 0, ("%d spells; unknown to the game: %s; named otherwise: %s; your class: %d steps, you have %d"):format(n,
		#gone > 0 and table.concat(gone, ", ") or "none", #other > 0 and table.concat(other, ", ") or "none", mine, known)
end)
Check("fonts: each choice's file", function()
	local TH, missing = ns.Theme, {}
	SE.fs = SE.fs or CreateFrame("Frame"):CreateFontString()
	for _, id in ipairs(TH.FONT_ORDER) do
		local ok, set = pcall(SE.fs.SetFont, SE.fs, TH.FONTS[id], 12, "")
		if not ok or set == false then missing[#missing + 1] = id .. " (" .. tostring(TH.FONTS[id]) .. ")" end
	end
	return #missing == 0, #missing == 0 and #TH.FONT_ORDER .. " there" or "not there: " .. table.concat(missing, ", ")
end)
Check("QuestieDB", function()
	local QD = ns.QuestieData
	if QD.Refused() then return false, "refused: " .. tostring(QD.Refused()) end
	if not QD.DB() then return nil, "not installed (or not ready yet)" end
	local p, n = ns.providers.npc, #Entries("npc")
	if n == 0 and p and p.busy and Safe(p.busy, p) then return nil, "its NPCs are still being read", true end
	return n > 0, ("%s, %d NPCs, zone tables %s"):format(tostring(QD.Source()), n, QD.Zones() and "read" or "not read")
end)
Check("Terminal's window isn't protected", function()
	-- (a secure button anchored to it would make it so, and keys silently stop reaching the game)
	local f = ns.UI and ns.UI.frame
	if not (f and f.IsProtected) then return nil, "not made yet" end
	return not f:IsProtected(), f:IsProtected() and "it is: Enter can't press keys" or "fine"
end)
Check("sound: whether a track still plays", function()
	return type(C_Sound and C_Sound.IsPlaying) == "function", "C_Sound.IsPlaying (.wowamp goes by its own clock without it)"
end)

-- each list: read without an error, how many rows, how long; the button or key its rows' Enter needs is there
local function List(p)
	local most = 0 -- (ms: the longest of its readings, when it's asked again)
	return { name = "list @" .. tostring(p.aliases and p.aliases[1] or p.id), run = function()
		local clock = _G.debugprofilestop
		local t0 = clock and clock()
		local list = ns:GetEntries(p)
		local ms = math.max(most, t0 and clock() - t0 or 0)
		most = ms
		if p._warned then return false, "couldn't be read: " .. tostring(p._error or "?") end
		local nopress
		for i = 1, math.min(#list, 40) do
			local spec = list[i].secure
			-- (a macro built for its row is left alone: some count what they were built for)
			if type(spec) == "table" and not spec.macro and not spec.spell and (spec.binding or spec.buttons) and not ns.Secure.Resolve(spec, list[i]) then
				nopress = tostring(spec.binding or spec.buttons[1])
				break
			end
		end
		local busy = p.busy and Safe(p.busy, p)
		local said = #list .. " rows" .. (busy and ", still loading" or "") .. (ms >= SE.SLOW and (", %.0f ms"):format(ms) or "")
		if p.atlasLoot then -- (rows by Questie's name till the game sends its own; those neither names are left out)
			local I = ns.Integrations
			local n = I.LootWaiting and Safe(I.LootWaiting) or 0
			if n > 0 then said = ("%s, %d items waiting for the game's name (%d by Questie's meanwhile)"):format(said, n, I.LootLent()) end
		end
		if nopress then return false, said .. "; Enter has nothing to press (" .. nopress .. ")" end
		return true, said, busy and true or nil
	end }
end

--- Every check, the lists' after the game's.
function SE.All()
	local out = {}
	for _, c in ipairs(SE.CHECKS) do out[#out + 1] = c end
	for _, id in ipairs(ns.providerOrder) do out[#out + 1] = List(ns.providers[id]) end
	return out
end

--- One check's line: { name, ok (true, false, nil), said, waiting (still being read) }. An error inside it is a failure, with its text.
function SE.Run(c)
	local ran, ok, said, waiting = pcall(c.run)
	if not ran then ok, said = false, "error: " .. tostring(ok) end
	return { name = c.name, ok = ok, said = tostring(said or ""), waiting = ran and waiting or nil }
end

local function Line(r) return ("%s  %s: %s"):format(r.ok and "ok    " or r.ok == nil and "-     " or "FAILED", r.name, r.said) end

--- The results as lines: what failed first, then the rest as they ran.
function SE.Lines(res)
	local bad, skipped, rest = {}, 0, {}
	for _, r in ipairs(res) do
		if r.ok == false then bad[#bad + 1] = Line(r) else rest[#rest + 1] = Line(r) end
		if r.ok == nil then skipped = skipped + 1 end
	end
	local v, b = "?", "?"
	local ok, gv, gb = pcall(_G.GetBuildInfo)
	if ok then v, b = tostring(gv), tostring(gb) end
	local lines = { ("Terminal %s self-test · game %s (%s) · %s"):format(tostring(ns.version or "?"), v, b, tostring(ns.LOCALE or "?")),
		("%d checks: %d failed, %d couldn't be told now"):format(#res, #bad, skipped), "" }
	for _, l in ipairs(bad) do lines[#lines + 1] = l end
	if #bad > 0 then lines[#lines + 1] = "" end
	for _, l in ipairs(rest) do lines[#lines + 1] = l end
	return lines, #bad
end

--- What .report says of it: the last run's failures ({} when none was run).
function SE.ForReport()
	local last = SE.last
	if not last then return {} end
	local out = { ("Self-test this session: %d checks, %d failed"):format(#last.res, last.bad) }
	for _, r in ipairs(last.res) do if r.ok == false then out[#out + 1] = "  " .. r.name .. ": " .. r.said end end
	return out
end

function SE.Start()
	if SE.running then return { L["The self-test is still running."] } end
	if InCombatLockdown() then return { L["The self-test doesn't run in combat; try .selftest again after."] } end
	local checks, res, i, tries = SE.All(), {}, 0, 0
	SE.running = true
	local function Step()
		-- (a fight started: the rest once it's over)
		if InCombatLockdown() then return C_Timer.After(2, Step) end
		i = i + 1
		if checks[i] then
			res[i] = SE.Run(checks[i])
			if res[i].waiting and tries < SE.TRIES then
				tries, i = tries + 1, i - 1
				return C_Timer.After(SE.AGAIN, Step)
			end
			return C_Timer.After(SE.GAP, Step)
		end
		SE.running = nil
		local lines, bad = SE.Lines(res)
		SE.last = { res = res, bad = bad }
		ns:Trace(("selftest: %d checks, %d failed"):format(#res, bad))
		ns:Print(bad == 0 and L["Self-test: everything Terminal needs from the game is there (%d checks)."]:format(#res)
			or L["Self-test: %d of %d checks failed. They're in the window (Ctrl+C copies them), and .report adds them."]:format(bad, #res))
		if ns.ShowText then ns:ShowText(L["Terminal self-test"], lines) end
	end
	C_Timer.After(0, Step)
	return { L["Checking what Terminal needs from the game: a few seconds..."] }
end

ns:RegisterCommand("selftest", {
	desc = L["Check that the game gives Terminal what it needs: every list and window, for a problem report"],
	run = SE.Start,
})
