--[[
	ShiftService.lua
	The night runs on a clock the server owns.

	Five stages, one timer, one difficulty number that scales with how many people
	are actually working. The client is told the state; it never counts down on
	its own authority, so a paused shift cannot be "un-paused" by a modified UI.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Net = require(game:GetService("ReplicatedStorage").Shared.Net)
local Security = require(script.Parent.SecurityService)

local PlayerDataService = require(script.Parent.PlayerDataService)
local AchievementService = require(script.Parent.AchievementService)

local ShiftService = {}

local state = {
	active = false,
	paused = false,
	stageIndex = 1,
	remaining = 0,
	elapsed = 0,
	durationScale = 1.0,
	clock = Config.Shift.InGameStartHour,
	difficulty = 1.0,
	shiftNumber = 0,
	stats = { sales = 0, served = 0, abandoned = 0 },
}

local listeners = {}

local function stage()
	return Config.Shift.Stages[state.stageIndex]
end

local function syncClock()
	local total = 0
	for index = 1, #Config.Shift.Stages do
		total = total + Config.Shift.Stages[index].seconds
	end
	local progress = 0
	for index = 1, state.stageIndex - 1 do
		progress = progress + Config.Shift.Stages[index].seconds
	end
	if stage() and stage().seconds > 0 then
		progress = progress + (stage().seconds - state.remaining)
	end
	local fraction = total > 0 and (progress / total) or 0
	local span = (Config.Shift.InGameEndHour + 24 - Config.Shift.InGameStartHour) % 24
	state.clock = (Config.Shift.InGameStartHour + fraction * span) % 24
end

function ShiftService.State()
	return {
		active = state.active,
		paused = state.paused,
		stageIndex = state.stageIndex,
		stageId = stage() and stage().id or "none",
		stageLabel = stage() and stage().label or "Closed",
		blurb = stage() and stage().blurb or "",
		stages = Config.Shift.Stages,
		remaining = math.max(0, math.floor(state.remaining + 0.5)),
		elapsed = math.floor(state.elapsed),
		clock = state.clock,
		difficulty = state.difficulty,
		shiftNumber = state.shiftNumber,
		stats = state.stats,
	}
end

local function broadcast()
	local snapshot = ShiftService.State()
	for _, player in ipairs(Players:GetPlayers()) do
		Net.FireClient(player, "ShiftState", snapshot)
	end
	for _, fn in ipairs(listeners) do
		pcall(fn, snapshot)
	end
end

function ShiftService.OnChange(fn)
	table.insert(listeners, fn)
end

local function scaleForPlayers()
	local count = math.max(1, #Players:GetPlayers())
	local table_ = Config.Difficulty.PlayerScaling
	return table_[math.min(count, #table_)] or 0.4
end

function ShiftService.Start(actor)
	if state.active then
		return false, "a shift is already running"
	end
	state.active = true
	state.paused = false
	state.stageIndex = 1
	state.remaining = Config.Shift.Stages[1].seconds * state.durationScale
	state.elapsed = 0
	state.clock = Config.Shift.InGameStartHour
	state.shiftNumber = state.shiftNumber + 1
	state.stats = { sales = 0, served = 0, abandoned = 0 }
	state.difficulty = scaleForPlayers()
	for _, player in ipairs(Players:GetPlayers()) do
		Net.FireClient(player, "Announce", "OPEN LATE",
			"Shift " .. tostring(state.shiftNumber) .. " begins. " .. Config.Shift.Stages[1].blurb, "shift")
	end
	Security.Audit(actor, "shift.start", nil, "ok",
		("shift=%d difficulty=%.2f"):format(state.shiftNumber, state.difficulty))
	broadcast()
	return true, "shift started"
end

function ShiftService.End(actor, reason)
	if not state.active then
		return false, "no shift is running"
	end
	local snapshot = ShiftService.State()
	state.active = false
	state.paused = false
	for _, player in ipairs(Players:GetPlayers()) do
		Net.FireClient(player, "Announce", "SHIFT OVER",
			("Sales %d · served %d · abandoned %d"):format(
				snapshot.stats.sales, snapshot.stats.served, snapshot.stats.abandoned), "shift")
		-- A finished shift counts for the player: one shift worked, mission
		-- progress, and the completion XP the config promises.
		local profile = PlayerDataService.Get(player)
		if profile then
			profile.shifts = (profile.shifts or 0) + 1
			PlayerDataService.AddProgress(player, "shifts", 1)
			PlayerDataService.Award(player, 0, Config.Economy.XpPerShiftComplete, 0)
			AchievementService.Check(player)
			Net.FireClient(player, "HudUpdate", { profile = PlayerDataService.Snapshot(player) })
		end
	end
	Security.Audit(actor, "shift.end", nil, "ok", tostring(reason or "stage finished"))
	broadcast()
	return true, "shift ended"
end

function ShiftService.Pause(actor)
	if not state.active then
		return false, "no shift is running"
	end
	if state.paused then
		return false, "already paused"
	end
	state.paused = true
	Security.Audit(actor, "shift.pause", nil, "ok", "")
	broadcast()
	return true, "paused"
end

function ShiftService.Resume(actor)
	if not state.active then
		return false, "no shift is running"
	end
	if not state.paused then
		return false, "not paused"
	end
	state.paused = false
	Security.Audit(actor, "shift.resume", nil, "ok", "")
	broadcast()
	return true, "resumed"
end

function ShiftService.Reset(actor)
	state.active = false
	state.paused = false
	state.stageIndex = 1
	state.remaining = 0
	state.elapsed = 0
	state.clock = Config.Shift.InGameStartHour
	state.stats = { sales = 0, served = 0, abandoned = 0 }
	Security.Audit(actor, "shift.reset", nil, "ok", "")
	broadcast()
	return true, "reset"
end

function ShiftService.SetDurationScale(actor, scale)
	scale = tonumber(scale)
	if not scale or scale < Config.Shift.MinDurationScale or scale > Config.Shift.MaxDurationScale then
		return false, ("duration scale must be %.2f–%.2f"):format(
			Config.Shift.MinDurationScale, Config.Shift.MaxDurationScale)
	end
	state.durationScale = scale
	Security.Audit(actor, "shift.duration", nil, "ok", ("scale=%.2f"):format(scale))
	broadcast()
	return true, ("duration scale %.2f"):format(scale)
end

function ShiftService.SetClock(actor, hour)
	hour = tonumber(hour)
	if not hour or hour < 0 or hour >= 24 then
		return false, "hour must be 0–23.99"
	end
	state.clock = hour
	Security.Audit(actor, "shift.settime", nil, "ok", ("hour=%.2f"):format(hour))
	broadcast()
	return true, ("clock set to %.2f"):format(hour)
end

function ShiftService.SetDifficulty(actor, difficulty)
	difficulty = tonumber(difficulty)
	if not difficulty or difficulty < 0.5 or difficulty > 2.0 then
		return false, "difficulty must be 0.5–2.0"
	end
	state.difficulty = difficulty
	Security.Audit(actor, "shift.difficulty", nil, "ok", ("difficulty=%.2f"):format(difficulty))
	broadcast()
	return true, ("difficulty %.2f"):format(difficulty)
end

function ShiftService.AddStat(key, amount)
	if state.stats[key] then
		state.stats[key] = state.stats[key] + (amount or 1)
	end
end

function ShiftService.IsRunning()
	return state.active and not state.paused
end

function ShiftService.StageId()
	return state.active and stage() and stage().id or "closed"
end

function ShiftService.Difficulty()
	return state.difficulty
end

function ShiftService.Init()
	RunService.Heartbeat:Connect(function(dt)
		if not state.active or state.paused then
			return
		end
		state.remaining = state.remaining - dt
		state.elapsed = state.elapsed + dt
		syncClock()
		if state.remaining <= 0 then
			if state.stageIndex < #Config.Shift.Stages then
				state.stageIndex = state.stageIndex + 1
				state.remaining = Config.Shift.Stages[state.stageIndex].seconds
				local newStage = Config.Shift.Stages[state.stageIndex]
				for _, player in ipairs(Players:GetPlayers()) do
					Net.FireClient(player, "Announce", newStage.label:upper(), newStage.blurb, "stage")
				end
				Security.Audit(nil, "shift.stage", nil, "ok", newStage.id)
				broadcast()
			else
				ShiftService.End(nil, "all stages complete")
			end
		end
	end)
	-- The clock label is cheap; two broadcasts a second keeps phones and PCs in
	-- step without sending a frame-by-frame countdown.
	task.spawn(function()
		while true do
			task.wait(0.5)
			if state.active then
				broadcast()
			end
		end
	end)
	return true
end

return ShiftService
