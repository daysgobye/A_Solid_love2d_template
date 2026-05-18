local Batchm8 = require("lib.batchm8")
local tiled = {}
local function newRect(world, x, y, w, h, type)
	local object = {}
	object.body = love.physics.newBody(world, x, y, type)
	object.shape = love.physics.newRectangleShape(w, h)
	object.fixture = love.physics.newFixture(object.body, object.shape)
	return object
end

local COLLIDER_CLASSES = { col = true, collider = true }

local function isColliderClass(str)
	return str ~= nil and COLLIDER_CLASSES[str:lower()] == true
end

-- Merge a row of tile-presence flags into horizontal strip runs.
-- Returns a list of { x1, x2 } column ranges (0-based, inclusive).
-- A 20-tile-wide floor becomes 1 body instead of 20 — keeps Box2D lean.
local function mergeRow(flags, numCols)
	local runs = {}
	local runStart = nil
	for c = 0, numCols - 1 do
		if flags[c] then
			if not runStart then
				runStart = c
			end
		else
			if runStart then
				runs[#runs + 1] = { x1 = runStart, x2 = c - 1 }
				runStart = nil
			end
		end
	end
	if runStart then
		runs[#runs + 1] = { x1 = runStart, x2 = numCols - 1 }
	end
	return runs
end
-- Resolve an image path exported by Tiled relative to the map file's directory.
-- Tiled writes paths like "../../sprites/atlas.png" relative to the .lua file.
local function resolvePath(img_path)
	-- Strip leading ./ if present
	img_path = img_path:gsub("^%./", "")
	if img_path:sub(1, 1) == "/" then
		return img_path:sub(2) -- absolute from game root
	end
	-- Walk map_dir + img_path, resolving ".." segments
	local parts = {}
	for seg in (img_path):gmatch("[^/]+") do
		if seg == ".." then
			parts[#parts] = nil
		elseif seg ~= "." then
			parts[#parts + 1] = seg
		end
	end
	return table.concat(parts, "/")
end
local Map = {}
Map.__index = Map
function Map:draw()
	local scale = self.scale
	for _, name in ipairs(self.sheetNames) do
		Batchm8.flush(name)
	end
	local sqauareWidth = self.tilewidth * scale
	local sqauareHeight = self.tileheight * scale
	for _, la in ipairs(self.layers) do
		for _, chunk in ipairs(la.chunks) do
			for i, s in ipairs(chunk.data) do
				if s ~= 0 and self.usedSprites[s] ~= nil then
					local zeroI = i - 1
					local x = ((zeroI % chunk.width) * sqauareWidth) + (chunk.x * sqauareWidth)
					local y = math.floor(zeroI / chunk.width) * sqauareHeight + (chunk.y * sqauareHeight)
					self.usedSprites[s]:draw(x, y, false, false, 0, scale, scale)
				end
			end
		end
	end
	for _, name in ipairs(self.sheetNames) do
		Batchm8.present(name)
	end
end
function Map:getDimensions()
	return self.width * (self.tilewidth * self.scale), self.height * (self.tileheight * self.scale)
end

function Map:_indexObjects()
	self.objects = {}
	self.objectsByName = {}

	local function scan(layers)
		for _, layer in ipairs(layers) do
			if layer.type == "objectgroup" and layer.objects then
				for _, obj in ipairs(layer.objects) do
					obj.scaledX = math.floor(obj.x * self.scale)
					obj.scaledY = math.floor(obj.y * self.scale)
					obj.scaledWidth = math.floor(obj.width * self.scale)
					obj.scaledHeight = math.floor(obj.height * self.scale)
					self.objects[#self.objects + 1] = obj
					if self.world then
						if obj.shape == "rectangle" and isColliderClass(obj.type) then
							local cx = obj.scaledX + (obj.scaledWidth / 2)
							local cy = obj.scaledY + (obj.scaledHeight / 2)
							obj.body = newRect(self.world, cx, cy, obj.scaledWidth, obj.scaledHeight, "static")
						end
					end
					if obj.name and obj.name ~= "" then
						-- store first-seen under each name; duplicates go in a list
						local existing = self.objectsByName[obj.name]
						if not existing then
							self.objectsByName[obj.name] = obj
						elseif existing._multi then
							existing._multi[#existing._multi + 1] = obj
						else
							local list = { _multi = { existing, obj } }
							self.objectsByName[obj.name] = list
						end
					end
				end
			elseif layer.type == "group" and type(layer.layers) == "table" then
				scan(layer.layers)
			end
		end
	end
	scan(self.otherLayers)
end

--- Return the first object with a given name, or nil.
function Map:getObject(name)
	local entry = self.objectsByName[name]
	if not entry then
		return nil
	end
	if entry._multi then
		return entry._multi[1]
	end
	return entry
end

--- Return all objects with a given name as an array.
function Map:getObjects(name)
	local entry = self.objectsByName[name]
	if not entry then
		return {}
	end
	if entry._multi then
		return entry._multi
	end
	return { entry }
end

function Map:buildColliders()
	local scale = self.scale
	local tw = self.tilewidth * scale
	local th = self.tileheight * scale
	local bodies = {}

	for _, layer in ipairs(self.layers) do
		local cls = layer.class or ""
		if cls == "" and layer.properties then
			cls = layer.properties.class or layer.properties.type_ or ""
		end

		if isColliderClass(cls) then
			for _, chunk in ipairs(layer.chunks) do
				local cw = chunk.width
				local ch = chunk.height
				local ox = (chunk.x or 0) * tw
				local oy = (chunk.y or 0) * th

				-- Pass 1: Generate horizontal runs for every single row in the chunk
				local rowsRuns = {}
				for row = 0, ch - 1 do
					local flags = {}
					for col = 0, cw - 1 do
						local idx = row * cw + col + 1
						flags[col] = (chunk.data[idx] or 0) ~= 0
					end
					rowsRuns[row] = mergeRow(flags, cw)
				end

				-- Pass 2: Combine matching horizontal runs vertically downwards
				-- We track which runs have already been swallowed up by a vertical merge
				local visited = {}

				for row = 0, ch - 1 do
					for runIdx, run in ipairs(rowsRuns[row]) do
						local key = row .. "_" .. runIdx

						if not visited[key] then
							visited[key] = true

							local x1, x2 = run.x1, run.x2
							local heightInTiles = 1

							-- Scan subsequent rows directly underneath this run
							for nextRow = row + 1, ch - 1 do
								local matchFound = false

								-- Look for a run in the next row that matches x1 and x2 perfectly
								for nextRunIdx, nextRun in ipairs(rowsRuns[nextRow]) do
									local nextKey = nextRow .. "_" .. nextRunIdx

									if not visited[nextKey] and nextRun.x1 == x1 and nextRun.x2 == x2 then
										visited[nextKey] = true
										heightInTiles = heightInTiles + 1
										matchFound = true
										break
									end
								end

								if not matchFound then
									break
								end
							end

							-- We have our final dimensions, calculate math in pixels
							local bx = ox + x1 * tw
							local by = oy + row * th
							local bw = (x2 - x1 + 1) * tw
							local bh = heightInTiles * th

							-- Apply the Box2D center-point offset
							local cx = bx + (bw / 2)
							local cy = by + (bh / 2)

							-- Instantiate collider
							local body = newRect(self.world, cx, cy, bw, bh, "static")
							bodies[#bodies + 1] = body
						end
					end
				end
			end
		end
	end
end
-- @tparam  string       path   File path of the image asset.
-- @treturn map
function tiled.load(path, scale, world)
	if scale == nil then
		scale = 1
	end
	local sheets = {}
	local sheetNames = {}
	local map = require(path)
	for i, ts in ipairs(map.tilesets) do
		ts.columns = ts.columns
			or math.floor((ts.imagewidth - ts.margin * 2 + ts.spacing) / (ts.tilewidth + ts.spacing))
		ts.spacing = ts.spacing or 0
		ts.margin = ts.margin or 0

		local img_path = resolvePath(ts.image)
		Batchm8.loadImage(img_path, img_path, "nearest")
		table.insert(sheetNames, img_path)
		if not pcall(Batchm8.getBatch, img_path) then
			sheets[{ ts.firstgid, ts.firstgid + ts.tilecount }] = Batchm8.newSheet(img_path, {
				frameWidth = ts.tilewidth,
				frameHeight = ts.tileheight,
				frameCount = ts.tilecount,
				batchSize = 4096,
			})
		end
	end
	local usedSprites = {}
	local layers = {}
	local otherLayer = {}
	for _, la in ipairs(map.layers) do
		if la.type == "tilelayer" then
			for _, chunk in ipairs(la.chunks) do
				for _, s in ipairs(chunk.data) do
					for key, sheet in pairs(sheets) do
						if s ~= 0 and usedSprites[s] == nil then
							if s >= key[1] and s <= key[2] then
								usedSprites[s] = sheet:newSprite((s - key[1]) + 1)
							end
						end
					end
				end
			end
			table.insert(layers, la)
		else
			table.insert(otherLayer, la)
		end
	end
	--
	local rmap = setmetatable({
		layers = layers,
		otherLayers = otherLayer,
		usedSprites = usedSprites,
		sheets = sheets,
		sheetNames = sheetNames,
		scale = scale,
		world = world,
		orientation = map.orientation,
		renderorder = map.renderorder,
		width = map.width,
		height = map.height,
		tilewidth = map.tilewidth,
		tileheight = map.tileheight,
		nextlayerid = map.nextlayerid,
		nextobjectid = map.nextobjectid,
		properties = map.properties,
	}, Map)
	rmap:_indexObjects()
	if world then
		rmap:buildColliders()
	end
	return rmap
end
return tiled
