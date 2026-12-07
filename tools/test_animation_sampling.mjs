// Exercise the real cache and sampler in a mock Luau environment, not Roblox Studio.
import { LuauState } from 'luau-web';
import { readFileSync } from 'node:fs';
const source = readFileSync('src/StarterPlayer/StarterPlayerScripts/Controllers/AnimationController.lua', 'utf8');
const start = source.indexOf('type PoseSample =');
const end = source.indexOf('\nlocal function collectMotors', start);
if (start < 0 || end < 0) throw new Error('Animation sampler not found');
const fixture = `
local TweenService = {GetValue=function(_, alpha) return alpha end}
local Enum = {EasingStyle={Cubic="cubic"}, EasingDirection={InOut="inout"}}
local function cf(n)
 return {value=n, Lerp=function(self, other, alpha) return cf(self.value+(other.value-self.value)*alpha) end}
end
local style={Name="Cubic"}; local direction={Name="InOut"}
local function pose(name, value)
 return {Name=name, CFrame=cf(value), EasingStyle=style, EasingDirection=direction,
         IsA=function(_, kind) return kind == "Pose" end}
end
local function frame(time, value)
 return {Time=time, IsA=function(_, kind) return kind == "Keyframe" end,
         GetDescendants=function() return {pose("Head", value)} end}
end
local reads=0
local seq={GetChildren=function() reads+=1; return {frame(2,20),frame(0,0),frame(1,10)} end}
`;
const tests = `
assert(sampleKeyframeSequence(seq,"Missing",0) == nil)
assert(sampleKeyframeSequence(seq,"Head",-1).value == 0)
assert(sampleKeyframeSequence(seq,"Head",0.5).value == 5)
assert(sampleKeyframeSequence(seq,"Head",1.5).value == 15)
assert(sampleKeyframeSequence(seq,"Head",4).value == 20)
assert(getSequenceCache(seq).Duration == 2)
assert(reads == 1)
return true
`;
const state = await LuauState.createAsync();
try {
    await state.loadstring(fixture + source.slice(start, end) + tests, 'animation sampler fixtures', true)();
    console.log('Animation sampler fixture passed: cached sorted poses, bounds, interpolation and duration.');
} finally { state.destroy(); }
