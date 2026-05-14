local color = require("utils.color")
local M = {}

local function starts_with(str, start)
	return str:sub(1, #start) == start
end

local function ends_with(str, ending)
	return ending == "" or str:sub(-#ending) == ending
end

M.key = {}
M.key["$"] = " "
M.key["."] = " "
M.key["*h"] = "*"
M.key["*v"] = "*"
function M.get_diaplay_value(value)
	if M.key[value] ~= nil then
		return M.key[value]
	end
	return value
end
function M.screen_pos_for_map_pos(row, col)
	local y = (row * Cel_size) - Cel_size - 2
	local x = (col * Cel_size) - Cel_size - 2
	return x + X_offset, y + Y_offset
end

function M.map_pos_for_screen_pos(x, y)
	local row = (y * Cel_size)
	local col = (x * Cel_size)
	return col, row
end

function M.build_map(map)
	local objs = {}
	local charge_objs = {}
	for i = 1, #map do
		local row = map[i]
		for ii = 1, #row do
			if M.is_wall(row[ii]) then
				local obj = {}
				local x, y = M.screen_pos_for_map_pos(i, ii)
				local col = World:newCollider(
					"Rectangle",
					{ (x + Cel_size / 2) - 1, (y + Cel_size / 2) - 1, Cel_size - 2, Cel_size - 2 }
				)
				obj.h_pat = ends_with(row[ii], "h")
				obj.v_pat = ends_with(row[ii], "v")
				col:setType("static")
				obj.x = x
				obj.y = y
				obj.col = col
				obj.char = M.get_diaplay_value(row[ii])
				obj.charge = 0
				function obj:draw()
					if self.charge > 0 then
						love.graphics.setColor(color.game_colors.red)
					end
					if self.charge < 0 then
						love.graphics.setColor(color.game_colors.blue)
					end
					if self.char == "*" then
						love.graphics.setColor(color.game_colors.orange)
					end
					if self.char == "f" then
						love.graphics.setColor(color.game_colors.green)
					end

					love.graphics.print(self.char, self.x, self.y, nil, 2)
					love.graphics.setColor(color.game_colors.white)
				end
				if obj.char == "f" then
					col.fixture:setSensor(true)

					col.fixture:setUserData("finish_trigger")
					col:setType("kinematic")
				end
				if obj.char == "*" then
					col.fixture:setSensor(true)
					col.fixture:setUserData("reset_trigger")
					col:setType("kinematic")
				end
				if row[ii] == "-" or row[ii] == "+" then
					obj.charge = 10
					if row[ii] == "-" then
						obj.charge = -10
					end
					table.insert(charge_objs, obj)
				end
				table.insert(objs, obj)
			end
		end
	end
	return objs, charge_objs
end

function M.draw_map(map, x, y)
	y = y or 0
	x = x or 0
	for i = 1, #map do
		local row = map[i]
		for ii = 1, #row do
			if M.is_wall(row[ii]) then
			else
				local sx, sy = M.screen_pos_for_map_pos(i, ii)
				sx = sx + x
				sy = sy + y
				love.graphics.print(M.get_diaplay_value(row[ii]), sx, sy, nil, 2.15)
			end
		end
	end
end
function M.is_wall(value)
	return value == "#" or value == "-" or value == "+" or value == "f" or starts_with(value, "*")
end

return M
