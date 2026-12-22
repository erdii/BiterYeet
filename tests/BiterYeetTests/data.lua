-- A nest for the demo map only: like the biter spawner, but it spawns far faster and never runs out.
local spawner = table.deepcopy(data.raw["unit-spawner"]["biter-spawner"])
spawner.name = "biter-yeet-demo-spawner"
spawner.localised_name = {"entity-name.biter-spawner"}
spawner.spawning_cooldown = {12, 6}
spawner.max_count_of_owned_units = 10000
spawner.max_friends_around_to_spawn = 10000
data:extend({spawner})
