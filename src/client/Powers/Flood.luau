--!native
--!optimize 2
-- Большое половодье: ультимейт речного дрейка на охоте. Только картинка: дождь, волна выше деревьев, удар, лёд.
-- Волна это живая сетка: каждый кадр её точки едут по загибающемуся гребню, а кожа воды бежит по ней вверх.
-- Брызги и пена посчитаны из сотен тысяч капель (models/src/fx/water_sim.py). Когда что происходит, решает trials/wolf/Scene.luau.
local AssetService = game:GetService("AssetService")

local Creature = require(script.Parent.Parent.Creature)
local Glow = require(script.Parent.Parent.Glow)
local Skin = require(script.Parent.Parent.Skin)

local up = Vector3.yAxis
local random, noise = math.random, math.noise
local WHITE = Color3.new(1, 1, 1)
local FOAM = Color3.fromRGB(236, 252, 255)
local ICE = Color3.fromRGB(150, 236, 255)
local AQUA = Color3.fromRGB(56, 214, 255)
local NIGHT = Color3.fromRGB(4, 20, 44)
local MIST = Color3.fromRGB(196, 228, 244)
local LAMP = Color3.fromRGB(150, 214, 255)

local Flood = {}

local skin: Content? = nil
local asked, done = false, false
function Flood.prepare()
	if asked then
		return
	end
	asked = true
	task.spawn(function()
		local sheets = string.split(Skin.fetch("FxWater"), "|")
		for index, name in { "splash", "surf" } do
			Glow.learn(name, Skin.fire(Creature.decode(sheets[index]), 1024, Skin.WATER), true)
		end
		skin = Skin.fire(Creature.decode(sheets[3]), 1024, Skin.WATER)
		while not Creature.pieces("FxFrost") do
			task.wait(0.1)
		end
		done = true
	end)
end
function Flood.ready(): boolean
	return done and Glow.ready()
end

local function around(angle: number, radius: number, height: number?): Vector3
	return Vector3.new(math.cos(angle) * radius, height or 0, math.sin(angle) * radius)
end

-- Капли: вылетают вдоль «вверх» места и падают.
local function drops(at: CFrame, count: number, size: number, speed: number, spread: number)
	Glow.spray("drop", at, {
		count = count,
		life = { 0.5, 1.3 },
		speed = { speed * 0.3, speed },
		size = { 0.55 * size, 0.45 * size, 0 },
		squash = { 1.3, 0.7, 0 },
		along = true,
		color = WHITE,
		bright = 1.5,
		thick = 0.6,
		spread = spread,
		drag = 0.9,
		pull = -up * 34,
		near = 1,
	})
end

-- Дождь вокруг места, пока идёт сценка.
function Flood.rain(place: () -> Vector3, seconds: number, going: () -> boolean)
	Glow.spray("needle", function()
		return if going() then CFrame.new(place() + up * 34) * CFrame.Angles(math.pi, 0, 0) else nil
	end, {
		rate = 260,
		seconds = seconds,
		life = { 0.5, 0.62 },
		speed = { 62, 78 },
		size = { 1.5, 1.5 },
		seen = { 0.5, 0.5 },
		squash = 2.4,
		along = true,
		color = ICE,
		bright = 1.2,
		thick = 0.4,
		area = Vector3.new(70, 1, 70),
	})
end

-- Дрейк зовёт воду: она стекается к лапам из травы и закручивается под ним. place: где он стоит.
function Flood.gather(place: () -> CFrame, size: number, seconds: number, going: () -> boolean)
	for layer = 1, 2 do
		Glow.quad("maelstrom", if layer == 1 then WHITE else ICE, seconds, function(t)
			if not going() then
				return nil, 0, 0, 0
			end
			local wide = (if layer == 1 then 15 else 9) * size * Glow.out(math.min(1, t * 2.2))
			return CFrame.new(place().Position + up * (0.15 + 0.1 * layer)) * CFrame.Angles(0, t * seconds * (1.6 + 1.5 * layer), 0), wide, wide, Glow.hold(t, 0.25, 0.25) * 0.9
		end, nil, { bright = 1.1, near = 0.6, thick = 0.8 })
	end
	for index = 1, 16 do -- ручьи бегут по земле внутрь
		local angle, far, late = index * 0.39 + random() * 0.3, (7 + random() * 6) * size, random() * 0.45 * seconds
		local time = seconds * 0.5
		Glow.tail(if index % 3 == 0 then "thread" else "stream", if index % 3 == 0 then FOAM else WHITE, time, 0.3, function(t)
			return place().Position + around(angle + t * 2.2, far * (1 - t ^ 1.4) + 0.8 * size, 0.35 * size + 1.8 * t ^ 3 * size), if going() then (if index % 3 == 0 then 0.4 else 1.1) * size * math.min(1, t * 5) else 0
		end, late, 1.5, 0.5)
	end
	Glow.spray("drop", function() -- капли отрываются от земли и летят вверх
		return if going() then place() else nil
	end, {
		rate = 90,
		seconds = seconds,
		life = { 0.5, 1 },
		speed = { 5 * size, 16 * size },
		size = { 0.1 * size, 0.42 * size, 0.1 * size },
		along = true,
		color = WHITE,
		bright = 1.5,
		spread = 4,
		area = Vector3.new(14, 0.3, 14) * size,
		shape = Enum.ParticleEmitterShape.Disc,
	})
	Glow.lamp(function()
		return if going() then place().Position + up * 2.5 * size else nil
	end, LAMP, 26 * size, 4, seconds, 0.6)
end

-- Рёв: из пасти расходятся кольца брызг и пар. mouth: где пасть и куда смотрит (вдоль -Z).
function Flood.roar(mouth: () -> CFrame, size: number, going: () -> boolean)
	for index = 1, 4 do
		Glow.quad("ring", if index % 2 == 0 then FOAM else AQUA, 0.5, function(t)
			if not going() then
				return nil, 0, 0, 0
			end
			local at = mouth()
			local wide = (1.5 + 10 * Glow.out(t)) * size
			return Glow.along(at.Position + at.LookVector * (1 + 7 * t) * size, at.LookVector), wide, wide, (1 - t) ^ 1.4
		end, (index - 1) * 0.11, { bright = 1.3, near = 1, thick = 0.3 })
	end
	Glow.spray("surf", function()
		return if going() then Glow.along(mouth().Position, mouth().LookVector) else nil
	end, {
		rate = 34,
		seconds = 0.45,
		life = { 0.4, 0.75 },
		speed = { 16 * size, 34 * size },
		size = { 0.8 * size, 2.6 * size, 4 * size },
		seen = { 0.9, 0.7, 0 },
		color = WHITE,
		spread = 14,
		drag = 2,
		spin = 40,
	})
end

-- Форма волны сбоку, в долях её высоты: вперёд и вверх. Первая только поднялась, вторая загнулась. Идут от подножия впереди через гребень назад.
local RISEN = { { 0.55, 0 }, { 0.33, 0.07 }, { 0.18, 0.22 }, { 0.09, 0.45 }, { 0.04, 0.68 }, { 0.01, 0.84 }, { -0.01, 0.93 }, { -0.05, 0.985 }, { -0.11, 1.01 }, { -0.2, 1 }, { -0.42, 0.86 }, { -0.75, 0.54 }, { -1.15, 0.2 }, { -1.55, 0 } }
local CURLED = { { 0.5, 0 }, { 0.2, 0.05 }, { 0, 0.19 }, { -0.08, 0.42 }, { -0.03, 0.68 }, { 0.14, 0.88 }, { 0.38, 0.93 }, { 0.66, 0.66 }, { 0.57, 0.92 }, { 0.26, 1.08 }, { -0.15, 0.98 }, { -0.6, 0.62 }, { -1.1, 0.22 }, { -1.5, 0 } }
local LIP = 8 -- кончик гребня
local ROWS, COLUMNS = 24, 32

local function bend(shape, at: number): (number, number) -- плавно между точками формы
	local index = math.min(at // 1, #shape - 1)
	local t = at - index
	local a, b, c, d = shape[math.max(1, index - 1)], shape[index], shape[index + 1], shape[math.min(#shape, index + 2)]
	local function mix(k: number): number
		return 0.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t ^ 3)
	end
	return mix(1), mix(2)
end
local risen, curled, tones, spans = {}, {}, {}, {} -- форма по рядам сетки, цвет ряда и сколько воды от подножия до него
for row = 1, ROWS do
	local at = 1 + (row - 1) / (ROWS - 1) * (#RISEN - 1)
	risen[row], curled[row] = { bend(RISEN, at) }, { bend(CURLED, at) }
	local lit = math.exp(-((at - LIP) / 2.6) ^ 2) -- у гребня вода тонкая и светится насквозь
	tones[row] = Color3.fromRGB(112, 146, 168):Lerp(WHITE, math.min(1, lit * 1.15))
	local last, was = risen[row - 1], curled[row - 1]
	spans[row] = if row == 1 then 0 else spans[row - 1] + (math.sqrt((risen[row][1] - last[1]) ^ 2 + (risen[row][2] - last[2]) ^ 2) + math.sqrt((curled[row][1] - was[1]) ^ 2 + (curled[row][2] - was[2]) ^ 2)) / 2
end

-- Сетка волны. wide: половина ширины, tall: наибольшая высота. Отвечает деталь и функцию, которая двигает точки.
local function weave(wide: number, tall: number): (MeshPart?, ((CFrame, number, number, number, (number, number) -> number) -> { Vector3 })?, (() -> ())?)
	local mesh = Skin.claim(function()
		return AssetService:CreateEditableMesh()
	end)
	if not mesh then
		return nil, nil, nil
	end
	local high = Vector3.new(wide * 1.1, tall * 1.6, tall * 2.4) -- живая сетка держится за середину детали, поэтому коробка ровная во все стороны
	local low = -high
	local points, flows, colors = {}, {}, {}
	for row = 1, ROWS do
		local color = mesh:AddColor(tones[row], 1)
		for column = 0, COLUMNS do
			local slot = (row - 1) * (COLUMNS + 1) + column + 1
			points[slot] = mesh:AddVertex(Vector3.new((column / COLUMNS * 2 - 1) * wide, 0, row * 0.01))
			flows[slot] = mesh:AddUV(Vector2.zero)
			colors[slot] = color
		end
	end
	local function face(a: number, b: number, c: number)
		local made = mesh:AddTriangle(points[a], points[b], points[c])
		mesh:SetFaceUVs(made, { flows[a], flows[b], flows[c] })
		mesh:SetFaceColors(made, { colors[a], colors[b], colors[c] })
	end
	for row = 1, ROWS - 1 do
		for column = 1, COLUMNS do
			local a = (row - 1) * (COLUMNS + 1) + column
			local b, c, d = a + 1, a + COLUMNS + 1, a + COLUMNS + 2
			face(a, c, b)
			face(b, c, d)
		end
	end
	for _, corner in { low, high } do -- две пылинки по углам: размер детали запоминается один раз, и волне нельзя из него вылезти
		mesh:AddTriangle(mesh:AddVertex(corner), mesh:AddVertex(corner * 0.999), mesh:AddVertex(corner * Vector3.new(0.999, 1, 1)))
	end
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Material = Enum.Material.SmoothPlastic
	part.DoubleSided = true
	part.Reflectance = 0.06
	if skin then
		part.TextureContent = skin
	end
	local began, seed = os.clock(), random() * 50

	-- at: середина волны на земле, вперёд вдоль -Z. rise: высота, curl: насколько загнута. Отвечает точки гребня в мире.
	local function move(at: CFrame, rise: number, curl: number, spread: number, ground: (number, number) -> number): { Vector3 }
		local now = os.clock() - began
		local lips = {}
		part.CFrame = at
		for column = 0, COLUMNS do
			local side = column / COLUMNS * 2 - 1
			local x = side * wide * spread
			local edge = math.max(0, 1 - math.abs(side) ^ 2.8) ^ 0.55
			local high_ = rise * edge * (1 + 0.16 * noise(side * 2.6, now * 0.7, seed))
			local fold = math.clamp(curl * (1.1 + 0.6 * noise(side * 2.1, now * 0.6, seed + 9)) - 0.22 * side * side, 0, 1)
			local back = rise * (0.5 * side * side + 0.16 * noise(side * 3, now * 0.5, seed + 4)) -- края отстают
			local torn = 0.10 * noise(side * 11, now * 1.6, seed + 2) + 0.05 * noise(side * 27, now * 2.4, seed + 3) -- гребень рваный
			local function floor(off: number): number -- земля под волной: впереди, посередине и сзади
				local foot = at * Vector3.new(x, 0, back - off * high_)
				return ground(foot.X, foot.Z) - at.Y
			end
			local ahead, under, behind = floor(0.5), floor(-0.4), floor(-1.5)
			for row = 1, ROWS do
				local slot = (row - 1) * (COLUMNS + 1) + column + 1
				local from, to = risen[row], curled[row]
				local z, y = from[1] + (to[1] - from[1]) * fold, from[2] + (to[2] - from[2]) * fold
				local near = math.exp(-((1 + (row - 1) / (ROWS - 1) * (#RISEN - 1) - LIP) / 1.1) ^ 2)
				local wave = 0.035 * noise(side * 7, spans[row] * 3 - now * 2.2, seed) * math.min(1, y * 3)
				z += wave - near * torn * 0.6
				y += near * torn + wave * 0.5
				local base = if z > -0.4 then under + (ahead - under) * math.min(1, (z + 0.4) / 0.9) else under + (behind - under) * math.min(1, (-0.4 - z) / 1.1)
				local spot = Vector3.new(x, base - 0.9 + y * high_, back - z * high_)
				mesh:SetPosition(points[slot], spot:Min(high):Max(low))
				mesh:SetUV(flows[slot], Vector2.new(x / (tall * 1.15), spans[row] * 0.85 - now * 0.95 + 0.06 * noise(side * 4, now, 3)))
				if near > 0.9 then
					lips[column + 1] = at * spot
				end
			end
		end
		return lips
	end
	return part, move, function()
		part:Destroy()
		mesh:Destroy()
	end
end

-- Волна. look(t) каждый кадр отвечает: середина на земле (вперёд вдоль -Z), высота, загиб от 0 до 1. Нет места: кончилась.
-- wide: половина ширины, tall: наибольшая высота, ground: высота земли в точке.
function Flood.wave(look: (number) -> (CFrame?, number, number), wide: number, tall: number, seconds: number, ground: (number, number) -> number)
	local part, move, clear = weave(wide, tall)
	local size = tall / 13
	local last: { Vector3 } = {}
	local place, rise, curl = look(0)
	if part and move then
		if place then
			last = move(place, rise, curl, 1, ground)
		end
		part.Parent = Glow.folder
	end
	Glow.each(seconds, function(t)
		place, rise, curl = look(t)
		if not place then
			return false
		end
		if move then
			last = move(place, rise, curl, 1, ground)
		end
		return nil
	end, nil, clear)

	local function crest(): CFrame? -- случайное место на гребне
		local at = place
		local spot = last[random(3, math.max(3, #last - 3))]
		if not at or not spot then
			return nil
		end
		return CFrame.new(spot) * at.Rotation
	end
	for index = 1, 10 do -- белая кромка по всему гребню
		Glow.beam("stream", WHITE, seconds, function(_, beam, first, second)
			local from, to = last[2 + (index - 1) * 3], last[math.min(COLUMNS, 2 + index * 3)]
			if not place or not from or not to then
				return false
			end
			first.WorldPosition, second.WorldPosition = from, to
			local thick = 2.3 * size * math.min(1, rise / tall)
			beam.Width0, beam.Width1 = thick * (if index == 1 then 0.2 else 1), thick * (if index == 10 then 0.2 else 1)
			beam.Transparency = NumberSequence.new(0.1)
			return nil
		end, nil, { face = true, bright = 1.2, thick = 0.9, near = 0.8, long = 8 * size, speed = 0.4 })
	end
	local every = 0
	Glow.each(seconds, function() -- пена срывается с гребня и падает перед волной
		every += 1
		if every % 2 == 1 or not place then
			return
		end
		for _ = 1, 2 do
			local at = crest()
			if at then
				local grow = (1.1 + random() * 1.5) * size * math.min(1, rise / tall + 0.2)
				Glow.spray("surf", at * CFrame.Angles(math.rad(-60 - 50 * curl), 0, 0), {
					count = 1,
					life = { 0.35, 0.65 },
					speed = { 2 * size, 9 * size },
					size = { grow * 0.7, grow * 1.3, grow * 1.7 },
					seen = { 1, 0.85, 0 },
					color = WHITE,
					bright = 1.1,
					thick = 0.9,
					spread = 30,
					drag = 1.5,
					lean = 40,
					pull = -up * 16,
					near = 1.5,
				})
			end
		end
		local at = crest()
		if at then
			drops(at * CFrame.Angles(math.rad(-20), 0, 0), 3, 1.1 * size, 22 * size, 45)
		end
	end)
	local function foot(): CFrame?
		return place and place * CFrame.new(0, 1.2 * size, -0.42 * rise)
	end
	Glow.spray("surf", foot, { -- бурун у подножия
		rate = 70,
		seconds = seconds,
		life = { 0.4, 0.75 },
		speed = { 2 * size, 7 * size },
		size = { 1.6 * size, 3.2 * size, 4.2 * size },
		seen = { 0.9, 0.8, 0 },
		color = WHITE,
		thick = 0.9,
		spread = 50,
		lean = 30,
		area = Vector3.new(wide * 1.7, 0.5, 2.5 * size),
		near = 1,
	})
	Glow.spray("smoke", foot, {
		rate = 26,
		seconds = seconds,
		life = { 0.7, 1.3 },
		speed = { 3 * size, 9 * size },
		size = { 2 * size, 5 * size, 7 * size },
		seen = { 0, 0.22, 0 },
		color = MIST,
		thick = 0.8,
		spread = 40,
		spin = 30,
		area = Vector3.new(wide * 1.8, 1, 3 * size),
	})
	Glow.lamp(function() -- свет изнутри загиба
		return place and place * Vector3.new(0, rise * 0.55, -rise * 0.6)
	end, LAMP, 60, 5, seconds, 0.25)
end

-- Ледяной взрыв: вода застыла на лету кристаллами. Потом они тают и уходят в землю.
local function freeze(at: CFrame, size: number, seconds: number, wait: number)
	local parts = Creature.pieces("FxFrost")
	if not parts then
		return
	end
	local info = Creature.data("FxFrost").meshes
	for _, part in parts do
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Material = Enum.Material.Glass
		part.Reflectance = 0.08
		part.PivotOffset = CFrame.new()
		part.Transparency = 1
		part.Parent = Glow.folder
	end
	Glow.each(seconds, function(t)
		local now = t * seconds
		local grow = 1 - math.exp(-now * 13) * math.cos(now * 16)
		local melt = math.clamp((now - seconds + 1.4) / 1.4, 0, 1)
		local wide = size * (0.7 + 0.3 * grow)
		local scale = Vector3.new(wide, size * grow * (1 - 0.75 * melt), wide)
		for index, part in parts do
			part.Size = Vector3.new(table.unpack(info[index].size)) * scale
			part.CFrame = at * CFrame.new(Vector3.new(table.unpack(info[index].center)) * scale)
			part.Transparency = math.max(0.06, melt)
		end
	end, wait, function()
		for _, part in parts do
			part:Destroy()
		end
	end)
end

-- Удар волны. at: куда, normal: наклон земли, way: откуда пришла, radius: докуда достаёт, ground: где земля в любой точке. soft: меньше вспышек.
function Flood.impact(at: Vector3, normal: Vector3, way: Vector3, radius: number, ground: (number, number) -> Vector3, soft: boolean)
	local size = radius / 13
	local side = way:Cross(normal).Unit
	local flat = CFrame.fromMatrix(at, side, normal)
	local turn = random() * 6
	Glow.blink(soft, Color3.fromRGB(206, 236, 255))
	Glow.quad("burst", WHITE, 0.3, function(t)
		local wide = 54 * size * (0.35 + 0.65 * Glow.out(t))
		return Glow.facing(at + up * 5 * size, turn), wide, wide, (1 - t) ^ 1.5
	end, nil, { bright = 1.9, near = 6 * size, thick = 0 })
	-- столбы воды: главный и шесть вокруг
	for index = 1, 15 do
		local wide = (if index == 1 then 30 elseif index < 7 then 19 + random() * 7 else 11 + random() * 6) * size
		local spot = at + (if index == 1 then Vector3.zero else around(turn + index * 2.4, (if index < 7 then 4.5 + random() * 3 else 9 + random() * 5) * size))
		Glow.spray("splash", CFrame.new(ground(spot.X, spot.Z) + up * wide * 0.44), {
			count = 1,
			life = { 0.95 + index * 0.03, 1 + index * 0.03 },
			speed = { 0, 0 },
			size = { wide, wide },
			seen = { 1, 1, 1, 0.7, 0 },
			color = WHITE,
			bright = 1.3,
			thick = 0.9,
			lean = 7,
			near = 2 + index * 0.5,
			wait = if index == 1 then nil else 0.014 * index,
		})
	end
	for index = 1, 20 do -- струи взлетают дугами и падают
		local push = around(index * 0.314 + random() * 0.3, (7 + random() * 15) * size, (24 + random() * 20) * size)
		local time, fall = 0.9 + random() * 0.5, 50 * size
		local wide = (1.3 + random() * 1.6) * size
		Glow.tail(if index % 3 == 0 then "thread" else "stream", if index % 3 == 0 then FOAM else WHITE, time, 0.3, function(t)
			local spent = t * time
			return at + push * spent - up * fall / 2 * spent * spent, wide * (1 - 0.5 * t)
		end, random() * 0.06, 1.7, 0.85)
	end
	Glow.spray("surf", CFrame.new(at + up * 2.5 * size), { -- корона пены низко над землёй
		count = 30,
		life = { 0.45, 0.9 },
		speed = { 20 * size, 58 * size },
		size = { 2.5 * size, 5.5 * size, 8 * size },
		seen = { 1, 0.9, 0 },
		color = WHITE,
		bright = 1.1,
		thick = 0.9,
		spread = 84,
		drag = 3,
		lean = 60,
	})
	Glow.spray("surf", Glow.along(at + up * 4 * size, way + up * 0.25), { -- остаток волны катится дальше
		count = 12,
		life = { 0.5, 0.9 },
		speed = { 20 * size, 58 * size },
		size = { 3 * size, 6.5 * size, 9 * size },
		seen = { 1, 0.85, 0 },
		color = WHITE,
		thick = 0.9,
		spread = 32,
		drag = 2.4,
		lean = 40,
		pull = -up * 9,
	})
	drops(CFrame.new(at + up), 130, 1.7 * size, 74 * size, 75)
	for index = 1, 2 do
		Glow.quad("ring", if index == 1 then FOAM else AQUA, 0.45 + 0.25 * index, function(t)
			local wide = radius * (2.3 + 0.7 * index) * Glow.out(t)
			return flat + normal * (0.3 + 0.2 * index), wide, wide, (1 - t) ^ 1.3
		end, (index - 1) * 0.05, { bright = 1.5, near = 1.5, thick = 0.3 })
	end
	for index = 1, 22 do -- водяная пыль расходится
		local angle = index * 0.286 + random() * 0.2
		Glow.spray("smoke", Glow.along(at + around(angle, 3 * size, 1.5 * size), around(angle, 1, 0.16)), {
			count = 1,
			life = { 1, 1.9 },
			speed = { 26 * size, 46 * size },
			size = { 3 * size, 8 * size, 12 * size },
			seen = { 0.1, 0.25, 0.12, 0 },
			color = MIST,
			thick = 0.85,
			spread = 5,
			drag = 2.5,
			spin = 30,
		})
	end
	-- вода разлилась: мокрая земля, по ней мороз
	Glow.quad("dot", NIGHT, 8, function(t)
		return flat + normal * 0.14, radius * 2.8, radius * 2.8, math.min(0.6, (1 - t) * 2)
	end, nil, { dark = true })
	for layer = 1, 2 do
		Glow.quad("crack", if layer == 1 then AQUA else FOAM, if layer == 1 then 6.5 else 3, function(t)
			local across = radius * 2.9 * Glow.out(math.min(1, t * (if layer == 1 then 20 else 9)))
			return flat * CFrame.Angles(0, turn, 0) + normal * (0.2 + 0.04 * layer), across, across, if layer == 1 then math.min(0.8, (1 - t) * 1.5) else (1 - t) ^ 1.5
		end, 0.3, { bright = if layer == 1 then 1.1 else 1.8, near = 0.4, thick = if layer == 1 then 0.8 else 0.3 })
	end
	freeze(CFrame.fromMatrix(at, side, normal), radius * 0.72, 3.4, 0.3)
	Glow.spray("ember", CFrame.new(at + up), { -- ледяная пыль оседает
		rate = 46,
		seconds = 4,
		life = { 1.2, 2.6 },
		speed = { 3 * size, 11 * size },
		size = { 0.34 * size, 0.26 * size, 0 },
		color = { FOAM, ICE, AQUA },
		bright = 2.2,
		spread = 40,
		drag = 0.8,
		pull = -up * 1.5,
		area = Vector3.new(radius * 1.6, 0.3, radius * 1.6),
		shape = Enum.ParticleEmitterShape.Disc,
		wait = 0.3,
	})
	Glow.lamp(at + up * 7 * size, LAMP, 60, 7, 1.2, 0.02)
	Glow.lamp(at + up * 3 * size, LAMP, 30 * size, 2, 5.5, 0.05)
end

return Flood
