local TiledLoader = require("lib.tiled")
local Batchm8 = require("lib.batchm8")
local Camera = require("lib.cam")
local phisics = require("utils.phisics")

local scene = {}

local GRAVITY = 9.81 * 64
local JUMP_IMPULSE = -520 -- negative = upward
local MAX_FALL = 600 -- terminal velocity cap

-- ─────────────────────────────────────────────────────────────
--  Load
-- ─────────────────────────────────────────────────────────────

function scene:load()
	love.graphics.setDefaultFilter("nearest", "nearest")

	love.physics.setMeter(64)
	self.world = love.physics.newWorld(0, GRAVITY, true)

	-- ── Map ──────────────────────────────────────────────────────
	self.map = TiledLoader.load("levels.platformer_example", 5, self.world)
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

	-- ── Spawn ─────────────────────────────────────────────────────
	local spawn = self.map:getObject("Player")
	local sx = spawn and spawn.scaledX or (map_pw / 2)
	local sy = spawn and spawn.scaledY or 64

	-- ── Player physics body ───────────────────────────────────────
	-- Rect body: won't roll on slopes, gives a flat bottom for ground checks
	local pw, ph = 20, 20 -- hitbox size (pixels) — tweak to taste
	local body = phisics.rect(self.world, sx, sy, pw, ph, "dynamic")
	body.fixture:setRestitution(0)
	body.fixture:setFriction(0.5)
	body.body:setFixedRotation(true)

	-- A thin "foot sensor" just below the player for reliable ground detection.
	-- It's a sensor so it doesn't affect collision response itself.
	local footShape = love.physics.newRectangleShape(pw - 4, ph + 5)
	local footFixture = love.physics.newFixture(body.body, footShape)
	footFixture:setSensor(true)
	footFixture:setUserData("foot")

	self.groundCount = 0 -- incremented/decremented by begin/end contact

	self.world:setCallbacks(function(a, b) -- beginContact
		if a:getUserData() == "foot" or b:getUserData() == "foot" then
			print("start")
			self.groundCount = self.groundCount + 1
		end
	end, function(a, b) -- endContact
		if a:getUserData() == "foot" or b:getUserData() == "foot" then
			print("end")
			self.groundCount = math.max(0, self.groundCount - 1)
		end
	end)

	self.player = {
		pw = pw,
		ph = ph,
		phys = body,
		speed = 180,
		hFlip = false,
		inst = self.playerSheet:newInstance("idle"),
	}

	-- ── Camera proxy ─────────────────────────────────────────────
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

	self.cam = Camera:new({ mode = DampingMode.LERP, damping = 6 })
	self.cam:attachTarget(self.camTarget)
	self.cam:fade(0.4, { 0, 0, 0, 0 })
end

-- ─────────────────────────────────────────────────────────────
--  Update
-- ─────────────────────────────────────────────────────────────

function scene:update(dt)
	local p = self.player
	local vx, vy = p.phys.body:getLinearVelocity()
	local onGround = self.groundCount > 0

	-- ── Horizontal ───────────────────────────────────────────────
	vx = 0
	if love.keyboard.isDown("left", "a") then
		vx = -p.speed
		p.hFlip = true
	end
	if love.keyboard.isDown("right", "d") then
		vx = p.speed
		p.hFlip = false
	end

	-- ── Vertical (preserve Box2D gravity, just cap fall speed) ───
	vy = math.min(vy, MAX_FALL)

	p.phys.body:setLinearVelocity(vx, vy)

	-- ── Animation ────────────────────────────────────────────────
	local moving = vx ~= 0
	p.inst:setAnim(moving and "walk" or "idle", false)
	p.inst:update(dt)

	self.world:update(dt)
	self.cam:update(dt)
end

-- ─────────────────────────────────────────────────────────────
--  Input  (keypressed for jump — avoids held-key bunny-hopping)
-- ─────────────────────────────────────────────────────────────

function scene:keypressed(key)
	if key == "space" or key == "w" or key == "up" then
		if self.groundCount > 0 then
			local vx, _ = self.player.phys.body:getLinearVelocity()
			self.player.phys.body:setLinearVelocity(vx, JUMP_IMPULSE)
		end
	end

	if key == "escape" then
		self.cam:fade(0.3, { 0, 0, 0, 1 }, function()
			self.setScene("menu")
		end)
	end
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
	p.inst:draw(px, py, p.hFlip, false, 0, 5, 5, (p.pw * 2) * -1, (p.ph * 2) * -1)
	Batchm8.present("atlas")
	phisics.drawWorld(self.world)
	self.cam:detach()

	self.cam:drawOverlays(Debug_draw)

	love.graphics.setColor(1, 1, 1)
end

return scene
