-- Terminal's page in OneForAll's window (1.12.2, the player's ask; Providers/Integrations/OneForAll/Page.lua): registered
-- through its public API (OneForAll_API.RegisterPanel); shown, the terminal opens docked in it (the page's child, its
-- width, the rows that fit, not dragged, no .zen), closed it rests where it was; in combat only the bar opens it;
-- without the API: no page.
local T = ...
local ns, UI, check, FlushAll = T.ns, T.UI, T.check, T.FlushAll
local I, OA, L = ns.Integrations, ns.OneForAll, ns.L

io.write("[oneforall: Terminal's page in its window]\n")
do
	local save = { api = rawget(_G, "OneForAll_API"), lib = rawget(_G, "OneForAll"), failed = I.failed, on = OA.on,
		added = OA.pageAdded, page = OA.page, combat = _G.InCombatLockdown, point = ns.db.point, panelsAdded = OA.panelsAdded,
		extras = ns.PanelExtras }
	if UI:IsShown() then UI:HideNow() end
	UI:Open("")
	UI:HideNow()
	local frame = UI.frame
	local fsave = { SetParent = rawget(frame, "SetParent"), GetParent = rawget(frame, "GetParent"), w = frame.w }
	frame.SetParent = function(self, p) self.parentSet = p end
	frame.GetParent = function(self) return self.parentSet or UIParent end
	-- (closed as the game closes it: its OnHide runs, which the harness's Hide doesn't do)
	local function Close()
		UI:HideNow()
		local f = frame:GetScript("OnHide")
		if f then f(frame) end
	end
	local ok, err = pcall(function()
		local spec
		_G.OneForAll = { UI = { panels = {} } }
		_G.OneForAll_API = { version = 1, RegisterPanel = function(s) spec = s; return true end }
		I.failed, OA.on, OA.pageAdded = {}, nil, nil
		ns.PanelExtras = {}
		OA.Forget()
		I._.SetupOneForAll()
		check(OA.pageAdded == true and type(spec) == "table", "registered through OneForAll_API")
		check(spec and spec.addon == "Terminal" and spec.key == "terminal" and spec.label == "Terminal" and #spec.desc <= 120
			and type(spec.create) == "function" and spec.settings == nil, "its page: addon, key, label, a short line, create")
		local lines = table.concat(ns.commands.integrations.run(""), "\n")
		check(lines:find(L["Terminal's page in its window (its plugins tab)"], 1, true), ".integrations says so: " .. lines)

		-- made: the page in sight, the terminal opens in it a frame later
		local panel = CreateFrame("Frame")
		panel.w, panel.h = 1000, 640
		panel:Show()
		spec.create(panel)
		check(not UI:IsShown(), "not before it's laid out")
		FlushAll()
		check(UI:IsShown() and UI.dock == panel, "opened docked in the page")
		check(frame.parentSet == panel, "the page's child")
		local t = ns.Theme.Get()
		check(math.abs(frame.w - (1000 - 2 * UI.DOCK_PAD) / t.scale) < 0.01, "as wide as the page less its margins: " .. tostring(frame.w))
		check(frame.lastPoint and frame.lastPoint[1] == "TOP" and frame.lastPoint[2] == panel, "at the page's top")
		local before = ns.db.point
		UI:DragStart(frame)
		UI:DragStop(frame)
		check(UI.drag == nil and ns.db.point == before, "not dragged, its spot not kept")
		check(ns.Zen.Opened() == false, ".zen leaves the interface as it is")

		-- a short page: fewer rows
		local full = UI.layout.ROWS
		panel.h = 260
		panel:GetScript("OnSizeChanged")(panel)
		check(UI.layout.ROWS < full and UI.layout.ROWS >= 1, "rows as many as fit: " .. UI.layout.ROWS .. " of " .. full)
		panel.h = 640
		panel:GetScript("OnSizeChanged")(panel)

		-- closed: undocked; its own key opens it where it rests, its width again
		Close()
		check(UI.dock == nil, "closed: no longer docked")
		UI:Open("")
		check(frame.parentSet == UIParent and frame.w == t.width, "the next run where it rests, its own width: " .. tostring(frame.w))
		check(frame.lastPoint and frame.lastPoint[2] == UIParent, "placed on the screen again")
		-- the page shown while it's open: it moves in
		panel:GetScript("OnShow")(panel)
		check(UI.dock == panel and frame.parentSet == panel, "moved into the page")
		Close()

		-- in combat: shown, it doesn't open by itself; the bar's click does
		_G.InCombatLockdown = function() return true end
		panel:GetScript("OnShow")(panel)
		check(not UI:IsShown(), "in combat: not opened by itself")
		OA.pageBar:GetScript("OnClick")(OA.pageBar)
		check(UI:IsShown() and UI.dock == panel, "in combat: the bar opens it")
		_G.InCombatLockdown = save.combat
		Close()
		-- the page out of sight: nothing opened
		panel:Hide()
		check(OA.OpenInPage() == false and not UI:IsShown(), "page not in sight: nothing")

		-- an API that refuses, an older OneForAll without it: no page
		_G.OneForAll_API = { version = 1, RegisterPanel = function() return false, "key: already registered" end }
		OA.on, OA.pageAdded = nil, nil
		I._.SetupOneForAll()
		check(not OA.pageAdded, "refused: no page")
		_G.OneForAll_API = nil
		OA.on = nil
		I._.SetupOneForAll()
		check(not OA.pageAdded and OA.API() == nil, "without the API: no page")
	end)
	_G.InCombatLockdown = save.combat
	if UI:IsShown() then UI:HideNow() end
	UI.dock = nil
	frame.SetParent, frame.GetParent, frame.parentSet = fsave.SetParent, fsave.GetParent, nil
	UI.dockedIn = nil
	UI:ApplyTheme()
	_G.OneForAll_API, _G.OneForAll = save.api, save.lib
	I.failed, OA.on, OA.pageAdded, OA.page, ns.db.point = save.failed, save.on, save.added, save.page, save.point
	OA.panelsAdded, ns.PanelExtras = save.panelsAdded, save.extras
	OA.Forget()
	if not ok then check(false, "oneforall_page: " .. tostring(err)) end
end
