--[[
	UI.lua
	Small, boring, reused everywhere: create instances safely, resolve fonts by
	name, tween consistently, fade, and type text out.

	Property assignment is wrapped because a single unknown property should never
	take down a screen; it warns once instead.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(script.Parent.Config)

local UI = {}

local warned = {}

--------------------------------------------------------------------------- fonts

-- True while a TextBox has focus, so keyboard shortcuts do not fire mid-word.
function UI.TypingFocused()
	local ok, focused = pcall(function()
		return UserInputService:GetFocusedTextBox()
	end)
	return ok and focused ~= nil
end

function UI.Font(name)
	local ok, value = pcall(function()
		return Enum.Font[name]
	end)
	if ok and value then
		return value
	end
	if not warned[name] then
		warned[name] = true
		warn("[Museum] unknown font '" .. tostring(name) .. "', using default")
	end
	return Enum.Font.SourceSans
end

------------------------------------------------------------------------ instance

function UI.New(className, props, children)
	local instance = Instance.new(className)
	if props then
		for key, value in pairs(props) do
			if key ~= "Parent" then
				local ok, err = pcall(function()
					instance[key] = value
				end)
				if not ok and not warned[className .. "." .. key] then
					warned[className .. "." .. key] = true
					warn("[Museum] UI." .. className .. "." .. key .. " failed: " .. tostring(err))
				end
			end
		end
	end
	if children then
		for _, child in ipairs(children) do
			child.Parent = instance
		end
	end
	if props and props.Parent then
		instance.Parent = props.Parent
	end
	return instance
end

function UI.Corner(instance, radius)
	UI.New("UICorner", { CornerRadius = UDim.new(0, radius or 8), Parent = instance })
	return instance
end

function UI.Stroke(instance, color, thickness, transparency)
	UI.New("UIStroke", {
		Color = color or Config.Colors.BrassDim,
		Thickness = thickness or 1,
		Transparency = transparency or 0.4,
		Parent = instance,
	})
	return instance
end

function UI.Padding(instance, top, right, bottom, left, parent)
	UI.New("UIPadding", {
		PaddingTop = UDim.new(0, top or 0),
		PaddingRight = UDim.new(0, right or (top or 0)),
		PaddingBottom = UDim.new(0, bottom or (top or 0)),
		PaddingLeft = UDim.new(0, left or (top or 0)),
		Parent = parent or instance,
	})
	return instance
end

function UI.Screen(name, order)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	return UI.New("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = order or 5,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = playerGui,
	})
end

------------------------------------------------------------------------- text

function UI.Label(props)
	local defaults = {
		BackgroundTransparency = 1,
		Font = UI.Font(Config.Fonts.Body),
		TextColor3 = Config.Colors.Text,
		TextSize = 18,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		RichText = false,
	}
	for key, value in pairs(props) do
		defaults[key] = value
	end
	return UI.New("TextLabel", defaults)
end

function UI.Button(props)
	local defaults = {
		AutoButtonColor = false,
		BackgroundColor3 = Config.Colors.PanelLight,
		BorderSizePixel = 0,
		TextColor3 = Config.Colors.Text,
		Font = UI.Font(Config.Fonts.Display),
		TextSize = 16,
	}
	for key, value in pairs(props) do
		defaults[key] = value
	end
	local button = UI.New("TextButton", defaults)
	UI.Corner(button, 6)
	button.MouseEnter:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.15), {
			BackgroundColor3 = Config.Colors.BrassDim,
			TextColor3 = Config.Colors.Paper,
		}):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.15), {
			BackgroundColor3 = defaults.BackgroundColor3,
			TextColor3 = defaults.TextColor3,
		}):Play()
	end)
	return button
end

function UI.Scroll(props)
	local defaults = {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = Config.Colors.BrassDim,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}
	for key, value in pairs(props) do
		defaults[key] = value
	end
	return UI.New("ScrollingFrame", defaults)
end

------------------------------------------------------------------------ tween

function UI.Tween(instance, goal, duration, preset)
	local info = TweenInfo.new(duration or 0.3,
		(preset and preset.Style) or Enum.EasingStyle.Quint,
		(preset and preset.Direction) or Enum.EasingDirection.Out)
	local tween = TweenService:Create(instance, info, goal)
	tween:Play()
	return tween
end

function UI.Fade(instance, target, duration)
	return UI.Tween(instance, { BackgroundTransparency = target }, duration, Config.Ease.Soft)
end

function UI.Visible(instance, visible, duration)
	if visible then
		instance.Visible = true
	end
	UI.Tween(instance, { BackgroundTransparency = visible and 0 or 1 }, duration or 0.25)
	task.delay(duration or 0.25, function()
		if not visible then
			instance.Visible = false
		end
	end)
end

------------------------------------------------------------------------- type

-- Types text out one character at a time. Returns a cancel function.
function UI.Typewriter(label, text, charactersPerSecond, onFinished)
	local cancelled = false
	local speed = charactersPerSecond or 42
	task.spawn(function()
		label.Text = ""
		local total = #text
		local shown = 0
		while shown < total and not cancelled do
			local step = math.max(1, math.floor(speed * math.max(RunService.RenderStepped:Wait(), 0.001)))
			shown = math.min(total, shown + step)
			label.Text = string.sub(text, 1, shown)
			if shown < total then
				task.wait(0.016)
			end
		end
		if not cancelled then
			label.Text = text
			if onFinished then
				onFinished()
			end
		end
	end)
	return function()
		cancelled = true
	end
end

function UI.Divider(parent, color)
	return UI.New("Frame", {
		BackgroundColor3 = color or Config.Colors.BrassDim,
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 1),
		Parent = parent,
	})
end

return UI
