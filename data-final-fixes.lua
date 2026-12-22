-- One still sprite per unit, taken from the first frame of its run animation,
-- so a flying one can be drawn and rotated freely.
for name, unit in pairs(data.raw.unit) do
	local animation = unit.run_animation
	local layers = {}
	for _, layer in pairs(animation and (animation.layers or {animation}) or {}) do
		local filename = layer.filename or (layer.filenames and layer.filenames[1]) or (layer.stripes and layer.stripes[1].filename)
		-- the flight draws its own shadow on the ground
		if (filename and not layer.draw_as_shadow) then
			table.insert(layers, {
				filename = filename,
				width = layer.width,
				height = layer.height,
				size = layer.size,
				scale = layer.scale,
				shift = layer.shift,
				tint = layer.tint,
				tint_as_overlay = layer.tint_as_overlay,
				flags = layer.flags
			})
		end
	end
	if (#layers > 0) then
		data:extend({{type = "sprite", name = "biter-yeet-"..name, layers = layers}})
	end
end
