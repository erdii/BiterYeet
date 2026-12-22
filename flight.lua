-- Plans a flight: returns the path (a point with x, y and height for every tick from 0) and the air time in ticks.
return function(start, angle, distance, speed)
	local target = {x = start.x + math.cos(angle)*distance, y = start.y + math.sin(angle)*distance}
	local AirTime = math.max(1, math.floor(distance/speed))
	local arc = 0.3236*distance^-0.404 -- same arc as Renai's player launcher
	local path = {}
	for j = 0, AirTime do
		local progress = j/AirTime
		path[j] = {
			x = start.x + progress*(target.x - start.x),
			y = start.y + progress*(target.y - start.y),
			height = progress*(1 - progress)/arc
		}
	end
	return path, AirTime
end
