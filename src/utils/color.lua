local cache = {}
local M = {}
function M.color_from_hex(hexColor)
	local cached = cache[hexColor]
	if cached then
		return cached
	end
	local values = { 0, 0, 0 }
	hexColor = hexColor:gsub("#", "")

	local r = tonumber(hexColor:sub(1, 2), 16)
	local g = tonumber(hexColor:sub(3, 4), 16)
	local b = tonumber(hexColor:sub(5, 6), 16)

	r = r / 255
	g = g / 255
	b = b / 255
	values[1] = r
	values[2] = g
	values[3] = b
	cache[hexColor] = values
	return values
end
M.game_colors = {
	--https://lospec.com/palette-list/funkyfuture-8
	bg = M.color_from_hex("#2b0f54"),
	red = M.color_from_hex("#ff4f69"),
	blue = M.color_from_hex("#3368dc"),
	white = M.color_from_hex("#fff7f8"),
	green = M.color_from_hex("#49e7ec"),
	orange = M.color_from_hex("#ff8142"),
}

return M
