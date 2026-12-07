--!strict
-- Pure decision logic; proximity and region access are checked separately by the server.
local Rules = {}
function Rules.Evaluate(answer: number, choice: number, hour: number, completed: boolean): string
    if completed then return "Recorded" end
    if hour >= 6 and hour < 18 then return "Daytime" end
    if choice ~= answer then return "Incorrect" end
    return "Solved"
end
return Rules
