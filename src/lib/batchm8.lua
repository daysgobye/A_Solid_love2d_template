--- Batchm8 — SpriteBatch sprite sheet library for LÖVE2D.
--
-- One image → one shared SpriteBatch → one GPU draw call per image per frame,
-- regardless of how many sheets or instances use that image.
--
-- **Workflow:**
-- 1. `Batchm8.loadImage` — load and register a texture by name.
-- 2. `Batchm8.newSheet`  — slice a grid region of that texture into frames.
-- 3. `sheet:define`       — declare named animation templates (blueprints).
-- 4. `sheet:newInstance`  — spawn one independent playback instance per character.
-- 5. Per frame:
--      `Batchm8.flush("atlas")` → all `inst:draw()` calls → `Batchm8.present("atlas")`
--    OR use the sheet-level helpers when you only have one sheet per image:
--      `sheet:flush()` → all `inst:draw()` calls → `sheet:present()`
--
-- @module batchm8
-- @author cole
-- @license MIT

local Batchm8 = {}

-- image name → { image = Image, batch = SpriteBatch, batchSize = number }
local _registry = {}

-- ─────────────────────────────────────────────────────────────
--  Internal: quad builder
-- ─────────────────────────────────────────────────────────────

local function buildQuads(image, opts)
	local iw, ih = image:getDimensions()
	local fw = opts.frameWidth
	local fh = opts.frameHeight
	local ox = opts.offsetX or 0
	local oy = opts.offsetY or 0
	local gx = opts.gapX or 0
	local gy = opts.gapY or 0

	local quads = {}
	local col, row = 0, 0

	while true do
		local x = ox + col * (fw + gx)
		local y = oy + row * (fh + gy)

		if x + fw > iw then
			col = 0
			row = row + 1
			x = ox
			y = oy + row * (fh + gy)
		end
		if y + fh > ih then
			break
		end

		quads[#quads + 1] = love.graphics.newQuad(x, y, fw, fh, iw, ih)
		col = col + 1

		if opts.frameCount and #quads >= opts.frameCount then
			break
		end
	end

	assert(#quads > 0, "batchm8: no frames parsed — check frameWidth/frameHeight and image size")
	return quads
end

-- ─────────────────────────────────────────────────────────────
--  Internal: get or create the shared batch for a registered image
-- ─────────────────────────────────────────────────────────────

local function getEntry(name)
	local entry = _registry[name]
	assert(entry, ("batchm8: no image registered as '%s'"):format(name))
	return entry
end

local function ensureBatch(entry, batchSize)
	if not entry.batch then
		entry.batchSize = batchSize or 2000
		entry.batch = love.graphics.newSpriteBatch(entry.image, entry.batchSize, "dynamic")
	end
end

-- ─────────────────────────────────────────────────────────────
--  Batchm8 module functions
-- ─────────────────────────────────────────────────────────────

--- Load an image file, register it under a name, and return it.
-- The shared SpriteBatch for this image is created lazily on the first
-- `newSheet` call that references it (so batchSize can be set there).
--
-- @tparam  string       path   File path of the image asset.
-- @tparam  string|nil   name   Registry key. Omit to skip registration.
-- @tparam  string|nil   filter `"nearest"` (default) or `"linear"`.
-- @treturn Image
function Batchm8.loadImage(path, name, filter)
	assert(type(path) == "string", "batchm8: path must be a string")

	local n, f
	if type(name) == "string" and name ~= "nearest" and name ~= "linear" then
		n = name
		f = filter or "nearest"
	else
		n = nil
		f = name or "nearest"
	end

	local img = love.graphics.newImage(path)
	img:setFilter(f, f)
	if n then
		_registry[n] = { image = img, batch = nil, batchSize = 2000 }
	end
	return img
end

--- Retrieve a previously registered image by name.
-- @tparam  string name
-- @treturn Image
function Batchm8.getImage(name)
	return getEntry(name).image
end

--- Clear the shared SpriteBatch for a registered image.
-- Call once per frame, before any inst:draw() calls that use this image.
-- @tparam string name  Registry name passed to loadImage.
function Batchm8.flush(name)
	local entry = getEntry(name)
	assert(entry.batch, ("batchm8: no batch for '%s' — create a sheet first"):format(name))
	entry.batch:clear()
end

--- Submit the shared SpriteBatch for a registered image to the GPU.
-- Call once per frame, after all inst:draw() calls that use this image.
-- @tparam string name  Registry name passed to loadImage.
-- @tparam number [x=0]
-- @tparam number [y=0]
function Batchm8.present(name, x, y)
	local entry = getEntry(name)
	assert(entry.batch, ("batchm8: no batch for '%s' — create a sheet first"):format(name))
	love.graphics.draw(entry.batch, x or 0, y or 0)
end

-- ─────────────────────────────────────────────────────────────
--  Sheet
-- ─────────────────────────────────────────────────────────────

local Sheet = {}
Sheet.__index = Sheet

--- Create a new Sheet by slicing a grid of frames from a texture.
--
-- All sheets that share the same registered image name also share one
-- SpriteBatch, so a single Batchm8.flush / Batchm8.present pair covers
-- every sheet from that atlas in one GPU draw call.
--
-- The first newSheet call for a given image name creates the shared batch;
-- subsequent calls that pass a larger batchSize will expand it.
--
-- @tparam  string|Image source      Registered name, file path, or Image object.
-- @tparam  table        opts
-- @tparam  number       opts.frameWidth
-- @tparam  number       opts.frameHeight
-- @tparam  number      [opts.offsetX=0]
-- @tparam  number      [opts.offsetY=0]
-- @tparam  number      [opts.gapX=0]
-- @tparam  number      [opts.gapY=0]
-- @tparam  number      [opts.frameCount]
-- @tparam  number      [opts.batchSize=2000]
-- @tparam  string      [opts.filter="nearest"]
-- @treturn Sheet
function Batchm8.newSheet(source, opts)
	assert(source, "batchm8: source is required")
	assert(opts and opts.frameWidth and opts.frameHeight, "batchm8: opts.frameWidth and opts.frameHeight are required")

	local self = setmetatable({}, Sheet)
	self._registryName = nil -- set when source is a registered name

	if type(source) == "string" then
		if _registry[source] then
			-- shared-batch path
			self._registryName = source
			local entry = _registry[source]
			self._image = entry.image
			ensureBatch(entry, opts.batchSize)
			-- allow a later sheet to request a larger batch
			if opts.batchSize and opts.batchSize > entry.batchSize then
				entry.batchSize = opts.batchSize
				entry.batch = love.graphics.newSpriteBatch(entry.image, opts.batchSize, "dynamic")
			end
			self._batch = entry.batch -- reference, not a copy
		else
			-- file-path path (not registered — gets its own private batch)
			self._image = love.graphics.newImage(source)
			local f = opts.filter or "nearest"
			self._image:setFilter(f, f)
			self._batch = love.graphics.newSpriteBatch(self._image, opts.batchSize or 2000, "dynamic")
		end
	else
		assert(type(source) == "userdata", "batchm8: source must be a registered name, file path, or Love2D Image")
		self._image = source
		self._batch = love.graphics.newSpriteBatch(self._image, opts.batchSize or 2000, "dynamic")
	end

	self._quads = buildQuads(self._image, opts)
	self._fw = opts.frameWidth
	self._fh = opts.frameHeight
	self._templates = {}
	return self
end

--- Return the total number of frames sliced from the image.
function Sheet:frameCount()
	return #self._quads
end

--- Return the raw Quad for a 1-based frame index.
function Sheet:quad(index)
	local q = self._quads[index]
	assert(q, ("batchm8: frame %d out of range (sheet has %d frames)"):format(index, #self._quads))
	return q
end

--- Convenience: clear this sheet's batch.
-- When the sheet was created from a registered name, this clears the
-- *shared* batch (i.e. clears all sheets on the same atlas). Use
-- Batchm8.flush(name) at the module level when you need finer control.
function Sheet:flush()
	self._batch:clear()
end

--- Convenience: submit this sheet's batch to the GPU.
-- Same caveat as flush() — shared batches are submitted once for all sheets.
function Sheet:present(x, y)
	love.graphics.draw(self._batch, x or 0, y or 0)
end

--- Register a named animation template on this sheet.
function Sheet:define(name, opts)
	assert(type(name) == "string" and name ~= "", "batchm8: template name must be a non-empty string")
	assert(opts and opts.frames and #opts.frames > 0, "batchm8: opts.frames must be a non-empty array")

	for i, fi in ipairs(opts.frames) do
		assert(
			self._quads[fi],
			("batchm8: template '%s' frames[%d]=%d out of range (sheet has %d)"):format(name, i, fi, #self._quads)
		)
	end

	self._templates[name] = {
		frames = opts.frames,
		frameRate = opts.frameRate or 12,
		loop = (opts.loop == nil) and true or opts.loop,
	}
end

-- Internal: push one transformed quad into the shared SpriteBatch.
function Sheet:_push(frameIndex, x, y, hFlip, vFlip, r, sx, sy)
	local q = self:quad(frameIndex)
	local scaleX = (hFlip and -1 or 1) * (sx or 1)
	local scaleY = (vFlip and -1 or 1) * (sy or 1)
	local ox = hFlip and self._fw or 0
	local oy = vFlip and self._fh or 0
	self._batch:add(q, x, y, r or 0, scaleX, scaleY, ox, oy)
end
-- ─────────────────────────────────────────────────────────────
--  Instance
-- ─────────────────────────────────────────────────────────────

local Instance = {}
Instance.__index = Instance

--- Spawn an independent playback instance from a named template.
function Sheet:newInstance(name)
	local tmpl = self._templates[name]
	assert(tmpl, ("batchm8: no template named '%s'"):format(name))

	local inst = setmetatable({}, Instance)
	inst._sheet = self
	inst._tmpl = tmpl
	inst._frameRate = nil
	inst._onFinish = nil
	inst._idx = 1
	inst._timer = 0
	inst._playing = true
	inst._finished = false
	return inst
end

--- Advance the animation by dt seconds.
function Instance:update(dt)
	if not self._playing or self._finished then
		return
	end

	local rate = self._frameRate or self._tmpl.frameRate
	self._timer = self._timer + dt
	local spf = 1 / rate

	while self._timer >= spf do
		self._timer = self._timer - spf
		self._idx = self._idx + 1

		if self._idx > #self._tmpl.frames then
			if self._tmpl.loop then
				self._idx = 1
			else
				self._idx = #self._tmpl.frames
				self._finished = true
				self._playing = false
				if self._onFinish then
					self._onFinish(self)
				end
				break
			end
		end
	end
end

--- Queue the current frame into the shared SpriteBatch.
function Instance:draw(x, y, hFlip, vFlip, rotation, sx, sy, offsetX, offsetY)
	if offsetX then
		x = x + offsetX
	end
	if offsetY then
		y = y + offsetY
	end

	self._sheet:_push(self._tmpl.frames[self._idx], x, y, hFlip, vFlip, rotation, sx, sy)
end

--- Swap to a different template at runtime.
function Instance:setAnim(name, reset)
	local tmpl = self._sheet._templates[name]
	assert(tmpl, ("batchm8: no template named '%s'"):format(name))
	if self._tmpl == tmpl then
		return
	end
	self._tmpl = tmpl
	if reset ~= false then
		self._idx = 1
		self._timer = 0
		self._playing = true
		self._finished = false
	else
		if self._idx > #tmpl.frames then
			self._idx = #tmpl.frames
		end
		self._finished = false
	end
end

--- Set finish callback (fires once when a non-looping anim ends).
function Instance:onFinish(fn)
	self._onFinish = fn
end

--- Override playback speed for this instance. Pass nil to revert.
function Instance:setFrameRate(fps)
	assert(fps == nil or fps > 0, "batchm8: frameRate must be > 0 or nil")
	self._frameRate = fps
end

function Instance:getFrameRate()
	return self._frameRate or self._tmpl.frameRate
end
function Instance:play()
	self._playing = true
end
function Instance:pause()
	self._playing = false
end
function Instance:stop()
	self._playing = false
	self._idx = 1
	self._timer = 0
	self._finished = false
end
function Instance:reset()
	self._idx = 1
	self._timer = 0
	self._playing = true
	self._finished = false
end
function Instance:isPlaying()
	return self._playing
end
function Instance:isFinished()
	return self._finished
end
function Instance:getCurrentFrame()
	return self._tmpl.frames[self._idx]
end
function Instance:getCurrentIndex()
	return self._idx
end

function Instance:getCurrentAnim()
	for name, tmpl in pairs(self._sheet._templates) do
		if tmpl == self._tmpl then
			return name
		end
	end
end

-- ─────────────────────────────────────────────────────────────
--  Sprite  (static single-frame handle)
-- ─────────────────────────────────────────────────────────────

local Sprite = {}
Sprite.__index = Sprite

--- Create a static sprite handle for a single frame.
function Sheet:newSprite(frameIndex)
	assert(type(frameIndex) == "number" and frameIndex >= 1, "batchm8: frameIndex must be a positive integer")
	assert(self._quads[frameIndex], ("batchm8: frame index %d out of range"):format(frameIndex))
	local s = setmetatable({}, Sprite)
	s._sheet = self
	s._frameIndex = frameIndex
	return s
end

function Sprite:draw(x, y, hFlip, vFlip, rotation, sx, sy, offsetX, offsetY)
	if offsetX then
		x = x + offsetX
	end
	if offsetY then
		y = y + offsetY
	end
	self._sheet:_push(self._frameIndex, x, y, hFlip, vFlip, rotation, sx, sy)
end

function Sprite:setFrame(frameIndex)
	assert(self._sheet._quads[frameIndex], ("batchm8: frame index %d out of range"):format(frameIndex))
	self._frameIndex = frameIndex
end

function Sprite:getFrame()
	return self._frameIndex
end

-- ─────────────────────────────────────────────────────────────

return Batchm8
