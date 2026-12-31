task.spawn(function()
	if not game:IsLoaded() then game.Loaded:Wait() end

	local Players = game:GetService("Players")
	local HttpService = game:GetService("HttpService")
	local lp = Players.LocalPlayer

	local wsLib = WebSocket or websocket or Websocket or (syn and syn.websocket)
	if not (wsLib and wsLib.connect) then
		return lp:Kick("Executor is too shitty.")
	end

	-- 127.0.0.1, not localhost: localhost can resolve to IPv6 ::1
	-- while your server is only listening on IPv4 127.0.0.1
	local URL = "ws://127.0.0.1:9000/"

	while true do
		local ok, ws = pcall(wsLib.connect, URL)

		if not ok or not ws then
			warn("websocket fail:", ws) -- ws is the error here
			task.wait(1)
			continue
		end

		print("websocket connected")

		-- handlers BEFORE Send, or a fast server reply races past you
		ws.OnMessage:Connect(function(raw)
			local okDecode, parsed = pcall(function()
				return HttpService:JSONDecode(raw)
			end)
			if not okDecode or type(parsed) ~= "table" then
				return warn("bad message:", raw)
			end

			if parsed.Method == "Execute" then
				local fn, err = loadstring(parsed.Data)
				if not fn then
					return ws:Send(HttpService:JSONEncode({
						Method = "Error",
						Message = tostring(err),
					}))
				end
				task.spawn(fn)
			end
		end)

		ws:Send(HttpService:JSONEncode({
			Method = "Authorization",
			Name = lp.Name,
		}))

		ws.OnClose:Wait()
		warn("websocket closed, retrying")
		task.wait(1)
	end
end)
