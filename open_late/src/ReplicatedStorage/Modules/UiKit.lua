--[[
	UiKit.lua
	The interface's vocabulary: colours, type scale, and the five or six widgets
	every screen is made of. Screens describe what they want; this file decides
	how it looks, so the Control Center and the HUD cannot drift apart.

	Design rules the widgets follow:
	  * dark navy surfaces, one neon accent per screen, gold for money;
	  * every panel is a GUI with UICorner + UIStroke, never a flat rectangle;
	  * everything is sized in scale so it survives phone, tablet, desktop and TV;
	  * text is never smaller than 12px at 1080p, and buttons are at least 40px.
]]

local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local InputMap = require(script.Parent.InputMap)

local UiKit = {}

local function rgb(hex)
	local r = tonumber(hex:sub(2, 3), 16)
	local g = tonumber(hex:sub(4, 5), 16)
	local b = tonumber(hex:sub(6, 7), 16)
	return Color3.fromRGB(r, g, b)
end

UiKit.Theme = {
	Navy = rgb("#101827"),
	DeepNavy = Color3.fromRGB(10, 15, 26),
	Rain = rgb("#243B53"),
	Cyan = rgb("#4DD0E1"),
	Amber = rgb("#FFC46B"),
	Purple = rgb("#A66BDD"),
	Silver = rgb("#AAB4C3"),
	Fog = rgb("#AAB4C3"),   -- the palette's Fog Silver, used for quiet captions
	White = Color3.fromRGB(245, 248, 252),
	Danger = Color3.fromRGB(255, 107, 107),
	Good = Color3.fromRGB(122, 229, 160),
	Ink = Color3.fromRGB(9, 13, 22),

	Font = Enum.Font.Gotham,
	FontMedium = Enum.Font.GothamMedium,
	FontBold = Enum.Font.GothamBold,
	FontMono = Enum.Font.Code,
	-- Named roles from the type scale: display (heavy), numbers (monospaced).
	FontBlack = Enum.Font.GothamBlack,
	FontCode = Enum.Font.Code,

	Small = 12,
	Body = 14,
	Title = 18,
	Heading = 24,

	Radius = UDim.new(0, 10),
	Pill = UDim.new(1, 0),
}

UiKit.IsTouch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
UiKit.IsSmallScreen = false

-- Phones and tablets hold the screen closer, so the type goes up one step and
-- the touch targets go up two. Layout is scale-based, so nothing reflows badly.
if UiKit.IsTouch then
	UiKit.Theme.Small = 13
	UiKit.Theme.Body = 15
	UiKit.Theme.Title = 19
	UiKit.Theme.Heading = 26
end
UiKit.TouchTarget = UiKit.IsTouch and 48 or 40

-- ------------------------------------------------------------- decoration --

function UiKit.corner(instance, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = radius or UiKit.Theme.Radius
	corner.Parent = instance
	return corner
end

function UiKit.padding(instance, top, right, bottom, left)
	local padding = Instance.new("UIPadding")
	if type(top) == "table" then
		top, right, bottom, left = top[1], top[2], top[3], top[4]
	end
	padding.PaddingTop = UDim.new(0, top or 8)
	padding.PaddingRight = UDim.new(0, right or top or 8)
	padding.PaddingBottom = UDim.new(0, bottom or top or 8)
	padding.PaddingLeft = UDim.new(0, left or right or top or 8)
	padding.Parent = instance
	return padding
end

function UiKit.stroke(instance, colour, thickness, transparency)
	local stroke = Instance.new("UIStroke")
	stroke.Color = colour or UiKit.Theme.Rain
	stroke.Thickness = thickness or 1
	stroke.Transparency = transparency or 0.35
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = instance
	return stroke
end

function UiKit.gradient(instance, from, to, rotation, transparency)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(from or UiKit.Theme.Rain, to or UiKit.Theme.Navy)
	gradient.Rotation = rotation or 90
	if transparency then
		gradient.Transparency = transparency
	end
	gradient.Parent = instance
	return gradient
end

function UiKit.list(parent, padding, direction, alignment, wrap)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, padding or 8)
	layout.FillDirection = direction or Enum.FillDirection.Vertical
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.HorizontalAlignment = alignment or Enum.HorizontalAlignment.Left
	layout.VerticalAlignment = Enum.VerticalAlignment.Top
	layout.Wraps = wrap or false
	layout.Parent = parent
	return layout
end

function UiKit.grid(parent, cellSize, cellPadding)
	local layout = Instance.new("UIGridLayout")
	layout.CellSize = cellSize or UDim2.fromOffset(200, 90)
	layout.CellPadding = cellPadding or UDim2.fromOffset(8, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = parent
	return layout
end

-- ---------------------------------------------------------------- widgets --

function UiKit.frame(parent, spec)
	spec = spec or {}
	local frame = Instance.new("Frame")
	frame.Name = spec.name or "Frame"
	frame.BackgroundColor3 = spec.colour or UiKit.Theme.Navy
	frame.BackgroundTransparency = spec.transparency or 0
	frame.BorderSizePixel = 0
	frame.Size = spec.size or UDim2.fromScale(1, 1)
	frame.Position = spec.position or UDim2.fromScale(0, 0)
	frame.AnchorPoint = spec.anchor or Vector2.new(0, 0)
	frame.ZIndex = spec.zindex or 1
	frame.Visible = spec.visible ~= false
	frame.ClipsDescendants = spec.clip or false
	if spec.layout then
		frame.Size = spec.size or UDim2.fromScale(1, 1)
	end
	frame.Parent = parent
	if spec.corner ~= false then
		UiKit.corner(frame, spec.radius)
	end
	if spec.stroke then
		UiKit.stroke(frame, spec.stroke, spec.strokeThickness, spec.strokeTransparency)
	end
	if spec.gradient then
		UiKit.gradient(frame, spec.gradient[1], spec.gradient[2], spec.gradient[3], spec.gradient[4])
	end
	if spec.padding then
		UiKit.padding(frame, spec.padding)
	end
	if spec.list then
		UiKit.list(frame, spec.list.padding, spec.list.direction, spec.list.alignment, spec.list.wrap)
	end
	return frame
end

function UiKit.label(parent, spec)
	spec = spec or {}
	local label = Instance.new("TextLabel")
	label.Name = spec.name or "Label"
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Size = spec.size or UDim2.fromScale(1, 0)
	label.Position = spec.position or UDim2.fromScale(0, 0)
	label.AnchorPoint = spec.anchor or Vector2.new(0, 0)
	label.Font = spec.font or UiKit.Theme.Font
	label.Text = spec.text or ""
	label.TextColor3 = spec.colour or UiKit.Theme.Silver
	label.TextSize = spec.textSize or UiKit.Theme.Body
	label.TextXAlignment = spec.align or Enum.TextXAlignment.Left
	label.TextYAlignment = spec.valign or Enum.TextYAlignment.Center
	label.TextWrapped = spec.wrapped ~= false
	label.RichText = spec.rich == true
	label.ZIndex = spec.zindex or 2
	label.AutomaticSize = spec.automatic and Enum.AutomaticSize.Y or Enum.AutomaticSize.None
	label.Parent = parent
	return label
end

function UiKit.autoLabel(parent, spec)
	spec = spec or {}
	spec.automatic = true
	spec.size = spec.size or UDim2.new(1, 0, 0, 0)
	local label = UiKit.label(parent, spec)
	local constraint = Instance.new("UITextSizeConstraint")
	constraint.MaxTextSize = spec.textSize or UiKit.Theme.Body
	constraint.Parent = label
	return label
end

function UiKit.button(parent, spec)
	spec = spec or {}
	local button = Instance.new("TextButton")
	button.Name = spec.name or "Button"
	button.BackgroundColor3 = spec.colour or UiKit.Theme.Rain
	button.BackgroundTransparency = spec.transparency or 0
	button.BorderSizePixel = 0
	button.AutoButtonColor = true
	button.Size = spec.size or UDim2.new(0, 140, 0, 42)
	button.Position = spec.position or UDim2.fromScale(0, 0)
	button.AnchorPoint = spec.anchor or Vector2.new(0, 0)
	button.Font = spec.font or UiKit.Theme.FontMedium
	button.Text = spec.text or "Button"
	button.TextColor3 = spec.textColour or UiKit.Theme.White
	button.TextSize = spec.textSize or UiKit.Theme.Body
	button.ZIndex = spec.zindex or 3
	button.LayoutOrder = spec.order or 0
	button.Parent = parent
	UiKit.corner(button, spec.radius or UiKit.Theme.Radius)
	if spec.stroke ~= false then
		UiKit.stroke(button, spec.strokeColour or UiKit.Theme.Cyan, 1, spec.strokeTransparency or 0.6)
	end
	if spec.gradient then
		UiKit.gradient(button, spec.gradient[1], spec.gradient[2], spec.gradient[3])
	end
	if spec.padding then
		UiKit.padding(button, spec.padding)
	end

	local original = button.BackgroundColor3
	button.MouseEnter:Connect(function()
		button.BackgroundColor3 = original:Lerp(UiKit.Theme.White, 0.12)
	end)
	button.MouseLeave:Connect(function()
		button.BackgroundColor3 = original
	end)
	if spec.onClick then
		button.Activated:Connect(function()
			if spec.confirm then
				UiKit.confirm(button:FindFirstAncestorWhichIsA("ScreenGui"), spec.confirm, function()
					spec.onClick()
				end)
			else
				spec.onClick()
			end
		end)
	end
	return button
end

function UiKit.textbox(parent, spec)
	spec = spec or {}
	local box = Instance.new("TextBox")
	box.Name = spec.name or "Input"
	box.BackgroundColor3 = spec.colour or UiKit.Theme.DeepNavy
	box.BackgroundTransparency = 0.15
	box.BorderSizePixel = 0
	box.Size = spec.size or UDim2.new(0, 200, 0, 40)
	box.Position = spec.position or UDim2.fromScale(0, 0)
	box.Font = spec.font or UiKit.Theme.Font
	box.PlaceholderText = spec.placeholder or ""
	box.PlaceholderColor3 = UiKit.Theme.Silver
	box.Text = spec.text or ""
	box.TextColor3 = UiKit.Theme.White
	box.TextSize = spec.textSize or UiKit.Theme.Body
	box.TextXAlignment = spec.align or Enum.TextXAlignment.Left
	box.ClearTextOnFocus = spec.clearOnFocus == true
	box.ZIndex = 3
	box.Parent = parent
	UiKit.corner(box, UiKit.Theme.Radius)
	UiKit.stroke(box, UiKit.Theme.Rain, 1, 0.4)
	if spec.padding then
		UiKit.padding(box, spec.padding)
	end
	return box
end

function UiKit.scroll(parent, spec)
	spec = spec or {}
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = spec.name or "Scroll"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Size = spec.size or UDim2.fromScale(1, 1)
	scroll.Position = spec.position or UDim2.fromScale(0, 0)
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = UiKit.IsTouch and 10 or 6
	scroll.ScrollBarImageColor3 = UiKit.Theme.Cyan
	scroll.ScrollBarImageTransparency = 0.35
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.ZIndex = 2
	scroll.Parent = parent
	UiKit.list(scroll, spec.padding or 8)
	if spec.padding then
		UiKit.padding(scroll, spec.padding)
	end
	return scroll
end

function UiKit.bar(parent, spec)
	spec = spec or {}
	local track = UiKit.frame(parent, {
		name = spec.name or "Bar",
		size = spec.size or UDim2.new(1, 0, 0, 8),
		colour = spec.trackColour or UiKit.Theme.DeepNavy,
		radius = UiKit.Theme.Pill,
		stroke = UiKit.Theme.Rain,
		strokeTransparency = 0.6,
	})
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BackgroundColor3 = spec.colour or UiKit.Theme.Cyan
	fill.BorderSizePixel = 0
	fill.Size = UDim2.new(spec.value or 0, 0, 1, 0)
	fill.BackgroundTransparency = 0
	fill.ZIndex = 3
	fill.Parent = track
	UiKit.corner(fill, UiKit.Theme.Pill)
	track:SetAttribute("MoValue", spec.value or 0)
	return track, fill
end

function UiKit.setBar(track, value, instant)
	local fill = track:FindFirstChild("Fill")
	if not fill then
		return
	end
	local goal = UDim2.new(math.clamp(value, 0, 1), 0, 1, 0)
	if instant then
		fill.Size = goal
	else
		TweenService:Create(fill, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Size = goal }):Play()
	end
end

function UiKit.divider(parent, spec)
	spec = spec or {}
	return UiKit.frame(parent, {
		name = "Divider",
		size = spec.size or UDim2.new(1, 0, 0, 1),
		colour = spec.colour or UiKit.Theme.Rain,
		transparency = 0.4,
		radius = UDim.new(0, 0),
		corner = false,
	})
end

function UiKit.tween(instance, properties, duration, style, delay)
	local length = duration or 0.25
	if UiKit.ReducedMotion then
		length = 0
	end
	local info = TweenInfo.new(length, style or Enum.EasingStyle.Quad,
		Enum.EasingDirection.Out, 0, false, delay or 0)
	local tween = TweenService:Create(instance, info, properties)
	tween:Play()
	return tween
end

function UiKit.iconButton(parent, spec)
	spec = spec or {}
	spec.size = spec.size or UDim2.new(0, 44, 0, 44)
	spec.textSize = spec.textSize or 18
	spec.text = spec.text or "?"
	spec.radius = UDim.new(0, 12)
	return UiKit.button(parent, spec)
end

-- A tiny pill used for roles, statuses and event names.
function UiKit.badge(parent, text, colour, size)
	local badge = UiKit.frame(parent, {
		name = "Badge_" .. tostring(text),
		size = size or UDim2.fromOffset(math.max(52, #tostring(text) * 9 + 18), 22),
		colour = colour or UiKit.Theme.Rain,
		transparency = 0.15,
		radius = UiKit.Theme.Pill,
		stroke = colour or UiKit.Theme.Cyan,
		strokeTransparency = 0.5,
	})
	UiKit.label(badge, {
		text = tostring(text):upper(),
		size = UDim2.fromScale(1, 1),
		align = Enum.TextXAlignment.Center,
		font = UiKit.Theme.FontBold,
		textSize = 11,
		colour = UiKit.Theme.White,
	})
	return badge
end

-- ------------------------------------------------------------ confirmation --

-- Destructive actions ask twice. The prompt is built here so every screen asks
-- the same way, and so a mobile player can always reach the buttons.
function UiKit.confirm(screenGui, spec, onConfirm)
	if not screenGui then
		onConfirm()
		return
	end
	local existing = screenGui:FindFirstChild("ConfirmLayer")
	if existing then
		existing:Destroy()
	end
	local layer = UiKit.frame(screenGui, {
		name = "ConfirmLayer",
		size = UDim2.fromScale(1, 1),
		colour = UiKit.Theme.Ink,
		transparency = 0.35,
		zindex = 40,
		corner = false,
	})
	local card = UiKit.frame(layer, {
		name = "Card",
		size = UDim2.fromOffset(360, 190),
		position = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		colour = UiKit.Theme.Navy,
		stroke = UiKit.Theme.Amber,
		strokeTransparency = 0.2,
		zindex = 41,
		padding = 18,
	})
	UiKit.label(card, {
		text = spec.title or "Are you sure?",
		size = UDim2.new(1, 0, 0, 28),
		font = UiKit.Theme.FontBold,
		textSize = UiKit.Theme.Title,
		colour = UiKit.Theme.Amber,
		zindex = 42,
	})
	UiKit.label(card, {
		text = spec.body or "This action is logged.",
		position = UDim2.new(0, 0, 0, 34),
		size = UDim2.new(1, 0, 0, 60),
		wrapped = true,
		valign = Enum.TextYAlignment.Top,
		zindex = 42,
	})
	UiKit.button(card, {
		text = "Cancel",
		size = UDim2.new(0.45, 0, 0, 42),
		position = UDim2.new(0, 0, 1, -42),
		zindex = 42,
		onClick = function()
			layer:Destroy()
		end,
	})
	UiKit.button(card, {
		text = spec.confirmText or "Confirm",
		colour = UiKit.Theme.Danger,
		textColour = UiKit.Theme.Ink,
		size = UDim2.new(0.45, 0, 0, 42),
		position = UDim2.new(1, 0, 1, -42),
		anchor = Vector2.new(1, 0),
		zindex = 42,
		onClick = function()
			layer:Destroy()
			onConfirm()
		end,
	})
	return layer
end

-- --------------------------------------------------------------- helpers ----

-- ------------------------------------------------------------- platform ----

--[[
	Metrics are recomputed on demand (a viewport change or an input change) and
	never cached across a frame, because a phone can rotate mid-interaction.

	  compact  — a phone, or a narrow window: stack, hide the rail, big targets
	  regular  — laptop / tablet landscape: the default layout
	  wide     — 1400px and up: room for a side rail and two columns

	`touch`, `gamepad` and `keyboard` come from the player's real last input
	type, not from the device class, because a tablet with a controller is a
	controller player.
]]
function UiKit.Metrics()
	local camera = Workspace.CurrentCamera
	local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
	local width, height = viewport.X, viewport.Y
	local mode = InputMap.Mode()
	local portrait = height > width
	local compact = width < 760 or (portrait and width < 900)
	local wide = width >= 1400 and not portrait
	return {
		width = width,
		height = height,
		viewport = viewport,
		portrait = portrait,
		compact = compact,
		wide = wide,
		regular = not compact and not wide,
		mode = mode,
		touch = mode == "touch",
		gamepad = mode == "gamepad",
		keyboard = mode == "keyboard",
		targetSize = (mode == "touch") and 48 or ((mode == "gamepad") and 44 or 38),
		margin = compact and 10 or 16,
		columns = compact and 1 or (wide and 3 or 2),
	}
end

-- ScreenGuis must respect notches, punch-holes and TV overscan. DeviceSafeInsets
-- is what Roblox recommends for interfaces that touch the screen edge.
function UiKit.ApplyScreenGui(gui)
	gui.IgnoreGuiInset = false
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	end)
	gui.ClipToDeviceSafeArea = true
	pcall(function()
		gui.SafeAreaCompatibility = Enum.SafeAreaCompatibility.FullscreenExtension
	end)
	return gui
end

-- Roblox draws this around the gamepad-selected button. A rounded outline in the
-- accent colour gives controller focus a visible, consistent state without a
-- single line of manual navigation code.
function UiKit.SelectionImage(parent)
	local image = Instance.new("Frame")
	image.Name = "SelectionRing"
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	local stroke = Instance.new("UIStroke")
	stroke.Color = UiKit.Theme.Cyan
	stroke.Thickness = 2
	stroke.Transparency = 0
	stroke.Parent = image
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = image
	if parent then
		image.Parent = parent
	end
	return image
end

-- Marks a container as one focus group so the D-pad cannot wander into a panel
-- that is behind a modal, and sets the navigation ring on its buttons.
function UiKit.FocusGroup(container)
	container.SelectionGroup = true
	for _, child in ipairs(container:GetDescendants()) do
		if child:IsA("GuiButton") then
			child.Selectable = true
			child.SelectionOrder = child.LayoutOrder
		end
	end
	return container
end

-- Chains a list of buttons so Up/Down (or Left/Right) move predictably instead of
-- following whatever order the layout happened to create them in.
function UiKit.ChainFocus(buttons, direction)
	local property = (direction == "horizontal") and "NextSelectionRight" or "NextSelectionDown"
	local reverse = (direction == "horizontal") and "NextSelectionLeft" or "NextSelectionUp"
	for index, button in ipairs(buttons) do
		local nextButton = buttons[index + 1] or buttons[1]
		local previous = buttons[index - 1] or buttons[#buttons]
		button[property] = nextButton
		button[reverse] = previous
	end
	return buttons
end

-- The little "E" / "X" / "TAP" chip the HUD prints next to hints.
function UiKit.hintChip(parent, actionId, size)
	local text = InputMap.Hint(actionId)
	local chip = UiKit.frame(parent, {
		name = "Hint_" .. actionId,
		size = size or UDim2.fromOffset(math.max(28, #tostring(text) * 8 + 14), 22),
		colour = UiKit.Theme.Navy,
		stroke = UiKit.Theme.Silver,
		strokeTransparency = 0.6,
		radius = UDim.new(0, 6),
	})
	UiKit.label(chip, {
		text = tostring(text),
		size = UDim2.fromScale(1, 1),
		font = UiKit.Theme.FontBold,
		textSize = 11,
		colour = UiKit.Theme.Silver,
		align = Enum.TextXAlignment.Center,
	})
	return chip
end

-- A single line of "E work · TAB bag · F2 control center" that rebuilds when the
-- player picks up a controller. Keyboard players get keys, touch players get tap
-- words, controller players get face buttons.
function UiKit.hintBar(parent, actions)
	local bar = UiKit.frame(parent, {
		name = "HintBar",
		size = UDim2.new(0, 0, 0, 26),
		colour = UiKit.Theme.Ink,
		transparency = 1,
		corner = false,
		layout = { padding = 6, direction = Enum.FillDirection.Horizontal },
	})
	local function rebuild()
		UiKit.clearLayoutChildren(bar)
		local mode = InputMap.Mode()
		for _, actionId in ipairs(actions) do
			local text
			if mode == "touch" then
				text = ("%s · %s"):format(InputMap.Hint(actionId), InputMap.Label(actionId))
			else
				text = ("%s  %s"):format(InputMap.Hint(actionId), InputMap.Label(actionId))
			end
			UiKit.label(bar, {
				text = text,
				size = UDim2.fromOffset(math.max(64, #text * 7), 22),
				textSize = 11,
				colour = UiKit.Theme.Silver,
				font = mode == "touch" and UiKit.Theme.FontBold or UiKit.Theme.FontMono,
			})
		end
	end
	rebuild()
	InputMap.OnModeChanged(rebuild)
	return bar, rebuild
end

-- --------------------------------------------------------- comfort flags ----

-- Settings writes these; every animation in the interface checks them first.
UiKit.ReducedMotion = false
UiKit.ScreenShakeEnabled = true
UiKit.UiScale = 1.0

function UiKit.ApplyComfort(settings)
	if type(settings) ~= "table" then
		return
	end
	if settings.reducedMotion ~= nil then
		UiKit.ReducedMotion = settings.reducedMotion == true
	end
	if settings.screenShake ~= nil then
		UiKit.ScreenShakeEnabled = settings.screenShake == true
	end
	if type(settings.uiScale) == "number" then
		UiKit.UiScale = math.clamp(settings.uiScale, 0.8, 1.3)
	end
end

function UiKit.clearLayoutChildren(container)
	for _, child in ipairs(container:GetChildren()) do
		if not child:IsA("UIListLayout") and not child:IsA("UIGridLayout")
			and not child:IsA("UIPadding") and not child:IsA("UICorner")
			and not child:IsA("UIStroke") and not child:IsA("UIGradient") then
			child:Destroy()
		end
	end
end

function UiKit.card(parent, spec)
	spec = spec or {}
	return UiKit.frame(parent, {
		name = spec.name or "Card",
		size = spec.size or UDim2.new(1, 0, 0, 92),
		colour = spec.colour or UiKit.Theme.Navy,
		stroke = spec.stroke or UiKit.Theme.Rain,
		strokeTransparency = spec.strokeTransparency or 0.45,
		padding = spec.padding or 12,
		radius = spec.radius,
	})
end

function UiKit.formatNumber(value)
	local text = tostring(math.floor(value or 0))
	local formatted = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (formatted:gsub("^,", ""))
end

function UiKit.formatClock(hour)
	hour = hour or 0
	local whole = math.floor(hour) % 24
	local minutes = math.floor((hour - math.floor(hour)) * 60)
	return ("%02d:%02d"):format(whole, minutes)
end

return UiKit
