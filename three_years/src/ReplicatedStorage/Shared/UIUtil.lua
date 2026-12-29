--[[
	UIUtil.lua
	Small declarative helper so every screen in this experience can be built
	in code (no .rbxmx UI files to hand-maintain) without a wall of boilerplate.

	UI.new("TextLabel", { ...properties }, { child1, child2 })
]]

local TweenService = game:GetService("TweenService")
local UIUtil = {}

local function applyProps(instance, props)
	if not props then
		return
	end
	for key, value in pairs(props) do
		if key == "Parent" then
			instance.Parent = value
		elseif type(key) == "string" and key:sub(1, 2) == "On" and type(value) == "function" then
			-- OnActivated / OnChanged style callbacks
			local eventName = key:sub(3)
			local ok, signal = pcall(function()
				return instance[eventName]
			end)
			if ok and signal then
				signal:Connect(value)
			end
		elseif pcall(function()
			instance[key] = value
		end) then
			-- assigned
		elseif key == "Corner" then
			local c = Instance.new("UICorner")
			c.CornerRadius = value
			c.Parent = instance
		elseif key == "Stroke" then
			local s = Instance.new("UIStroke")
			s.Color = value.Color or Color3.new(1, 1, 1)
			s.Thickness = value.Thickness or 1
			s.Transparency = value.Transparency or 0
			s.Parent = instance
		elseif key == "Padding" then
			local p = Instance.new("UIPadding")
			local amount = value
			if type(value) == "number" then
				p.PaddingTop = UDim.new(0, amount)
				p.PaddingBottom = UDim.new(0, amount)
				p.PaddingLeft = UDim.new(0, amount)
				p.PaddingRight = UDim.new(0, amount)
			else
				for side, v in pairs(value) do
					p["Padding" .. side] = UDim.new(0, v)
				end
			end
			p.Parent = instance
		elseif key == "Gradient" then
			local g = Instance.new("UIGradient")
			g.Color = value
			g.Rotation = 90
			g.Parent = instance
		end
	end
end

function UIUtil.new(className, props, children)
	local instance = Instance.new(className)
	applyProps(instance, props)
	if children then
		for _, child in ipairs(children) do
			if child then
				child.Parent = instance
			end
		end
	end
	return instance
end

-- Convenience builders ------------------------------------------------------

function UIUtil.frame(props, children)
	props = props or {}
	props.BackgroundColor3 = props.BackgroundColor3 or Color3.fromRGB(16, 18, 28)
	props.BorderSizePixel = props.BorderSizePixel or 0
	return UIUtil.new("Frame", props, children)
end

function UIUtil.label(text, props, children)
	props = props or {}
	props.BackgroundTransparency = props.BackgroundTransparency == nil and 1 or props.BackgroundTransparency
	props.Text = text or ""
	props.BorderSizePixel = 0
	return UIUtil.new("TextLabel", props, children)
end

function UIUtil.button(text, props, children)
	props = props or {}
	props.Text = text or ""
	props.BorderSizePixel = 0
	props.AutoButtonColor = props.AutoButtonColor == nil and true or props.AutoButtonColor
	return UIUtil.new("TextButton", props, children)
end

function UIUtil.corner(instance, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = radius or UDim.new(0, 8)
	c.Parent = instance
	return c
end

function UIUtil.stroke(instance, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.fromRGB(255, 255, 255)
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = instance
	return s
end

function UIUtil.padding(instance, amount)
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, amount)
	p.PaddingBottom = UDim.new(0, amount)
	p.PaddingLeft = UDim.new(0, amount)
	p.PaddingRight = UDim.new(0, amount)
	p.Parent = instance
	return p
end

-- Smoothly fades a GuiObject (and its descendants) in or out.
function UIUtil.fade(instance, targetTransparency, duration, onComplete)
	local tweenInfo = TweenInfo.new(duration or 0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local tweens = {}

	local function collect(obj)
		if obj:IsA("GuiObject") and obj:GetAttribute("FadeIgnore") ~= true then
			if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
				if obj.BackgroundTransparency < 1 then
					table.insert(tweens, TweenService:Create(obj, tweenInfo, { BackgroundTransparency = targetTransparency }))
				end
				table.insert(tweens, TweenService:Create(obj, tweenInfo, { TextTransparency = targetTransparency, TextStrokeTransparency = targetTransparency + (1 - targetTransparency) * 0.5 }))
			elseif obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
				if obj.BackgroundTransparency < 1 then
					table.insert(tweens, TweenService:Create(obj, tweenInfo, { BackgroundTransparency = targetTransparency }))
				end
				table.insert(tweens, TweenService:Create(obj, tweenInfo, { ImageTransparency = targetTransparency }))
			elseif obj:IsA("ScrollingFrame") then
				table.insert(tweens, TweenService:Create(obj, tweenInfo, { BackgroundTransparency = targetTransparency, ScrollBarImageTransparency = targetTransparency }))
			else
				table.insert(tweens, TweenService:Create(obj, tweenInfo, { BackgroundTransparency = targetTransparency }))
			end
			if obj:FindFirstChild("FadeStroke") or obj:FindFirstChildOfClass("UIStroke") then
				local stroke = obj:FindFirstChildOfClass("UIStroke")
				if stroke then
					table.insert(tweens, TweenService:Create(stroke, tweenInfo, { Transparency = targetTransparency }))
				end
			end
		end
		for _, child in ipairs(obj:GetChildren()) do
			collect(child)
		end
	end

	collect(instance)
	for _, tween in ipairs(tweens) do
		tween:Play()
	end
	if onComplete then
		task.delay(duration or 0.35, onComplete)
	end
	return tweens
end

function UIUtil.tween(instance, duration, props, style, direction)
	local info = TweenInfo.new(
		duration or 0.3,
		style or Enum.EasingStyle.Quad,
		direction or Enum.EasingDirection.Out
	)
	local tween = TweenService:Create(instance, info, props)
	tween:Play()
	return tween
end

return UIUtil
