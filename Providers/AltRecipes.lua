local ns = select(2, ...)
local L = ns.L

-- What your other characters can craft (@altrecipe, 1.15.10): "which alt can make thorium belt", "what can my alts
-- craft", "what can plamen warr make". Professions.lua keeps each character's recipes as its profession windows open
-- (db.recipes, by GUID); this list reads the others', a row for each recipe of each character. An alt shows up once its
-- professions were opened on it with Terminal installed. Who it is: MA.WhoOf (the names Terminal's own notes have).
-- Only asked for (explicit): your own recipes are @recipe. Enter lists its mats, Shift+Enter puts its link in the chat
-- box.

local AR = {}
ns.AltRecipes = AR

local Lower, Str, Safe = ns.Lower, ns.Str, ns.Safe

local function Link(e)
	return Str(Safe(C_TradeSkillUI and C_TradeSkillUI.GetRecipeLink, e.recipeID))
		or Str(Safe(C_Spell and C_Spell.GetSpellLink, e.recipeID)) or tostring(e.name)
end
local function Mats(e) if ns.UI and ns.UI.WalkTo then ns.UI:WalkTo(ns.Pipes.Phrase(tostring(e.name), "mats"), e) end end
local function LinkInChat(e) ns.LinkInChat(Link(e)) end
local CHATBOX

--- Your other characters with recipes kept: fn(guid, name, its professions).
local function EachAlt(fn)
	local me, all = ns.PlayerGUID(), ns.db and ns.db.recipes
	if not me or type(all) ~= "table" then return end -- (not said yet who you are: your own would be listed as an alt's)
	local MA = ns.Mail
	for guid, store in pairs(all) do
		if guid ~= me and type(guid) == "string" and guid:find("^Player%-") and type(store) == "table" and next(store) then
			fn(guid, MA and MA.WhoOf and MA.WhoOf(guid) or L["an alt"], store)
		end
	end
end

function AR.Rows()
	CHATBOX = CHATBOX or ns.ChatBoxSpec(Link)
	local out = {}
	EachAlt(function(guid, who, store)
		for _, pd in pairs(store) do
			local prof = type(pd) == "table" and Str(pd.name) or nil
			for _, r in ipairs(prof and type(pd.list) == "table" and pd.list or {}) do
				if type(r) == "table" and Str(r.name) and r.learned ~= false and not (ns.Camp and ns.Camp.IsCampName(Lower(r.name))) then
					out[#out + 1] = {
						key = guid .. ":" .. tostring(r.id), name = r.name, icon = r.icon,
						detail = ns.Join(ns.DETAIL_SEP, who, prof), text = who .. " " .. prof .. " " .. (pd.parent or ""),
						recipeID = r.id, reagents = r.reagents, makesItem = r.item, profName = pd.parent or prof, crafter = who,
						getLink = Link, activate = Mats, staysOpen = true,
						secondary = LinkInChat, secondarySecure = CHATBOX, secondaryIsOpen = ns.ChatBoxNeverOpen,
					}
				end
			end
		end
	end)
	table.sort(out, function(a, b)
		if a.name ~= b.name then return a.name < b.name end
		if a.crafter ~= b.crafter then return a.crafter < b.crafter end
		return a.key < b.key
	end)
	return out
end

ns:RegisterProvider("altrecipe", {
	label = L["Alt's recipe"],
	color = "ff5fb58c", -- (a deeper green of the recipes' mint)
	aliases = { "altrecipe", "altrecipes", "altcraft", "altcrafts" },
	explicit = true, lazy = true, -- (only asked for: a plain search is about this character)
	idleDrop = 600,
	collect = AR.Rows,
})

----------------------------------------------------------------------
-- In plain words
----------------------------------------------------------------------

local ALT = { alt = true, alts = true, character = true, characters = true, toon = true, toons = true, ["alt's"] = true, ["alts'"] = true }
local MAKE = { craft = true, crafts = true, make = true, makes = true, create = true, creates = true, cook = true, cooks = true,
	brew = true, smelt = true, know = true, knows = true, known = true, recipe = true, recipes = true, enchant = true }
-- "character" is yours too: another one after these words only ("can my character make a macro" isn't this)
local WHICH = { which = true, what = true, another = true, other = true }
-- "who can make a group": nothing a recipe makes
local NOT_MADE = { group = true, groups = true, guild = true, macro = true, macros = true, party = true, raid = true, portal = true, portals = true,
	character = true, characters = true }
local FILL = {}
for w in ([[i which what who can could of my the a an any do does is are that there have has other for to on me show list all your
	anyone how with some craftable list learned by]]):gmatch("%S+") do FILL[w] = true end

--- The name of your character called this (lowercase), whole or its first; nil when none is.
function AR.Named(who)
	local hit
	EachAlt(function(_, name)
		local ln = Lower(name)
		if ln == who or ln:match("^%S+") == who then hit = ln end
	end)
	return hit
end

--- The question: { words = the words of what's made (or the character's name) }, or nil.
function AR.Question(text)
	local t = ns.QuestionText(text)
	if not t then return nil end
	-- "what can plamen warr craft": one of your characters by name, whole or its first
	local who = t:match("^what can (.+) craft$") or t:match("^what can (.+) make$") or t:match("^what does (.+) craft$")
	local hit = who and AR.Named(who)
	if hit then return { words = { hit }, who = true } end
	-- ("what can i craft for my alt": yours, for another: the other way round)
	if t:find(" for my alts?$") or t:find(" for an alt$") or t:find(" for my other ") then return nil end
	local asked = t:find("^who can ") ~= nil or t:find("^who knows ") ~= nil or t:find("^who makes ") ~= nil
	local alt, make, words, before = false, false, {}, nil
	for w in t:gmatch("%S+") do
		if ALT[w] then
			if w ~= "character" or WHICH[before] then alt = true end
		-- (each of them: "which recipes can my alts make"; an enchant's name keeps its own word)
		elseif MAKE[w] and not (make and w == "enchant") then make = true
		elseif asked and NOT_MADE[w] then return nil
		elseif not FILL[w] then words[#words + 1] = w end
		before = w
	end
	if not make or not (alt or (asked and #words > 0)) then return nil end
	return { words = words }
end

--- (docs/QUESTIONS.md 4.1: the line is the answer and its Alt+`)
function AR.Line(q) return ("@altrecipe " .. table.concat(q.words, " ")):gsub("%s+$", "") .. " " end

-- do you know it yourself? (its words in a recipe's name)
local function Mine(q)
	if #q.words == 0 or q.who then return false end
	for _, e in ipairs(ns.providers.recipes and ns:GetEntries(ns.providers.recipes) or {}) do
		if e.recipeID then
			local ln, all = Lower(e.name), true
			for _, w in ipairs(q.words) do if not ln:find(w, 1, true) then all = false break end end
			if all then return true end
		end
	end
	return false
end
function AR.Footer(q)
	return ns.Join(ns.DETAIL_SEP, L["What your alts can craft"], Mine(q) and L["you can craft it yourself"] or nil)
end
function AR.None(q)
	local any = false
	EachAlt(function() any = true end)
	local said = not any and L["No alt's recipes known yet: open its professions once on each character"]
		or L["No alt known to craft that (an alt's recipes are known once you opened its professions on it)"]
	return { ns.NoteRow(ns.Join(ns.DETAIL_SEP, said, Mine(q) and L["you can craft it yourself"] or nil)) }
end
