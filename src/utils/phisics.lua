local M = {}
function M.rect(world, x, y, w, h, type)
	local object = {}
	object.body = love.physics.newBody(world, x, y, type)
	object.shape = love.physics.newRectangleShape(w, h)
	object.fixture = love.physics.newFixture(object.body, object.shape)
	return object
end
function M.circle(world, x, y, r, type)
	local object = {}
	object.body = love.physics.newBody(world, x, y, type)
	object.shape = love.physics.newCircleShape(r)
	object.fixture = love.physics.newFixture(object.body, object.shape, 1)
	return object
end
function M.drawWorld(world)
	-- Get all bodies currently tracked by the physics engine
	local bodies = world:getBodies()

	for _, body in ipairs(bodies) do
		-- A body can have multiple fixtures/shapes attached to it
		local fixtures = body:getFixtures()

		for _, fixture in ipairs(fixtures) do
			local shape = fixture:getShape()
			local shapeType = shape:getType()

			-- Set color based on whether the object is awake/active
			if body:isAwake() then
				love.graphics.setColor(0, 1, 0, 0.5) -- Green for active
			else
				love.graphics.setColor(0.5, 0.5, 0.5, 0.5) -- Gray for sleeping
			end

			-- Render based on geometry type
			if shapeType == "polygon" then
				-- getWorldPoints automatically converts local offsets to screen space
				love.graphics.polygon("line", body:getWorldPoints(shape:getPoints()))
			elseif shapeType == "circle" then
				-- Circles need the body position + any local offset the shape has
				local cx, cy = body:getWorldPoint(shape:getPoint())
				love.graphics.circle("line", cx, cy, shape:getRadius())
			elseif shapeType == "edge" or shapeType == "chain" then
				love.graphics.line(body:getWorldPoints(shape:getPoints()))
			end
		end
	end

	-- Reset color back to white for the rest of your UI/game drawing
	love.graphics.setColor(1, 1, 1, 1)
end
return M
