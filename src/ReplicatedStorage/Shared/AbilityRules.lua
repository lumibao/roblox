--!strict
-- Pure eligibility rules. The server owns the clock and cooldown table.
local Rules = {}
function Rules.CanCast(ability: any, chapter: number, now: number, readyAt: number): (boolean, string, number)
    if not ability then return false, "Unknown ability.", 0 end
    if chapter < ability.Chapter then return false, "Unlocks in chapter " .. tostring(ability.Chapter) .. ".", 0 end
    if now < readyAt then
        local remaining = math.ceil(readyAt - now)
        return false, "Ready in " .. tostring(remaining) .. "s.", remaining
    end
    return true, "Ready.", 0
end
return Rules
