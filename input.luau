-- Simulated mouse and keyboard. Events are queued and applied when the AI
-- steps input, so runs are deterministic and replayable.
local Input = {}
Input.__index = Input

function Input.new()
	local self = setmetatable({}, Input)
	self.queue = {}
	self.mouse = { x = 0, y = 0, buttons = {} }
	self.keys = {}
	return self
end

function Input:moveMouse(x: number, y: number)
	table.insert(self.queue, { kind = "mouse_move", x = x, y = y })
end

function Input:click(x: number, y: number, button: string?)
	table.insert(self.queue, { kind = "mouse_click", x = x, y = y, button = button or "left" })
end

function Input:key(keyName: string, action: string?)
	table.insert(self.queue, { kind = "key", key = keyName, action = action or "tap" })
end

function Input:flush()
	local handled = self.queue
	for _, ev in handled do
		if ev.kind == "mouse_move" or ev.kind == "mouse_click" then
			self.mouse.x, self.mouse.y = ev.x, ev.y
		elseif ev.kind == "key" then
			self.keys[ev.key] = ev.action ~= "release"
		end
	end
	self.queue = {}
	return handled
end

return Input
