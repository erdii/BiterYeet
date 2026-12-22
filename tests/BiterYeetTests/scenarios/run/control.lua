local TIMEOUT = 3000

script.on_event(defines.events.on_tick, function(event)
	local result = remote.call("BiterYeetTests", "tick", script.test_arg)
	if (result == nil and event.tick > TIMEOUT) then
		result = "timed out"
	end
	if (result ~= nil) then
		if (result ~= true) then
			log("BiterYeetTests FAIL "..script.test_arg..": "..result)
		end
		script.finish_test(result == true)
	end
end)
