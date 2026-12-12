-- The footer (1.2.6, the player's screenshot of "Recipes you can learn now · 186 whose skill isn't known left out ·
-- 372 more need more skill ("all recipes to learn" lists th" cut off: "The footer can get really long and cut off
-- sometimes; I think its okay to extend the footer downwards in such cases"). UI:FitStatus in List.lua.
local T = ...
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll

io.write("[footer: too long for its line, it wraps and the footer grows downwards]\n")
do
	UI:Open("linen"); FlushAll()
	UI:SetStatus()
	local h1, f1 = UI.frame:GetHeight(), UI.footerH
	check((UI.statusLines or 1) == 1 and not UI.statusWrapped, "(a short footer: one line)")
	-- a long note, as "recipes i can learn now"'s
	UI.missingNote = string.rep("372 more need more skill (\"all recipes to learn\" lists them) ", 3)
	UI:SetStatus(); FlushAll()
	check(UI.statusWrapped and (UI.statusLines or 1) >= 2, "too long for one line: wrapped onto " .. tostring(UI.statusLines))
	check(UI.footerH > f1 and UI.heightTo > h1 - 0.5 and UI.heightTo >= h1 + (UI.footerH - f1) - 0.5,
		"the footer taller, the terminal with it: " .. tostring(f1) .. " -> " .. tostring(UI.footerH))
	check(not (UI.hints and UI.hints.shown), "the key hints give it their room")
	UI.missingNote = string.rep("x", 4000)
	UI:SetStatus(); FlushAll()
	check(UI.statusLines == UI.STATUS_MAX_LINES, "however long: " .. UI.STATUS_MAX_LINES .. " lines at most")
	-- (1.2.9 review) the same footer again (a key, the selection moved): not laid out again
	local wraps = 0
	local wrapWas = UI.status.SetWordWrap
	UI.status.SetWordWrap = function(...) wraps = wraps + 1 return wrapWas(...) end
	UI:SetStatus(); UI:SetStatus()
	UI.status.SetWordWrap = wrapWas
	check(wraps == 0, "the same text at the same width: not laid out again: " .. wraps)
	-- (1.2.9 review) closed while wrapped: one line again, so a reopened kept search starts at its height
	UI:Hide(); FlushAll()
	UI.frame.scripts.OnHide(UI.frame)
	check(UI.statusLines == 1 and not UI.statusWrapped and UI.footerH == f1, "closed: the footer one line again")
	UI:Open("linen"); FlushAll()
	-- short again: one line, the footer as it was
	UI.missingNote = nil
	UI:SetStatus(); FlushAll()
	check(UI.statusLines == 1 and not UI.statusWrapped and UI.footerH == f1, "short again: one line, the footer as it was")
	UI:Hide(); FlushAll()
end

io.write("[footer: review: no position for a distance sort, said in plain words in Simple mode]\n")
do
	local was = ns.db.easyMode
	for _, simple in ipairs({ true, false }) do
		ns.db.easyMode = simple; UI:EasyChanged()
		UI:Open("linen"); FlushAll()
		UI.noPosition = true
		UI:SetStatus()
		local text = UI.status:GetText() or ""
		if simple then
			check(not text:find("sort:", 1, true) and text:find(ns.L["where you are isn't known here"], 1, true),
				"Simple mode: no Advanced syntax in the footer: " .. text)
		else
			check(text:find("sort:distance", 1, true), "Advanced mode: the filter named: " .. text)
		end
		UI.noPosition = nil
		UI:Hide(); FlushAll()
	end
	ns.db.easyMode = was; UI:EasyChanged()
end

io.write("[footer: review: Shift+Right offered only where it does something (the drawn prompt, not the game's text box)]\n")
do
	local was, measure = ns.db.easyMode, UI.hints.GetStringWidth
	UI.hints.GetStringWidth = function() return 0 end -- (room for every hint: which are offered, not how many fit)
	for _, simple in ipairs({ false, true }) do
		ns.db.easyMode = simple; UI:EasyChanged()
		UI:Open("hearthstone"); FlushAll()
		UI.hintsKey = nil; UI:FitHints()
		local saidKeys = tostring(UI.hints:GetText())
		UI:EnterEdit() -- (the game's text box: a fight, Ctrl+C)
		local saidBox = tostring(UI.hints:GetText())
		UI:EnterKeys()
		local saidBack = tostring(UI.hints:GetText())
		local mode = simple and "Simple" or "Advanced"
		check(saidKeys:find("Shift+Right", 1, true) and saidBack:find("Shift+Right", 1, true),
			mode .. ": the drawn prompt offers Shift+Right: " .. saidKeys)
		check(not saidBox:find("Shift+Right", 1, true), mode .. ": the game's text box doesn't: " .. saidBox)
		UI:Hide(); FlushAll()
	end
	UI.hints.GetStringWidth = measure
	UI.hintsKey = nil
	ns.db.easyMode = was; UI:EasyChanged()
end
