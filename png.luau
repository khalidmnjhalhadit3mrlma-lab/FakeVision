-- Minimal PNG encoder in pure Luau. Uncompressed (stored) deflate blocks, so no
-- zlib dependency. Output is a real PNG that vision models can read.
local PNG = {}

local CRC_TABLE = {}
for n = 0, 255 do
	local c = n
	for _ = 1, 8 do
		if bit32.band(c, 1) == 1 then
			c = bit32.bxor(0xEDB88320, bit32.rshift(c, 1))
		else
			c = bit32.rshift(c, 1)
		end
	end
	CRC_TABLE[n] = c
end

local function crc32(s: string): number
	local c = 0xFFFFFFFF
	for i = 1, #s do
		local b = string.byte(s, i)
		c = bit32.bxor(CRC_TABLE[bit32.band(bit32.bxor(c, b), 0xFF)], bit32.rshift(c, 8))
	end
	return bit32.bxor(c, 0xFFFFFFFF)
end

local function adler32(s: string): number
	local a, b = 1, 0
	for i = 1, #s do
		a = (a + string.byte(s, i)) % 65521
		b = (b + a) % 65521
	end
	return b * 65536 + a
end

local function be32(n: number): string
	return string.char(
		bit32.band(bit32.rshift(n, 24), 0xFF),
		bit32.band(bit32.rshift(n, 16), 0xFF),
		bit32.band(bit32.rshift(n, 8), 0xFF),
		bit32.band(n, 0xFF)
	)
end

local function chunk(kind: string, data: string): string
	return be32(#data) .. kind .. data .. be32(crc32(kind .. data))
end

-- zlib stream using stored (uncompressed) deflate blocks.
local function zlibStored(raw: string): string
	local parts = { "\x78\x01" }
	local pos = 1
	local total = #raw
	repeat
		local len = math.min(65535, total - pos + 1)
		local final = (pos + len - 1 >= total) and 1 or 0
		local nlen = bit32.band(bit32.bnot(len), 0xFFFF)
		table.insert(parts, string.char(final))
		table.insert(parts, string.char(bit32.band(len, 0xFF), bit32.rshift(len, 8)))
		table.insert(parts, string.char(bit32.band(nlen, 0xFF), bit32.rshift(nlen, 8)))
		table.insert(parts, string.sub(raw, pos, pos + len - 1))
		pos += len
	until pos > total
	table.insert(parts, be32(adler32(raw)))
	return table.concat(parts)
end

-- pixels: flat array indexed (y-1)*w + x, each { r, g, b }.
function PNG.encode(w: number, h: number, pixels): string
	local rows = {}
	for y = 1, h do
		local row = { "\0" } -- filter type 0 (none)
		for x = 1, w do
			local c = pixels[(y - 1) * w + x]
			table.insert(row, string.char(c[1], c[2], c[3]))
		end
		table.insert(rows, table.concat(row))
	end
	local raw = table.concat(rows)
	local ihdr = be32(w) .. be32(h) .. string.char(8, 2, 0, 0, 0) -- 8-bit RGB
	return "\137PNG\r\n\26\n"
		.. chunk("IHDR", ihdr)
		.. chunk("IDAT", zlibStored(raw))
		.. chunk("IEND", "")
end

return PNG
