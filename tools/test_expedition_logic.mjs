// Optional local pure-logic tests. Install luau-web separately to run with Node.
import { LuauState } from 'luau-web';
import { readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';

const state = await LuauState.createAsync();
let count = 0;
function compileDirectory(dir) {
    for (const item of readdirSync(dir, { withFileTypes: true })) {
        const path = join(dir, item.name);
        if (item.isDirectory()) compileDirectory(path);
        else if (path.endsWith('.lua')) {
            state.loadstring(readFileSync(path, 'utf8'), path, true);
            count++;
        }
    }
}
function runTests(path, returnExpression, assertions) {
    const source = readFileSync(path, 'utf8');
    const pattern = new RegExp(`return ${returnExpression}\\s*$`);
    if (!pattern.test(source)) throw new Error(`Module return not found: ${path}`);
    return state.loadstring(source.replace(pattern, assertions), path + ' tests', true)();
}
try {
    compileDirectory('src');
    await runTests('src/ReplicatedStorage/Shared/ExpeditionRules.lua', 'Rules', `
local s,n = Rules.Evaluate(1,3,2); assert(s == "OutOfOrder" and n == 1)
s,n = Rules.Evaluate(1,3,1); assert(s == "Advanced" and n == 2)
s,n = Rules.Evaluate(2,3,1); assert(s == "Revisit" and n == 2)
s,n = Rules.Evaluate(3,3,3); assert(s == "Finished" and n == 4)
s,n = Rules.Evaluate(4,3,3); assert(s == "Completed" and n == 4)
s,n = Rules.Evaluate(1,3,1.5); assert(s == "Invalid")
return true`);
    await runTests('src/ReplicatedStorage/Shared/ExpeditionJournal.lua', 'Journal', `
local route = { Id = "a", RegionId = "r", Steps = {{Title="One",Text="First"},{Title="Two",Text="Second"},{Title="Three",Text="Third"}} }
local view = Journal.Describe(route, {UnlockedRegions={}})
assert(not view.Unlocked and view.Steps[1].Text == nil)
view = Journal.Describe(route, {UnlockedRegions={r=true}, Expeditions={a={NextStep=2}}})
assert(view.Visited == 1 and view.Steps[1].Text == "First" and view.Steps[2].State == "Next" and view.Steps[2].Text == nil)
view = Journal.Describe(route, {UnlockedRegions={r=true}, Expeditions={a={NextStep=4}}})
assert(view.Completed and view.Visited == 3)
view = Journal.Describe(route, {UnlockedRegions={r=true}, Expeditions={a={NextStep=0/0}}})
assert(view.Visited == 0)
return true`);
    await runTests('src/ReplicatedStorage/Shared/AbilityRules.lua', 'Rules', `
local spell = {Chapter=3}
local ok, _, remaining = Rules.CanCast(spell, 2, 10, 0); assert(not ok and remaining == 0)
ok, _, remaining = Rules.CanCast(spell, 3, 10, 14.2); assert(not ok and remaining == 5)
ok = Rules.CanCast(spell, 3, 15, 14); assert(ok)
ok = Rules.CanCast(nil, 3, 15, 0); assert(not ok)
return true`);
    await runTests('src/ReplicatedStorage/Shared/StargazingRules.lua', 'Rules', `
assert(Rules.Evaluate(2, 2, 12, false) == "Daytime")
assert(Rules.Evaluate(2, 1, 22, false) == "Incorrect")
assert(Rules.Evaluate(2, 2, 18, false) == "Solved")
assert(Rules.Evaluate(2, 2, 5.9, false) == "Solved")
assert(Rules.Evaluate(2, 1, 12, true) == "Recorded")
return true`);
    await runTests('src/ReplicatedStorage/Shared/FishingRules.lua', 'Rules', `
local starts, phase = 100, 0
assert(math.abs(Rules.Position(starts, starts, phase) - 0.05) < 0.00001)
assert(math.abs(Rules.Position(starts + 2 / Rules.Speed, starts, phase) - 0.05) < 0.00001)
local result, precision = Rules.Judge(99.9, starts, phase, 0.28); assert(result == "TooEarly" and precision == 0)
result = Rules.Judge(starts + Rules.Duration + 0.01, starts, phase, 0.28); assert(result == "Expired")
result = Rules.Judge(starts, starts, phase, 0.28); assert(result == "Miss")
local centerTime = starts + ((Rules.Center - 0.05) / 0.9) / Rules.Speed
result, precision = Rules.Judge(centerTime, starts, phase, 0.28); assert(result == "Caught" and precision > 0.99)
result, precision = Rules.Judge(centerTime + 0.25, starts, phase, 0.28); assert(result == "Miss" and precision == 0)
return true`);
    console.log(`Compiled ${count} Luau files; 5 pure logic suites passed.`);
} finally { state.destroy(); }
