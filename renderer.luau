-- Lightweight software renderer. Flat-shaded boxes, z-buffer, PNG output.
-- Camera looks down -Z by default. Y is up. Pure Luau, no native deps.
local fs = require("@lune/fs")

local Renderer = {}

local function vec(a, b, c)
	return { a, b, c }
end

local function boxTriangles(pos, size)
	local hx, hy, hz = size[1] / 2, size[2] / 2, size[3] / 2
	local x, y, z = pos[1], pos[2], pos[3]
	local v = {
		vec(x - hx, y - hy, z - hz), vec(x + hx, y - hy, z - hz),
		vec(x + hx, y + hy, z - hz), vec(x - hx, y + hy, z - hz),
		vec(x - hx, y - hy, z + hz), vec(x + hx, y - hy, z + hz),
		vec(x + hx, y + hy, z + hz), vec(x - hx, y + hy, z + hz),
	}
	local idx = {
		{ 1, 2, 3 }, { 1, 3, 4 },
		{ 5, 7, 6 }, { 5, 8, 7 },
		{ 1, 5, 6 }, { 1, 6, 2 },
		{ 4, 3, 7 }, { 4, 7, 8 },
		{ 1, 4, 8 }, { 1, 8, 5 },
		{ 2, 6, 7 }, { 2, 7, 3 },
	}
	local tris = {}
	for _, t in idx do
		table.insert(tris, { v[t[1]], v[t[2]], v[t[3]] })
	end
	return tris
end

local LIGHT = { 0.4, 0.8, 0.5 }
local function shade(a, b, c, color)
	local ux, uy, uz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
	local vx, vy, vz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
	local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
	local len = math.sqrt(nx * nx + ny * ny + nz * nz)
	if len == 0 then
		return color
	end
	local d = math.abs(nx * LIGHT[1] + ny * LIGHT[2] + nz * LIGHT[3]) / len
	local k = 0.35 + 0.65 * d
	return { math.floor(color[1] * k), math.floor(color[2] * k), math.floor(color[3] * k) }
end

local function project(p, cam, w, h)
	local fx, fy, fz = cam.target[1] - cam.pos[1], cam.target[2] - cam.pos[2], cam.target[3] - cam.pos[3]
	local fl = math.sqrt(fx * fx + fy * fy + fz * fz)
	fx, fy, fz = fx / fl, fy / fl, fz / fl
	-- right = forward x world-up (0,1,0)
	local rx, ry, rz = -fz, 0, fx
	local rl = math.sqrt(rx * rx + ry * ry + rz * rz)
	rx, ry, rz = rx / rl, ry / rl, rz / rl
	-- up = right x forward
	local ux, uy, uz = ry * fz - rz * fy, rz * fx - rx * fz, rx * fy - ry * fx
	local dx, dy, dz = p[1] - cam.pos[1], p[2] - cam.pos[2], p[3] - cam.pos[3]
	local depth = dx * fx + dy * fy + dz * fz
	if depth <= 0.01 then
		return nil
	end
	local xc = dx * rx + dy * ry + dz * rz
	local yc = dx * ux + dy * uy + dz * uz
	local f = (h / 2) / math.tan(math.rad(cam.fov or 60) / 2)
	return (w / 2) + (xc / depth) * f, (h / 2) - (yc / depth) * f, depth
end

local function fillTri(buf, zb, w, h, a, b, c, color)
	local minX = math.max(1, math.floor(math.min(a[1], b[1], c[1])))
	local maxX = math.min(w, math.ceil(math.max(a[1], b[1], c[1])))
	local minY = math.max(1, math.floor(math.min(a[2], b[2], c[2])))
	local maxY = math.min(h, math.ceil(math.max(a[2], b[2], c[2])))
	local den = (b[2] - c[2]) * (a[1] - c[1]) + (c[1] - b[1]) * (a[2] - c[2])
	if math.abs(den) < 1e-9 then
		return
	end
	for py = minY, maxY do
		for px = minX, maxX do
			local w1 = ((b[2] - c[2]) * (px - c[1]) + (c[1] - b[1]) * (py - c[2])) / den
			local w2 = ((c[2] - a[2]) * (px - c[1]) + (a[1] - c[1]) * (py - c[2])) / den
			local w3 = 1 - w1 - w2
			if w1 >= 0 and w2 >= 0 and w3 >= 0 then
				local z = w1 * a[3] + w2 * b[3] + w3 * c[3]
				local i = (py - 1) * w + px
				if zb[i] == nil or z < zb[i] then
					zb[i] = z
					buf[i] = color
				end
			end
		end
	end
end

-- parts: list of { position, size, color }. opts: width, height, camera, background.
function Renderer.render(parts, opts, outPath)
	local w, h = opts.width or 320, opts.height or 240
	local bg = opts.background or { 30, 30, 40 }
	local cam = opts.camera
	local buf, zb = {}, {}
	for i = 1, w * h do
		buf[i] = bg
	end

	for _, part in parts do
		for _, tri in boxTriangles(part.position, part.size) do
			local pts, ok = {}, true
			for i, p in tri do
				local sx, sy, sz = project(p, cam, w, h)
				if not sx then
					ok = false
					break
				end
				pts[i] = { sx, sy, sz }
			end
			if ok then
				fillTri(buf, zb, w, h, pts[1], pts[2], pts[3], shade(tri[1], tri[2], tri[3], part.color))
			end
		end
	end

	local png = require("./png").encode(w, h, buf)
	fs.writeFile(outPath, png)
	return outPath
end

return Renderer
