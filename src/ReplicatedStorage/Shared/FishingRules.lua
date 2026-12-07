--!strict
-- Shared timing math for the bobber display and server-side reel judgement.
-- Time values are Workspace:GetServerTimeNow() timestamps, not client-supplied hits.
local Rules = {}
Rules.Center = 0.52
Rules.Speed = 1.15
Rules.Duration = 12

function Rules.Position(now: number, startsAt: number, phase: number): number
    local elapsed = math.max(0, now - startsAt)
    local cycle = (elapsed * Rules.Speed + phase) % 2
    return 0.05 + 0.9 * (1 - math.abs(cycle - 1))
end

function Rules.Judge(now: number, startsAt: number, phase: number, width: number): (string, number)
    if now < startsAt then return "TooEarly", 0 end
    if now > startsAt + Rules.Duration then return "Expired", 0 end
    local distance = math.abs(Rules.Position(now, startsAt, phase) - Rules.Center)
    local halfWidth = math.clamp(width, 0.05, 0.5) / 2
    if distance > halfWidth then return "Miss", 0 end
    return "Caught", math.clamp(1 - distance / halfWidth * 0.45, 0.55, 1)
end
return Rules
