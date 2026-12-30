local ns = ForeverGoUI
if not (ns and ns.app) then return end

-- The hub's Buttons page (design §2.4): every button by cluster (Spellwheel cluster, quick buttons, pet ring). Tapping one opens
-- its card at the top: size (its element scale), visible, and what it does. Quick buttons change their action and can be removed;
-- Bags and the target buttons can run a spell or macro instead of their own (Buttons.SetButtonAction). The app's keys are moved
-- and sized in Edit Mode, the quick button grid on the Layout page. The hub is closed in combat; every change lands out of combat.
local Buttons = ns.Buttons
local HINT = ns.L("Tap a button to change it.")
local DOES = {
	menu = ns.L("Opens the menu"), stance = ns.L("Your stances and forms"), totems = "Your totems. Hold one to change it.", pet = ns.L("Your pet's actions"),
	["key:JUMP"] = ns.L("Jump"), ["key:MIC"] = ns.L("Voice chat"),
}

local selected, register

local function cluster(id, def)
	if ns.Fixed(def) then return nil end
	if id == "pet" then return "pet" end
	if id:match("^quick:") then return "quick" end
	if def.link == "wheel" or id:match("^key:") then return "wheel" end
end

local function defOf(id)
	for _, def in ipairs(ns.Elements()) do if def.id == id then return def end end
end

local function select(id)
	selected = id
	register()
end

local function quickCount() return ns.char and ns.char.quick.n or 0 end

local function actionName(entry)
	if not entry then return ns.L("Empty") end

	local kind, id = entry.kind, entry.id
	if kind == "spell" then return entry.name or ns.L("Spell") end
	if kind == "item" then return GetItemInfo and GetItemInfo(id) or ns.L("Item") end

	return entry.name or tostring(id)
end

-- Our spellbook as a picker: a tap there runs apply(item) and comes back here.
local function pick(def, apply)
	ns.Actions.Pick(def.name, function(item)
		apply(item)
		ns.Hub.Open("buttons")
	end)
	ns.Book.Open()
end

local function placeQuick(i) return function(item) Buttons.SetQuick(i, ns.Slotless.FromBook(item)) end end

local function setPlace(id, key, value)
	local place = ns.Place(id)
	place[key] = value
	ns.SetPlace(id, place)
end

local function onGrid() return ns.GridEdit ~= nil and ns.Grid.On() end

local function card(ui, def)
	local id = def.id
	ui.Section(def.name)
	if id:match("^key:") then
		ui.Info(ns.L("Does"), function() return DOES[id] or "" end, { desc = ns.L("The app's key: move and size it on the Layout page") })
		return ui.Button(ns.L("Close"), function() select(nil) end)
	end

	if not (onGrid() and ns.Grid.Has(id)) then
		ui.Stepper("button:scale", ns.L("Size"), {
			min = def.minScale * 100, max = def.maxScale * 100, step = 5, unit = "%", fmt = "%.0f",
			get = function() return (ns.Place(id).scale or 1) * 100 end, set = function(v) setPlace(id, "scale", v / 100) end,
		})
		ui.Toggle("button:visible", ns.L("Visible"), {
			get = function() return ns.Place(id).visible ~= false end, set = function(v) setPlace(id, "visible", v) end,
			disabled = id == "menu" and function() return ns.L("The way to this menu") end or nil,
		})
	end

	local i = tonumber(id:match("^quick:(%d+)$"))
	if i then
		ui.Info(ns.L("Action"), function() return actionName(Buttons.QuickEntry(i)) end)
		ui.Button(ns.L("Change action"), function() pick(def, placeQuick(i)) end)
		ui.Button(ns.L("Remove button"), function()
			if ns.RemoveQuick(i) then select(nil) end
		end)
	elseif Buttons.Customizable(id) then
		ui.Info(ns.L("Action"), function()
			local cfg = Buttons.ButtonAction(id)
			return cfg and cfg.name or ns.L("Its own")
		end)
		ui.Button(ns.L("Choose spell or macro"), function()
			pick(def, function(item)
				local cfg = ns.Actions.Describe(item)
				if cfg then Buttons.SetButtonAction(id, cfg) end
			end)
		end)
		ui.Button(ns.L("Use its own action"), function() Buttons.SetButtonAction(id, nil) end, { disabled = function() return not Buttons.ButtonAction(id) and "" or nil end })
	else
		ui.Info(ns.L("Does"), function() return DOES[id] or "" end)
	end
	ui.Button(ns.L("Close"), function() select(nil) end)
end

local function list(ui, kind)
	for _, def in ipairs(ns.Elements()) do
		local id = def.id
		if cluster(id, def) == kind then ui.Button(def.name, function() select(id) end) end
	end
end

local function buildPet(ui)
	ui.Section(ns.L("Pet"))
	ui.Toggle("petCluster", ns.L("Pet ring"))
	list(ui, "pet")
end

local function build(_, ui)
	local def = selected and defOf(selected)
	local kind = def and cluster(selected, def)
	if kind and not (onGrid() and kind == "quick") then card(ui, def) end

	ui.Section(onGrid() and ns.L("Buttons") or ns.L("Spellwheel cluster"))
	list(ui, "wheel")
	if onGrid() then
		ui.Info("", nil, { desc = ns.L("Spells and quick buttons are added, sized and removed in Edit Mode.") })
		return buildPet(ui)
	end

	ui.Section(ns.L("Quick buttons"))
	ui.Toggle("quickButtons", ns.L("Quick buttons"))
	ui.Stepper("quickCount", ns.L("How many"), {
		min = 0, max = Buttons.MAX_QUICK, parent = "quickButtons", get = quickCount,
		set = function(v)
			local ok = v > quickCount() and ns.AddQuick() or v < quickCount() and ns.RemoveQuick(quickCount())
			if not ok then return false, ns.L("Not now") end

			register()
		end,
	})
	list(ui, "quick")
	buildPet(ui)
end

local SPEC = { title = ns.L("Buttons"), icon = "Interface\\AddOns\\ForeverGo\\Art\\tab_buttons", order = 30, hint = HINT, build = build }
register = function() ns.Hub.AddPage("buttons", SPEC) end
register()

local was = false
ns.Listen("FWT_GRID", function()
	if onGrid() == was then return end

	was = onGrid()
	register()
end)
