--[[
	Keepsakes.lua
	Twelve small brass stars, hidden around the building.

	They are deliberately NOT personal objects. A ticket stub or a pressed flower
	would be me inventing something that belongs to you, so these are museum
	tokens: numbered brass stars that exist only to reward looking closely. Their
	positions are in tools/building.py (KEEPSAKES); their words are here.
]]

local Keepsakes = {}

Keepsakes.All = {
	{ index = 1, name = "Star I — Near the sculpture", hint = "Where the bronze almost touches." },
	{ index = 2, name = "Star II — Behind the directory", hint = "Look at the floor by the board nobody reads." },
	{ index = 3, name = "Star III — Year One, first wall", hint = "Down low, close to the skirting." },
	{ index = 4, name = "Star IV — Under the far bench", hint = "Year One ends in a corner that is easy to skip." },
	{ index = 5, name = "Star V — Year Two, north end", hint = "By the wall the paintings do not reach." },
	{ index = 6, name = "Star VI — Year Two, far end", hint = "Before the stairs, look down." },
	{ index = 7, name = "Star VII — Across the corridor", hint = "Opposite the last frame of the second year." },
	{ index = 8, name = "Star VIII — Year Three, first wall", hint = "Just inside, if you are already looking." },
	{ index = 9, name = "Star IX — Year Three, far end", hint = "Past the last exhibit, on the floor." },
	{ index = 10, name = "Star X — Bottom of the stairs", hint = "The archive is dark. It is still there." },
	{ index = 11, name = "Star XI — Archive corner", hint = "The corner with no light on it." },
	{ index = 12, name = "Star XII — Behind the archive bench", hint = "Look where you would sit." },
}

Keepsakes.ById = {}
for _, star in ipairs(Keepsakes.All) do
	Keepsakes.ById[star.index] = star
end

Keepsakes.Count = #Keepsakes.All

function Keepsakes.Get(index)
	return Keepsakes.ById[index]
end

function Keepsakes.NameOf(index)
	local star = Keepsakes.ById[index]
	return star and star.name or ("Star " .. tostring(index))
end

return Keepsakes
