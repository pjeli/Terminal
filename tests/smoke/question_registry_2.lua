-- The questions' registry, part 2 (split from question_registry.lua: its file had reached the 20M-instruction budget;
-- parts 2 and 3 split again at 1.13.6, each half of the registry's entries): every search question's examples answered
-- by its line list what its Alt+` lists (docs/QUESTIONS.md, invariant 1).
local T = ...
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
		local HALF = math.ceil(#Scan.ANSWERS / 2) -- (part 2: the first half of the entries; part 3: the rest)
		for i, a in ipairs(Scan.ANSWERS) do
			for _, line in ipairs(i <= HALF and a.examples or {}) do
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
		io.write(("[questions: every search question, part 2] %d examples answered by their line\n"):format(n))
		check(n >= 20 and #differ == 0, "[questions: every search question, part 2] the question and its Alt+` list the same: " .. n .. " " .. table.concat(differ, "; "))
	end
end)
_G.UnitLevel = unitLevel
ns.db.easyMode = easy; UI:EasyChanged()
if not ok then check(false, "questions, part 2: " .. tostring(err)) end
