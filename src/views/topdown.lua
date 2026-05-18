local TiledLoader = require("lib.tiled")
local Batchm8 = require("lib.batchm8")
local Camera = require("lib.cam")
local phisics = require("utils.phisics")

local scene = {}

-- ─────────────────────────────────────────────────────────────
--  Load
-- ─────────────────────────────────────────────────────────────

function scene:load()
	love.graphics.setDefaultFilter("nearest", "nearest")

	love.physics.setMeter(64)
	self.world = love.physics.newWorld(0, 0, true) -- no gravity for top-down

	-- ── Map ──────────────────────────────────────────────────────
	self.map = TiledLoader.load("levels.top_down_example", 5, self.world)
	local map_pw, map_ph = self.map:getDimensions()

	-- ── Player sprite sheet ──────────────────────────────────────
	Batchm8.loadImage("assets/sprites/atlas.png", "atlas")

	self.playerSheet = Batchm8.newSheet("atlas", {
		frameWidth = 16,
		frameHeight = 16,
		offsetX = 0,
		offsetY = 0,
		frameCount = 8,
		batchSize = 64,
	})
	self.playerSheet:define("idle", { frames = { 1, 2, 3, 4 }, frameRate = 8 })
	self.playerSheet:define("walk", { frames = { 5, 6, 7, 8 }, frameRate = 10 })

	-- ── Spawn position ───────────────────────────────────────────
	local spawn = self.map:getObject("Player")
	local map_pw, map_ph = self.map:getDimensions()
	local sx = spawn and spawn.scaledX or (map_pw / 2)
	local sy = spawn and spawn.scaledY or (map_ph / 2)

	-- ── Player physics body (circle fits tile movement nicely) ───
	local playerSize = 20
	local body = phisics.circle(self.world, sx, sy, playerSize, "dynamic")
	body.fixture:setRestitution(0)
	body.fixture:setFriction(0)
	body.body:setFixedRotation(true)

	self.player = {
		size = playerSize,
		phys = body, -- holds .body, .shape, .fixture
		speed = 220,
		hFlip = false,
		inst = self.playerSheet:newInstance("idle"),
	}

	-- ── Camera ───────────────────────────────────────────────────
	-- Camera:attachTarget expects a table with .x / .y, so we give it a
	-- small proxy that reads from the live physics position each frame.
	self.camTarget = setmetatable({}, {
		__index = function(_, k)
			if k == "x" then
				return self.player.phys.body:getX()
			end
			if k == "y" then
				return self.player.phys.body:getY()
			end
		end,
	})

	self.cam = Camera:new({ mode = DampingMode.LERP, damping = 7 })
	self.cam:attachTarget(self.camTarget)
	self.cam:fade(0.4, { 0, 0, 0, 0 })
end

-- ─────────────────────────────────────────────────────────────
--  Update
-- ─────────────────────────────────────────────────────────────

function scene:update(dt)
	local p = self.player
	local vx, vy = 0, 0

	if love.keyboard.isDown("left", "a") then
		vx = vx - p.speed
		p.hFlip = true
	end
	if love.keyboard.isDown("right", "d") then
		vx = vx + p.speed
		p.hFlip = false
	end
	if love.keyboard.isDown("up", "w") then
		vy = vy - p.speed
	end
	if love.keyboard.isDown("down", "s") then
		vy = vy + p.speed
	end

	-- Normalise diagonal so speed stays consistent
	if vx ~= 0 and vy ~= 0 then
		local len = math.sqrt(vx * vx + vy * vy)
		vx = vx / len * p.speed
		vy = vy / len * p.speed
	end

	p.phys.body:setLinearVelocity(vx, vy)

	local moving = vx ~= 0 or vy ~= 0
	p.inst:setAnim(moving and "walk" or "idle", false)
	p.inst:update(dt)

	self.world:update(dt)
	self.cam:update(dt)
end

-- ─────────────────────────────────────────────────────────────
--  Draw
-- ─────────────────────────────────────────────────────────────

function scene:draw()
	local p = self.player
	local px = math.floor(p.phys.body:getX())
	local py = math.floor(p.phys.body:getY())

	self.cam:attach()
	self.map:draw()
	Batchm8.flush("atlas")
	p.inst:draw(px, py, p.hFlip, false, 0, 5, 5, (p.size * 2) * -1, (p.size * 2) * -1)
	Batchm8.present("atlas")
	phisics.drawWorld(self.world)
	self.cam:detach()

	self.cam:drawOverlays(Debug_draw)

	love.graphics.setColor(1, 1, 1)
end

-- ─────────────────────────────────────────────────────────────
--  Input
-- ─────────────────────────────────────────────────────────────

function scene:keypressed(key)
	if key == "escape" then
		self.cam:fade(0.3, { 0, 0, 0, 1 }, function()
			self.setScene("menu")
		end)
	end
end

return scene
