local SceneryInit = require("lib.scenery.scenery")
local color = require("utils.color")
local debugUtils = require("utils.debug")
local scenery = SceneryInit(
	{ path = "views.menu", key = "menu", default = "true" },
	-- { path = "views.game", key = "game" },
	-- { path = "views.topdown", key = "game" },
	{ path = "views.platformer", key = "game" },
	{ path = "views.game_over", key = "game_over" }
)
Level = 1
Debug_draw = false
Cel_size = 30
X_offset = 0
Y_offset = 40
Screen_width = love.graphics.getWidth()
love.graphics.setBackgroundColor(color.game_colors.bg)

scenery:hook(love)

local debugMode = true
function pprint(t)
	if debugMode then
		debugUtils.pprint(t)
	end
end
