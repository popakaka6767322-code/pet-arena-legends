-- Способности Речного дрейка: ледяные стрелы, гарпун, струя, водоворот и половодье с водяным драконом.
-- Движения к ним сделаны в Blender и лежат в Moves (Volley, Harpoon, Jet, Whirl, Flood), здесь только вода и лёд.
-- Показывает их в любой точке мира, берёт проба 1. Водоворот собран из множества неровных струй: редкие загнутые лучи запрещены.
local Creature = require(script.Parent.Parent.Creature)
local Glow = require(script.Parent.Parent.Glow)

local FOAM = Color3.fromRGB(236, 252, 255)
local ICE = Color3.fromRGB(150, 236, 255)
local AQUA = Color3.fromRGB(56, 214, 255)
local BLUE = Color3.fromRGB(24, 120, 255)
local DEEP = Color3.fromRGB(8, 44, 140)
local NIGHT = Color3.fromRGB(4, 20, 44) -- тёмная подложка, на ней вода видна и днём
local MIST = Color3.fromRGB(196, 228, 244)
local LAMP = Color3.fromRGB(70, 190, 255)
local WHITE = Color3.new(1, 1, 1) -- у водяных картинок свой цвет
local up = Vector3.yAxis
local random = math.random

local Drake = {}
Drake.COLD = Color3.fromRGB(90, 210, 255) -- таким цветом вспыхивает тело, в которое попала вода
Drake.DUSK = Color3.fromRGB(150, 196, 255)

type Where = () -> Vector3

local function around(angle: number, radius: number, height: number?): Vector3
	return Vector3.new(math.cos(angle) * radius, height or 0, math.sin(angle) * radius)
end
local function rightOf(way: Vector3): Vector3
	local side = way:Cross(up)
	return if side.Magnitude < 1e-3 then Vector3.xAxis else side.Unit
end

-- Капли разлетаются и падают.
local function drops(at: CFrame, count: number, size: number, speed: number, spread: number, wait: number?)
	Glow.spray("drop", at, {
		count = count,
		life = { 0.3, 0.75 },
		speed = { speed * 0.3, speed },
		size = { 0.5 * size, 0.42 * size, 0 },
		squash = { 1.3, 0.7, 0 },
		along = true,
		color = WHITE,
		bright = 1.7,
		thick = 0.5,
		spread = spread,
		drag = 1.2,
		pull = -up * 30,
		near = 1,
		wait = wait,
	})
end

-- Ледяная пыль: белые искры медленно гаснут в воздухе.
local function frost(at: Vector3, count: number, size: number, speed: number)
	Glow.spray("ember", CFrame.new(at), {
		count = count,
		life = { 0.4, 1.2 },
		speed = { speed * 0.2, speed },
		size = { 0.3 * size, 0.24 * size, 0 },
		color = { FOAM, ICE, AQUA },
		bright = 2.2,
		thick = 0.3,
		spread = 180,
		drag = 3.4,
		pull = -up * 3,
	})
end

local function mist(at: Vector3, count: number, size: number)
	Glow.spray("smoke", CFrame.new(at), {
		count = count,
		life = { 0.45, 0.95 },
		speed = { size, 5 * size },
		size = { 1.1 * size, 2.8 * size, 3.6 * size },
		seen = { 0, 0.3, 0 },
		color = MIST,
		spread = 180,
		drag = 2.4,
		spin = 40,
		thick = 0.8,
	})
end

local function shade(at: Vector3, wide: number, seconds: number, seen: number)
	local turn = random() * 6
	Glow.quad("smoke", NIGHT, seconds, function(t)
		local across = wide * (0.7 + 0.3 * Glow.out(t))
		return Glow.facing(at, turn), across, across, seen * Glow.hold(t, 0.1, 0.7)
	end, nil, { dark = true })
end

-- Попадание: белая вспышка, осколки льда во все стороны, брызги и морозный пар.
function Drake.splash(at: Vector3, size: number, way: Vector3)
	local turn = random() * 6
	shade(at, 8 * size, 0.45, 0.55)
	Glow.quad("dot", BLUE, 0.3, function(t)
		local wide = 7 * size * (0.7 + 0.3 * t)
		return Glow.facing(at), wide, wide, 0.7 * (1 - t) ^ 1.5
	end, nil, { near = 2 })
	Glow.quad("burst", FOAM, 0.2, function(t)
		local wide = 5.6 * size * (0.45 + 0.55 * Glow.out(t))
		return Glow.facing(at, turn), wide, wide, 1 - t * t
	end, nil, { bright = 1.5, near = 3, thick = 0.2 })
	Glow.quad("star", FOAM, 0.26, function(t)
		local wide = 7 * size * (1 - t * 0.7)
		return Glow.facing(at, 0.6 + t * 0.3), wide, wide, 1 - t
	end, nil, { bright = 1.8, near = 3.5, thick = 0 })
	Glow.quad("ring", AQUA, 0.34, function(t)
		local wide = 6.5 * size * Glow.out(t)
		return Glow.along(at, way), wide, wide, (1 - t) ^ 1.3
	end, 0.02, { bright = 1.2 })
	for index = 1, 9 do -- осколки: прямые, разной длины
		local angle = turn + index * 0.7 + random() * 0.4
		local long = (1.1 + random() * 1.5) * size
		Glow.quad("shard", WHITE, 0.3 + random() * 0.16, function(t)
			local out = (0.8 + 2.6 * Glow.out(t)) * size
			local grow = math.min(1, t * 8) * (1 - t) ^ 0.7
			return Glow.facing(at, angle) * CFrame.new(0, 0, -out), long * 0.42 * grow, long * grow, 1
		end, nil, { bright = 1.5, near = 3.2, thick = 0.7 })
	end
	drops(Glow.along(at, way + up * 0.5), 14, size, 26 * size, 60)
	frost(at, 12, size, 20 * size)
	mist(at, 4, 0.9 * size)
	Glow.lamp(at, LAMP, 16 * size, 4, 0.35)
end

-- Вода достала тело. Бывает по несколько раз в секунду, поэтому скромно.
function Drake.chill(at: Vector3, size: number)
	local turn = random() * 6
	Glow.quad("burst", ICE, 0.2, function(t)
		local wide = 4 * size * (0.4 + 0.6 * Glow.out(t))
		return Glow.facing(at, turn), wide, wide, 1 - t
	end, nil, { bright = 1.3, near = 2.5, thick = 0.4 })
	drops(CFrame.new(at), 5, size, 15 * size, 120)
	frost(at, 5, size, 13 * size)
end

-- Выстрел: вспышка у пасти, от неё вперёд уходят кольца брызг. strong: третья стрела и гарпун.
function Drake.spit(at: Vector3, way: Vector3, size: number, strong: boolean?)
	local grow = if strong then 1.5 else 1
	Glow.quad("star", FOAM, 0.18 * grow, function(t)
		local wide = 5 * size * grow * (1 - t * 0.6)
		return Glow.facing(at, 0.3 + t * 0.4), wide, wide, 1 - t
	end, nil, { bright = 1.9, near = 3, thick = 0 })
	Glow.quad("dot", AQUA, 0.2, function(t)
		local wide = 4.4 * size * grow
		return Glow.facing(at), wide, wide, 0.85 * (1 - t)
	end, nil, { near = 2.5 })
	for index = 1, if strong then 3 else 1 do
		Glow.quad("ring", if index == 2 then FOAM else AQUA, 0.26, function(t)
			local wide = (1.4 + (3.4 + index) * Glow.out(t)) * size
			return Glow.along(at + way * (index * 1.7 - 1) * size, way), wide, wide, (1 - t) ^ 1.2
		end, (index - 1) * 0.035, { bright = 1.3, near = 2 })
	end
	drops(Glow.along(at, way), if strong then 16 else 7, size, 24 * size * grow, 34)
	if strong then
		Glow.quad("burst", FOAM, 0.2, function(t)
			local wide = 7.5 * size * (0.4 + 0.6 * Glow.out(t))
			return Glow.facing(at, 1), wide, wide, 1 - t
		end, nil, { bright = 1.5, near = 3, thick = 0.2 })
		frost(at, 18, size, 24 * size)
		mist(at, 6, size)
	end
	Glow.lamp(at, LAMP, 13 * size * grow, 4, 0.25)
end

-- Ледяная стрела летит, пока where отвечает, где она. way: куда летит, far: сколько секунд может лететь.
-- strong: вокруг неё вьются две струи. Гарпун: та же стрела, но вдвое длиннее, и за ней остаётся морозная черта.
function Drake.arrow(where: () -> Vector3?, way: Vector3, size: number, far: number, strong: boolean?, harpoon: boolean?)
	local began = where()
	if not began then
		return
	end
	local last: Vector3 = began
	local function go(): Vector3
		last = where() or last
		return last
	end
	local long = (if harpoon then 8.5 elseif strong then 4.6 else 3.2) * size
	local wide = (if harpoon then 2 elseif strong then 1.5 else 1.05) * size
	for layer = 1, 2 do -- сияние и само остриё
		Glow.beam("shard", if layer == 1 then AQUA else WHITE, far, function(t, beam, first, second)
			local at = where()
			if not at then
				return false
			end
			local grow = math.min(1, 0.3 + t * far * 9) * (if layer == 1 then 1.35 else 1)
			first.WorldPosition, second.WorldPosition = at + way * long * 0.5 * grow, at - way * long * 0.5 * grow
			beam.Width0, beam.Width1 = wide * grow, wide * grow
			beam.Transparency = NumberSequence.new(if layer == 1 then 0.5 else 0)
			return nil
		end, nil, { face = true, bright = if layer == 1 then 1.2 else 1.9, thick = if layer == 1 then 0.2 else 0.75, near = 1 + layer * 0.1 })
	end
	Glow.quad("dot", BLUE, far, function()
		local at = where()
		return at and Glow.facing(at), wide * 3.2, wide * 3.2, 0.75
	end, nil, { near = 0.5 })
	Glow.tail("thread", FOAM, far, if harpoon then 0.3 else 0.13, function()
		return go() - way * long * 0.4, wide * 0.7
	end, nil, 2, 0.2)
	Glow.tail("stream", WHITE, far, if harpoon then 0.34 else 0.2, function()
		return go() - way * long * 0.3, wide * 1.25
	end, nil, 1.3, 0.5)
	local side = rightOf(way)
	for index = 1, if strong or harpoon then 2 else 0 do
		Glow.tail("thread", if index == 1 then ICE else AQUA, far, 0.24, function(t)
			local angle = t * far * 26 + index * math.pi
			return go() + (side * math.cos(angle) + up * math.sin(angle)) * wide * 0.95, wide * 0.42
		end, nil, 1.9, 0.3)
	end
	Glow.spray("drop", function()
		local at = where()
		return at and Glow.along(at, -way)
	end, {
		rate = if harpoon then 90 elseif strong then 55 else 34,
		seconds = far,
		life = { 0.25, 0.55 },
		speed = { 2 * size, 8 * size },
		size = { 0.42 * size, 0.3 * size, 0 },
		along = true,
		color = WHITE,
		bright = 1.6,
		spread = 50,
		pull = -up * 20,
	})
	if harpoon then
		local start = last
		Glow.beam("needle", ICE, far + 0.5, function(t, beam, first, second) -- морозная черта от пасти до острия
			local time = t * (far + 0.5)
			first.WorldPosition, second.WorldPosition = go(), start
			local age = math.max(0, time - 0.16) / (far + 0.34)
			local thick = 1.5 * size * (1 - age) ^ 2
			beam.Width0, beam.Width1 = thick, thick * 0.6
			beam.Transparency = NumberSequence.new(0.1 + 0.9 * age, 0.35 + 0.65 * age)
		end, nil, { face = true, bright = 1.8, thick = 0.2, near = 0.6 })
		Glow.spray("ember", function()
			return where() and CFrame.new(last)
		end, {
			rate = 150,
			seconds = far,
			life = { 0.4, 1 },
			speed = { size, 4 * size },
			size = { 0.34 * size, 0.26 * size, 0 },
			color = { FOAM, ICE, AQUA },
			bright = 2,
			spread = 180,
			drag = 2,
		})
	end
	Glow.lamp(where, LAMP, (if harpoon then 18 else 11) * size, 3.5, far, 0.05)
end

-- Замах гарпуна: свет бежит по спине, от передних лап к пасти вьются две струи, перед пастью растёт ледяное остриё.
-- spot отвечает, где сейчас кость, mouth: где пасть и куда смотрит (вдоль -Z), nil: замах сорвался.
local SPINE = { "Tail3", "Tail1", "Hips", "Spine", "Chest", "Neck", "Head" }
function Drake.charge(spot: (string) -> Vector3, mouth: () -> CFrame?, size: number, seconds: number)
	local last = mouth() or CFrame.new()
	local function here(): CFrame
		last = mouth() or last
		return last
	end
	for layer = 1, 2 do
		Glow.tail("thread", if layer == 1 then AQUA else FOAM, seconds * 0.72, 0.2, function(t)
			local at = 1 + t * (#SPINE - 1.001)
			local index = at // 1
			return spot(SPINE[index]):Lerp(spot(SPINE[index + 1]), at - index) + up * 0.75 * size, (if layer == 1 then 2.4 else 0.9) * size
		end, nil, 2, if layer == 1 then 0.5 else 0.1)
	end
	for side = -1, 1, 2 do
		for layer = 1, 2 do
			Glow.tail(if layer == 1 then "stream" else "thread", if layer == 1 then WHITE else FOAM, seconds * 0.8, 0.26, function(t)
				local at = here()
				local paw, goal = spot(if side < 0 then "FPawL" else "FPawR"), at * Vector3.new(0, 0, -1.2 * size)
				local bow = (paw + goal) / 2 + at.RightVector * side * 3.6 * size + up * 1.6 * size
				local rise = t * t * (3 - 2 * t)
				return paw:Lerp(bow, rise):Lerp(bow:Lerp(goal, rise), rise), (if layer == 1 then 1.5 else 0.45) * size * (1 - 0.4 * t)
			end, seconds * 0.12, if layer == 1 then 1.4 else 2, 0.4)
		end
	end
	for index = 1, 3 do -- вода стягивается к пасти
		Glow.quad("ring", if index == 2 then FOAM else AQUA, seconds * 0.36, function(t)
			local wide = (5.4 * (1 - t) ^ 1.5 + 0.6) * size
			return Glow.along((here() * CFrame.new(0, 0, -1.2 * size)).Position, here().LookVector), wide, wide, t ^ 0.6
		end, seconds * (0.2 + index * 0.14), { bright = 1.3, near = 2 })
	end
	for layer = 1, 2 do
		Glow.beam("shard", if layer == 1 then AQUA else WHITE, seconds * 0.7, function(t, beam, first, second)
			local at = mouth()
			if not at then
				return false
			end
			local grow = Glow.out(t) * (if layer == 1 then 1.35 else 1)
			local shake = 1 + 0.06 * math.sin(t * 60)
			first.WorldPosition, second.WorldPosition = at * Vector3.new(0, 0, -(1 + 4.6 * grow) * size), at * Vector3.new(0, 0, -0.4 * size)
			beam.Width0, beam.Width1 = 1.7 * size * grow * shake, 1.7 * size * grow * shake
			beam.Transparency = NumberSequence.new(1 - math.min(1, t * 4) * (if layer == 1 then 0.5 else 1))
			return nil
		end, seconds * 0.3, { face = true, bright = if layer == 1 then 1.1 else 1.8, thick = if layer == 1 then 0.2 else 0.75, near = 2 + layer * 0.1 })
	end
	Glow.quad("star", FOAM, seconds, function(t)
		local wide = 4 * size * t ^ 2
		return Glow.facing((here() * CFrame.new(0, 0, -size)).Position, 0.4 + t), wide, wide, t
	end, nil, { bright = 1.6, near = 2.6, thick = 0 })
	Glow.lamp(function()
		return here().Position
	end, LAMP, 15 * size, 3.5, seconds, 0.5)
end

-- Ледяная струя: белая жила, вокруг неё бегущая вода и две вьющиеся струи, впереди брызги и морозный пар.
-- mouth: где пасть и куда смотрит (вдоль -Z), nil: струя кончилась раньше. fan: на сколько градусов вода расходится в стороны.
function Drake.breath(mouth: () -> CFrame?, reach: number, seconds: number, size: number, fan: number?)
	local side = fan or 9
	local function ahead(): CFrame?
		local at = mouth()
		return at and at * CFrame.Angles(-math.pi / 2, 0, 0)
	end
	Glow.spray("drop", ahead, {
		rate = 80 + 2 * side,
		seconds = seconds,
		life = { 0.22, 0.42 },
		speed = { reach * 1.9, reach * 3.2 },
		size = { 0.5 * size, 0.95 * size, 0.3 * size },
		seen = { 1, 0.95, 0 },
		squash = 1.5,
		color = { ICE, AQUA, AQUA },
		bright = 1.15,
		thick = 0.75,
		spread = side,
		along = true,
		pull = -up * 14,
		near = 1,
	})
	Glow.spray("shard", ahead, { -- льдинки
		rate = 30 + side,
		seconds = seconds,
		life = { 0.25, 0.45 },
		speed = { reach * 1.5, reach * 2.6 },
		size = { 0.5 * size, 1.25 * size, 0.5 * size },
		squash = 0.7,
		color = WHITE,
		bright = 1.15,
		spread = side * 0.9,
		along = true,
		near = 1.2,
		thick = 0.7,
	})
	Glow.spray("smoke", ahead, {
		rate = 26,
		seconds = seconds,
		life = { 0.35, 0.7 },
		speed = { reach * 0.9, reach * 1.7 },
		size = { 0.6 * size, 2.6 * size, 4 * size },
		seen = { 0, 0.34, 0 },
		color = MIST,
		spread = side * 0.8,
		drag = 1.4,
		spin = 60,
		thick = 0.7,
	})
	Glow.spray("ember", ahead, {
		rate = 60,
		seconds = seconds,
		life = { 0.5, 1.2 },
		speed = { reach * 0.6, reach * 2.4 },
		size = { 0.28 * size, 0.22 * size, 0 },
		color = { FOAM, ICE, AQUA },
		bright = 2,
		spread = side,
		drag = 3,
		pull = -up * 2,
	})
	-- жила живёт чуть дольше: отрывается от пасти и сужается
	local rest = 0.25
	local last = mouth() or CFrame.new()
	for layer = 1, 3 do
		Glow.beam(if layer == 3 then "needle" else "stream", ({ BLUE, AQUA, FOAM })[layer], seconds + rest, function(t, beam, first, second)
			local time = t * (seconds + rest)
			local at = if time < seconds then mouth() else nil
			if at then
				last = at
			elseif time < seconds then
				return false
			end
			local close = math.clamp((seconds + rest - time) / rest, 0, 1) -- 1, пока бьёт
			local long = reach * math.min(1, time * 7) * (if layer == 3 then 0.8 else 1)
			first.WorldPosition, second.WorldPosition = last * Vector3.new(0, 0, -long * 0.6 * (1 - close)), last * Vector3.new(0, 0, -long)
			local shake = 1 + 0.1 * math.sin(time * 43 + layer) + 0.08 * math.sin(time * 79)
			local wide = ({ 3, 1.9, 0.9 })[layer] * size * shake * (close ^ 2 * 0.97 + 0.03)
			beam.Width0, beam.Width1 = wide * (if layer == 3 then 1 else 0.35), wide * (if layer == 3 then 1 else 1.75)
			beam.Transparency = Glow.window(-0.1, 1.02, if layer == 3 then 0.1 else 0.28, math.min(1, close * 4) * (if layer == 1 then 0.7 else 1))
			return nil
		end, nil, { face = true, bright = ({ 1.3, 1.3, 1.7 })[layer], thick = ({ 0.85, 0.75, 0.3 })[layer], near = layer * 0.2, segments = 10, long = if layer == 3 then nil else 9 * size, speed = 8 })
	end
	for index = 1, 2 do -- струи обвивают поток, каждая убегает вперёд и начинается снова
		local lap = 0.3
		for turn = 0, (seconds - lap) // lap do
			Glow.tail("thread", if index == 1 then FOAM else ICE, lap, 0.16, function(t)
				local at = mouth() or last
				local angle = t * 9 + index * math.pi + turn
				local out = (0.3 + 1.5 * t) * size
				return at * Vector3.new(math.cos(angle) * out, math.sin(angle) * out, -reach * t), (0.35 + 0.5 * t) * size
			end, turn * lap, 1.9, 0.3)
		end
	end
	Glow.quad("star", FOAM, seconds, function(t)
		local wide = (2.8 + 0.6 * math.sin(t * seconds * 55)) * size * Glow.hold(t, 0.08, 0.15)
		return Glow.facing((mouth() or last).Position, 0.4), wide, wide, 1
	end, nil, { bright = 1.7, near = 3 })
	Glow.quad("dot", BLUE, seconds + rest, function(t) -- мокрый отсвет на земле
		local at = mouth() or last
		local flat = Vector3.new(at.LookVector.X, 0, at.LookVector.Z).Unit
		local ground = at.Position + flat * reach * 0.55 - up * (1.3 * size)
		return CFrame.lookAt(ground, ground + flat), 7 * size, reach * 1.5, 0.5 * Glow.hold(t, 0.1, 0.3)
	end, nil, { near = 0.5 })
	Glow.lamp(function()
		return (mouth() or last) * Vector3.new(0, 0.5, -reach * 0.45)
	end, LAMP, 16 + reach, 4, seconds + rest)
end

-- Лапа зачерпывает воду: за ней тянется струя.
function Drake.scoop(paw: Where, size: number, seconds: number)
	for layer = 1, 2 do
		Glow.tail(if layer == 1 then "stream" else "thread", if layer == 1 then WHITE else FOAM, seconds, 0.3, function(t)
			return paw(), (if layer == 1 then 2 else 0.6) * size * math.min(1, t * 3)
		end, nil, if layer == 1 then 1.5 else 2, 0.4)
	end
	Glow.spray("drop", function()
		return CFrame.new(paw())
	end, {
		rate = 70,
		seconds = seconds,
		life = { 0.25, 0.5 },
		speed = { 3 * size, 9 * size },
		size = { 0.45 * size, 0 },
		along = true,
		color = WHITE,
		bright = 1.6,
		spread = 80,
		pull = -up * 24,
	})
end

-- Водоворот. place каждый кадр отвечает, где середина и какой радиус; nil: кончился. from: откуда лапа бросила воду.
-- ground: высота земли в точке, по ней воронка ложится на склон.
function Drake.whirlpool(place: () -> (Vector3?, number?), seconds: number, ground: (number, number) -> number, from: Vector3?)
	local first, wide = place()
	if not first or not wide then
		return
	end
	local size = wide / 6
	local reach = wide * 0.9
	local slope = Vector3.new(
		ground(first.X - reach, first.Z) - ground(first.X + reach, first.Z),
		2 * reach,
		ground(first.X, first.Z - reach) - ground(first.X, first.Z + reach)
	).Unit
	local tilt = CFrame.fromMatrix(Vector3.zero, slope:Cross(Vector3.zAxis).Unit, slope)
	local lift = 0 -- насколько бугор торчит из наклонного круга
	for index = 0, 15 do
		local spot = first + tilt * around(index * math.pi / 4, if index < 8 then reach else reach * 0.5)
		lift = math.max(lift, ground(spot.X, spot.Z) - spot.Y)
	end
	lift = math.min(lift, 1.5 * size)
	local function bed(height: number): CFrame? -- плоскость воды, height: насколько выше земли
		local at = place()
		return at and tilt + at + slope * (lift + height)
	end
	local function grow(t: number): number
		return math.min(1, t * seconds * 4, (1 - t) * seconds * 3)
	end
	if from then -- струя из-под лапы долетает до места
		Glow.tail("stream", WHITE, 0.2, 0.22, function(t)
			return from:Lerp(first, t) + up * 2.5 * size * math.sin(t * math.pi), 2 * size
		end, nil, 1.5)
	end
	Glow.quad("dot", NIGHT, seconds, function(t) -- тёмная глубина
		local across = wide * 2.7 * Glow.out(grow(t))
		return bed(0.15), across, across, 0.9 * grow(t)
	end, nil, { dark = true, near = 0.6 })
	for layer = 1, 3 do -- вода: к середине быстрее, края выше
		Glow.quad("maelstrom", ({ BLUE, WHITE, FOAM })[layer], seconds, function(t)
			local at = bed(({ 0.55, 0.4, 0.3 })[layer])
			local across = wide * ({ 2.5, 2.05, 1.25 })[layer] * Glow.out(grow(t))
			return at and at * CFrame.Angles(0, t * seconds * ({ 1.9, 3.1, 5.2 })[layer] + layer * 2, 0), across, across, grow(t) * ({ 0.85, 0.85, 0.6 })[layer]
		end, nil, { bright = ({ 0.9, 0.9, 1.1 })[layer], thick = ({ 0.95, 0.9, 0.4 })[layer], near = 0.8 + layer * 0.2 })
	end
	-- пена: много коротких рваных полос, каждая на своём круге, своей длины, и все сползают к середине
	local every = 0.07
	for index = 0, (seconds - 0.7) // every do
		local begin, life = random() * 6.3, 0.55 + random() * 0.4
		local radius, long = wide * (0.45 + random() * 0.6), 0.35 + random() * 0.8
		local thick, white = (0.35 + random() * 0.7) * size, random() < 0.5
		Glow.arc("stream", if white then FOAM else WHITE, life, function(t)
			local now = radius * (1 - 0.45 * t)
			local angle = begin - t * life * (2.6 + 5 * (1 - now / wide / 1.1))
			return bed(0.35 + 0.9 * now / wide * size) or tilt + first, now, angle, angle + long, thick, Glow.window(0, 1, 0.35, 0.8 * Glow.hold(t, 0.2, 0.45))
		end, index * every, { segments = 10, bright = 1.2, thick = 0.7, near = 1.6, long = 5 * size, speed = 1 })
	end
	local beat = 0.35 -- столько между ударами воды, см. Hunt.heroes
	for index = 0, (seconds - 0.3) // beat do
		Glow.quad("ring", if index % 2 == 0 then ICE else AQUA, 0.45, function(t)
			local at = bed(0.5)
			local across = wide * 2.3 * (1 - Glow.out(t) * 0.85)
			return at and at * CFrame.Angles(0, index * 2, 0), across, across, math.min(1, t * 4) * (1 - t)
		end, index * beat, { bright = 1.2, near = 1.4 })
	end
	local function base(): CFrame?
		return bed(0.4)
	end
	Glow.spray("drop", base, { -- брызги по краю
		rate = 60,
		seconds = seconds - 0.2,
		life = { 0.3, 0.6 },
		speed = { 4 * size, 11 * size },
		size = { 0.26 * size, 0.22 * size, 0 },
		along = true,
		squash = 0.5,
		color = WHITE,
		bright = 1.6,
		spread = 24,
		pull = -up * 26,
		area = Vector3.new(wide * 2, 0.3, wide * 2),
		shape = Enum.ParticleEmitterShape.Disc,
		rim = true,
	})
	Glow.spray("smoke", base, {
		rate = 14,
		seconds = seconds - 0.4,
		life = { 0.7, 1.2 },
		speed = { size, 3.5 * size },
		size = { 1.6 * size, 3.6 * size, 4.6 * size },
		seen = { 0, 0.2, 0 },
		color = MIST,
		spread = 20,
		spin = 50,
		area = Vector3.new(wide * 2, 0.3, wide * 2),
		shape = Enum.ParticleEmitterShape.Disc,
		thick = 0.7,
	})
	Glow.lamp(function()
		local at = place()
		return at and at + up * 2.5 * size
	end, LAMP, wide * 2.4, 1.6, seconds, 0.12)
	task.delay(seconds - 0.12, function() -- схлопнулся в одну каплю
		local at = first
		drops(CFrame.new(at + up), 26, 1.2 * size, 26 * size, 28)
		Glow.quad("ring", FOAM, 0.4, function(t)
			local across = wide * 1.9 * Glow.out(t)
			return tilt + at + slope * (lift + 0.5), across, across, (1 - t) ^ 1.3
		end, nil, { bright = 1.3, near = 1.4 })
		mist(at + up * size, 6, 1.1 * size)
	end)
end

-- Водяной дракон: голова на длинной шее, ноль у затылка. look отвечает: место (морда вдоль -Z), размер, видимость; нет места: пропала.
local HEAD = "FxDrake"
Creature.warm(HEAD)
local function spirit(seconds: number, look: (number) -> (CFrame?, number, number), wait: number?)
	local parts = Creature.pieces(HEAD)
	if not parts then -- ещё не собрана: волна обойдётся без неё
		return
	end
	local meshes = Creature.data(HEAD).meshes
	for index, part in parts do
		part.Material = Enum.Material.Neon
		part.Color = if meshes[index].glow then Color3.fromRGB(120, 220, 250) else Color3.fromRGB(44, 150, 226)
		part.CastShadow, part.Transparency = false, 1
		part.Parent = Glow.folder
	end
	Glow.each(seconds, function(t)
		local at, size, seen = look(t)
		if not at then
			return false
		end
		for index, part in parts do
			local mesh = meshes[index]
			part.Size = Vector3.new(table.unpack(mesh.size)) * size
			part.PivotOffset = CFrame.new()
			part.CFrame = at * CFrame.new(Vector3.new(table.unpack(mesh.center)) * size)
			part.Transparency = 1 - seen * (if mesh.glow then 0.9 else 0.68)
		end
		return nil
	end, wait, function()
		for _, part in parts do
			part:Destroy()
		end
	end)
end

-- Половодье, замах: вода поднимается с земли по бокам и собирается над дрейком в голову дракона. body: где он стоит, tall: его рост.
function Drake.rise(body: () -> CFrame, tall: number, size: number, seconds: number)
	for index = 1, 8 do -- струи разной высоты, по четыре с боков
		local side = if index % 2 == 0 then 1 else -1
		local back, out = (index * 0.9 - 4) * size, (2.4 + random() * 2.2) * size
		Glow.tail(if index % 3 == 0 then "thread" else "stream", if index % 3 == 0 then FOAM else WHITE, seconds * (0.62 + random() * 0.2), 0.26, function(t)
			local goal = Vector3.new(0, tall * 1.25, -1.5 * size)
			local low = Vector3.new(side * out, 0.2, back)
			local high = Vector3.new(side * out * 1.25, tall * 1.1, back * 0.4)
			return body() * low:Lerp(high, t):Lerp(high:Lerp(goal, t), t), (if index % 3 == 0 then 0.5 else 1.3) * size * (1 - 0.3 * t)
		end, random() * 0.1, if index % 3 == 0 then 2 else 1.4, 0.4)
	end
	Glow.quad("maelstrom", WHITE, seconds + 0.25, function(t)
		local wide = 10 * size * Glow.out(math.min(1, t * 2.5))
		return CFrame.new(body().Position + up * 0.3) * CFrame.Angles(0, t * 3, 0), wide, wide, Glow.hold(t, 0.2, 0.35)
	end, nil, { bright = 1.2, near = 1 })
	Glow.spray("drop", body, {
		rate = 130,
		seconds = seconds,
		life = { 0.35, 0.6 },
		speed = { 8 * size, 20 * size },
		size = { 0.25 * size, 0.5 * size, 0.2 * size },
		along = true,
		color = WHITE,
		bright = 1.6,
		spread = 8,
		area = Vector3.new(8 * size, 0.3, 8 * size),
		shape = Enum.ParticleEmitterShape.Disc,
	})
	for index = 1, 3 do
		Glow.quad("ring", if index == 2 then FOAM else AQUA, 0.3, function(t)
			local wide = (1 + 11 * (1 - Glow.out(t))) * size
			return CFrame.new(body().Position + up * (0.4 + tall * 0.35 * index * t)), wide, wide, t * (1 - t) * 3
		end, seconds * 0.2 * index, { bright = 1.2, near = 1.5 })
	end
	Glow.lamp(function()
		return body().Position + up * tall * 1.2
	end, LAMP, 24 * size, 4.5, seconds + 0.2, 0.5)
end

-- Половодье: волна с двумя ледяными гребнями по краям несёт голову дракона, та смотрит на врага и тает на полпути.
-- where отвечает, где середина волны на земле, nil: докатилась. ground: высота земли в точке. radius: половина ширины.
function Drake.flood(where: () -> Vector3?, way: Vector3, radius: number, far: number, ground: (number, number) -> number)
	local start = where()
	if not start then
		return
	end
	local last: Vector3 = start
	local size = radius / 6
	local side = rightOf(way)
	local function swell(t: number): number -- волна встаёт с перехлёстом и оседает в конце пути
		local time = t * far
		return math.min(1, time * 6) * (1 + 0.25 * math.exp(-time * 5)) * math.min(1, (1 - t) * far * 4 + 0.15)
	end
	local function at(off: number, back: number): Vector3 -- точка на земле: вбок и назад от середины волны
		local spot = last + side * off - way * back
		return Vector3.new(spot.X, ground(spot.X, spot.Z), spot.Z)
	end
	Glow.each(far + 0.1, function()
		last = where() or last
	end)
	for hand = -1, 1, 2 do
		for layer = 1, 3 do -- стена воды: у краёв выше, посередине ниже, чтобы видеть добычу
			Glow.beam("crest", ({ BLUE, WHITE, ICE })[layer], far, function(t, beam, first, second)
				if not where() then
					return false
				end
				local rise = swell(t) * ({ 1, 0.82, 0.55 })[layer] * (1 + 0.05 * math.sin(t * far * 17 + layer * 2 + hand))
				local outer, inner = radius * 1.12 * rise, radius * 0.62 * rise
				local back = (layer - 2) * 0.7 * size
				first.WorldCFrame = CFrame.fromMatrix(at(hand * radius, radius * 0.5 + back) + up * (outer / 2 - 0.3), (way * 0.55 - side * hand).Unit, up)
				second.WorldCFrame = CFrame.fromMatrix(at(0, back) + up * (inner / 2 - 0.3), -side * hand, up)
				beam.CurveSize0, beam.CurveSize1 = radius * 0.36, radius * 0.36
				beam.Width0, beam.Width1 = outer, inner
				beam.Transparency = NumberSequence.new(1 - ({ 0.8, 0.9, 1 })[layer] * math.min(1, rise * 2))
				return nil
			end, nil, { segments = 12, bright = ({ 1, 1.3, 1.4 })[layer], thick = ({ 0.75, 0.6, 0.35 })[layer], near = layer * 0.3, long = radius * ({ 1.3, 1, 0.8 })[layer], speed = ({ 0.25, 0.5, 0.9 })[layer] })
		end
		for index = 1, 5 do -- гребень по краю: льдины веером, как плавник на хвосте
			local lean = -hand * math.rad(4 + index * 15 + random() * 6)
			local long = radius * (1.25 - 0.14 * index + random() * 0.12)
			Glow.quad("shard", if index % 2 == 0 then WHITE else ICE, far, function(t)
				if not where() then
					return nil, 0, 0, 0
				end
				local tall = long * swell(t)
				local foot = at(hand * radius * (0.8 + index * 0.05), radius * 0.42)
				return Glow.facing(foot, lean) * CFrame.new(0, 0, -tall * 0.42), tall * 0.3, tall, 0.9
			end, index * 0.015, { bright = 1.3, near = 1.2 + index * 0.05, thick = 0.65 })
		end
	end
	local turned = if random() < 0.5 then 1 else -1
	spirit(math.min(far, 0.95), function(t) -- дракон встаёт из волны вполоборота и поворачивается к врагу
		local time = t * math.min(far, 0.95)
		local rise = Glow.out(math.min(1, time * 4))
		local high = radius * (1.02 * rise - 0.1 - 0.16 * t) + math.sin(time * 9) * 0.2 * size
		local place = at(0, -0.4 * size - time * 2) + up * high
		return CFrame.lookAt(place, place + way) * CFrame.Angles(0, turned * 0.75 * (1 - t) ^ 2, 0) * CFrame.Angles(-0.1 - 0.2 * t, 0, 0.05 * math.sin(time * 11)), radius * 0.27 * (0.8 + 0.2 * rise + 0.15 * t), Glow.hold(t, 0.06, 0.4)
	end)
	task.delay(math.min(far, 0.95) * 0.66, function() -- распадается на брызги и лёд
		if where() then
			local place = at(0, -1.5 * size) + up * radius * 0.75
			drops(Glow.along(place, way + up * 0.6), 34, 1.2 * size, 30 * size, 50)
			frost(place, 30, 1.2 * size, 22 * size)
			mist(place, 6, 1.2 * size)
		end
	end)
	Glow.spray("drop", function()
		return where() and CFrame.lookAt(at(0, 0) + up * radius * 0.35, last + side)
	end, {
		rate = 150,
		seconds = far,
		life = { 0.4, 0.85 },
		speed = { 5 * size, 17 * size },
		size = { 0.55 * size, 0.5 * size, 0 },
		along = true,
		color = WHITE,
		bright = 1.6,
		spread = 42,
		pull = -up * 26,
		area = Vector3.new(1.5, radius * 0.4, radius * 2),
		near = 1.5,
	})
	Glow.spray("smoke", function()
		return where() and CFrame.lookAt(at(0, 0.5 * size) + up * 0.6, last + side)
	end, { -- пена у земли
		rate = 60,
		seconds = far,
		life = { 0.35, 0.8 },
		speed = { 1.5 * size, 5 * size },
		size = { 1.2 * size, 2.8 * size, 3.4 * size },
		seen = { 0.1, 0.55, 0 },
		color = FOAM,
		spread = 40,
		drag = 2,
		spin = 70,
		thick = 0.75,
		area = Vector3.new(1.5, 0.5, radius * 1.9),
		near = 1,
	})
	for index = 0, far // 0.07 do -- мокрый след быстро темнеет
		task.delay(index * 0.07, function()
			if not where() then
				return
			end
			local spot = at(0, 1.2 * size) + up * 0.3
			local long = 4.5 * size
			Glow.quad("stream", if index % 2 == 0 then WHITE else AQUA, 0.75, function(t)
				return CFrame.lookAt(spot, spot + way), radius * 2.1, long, 0.6 * (1 - t) ^ 1.4
			end, nil, { thick = 0.6, near = 0.6 })
		end)
	end
	Glow.lamp(function()
		return where() and last + up * radius * 0.6
	end, LAMP, radius * 4, 5, far, 0.06)
end

-- Волна разбилась: стена брызг встаёт и падает.
function Drake.crash(at: Vector3, way: Vector3, radius: number)
	local size = radius / 6
	local side = rightOf(way)
	for index = -2, 2 do
		local spot = at + side * index * radius * 0.4
		drops(Glow.along(spot + up * 0.5, up + way * 0.5), 14, 1.3 * size, (30 - 3 * math.abs(index)) * size, 26, math.abs(index) * 0.03)
		mist(spot + up * size, 2, 1.3 * size)
	end
	for index = 1, 2 do
		Glow.quad("ring", if index == 1 then FOAM else AQUA, 0.45 + index * 0.1, function(t)
			local wide = radius * (2.2 + index * 0.4) * Glow.out(t)
			return CFrame.new(at + up * 0.4), wide, wide, (1 - t) ^ 1.3
		end, (index - 1) * 0.06, { bright = 1.3, near = 1.5 })
	end
	frost(at + up * 2 * size, 30, 1.2 * size, 26 * size)
end

-- Рывок: за лапами расходятся две полосы брызг.
function Drake.dash(body: () -> CFrame, tall: number, size: number, seconds: number)
	for hand = -1, 1, 2 do
		for layer = 1, 2 do
			Glow.tail(if layer == 1 then "stream" else "thread", if layer == 1 then WHITE else FOAM, seconds, 0.32, function(t)
				return body() * Vector3.new(hand * (0.7 + 0.5 * t) * size, tall * (0.14 + 0.16 * layer), 0.6 * size), (if layer == 1 then 1.5 else 0.5) * size * (1 - 0.5 * t)
			end, nil, if layer == 1 then 1.4 else 2, 0.4)
		end
	end
	Glow.spray("drop", function()
		return body() * CFrame.new(0, 0.3, 0)
	end, {
		rate = 120,
		seconds = seconds,
		life = { 0.3, 0.6 },
		speed = { 5 * size, 13 * size },
		size = { 0.5 * size, 0.4 * size, 0 },
		along = true,
		color = WHITE,
		bright = 1.6,
		spread = 48,
		pull = -up * 24,
		area = Vector3.new(1.8 * size, 0.3, 2 * size),
	})
	mist(body().Position + up * tall * 0.3, 4, 0.9 * size)
	Glow.lamp(function()
		return body().Position + up * tall * 0.5
	end, LAMP, 13 * size, 3, seconds + 0.2)
end

return Drake
