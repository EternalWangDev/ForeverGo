local ns = ForeverGoUI
if not (ns and ns.app) then return end

-- Hub pages Windows/HUD, Feel and App link. Labels and ranges come from ns.OPTION_ROWS (Options.lua). A row greys while any
-- master above it is off: the parent chain of the app's Touch controls screen (AccountSettingsScreens.kt TOUCH_GROUPS).
-- Launch CVar keys are only stored here: the app writes them to Config.wtf before the next launch (Feel.lua), never SetCVar.

local LAUNCH_NOTE = ns.L("Applies next time the game starts")
local APP_NOTE = ns.L("Set in the ForeverGo app: Settings > Touch controls")
local WINDOWS = { "winCharacter", "winSpells", "winMap", "winSocial", "winGroup", "winCollections", "winNpc", "winBank", "winMenus", "winOther" }
local LAUNCH = { feelTargeting = true, feelCamera = true, autoLoot = true, castOnDown = true, bigNameplates = true, hideTutorials = true, combinedBags = true }

local PARENT = { oneWindow = "dockLeft", windowScale = "dockLeft", dim = "dockLeft", dimAlpha = "dim", bigClose = "dockLeft", winSideFit = "dockLeft" }
for _, key in ipairs(WINDOWS) do PARENT[key] = "dockLeft" end
for _, key in ipairs({ "hudTracker", "hudMinimap", "hudBuffs", "hudChat", "hudMicroMenu", "hudOneBox" }) do PARENT[key] = "hud" end
PARENT.questBox, PARENT.combinedBags, PARENT.bagScale, PARENT.chatPreviewLines = "hudTracker", "bags", "bags", "chatPreview"

local APP_ROWS = {
	{ "touch", ns.L("Touch mode") }, { "addonUi", ns.L("Touch-friendly windows and HUD") }, { "uiMode", ns.L("UI mode") },
	{ "stick", ns.L("Movement stick") }, { "stickAutoRun", ns.L("Stick auto-run") }, { "mic", ns.L("Voice button") },
	{ "keyButtons", ns.L("Jump and Use buttons") }, { "modLatch", ns.L("Shift, Ctrl and Alt buttons") },
	{ "twoFingerTurn", ns.L("Two-finger turn") }, { "padHandoff", ns.L("Hide controls with a controller") }, { "haptics", ns.L("Vibration") },
	{ "padKeyboard", ns.L("Controller keyboard") }, { "padVoice", ns.L("Controller voice") },
}

local OPTION = {}
for _, row in ipairs(ns.OPTION_ROWS) do if row.key then OPTION[row.key] = row end end

local function active(key)
	local parent = PARENT[key]

	return not parent or (not not ns.Get(parent) and active(parent))
end

local function add(ui, key)
	local spec = OPTION[key]
	local opts = { desc = LAUNCH[key] and LAUNCH_NOTE or nil, disabled = PARENT[key] and function() return not active(key) and "" or nil end }
	if spec.kind ~= "slider" then return ui.Toggle(key, spec.label, opts) end

	opts.min, opts.max, opts.step = spec.min, spec.max, spec.step
	if key == "windowScale" then
		opts.min, opts.max, opts.step, opts.unit = spec.min * 100, spec.max * 100, spec.step * 100, "%"
		opts.get, opts.set = function() return ns.Get(key) * 100 end, function(v) return ns.Set(key, v / 100) end
	end
	return ui.Stepper(key, spec.label, opts)
end

-- groups: { { title, key, key, ... }, ... }
local function addGroups(ui, groups)
	for _, group in ipairs(groups) do
		ui.Section(group[1])
		for i = 2, #group do add(ui, group[i]) end
	end
end

local function show(v)
	if type(v) == "boolean" then return v and ns.L("On") or ns.L("Off") end

	return tostring(v)
end

local function save()
	if InCombatLockdown() then return ns.Print(ns.L("Save & reload after combat")) end

	-- ReloadUI from a hub button is forbidden on this client; the confirm's secure /reload button is not.
	ns.Confirm(ns.L("Reload the UI to save these settings?"), ReloadUI, RELOADUI or ns.L("Reload UI"), CANCEL)
end

ns.Hub.AddPage("windows", { title = ns.L("Windows/HUD"), icon = "Interface\\AddOns\\ForeverGo\\Art\\tab_windows", order = 50, hint = ns.L("Changes apply now; in combat they wait until it ends."), build = function(_, ui)
	addGroups(ui, {
		{ ns.L("Windows"), "dockLeft", "oneWindow", "windowScale", "dim", "dimAlpha", "bigClose", "winSideFit", "itemMenu" },
		{ ns.L("Which windows dock"), unpack(WINDOWS) },
		{ ns.L("Bags"), "bags", "bagScale" },
		{ ns.L("HUD"), "hud", "hudTracker", "questBox", "hudMinimap", "hudBuffs", "hudChat", "hudMicroMenu", "hudHideBars", "hudUnitFrames", "hudOneBox" },
		{ ns.L("Chat"), "chatPreview", "chatPreviewLines" },
	})
end })

ns.Hub.AddPage("feel", { title = ns.L("Feel"), icon = "Interface\\AddOns\\ForeverGo\\Art\\tab_feel", order = 70, build = function(_, ui)
	addGroups(ui, {
		{ "Interface style", "touchStyle", "padStyle" },
		{ ns.L("Game feel"), "feelTargeting", "feelCamera", "autoLoot", "castOnDown", "bigNameplates", "hideTutorials", "combinedBags" },
		{ ns.L("Movement stick"), "stickLock" },
	})
	ui.Section(ns.L("Main button"))
	ui.Toggle("questSteps", ns.L("Quest steps"), { desc = ns.L("With a quest window open, the main button opens, accepts and turns in quests one tap at a time") })
	ui.Toggle("blizzInteract", ns.L("Use Blizzard interact (experimental)"), { desc = ns.L("The main button presses Blizzard's controller Interact button") })
	ui.Section(ns.L("Vibration"))
	ui.Toggle("haptics", ns.L("Vibration for combat, low health and alerts"))
end })

ns.Hub.AddPage("app", { title = ns.L("App link"), icon = "Interface\\AddOns\\ForeverGo\\Art\\tab_app", order = 90, hint = ns.L("What the ForeverGo app sent. Change these in the app."), build = function(_, ui)
	local app = ns.app
	local screen = type(app.screen) == "table" and app.screen or {}
	ui.Section(ns.L("Session"))
	ui.Info(ns.L("Mode"), function() return ns.SessionMode and ns.SessionMode() or ns.Session() and ns.L("Touch") or ns.L("Controller or desktop") end)
	ui.Info(ns.L("App settings"), function() return (ns.L("v%s, stamp %s")):format(tostring(app.v or 3), tostring(app.stamp or 0)) end)
	ui.Info(ns.L("Screen"), function() return ("%sx%s, %s"):format(tostring(screen.w or "?"), tostring(screen.h or "?"), tostring(screen.density or "?")) end)
	ui.Info(ns.L("Beacon"), function() return ns.BeaconBits and ns.BeaconBits() or "-" end)

	ui.Section(ns.L("Touch controls"))
	for _, row in ipairs(APP_ROWS) do ui.Info(row[2], function() return show(ns.Get(row[1])) end, { desc = APP_NOTE }) end

	ui.Section(ns.L("Save"))
	ui.Info(ns.L("Changes"), function() return ns.IsDirty() and ns.L("Not saved yet") or ns.L("All saved") end, { desc = ns.L("Written to disk on a reload or logout") })
	ui.Button(ns.L("Save & reload"), save, { disabled = function() return not ns.IsDirty() and "" or nil end })
	ui.Button(ns.L("Re-sync with the app"), function() ns.Fire("FWT_ENABLED", ns.Session()) end)
end })
