--[[
	Config.lua
	The safe half of the configuration: everything a client is allowed to know.

	There is deliberately no owner UserId and no staff roster in this file. Those
	live in ServerScriptService/ServerConfig.lua and the staff DataStore, because
	anything in ReplicatedStorage is readable — and editable — by every client.
]]

local Config = {}

Config.Title = "OPEN LATE: AFTER HOURS"
Config.Subtitle = "The last employee locked up at 11:40. The lights are still on."
Config.MaxPlayers = 6

-- Palette, from the brief. Used by the UI and by the map builder.
Config.Palette = {
	MidnightNavy = Color3.fromRGB(16, 24, 39),     -- #101827
	RainBlue = Color3.fromRGB(36, 59, 83),         -- #243B53
	NeonCyan = Color3.fromRGB(77, 208, 225),       -- #4DD0E1
	WarmAmber = Color3.fromRGB(255, 196, 107),     -- #FFC46B
	MysteryPurple = Color3.fromRGB(166, 107, 221), -- #A66BDD
	FogSilver = Color3.fromRGB(170, 180, 195),     -- #AAB4C3
	White = Color3.fromRGB(248, 250, 252),
	Ink = Color3.fromRGB(8, 12, 20),
}

Config.PaletteHex = {
	MidnightNavy = "#101827",
	RainBlue = "#243B53",
	NeonCyan = "#4DD0E1",
	WarmAmber = "#FFC46B",
	MysteryPurple = "#A66BDD",
	FogSilver = "#AAB4C3",
}

-- Jobs a player can take at the start of a shift. Everyone can do everything;
-- the job only decides which station they start at and what the HUD calls them.
Config.Jobs = {
	{ id = "cashier", label = "Cashier", station = "register", blurb = "Scan, bag, thank them." },
	{ id = "stocker", label = "Stocker", station = "shelf", blurb = "Fill the shelves before they empty." },
	{ id = "cleaner", label = "Cleaner", station = "mop", blurb = "Spills cost reputation." },
	{ id = "food", label = "Food Attendant", station = "cook", blurb = "The coffee machine is older than you." },
	{ id = "security", label = "Security", station = "cctv", blurb = "Watch the cameras. Notice what changes." },
	{ id = "delivery", label = "Deliveries", station = "crate", blurb = "The crates do not unload themselves." },
	{ id = "maintenance", label = "Maintenance", station = "repair", blurb = "Everything in here is older than you." },
}

Config.Shift = {
	Stages = {
		{ id = "preparation", label = "Preparation", seconds = 60,
			blurb = "Open the shutters, count the till, ignore the phone." },
		{ id = "normal", label = "Normal Hours", seconds = 240,
			blurb = "The ordinary part of the night." },
		{ id = "strange", label = "Strange Hours", seconds = 220,
			blurb = "The customers are quieter than they should be." },
		{ id = "finale", label = "The Last Customer", seconds = 150,
			blurb = "Someone is still in aisle four." },
		{ id = "results", label = "Shift Results", seconds = 45,
			blurb = "Count it up and go home." },
	},
	MinDurationScale = 0.6,
	MaxDurationScale = 1.4,
	InGameStartHour = 22.0,      -- 10pm
	InGameEndHour = 6.0,         -- 6am
}

-- Difficulty scales with how many people are actually working, so a solo owner
-- is not buried and a full server is not idle.
Config.Difficulty = {
	PlayerScaling = { 1.0, 0.72, 0.58, 0.48, 0.42, 0.38 },  -- index = player count
	BaseCustomerInterval = 9.0,
	MinCustomerInterval = 3.2,
	CustomerPatience = 26.0,
}

Config.Economy = {
	StartCash = 120,
	SaleBase = 8,
	SalePerItem = 3,
	BagBonus = 2,
	CleanReward = 12,
	StockReward = 9,
	FoodReward = 14,
	CctvCheckReward = 6,
	AbandonPenalty = 10,
	XpPerSale = 6,
	XpPerTask = 4,
	XpPerShiftComplete = 40,
	LevelCurve = function(level)
		return 120 + (level - 1) * 90
	end,
	Upgrades = {
		{ id = "shelves", label = "Wider Shelves", cost = 400, blurb = "Stock lasts 25% longer." },
		{ id = "till", label = "Faster Till", cost = 650, blurb = "Scanning takes less time." },
		{ id = "fridge", label = "New Fridges", cost = 800, blurb = "Fewer breakdowns." },
		{ id = "sign", label = "Bigger Sign", cost = 1200, blurb = "More customers, more money." },
		{ id = "coffee", label = "Better Coffee", cost = 900, blurb = "Food customers pay more." },
	},
}

--[[
	Game Passes.

	The ids are ZERO on purpose: they do not exist until the Owner creates them in
	the Creator Dashboard of this experience and pastes the numbers in. A zero id
	means "not configured" everywhere in the code — the shop shows the product as
	unavailable rather than pretending to sell it, and nothing is granted.
]]
Config.Passes = {
	{
		id = "vip", passId = 0, name = "Night Shift VIP", suggestedPrice = 249,
		blurb = "The uniform, the gold name tag, the entrance, the emotes.",
		perks = {
			"Exclusive VIP uniform", "Golden name tag", "Special entrance animation",
			"Exclusive emotes", "VIP dressing room", "Store decorations",
			"Profile frame", "VIP chat tag",
		},
	},
	{
		id = "executive", passId = 0, name = "Midnight Executive", suggestedPrice = 399,
		blurb = "A different kind of uniform, and an office to wear it in.",
		perks = {
			"Executive uniform", "Exclusive accessories", "Office decorations",
			"Victory animation", "Executive title", "Photo poses",
		},
	},
	{
		id = "lucky", passId = 0, name = "Lucky Employee", suggestedPrice = 149,
		blurb = "Small, bright, and slightly too lucky at the till.",
		perks = {
			"Lucky employee uniform", "Exclusive badge", "Special emotes",
			"Profile decoration", "Cosmetic checkout effects",
		},
	},
}

-- Emotes are cosmetic and cheap, so they are checked against a fixed list on
-- the server rather than accepting whatever id a client sends.
Config.Emotes = {
	{ id = "wave", label = "Wave", character = "wave" },
	{ id = "nod", label = "Nod", character = "nod" },
	{ id = "shrug", label = "Shrug", character = "shrug" },
	{ id = "sweep", label = "Sweep", character = "sweep" },
	{ id = "salute", label = "Salute", character = "salute" },
	{ id = "look", label = "Look Around", character = "look" },
	{ id = "point", label = "Point", character = "point" },
	{ id = "celebrate", label = "Celebrate", character = "celebrate" },
}

Config.EmoteById = {}
for _, emote in ipairs(Config.Emotes) do
	Config.EmoteById[emote.id] = emote
end

--[[
	Audio cues.

	Every id is ZERO: no sound asset ids are invented. A cue with id 0 is simply
	not played, and the client says so once in the output rather than erroring.
	When the Owner uploads sounds, they paste the id here and the cue starts
	working with no other change.

	Volume groups are separate so a player can keep the ambience quiet while still
	hearing the till.
]]
Config.Audio = {
	{ id = "ambience_store", soundId = 0, group = "ambience", looped = true,
		label = "Store ambience (fridge hum, fluorescent buzz)" },
	{ id = "ambience_rain", soundId = 0, group = "ambience", looped = true,
		label = "Rain on the parking lot" },
	{ id = "music_night", soundId = 0, group = "music", looped = true,
		label = "Late night radio (music)" },
	{ id = "music_finale", soundId = 0, group = "music", looped = true,
		label = "Finale cue" },
	{ id = "sfx_register", soundId = 0, group = "sfx", label = "Till scan and drawer" },
	{ id = "sfx_door", soundId = 0, group = "sfx", label = "Front door chime" },
	{ id = "sfx_phone", soundId = 0, group = "sfx", label = "Store phone ringing" },
	{ id = "sfx_powerdown", soundId = 0, group = "sfx", label = "Power cutting out" },
	{ id = "sfx_step", soundId = 0, group = "sfx", label = "Footsteps" },
	{ id = "sfx_reward", soundId = 0, group = "sfx", label = "Reward chime" },
	-- Cues the game already calls. Each one is silent until the Owner uploads a
	-- sound and pastes its id; the call sites and volume groups are already wired.
	{ id = "sfx_mystery", soundId = 0, group = "sfx", label = "Mystery beat" },
	{ id = "sfx_bag", soundId = 0, group = "sfx", label = "Bagging product" },
	{ id = "sfx_cook", soundId = 0, group = "sfx", label = "Food preparation" },
	{ id = "sfx_coffee", soundId = 0, group = "sfx", label = "Coffee pouring" },
	{ id = "sfx_fridge", soundId = 0, group = "sfx", label = "Fridge door and hum" },
	{ id = "sfx_mop", soundId = 0, group = "sfx", label = "Mop on tile" },
	{ id = "sfx_cctv", soundId = 0, group = "sfx", label = "CCTV static" },
}

Config.AudioById = {}
for _, cue in ipairs(Config.Audio) do
	Config.AudioById[cue.id] = cue
end

--[[
	THE LAST EMPLOYEE — the five things the store left behind.

	The text lives here so the journal can show what you have found without
	reading the map, and so the story is one file to edit. `id` matches the
	`MoStoryId` attribute on the collectible part built by tools/map_core.py.
]]
Config.Story = {
	{ id = "receipt", order = 1, title = "A Receipt From 1998",
		area = "Sales Floor", line = "A receipt dated 1998. The cashier's name is yours." },
	{ id = "note", order = 2, title = "The Stockroom Note",
		area = "Stockroom", line = "\"Do not count the aisles after 03:00.\"" },
	{ id = "delivery", order = 3, title = "The Delivery Log",
		area = "Office", line = "One signature, repeated down the page, for years." },
	{ id = "photo", order = 4, title = "The Break Room Photo",
		area = "Break Room", line = "Everyone is smiling. Someone is standing in the corner." },
	{ id = "key", order = 5, title = "The Unlisted Key",
		area = "Secret Room", line = "It fits a door that is not on any plan." },
}

Config.StoryById = {}
for _, entry in ipairs(Config.Story) do
	Config.StoryById[entry.id] = entry
end

Config.RoleLabels = {
	OWNER = "Owner",
	HEAD_ADMIN = "Head Admin",
	ADMIN = "Admin",
	MODERATOR = "Moderator",
}

-- What the client is allowed to *draw*. The server checks the same names
-- against its own role table on every request; this list is presentation only.
Config.AdminModules = {
	"dashboard", "players", "shift", "environment", "events",
	"announce", "staff", "logs", "console",
}

--[[
	Animation configuration.

	Every id is ZERO. No animation asset ids are invented anywhere in this
	project: an entry with `assetId = 0` is played procedurally (or not at all,
	for the ones that need a real rig), and the client says so once in the output.
	`markers` are the moments a sound or an object tween should be synchronised
	with — the scanner beep fires at "scan", not when the button is pressed.
]]
Config.Animations = {
	-- player
	{ id = "idle", rig = "player", assetId = 0, looped = true, priority = "Idle",
		label = "Idle", markers = {} },
	{ id = "walk", rig = "player", assetId = 0, looped = true, priority = "Movement",
		label = "Walk", markers = { "footstep_left", "footstep_right" } },
	{ id = "run", rig = "player", assetId = 0, looped = true, priority = "Movement",
		label = "Run", markers = { "footstep_left", "footstep_right" } },
	{ id = "carry", rig = "player", assetId = 0, looped = true, priority = "Action",
		label = "Carrying a box", markers = {} },
	{ id = "scan", rig = "player", assetId = 0, looped = false, priority = "Action",
		label = "Scanning", markers = { "scan", "beep" } },
	{ id = "bag", rig = "player", assetId = 0, looped = false, priority = "Action",
		label = "Bagging", markers = { "bag" } },
	{ id = "mop", rig = "player", assetId = 0, looped = true, priority = "Action",
		label = "Mopping", markers = { "swish" } },
	{ id = "sweep", rig = "player", assetId = 0, looped = true, priority = "Action",
		label = "Sweeping", markers = { "swish" } },
	{ id = "cook", rig = "player", assetId = 0, looped = true, priority = "Action",
		label = "Preparing food", markers = { "sizzle" } },
	{ id = "pour", rig = "player", assetId = 0, looped = false, priority = "Action",
		label = "Pouring coffee", markers = { "pour" } },
	{ id = "cctv", rig = "player", assetId = 0, looped = true, priority = "Action",
		label = "Watching cameras", markers = {} },
	{ id = "fridge", rig = "player", assetId = 0, looped = false, priority = "Action",
		label = "Opening a fridge", markers = { "door" } },
	{ id = "pickup", rig = "player", assetId = 0, looped = false, priority = "Action",
		label = "Picking something up", markers = { "pickup" } },
	{ id = "look", rig = "player", assetId = 0, looped = false, priority = "Action",
		label = "Looking around", markers = {} },
	{ id = "scared", rig = "player", assetId = 0, looped = false, priority = "Action",
		label = "Reacting", markers = {} },
	{ id = "celebrate", rig = "player", assetId = 0, looped = false, priority = "Action",
		label = "Celebrating", markers = { "cheer" } },

	-- NPC
	{ id = "npc_walk", rig = "npc", assetId = 0, looped = true, priority = "Movement",
		label = "Walking", markers = { "footstep" } },
	{ id = "npc_idle", rig = "npc", assetId = 0, looped = true, priority = "Idle",
		label = "Waiting", markers = {} },
	{ id = "npc_browse", rig = "npc", assetId = 0, looped = false, priority = "Action",
		label = "Looking at products", markers = {} },
	{ id = "npc_pickup", rig = "npc", assetId = 0, looped = false, priority = "Action",
		label = "Taking an item", markers = { "pickup" } },
	{ id = "npc_talk", rig = "npc", assetId = 0, looped = false, priority = "Action",
		label = "Talking", markers = {} },
	{ id = "npc_pay", rig = "npc", assetId = 0, looped = false, priority = "Action",
		label = "Paying", markers = { "drawer" } },
	{ id = "npc_turn", rig = "npc", assetId = 0, looped = false, priority = "Action",
		label = "Turning", markers = {} },
	{ id = "npc_suspicious", rig = "npc", assetId = 0, looped = true, priority = "Action",
		label = "Standing too still", markers = {} },
}

Config.AnimationById = {}
for _, animation in ipairs(Config.Animations) do
	Config.AnimationById[animation.id] = animation
end

--[[
	Missions.

	Progress is already recorded by the server (sales, items scanned, shifts
	worked, tasks). A mission is a goal over those counters plus a reward the
	server pays. `scope` lets the same definition run daily and weekly: the
	counter is stored under `<scope>:<id>` and rolls over when the stamp changes.
]]
--[[
	Achievements.

	Lifetime, not per-shift: `metric` names a value already on the profile (or one
	derived from it) and `target` is the number that earns the badge. The server
	checks them after anything that could move a metric, pays once, and records the
	unlock on the profile. The client only ever sees the result.
]]
Config.Achievements = {
	{ id = "first_sale", label = "First Customer", metric = "sales", target = 1,
		blurb = "Ring up your first sale.", cash = 25, xp = 10 },
	{ id = "till_50", label = "Fifty Through the Till", metric = "sales", target = 50,
		blurb = "Serve fifty customers.", cash = 150, xp = 60 },
	{ id = "items_500", label = "Five Hundred Scans", metric = "itemsScanned", target = 500,
		blurb = "Scan five hundred items.", cash = 300, xp = 120 },
	{ id = "night_one", label = "One Night Done", metric = "shifts", target = 1,
		blurb = "Finish a shift.", cash = 50, xp = 25 },
	{ id = "night_ten", label = "The Regular", metric = "shifts", target = 10,
		blurb = "Finish ten shifts.", cash = 400, xp = 200 },
	{ id = "level_5", label = "Shift Lead", metric = "level", target = 5,
		blurb = "Reach level 5.", cash = 200, xp = 0 },
	{ id = "level_10", label = "Assistant Manager", metric = "level", target = 10,
		blurb = "Reach level 10.", cash = 500, xp = 0 },
	{ id = "rep_100", label = "A Clean Store", metric = "reputation", target = 100,
		blurb = "Reach 100 reputation.", cash = 180, xp = 80 },
	{ id = "story_first", label = "Something Left Behind", metric = "story", target = 1,
		blurb = "Find the first thing the last employee left.", cash = 60, xp = 40 },
	{ id = "story_all", label = "The Last Employee", metric = "story", target = 5,
		blurb = "Find everything.", cash = 600, xp = 300 },
	{ id = "upgrade_first", label = "New Fittings", metric = "upgrades", target = 1,
		blurb = "Install your first upgrade.", cash = 40, xp = 20 },
	{ id = "upgrade_all", label = "The Whole Store", metric = "upgrades", target = 5,
		blurb = "Install every upgrade.", cash = 350, xp = 150 },
	{ id = "veteran", label = "Ten Hours of Night", metric = "secondsWorked", target = 36000,
		blurb = "Work ten hours of store time.", cash = 450, xp = 250 },
}

Config.AchievementById = {}
for _, entry in ipairs(Config.Achievements) do
	Config.AchievementById[entry.id] = entry
end

Config.Missions = {
	{ id = "till_10", scope = "daily", label = "Ten at the till",
		blurb = "Serve ten customers.", counter = "sales", target = 10, cash = 60, xp = 30 },
	{ id = "restock_5", scope = "daily", label = "Fill the shelves",
		blurb = "Restock five times.", counter = "tasks", target = 5, cash = 50, xp = 25 },
	{ id = "shift_1", scope = "daily", label = "One night, done",
		blurb = "Finish a shift.", counter = "shifts", target = 1, cash = 80, xp = 40 },
	{ id = "till_100", scope = "weekly", label = "The regulars know you",
		blurb = "Serve a hundred customers.", counter = "sales", target = 100, cash = 400, xp = 150 },
	{ id = "items_250", scope = "weekly", label = "Two hundred and fifty items",
		blurb = "Scan 250 items.", counter = "items", target = 250, cash = 350, xp = 140 },
	{ id = "shifts_5", scope = "weekly", label = "Five nights",
		blurb = "Finish five shifts.", counter = "shifts", target = 5, cash = 500, xp = 200 },
}

Config.Settings = {
	DefaultMusicVolume = 0.5,
	DefaultSfxVolume = 0.7,
	DefaultAmbienceVolume = 0.6,
	DefaultCameraSensitivity = 1.0,
	DefaultUiScale = 1.0,
	CameraMaxZoom = 30,
	-- Comfort options. Reduced motion removes the flicker, the camera shake and
	-- the sliding panel transitions; none of them are ever required to play.
	DefaultReducedMotion = false,
	DefaultScreenShake = true,
	SensitivityRange = { 0.4, 2.0 },
	UiScaleRange = { 0.8, 1.25 },
}

function Config.PassById(id)
	for _, pass in ipairs(Config.Passes) do
		if pass.id == id then
			return pass
		end
	end
	return nil
end

function Config.PassByProductId(productId)
	for _, pass in ipairs(Config.Passes) do
		if pass.passId ~= 0 and pass.passId == productId then
			return pass
		end
	end
	return nil
end

function Config.IsConfigured(pass)
	return pass ~= nil and pass.passId ~= 0
end

return Config
