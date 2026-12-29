--[[
	InputMap.lua
	One action, three (or four) ways to press it.

	Gameplay and interface code asks for an action — `interact`, `sprint`,
	`journal` — never for a key. This module owns the bindings, watches the
	player's last input type, and answers two questions the interface needs:

	    InputMap.Hint("interact")   --> "E" / "X" / "USE"  (label, per platform)
	    InputMap.OnAction("interact", fn)

	Roblox platforms: keyboard+mouse (Windows, macOS), touch (phones, tablets),
	gamepad (Xbox, PlayStation). Roblox itself reports these through
	UserInputService.LastInputType, so nothing here guesses the device.
]]

local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local InputMap = {}

-- Bindings. `keyboard` and `gamepad` are Enum.KeyCode values; `hint` is what the
-- interface prints for each mode. Touch has no key: the action appears as a
-- contextual button instead, which is what `hint.touch` documents.
InputMap.Actions = {
	interact = { keyboard = Enum.KeyCode.E, gamepad = Enum.KeyCode.ButtonX,
		hint = { keyboard = "E", gamepad = "X", touch = "USE" }, label = "Interact" },
	sprint = { keyboard = Enum.KeyCode.LeftShift, gamepad = Enum.KeyCode.ButtonL3,
		hint = { keyboard = "LSHIFT", gamepad = "L3", touch = "RUN" }, label = "Sprint" },
	inventory = { keyboard = Enum.KeyCode.Tab, gamepad = Enum.KeyCode.ButtonY,
		hint = { keyboard = "TAB", gamepad = "Y", touch = "BAG" }, label = "Inventory" },
	jobs = { keyboard = Enum.KeyCode.J, gamepad = Enum.KeyCode.DPadUp,
		hint = { keyboard = "J", gamepad = "D↑", touch = "JOBS" }, label = "Jobs" },
	shop = { keyboard = Enum.KeyCode.B, gamepad = Enum.KeyCode.DPadRight,
		hint = { keyboard = "B", gamepad = "D→", touch = "SHOP" }, label = "Shop" },
	journal = { keyboard = Enum.KeyCode.N, gamepad = Enum.KeyCode.DPadLeft,
		hint = { keyboard = "N", gamepad = "D←", touch = "LOG" }, label = "Journal" },
	emotes = { keyboard = Enum.KeyCode.M, gamepad = Enum.KeyCode.DPadDown,
		hint = { keyboard = "M", gamepad = "D↓", touch = "EMOTE" }, label = "Emotes" },
	missions = { keyboard = Enum.KeyCode.K, gamepad = Enum.KeyCode.ButtonR1,
		hint = { keyboard = "K", gamepad = "RB", touch = "MISSIONS" }, label = "Missions" },
	profile = { keyboard = Enum.KeyCode.U, gamepad = Enum.KeyCode.ButtonL1,
		hint = { keyboard = "U", gamepad = "LB", touch = "PROFILE" }, label = "Profile" },
	settings = { keyboard = Enum.KeyCode.P, gamepad = Enum.KeyCode.ButtonStart,
		hint = { keyboard = "P", gamepad = "START", touch = "MENU" }, label = "Settings" },
	admin = { keyboard = Enum.KeyCode.F2, gamepad = Enum.KeyCode.ButtonSelect,
		hint = { keyboard = "F2", gamepad = "VIEW", touch = "ADMIN" }, label = "Control Center" },
	back = { keyboard = Enum.KeyCode.Escape, gamepad = Enum.KeyCode.ButtonB,
		hint = { keyboard = "ESC", gamepad = "B", touch = "BACK" }, label = "Back" },
}

local mode = "keyboard"
local listeners = {}
local actionListeners = {}

local function modeFromInputType(inputType)
	if inputType == Enum.UserInputType.Touch then
		return "touch"
	end
	if inputType == Enum.UserInputType.Gamepad1 or inputType == Enum.UserInputType.Gamepad2
		or inputType == Enum.UserInputType.Gamepad3 or inputType == Enum.UserInputType.Gamepad4
		or inputType == Enum.UserInputType.Gamepad5 or inputType == Enum.UserInputType.Gamepad6
		or inputType == Enum.UserInputType.Gamepad7 or inputType == Enum.UserInputType.Gamepad8 then
		return "gamepad"
	end
	if inputType == Enum.UserInputType.Keyboard or inputType == Enum.UserInputType.MouseButton1
		or inputType == Enum.UserInputType.MouseButton2 or inputType == Enum.UserInputType.MouseMovement then
		return "keyboard"
	end
	return nil
end

function InputMap.Mode()
	return mode
end

function InputMap.OnModeChanged(fn)
	table.insert(listeners, fn)
end

-- Which action, if any, is bound to this input? Used by InputBegan handlers so a
-- single handler can serve keyboard and gamepad without branching on the device.
function InputMap.ActionFor(input)
	if input.UserInputType ~= Enum.UserInputType.Keyboard
		and not input.UserInputType.Name:find("Gamepad") then
		return nil
	end
	for actionId, binding in pairs(InputMap.Actions) do
		if binding.keyboard == input.KeyCode or binding.gamepad == input.KeyCode then
			return actionId, binding
		end
	end
	return nil
end

function InputMap.OnAction(actionId, fn)
	actionListeners[actionId] = actionListeners[actionId] or {}
	table.insert(actionListeners[actionId], fn)
end

-- The label the HUD should print for this action on this platform.
function InputMap.Hint(actionId)
	local binding = InputMap.Actions[actionId]
	if not binding then
		return "?"
	end
	return binding.hint[mode] or binding.hint.keyboard or "?"
end

function InputMap.Label(actionId)
	local binding = InputMap.Actions[actionId]
	return binding and binding.label or actionId
end

-- "E to work" / "X to work" / "tap USE to work"
function InputMap.Describe(actionId, verb)
	local label = InputMap.Hint(actionId)
	if mode == "touch" then
		return ("tap %s to %s"):format(label, verb or InputMap.Label(actionId):lower())
	end
	return ("%s to %s"):format(label, verb or InputMap.Label(actionId):lower())
end

function InputMap.Init()
	mode = modeFromInputType(UserInputService:GetLastInputType()) or mode

	UserInputService.LastInputTypeChanged:Connect(function(inputType)
		local newMode = modeFromInputType(inputType)
		if newMode and newMode ~= mode then
			mode = newMode
			-- A mouse click on a phone (external mouse) should not force the
			-- desktop layout back; only a real device switch changes it.
			for _, fn in ipairs(listeners) do
				pcall(fn, mode)
			end
		end
	end)

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		local actionId = InputMap.ActionFor(input)
		if not actionId then
			return
		end
		for _, fn in ipairs(actionListeners[actionId] or {}) do
			pcall(fn, input)
		end
	end)

	-- Console: the gamepad cursor is off by default; enable it so a controller
	-- can reach every button, and keep GuiService navigation on.
	GuiService.AutoSelectGuiEnabled = true
	UserInputService.GamepadEnabled = true
	if mode == "gamepad" then
		GuiService.GuiNavigationEnabled = true
	end
	return InputMap
end

return InputMap
