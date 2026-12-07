// Runs the actual FishingSessionService in a minimal, non-Roblox Luau fixture.
// This exercises session transitions, not Roblox networking or physics.
import { LuauState } from 'luau-web';
import { readFileSync } from 'node:fs';
const rules = readFileSync('src/ReplicatedStorage/Shared/FishingRules.lua', 'utf8');
const service = readFileSync('src/ServerScriptService/Services/FishingSessionService.lua', 'utf8');
const prefix = `
local clock = 100
local rulesModule = (function()\n${rules}\nend)()
local vecMeta = { __sub = function(a, b) return {Magnitude = math.abs(a.value - b.value)} end }
local function vector(n) return setmetatable({value=n}, vecMeta) end
local spot = {Position=vector(0), IsA=function(_, kind) return kind == "BasePart" end}
local folder = {FindFirstChild=function(_, name) if name == "GardenFishingDock" then return spot end end}
local world = {FindFirstChild=function(_, name) if name == "InteractiveProps" then return folder end end}
local shared = {WaitForChild=function(_, name) return name end}
local workspace = {GetServerTimeNow=function() return clock end, FindFirstChild=function(_, name) if name == "AsteriaWorld" then return world end end}
local replicated = {WaitForChild=function(_, name) if name == "Shared" then return shared end end}
local playerRemoving = {Connect=function() end}
local services = {Players={PlayerRemoving=playerRemoving}, ReplicatedStorage=replicated, Workspace=workspace}
local game = {GetService=function(_, name) return services[name] end}
local script = {Parent={WaitForChild=function(_, name) return name end}}
local catches = 0
local profiles = {}
local modules = {
 FishingRules=rulesModule,
 CraftingAndActivitiesData={FishingPools={ForgottenGarden={SweetSpotWidth=0.28}}},
 DataService={GetProfile=function(player) return profiles[player.UserId] end},
 ActivityService={HandleFishingAction=function(_, region, precision) catches += 1; return true, region, precision end}
}
local function require(name) return assert(modules[name], name) end
local function makePlayer(id)
 local root = {Position=vector(0), IsA=function(_, kind) return kind == "BasePart" end}
 local hum = {Health=100}
 local character = {FindFirstChild=function(_, name) if name == "HumanoidRootPart" then return root end end,
                    FindFirstChildOfClass=function() return hum end}
 profiles[id] = {HasStartedJourney=true, UnlockedRegions={ForgottenGarden=true}}
 return {UserId=id, Character=character}, root, hum
end
`;
const tests = `
local p1, root, hum = makePlayer(1)
local p2 = makePlayer(2)
local ok, _, session = Service.Handle(p1, "Begin", "ForgottenGarden")
assert(ok and session and session.Id and catches == 0)
assert(not Service.Handle(p1, "Begin", "ForgottenGarden"))
assert(not Service.Handle(p2, "Reel", session.Id))
assert(not Service.Handle(p1, "Reel", session.Id + 1))
clock = session.StartsAt + (((rulesModule.Center - 0.05) / 0.9 - session.Phase) % 2) / rulesModule.Speed
ok = Service.Handle(p1, "Reel", session.Id); assert(ok and catches == 1)
assert(not Service.Handle(p1, "Reel", session.Id) and catches == 1)
clock += 1
ok, _, session = Service.Handle(p1, "Begin", "ForgottenGarden"); assert(ok)
root.Position = vector(30)
clock = session.StartsAt + 1
assert(not Service.Handle(p1, "Reel", session.Id) and catches == 1)
assert(not Service.Handle(p1, "Begin", "ForgottenGarden"))
root.Position = vector(0)
ok, _, session = Service.Handle(p1, "Begin", "ForgottenGarden"); assert(ok)
assert(Service.Handle(p1, "Cancel", session.Id))
assert(not Service.Handle(p1, "Reel", session.Id))
ok, _, session = Service.Handle(p1, "Begin", "ForgottenGarden"); assert(ok)
clock = session.StartsAt + rulesModule.Duration + 1
assert(not Service.Handle(p1, "Reel", session.Id))
hum.Health = 0
assert(not Service.Handle(p1, "Begin", "ForgottenGarden"))
hum.Health = 100
profiles[1].UnlockedRegions.ForgottenGarden = false
assert(not Service.Handle(p1, "Begin", "ForgottenGarden"))
return true
`;
const state = await LuauState.createAsync();
try {
    const replaced = service.replace(/return Service\s*$/, tests);
    if (replaced === service) throw new Error('Service return not found');
    await state.loadstring(prefix + '\n' + replaced, 'FishingSession fixtures', true)();
    console.log('Fishing session fixture passed: ownership, replay, proximity, cancellation, expiry, death and region lock.');
} finally { state.destroy(); }
