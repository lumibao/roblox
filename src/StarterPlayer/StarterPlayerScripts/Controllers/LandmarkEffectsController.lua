--!strict
-- Short-lived client-only landmark reactions; no world state is replicated.
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")
local Weather = require(script.Parent:WaitForChild("WeatherVisualController"))
local Controller = {}

function Controller.React(landmark: any)
    if not landmark.ReactionType or not landmark.Position then return end
    local anchor = Instance.new("Part")
    anchor.Name = "AsteriaLandmarkReaction"
    anchor.Size = Vector3.new(3, 1, 3)
    anchor.Position = landmark.Position + Vector3.new(0, 3, 0)
    anchor.Transparency = 1
    anchor.Anchored = true
    anchor.CanCollide = false
    anchor.CanQuery = false
    anchor.CanTouch = false
    anchor.Parent = Workspace
    local particles = Instance.new("ParticleEmitter")
    particles.Rate = 0
    particles.Lifetime = NumberRange.new(1.5, 2.8)
    particles.Speed = NumberRange.new(2, 5)
    particles.SpreadAngle = Vector2.new(180, 180)
    particles.LightEmission = 0.7
    particles.Size = NumberSequence.new(0.25)
    particles.Color = if landmark.ReactionType == "BlossomOpen"
        then ColorSequence.new(Color3.fromRGB(255, 183, 220), Color3.fromRGB(195, 154, 255))
        else ColorSequence.new(Color3.fromRGB(255, 225, 150), Color3.fromRGB(158, 228, 255))
    particles.Parent = anchor
    local count = if Weather.ParticleDensity == "Low" then 8 elseif Weather.ParticleDensity == "Medium" then 16 else 28
    particles:Emit(count)
    Debris:AddItem(anchor, 4)
end

return Controller
