-- Lists of items you needn't have (@writ, @lockbox, @crate...) while the game still loads their names (1.16.14, a player's
-- self-test: @writ and @lockbox 0 rows, and nothing said so): Questie's names meanwhile; without them the list says it's
-- loading, and .selftest asks again (Core/Util.lua's NameWait: Known, Busy).
local T = ...
local ns, check = T.ns, T.check
local L, I = ns.L, ns.Integrations
io.write("[names known: lists of items whose names aren't loaded yet]\n")

local was = { name = C_Item.GetItemNameByID, ask = C_Item.RequestLoadItemDataByID, field = rawget(I, "ItemField") }
local game, questie, asked = {}, false, 0
C_Item.GetItemNameByID = function(id) return game[id] end
C_Item.RequestLoadItemDataByID = function() asked = asked + 1 end
I.ItemField = function(id, f) if questie and f == "name" then return "Questie's " .. id end return nil end

local ok, err = pcall(function()
	for _, c in ipairs({ { "writ", ns.Writs.names, #ns.Writs.DATA, function(i) return ns.Writs.DATA[i][3] end },
		{ "lockbox", ns.Lockboxes.names, #ns.Lockboxes.BOXES / 2, function(i) return ns.Lockboxes.BOXES[i * 2 - 1] end } }) do
		local id, w, all, Item = c[1], c[2], c[3], c[4]
		local p = ns.providers[id]
		local function Count() ns:Changed(id) return #ns:GetEntries(p) end
		T.FlushAll()
		for k in pairs(w.asked) do w.asked[k] = nil end
		game, questie = {}, false
		check(Count() == 0 and p.busy() == L["Loading item names..."], "@" .. id .. ": no name yet: it says it's loading")
		-- Questie knows them: all there, nothing to wait for
		questie = true
		for k in pairs(w.lacks) do w.lacks[k] = nil end
		check(Count() == all and p.busy() == nil, "@" .. id .. ": Questie's names meanwhile: " .. #ns:GetEntries(p) .. " of " .. all)
		-- the game's own name wins once it's in
		game[Item(1)] = "The game's"
		local found
		Count()
		for _, e in ipairs(ns:GetEntries(p)) do if e.itemID == Item(1) then found = e.name end end
		check(found == "The game's", "@" .. id .. ": the game's name once it's in: " .. tostring(found))
		-- none ever comes: given up on, and no longer "loading"
		questie, game = false, {}
		T.FlushAll()
		for k in pairs(w.asked) do w.asked[k] = nil end
		Count()
		check(p.busy() ~= nil, "(@" .. id .. " waits again)")
		for _ = 1, 3 do T.FlushAll(); Count() end
		check(p.busy() == nil, "@" .. id .. ": names that never come: it stops saying it's loading")
	end
	check(asked > 0, "the game was asked")
end)

C_Item.GetItemNameByID, C_Item.RequestLoadItemDataByID, I.ItemField = was.name, was.ask, was.field
T.FlushAll()
for _, w in ipairs({ ns.Writs.names, ns.Lockboxes.names }) do for k in pairs(w.asked) do w.asked[k] = nil end end
ns.Writs.ForgetAsked()
ns:Changed("writ"); ns:Changed("lockbox")
check(ok, "names known: " .. tostring(err))
