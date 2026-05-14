local game = {}

function game:load(args)
	game.time = args.time
	game.level = args.level
	love.graphics.setDefaultFilter("nearest", "nearest")
	local font = love.graphics.newFont("assets/dungeon-mode.ttf", 16)
	love.graphics.setFont(font)
end
function game:draw()
	love.graphics.print(string.sub(tostring(game.time), 1, 4), 10, 10, nil, 2)
	love.graphics.print("game over", 10, 30, nil, 2)
end

function game:update(dt) end

return game
