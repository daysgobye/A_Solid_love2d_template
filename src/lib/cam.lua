-- cam.lua
-- A camera module for LÖVE
-- Damping based on: https://wrothmir.is-a.dev/records/records-on-love2d/record-on-creating-a-camera/
-- Shake / deadzone / flash / fade inspired by: https://github.com/SSYGEN/hump (MIT)

local love = require("love")

-- ---------------------------------------------------------------------------
-- Enums (globals so any file can reference them without an extra require)
-- ---------------------------------------------------------------------------

---@enum DampingMode
DampingMode = {
	STICKY = 1,
	LERP = 2,
	EXP_DECAY = 3,
	UNDER_DAMPED = 4,
	CRITICAL_DAMPED = 5,
	SMOOTH_DAMP = 6,
}

---@enum FollowMode
FollowMode = {
	NO_DEADZONE = 1, -- camera locks directly to target centre
	PLATFORMER = 2, -- wide shallow zone, biased upward
	TOPDOWN = 3, -- square zone, quarter of the larger dimension
	TOPDOWN_TIGHT = 4, -- square zone, eighth of the larger dimension
	CUSTOM = 5, -- you supply your own deadzone via setDeadzone()
}

-- ---------------------------------------------------------------------------
-- Internal math helpers
-- ---------------------------------------------------------------------------

local function _lerp(a, b, c, dt)
	dt = dt or 1
	return a + (b - a) * c * dt
end

local function _expDecay(a, b, c, dt)
	dt = dt or 1
	return a + (b - a) * (1 - math.exp(-c * dt))
end

local function _underDampedSpring(delta, mass, stiffness, damping, velocity, dt)
	dt = dt or 1
	local force = stiffness * delta
	local d = damping * velocity
	velocity = velocity + ((force - d) / mass) * dt
	return velocity * dt, velocity
end

local function _smoothDamp(current, target, velocity, smoothTime, maxSpeed, dt)
	smoothTime = math.max(0.0001, smoothTime)
	local omega = 2.0 / smoothTime
	local x = omega * dt
	local exp = 1.0 / (1.0 + x + 0.48 * x ^ 2 + 0.235 * x ^ 3)
	local change = current - target
	local orig = target
	local maxC = maxSpeed * smoothTime
	change = math.max(-maxC, math.min(change, maxC))
	target = current - change
	local temp = (velocity + omega * change) * dt
	velocity = (velocity - omega * temp) * exp
	local output = target + (change + temp) * exp
	if (orig - current > 0) == (output > orig) then
		output = orig
		velocity = (output - orig) / dt
	end
	return output, velocity
end

-- ---------------------------------------------------------------------------
-- Shake helpers
-- Perlin-style noise between pre-sampled random points, decaying over time.
-- Based on the technique from https://jonny.morrill.me/en/blog/gamedev-how-to-implement-a-camera-shake-effect/
-- ---------------------------------------------------------------------------

local function _newShake(amplitude, duration_s, frequency)
	local s = {
		amplitude = amplitude,
		duration = duration_s * 1000, -- stored in ms
		frequency = frequency or 60,
		samples = {},
		start_time = love.timer.getTime() * 1000,
		t = 0,
		active = true,
	}
	local count = math.ceil(duration_s * s.frequency)
	for i = 1, count + 2 do
		s.samples[i] = love.math.random() * 2 - 1
	end
	return s
end

local function _updateShake(sh, dt)
	sh.t = love.timer.getTime() * 1000 - sh.start_time
	if sh.t > sh.duration then
		sh.active = false
	end
end

local function _shakeAmplitude(sh)
	if not sh.active then
		return 0
	end
	local t = sh.t
	local s = (t / 1000) * sh.frequency
	local s0 = math.floor(s)
	local s1 = s0 + 1
	local n0 = sh.samples[s0 + 1] or 0
	local n1 = sh.samples[s1 + 1] or 0
	local decay = (sh.duration - t) / sh.duration
	return sh.amplitude * (n0 + (s - s0) * (n1 - n0)) * decay
end

-- ---------------------------------------------------------------------------
-- Camera
-- ---------------------------------------------------------------------------

local Camera = {}
Camera.__index = Camera

--- Create a new Camera.
---@param opts table|nil
function Camera:new(opts)
	opts = opts or {}
	local o = setmetatable({}, Camera)

	-- World-scroll position (top-left of what the camera sees)
	o.wx = 0
	o.wy = 0
	o.width = love.graphics.getPixelWidth()
	o.height = love.graphics.getPixelHeight()
	o.target = nil

	-- ── Damping ───────────────────────────────────────────────────
	o.velocity_x = 0
	o.velocity_y = 0
	o.damping = opts.damping or 5
	o.stiffness = opts.stiffness or 10
	o.mass = opts.mass or 1
	o.smoothTime = opts.smoothTime or 0.3
	o.maxSpeed = opts.maxSpeed or 75
	o.threshold = opts.threshold or 0.01
	o.damping_mode = opts.mode or DampingMode.LERP

	-- ── Bounds ────────────────────────────────────────────────────
	o.bounds = { set = false }

	-- ── Follow / deadzone ─────────────────────────────────────────
	o.follow_mode = FollowMode.NO_DEADZONE
	o.deadzone = nil -- set by _applyFollowMode or setDeadzone()

	-- ── Shake ─────────────────────────────────────────────────────
	o._shakes_x = {}
	o._shakes_y = {}
	o._shake_offset_x = 0
	o._shake_offset_y = 0

	-- ── Flash ─────────────────────────────────────────────────────
	o._flash = {
		active = false,
		timer = 0,
		duration = 0,
		color = { 0, 0, 0, 1 },
	}

	-- ── Fade ──────────────────────────────────────────────────────
	o._fade = {
		active = false,
		timer = 0,
		duration = 0,
		from = { 0, 0, 0, 0 },
		to = { 0, 0, 0, 0 },
		current = { 0, 0, 0, 0 },
		action = nil,
	}

	-- ── Transform ─────────────────────────────────────────────────
	o.transform = love.math.newTransform()

	-- ── Damping dispatch (closures over o) ────────────────────────
	o._methods = {
		[DampingMode.STICKY] = function(delta, vel, dt)
			return delta, vel
		end,
		[DampingMode.LERP] = function(delta, vel, dt)
			return _lerp(0, delta, o.damping, dt), vel
		end,
		[DampingMode.EXP_DECAY] = function(delta, vel, dt)
			return _expDecay(0, delta, o.damping, dt), vel
		end,
		[DampingMode.UNDER_DAMPED] = function(delta, vel, dt)
			return _underDampedSpring(delta, o.mass, o.stiffness, o.damping, vel, dt)
		end,
		[DampingMode.CRITICAL_DAMPED] = function(delta, vel, dt)
			local cd = 2 * math.sqrt(o.stiffness * o.mass)
			return _underDampedSpring(delta, o.mass, o.stiffness, cd, vel, dt)
		end,
		[DampingMode.SMOOTH_DAMP] = function(delta, vel, dt)
			return _smoothDamp(0, delta, vel, o.smoothTime, o.maxSpeed, dt)
		end,
	}

	return o
end

-- ---------------------------------------------------------------------------
-- Target & damping
-- ---------------------------------------------------------------------------

--- Attach a target table (must have .x and .y fields).
function Camera:attachTarget(target)
	self.target = target
end

--- Switch damping mode at runtime.
function Camera:setDampingMode(mode)
	self.damping_mode = mode
end

-- ---------------------------------------------------------------------------
-- Bounds
-- ---------------------------------------------------------------------------

--- Constrain the camera to a world rectangle so edges are never exposed.
function Camera:setBounds(x, y, w, h)
	self.bounds.set = true
	self.bounds.left_x = x
	self.bounds.top_y = y
	self.bounds.right_x = x + w - self.width
	self.bounds.bottom_y = y + h - self.height
end

--- Remove bounds constraint.
function Camera:clearBounds()
	self.bounds.set = false
end

-- ---------------------------------------------------------------------------
-- Deadzone / follow modes
-- ---------------------------------------------------------------------------

--- Set a follow mode. The deadzone is recalculated each update automatically
--- for preset modes; CUSTOM uses whatever you pass to setDeadzone().
---@param mode FollowMode
function Camera:setFollowMode(mode)
	self.follow_mode = mode
	if mode == FollowMode.NO_DEADZONE then
		self.deadzone = nil
	end
end

--- Manually set a deadzone rectangle (screen-space pixels from top-left).
--- Automatically switches follow_mode to CUSTOM.
---@param x number
---@param y number
---@param w number
---@param h number
function Camera:setDeadzone(x, y, w, h)
	self.follow_mode = FollowMode.CUSTOM
	self.deadzone = { x = x, y = y, w = w, h = h }
end

--- Remove the deadzone (equivalent to NO_DEADZONE mode).
function Camera:clearDeadzone()
	self.follow_mode = FollowMode.NO_DEADZONE
	self.deadzone = nil
end

-- Recalculate preset deadzones based on current screen size.
function Camera:_applyFollowMode()
	local W, H = self.width, self.height
	local mode = self.follow_mode

	if mode == FollowMode.NO_DEADZONE or mode == FollowMode.CUSTOM then
		return -- nothing to auto-compute
	elseif mode == FollowMode.PLATFORMER then
		-- Wide and shallow, biased slightly above centre
		local dw = W / 8
		local dh = H / 3
		local dx = (W - dw) / 2
		local dy = (H - dh) / 2 - dh * 0.25
		self.deadzone = { x = dx, y = dy, w = dw, h = dh }
	elseif mode == FollowMode.TOPDOWN then
		local s = math.max(W, H) / 4
		self.deadzone = { x = (W - s) / 2, y = (H - s) / 2, w = s, h = s }
	elseif mode == FollowMode.TOPDOWN_TIGHT then
		local s = math.max(W, H) / 8
		self.deadzone = { x = (W - s) / 2, y = (H - s) / 2, w = s, h = s }
	end
end

-- ---------------------------------------------------------------------------
-- Shake
-- ---------------------------------------------------------------------------

--- Trigger a camera shake.
---@param intensity number  Peak pixel displacement.
---@param duration  number  Duration in seconds.
---@param frequency number  Sample frequency (default 60). Higher = jerkier.
---@param axes      string  Which axes to shake: "X", "Y", or "XY" (default).
function Camera:shake(intensity, duration, frequency, axes)
	axes = string.upper(axes or "XY")
	if axes:find("X") then
		table.insert(self._shakes_x, _newShake(intensity, duration, frequency))
	end
	if axes:find("Y") then
		table.insert(self._shakes_y, _newShake(intensity, duration, frequency))
	end
end

-- ---------------------------------------------------------------------------
-- Flash & Fade
-- ---------------------------------------------------------------------------

--- Flash the screen with a solid colour overlay that disappears after duration.
---@param duration number  Seconds.
---@param color    table   RGBA table, e.g. {1, 1, 1, 1}. Default: opaque black.
function Camera:flash(duration, color)
	self._flash.active = true
	self._flash.timer = 0
	self._flash.duration = duration
	self._flash.color = color or { 0, 0, 0, 1 }
end

--- Fade the screen overlay from one colour to another over duration seconds.
--- `action` (optional) is called once when the fade completes.
---@param duration number
---@param to_color table   Target RGBA, e.g. {0, 0, 0, 1} to fade to black.
---@param action   function|nil  Called when the fade finishes.
function Camera:fade(duration, to_color, action)
	local f = self._fade
	-- start from whatever the current overlay colour is
	f.from = { f.current[1], f.current[2], f.current[3], f.current[4] }
	f.to = to_color
	f.duration = duration
	f.timer = 0
	f.action = action
	f.active = true
end

-- ---------------------------------------------------------------------------
-- Update
-- ---------------------------------------------------------------------------

--- Update the camera. Call once per frame in love.update(dt).
function Camera:update(dt)
	assert(self.target, "cam: no target attached — call cam:attachTarget(t) first")

	-- ── Recompute preset deadzones ─────────────────────────────────
	self:_applyFollowMode()

	-- ── Move towards target ────────────────────────────────────────
	local tx = self.target.x
	local ty = self.target.y

	local delta_x, delta_y

	if self.deadzone then
		-- Convert target world pos to current camera-space pos
		local dz = self.deadzone
		local sx = tx - self.wx -- target x in screen space
		local sy = ty - self.wy -- target y in screen space

		local right = dz.x + dz.w
		local bottom = dz.y + dz.h

		-- How far outside the deadzone is the target?
		delta_x = 0
		delta_y = 0
		if sx < dz.x then
			delta_x = sx - dz.x
		end
		if sx > right then
			delta_x = sx - right
		end
		if sy < dz.y then
			delta_y = sy - dz.y
		end
		if sy > bottom then
			delta_y = sy - bottom
		end
	else
		-- No deadzone: aim for target centred on screen
		delta_x = (tx - self.wx) - self.width / 2
		delta_y = (ty - self.wy) - self.height / 2
	end

	local method = self._methods[self.damping_mode]
	local x_step, y_step

	x_step, self.velocity_x = method(delta_x, self.velocity_x, dt)
	y_step, self.velocity_y = method(delta_y, self.velocity_y, dt)

	if math.abs(delta_x) < self.threshold then
		x_step = delta_x
		self.velocity_x = 0
	end
	if math.abs(delta_y) < self.threshold then
		y_step = delta_y
		self.velocity_y = 0
	end

	local x = self.wx + x_step
	local y = self.wy + y_step

	-- ── Clamp to bounds ────────────────────────────────────────────
	if self.bounds.set then
		x = math.max(self.bounds.left_x, math.min(x, self.bounds.right_x))
		y = math.max(self.bounds.top_y, math.min(y, self.bounds.bottom_y))
	end

	self.wx = x
	self.wy = y

	-- ── Shake ──────────────────────────────────────────────────────
	local sx_total, sy_total = 0, 0
	for i = #self._shakes_x, 1, -1 do
		_updateShake(self._shakes_x[i], dt)
		sx_total = sx_total + _shakeAmplitude(self._shakes_x[i])
		if not self._shakes_x[i].active then
			table.remove(self._shakes_x, i)
		end
	end
	for i = #self._shakes_y, 1, -1 do
		_updateShake(self._shakes_y[i], dt)
		sy_total = sy_total + _shakeAmplitude(self._shakes_y[i])
		if not self._shakes_y[i].active then
			table.remove(self._shakes_y, i)
		end
	end
	self._shake_offset_x = sx_total
	self._shake_offset_y = sy_total

	-- ── Update transform ───────────────────────────────────────────
	self.transform:reset()
	self.transform:translate(-(self.wx + self._shake_offset_x), -(self.wy + self._shake_offset_y))

	-- ── Flash ──────────────────────────────────────────────────────
	local fl = self._flash
	if fl.active then
		fl.timer = fl.timer + dt
		if fl.timer >= fl.duration then
			fl.active = false
		end
	end

	-- ── Fade ───────────────────────────────────────────────────────
	local fd = self._fade
	if fd.active then
		fd.timer = fd.timer + dt
		local t = math.min(fd.timer / fd.duration, 1)
		for i = 1, 4 do
			fd.current[i] = fd.from[i] + (fd.to[i] - fd.from[i]) * t
		end
		if fd.timer >= fd.duration then
			fd.active = false
			if fd.action then
				fd.action()
			end
		end
	end
end

-- ---------------------------------------------------------------------------
-- Draw helpers
-- ---------------------------------------------------------------------------

--- Call before drawing world-space content.
function Camera:attach()
	love.graphics.push()
	love.graphics.applyTransform(self.transform)
end

--- Call after drawing world-space content.
function Camera:detach()
	love.graphics.pop()
end

--- Draw screen-space overlays: flash, fade, and optional deadzone debug corners.
--- Call this AFTER cam:detach(), before your HUD.
---@param debug_deadzone boolean|nil  Pass true to draw deadzone corner markers.
function Camera:drawOverlays(debug_deadzone)
	local r, g, b, a = love.graphics.getColor()

	-- Flash
	local fl = self._flash
	if fl.active then
		love.graphics.setColor(fl.color)
		love.graphics.rectangle("fill", 0, 0, self.width, self.height)
	end

	-- Fade
	local fd = self._fade
	if fd.current[4] and fd.current[4] > 0 then
		love.graphics.setColor(fd.current)
		love.graphics.rectangle("fill", 0, 0, self.width, self.height)
	end

	-- Deadzone debug corners
	if debug_deadzone and self.deadzone then
		local dz = self.deadzone
		local x1, y1 = dz.x, dz.y
		local x2, y2 = dz.x + dz.w, dz.y + dz.h
		local tick = 6
		love.graphics.setColor(0, 1, 0.6, 0.9)
		local lw = love.graphics.getLineWidth()
		love.graphics.setLineWidth(2)
		-- top-left
		love.graphics.line(x1, y1, x1 + tick, y1)
		love.graphics.line(x1, y1, x1, y1 + tick)
		-- top-right
		love.graphics.line(x2, y1, x2 - tick, y1)
		love.graphics.line(x2, y1, x2, y1 + tick)
		-- bottom-left
		love.graphics.line(x1, y2, x1 + tick, y2)
		love.graphics.line(x1, y2, x1, y2 - tick)
		-- bottom-right
		love.graphics.line(x2, y2, x2 - tick, y2)
		love.graphics.line(x2, y2, x2, y2 - tick)
		love.graphics.setLineWidth(lw)
	end

	love.graphics.setColor(r, g, b, a)
end

-- ---------------------------------------------------------------------------
-- Coordinate conversion
-- ---------------------------------------------------------------------------

--- Convert world coordinates to camera (screen) coordinates.
function Camera:worldToCamera(x, y)
	return x - self.wx, y - self.wy
end

--- Convert camera (screen) coordinates to world coordinates.
function Camera:cameraToWorld(x, y)
	return x + self.wx, y + self.wy
end

--- Return the current world-space position of the mouse cursor.
function Camera:getMouseWorld()
	return self:cameraToWorld(love.mouse.getPosition())
end

return Camera
