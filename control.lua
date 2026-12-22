local plan = require("flight")

local LAUNCHERS_PER_NEST = 3
local MIN_RANGE = 15
local MAX_RANGE = 60
-- tiles per tick
local MIN_SPEED = 0.3
local MAX_SPEED = 0.8
local IMPACT_RADIUS = 2.5
local LAUNCHER_SCALE = 2.5
-- full turns per tick, in either direction
local MIN_SPIN = 0.05
local MAX_SPIN = 0.15
-- one mi lasts this many ticks, and the longest clip holds this many of them
local MI_TICKS = 6
local MI_PER_CLIP = 7
-- frame of Renai Transportation's EjectorHatchFrames animation that points east
local EAST_FRAME = 3

script.on_init(function()
	storage.launchers = {}
	storage.flights = {}
end)

local function GetLaunchers(spawner)
	local launchers = storage.launchers[spawner.unit_number]
	if (launchers == nil) then
		launchers = {}
		local radius = (spawner.bounding_box.right_bottom.x - spawner.bounding_box.left_top.x)/2
		for i = 1, LAUNCHERS_PER_NEST do
			local angle = math.random()*2*math.pi
			local offset = {x = math.cos(angle)*radius, y = math.sin(angle)*radius}
			launchers[i] = {angle = angle, offset = offset}
			rendering.draw_animation({
				animation = "EjectorHatchFrames",
				animation_speed = 0,
				animation_offset = EAST_FRAME,
				orientation = angle/(2*math.pi),
				x_scale = LAUNCHER_SCALE,
				y_scale = LAUNCHER_SCALE,
				target = {entity = spawner, offset = offset},
				surface = spawner.surface,
				render_layer = "higher-object-above"
			})
		end
		storage.launchers[spawner.unit_number] = launchers
		-- to forget the launchers once the nest is gone
		script.register_on_object_destroyed(spawner)
	end
	return launchers
end

script.on_event(defines.events.on_object_destroyed, function(event)
	if (event.type == defines.target_type.entity) then
		storage.launchers[event.useful_id] = nil
	end
end)

-- Plays as many mi as fit into the rest of the flight, up to one full clip, so the sound stops at the landing.
local function mimimi(surface, position, TicksLeft)
	local count = math.min(MI_PER_CLIP, math.floor(TicksLeft/MI_TICKS))
	if (count >= 1) then
		surface.play_sound({path = "biter-yeet-mimimi-"..count, position = position})
	end
end

-- units with an unusual run animation have no sprite of their own and fly as their icon
local function SpriteOf(name)
	local path = "biter-yeet-"..name
	return helpers.is_valid_sprite_path(path) and path or "entity/"..name
end

script.on_event(defines.events.on_entity_spawned, function(event)
	local spawner = event.spawner
	local biter = event.entity
	if (spawner.type ~= "unit-spawner" or biter.type ~= "unit") then
		return
	end
	local launchers = GetLaunchers(spawner)
	local launcher = launchers[math.random(#launchers)]

	local surface = spawner.surface
	local start = {x = spawner.position.x + launcher.offset.x, y = spawner.position.y + launcher.offset.y}
	local distance = math.random(MIN_RANGE, MAX_RANGE)
	local speed = MIN_SPEED + math.random()*(MAX_SPEED - MIN_SPEED)
	local path, AirTime = plan(start, launcher.angle, distance, speed)

	-- The biter leaves the world for the flight and a new one lands. A real unit cannot be
	-- spun: the game keeps turning it back, and its sprite freezes when it is disabled.
	table.insert(storage.flights, {
		surface = surface,
		name = biter.name,
		force = biter.force,
		quality = biter.quality.name,
		path = path,
		StartTick = event.tick,
		AirTime = AirTime,
		speed = speed,
		spin = (MIN_SPIN + math.random()*(MAX_SPIN - MIN_SPIN))*(math.random(2) == 1 and 1 or -1),
		sprite = rendering.draw_sprite({
			sprite = SpriteOf(biter.name),
			orientation = math.random(),
			target = start,
			surface = surface,
			render_layer = "air-object"
		}),
		shadow = rendering.draw_circle({
			color = {0, 0, 0, 0.5},
			radius = 0.4,
			filled = true,
			target = start,
			surface = surface
		})
	})
	biter.destroy()
	surface.play_sound({path = "RTThrow", position = start})
	mimimi(surface, start, AirTime)
end)

-- heavier and faster biters hit harder; the biter itself takes half
local function impact(biter, speed)
	local damage = biter.max_health*speed
	local surface = biter.surface
	local victims = surface.find_entities_filtered({position = biter.position, radius = IMPACT_RADIUS})
	for _, victim in pairs(victims) do
		if (victim.valid and victim ~= biter and victim.is_entity_with_health and victim.destructible) then
			victim.damage(damage, "neutral", "impact")
		end
	end
	surface.play_sound({path = "biter-yeet-thud", position = biter.position})
	biter.damage(damage/2, "neutral", "impact")
end

local function land(flight)
	local surface = flight.surface
	local target = flight.path[flight.AirTime]
	-- unexplored land has no tiles yet and must not count as water
	if (surface.is_chunk_generated({math.floor(target.x/32), math.floor(target.y/32)}) and surface.get_tile(target.x, target.y).collides_with("player")) then
		-- water, lava, or anything else a biter cannot stand on
		surface.create_entity({name = "water-splash", position = target})
		return
	end
	local biter = surface.create_entity({
		name = flight.name,
		position = surface.find_non_colliding_position(flight.name, target, 5, 0.5) or target,
		force = flight.force,
		quality = flight.quality
	})
	impact(biter, flight.speed)
end

script.on_event(defines.events.on_tick, function(event)
	for i = #storage.flights, 1, -1 do
		local flight = storage.flights[i]
		local duration = event.tick - flight.StartTick
		if (flight.surface.valid == false) then
			table.remove(storage.flights, i)
		elseif (duration >= flight.AirTime) then
			flight.sprite.destroy()
			flight.shadow.destroy()
			table.remove(storage.flights, i)
			land(flight)
		else
			local point = flight.path[duration]
			local position = {point.x, point.y - point.height} -- negative because in factorio +y is south
			flight.sprite.target = position
			flight.sprite.orientation = (flight.sprite.orientation + flight.spin) % 1
			flight.shadow.target = {point.x + point.height, point.y}
			if (duration % (MI_TICKS*MI_PER_CLIP) == 0) then
				mimimi(flight.surface, position, flight.AirTime - duration)
			end
		end
	end
end)
