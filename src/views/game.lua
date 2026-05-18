local bf = require("lib.breezefield")
local Batchm8 = require("lib.batchm8")
local Camera = require("lib.cam")

local game = {}
local heroSheet
local playerSheet
local sprite
local heroes = {}

local player
local cam

-- ─────────────────────────────────────────────────────────────────────────────
--  Physics callbacks
-- ─────────────────────────────────────────────────────────────────────────────

local function beginContact(a, b, _)
	if a:getUserData() == "finish_trigger" and b:getUserData() == "player" then
		game.over = true
	end
	if a:getUserData() == "reset_trigger" and b:getUserData() == "player" then
		game.reset = true
	end
end

-- ─────────────────────────────────────────────────────────────────────────────
--  Load
-- ─────────────────────────────────────────────────────────────────────────────

function game:load()
	Batchm8.loadImage("assets/sprites/atlas.png", "atlas")
	game.over = false
	game.reset = false
	game.over_timer = 0
	game.length = 0
	game.start_time = love.timer.getTime()

	love.graphics.setDefaultFilter("nearest", "nearest")
	love.graphics.setFont(love.graphics.newFont("assets/dungeon-mode.ttf", 16))

	World = bf.newWorld(0, 0, true)
	World:setCallbacks(beginContact)

	-- ── Player ───────────────────────────────────────────────────
	-- Replace .x/.y reads with body:getPosition() once you wire up physics.
	player = {
		x = love.graphics.getWidth() / 2,
		y = love.graphics.getHeight() / 2,
		speed = 200,
		hFlip = false,
	}

	-- ── Camera ───────────────────────────────────────────────────
	cam = Camera:new({ mode = DampingMode.LERP, damping = 6 })
	cam:attachTarget(player)
	cam:setFollowMode(FollowMode.PLATFORMER)
	-- cam:setBounds(0, 0, WORLD_W, WORLD_H)

	-- Fade in from black on load
	cam:fade(0.4, { 0, 0, 0, 0 })

	-- ── Sprite sheets (share one "atlas" SpriteBatch) ────────────
	heroSheet = Batchm8.newSheet("atlas", {
		frameWidth = 16,
		frameHeight = 16,
		offsetX = 0,
		offsetY = 64,
		gapX = 0,
		frameCount = 8,
		batchSize = 600, -- sized for all sprites on this atlas
	})
	heroSheet:define("idle", { frames = { 1, 2, 3, 4 }, frameRate = 10 })
	heroSheet:define("run", { frames = { 5, 6, 7, 8 }, frameRate = 10 })

	playerSheet = Batchm8.newSheet("atlas", {
		frameWidth = 16,
		frameHeight = 16,
		offsetX = 0,
		offsetY = 0,
		gapX = 0,
		frameCount = 8,
		-- no batchSize — reuses the shared batch created above
	})
	playerSheet:define("idle", { frames = { 1, 2, 3, 4 }, frameRate = 10 })
	playerSheet:define("run", { frames = { 5, 6, 7, 8 }, frameRate = 10 })

	-- ── Spawn instances ───────────────────────────────────────────
	player.inst = playerSheet:newInstance("idle")
	sprite = playerSheet:newSprite(1)
	local W, H = love.graphics.getDimensions()
	for i = 1, 50 do
		local inst = heroSheet:newInstance(i % 3 == 0 and "idle" or "run")
		inst._timer = math.random()
		heroes[i] = {
			inst = inst,
			x = math.random(0, W),
			y = math.random(0, H),
			vx = math.random(-80, 80),
			hFlip = math.random() > 0.5,
		}
	end
end

-- ─────────────────────────────────────────────────────────────────────────────
--  Update
-- ─────────────────────────────────────────────────────────────────────────────

function game:update(dt)
	local W = love.graphics.getWidth()

	-- ── Player movement ───────────────────────────────────────────
	local moving = false
	if love.keyboard.isDown("left", "a") then
		player.x = player.x - player.speed * dt
		player.hFlip = true
		moving = true
	end
	if love.keyboard.isDown("right", "d") then
		player.x = player.x + player.speed * dt
		player.hFlip = false
		moving = true
	end
	if love.keyboard.isDown("up", "w") then
		player.y = player.y - player.speed * dt
		moving = true
	end
	if love.keyboard.isDown("down", "s") then
		player.y = player.y + player.speed * dt
		moving = true
	end
	player.inst:setAnim(moving and "run" or "idle", false)
	player.inst:update(dt)

	-- ── Camera ────────────────────────────────────────────────────
	cam:update(dt)

	-- ── Heroes ────────────────────────────────────────────────────
	for _, h in ipairs(heroes) do
		h.inst:update(dt)
		h.x = h.x + h.vx * dt
		if h.x < 0 then
			h.x = 0
			h.vx = -h.vx
			h.hFlip = false
		end
		if h.x > W then
			h.x = W
			h.vx = -h.vx
			h.hFlip = true
		end
	end

	-- ── Game-over / reset ─────────────────────────────────────────
	if game.over then
		game.over_timer = game.over_timer + dt
		if game.over_timer > 0.5 then
			self.setScene("game_over", { level = Level, time = game.length })
		end
	end

	if game.reset then
		game.reset = false
	end

	if not game.over then
		game.length = love.timer.getTime() - game.start_time
		World:update(dt)
	end
end

-- ─────────────────────────────────────────────────────────────────────────────
--  Draw
-- ─────────────────────────────────────────────────────────────────────────────

function game:draw()
	-- ── World-space ───────────────────────────────────────────────
	cam:attach()

	-- One flush → all sprite draws → one GPU call
	Batchm8.flush("atlas")
	sprite:draw(0, 0, false, false, 0, 10, 10)
	for _, h in ipairs(heroes) do
		h.inst:draw(h.x, h.y, h.hFlip, h.vFlip, 0, 10, 10)
	end
	player.inst:draw(player.x, player.y, player.hFlip, false, 0, 10, 10)
	Batchm8.present("atlas")

	if Debug_draw then
		World:draw()
	end

	cam:detach()

	-- ── Screen-space overlays (flash / fade / deadzone debug) ─────
	cam:drawOverlays(Debug_draw)

	-- ── HUD ───────────────────────────────────────────────────────
	love.graphics.setColor(1, 1, 1)
	love.graphics.print("Time:" .. string.sub(tostring(game.length), 1, 4), 4, 0, nil, 2)
	love.graphics.print("lv" .. tostring(Level), Screen_width - 84, 0, nil, 2)
	love.graphics.print(("FPS: %d   heroes: %d"):format(love.timer.getFPS(), #heroes), 8, 30)
end

-- ─────────────────────────────────────────────────────────────────────────────
--  Input
-- ─────────────────────────────────────────────────────────────────────────────

function game:keypressed(key, _, isrepeat)
	if key == "escape" then
		-- Fade to black then switch scene
		cam:fade(0.3, { 0, 0, 0, 1 }, function()
			self.setScene("game_over", { level = Level, time = game.length })
		end)
	end

	-- Tab: cycle damping modes
	if key == "tab" then
		local cycle = {
			DampingMode.STICKY,
			DampingMode.LERP,
			DampingMode.EXP_DECAY,
			DampingMode.UNDER_DAMPED,
			DampingMode.CRITICAL_DAMPED,
			DampingMode.SMOOTH_DAMP,
		}
		local names = { "STICKY", "LERP", "EXP_DECAY", "UNDER_DAMPED", "CRITICAL_DAMPED", "SMOOTH_DAMP" }
		local next_i = (cam.damping_mode % #cycle) + 1
		cam:setDampingMode(cycle[next_i])
		cam.velocity_x, cam.velocity_y = 0, 0
		print("Damping: " .. names[next_i])
	end

	-- F: cycle follow modes
	if key == "f" then
		local cycle = {
			FollowMode.NO_DEADZONE,
			FollowMode.PLATFORMER,
			FollowMode.TOPDOWN,
			FollowMode.TOPDOWN_TIGHT,
		}
		local names = { "NO_DEADZONE", "PLATFORMER", "TOPDOWN", "TOPDOWN_TIGHT" }
		local next_i = (cam.follow_mode % #cycle) + 1
		cam:setFollowMode(cycle[next_i])
		print("Follow: " .. names[next_i])
	end

	if isrepeat == false then
		if key == "j" then
			print("j down")
			-- Example: shake on j press (remove in production)
			cam:shake(6, 0.3)
		end
		if key == "k" then
			print("k down")
			-- Example: flash on k press (remove in production)
			cam:flash(0.12, { 1, 1, 1, 0.8 })
		end
	end
end

return game
