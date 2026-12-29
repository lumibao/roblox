--[[
	Client.client.lua
	Starts the client in dependency order and nothing more.

	Hud first (every other panel draws into it), then the world watchers, then the
	Control Center. Each controller is started inside pcall so one broken panel
	cannot leave a player with no interface at all.
]]

local Controllers = script.Parent:WaitForChild("Controllers")

-- Input first: every controller below asks InputMap for its bindings, and the
-- HUD's labels are built from the platform's real input device.
local InputMap = require(game:GetService("ReplicatedStorage").Modules.InputMap)
local Loading = require(script.Parent.Loading)
InputMap.Init()
Loading.Start()

local order = {
	"Atmosphere",
	"Hud",
	"Props",
	"Animation",
	"Menu",
	"Haunting",
	"Inventory",
	"Profile",
	"Interact",
	"Customers",
	"Jobs",
	"ShopPanel",
	"Emotes",
	"Journal",
	"Missions",
	"Settings",
	"AdminClient",
}

local started = 0
for _, name in ipairs(order) do
	local module = Controllers:FindFirstChild(name)
	if module then
		local ok, result = pcall(function()
			local loaded = require(module)
			if type(loaded.Init) == "function" then
				return loaded.Init()
			end
			return true
		end)
		if ok then
			started = started + 1
		Loading.Step(started, #order)
		else
			warn(("[OpenLate] client controller %s failed: %s"):format(name, tostring(result)))
		end
	end
end

print(("[OpenLate] %d/%d client controllers running"):format(started, #order))
Loading.Finish()
