local lockedWindow = nil
local lockedApp = nil
local focusGeneration = 0

hs.hotkey.bind({ "ctrl", "shift" }, "K", function()
	focusGeneration = focusGeneration + 1
	if lockedApp then
		lockedWindow = nil
		lockedApp = nil
		hs.alert.show("Focus lock off")
	else
		lockedWindow = hs.window.focusedWindow()
		lockedApp = lockedWindow and lockedWindow:application()
		hs.alert.show(lockedWindow and "Focus lock on" or "No window to lock")
	end
end)

local function focusMonitor(index)
	local screens = hs.screen.allScreens()
	table.sort(screens, function(a, b)
		local aFrame = a:fullFrame()
		local bFrame = b:fullFrame()
		if aFrame.x == bFrame.x then
			return aFrame.y < bFrame.y
		end
		return aFrame.x < bFrame.x
	end)

	local target = screens[index]
	if not target then
		return
	end

	local frame = target:fullFrame()
	local targetPoint = {
		x = frame.x + (frame.w / 2),
		y = frame.y + (frame.h / 2),
	}

	hs.mouse.absolutePosition(targetPoint)

	local targetWindow = hs.fnutils.find(hs.window.orderedWindows(), function(window)
		if not window:isStandard() then
			return false
		end

		if window:screen() ~= target then
			return false
		end

		local windowFrame = window:frame()
		return targetPoint.x >= windowFrame.x
			and targetPoint.x < (windowFrame.x + windowFrame.w)
			and targetPoint.y >= windowFrame.y
			and targetPoint.y < (windowFrame.y + windowFrame.h)
	end)

	if not targetWindow then
		targetWindow = hs.fnutils.find(hs.window.orderedWindows(), function(window)
			return window:isStandard() and window:screen() == target
		end)
	end

	if not targetWindow then
		return
	end

	-- Authorize the new target before any activation events arrive.
	if lockedApp then
		lockedWindow = targetWindow
		lockedApp = targetWindow:application()
	end
	focusGeneration = focusGeneration + 1
	local generation = focusGeneration

	local app = targetWindow:application()
	if app then
		app:setFrontmost()
	end

	targetWindow:raise()
	targetWindow:focus()

	hs.timer.doAfter(0.05, function()
		if generation == focusGeneration and targetWindow:id() then
			targetWindow:raise()
			targetWindow:focus()
		end
	end)
end

hs.hotkey.bind({ "ctrl", "shift" }, "H", function()
	focusMonitor(1)
end)

hs.hotkey.bind({ "ctrl", "shift" }, "J", function()
	--focusMonitor(3)
	focusMonitor(2)
end)

hs.hotkey.bind({ "ctrl", "shift" }, "L", function()
	--focusMonitor(2)
	focusMonitor(3)
end)

local function guardFocus()
	if not lockedApp then
		return
	end

	if not lockedApp:isRunning() then
		lockedWindow = nil
		lockedApp = nil
		hs.alert.show("Focus lock off: application quit")
		return
	end

	if not lockedWindow or not lockedWindow:id() then
		lockedWindow = lockedApp:focusedWindow() or lockedApp:mainWindow()
	end

	if not lockedApp:isFrontmost() then
		lockedApp:activate()
	end
	if lockedWindow and hs.window.focusedWindow() ~= lockedWindow then
		lockedWindow:focus()
	end
end

-- Defer restoration until the activation callback has completed.
focusRestoreTimer = hs.timer.delayed.new(0.01, guardFocus)

focusWatcher = hs.application.watcher.new(function(name, event, app)
	if event == hs.application.watcher.activated then
		focusRestoreTimer:start()
	end
end)

focusWatcher:start()

-- Also catch focus changes within an app and retry unsuccessful restorations.
focusGuardTimer = hs.timer.doEvery(0.01, guardFocus)
