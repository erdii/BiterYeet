data:extend({
	{
		type = "sound",
		name = "biter-yeet-thud",
		variations = {
			{filename = "__core__/sound/landfill-large-1.ogg", volume = 0.8},
			{filename = "__core__/sound/landfill-large-2.ogg", volume = 0.8}
		},
		aggregation = {max_count = 4, remove = true, count_already_playing = true}
	}
})

-- sounds/mimimi-N.ogg holds the first N mi of the same take, so a flight can end on a whole one
for count = 1, 7 do
	data:extend({
		{
			type = "sound",
			name = "biter-yeet-mimimi-"..count,
			filename = "__BiterYeet__/sounds/mimimi-"..count..".ogg",
			aggregation = {max_count = 6, remove = true, count_already_playing = true}
		}
	})
end
