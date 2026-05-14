local map_utils = require("utils.map")
local color = require("utils.color")
local function is_in_box(tx, ty, x, y, w, h)
	local x_max = x + w
	local y_max = y + h
	return tx >= x and tx <= x_max and ty >= y and tx <= y_max
end
local M = {}
M.small_blank_btn = {
	{ "┌", "─", "┐" },
	{ "│", ".", "│" },
	{ "└", "─", "┘" },
}
M.j_btn = {
	{ "┌", "─", "┐" },
	{ "│", "J", "│" },
	{ "└", "─", "┘" },
}
M.k_btn = {
	{ "┌", "─", "┐" },
	{ "│", "K", "│" },
	{ "└", "─", "┘" },
}
M.blank_btn = {
	{ "┌", "─", "─", "─", "┐" },
	{ "│", ".", ".", ".", "│" },
	{ "│", ".", ".", ".", "│" },
	{ "│", ".", ".", ".", "│" },
	{ "└", "─", "─", "─", "┘" },
}
function M.touch_j(x, y)
	local is_in_j = is_in_box(x, y, 0, 100, 3 * Cel_size, 3 * Cel_size)
	return is_in_j
end
function M.touch_k(x, y)
	local is_in_k = is_in_box(x, y, 270, 100, 3 * Cel_size, 3 * Cel_size)
	return is_in_k
end
function M.draw_butns()
	love.graphics.setColor(color.game_colors.red)
	map_utils.draw_map(M.j_btn, 0, 100)
	love.graphics.setColor(color.game_colors.blue)
	map_utils.draw_map(M.k_btn, 270, 100)
	love.graphics.setColor(color.game_colors.white)
end
return M
