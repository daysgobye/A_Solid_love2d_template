local buttons = require("utils.buttons")
local game = {}

function game:load()
	love.graphics.setDefaultFilter("nearest", "nearest")
	local font = love.graphics.newFont("assets/dungeon-mode.ttf", 16)
	love.graphics.setFont(font)
	game.click_sfx = love.audio.newSource("assets/click.wav", "static")
end

function game:draw()
	love.graphics.print("push j or k to start game", 10, 10, nil, 2)
	buttons.draw_butns()
end

function game:mousepressed(x, y)
	if buttons.touch_j(x, y) then
		self.setScene("game")
		game.click_sfx:play()
	end
	if buttons.touch_k(x, y) then
		self.setScene("game")
		game.click_sfx:play()
	end
end
function game:update(dt) end
function game:keypressed(key, _, isrepeat)
	if key == "escape" then
		love.event.quit()
	end
	if isrepeat == false then
		if key == "j" then
			self.setScene("game")
			game.click_sfx:play()
		end
		if key == "k" then
			self.setScene("game")
			game.click_sfx:play()
		end
	end
end

return game
