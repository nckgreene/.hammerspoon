local function focusMonitor(index)
	local screens = hs.screen.allScreens()
	table.sort(screens, function(a, b)
		local aFrame = a:fullFrame()
		local bFrame = b:fullFrame()
		if aFrame.x == bFrame.x then
			return aFrame.y < bFrame.y
		end
		return aFrame.x < bFrame.y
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

	local app = targetWindow:application()
	if app then
		app:setFrontmost()
	end

	targetWindow:raise()
	targetWindow:focus()

	hs.timer.doAfter(0.05, function()
		targetWindow:raise()
		targetWindow:focus()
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

--[[
Find application name and bundle ID by pasting below into console `open -a Hammerspoon`:

watcher = hs.application.watcher.new(function(name, event, app)
    if event == hs.application.watcher.activated then
        print(name, app:bundleID())
    end
end)

watcher:start()
--]]

local blockedBundleIDs = {
	["org.jamf.connect"] = true,
}

local previousApp = nil

focusWatcher = hs.application.watcher.new(function(name, event, app)
	if event ~= hs.application.watcher.activated or not app then
		return
	end

	if blockedBundleIDs[app:bundleID()] then
		if previousApp and previousApp:isRunning() then
			previousApp:activate()
		end
	else
		previousApp = app
	end
end)

focusWatcher:start()
