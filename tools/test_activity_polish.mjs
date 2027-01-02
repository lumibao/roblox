// Run the real proximity and buff helper functions with mock Luau objects.
// This does not simulate Roblox physics or networking.
import { LuauState } from 'luau-web';
import { readFileSync } from 'node:fs';
const source = readFileSync('src/ServerScriptService/Services/ActivityService.lua', 'utf8');
const start = source.indexOf('local function getBuffMultiplier');
const end = source.indexOf('-- Update physical 3D garden plot', start);
if (start < 0 || end < 0) throw new Error('Activity helper block not found');
const mock = `
local clock = 100
local os = {clock=function() return clock end}
local mt = {__sub=function(a,b) return {Magnitude=math.abs(a.n-b.n)} end}
local function vector(n) return setmetatable({n=n}, mt) end
local function part(n, anchored)
 return {Position=vector(n),Anchored=anchored,IsA=function(_, name) return name=="BasePart" end}
end
local soil=part(0,true)
local plot={FindFirstChild=function(_, name) if name=="SoilBed" then return soil end end}
local garden={FindFirstChild=function(_, name) if name=="GardenPlot_1" then return plot end end}
local hearth=part(1,true)
local cottage={FindFirstChild=function(_, name) if name=="CottageGardenPlots" then return garden elseif name=="CottageHearth" then return hearth end end}
local props={FindFirstChild=function() return nil end}
local world={FindFirstChild=function(_, name) if name=="StarlightCottage" then return cottage elseif name=="InteractiveProps" then return props end end}
local Workspace={FindFirstChild=function(_, name) if name=="AsteriaWorld" then return world end end}
local root=part(0,false)
local humanoid={Health=100}
local attributes={}
local character={FindFirstChild=function(_, name) if name=="HumanoidRootPart" then return root end end,
 FindFirstChildOfClass=function(_, name) if name=="Humanoid" then return humanoid end end,
 SetAttribute=function(_, key, value) attributes[key]=value end}
local player={Character=character}
local profile={UnlockedRegions={ForgottenGarden=true},ActiveBuffs={}}
local DataService={GetProfile=function() return profile end}
local ActivityService={}
`;
const tests = `
assert(nearGardenPlot(player, 1)); assert(not nearGardenPlot(player, 2))
root.Position=vector(37); assert(not nearGardenPlot(player, 1))
root.Position=vector(0); assert(nearCookingHearth(player,profile))
profile.UnlockedRegions.ForgottenGarden=false; assert(not nearCookingHearth(player,profile))
profile.UnlockedRegions.ForgottenGarden=true; humanoid.Health=0; assert(not nearGardenPlot(player,1))
humanoid.Health=100; soil.Anchored=false; assert(not nearGardenPlot(player,1)); soil.Anchored=true
profile.ActiveBuffs.SpeedBoost={ExpiresAt=105,Multiplier=1.3}
profile.ActiveBuffs.AllBlessing={ExpiresAt=110,Multiplier=1.2}
ActivityService.RefreshPlayerBuffAttributes(player)
assert(attributes.SpeedBuffMultiplier==1.3 and attributes.StaminaBuffMultiplier==1.2)
clock=106; ActivityService.RefreshPlayerBuffAttributes(player)
assert(attributes.SpeedBuffMultiplier==1.2 and attributes.StaminaBuffMultiplier==1.2)
clock=111; ActivityService.RefreshPlayerBuffAttributes(player)
assert(attributes.SpeedBuffMultiplier==1 and attributes.StaminaBuffMultiplier==1)
return true
`;
const state=await LuauState.createAsync();
try { await state.loadstring(mock+source.slice(start,end)+tests, 'activity helper fixture',true)(); console.log('Activity helper fixture passed: proximity, region, life, anchoring and overlapping buff expiry.'); }
finally {state.destroy()}
