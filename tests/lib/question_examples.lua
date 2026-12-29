-- Every search question's examples answered by its line list what its Alt+` lists (docs/QUESTIONS.md, invariant 1): the
-- part-th of `parts` shares of the registry's entries, one a file (tests/smoke/question_registry_2.lua, _3, _4), as all of
-- them go over a file's 20M-instruction budget (1.16.12: thirds, in one copy).
local T, PART, PARTS = ...
local ns, UI, check = T.ns, T.UI, T.check
local Scan = UI._Scan
local Q = ns.Questions
local easy = ns.db.easyMode
ns.db.easyMode = true; UI:EasyChanged()
local unitLevel = _G.UnitLevel
_G.UnitLevel = function() return 30 end

local ok, err = pcall(function()
	-- [questions: every search question] each entry's examples that its line answers here: the question typed in Simple
	-- mode lists the rows its Alt+` line lists typed in Advanced mode, row for row (docs/QUESTIONS.md, invariant 1)
	do
		local B = ns.Bar
		local function Shown(line, simple)
			ns.db.easyMode = simple; UI:EasyChanged()
			UI.lastScan, UI.lastExtra = nil, nil
			UI:Open(""); UI:SetQuery(line, #line); T.FlushAll()
			local t = {}
			for _, e in ipairs(UI.Results()) do if B.Real(e) then t[#t + 1] = tostring(e.kind) .. ":" .. tostring(e.name) end end
			UI:Hide(); T.FlushAll()
			return table.concat(t, " | ")
		end
		local n, differ = 0, {}
		local from, to = math.floor(#Scan.ANSWERS * (PART - 1) / PARTS), math.floor(#Scan.ANSWERS * PART / PARTS)
		for i, a in ipairs(Scan.ANSWERS) do
			for _, line in ipairs(i > from and i <= to and a.examples or {}) do
				local c = Q.Ranked(line)[1]
				local own = c and c.a == a and a.line and a.line(c.q, c.extra)
				if own and not own:find("%s|%s") then
					n = n + 1
					ns.db.easyMode = true; UI:EasyChanged()
					local adv = ns.QueryToAdvanced(line)
					local simple, advanced = Shown(line, true), Shown(adv, false)
					if simple ~= advanced then differ[#differ + 1] = line .. " [" .. simple .. "] vs " .. adv .. " [" .. advanced .. "]" end
				end
			end
		end
		ns.db.easyMode = true; UI:EasyChanged()
		io.write(("[questions: every search question, share %d] %d examples answered by their line\n"):format(PART, n))
		check(n >= 10 and #differ == 0, "[questions: every search question, share " .. PART .. "] the question and its Alt+` list the same: " .. n .. " " .. table.concat(differ, "; "))
	end
end)
_G.UnitLevel = unitLevel
ns.db.easyMode = easy; UI:EasyChanged()
if not ok then check(false, "questions, share " .. PART .. ": " .. tostring(err)) end
