--!strict
-- Transform saved progress into a read-only view for the trail journal.
-- This module never changes progression; rewards and unlocks remain server-owned.
local Journal = {}

function Journal.Describe(route: any, profile: any): any
    local unlocked = type(profile.UnlockedRegions) == "table" and profile.UnlockedRegions[route.RegionId] == true
    local saved = if type(profile.Expeditions) == "table" then profile.Expeditions[route.Id] else nil
    local nextStep = if type(saved) == "table" then tonumber(saved.NextStep) else nil
    if not nextStep or nextStep ~= nextStep or nextStep % 1 ~= 0 then nextStep = 1 end
    nextStep = math.clamp(nextStep, 1, #route.Steps + 1)
    local completed = nextStep > #route.Steps
    local steps = {}
    for index, step in ipairs(route.Steps) do
        local visited = index < nextStep
        table.insert(steps, {
            Title = if unlocked and (visited or index == nextStep) then step.Title else "Undiscovered stop",
            Text = if unlocked and visited then step.Text else nil,
            State = if not unlocked then "Locked" elseif visited then "Visited" elseif index == nextStep then "Next" else "Upcoming",
        })
    end
    return { Unlocked = unlocked, Completed = completed, Visited = nextStep - 1, Steps = steps }
end

return Journal
