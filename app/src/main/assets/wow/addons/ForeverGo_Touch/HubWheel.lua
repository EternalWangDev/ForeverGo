local ns = ForeverGoUI
if not (ns and ns.app) then return end

-- The hub's Spellwheel page (design §2.4). Geometry rows go through Wheel.SetGeo: a refusal (the 4 dp gap guard) keeps the
-- value and shows why under the stepper. The hub is closed in combat; a change made from elsewhere then lays out after it.
local Wheel = ns.Wheel
local LIMITS = Wheel.LIMITS
local HINT = ns.L("Changes apply now; in combat they apply after combat.")
local SYNC_TEXT = ns.L("Copy the spells on your action bars to the Spellwheel? They replace the spells in the same places on the wheel. Empty bar slots change nothing.")

local register

-- mul shows a value scaled (the cluster scale as a percent); steps and limits come from Wheel.LIMITS.
local function stepper(ui, key, label, opts, mul)
	mul = mul or 1
	local limit = LIMITS[key]
	opts.min, opts.max, opts.step = limit[1] * mul, limit[2] * mul, limit[3] * mul
	opts.get = function() return Wheel.GetGeo()[key] * mul end
	opts.set = function(v) return Wheel.SetGeo({ [key] = v / mul }) end

	return ui.Stepper(key, label, opts)
end

local function dp(ui, key, label, desc) return stepper(ui, key, label, { unit = " dp", desc = desc }) end

-- Linking or reset changes which rows exist and clears stale refusals, so the page is built again.
local function setLink(on)
	local ok, why = Wheel.SetGeo({ linkSlots = on })
	if not ok then return ns.Print(why) end

	register()
end

-- Combat can start while the dialog is open, so the sync may still refuse.
local function sync()
	local ok, why = Wheel.SyncBars()
	ns.Print(ok and ns.L("Spellwheel synced from your action bars") or why)
end

local function onGrid() return ns.GridEdit ~= nil and ns.Grid.On() end

local function switch(ui) ui.Toggle("wheel", ns.L("Action bars"), { desc = ns.L("The spellwheel or the grid. Also in the quick menu.") }) end

-- What the grid shares with the wheel; the rest of this page shapes the wheel only.
local function buildGrid(ui)
	ui.Section(ns.L("Button grid"))
	switch(ui)
	ui.Button(ns.L("Assign spells"), function() ns.Book.Open() end)
	ui.Info(ns.L("Tap a grid button, then a spell"), nil, { desc = ns.L("Tap the same button again to cancel.") })
	ui.Button(ns.L("Edit Mode"), function() ns.EditMode.Enter() end)
	ui.Toggle("wheelHoldMove", ns.L("Hold to move spells"), { desc = ns.L("Hold for the tooltip, then drag. Turn off for drags up or down.") })
	ui.Toggle("lockButtons", ns.L("Lock spell and quick buttons"), { desc = ns.L("Blocks moving actions even after a hold. Shift overrides the lock.") })
end

local function build(_, ui)
	if onGrid() then return buildGrid(ui) end

	ui.Section(ns.L("Spellwheel"))
	switch(ui)
	ui.Button(ns.L("Assign spells"), function() ns.Book.Open() end, { parent = "wheel" })
	ui.Info(ns.L("Tap a wheel slot, then a spell"), nil, { desc = ns.L("Tap the same slot again to cancel.") })
	ui.Button(ns.L("Undo last wheel change"), function() Wheel.Undo() ns.Hub.Refresh() end,
		{ disabled = function() if not Wheel.CanUndo() then return "" end end })
	stepper(ui, "scale", ns.L("Cluster scale"), { unit = "%", fmt = "%.0f" }, 100)
	ui.Button(ns.L("Sync from Action Bars"), function() ns.Confirm(SYNC_TEXT, sync, ns.L("Sync"), CANCEL) end)

	ui.Section(ns.L("Buttons"))
	stepper(ui, "mainSize", ns.L("Main button size"), { unit = " dp" })
	ui.Toggle("linkSlots", ns.L("Same size for both rows"), { get = function() return Wheel.GetGeo().linkSlots end, set = setLink })
	if Wheel.GetGeo().linkSlots then
		dp(ui, "innerSlot", ns.L("Spell button size"))
	else
		dp(ui, "innerSlot", ns.L("Inner row size"))
		dp(ui, "outerSlot", ns.L("Outer row size"))
	end
	stepper(ui, "innerN", ns.L("Inner row buttons"), {})
	stepper(ui, "outerN", ns.L("Outer row buttons"), { desc = ns.L("0 turns the row off") })
	ui.Toggle("wheelHoldMove", ns.L("Hold to move wheel spells"), { desc = ns.L("Hold for the tooltip, then drag. Turn off for outward drags.") })
	ui.Toggle("lockButtons", ns.L("Lock wheel and quick buttons"), { desc = ns.L("Blocks moving actions even after a hold. Shift overrides the lock.") })

	ui.Section(ns.L("Shape"))
	dp(ui, "innerGap", ns.L("Main to inner row"), ns.L("Gap, edge to edge"))
	dp(ui, "rowGap", ns.L("Between rows"), ns.L("Gap, edge to edge"))
	stepper(ui, "arcStart", ns.L("Arc start"), { unit = "°" })
	stepper(ui, "arcSpan", ns.L("Arc span"), { unit = "°" })
	stepper(ui, "pages", ns.L("Pages"), { desc = ns.L("Swipe the wheel to turn them") })

	ui.Section(ns.L("Display"))
	ui.Toggle("wheelFold", ns.L("Hide inner row with no target"))
	ui.Toggle("wheelRow3Hide", ns.L("Hide outer row with no target"))
	ui.Toggle("wheelEmptyFade", ns.L("Show empty slots faintly"))
	ui.Toggle("wheelShadow", ns.L("Background shadow"), { desc = ns.L("Helps the buttons read on bright ground") })

	ui.Button(ns.L("Reset wheel"), function()
		Wheel.ResetGeo()
		register()
	end)
end

local SPEC = { title = ns.L("Spellwheel"), icon = "Interface\\AddOns\\ForeverGo\\Art\\tab_wheel", order = 20, hint = HINT, build = build }
register = function()
	SPEC.title = onGrid() and ns.L("Button grid") or ns.L("Spellwheel")
	ns.Hub.AddPage("wheel", SPEC)
end
register()

local was = false
ns.Listen("FWT_GRID", function()
	if onGrid() == was then return end

	was = onGrid()
	register()
end)
