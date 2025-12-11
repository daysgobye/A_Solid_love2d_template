local bf = require("lib.breezefield")
local game = {}

local function beginContact(a, b, _)
	if a:getUserData() == "finish_trigger" and b:getUserData() == "player" then
		game.over = true
	end
	if a:getUserData() == "reset_trigger" and b:getUserData() == "player" then
		game.reset = true
	end
end

function game:load()
	game.over = false
	game.reset = false
	love.graphics.setDefaultFilter("nearest", "nearest")
	local font = love.graphics.newFont("assets/dungeon-mode.ttf", 16)
	love.graphics.setFont(font)
	World = bf.newWorld(0, 0, true)

	World:setCallbacks(beginContact)
	game.start_time = love.timer.getTime()
	game.length = 0
	game.over_timer = 0
end

function game:draw()
	love.graphics.print("Time:" .. string.sub(tostring(game.length), 1, 4), 4, 0, nil, 2)
	love.graphics.print("lv" .. tostring(Level), Screen_width - 84, 0, nil, 2)
	if Debug_draw then
		World:draw()
	end
end

function game:update(dt)
	if game.over == true then
		if game.over_timer > 0.5 then
			self.setScene("game_over", { level = Level, time = game.length })
		end
		game.over_timer = game.over_timer + dt
	end
	if game.reset == true then
		game.reset = false
	end
	if game.over == false then
		game.length = (love.timer.getTime() - game.start_time)
		World:update(dt)
	end
end
function game:keypressed(key, _, isrepeat)
	if key == "escape" then
		self.setScene("game_over", { level = Level, time = game.length })
	end
	if isrepeat == false then
		if key == "j" then
			print("j down")
		end
		if key == "k" then
			print("k down")
		end
	end
end
return game
