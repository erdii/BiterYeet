-- Instrument mode loads this into every mod's Lua state; the cases need Biter Yeet's storage.
if (script.mod_name ~= "BiterYeet") then
	return
end

local cases = require("__BiterYeetTests__/cases")
local steps
local context = {}
local NextStep = 1
local WaitUntil = 0

remote.add_interface("BiterYeetTests", {
	-- returns nil while running, true on pass, or a failure message
	tick = function(name)
		local player = game.get_player(1)
		if (player == nil or game.tick < WaitUntil) then
			return nil
		end
		if (steps == nil) then
			if (cases[name] == nil) then
				return "no such case"
			end
			steps = cases[name]
		end
		local ok, wait = xpcall(steps[NextStep], debug.traceback, player, context)
		if (not ok) then
			return wait
		end
		if (wait == "retry") then
			wait = nil
		else
			NextStep = NextStep + 1
		end
		WaitUntil = game.tick + (wait or 1)
		if (steps[NextStep] == nil) then
			return true
		end
		return nil
	end
})
