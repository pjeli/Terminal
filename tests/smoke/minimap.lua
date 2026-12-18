-- @minimap (1.10.5, the player: "a 'hide all minimap buttons' query that will go through each minimap button and hide
-- them; preferably by their add-on options so they don't show up again"; Providers/MinimapButtons.lua): LibDBIcon's
-- buttons hidden by their addon's own saved setting (db.hide), OneForAll's by its own (mmHide), any other addon's for
-- the session (said so); Blizzard's and map pins never touched; .minimap hide|show|list; the question's first row.
local T = ...
local ns, check, UI, FlushAll, Fire = T.ns, T.check, T.UI, T.FlushAll, T.Fire
local MB, L, OA = ns.MinimapButtons, ns.L, ns.OneForAll

io.write("[minimap buttons: hidden by their addons' own settings]\n")

local function Frame(name, shown)
	local f = { name = name, shown = shown ~= false }
	function f:GetName() return self.name end
	function f:IsShown() return self.shown end
	function f:Hide() self.shown = false end
	function f:Show() self.shown = true end
	function f:Click() end -- (a button: what the minimap walk takes, Addons.lua)
	return f
end
-- LibDBIcon with two buttons: Questie's (its saved db) and one registered without a db
local questieDB, questie, nodb = { hide = false }, Frame("LibDBIcon10_Questie"), Frame("LibDBIcon10_NoDB")
questie.db = questieDB
local lib = { objects = { Questie = questie, NoDB = nodb } }
function lib:GetButtonList() local t = {} for n in pairs(self.objects) do t[#t + 1] = n end return t end
function lib:GetMinimapButton(n) return self.objects[n] end
function lib:Hide(n) self.objects[n]:Hide() end
function lib:Show(n) self.objects[n]:Show() end
-- the minimap: another addon's button, Blizzard's tracking button, a map pin, OneForAll's own
local foo, tracking, pin, ofaButton = Frame("FooMinimapButton"), Frame("MiniMapTrackingButton"), Frame("QuestieFrame12"), Frame("OneForAllMinimapButton")
-- (review 1.10.6) another addon's button its addon keeps hidden: "show all" leaves it hidden
local bar = Frame("BarMinimapButton", false)
local OWNER = { FooMinimapButton = "FooAddon", QuestieFrame12 = "Questie", OneForAllMinimapButton = "OneForAll", BarMinimapButton = "BarAddon" }
local mmHide, mmCollect, refreshed = false, false, 0
local fakeOFA = { minimapButton = ofaButton, QoL = { Get = function(k) if k == "mmHide" then return mmHide end if k == "mmCollect" then return mmCollect end end,
	Set = function(k, v) if k == "mmHide" then mmHide = v end end },
	MinimapCollectorRefresh = function() refreshed = refreshed + 1; ofaButton.shown = not mmHide end }

local was = { stub = rawget(_G, "LibStub"), sec = rawget(_G, "issecurevariable"), minimap = rawget(_G, "Minimap"),
	backdrop = rawget(_G, "MinimapBackdrop"), ofa = OA.Lib, meta = C_AddOns and C_AddOns.GetAddOnMetadata, print = ns.Print }
_G.LibStub = function(name) if name == "LibDBIcon-1.0" then return lib end end
_G.issecurevariable = function(name) local o = OWNER[name] if o then return false, o end return true end
_G.Minimap = { GetChildren = function() return foo, tracking, pin, ofaButton, questie, bar end }
_G.MinimapBackdrop = nil
OA.Lib = function() return fakeOFA end
if C_AddOns then C_AddOns.GetAddOnMetadata = function(a, f) if f == "Title" then return ({ FooAddon = "|cff00ff00Foo|r Addon" })[a] end end end
local said = {}
ns.Print = function(_, m) said[#said + 1] = m end

do -- the buttons found, and how each is hidden
	local by = {}
	for _, b in ipairs(MB.Buttons()) do by[b.name] = b end
	check(by.Questie and by.Questie.how == "ldb" and by.Questie.lasts and by.NoDB and not by.NoDB.lasts,
		"LibDBIcon's: kept by the addon's db when it has one")
	check(by.OneForAll and by.OneForAll.how == "oneforall" and by["Foo Addon"] and by["Foo Addon"].how == "other",
		"OneForAll's by its setting; another addon's named button, by its addon's title (no colours)")
	local n = 0
	for _ in pairs(by) do n = n + 1 end
	check(n == 5, "Blizzard's tracking button and a map pin left alone: " .. n)
	mmCollect = true
	local any = false
	for _, b in ipairs(MB.Buttons()) do if b.how == "oneforall" then any = true end end
	check(not any, "OneForAll's collector on: its button is the collector's, left alone")
	mmCollect = false
end

do -- hide all, show all
	local n, session = MB.All(true)
	check(n == 4 and session == 2 and questieDB.hide == true and not questie.shown and mmHide == true and refreshed > 0
		and not foo.shown and tracking.shown and pin.shown, "hide all: Questie's saved setting, OneForAll's, the rest hidden; Blizzard's and pins not")
	check(MB.Said(true, n, session):find(L["%d of them only until you reload: their addons' options keep them hidden."]:format(2), 1, true),
		"which only until a reload: said")
	check(MB.All(true) == 0, "nothing left to hide")
	n = MB.All(false)
	check(n == 4 and questieDB.hide == false and questie.shown and mmHide == false and foo.shown, "show all: back, settings too")
	check(not bar.shown, "show all: a button its addon keeps hidden (not hidden by Terminal) stays hidden")
end

do -- the rows, the command, the question
	local rows = MB.Rows()
	local q
	for _, e in ipairs(rows) do if e.name == "Questie" then q = e end end
	check(q and q.shown and ns.Easy.Verbs(q) == L["hide"], "a shown button's Enter hides it")
	q.activate(q)
	check(questieDB.hide == true and said[#said] == L["%s: minimap button hidden"]:format("Questie"), "Enter: hidden, said: " .. tostring(said[#said]))
	questieDB.hide = false; questie.shown = true
	local lines = table.concat(ns.commands.minimap.run("list"), "\n")
	-- (1.10.9) "until you reload" only on a hidden button no setting keeps hidden: Bar's, not Foo's (shown)
	check(lines:find("Questie: " .. L["shown"], 1, true) and lines:find(L["hidden"] .. " (" .. L["until you reload"] .. ")", 1, true)
		and not lines:find("Foo Addon: " .. L["shown"] .. " (", 1, true), ".minimap list: " .. lines)
	local tip = { lines = {} }
	function tip:SetText(s) self.lines[#self.lines + 1] = s end
	function tip:AddLine(s) self.lines[#self.lines + 1] = s end
	function tip:AddDoubleLine(a, b) self.lines[#self.lines + 1] = a .. " | " .. b end
	q.tooltip(q, tip)
	local text = table.concat(tip.lines, "\n")
	check(text:find(L["Now"] .. " | " .. L["shown"], 1, true) and text:find(L["Hiding it: kept by its addon's setting"], 1, true)
		and text:find(L["Enter: hide it or show it"], 1, true), "its tooltip: now, what hiding does, the key: " .. text)
	check(q.detail:find(L["shown"], 1, true) and q.detail:find("|cff40ff40", 1, true), "its state coloured, as the settings rows: " .. q.detail)
	check(ns.commands.minimap.run("hide")[1]:find(L["Hid %d minimap buttons."]:format(4), 1, true) and not questie.shown, ".minimap hide")
	check(ns.commands.minimap.run("show")[1] == L["Showed %d minimap buttons."]:format(4), ".minimap show")
	check(MB.Question("hide all minimap buttons").hide and MB.Question("show all minimap buttons").show and MB.Question("minimap buttons")
		and MB.Question("get rid of my minimap icons").hide, "the questions")
	check(MB.Question("minimap") == nil and MB.Question("hide minimap") == nil and MB.Question("questie minimap buttons") == nil,
		"not about the buttons, or a word of another kind: not this question")
	-- (1.10.9) a search question: @minimap, "Hide all N" leading it as "quests to drop"'s "Drop all N"
	local hq = MB.Question("hide all minimap buttons")
	local lead = MB.Lead(hq, MB.Rows())
	local top = lead and lead[1]
	check(top and top.name == L["Hide all %d minimap buttons"]:format(4) and top.actionVerb == L["hide them"] and top.lead and top.raw
		and top.kind == "minimapall", "the lead row: hides the 4 shown, a lead (not a button the bar counts or sorts)")
	top.activate(top)
	check(not questie.shown and said[#said]:find(L["Hid %d minimap buttons."]:format(4), 1, true), "its Enter hides them all")
	check(MB.Lead(hq, MB.Rows()) == nil and MB.Footer(hq, MB.Rows()):find(L["No minimap button to hide."], 1, true),
		"none left shown: no lead row, the footer says so: " .. MB.Footer(hq, MB.Rows()))
	MB.All(false)
	check(MB.Line(hq) == "@minimap " and MB.ToAdvanced(hq) == "@minimap ", "its answer and Alt+`: @minimap")
end

do -- (review 1.10.6) the new lists' names aren't Simple mode's kind words: "minimap zoom" is a keybinding's search,
	-- "skyborne quests" the quests', "lockpicking" the skill's or the boxes' question
	local E = ns.Easy
	E.ForgetKinds()
	check(E.KindWord("minimap") == nil and E.KindWord("skyborne") == nil and E.KindWord("lockpicking") == nil and E.KindWord("crates") == nil,
		"minimap, skyborne, lockpicking, crates: not kind words")
	E.ForgetKinds()
end

do -- (1.13.2, the player: ".minimap hide always ... on start-up of Terminal it will always auto-hide the minimap buttons";
	-- ItemSwap's and GlowingBars' own buttons came back at every login) the setting minimapHide: hidden now and after
	-- each login, a few quiet passes and LibDBIcon's word when it makes a button later; .minimap show turns it off
	local T = ns.Theme
	local settingWas = T.Get().minimapHide
	local created
	lib.RegisterCallback = function(owner, event, fn) if event == "LibDBIcon_IconCreated" then created = fn end end
	MB.ForgetHook()
	check(T.FIELDS.minimapHide and T.FIELDS.minimapHide.kind == "bool" and ns.Options.SET_DESC.minimapHide and ns.Options.SET_WORDS.minimapHide,
		"a setting of its own: .set minimapHide, its row and its words")
	local lines = ns.commands.minimap.run("hide always")
	check(MB.Always() and T.Get().minimapHide == true and not foo.shown and not questie.shown and lines[2] == L["They're hidden after every login too (.minimap show stops that)."],
		".minimap hide always: hidden now, and the setting on: " .. table.concat(lines, " / "))
	-- a new login: the addons make their buttons shown again (another addon's own frame, as ItemSwap's)
	foo.shown = true
	MB.AtLogin()
	check(foo.shown, "not at once: the addons' buttons come seconds after login")
	FlushAll()
	check(not foo.shown, "hidden by the passes after login")
	-- a LibDBIcon button made later: hidden when LibDBIcon says so
	local late = Frame("LibDBIcon10_Late")
	late.db = { hide = false }
	lib.objects.Late = late
	check(type(created) == "function", "LibDBIcon's IconCreated callback registered")
	created("LibDBIcon_IconCreated", late, "Late")
	FlushAll()
	check(not late.shown and late.db.hide == true, "a button LibDBIcon makes later: hidden by its own setting")
	-- .minimap show: shown, and no longer at login
	lines = ns.commands.minimap.run("show")
	check(not MB.Always() and foo.shown and lines[2] == L["No longer hidden after every login."], ".minimap show turns it off: " .. table.concat(lines, " / "))
	foo.shown = true
	MB.AtLogin(); FlushAll()
	check(foo.shown, "off: a login hides nothing")
	created("LibDBIcon_IconCreated", late, "Late"); FlushAll()
	-- (review 1.13.13) in a fight: nothing hidden until it's over
	local combat = _G.InCombatLockdown
	_G.InCombatLockdown = function() return true end
	MB.SetAlways(true)
	foo.shown = true
	check(MB.Pass() == 0 and foo.shown, "in a fight: not hidden from here")
	_G.InCombatLockdown = combat
	Fire("PLAYER_REGEN_ENABLED")
	check(not foo.shown, "after the fight: hidden")
	-- turned on from the options or .set (not .minimap hide always): hidden then, not at the next login
	MB.SetAlways(false)
	foo.shown = true
	T.Set("minimapHide", "on")
	check(not foo.shown, ".set minimapHide on: hidden now")
	-- turned on after login with no LibDBIcon callback yet: hooked then
	MB.SetAlways(false)
	MB.ForgetHook()
	created = nil
	MB.SetAlways(true)
	check(type(created) == "function", ".minimap hide always after login: LibDBIcon's later buttons too")
	MB.SetAlways(false)
	lib.objects.Late, lib.RegisterCallback = nil, nil
	MB.ForgetHook()
	T.Set("minimapHide", settingWas and "on" or "off", true)
	MB.All(false)
end

_G.LibStub, _G.issecurevariable, _G.Minimap, _G.MinimapBackdrop = was.stub, was.sec, was.minimap, was.backdrop
OA.Lib, ns.Print = was.ofa, was.print
if C_AddOns then C_AddOns.GetAddOnMetadata = was.meta end
ns:Changed("minimap")
UI:Hide(); FlushAll()
