-- The console's pipes and patterns: what a regular expression asks for is found or said not to be possible, no command
-- on thousands of lines holds a frame, awk's own long work stops; and .atop's Backspace.
local T = ...
local ns, check = T.ns, T.check
local FS, SH = ns.ConsoleFS, ns.Shell

io.write("[console: patterns, long pipes]\n")

local out = {}
local sh = SH.Session({ print = function(l) out[#out + 1] = FS.Strip(l) end })
local function Run(line)
	out = {}
	local status = SH.Run(sh, line)
	return table.concat(out, "|"), status
end
local BS = string.char(92)

-- patterns: found where they are, nothing where they aren't
do
	local function Hit(text, pattern, how)
		local m, why = SH.Matcher(pattern, how or { case = true })
		if not m then return "refused: " .. tostring(why) end
		local s, e = m(text)
		return s and text:sub(s, e) or nil
	end
	local b = BS .. "b"
	local cases = {
		-- \b, a word's start and its end
		{ "linen cloth", "cloth" .. b, "cloth" }, { "clothes", "cloth" .. b, nil }, { "linen cloth", b .. "cloth", "cloth" },
		{ "moth cloth", b .. "[a-z]+" .. b .. " " .. b .. "cloth" .. b, "moth cloth" }, { "a1 b", "%d" .. b, nil },
		{ "a1 b", BS .. "d" .. b, "1" }, { "sackcloth", b .. "cloth", nil }, { "cloth, linen", "cloth" .. b .. ",", "cloth," },
		{ "x lint y", b .. "lin(en|t)" .. b, "lint" }, { "lints", b .. "lin(en|t)" .. b, nil },
		-- {n}, {n,}, {n,m}: a character, a set, a class, a group
		{ "aaaa", "a{2,3}", "aaa" }, { "a", "a{2,3}", nil }, { "aaa", "^a{3}$", "aaa" }, { "aaaa", "^a{3}$", nil },
		{ "aaaa", "a{2,}", "aaaa" }, { "level 25", BS .. "d{2}", "25" }, { "level 5", "[0-9]{2}", nil }, { "xab", "x{0,1}ab", "xab" },
		{ "xababy", "x(ab){2}y", "xababy" }, { "a{b", "a{b", "a{b" }, { "a{}", "a{}", "a{}" }, { "a{2}", "a" .. BS .. "{2}", "a{2}" },
		-- groups
		{ "linen", "lin(en|t)?", "linen" }, { "lin", "^lin(en|t)?$", "lin" }, { "abc", "^(ab)c$", "abc" }, { "a(b", "a(b", "a(b" },
		{ "50%", "[0-9%]+", "50%" }, { "a-b", "a-b", "a-b" },
	}
	for _, c in ipairs(cases) do
		local got = Hit(c[1], c[2])
		check(got == c[3], ("'%s' in '%s': %s"):format(c[2], c[1], tostring(got)))
	end
	check(Hit("cloth cap", "^cloth", { word = true }) == "cloth" and Hit("clothes", "^cloth", { word = true }) == nil
		and Hit("linen cloth", "cloth$", { word = true }) == "cloth" and Hit("sackcloth", "cloth$", { word = true }) == nil,
		"grep -w with ^ or $: whole words at the line's start and end")
	check(Hit("a^b", "^b", { word = true, fixed = true }) == nil and Hit("x $b", "b", { word = true, fixed = true }) == "b", "...-F: letters as typed")
end

-- a group repeated without end: said so, by every command that takes a pattern
do
	for _, line in ipairs({ "echo ababab | grep '(ab)+$'", "echo abab | grep '^(ab)*$'", "echo abab | grep '(ab){2,}'",
		"echo abab | sed 's/(ab)+/X/'", "echo foo bar | awk '/(foo)+ bar/'", "echo foo | awk '$1 ~ \"(o)+\"'" }) do
		local o, st = Run(line)
		check(st ~= 0 and o:find("isn't supported here", 1, true) and not o:find("%.lua:"), line .. ": said it isn't supported: " .. o)
	end
	local o, st = Run("echo a | grep 'a{1,90}b{1,90}'")
	check(st == 2 and o:find("too many ways", 1, true), "a pattern with thousands of ways to match: refused, not tried: " .. o)
	-- less: the search's note says it
	local p = { pager = { lines = { "abab" }, top = 1, search = "(ab)+" } }
	check(ns.Console.PagerFind(p, 1) == false and p.pager.note:find("isn't supported", 1, true), "less's / too: " .. tostring(p.pager.note))
end

-- thousands of lines: every pipe command lets the frame end between lines, and gives what it gave
do
	local rows, N = {}, 1500
	for i = 1, N do rows[i] = { name = ("row %d %s"):format((i * 7) % N, i % 3 == 0 and "ka" or "ro"), key = i } end
	local saved = { ns.providers, ns.providerOrder }
	ns.providers, ns.providerOrder = {}, {}
	ns:RegisterProvider("pipetest", { label = "Pipes", aliases = { "pipetest" }, collect = function() return rows end })
	ns:AliasesChanged()
	FS.Forget()
	Run("ls /pipetest > /tmp/pipes")
	local lines = SH.InputLines({ sh = sh, err = function() end, args = {} }, { "/tmp/pipes" })
	check(lines and #lines == N, "(the lines to pipe: " .. tostring(lines and #lines) .. ")")
	-- each command run on them alone, its checks counted: at least one every 256 lines
	local function Checks(name, ...)
		local n, got = 0, {}
		local cmd = SH.CMDS[name]
		if not cmd then return nil end
		local status = cmd.run({ sh = { Check = function() n = n + 1 end, cwd = "/" }, name = name, args = { ... }, stdin = lines,
			out = function(l) got[#got + 1] = FS.Strip(l) end, err = function(l) got[#got + 1] = "ERR " .. l end })
		return n, got, status
	end
	for _, c in ipairs({ { "wc" }, { "sort" }, { "sort", "-n", "-k", "2" }, { "uniq" }, { "cut", "-c", "1-3" }, { "nl" }, { "tac" }, { "rev" },
		{ "shuf" }, { "tr", "a-z", "A-Z" }, { "sed", "s/row/x/" }, { "sum" }, { "tee" }, { "head", "-n", "1500" } }) do
		local n, got = Checks(unpack(c))
		check(n and n >= N / 256 - 1, table.concat(c, " ") .. ": the frame may end between lines: " .. tostring(n) .. " times, " .. tostring(got and got[1]))
	end
	-- sorted in runs put together: the same as one sort, equal lines in their order
	local _, got = Checks("sort", "-n", "-k", "2")
	local inOrder = #got == N
	for i = 2, #got do if tonumber(got[i - 1]:match("%d+")) > tonumber(got[i]:match("%d+")) then inOrder = false end end
	check(inOrder, "sort -n: every line, in order: " .. #got)
	_, got = Checks("sort", "-k", "3")
	local stable, at = true, {}
	for i, l in ipairs(lines) do at[FS.Strip(l)] = i end
	for i = 2, #got do
		if got[i - 1]:sub(-2) == got[i]:sub(-2) and at[got[i - 1]] > at[got[i]] then stable = false end
	end
	check(stable and got[1]:sub(-2) == "ka" and got[N]:sub(-2) == "ro", "sort by a word many share: lines alike stay in their order")
	_, got = Checks("sort", "-r")
	local down = #got == N
	for i = 2, #got do if got[i - 1] < got[i] then down = false end end
	check(down, "sort -r: every line, the other way")
	ns.providers, ns.providerOrder = saved[1], saved[2]
	ns:AliasesChanged()
	FS.Forget()
	Run("rm /tmp/pipes")
	check(Run("seq 3 | sed 's/2/2/' | uniq -c") == "      1 1|      1 2|      1 3" and Run("echo a a b b b c | tr ' ' x | rev") == "cxbxbxbxaxa",
		"uniq -c, rev: as before")
	local three = { "a", "a", "b", "b", "b", "c" }
	local u = {}
	SH.CMDS.uniq.run({ sh = sh, name = "uniq", args = { "-c" }, stdin = three, out = function(l) u[#u + 1] = FS.Strip(l):gsub("%s+", "") end })
	check(table.concat(u, " ") == "2a 3b 1c", "uniq -c: each run counted: " .. table.concat(u, " "))
end

-- awk: time runs out for a loop that keeps growing a string, though its passes are few
do
	local AWK, was = SH.Awk, rawget(_G, "debugprofilestop")
	local ms = 0
	_G.debugprofilestop = function() ms = ms + 40 return ms end
	local o, st = Run("awk 'BEGIN { while (i++ < 9999) s = s \"x\"; print length(s) }'")
	check(st == 2 and o:find("took too long", 1, true) and ms <= AWK.TIME_MAX + 400, "awk: a slow loop stops: " .. o .. ", " .. ms)
	ms = 0
	o, st = Run("seq 200 | awk '{ for (i = 0; i < 20; i++) n++ } END { print n }'")
	check(o == "4000" and st == 0, "...many lines, each quick: not stopped (the time counts from the last check): " .. o)
	_G.debugprofilestop = was
	check(Run("awk 'BEGIN { while (i++ < 500) s = s \"x\"; print length(s) }'") == "500", "...a short one: as before")
end

-- .atop: Backspace takes a whole letter off the filter, whatever its bytes
do
	local B = ns.Atop
	local filter = B.state.filter
	B.Open()
	B.state.filter = ""
	B.Char("a")
	B.Char("\208\182")
	B.Key("BACKSPACE")
	check(B.state.filter == "a", ".atop: Backspace after a Cyrillic letter: the letter gone, no half of it left: " .. #B.state.filter)
	B.Key("BACKSPACE")
	B.Key("BACKSPACE")
	check(B.state.filter == "", "...and a plain one, and none left")
	B.Close()
	B.state.filter = filter
end
