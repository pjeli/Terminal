local ns = select(2, ...)
local L = ns.L

-- Every registered slash command (SLASH_<NAME><n> globals), searchable with "/".
-- Typing "/reload" or "/term" fuzzy-matches; anything after the first word is passed
-- as arguments, e.g.  "/dnd back in 5"  runs  /dnd back in 5.

local function RunSlash(text)
	local eb = (ChatEdit_ChooseBoxForSend and ChatEdit_ChooseBoxForSend()) or DEFAULT_CHAT_FRAME.editBox
	ChatEdit_ActivateChat(eb)
	eb:SetText(text)
	ChatEdit_SendText(eb, 1)
	ChatEdit_DeactivateChat(eb)
end
ns.RunSlash = RunSlash

-- Every slash line is pressed by the game: the line goes on the secure macro button (as a macro would
-- run it), so a command runs the way typing it in chat runs it, never through Terminal's own (tainted)
-- chat-box route, which protected commands (/console on a protected setting) refuse. RunSlash is only
-- the fallback without a secure button.
local function Line(e, args)
	args = (args or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if args == "" then return e.name end
	return e.name .. " " .. args
end

local function SlashMacro(e)
	local line = Line(e, ns.UI and ns.UI.args)
	if e.needsArgs and line == e.name then return nil end -- (/console alone: nothing to set; says so below)
	return line
end
local SLASH_SPEC = { macro = SlashMacro }
local NeverOpen = ns.Never -- nothing has to be open first: always pressed
-- (the command alone: "/inv Bob" names someone, and the trace is pasted into bug reports)
local function SlashAfter(e) ns:Trace("slash: the game ran " .. tostring(e.name)) end

local function RunEntry(e, args) RunSlash(Line(e, args)) end

-- /console's fallback never types into the chat box: a protected setting would be refused as Terminal's
local function ConsoleDirect(e, args)
	if not args or args:match("^%s*$") then
		ns:Print(L["Usage: /console <setting> <value> %s"]:format(ns.Said(L["(find settings by name: Settings)"], L["(find settings with @cvar)"])))
		return
	end
	ns:Print(L["Couldn't hand /console to the game (in combat?). Try again out of combat."])
end

-- Shift+Enter: the line in the chat box to finish (with what you typed after it), opened by the game a moment after the
-- press (Core.lua's ChatBoxSpec), as every "put in the chat box" is; in combat, Terminal's own (ChatEntry)
local function BoxLine(e) return Line(e, ns.UI and ns.UI.args) .. " " end
local SLASH_CHATBOX = ns.ChatBoxSpec(BoxLine)
local function ChatEntry(e, args)
	local line = e.name .. " "
	if args and args ~= "" then line = line .. args end
	ChatFrame_OpenChat(line)
end

-- Emotes (/dance, /silly, /wave): the game's EMOTE<i>_CMD<j> global strings, grouped by EMOTE<i>_TOKEN. They aren't
-- SLASH_ globals (the chat box looks them up itself), so they'd never show. Numbered with gaps: walk to MAXEMOTEINDEX
-- when the client has it, else on past a run of 50 missing. A macro runs them like typing them in chat, so they use
-- the same game-pressed line (with a target selected, /wave waves at it).
local EMOTE_GAP, EMOTE_MAX = 50, 2000
local function Emotes(out, taken)
	local maxIdx = tonumber(rawget(_G, "MAXEMOTEINDEX")) or EMOTE_MAX
	local miss, word = 0, ns.GameText and ns.GameText("EMOTE", L["Emote"]) or L["Emote"]
	for i = 1, maxIdx do
		local token = rawget(_G, "EMOTE" .. i .. "_TOKEN")
		if type(token) ~= "string" then
			miss = miss + 1
			if not rawget(_G, "MAXEMOTEINDEX") and miss > EMOTE_GAP then break end
		else
			miss = 0
			local names, seen = {}, {}
			for j = 1, 9 do
				local cmd = rawget(_G, "EMOTE" .. i .. "_CMD" .. j)
				if type(cmd) ~= "string" then break end
				local l = ns.Lower(cmd)
				if cmd:sub(1, 1) == "/" and not seen[l] and not taken[l] then
					seen[l] = true
					names[#names + 1] = cmd
				end
			end
			if names[1] then
				for _, n in ipairs(names) do taken[ns.Lower(n)] = true end
				local alt = {}
				for k = 2, #names do alt[#alt + 1] = names[k] end
				out[#out + 1] = {
					key = "EMOTE_" .. token,
					name = names[1],
					icon = "Interface\\Icons\\Spell_Shadow_SoothingKiss",
					detail = (#alt > 0 and (table.concat(alt, "  ") .. "  ") or "") .. word,
					text = "emote " .. ns.Lower(token) .. " " .. table.concat(alt, " "),
					tip = word .. (#alt > 0 and ("\n" .. L["Aliases: %s"]:format(table.concat(alt, ", "))) or ""),
					emote = token,
					secure = SLASH_SPEC, isOpen = NeverOpen, after = SlashAfter,
					activate = RunEntry, secondary = ChatEntry, secondarySecure = SLASH_CHATBOX, secondaryIsOpen = ns.ChatBoxNeverOpen,
				}
			end
		end
	end
end
ns.SlashEmotes = Emotes

local cached, cachedCount -- the list, and how many handlers SlashCmdList had when it was made

ns:RegisterProvider("slash", {
	label = L["Slash"],
	color = "ff33ff99",
	aliases = { "slash", "command", "cmd" },
	explicit = true,
	refreshOnOpen = true, -- other addons register commands whenever they load
	collect = function()
		-- walking all of _G is slow: only when a handler was added since (an addon loaded)
		local count = 0
		for _ in pairs(SlashCmdList or {}) do count = count + 1 end
		if cached and count == cachedCount then return cached end
		local groups = {}
		for key, val in pairs(_G) do
			if type(key) == "string" and type(val) == "string" and val:sub(1, 1) == "/" then
				local base, idx = key:match("^SLASH_(.-)(%d+)$")
				if base then
					local g = groups[base] or {}
					groups[base] = g
					g[tonumber(idx)] = val
				end
			end
		end

		local out = {}
		for base, g in pairs(groups) do
			local idxs = {}
			for i in pairs(g) do idxs[#idxs + 1] = i end
			table.sort(idxs)
			local names = {}
			for _, i in ipairs(idxs) do names[#names + 1] = g[i] end
			local alt = {}
			for i = 2, #names do alt[#alt + 1] = names[i] end
			out[#out + 1] = {
				key = base,
				name = names[1],
				icon = "Interface\\Icons\\INV_Misc_Note_01",
				detail = table.concat(alt, "  "),
				text = base:lower() .. " " .. table.concat(alt, " "),
				tip = L["Handler: %s"]:format(base) .. "\n" .. L["Aliases: %s"]:format(#alt > 0 and table.concat(alt, ", ") or L["none"]),
				secure = SLASH_SPEC, isOpen = NeverOpen, after = SlashAfter, -- (the game presses the line)
				activate = RunEntry, -- (no secure button: the chat box)
				-- Shift+Enter: drop it in the chat box instead of running it
				secondary = ChatEntry, secondarySecure = SLASH_CHATBOX, secondaryIsOpen = ns.ChatBoxNeverOpen,
			}
		end
		-- /console isn't always one of the SLASH_ globals (the chat box handles it itself): its row is added when
		-- missing. It needs a setting and a value (Console settings / @cvar list them)
		local console
		for _, e in ipairs(out) do if e.name == "/console" then console = e break end end
		if not console then
			console = { key = "CONSOLE", name = "/console", icon = "Interface\\Icons\\INV_Misc_Note_01", detail = "",
				text = "console cvar setting", secure = SLASH_SPEC, isOpen = NeverOpen, after = SlashAfter,
				secondary = ChatEntry, secondarySecure = SLASH_CHATBOX, secondaryIsOpen = ns.ChatBoxNeverOpen }
			out[#out + 1] = console
		end
		console.needsArgs, console.activate = true, ConsoleDirect
		-- emotes last: a real slash command of the same name wins
		local taken = {}
		for _, e in ipairs(out) do
			taken[ns.Lower(e.name)] = true
			for n in (e.detail or ""):gmatch("/%S+") do taken[ns.Lower(n)] = true end
		end
		Emotes(out, taken)
		console.detail = (console.detail ~= "" and (console.detail .. "  ") or "") .. L["set a console setting"]
		cached, cachedCount = out, count
		return out
	end,
})
