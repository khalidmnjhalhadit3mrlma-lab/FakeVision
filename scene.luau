-- Scene tree: a minimal Instance hierarchy modeled on Roblox's.
local Scene = {}
Scene.__index = Scene

local nextId = 0

local function newId()
	nextId += 1
	return "I" .. nextId
end

function Scene.new(className: string, name: string?)
	local self = setmetatable({}, Scene)
	self.id = newId()
	self.className = className
	self.name = name or className
	self.parent = nil :: any
	self.children = {}
	self.props = {}
	return self
end

function Scene:setParent(parent)
	if self.parent then
		local siblings = self.parent.children
		for i, child in siblings do
			if child == self then
				table.remove(siblings, i)
				break
			end
		end
	end
	self.parent = parent
	if parent then
		table.insert(parent.children, self)
	end
end

function Scene:get(prop: string)
	return self.props[prop]
end

function Scene:set(prop: string, value)
	self.props[prop] = value
end

function Scene:findFirstChild(name: string)
	for _, child in self.children do
		if child.name == name then
			return child
		end
	end
	return nil
end

-- Depth-first walk over this instance and its descendants.
function Scene:walk(fn)
	fn(self)
	for _, child in self.children do
		child:walk(fn)
	end
end

function Scene:toTable()
	local out = {
		id = self.id,
		class = self.className,
		name = self.name,
		props = {},
		children = {},
	}
	for k, v in self.props do
		out.props[k] = v
	end
	for _, child in self.children do
		table.insert(out.children, child:toTable())
	end
	return out
end

function Scene.newPart(name: string?, position: { number }?, size: { number }?, color: { number }?)
	local part = Scene.new("Part", name)
	part:set("Position", position or { 0, 0, 0 })
	part:set("Size", size or { 4, 1, 4 })
	part:set("Color", color or { 180, 180, 180 })
	part:set("Anchored", true)
	return part
end

return Scene
