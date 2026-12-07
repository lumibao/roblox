--!strict
-- Pure progression rules, independent of Roblox services and presentation.
-- `nextStep` is one-based; a completed expedition has nextStep == stepCount + 1.
local Rules = {}

function Rules.Evaluate(nextStep: number, stepCount: number, requestedStep: number): (string, number)
    if stepCount < 1 or stepCount % 1 ~= 0 then return "Invalid", nextStep end
    if nextStep < 1 or nextStep > stepCount + 1 or nextStep % 1 ~= 0 then return "Invalid", nextStep end
    if requestedStep < 1 or requestedStep > stepCount or requestedStep % 1 ~= 0 then return "Invalid", nextStep end
    if nextStep > stepCount then return "Completed", nextStep end
    if requestedStep < nextStep then return "Revisit", nextStep end
    if requestedStep > nextStep then return "OutOfOrder", nextStep end
    if requestedStep == stepCount then return "Finished", nextStep + 1 end
    return "Advanced", nextStep + 1
end

return Rules
