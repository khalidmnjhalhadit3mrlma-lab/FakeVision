-- Fake Studio: owns the place (scene tree), camera, and the render loop.
local Scene = require("./scene")
local Renderer = require("./renderer")
local fs = require("@lune/fs")

local Studio = {}
Studio.__index = Studio

function Studio.new()
	local self = setmetatable({}, Studio)
	self.workspace = Scene.new("Workspace", "Workspace")
	self.camera = { pos = { 0, 6, 14 }, target = { 0, 0, 0 }, fov = 60 }
	self.frame = 0
	self.log = {}
	return self
end

function Studio:addPart(name, position, size, color, parent)
	local part = Scene.newPart(name, position, size, color)
	part:setParent(parent or self.workspace)
	return part
end

function Studio:addModel(name, parent)
	local model = Scene.new("Model", name)
	model:setParent(parent or self.workspace)
	return model
end

function Studio:find(id: string)
	local found = nil
	self.workspace:walk(function(inst)
		if inst.id == id then
			found = inst
		end
	end)
	return found
end

function Studio:collectParts()
	local parts = {}
	self.workspace:walk(function(inst)
		if inst.className == "Part" then
			table.insert(parts, {
				position = inst:get("Position"),
				size = inst:get("Size"),
				color = inst:get("Color"),
			})
		end
	end)
	return parts
end

function Studio:screenshot(opts)
	opts = opts or {}
	self.frame += 1
	fs.writeDir("out")
	local path = string.format("out/frame_%d.png", self.frame)
	Renderer.render(self:collectParts(), {
		width = opts.width or 320,
		height = opts.height or 240,
		camera = self.camera,
	}, path)
	table.insert(self.log, "screenshot " .. path)
	return path
end

function Studio:setCamera(pos, target, fov)
	self.camera.pos = pos or self.camera.pos
	self.camera.target = target or self.camera.target
	self.camera.fov = fov or self.camera.fov
end

return Studio
