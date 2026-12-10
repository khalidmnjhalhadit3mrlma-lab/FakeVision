-- The AI-facing API. Everything the AI does goes through these functions.
local Studio = require("../lune/studio")
local Input = require("../input/input")
local process = require("@lune/process")

local API = {}
API.__index = API

function API.new()
	local self = setmetatable({}, API)
	self.studio = Studio.new()
	self.input = Input.new()
	return self
end

function API:queryTree()
	return { ok = true, tree = self.studio.workspace:toTable() }
end

function API:queryInstance(id: string)
	local inst = self.studio:find(id)
	if not inst then
		return { ok = false, error = "no instance " .. id }
	end
	return { ok = true, instance = inst:toTable() }
end

function API:createPart(name, position, size, color, parentId)
	local parent = parentId and self.studio:find(parentId) or nil
	if parentId and not parent then
		return { ok = false, error = "no parent " .. parentId }
	end
	local part = self.studio:addPart(name, position, size, color, parent)
	return { ok = true, id = part.id }
end

function API:setProperty(id: string, prop: string, value)
	local inst = self.studio:find(id)
	if not inst then
		return { ok = false, error = "no instance " .. id }
	end
	inst:set(prop, value)
	return { ok = true }
end

function API:destroy(id: string)
	local inst = self.studio:find(id)
	if not inst then
		return { ok = false, error = "no instance " .. id }
	end
	if inst.parent then
		inst:setParent(nil)
	end
	return { ok = true }
end

function API:setCamera(pos, target, fov)
	self.studio:setCamera(pos, target, fov)
	return { ok = true }
end

function API:screenshot(width: number?, height: number?)
	local path = self.studio:screenshot({ width = width, height = height })
	return { ok = true, image = path }
end

function API:queueInput(event)
	if event.kind == "move" then
		self.input:moveMouse(event.x, event.y)
	elseif event.kind == "click" then
		self.input:click(event.x, event.y, event.button)
	elseif event.kind == "key" then
		self.input:key(event.key, event.action)
	else
		return { ok = false, error = "unknown input kind " .. tostring(event.kind) }
	end
	return { ok = true, queued = #self.input.queue }
end

function API:stepInput()
	local events = self.input:flush()
	return { ok = true, applied = #events, mouse = self.input.mouse }
end

-- Run a Luau script in a separate Lune process. Only scripts/ paths are allowed.
function API:runScript(relPath: string)
	if not string.find(relPath, "^scripts/") or string.find(relPath, "%.%.") then
		return { ok = false, error = "scripts must live under scripts/ with no '..'" }
	end
	local result = process.spawn("lune", { "run", relPath })
	return {
		ok = result.ok,
		stdout = result.stdout,
		stderr = result.stderr,
		code = result.code,
	}
end

return API
