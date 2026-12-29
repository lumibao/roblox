--[[
	Client.client.lua
	Starts the client in dependency order and nothing more.

	Hud first (every other panel draws into it), then the world watchers, then the
	Control Center. Each controller is started inside pcall so one broken panel
	cannot leave a player with no interface at all.
]]

local Controllers = script.Parent:WaitForChild("Controllers")

local order = {
	"Atmosphere",
	"Hud",
	"Interact",
	"Customers",
	"Jobs",
	"ShopPanel",
	"Emotes",
	"Journal",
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
		else
			warn(("[OpenLate] client controller %s failed: %s"):format(name, tostring(result)))
		end
	end
end

print(("[OpenLate] %d/%d client controllers running"):format(started, #order))
