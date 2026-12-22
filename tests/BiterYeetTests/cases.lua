local plan = require("__BiterYeet__/flight")

local cases = {}

local function arena(player)
	local surface = player.surface
	surface.request_to_generate_chunks({0, 0}, 2)
	surface.force_generate_chunk_requests()
	for _, entity in pairs(surface.find_entities({{-30, -30}, {30, 30}})) do
		if (entity ~= player.character) then
			entity.destroy()
		end
	end
	-- natural nests would fling their own biters into the arena
	for _, entity in pairs(surface.find_entities_filtered({force = "enemy"})) do
		entity.destroy()
	end
	-- keep the player out of biter range
	player.teleport({-25.5, -25.5})
end

local function distance(a, b)
	return math.sqrt((a.x - b.x)^2 + (a.y - b.y)^2)
end

local function nest(player, context)
	arena(player)
	context.spawner = player.surface.create_entity({name = "biter-spawner", position = {0.5, 0.5}, force = "enemy"})
end

local function FlightFrom(spawner)
	for _, flight in pairs(storage.flights) do
		if (flight.surface == spawner.surface and distance(flight.path[0], spawner.position) < 5) then
			return flight
		end
	end
end

-- a step that waits for the nest's first flight, runs run(player, context, flight), then waits for the landing
local function OnFirstFlight(run)
	return function(player, context)
		local flight = FlightFrom(context.spawner)
		if (flight == nil) then
			return "retry"
		end
		context.flight = flight
		context.target = flight.path[flight.AirTime]
		return run(player, context, flight) or flight.AirTime + 2
	end
end

local function LandedBiters(player, context)
	local landed = {}
	for _, unit in pairs(player.surface.find_entities_filtered({type = "unit", position = context.target, radius = 6})) do
		if (unit ~= context.bystander) then
			table.insert(landed, unit)
		end
	end
	return landed
end

local function AssertFlightOver(player, context)
	for _, flight in pairs(storage.flights) do
		assert(flight ~= context.flight, "flight was not cleaned up")
	end
end

cases.flight_plan = {
	function()
		local path, AirTime = plan({x = 1, y = 2}, 0, 30, 0.5)
		assert(AirTime == 60, "air time is "..AirTime)
		assert(path[0].x == 1 and path[0].y == 2 and path[0].height == 0, "path does not start on the ground at the start")
		assert(math.abs(path[60].x - 31) < 0.001 and math.abs(path[60].y - 2) < 0.001 and path[60].height == 0, "path does not end on the ground at the target")
		assert(path[30].height > 1, "path has no arc")
		local _, short = plan({x = 0, y = 0}, 0, 0.1, 0.8)
		assert(short >= 1, "a very short flight has no air time")
	end
}

cases.mimimi_clips_exist = {
	function()
		for count = 1, 7 do
			assert(helpers.is_valid_sound_path("biter-yeet-mimimi-"..count), "no clip with "..count.." mi")
		end
	end
}

cases.units_have_flight_sprites = {
	function()
		for _, name in pairs({"small-biter", "behemoth-biter", "small-spitter", "behemoth-spitter"}) do
			assert(helpers.is_valid_sprite_path("biter-yeet-"..name), "no flight sprite for "..name)
		end
	end
}

cases.nest_flings_spawned_biter = {
	nest,
	OnFirstFlight(function(player, context, flight)
		assert(player.surface.count_entities_filtered({type = "unit"}) == 0, "the biter is still in the world mid-air")
		assert(flight.sprite.valid, "flight has no sprite")
		assert(#storage.launchers[context.spawner.unit_number] == 3, "nest did not get its launchers")
		local target = flight.path[flight.AirTime]
		context.bystander = player.surface.create_entity({name = "small-biter", position = {target.x + 1.5, target.y}, force = "enemy"})
		-- so it does not wander out of the impact radius
		context.bystander.disabled_by_script = true
		context.chest = player.surface.create_entity({name = "steel-chest", position = {target.x - 1.5, target.y}, force = player.force})
		return flight.AirTime + 1
	end),
	function(player, context)
		local biter = LandedBiters(player, context)[1]
		assert(biter, "no biter landed at the target")
		assert(distance(biter.position, context.spawner.position) > 8, "biter landed next to its nest")
		assert(context.flight.sprite.valid == false, "flight sprite was left behind")
		assert(biter.health < biter.max_health, "biter took no impact damage")
		assert(context.chest.health < context.chest.max_health, "chest next to the landing took no damage")
		assert(context.bystander.valid == false or context.bystander.health < context.bystander.max_health, "biter next to the landing took no damage")
	end
}

cases.biter_spins_mid_air = {
	nest,
	OnFirstFlight(function(player, context, flight)
		context.orientation = flight.sprite.orientation
		return 1
	end),
	function(player, context)
		local turned = math.abs(context.flight.sprite.orientation - context.orientation)
		turned = math.min(turned, 1 - turned)
		assert(math.abs(turned - math.abs(context.flight.spin)) < 0.001, "sprite turned "..turned.." in one tick, spin is "..context.flight.spin)
	end
}

local function LandsInLakeOf(tile)
	return {
		nest,
		OnFirstFlight(function(player, context, flight)
			local target = flight.path[flight.AirTime]
			local tiles = {}
			for x = -8, 8 do
				for y = -8, 8 do
					table.insert(tiles, {name = tile, position = {target.x + x, target.y + y}})
				end
			end
			player.surface.set_tiles(tiles)
		end),
		function(player, context)
			AssertFlightOver(player, context)
			assert(#LandedBiters(player, context) == 0, "biter survived landing in a lake of "..tile)
		end
	}
end

cases.biter_lands_in_water = LandsInLakeOf("water")
cases.space_age_biter_lands_in_lava = LandsInLakeOf("lava")

cases.biter_lands_in_ungenerated_chunk = {
	nest,
	OnFirstFlight(function(player, context, flight)
		for _, point in pairs(flight.path) do
			point.x = point.x + 5000
		end
		context.target = flight.path[flight.AirTime]
		assert(player.surface.is_chunk_generated({math.floor(flight.path[0].x/32), 0}) == false, "chunk is generated")
	end),
	function(player, context)
		AssertFlightOver(player, context)
		assert(#LandedBiters(player, context) == 1, "biter did not land in the ungenerated chunk")
	end
}

cases.surface_deleted_mid_air = {
	function(player, context)
		local surface = game.create_surface("doomed")
		surface.request_to_generate_chunks({0, 0}, 1)
		surface.force_generate_chunk_requests()
		context.spawner = surface.create_entity({name = "biter-spawner", position = {0.5, 0.5}, force = "enemy"})
	end,
	OnFirstFlight(function()
		game.delete_surface("doomed")
		return 5
	end),
	AssertFlightOver
}

cases.dead_nest_forgets_its_launchers = {
	nest,
	function(player, context)
		if (storage.launchers[context.spawner.unit_number] == nil) then
			return "retry"
		end
		context.id = context.spawner.unit_number
		context.spawner.destroy()
		return 2
	end,
	function(player, context)
		assert(storage.launchers[context.id] == nil, "launchers of a dead nest were kept")
	end
}

return cases
