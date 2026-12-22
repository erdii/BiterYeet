data:extend({
	{
		type = "sound",
		name = "biter-yeet-thud",
		variations = {
			{filename = "__core__/sound/landfill-large-1.ogg", volume = 0.8},
			{filename = "__core__/sound/landfill-large-2.ogg", volume = 0.8}
		},
		aggregation = {max_count = 4, remove = true, count_already_playing = true}
	},
	{
		type = "sound",
		name = "biter-yeet-mimimi",
		filename = "__BiterYeet__/sounds/mimimi.ogg",
		aggregation = {max_count = 6, remove = true, count_already_playing = true}
	}
})
