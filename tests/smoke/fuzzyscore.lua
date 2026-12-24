-- Fuzzy.score's scattered-letters look: the same scores as before, no string.sub per letter per row (split from
-- filters_parts.lua, which was at its budget).
local T = ...
local ns, check = T.ns, T.check

-- each block: an error is a failure, and what it swapped is put back whatever happens
local function Run(title, fn, restore)
	io.write("[fuzzy score: " .. title .. "]\n")
	local ok, err = pcall(fn)
	if restore then restore() end
	if not ok then check(false, title .. ": " .. tostring(err)) end
end

-- How many times `target` (a C function: string.sub, string.lower) is called while fn runs: a call hook, with the
-- run's runaway guard (an instruction count) kept and put back after.
local function CountCalls(target, fn)
	local n = 0
	local hook, mask, count = debug.gethook()
	debug.sethook(function(ev)
		if ev == "count" then error("INSTRUCTION LIMIT HIT") end
		if debug.getinfo(2, "f").func == target then n = n + 1 end
	end, "c", 20000000)
	local ok, err = pcall(fn)
	debug.sethook(hook, mask, count)
	if not ok then error(err, 0) end
	return n
end

do -- Fuzzy.score: the needle's letters made once per needle (no string.sub per letter per row), the same scores
	-- Fuzzy.score as it was before (0.44.8), to compare with
	local Old = (function()
		local MIN = -math.huge
		local LEAD, TRAIL, INNER = -0.005, -0.005, -0.01
		local CONSEC, SLASH, WORD, CAPITAL, DOT = 1.0, 0.9, 0.8, 0.7, 0.6
		local MAXLEN, EXACT = 256, 100
		local byte, find, ssub = string.byte, string.find, string.sub
		local function bonusFor(last, cur)
			if last == 47 then return SLASH end
			if last == 45 or last == 95 or last == 32 or last == 58 or last == 40 or last == 91 then return WORD end
			if last == 46 then return DOT end
			if last >= 97 and last <= 122 and cur >= 65 and cur <= 90 then return CAPITAL end
			return 0
		end
		local function substringScore(needle, hay, lhay, n, m)
			local best, at
			local p = find(lhay, needle, 1, true)
			while p do
				local last = p > 1 and byte(hay, p - 1) or 47
				local s = (p - 1) * LEAD + bonusFor(last, byte(hay, p)) + (n - 1) * CONSEC + (m - (p + n - 1)) * TRAIL
				if not best or s > best then best, at = s, p end
				p = find(lhay, needle, p + 1, true)
			end
			return best, at
		end
		local rowM, rowD, rowM2, rowD2 = {}, {}, {}, {}
		local rowB, rowL, rowLo = {}, {}, {}
		return function(needle, hay, lhay)
			local n, m = #needle, #hay
			if n == 0 then return 0 end
			if n > m or m > MAXLEN then return nil end
			lhay = lhay or ns.Lower(hay)
			if n == m then
				if lhay == needle then return EXACT, true end
				return nil
			end
			local sub = substringScore(needle, hay, lhay, n, m)
			if sub then return sub, true end
			local Lo = rowLo
			local pos = find(lhay, ssub(needle, 1, 1), 1, true)
			if not pos then return nil end
			local first = pos
			Lo[1] = pos
			for i = 2, n do
				pos = find(lhay, ssub(needle, i, i), pos + 1, true)
				if not pos then return nil end
				Lo[i] = pos
			end
			local B, Lb = rowB, rowL
			local last = first > 1 and byte(hay, first - 1) or 47
			for j = first, m do
				local c = byte(hay, j)
				B[j] = bonusFor(last, c)
				Lb[j] = byte(lhay, j)
				last = c
			end
			local Mp, Dp, Mc, Dc = rowM, rowD, rowM2, rowD2
			for i = 1, n do
				local nc = byte(needle, i)
				local prev = MIN
				local gap = (i == n) and TRAIL or INNER
				local lo = Lo[i]
				local hi = (i == n) and m or (m - n + i)
				Mc[lo - 1], Dc[lo - 1] = MIN, MIN
				for j = lo, hi do
					if Lb[j] == nc then
						local s
						if i == 1 then
							s = (j - 1) * LEAD + B[j]
						else
							local a, b = Mp[j - 1] + B[j], Dp[j - 1] + CONSEC
							s = a > b and a or b
						end
						Dc[j] = s
						prev = (s > prev + gap) and s or (prev + gap)
					else
						Dc[j] = MIN
						prev = prev + gap
					end
					Mc[j] = prev
				end
				Mp, Mc = Mc, Mp
				Dp, Dc = Dc, Dp
			end
			local r = Mp[m]
			if r == MIN then return nil end
			return r
		end
	end)()
	local Fuzzy = ns.Fuzzy
	Run("Fuzzy.score: the same scores as before, on random names and needles", function()
		local seed = 12345
		local function rand(n) seed = (seed * 1103515245 + 12345) % 2147483648; return math.floor(seed / 65536) % n + 1 end
		local CH = { "a", "b", "c", "d", "e", "k", "r", "o", "s", "t", "A", "K", "R", "S", "T", " ", " ", "-", "_", ":", "(", "[",
			"/", ".", "'", "1", "9", "é", "É", "ü", "ß", "한", "글" }
		local function word(len)
			local t = {}
			for i = 1, len do t[i] = CH[rand(#CH)] end
			return table.concat(t)
		end
		local same, differ, scattered, substr, none, first = 0, 0, 0, 0, 0, nil
		for round = 1, 1500 do
			local hay = word(rand(40) - 1)
			local lhay = ns.Lower(hay)
			local needle
			local pick = rand(4)
			if pick == 1 and #lhay > 0 then -- (letters of the name in order: a scattered match)
				local t, at = {}, 0
				while at < #lhay and #t < 6 do
					at = at + rand(3)
					if at <= #lhay then t[#t + 1] = lhay:sub(at, at) end
				end
				needle = table.concat(t)
			elseif pick == 2 and #lhay > 2 then -- (a piece of it as it is)
				local a = rand(#lhay - 1)
				needle = lhay:sub(a, a + rand(4))
			else
				needle = ns.Lower(word(rand(6)))
			end
			for _, lh in ipairs(round % 4 == 0 and { lhay, false } or { lhay }) do -- (now and then the name lowercased by score)
				local a1, a2 = Old(needle, hay, lh or nil)
				-- (0.69.1: a needle with a three-byte character, Chinese or Korean, matches scattered only with its characters
				-- whole in the name, Fuzzy.CharsInOrder; these needles are cut from names byte by byte)
				if a1 and not a2 and not Fuzzy.CharsInOrder(needle, lh or ns.Lower(hay)) then a1 = nil end
				local b1, b2 = Fuzzy.score(needle, hay, lh or nil)
				if a1 == b1 and a2 == b2 then same = same + 1 else
					differ = differ + 1
					first = first or (("%q in %q: %s,%s / %s,%s"):format(needle, hay, tostring(a1), tostring(a2), tostring(b1), tostring(b2)))
				end
				if a1 and a2 then substr = substr + 1 elseif a1 then scattered = scattered + 1 else none = none + 1 end
			end
		end
		check(differ == 0, "every score the same (" .. same .. " compared): " .. tostring(first))
		check(scattered > 150 and substr > 150 and none > 150, "(a fair mix: " .. scattered .. " scattered, " .. substr .. " as they are, " .. none .. " none)")
		-- needles longer than a row, a full match, the cap
		local edge = { { "abc", "ab" }, { "abc", "ABC" }, { "abc", "abc" }, { "", "abc" }, { "ab", ("x"):rep(300) .. "ab" },
			{ "ace", "Abc Def Efg" }, { "kar", "Karo Anlan" }, { "zulth", "Zul'Gurub The" } }
		local edgeSame = true
		for _, c in ipairs(edge) do
			local a1, a2 = Old(c[1], c[2])
			local b1, b2 = Fuzzy.score(c[1], c[2])
			if a1 ~= b1 or a2 ~= b2 then edgeSame = false end
		end
		check(edgeSame, "the same on the edges (longer needle, full match, empty needle, over the length cap)")
	end)
	Run("Fuzzy.score: no string.sub per letter per row for scattered matches", function()
		local names = {}
		for i = 1, 300 do names[i] = "Kxaxrx Row " .. i end -- (k-a-r scattered in every one)
		local lnames = {}
		for i = 1, #names do lnames[i] = ns.Lower(names[i]) end
		Fuzzy.score("kar", names[1], lnames[1]) -- (the needle's letters are made here, once)
		local guard
		local subs = CountCalls(string.sub, function()
			for i = 1, #names do guard = Fuzzy.score("kar", names[i], lnames[i]) or guard end
		end)
		check(guard ~= nil, "(the names do match, scattered)")
		check(subs == 0, "string.sub calls while scoring " .. #names .. " rows: " .. subs)
	end)
end
