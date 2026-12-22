-- Showcase map: tests/run.sh demo (or factorio --load-scenario BiterYeetTests/nest-demo)
-- Five fast-spawning nests in the middle. Around them, by compass direction:
-- the southern half is a dense factory, the north-west quarter forest,
-- north to north-east water, north-east to east lava (water without Space Age, SPACE_AGE=1).
-- Nothing happens until the player presses the button, which rebuilds everything.
local NEST_COUNT = 5
local NEST_RING = 7
local INNER = 14
local OUTER = 66
local FACTORY = {"assembling-machine-1", "assembling-machine-2", "solar-panel", "storage-tank", "accumulator", "stone-furnace", "steel-chest", "stone-wall"}
local TREES = {"tree-01", "tree-02", "tree-03", "tree-04", "tree-05"}

local function sector(x, y)
	if (y >= 0) then
		return "factory"
	elseif (x < 0) then
		return "forest"
	elseif (x < -y) then
		return "water"
	else
		return "lava"
	end
end

local function build(player)
	local surface = player.surface
	local edge = OUTER + 6
	for _, entity in pairs(surface.find_entities({{-edge, -edge}, {edge, edge}})) do
		if (entity ~= player.character) then
			entity.destroy()
		end
	end

	local lava = prototypes.tile["lava"] and "lava" or "water"
	local tiles = {}
	for x = -edge, edge - 1 do
		for y = -edge, edge - 1 do
			local distance = math.sqrt(x*x + y*y)
			local name = "grass-1"
			if (distance >= INNER and distance <= OUTER) then
				local here = sector(x, y)
				if (here == "water") then
					name = "water"
				elseif (here == "lava") then
					name = lava
				end
			end
			table.insert(tiles, {name = name, position = {x, y}})
		end
	end
	surface.set_tiles(tiles)

	for x = -OUTER, OUTER, 3 do
		for y = 0, OUTER, 3 do
			local distance = math.sqrt(x*x + y*y)
			if (distance >= INNER and distance <= OUTER - 3) then
				surface.create_entity({name = FACTORY[math.random(#FACTORY)], position = {x + 1.5, y + 1.5}, force = player.force})
			end
		end
	end
	for x = -OUTER, -2, 2 do
		for y = -OUTER, -2, 2 do
			local distance = math.sqrt(x*x + y*y)
			if (distance >= INNER and distance <= OUTER) then
				surface.create_entity({name = TREES[math.random(#TREES)], position = {x + math.random(), y + math.random()}})
			end
		end
	end

	for i = 1, NEST_COUNT do
		local angle = i/NEST_COUNT*2*math.pi
		surface.create_entity({
			name = "biter-yeet-demo-spawner",
			position = {math.cos(angle)*NEST_RING, math.sin(angle)*NEST_RING},
			force = "enemy"
		})
	end
end

script.on_event(defines.events.on_player_created, function(event)
	local player = game.get_player(event.player_index)
	local surface = player.surface
	surface.request_to_generate_chunks({0, 0}, 4)
	surface.force_generate_chunk_requests()
	surface.always_day = true
	-- the demo runs with the player's own profile and must not overwrite their autosave slots
	game.autosave_enabled = false
	game.forces.enemy.set_cease_fire(player.force, true)
	game.forces.enemy.set_evolution_factor(0.6, surface)
	player.teleport({0, 0})
	-- landings next to the player would otherwise kill them
	player.character.destructible = false
	player.zoom = 0.3
	local frame = player.gui.top.add({type = "frame", caption = "Biter Yeet demo", direction = "vertical"})
	frame.add({type = "label", caption = "Five fast-spawning nests fling every biter they spawn.\nSouth: dense factory. North-west: forest. North: water. North-east: lava (water without Space Age).\nBiters ignore you and you cannot be hurt."})
	frame.add({type = "button", name = "nest-demo-start", caption = "Build map and spawn nests (press again to reset)"})
end)

script.on_event(defines.events.on_gui_click, function(event)
	if (event.element.name == "nest-demo-start") then
		build(game.get_player(event.player_index))
	end
end)
