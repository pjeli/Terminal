-- Terminal: Share: what goes to friends stays small and true: a place keeps its number, more items than fit still go as
-- changes, a friend gone offline isn't kept for half an hour, an invite isn't said over and over (and can be turned
-- off), what a group gets is said by its own name; and 1.14.0's messages, as they are, still read.
local T = ...
local ns, check = T.ns, T.check
local SSH = ns.Ssh

io.write("[share: places, limits, friends gone, invites]\n")

local here = debug.getinfo(1, "S").source:sub(2):gsub("share_steady%.lua$", "")
local H = assert(loadfile(here .. "../share_net.lua"))(T)
local Net, Up = H.Net, H.Up
local hmacWas, savedDB = ns.Crypto.HMAC, _G.TerminalShareDB
ns.Crypto.HMAC = H.QuickHMAC
_G.TerminalShareDB = {}

local CODE, CODE2 = SSH.CodeFromBytes(("a"):rep(15)), SSH.CodeFromBytes(("b"):rep(15))
local KEY = SSH.KeyOfCode(CODE)
local function W(name) return { kind = "whisper", target = name } end
local function Count(net, pattern)
	local n = 0
	for _, s in ipairs(net.says) do if s:find(pattern) then n = n + 1 end end
	return n
end
--- Data messages sent since `from`: how many, and how many of them pieces of a whole snapshot.
local function Data(net, from)
	local n, whole = 0, 0
	for i = from, #net.sent do
		local l = net.sent[i].text:sub(2, 2)
		if l == "D" or l == "U" then n = n + 1 end
		if l == "D" then whole = whole + 1 end
	end
	return n, whole
end

-- a place keeps its number whatever order @stored's holders come in; an emptied one keeps it too
do
	local bags, real = _G.C_Container, ns.GetEntries
	_G.C_Container = nil
	local list
	ns.GetEntries = function(self, p)
		if p == ns.providers.stored then return list end
		return real(self, p)
	end
	local st = ns.providers.stored
	local was = st and { st._entries, st._dirty, SSH.storedSeen, SSH.storedStale }
	if st then st._entries, st._dirty = nil, nil end
	SSH.storedSeen = nil
	local function Holder(who) return { who = who, where = "bank", count = 2 } end
	local function Set(...)
		local holders = {}
		for i, who in ipairs({ ... }) do holders[i] = Holder(who) end
		list = { { itemID = 2589, holders = holders } }
		SSH.storedSeen = nil
	end
	local function Names()
		local out = {}
		for i, pl in ipairs(SSH.Snapshot("all").places) do out[i] = pl.who .. "/" .. pl.where end
		return table.concat(out, ",")
	end
	SSH.placesOf.all = nil
	Set("Ada", "Bea", "Cyd")
	local first = Names()
	check(first:find("Ada/k,Bea/k,Cyd/k", 1, true) ~= nil, "places: numbered as they come the first time: " .. first)
	Set("Cyd", "Ada", "Bea")
	check(Names() == first, "...the same numbers in another order: " .. Names())
	Set("Cyd", "Ada")
	check(Names() == first, "...and with nothing left in one of them: " .. Names())
	Set("Zoe", "Cyd", "Ada")
	check(Names() == first .. ",Zoe/k", "...a new one last: " .. Names())
	-- past what a friend reads: the empty ones left out
	local many = {}
	for i = 1, SSH.MAX_PLACES do many[i] = "Alt" .. i end
	Set(unpack(many))
	Names()
	Set("Alt9", "Alt3")
	local s = SSH.Snapshot("all")
	check(#s.places == 3, "more places than a friend reads, most empty now: numbered again without those: " .. #s.places)
	ns.GetEntries, _G.C_Container = real, bags
	if st then st._entries, st._dirty, SSH.storedSeen, SSH.storedStale = was[1], was[2], was[3], was[4] end
	SSH.placesOf.all = nil
end

-- more than a friend can be sent: said once, the rest still sent, and a change is a message, not everything again
do
	local net = Net()
	local items = {}
	for i = 1, SSH.MAX_ITEMS + 500 do items[2000 + i] = 1 end
	local A = net.Add("Ann", { friends = { bob = "Bob" }, items = {} })
	local B = net.Add("Bob", { friends = { ann = "Ann" } })
	A.me.alt, A.me.gold, A.me.items = items, 777, { [9999] = 3 }
	for _, ep in ipairs({ A, B }) do ep:JoinGroup("default", KEY, nil, true) end
	local parts, text = SSH.Fit(SSH.EncodeParts({ places = { { who = "Ann", where = "b" }, { who = "x", where = "k" } }, items = { [5] = { 1 } } }))
	check(parts.kept == nil and text == "Ann/b,x/k!5:0.1!!", "a snapshot that fits: as it is")
	A:Hello()
	net.Tick(200)
	local f = Up(B, "Ann") and Up(B, "Ann").friend
	local had = f and f.n or 0
	check(had > 2000 and had <= SSH.MAX_ITEMS, "over the most: as many as go: " .. had)
	check(f and f.items[9999] == 3 and f.gold == 777, "...this character's bags among them, and the gold")
	check(Count(net, "^Ann: Share: sharing " .. had .. " of your 3501 items") == 1, "...said, how many of how many: " .. tostring(net.says[#net.says]))
	local pieces = 0
	for _, m in ipairs(net.sent) do if m.text:find("^5D ") then pieces = pieces + 1 end end
	check(pieces <= SSH.MAX_PIECES, "...in no more messages than one snapshot takes: " .. pieces)
	-- one count changed, one item new in the bags (another makes room), gold spent: a message or two
	local from = #net.sent + 1
	A.me.items, A.me.gold = { [9999] = 4, [9998] = 1 }, 700
	A:Changed()
	net.Tick(SSH.SEND_GAP + 5)
	local n, whole = Data(net, from)
	check(n >= 1 and n <= 2 and whole == 0, "...a change there: sent as what changed, not all again: " .. n .. ", " .. whole)
	check(f.items[9999] == 4 and f.items[9998] == 1 and f.gold == 700, "...and the friend has it: " .. tostring(f.items[9998]))
	check(f.n <= SSH.MAX_ITEMS and Count(net, "of your") == 1, "...said once only")
	-- a friend holding the most still takes a new item where one went: what's gone is read first
	local full = { places = { { who = "x", where = "b" } }, items = { [7] = 1 }, entries = { [7] = "0.1" }, n = SSH.MAX_ITEMS }
	local d = SSH.Delta({ ids = { 7 }, entries = { [7] = "0.1" }, gold = "" }, { ids = { 8 }, entries = { [8] = "0.2" }, gold = "" })
	SSH.Apply(full, d)
	check(full.items[8] == 2 and not full.items[7], "at the most: one gone, one new, both read: " .. d)
end

-- a friend gone with no goodbye (a crash): dropped once the friend list says so twice, not half an hour later
do
	local net = Net()
	net.online = { bob = true, ann = true }
	local A = net.Add("Ann", { friends = { bob = "Bob" }, items = { [100] = 1 } })
	local B = net.Add("Bob", { friends = { ann = "Ann" }, items = { [100] = 2 } })
	for _, ep in ipairs({ A, B }) do ep:JoinGroup("default", KEY, nil, true) end
	A:Hello()
	net.Tick(SSH.RECHECK + 5)
	check(Up(A, "Bob") ~= nil, "(connected, seen online)")
	net.eps.bob, net.online.bob = nil, false
	net.Tick(SSH.RECHECK - 10)
	check(Up(A, "Bob") ~= nil, "offline at one look: kept, a friend list can be a moment behind")
	net.Tick(SSH.RECHECK + 15)
	check(Up(A, "Bob") == nil and net.Said("Ann: Share: Bob disconnected %(offline%)"), "...at two: disconnected, said why: " .. tostring(net.says[#net.says]))
	-- back: they connect again by themselves
	net.eps.bob, net.online.bob = B, true
	B:Off()
	B:SetKey(KEY)
	net.Tick(5)
	check(Up(A, "Bob") ~= nil and Up(B, "Ann") ~= nil, "...back online: connected again")
	-- never seen online here (a guild roster read before they came), or nothing says: let be
	A.friends["bob@realm"].seenOn = nil
	net.online.bob = false
	net.says = {}
	net.Tick(SSH.RECHECK * 3)
	check(Up(A, "Bob") ~= nil and #net.says == 0, "a list that never had them online: not believed, their messages come")
	net.online = nil
	net.Tick(SSH.RECHECK * 3)
	check(Up(A, "Bob") ~= nil, "nothing says: kept")
end

-- ...as the game's friend list, guild roster and Battle.net tell it
do
	local names = { "C_FriendList", "C_BattleNet", "BNGetNumFriends", "IsInGuild", "GetNumGuildMembers", "GetGuildRosterInfo",
		"GetNormalizedRealmName", "GetTime", "C_GuildInfo", "BNET_CLIENT_WOW" }
	local was = {}
	for _, k in ipairs(names) do was[k] = rawget(_G, k) end
	local friendOn, guildOn, char = true, true, "Zeph"
	local t, asked = 9000, 0
	_G.GetTime = function() return t end
	_G.GetNormalizedRealmName = function() return "Realm" end
	_G.C_FriendList = { GetNumFriends = function() return 1 end, GetFriendInfoByIndex = function() return { name = "Bob", connected = friendOn } end }
	_G.IsInGuild = function() return true end
	_G.GetNumGuildMembers = function() return 2 end
	_G.GetGuildRosterInfo = function(i) return i == 1 and "Bob-Realm" or "Gil-Realm", nil, nil, nil, nil, nil, nil, nil, guildOn end
	_G.C_GuildInfo = { GuildRoster = function() asked = asked + 1 end }
	_G.BNET_CLIENT_WOW = "WoW"
	_G.BNGetNumFriends = function() return 1 end
	_G.C_BattleNet = { GetFriendAccountInfo = function() return { bnetAccountID = 5, accountName = "|Kq1|k" } end,
		GetFriendNumGameAccounts = function() return char and 1 or 0 end,
		GetFriendGameAccountInfo = function() return { gameAccountID = 77, characterName = char, realmName = "Realm", clientProgram = "WoW" } end }
	local Online = SSH.game.env.online
	local zeph = { kind = "bn", id = 77, bnetID = 5 }
	SSH.Forget()
	check(Online(W("Bob"), "bob@realm") == true and Online(W("Gil-Realm"), "gil@realm") == true and Online(zeph, "zeph-star@realm") == true,
		"the game: a friend, a guild member, a Battle.net friend's character online")
	friendOn, char = false, nil
	SSH.Forget()
	check(Online(W("Bob"), "bob@realm") == true, "offline on one list, online on another: online")
	check(Online(zeph, "zeph-star@realm") == false, "a Battle.net friend who logged out: offline")
	guildOn, char = false, "Other"
	SSH.Forget()
	check(Online(W("Bob-Realm"), "bob@realm") == false and Online(W("Gil"), "gil@realm") == false, "offline on both: offline")
	check(Online(zeph, "zeph-star@realm") == false, "a Battle.net friend on another character: that one is offline")
	check(Online(W("Nob"), "nob@realm") == nil and Online({ kind = "bn", id = 3, bnetID = 9 }, "x@realm") == nil, "someone none of them knows: not said")
	-- the roster asked for again when the game says it changed, while someone's connected
	local ep = SSH.game
	local friends, askedAt = ep.friends, SSH.rosterAsked
	ep.friends, SSH.rosterAsked = {}, nil
	SSH.OnEvent("GUILD_ROSTER_UPDATE", true)
	check(asked == 0, "the roster changed, nobody connected: not asked for")
	ep.friends = { x = {} }
	SSH.OnEvent("GUILD_ROSTER_UPDATE", false)
	check(asked == 0, "...read, not changed: nor then")
	SSH.OnEvent("GUILD_ROSTER_UPDATE", true)
	SSH.OnEvent("GUILD_ROSTER_UPDATE", true)
	check(asked == 1, "...a friend connected: asked for, once in a while: " .. asked)
	ep.friends, SSH.rosterAsked = friends, askedAt
	for _, k in ipairs(names) do _G[k] = was[k] end
	SSH.Forget()
end

-- invites: said once a minute, after a no thanks not for ten; .share settings invites off: not taken
do
	local net = Net()
	local A = net.Add("Ann", { friends = { bob = "Bob" } })
	local B = net.Add("Bob", { friends = { ann = "Ann" } })
	A:JoinGroup("raid", KEY, nil, true).code = CODE
	for _ = 1, 10 do
		A:Invite(W("Bob"), "Bob", "raid")
		net.Tick(5)
		local o, k = B:Offer("Ann")
		B:Decline(o, k)
		net.Tick(5)
	end
	check(Count(net, "invites you") == 1, "ten invites, each declined: said once: " .. Count(net, "invites you"))
	A:Invite(W("Bob"), "Bob", "raid")
	net.Tick(2)
	check(B:Offer("Ann") ~= nil, "...the last still waits, for a yes after all")
	net.Tick(SSH.INVITE_NO_GAP)
	A:Invite(W("Bob"), "Bob", "raid")
	net.Tick(2)
	check(Count(net, "invites you") == 2, "...ten minutes later: said again: " .. Count(net, "invites you"))
	B:Decline(B:Offer("Ann"))
	B.offers = {}
	-- off, by the setting
	local game = SSH.game
	local offWas, print = game.invitesOff, ns.Print
	ns.Print = function() end
	check(SSH.Setting("invites") == true, "hearing invites: on unless turned off")
	SSH.SettingsCmd("invites off")
	check(game.invitesOff == true and _G.TerminalShareDB.settings.invites == false, ".share settings invites off: off, remembered")
	net.Tick(SSH.INVITE_NO_GAP)
	B.invitesOff = game.invitesOff
	net.says = {}
	A:Invite(W("Bob"), "Bob", "raid")
	net.Tick(5)
	check(#net.says == 0 and next(B.offers) == nil, "...an invite then: nothing said, nothing waiting")
	SSH.SettingsCmd("invites on")
	check(not game.invitesOff, "...on again")
	ns.Print, game.invitesOff = print, offWas
end

-- what a group gets, said by the name it has here, with the location when that goes too
do
	local net = Net()
	local A = net.Add("Ann", { friends = { bob = "Bob" }, mode = "all" })
	local B = net.Add("Bob", { friends = { ann = "Ann" }, mode = "limited" })
	A:JoinGroup("raid", KEY, nil, true).code = CODE
	B:JoinGroup("raid", SSH.KeyOfCode(CODE2), "all", true).code = CODE2 -- (Bob's own raid, another group)
	A:Invite(W("Bob"), "Bob", "raid")
	net.Run()
	local yes = table.concat(SSH.AnswerCmd(B, "Ann"), " / ")
	check(not yes:find(".share raid", 1, true), "a yes to an invite named as a group of yours: no command for yours: " .. yes)
	net.Tick(2)
	check(net.Said("Bob: Share: you share this character's crafting mats and consumables, in its bags and bank in raid%-2; %.share raid%-2 all"),
		"...once joined: what you share there and how to change it, by its name here: " .. tostring(net.says[#net.says]))
	local join = SSH.JoinWithCode(B, "alts", SSH.CodeFromBytes(("c"):rep(15)))
	check(#join == 2 and join[2]:find("in alts; .share alts all", 1, true), "joined with a code: said too: " .. tostring(join[2]))
	local new = SSH.NewCmd(B, "crew")
	check(#new == 2 and new[2]:find("in crew; .share crew all", 1, true), "a group made: said too: " .. tostring(new[2]))
	B.whereOn = true
	local line = SSH.SharedLine(B, "crew")
	check(line:find("in crew, and your location;", 1, true) and line:find(".share crew location off", 1, true), "your location shared there: said, and how to stop it: " .. line)
	B.groups.crew.where = false
	check(not SSH.SharedLine(B, "crew"):find("location", 1, true), "...not when that group's own setting is off")
end

-- 1.14.0's messages, as it wrote them: a snapshot, one cut at its end, and changes with what's gone last
do
	local net = Net()
	local A = net.Add("Ann", { friends = { bob = "Bob" }, items = { [100] = 1 } })
	local B = net.Add("Bob", { friends = { ann = "Ann" } })
	for _, ep in ipairs({ A, B }) do ep:JoinGroup("default", KEY, nil, true) end
	A:Hello()
	net.Tick(5)
	local f = Up(B, "Ann").friend
	B:Receive(W("Ann"), "5D old1,1,2,Ann/b,Annalt/k!2s:0.2,1.3;")
	B:Receive(W("Ann"), "5D old1,2,2,2t:1.4!l1!all")
	check(f.items[100] == 5 and f.items[101] == 4 and f.gold == 757 and f.mode == "all" and #f.places == 2, "1.14.0's whole snapshot: read")
	B:Receive(W("Ann"), "5U old2,old1,1,1,2s:0.1;2u:0.9;2t:x!l2")
	check(f.items[100] == 1 and f.items[102] == 9 and not f.items[101] and f.gold == 758, "...its changes: read")
	B:Receive(W("Ann"), "5D old3,1,1,Ann/b!2s:0.7!!all")
	check(f.items[100] == 7 and f.n == 1 and f.gold == nil, "...one it cut to fit: read")
	-- and what this version sends has their shape: letter, version, number, pieces, then the same text
	local whole, change
	local from = #net.sent + 1
	A.me.items = { [100] = 1, [101] = 2 }
	A.friends["bob@realm"].sentParts = nil
	A:Changed()
	net.Tick(SSH.SEND_GAP + 2)
	for i = from, #net.sent do whole = whole or net.sent[i].text:match("^5D %w+,1,1,(.*)$") end
	check(whole == "Ann/b!2s:0.1;2t:0.2!!all", "a snapshot sent: 1.14.0's text: " .. tostring(whole))
	from = #net.sent + 1
	for i = 1, 20 do A.me.items[200 + i] = 1 end
	A:Changed()
	net.Tick(SSH.SEND_GAP + 2)
	from = #net.sent + 1
	A.me.items[100], A.me.items[101] = 3, nil
	A:Changed()
	net.Tick(SSH.SEND_GAP + 2)
	for i = from, #net.sent do change = change or net.sent[i].text:match("^5U %w+,%w+,1,1,(.*)$") end
	check(change == "2t:x;2s:0.3!", "changes sent: 1.14.0's text: " .. tostring(change))
end

ns.Crypto.HMAC, _G.TerminalShareDB = hmacWas, savedDB
