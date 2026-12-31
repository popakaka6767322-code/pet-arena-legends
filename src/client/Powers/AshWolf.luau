-- Способности Пепельного волка: у каждой свой образ. Огненная пасть, рёв углей, следы когтей, горящее затмение,
-- извержение, огненный смерч. Верхняя часть файла показывает их в любой точке мира (так берёт проба 1),
-- нижняя связывает с боем основной игры.
local Workspace = game:GetService("Workspace")

local Glow = require(script.Parent.Parent.Glow)

local CORE = Color3.fromRGB(255, 214, 140) -- белый жар
local HOT = Color3.fromRGB(255, 116, 24)
local RED = Color3.fromRGB(255, 50, 10)
local DEEP = Color3.fromRGB(140, 16, 4)
local LAMP = Color3.fromRGB(255, 74, 26) -- отсвет на земле: рыжий свет на траве желтит
local SOOT = Color3.fromRGB(26, 9, 7) -- тёмная подложка, на ней огонь виден и днём
local ASH = Color3.fromRGB(40, 32, 31)
local COOL = { CORE, HOT, RED, DEEP } -- так остывает искра
local GOLD = Color3.fromRGB(255, 186, 96) -- им красят картинки, у которых свой жар: белая середина, красные края
local AMBER = Color3.fromRGB(255, 132, 54)
local FIRE = { CORE, GOLD, GOLD, AMBER, RED, DEEP } -- так остывает пламя
local up = Vector3.yAxis
local random = math.random

local Wolf = {}

local function around(angle: number, radius: number, height: number?): Vector3
	return Vector3.new(math.cos(angle) * radius, height or 0, math.sin(angle) * radius)
end

-- Угли разлетаются, падают и ещё долго висят в воздухе.
local function embers(at: Vector3, count: number, size: number, speed: number, wait: number?)
	Glow.spray("ember", CFrame.new(at), {
		count = count,
		life = { 0.5, 1.5 },
		speed = { speed * 0.25, speed },
		size = { 0.36 * size, 0.28 * size, 0 },
		squash = { 1.1, 0.5, 0 },
		along = true,
		color = COOL,
		bright = 2.6,
		thick = 0.3,
		spread = 180,
		drag = 3.2,
		pull = Vector3.new(0, -5, 0),
		wait = wait,
	})
end

local function shade(at: Vector3, wide: number, seconds: number, seen: number)
	local turn = random() * 6
	Glow.quad("smoke", SOOT, seconds, function(t)
		local across = wide * (0.7 + 0.3 * Glow.out(t))
		return Glow.facing(at, turn), across, across, seen * Glow.hold(t, 0.1, 0.7)
	end, nil, { dark = true })
end

-- Попадание: белая вспышка, лучи, рваные лезвия по ходу удара.
function Wolf.impact(at: Vector3, size: number, way: Vector3)
	local turn = random() * 6
	shade(at, 10 * size, 0.55, 0.7)
	Glow.quad("dot", HOT, 0.3, function(t)
		local wide = 8 * size * (0.7 + 0.3 * t)
		return Glow.facing(at), wide, wide, 0.7 * (1 - t) ^ 1.5
	end, nil, { bright = 0.76, near = 2 })
	Glow.quad("burst", CORE, 0.2, function(t)
		local wide = 6.4 * size * (0.45 + 0.55 * Glow.out(t))
		return Glow.facing(at, turn), wide, wide, 1 - t * t
	end, nil, { bright = 1.6, near = 3, thick = 0.2 })
	Glow.quad("star", CORE, 0.26, function(t)
		local wide = 7.5 * size * (1 - t * 0.7)
		return Glow.facing(at, 0.5 + t * 0.3), wide, wide, 1 - t
	end, nil, { bright = 2, near = 3.5, thick = 0 })
	Glow.quad("ring", HOT, 0.34, function(t)
		local wide = 7 * size * Glow.out(t)
		return Glow.along(at, way), wide, wide, (1 - t) ^ 1.3
	end, 0.02, { bright = 1.1 })
	Glow.spray("tear", Glow.along(at, way), {
		count = 12,
		life = { 0.16, 0.38 },
		speed = { 14 * size, 34 * size },
		size = { 1.3 * size, 1.5 * size, 0 },
		squash = 1.1,
		color = FIRE,
		bright = 1.3,
		spread = 55,
		drag = 3,
		along = true,
	})
	embers(at, 22, size, 26 * size)
	Glow.lamp(at, LAMP, 18 * size, 5, 0.4)
end

-- Огонь достал тело: рыжее пятно и искры. Бывает по несколько раз в секунду, поэтому скромно.
Wolf.HEAT = Color3.fromRGB(255, 92, 30) -- таким цветом вспыхивает обожжённое тело
function Wolf.scorch(at: Vector3, size: number)
	local turn = random() * 6
	Glow.quad("burst", GOLD, 0.2, function(t)
		local wide = 4.4 * size * (0.4 + 0.6 * Glow.out(t))
		return Glow.facing(at, turn), wide, wide, 1 - t
	end, nil, { bright = 1.4, near = 2.5, thick = 0.4 })
	embers(at, 7, size, 17 * size)
end

-- Огненный укус: раскалённые клыки смыкаются на враге. Звать за Wolf.SNAP секунд до удара. where отвечает, где враг.
Wolf.SNAP = 0.2
local TEETH = { -- у нижней и верхней челюсти: где зуб по ширине пасти и какой он длины; клыки входят между клыками
	[-1] = { { -1.15, 1.5 }, { -0.38, 0.85 }, { 0.38, 0.85 }, { 1.15, 1.5 } },
	[1] = { { -1.75, 1.75 }, { -0.75, 1 }, { 0, 0.8 }, { 0.75, 1 }, { 1.75, 1.75 } },
}
function Wolf.jaws(where: () -> Vector3, size: number, way: Vector3)
	local at = where()
	local long = 0.75
	local snap = Wolf.SNAP / long
	local function open(t: number): number -- насколько раскрыта пасть
		if t < snap then
			local x = t / snap
			return 1 + 0.2 * math.sin(x * math.pi) - x ^ 4
		end
		return -0.1 * math.sin(math.min(1, (t - snap) * 6) * math.pi)
	end
	local function seen(t: number): number
		return if t < snap then math.min(1, t / snap * 3) else 1 - ((t - snap) / (1 - snap)) ^ 2.5
	end
	Glow.each(Wolf.SNAP, function() -- пока пасть смыкается, она едет за врагом
		at = where()
	end)
	shade(at, 9 * size, long, 0.85)
	for side = -1, 1, 2 do
		for index, tooth in TEETH[side] do
			local tall = tooth[2] * 1.7 * size
			local bow = (1 - (tooth[1] / 2.1) ^ 2) * 0.5 -- челюсть дугой
			local flip = if tooth[1] * side > 0 then math.pi else 0 -- клыки загнуты внутрь
			for layer = 1, 2 do -- сияние и сам зуб
				Glow.quad("fang", if layer == 1 then RED else GOLD, long, function(t)
					local gap = side * ((open(t) * 1.9 + bow * (0.4 + open(t)) + 0.25) * size + tall * 0.3)
					local place = Glow.facing(at) * CFrame.new(tooth[1] * 1.1 * size, 0, -gap)
					local grow = if layer == 1 then 1.35 else 1
					return place * CFrame.Angles(0, if side == 1 then math.pi else 0, flip), tall * 0.72 * grow, tall * grow, seen(t)
				end, index * 0.004, { bright = if layer == 1 then 1 else 2.1, near = 2.6 + layer * 0.1, thick = if layer == 1 then 0.3 else 0.7 })
			end
		end
		for layer = 1, 2 do -- огненная десна
			Glow.arc("flow", if layer == 1 then AMBER else GOLD, long, function(t)
				local plane = Glow.facing(at) * CFrame.new(0, 0, side * (4.1 * size - (open(t) * 1.9 + 2) * size))
				local from = if side == 1 then math.rad(-132) else math.rad(48)
				return plane, 4.1 * size, from, from + math.rad(84), (if layer == 1 then 2 else 1) * size, Glow.window(0, 1, 0.3, seen(t))
			end, nil, { bright = 1.5, near = 2.3 + layer * 0.1, long = 6 * size, speed = 2 })
		end
	end
	task.delay(Wolf.SNAP, function()
		Wolf.impact(at, size * 0.85, way)
		Glow.quad("needle", CORE, 0.3, function(t) -- челюсти сошлись: белая черта
			return Glow.facing(at, math.pi / 2), 1.3 * size * (1 - t) ^ 2, 9 * size * (0.6 + 0.4 * Glow.out(t)), 1 - t
		end, nil, { bright = 2.4, near = 5, thick = 0 })
	end)
end

-- Раскалённые когти: дуги рассекают воздух, остаются висеть тонкие белые порезы и гаснут последними.
-- lean: наклон следа на экране, count: сколько дуг.
function Wolf.claws(at: Vector3, size: number, lean: number, count: number?)
	local many = count or 3
	local radius = 3.6 * size
	shade(at, 9 * size, 0.6, 0.6)
	for index = 1, many do
		local off = (index - (many + 1) / 2) * 1.25 * size
		local wait = (index - 1) * 0.035
		local open = math.rad(58 - 6 * math.abs(index - (many + 1) / 2))
		local function plane(): CFrame
			return Glow.facing(at, lean) * CFrame.new(off - radius, 0, 0)
		end
		for layer = 1, 2 do -- широкий огонь и жаркая кромка
			Glow.arc("slash", if layer == 1 then RED else HOT, 0.42, function(t)
				local head, tail = t * 3.6, math.max(0, t - 0.3) * 1.3
				local fade = (1 - t) ^ 1.2
				return plane(), radius, -open, open, (if layer == 1 then 2.7 else 1.7) * size, Glow.window(tail - 0.12, head, 0.2, fade)
			end, wait, { bright = if layer == 1 then 1.5 else 1.8, near = 2 + layer * 0.1, thick = if layer == 1 then 0.75 else 0.4 })
		end
		Glow.arc("needle", CORE, 0.62, function(t) -- порез
			local head = t * 5
			return plane(), radius + 0.72 * size, -open * 0.94, open * 0.94, (0.5 * (1 - t) ^ 1.5 + 0.05) * size, Glow.window(-0.1 + t * 0.4, math.min(head, 1.1 - t * 0.4), 0.14, 1 - t ^ 3)
		end, wait, { bright = 2.6, near = 2.3, thick = 0.1 })
		task.delay(wait + 0.05, function() -- за когтем летят клочья
			local place = plane()
			for step = -1, 1 do
				local angle = step * open * 0.6
				local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
				local ahead = place:VectorToWorldSpace(Vector3.new(-out.Z, 0, out.X))
				Glow.spray("tear", Glow.along(place * (out * radius), ahead), {
					count = 3,
					life = { 0.14, 0.32 },
					speed = { 8 * size, 22 * size },
					size = { 1.1 * size, 0 },
					squash = 1.4,
					color = FIRE,
					bright = 1.3,
					spread = 24,
					along = true,
					near = 2,
				})
			end
			embers(at, 8, size * 0.9, 20 * size)
		end)
	end
	Glow.lamp(at, LAMP, 14 * size, 4, 0.35)
end

-- Дыхание углей: белая жила, вокруг неё рваные лезвия огня и клубы пламени, в конце тонкая нить и висящие угли.
-- mouth: где пасть и куда смотрит (вдоль -Z), nil: пламя кончилось раньше. fan: на сколько градусов огонь расходится в стороны.
function Wolf.breath(mouth: () -> CFrame?, reach: number, seconds: number, size: number, fan: number?)
	local side = fan or 9
	local function ahead(): CFrame?
		local at = mouth()
		return at and at * CFrame.Angles(-math.pi / 2, 0, 0)
	end
	Glow.spray("flame", ahead, {
		rate = 34 + 1.2 * side,
		seconds = seconds,
		life = { 0.3, 0.5 },
		speed = { reach * 1.7, reach * 2.6 },
		size = { 0.8 * size, 2.8 * size, 4.4 * size },
		seen = { 0.9, 0.85, 0 },
		color = FIRE,
		bright = 1.3,
		spread = side,
		drag = 1.2,
		spin = 90,
	})
	Glow.spray("tear", ahead, {
		rate = 50 + 2 * side,
		seconds = seconds,
		life = { 0.2, 0.36 },
		speed = { reach * 2.4, reach * 3.6 },
		size = { 0.7 * size, 1.6 * size, 0.5 * size },
		seen = { 1, 1, 0 },
		squash = 1.3,
		color = FIRE,
		bright = 1.3,
		spread = side + 3,
		along = true,
		near = 1,
	})
	Glow.spray("ember", ahead, {
		rate = 60,
		seconds = seconds,
		life = { 0.7, 1.7 },
		speed = { reach * 0.6, reach * 2.6 },
		size = { 0.3 * size, 0.24 * size, 0 },
		color = COOL,
		bright = 1.9,
		spread = 22,
		drag = 3.4,
		pull = up * 2.5,
	})
	Glow.spray("smoke", ahead, {
		rate = 12,
		seconds = seconds,
		life = { 0.8, 1.3 },
		speed = { reach * 0.9, reach * 1.5 },
		size = { size, 3.4 * size, 5 * size },
		seen = { 0, 0.45, 0 },
		color = ASH,
		spread = 10,
		drag = 1.6,
		pull = up * 6,
		spin = 40,
		dark = true,
	})
	-- жила живёт чуть дольше огня: сужается в нить
	local rest = 0.3
	local last = CFrame.new()
	for layer = 1, 3 do
		local color = ({ AMBER, GOLD, CORE })[layer]
		Glow.beam(if layer == 3 then "needle" else "flow", color, seconds + rest, function(t, beam, first, second)
			local time = t * (seconds + rest)
			local at = if time < seconds then mouth() else nil
			if at then
				last = at
			elseif time < seconds then
				return false
			end
			local close = math.clamp((seconds + rest - time) / rest, 0, 1) -- 1, пока дышит
			local long = reach * math.min(1, time * 7) * (if layer == 3 then 0.86 else 1)
			first.WorldPosition, second.WorldPosition = last.Position, last * Vector3.new(0, 0, -long)
			local shake = 1 + 0.14 * math.sin(time * 47 + layer) + 0.1 * math.sin(time * 81)
			local wide = ({ 2.6, 1.5, 0.8 })[layer] * size * shake * (close ^ 2 * 0.97 + 0.03)
			beam.Width0, beam.Width1 = wide * (if layer == 3 then 1 else 0.35), wide * (if layer == 3 then 1 else 1.7)
			beam.Transparency = Glow.window(-0.1, 1.02, if layer == 3 then 0.1 else 0.3, math.min(1, close * 4) * (if layer == 3 then 1 else 0.85))
			return nil
		end, nil, { face = true, bright = ({ 1.3, 1.4, 2.4 })[layer], thick = ({ 0.7, 0.5, 0 })[layer], near = layer * 0.2, segments = 10, long = if layer == 3 then nil else 7 * size, speed = 9 })
	end
	Glow.quad("star", CORE, seconds, function(t) -- звезда у пасти
		local wide = (3.2 + 0.7 * math.sin(t * seconds * 55)) * size * Glow.hold(t, 0.08, 0.15)
		return Glow.facing((mouth() or last).Position, 0.4), wide, wide, 1
	end, nil, { bright = 1.9, near = 3 })
	Glow.quad("dot", RED, seconds + rest, function(t) -- отсвет на земле
		local at = mouth() or last
		local flat = Vector3.new(at.LookVector.X, 0, at.LookVector.Z).Unit
		local ground = at.Position + flat * reach * 0.55 - up * (1.3 * size)
		return CFrame.lookAt(ground, ground + flat), 7 * size, reach * 1.5, 0.55 * Glow.hold(t, 0.1, 0.3)
	end, nil, { bright = 0.8, near = 0.5 })
	Glow.lamp(function()
		local at = mouth() or last
		return at * Vector3.new(0, 0.5, -reach * 0.45)
	end, LAMP, 16 + reach, 4, seconds + rest)
end

-- Вой вожака: за спиной встаёт горящее затмение, вокруг тела летят ленты света, под лапами огненная воронка.
-- body: где стоит существо, tall: его рост, mouth: откуда идёт вой.
function Wolf.howl(body: () -> CFrame, tall: number, size: number, seconds: number, mouth: (() -> Vector3)?)
	local radius = 2.5 * tall ^ 0.5 * size ^ 0.5 + 0.9 * size
	local function dawn(seen: number): NumberSequence -- низ тает у земли
		return Glow.window(-1, 0.82, 0.26, seen)
	end
	local function moon(t: number): (CFrame, number)
		local middle = body().Position + up * radius * 0.86
		local look = Workspace.CurrentCamera.CFrame
		local flat = Vector3.new(look.LookVector.X, 0, look.LookVector.Z).Unit
		local rise = Glow.out(math.min(1, t * 4))
		local grow = rise * (1 + 0.12 * math.sin(math.min(1, t * 4) * math.pi)) * math.min(1, (1 - t) * 9)
		return Glow.facing(middle + flat * 2.6 * size + up * (rise - 1) * 1.5), radius * 2 / 0.6 * math.max(0.02, grow)
	end
	Glow.quad("dot", DEEP, seconds, function(t)
		local at, wide = moon(t)
		return at, wide * 1.7, wide * 1.7, dawn(0.85 * Glow.hold(t, 0.15, 0.2))
	end, nil, { bright = 0.61, segments = 12 })
	Glow.quad("disc", Color3.fromRGB(16, 7, 6), seconds, function(t)
		local at, wide = moon(t)
		return at, wide, wide, dawn(0.96 * Glow.hold(t, 0.1, 0.12))
	end, nil, { dark = true, near = 0.2, segments = 12 })
	for layer = 1, 2 do -- корона из двух слоёв крутится в разные стороны
		Glow.quad("corona", if layer == 1 then RED else HOT, seconds, function(t)
			local at, wide = moon(t)
			local beat = 1 + 0.03 * math.sin(t * seconds * 13 + layer * 2)
			return at * CFrame.Angles(0, (if layer == 1 then 0.5 else -0.4) * (t - 0.5), 0), wide * beat, wide * beat, dawn(Glow.hold(t, 0.08, 0.12))
		end, nil, { bright = if layer == 1 then 1.5 else 1.1, near = 0.1 * layer + 0.2, thick = if layer == 1 then 0.5 else 0, segments = 12 })
	end
	for index = 1, 4 do -- ленты света облетают тело наклонными кругами
		local tilt = CFrame.Angles(math.rad(20 + index * 7) * (if index % 2 == 0 then 1 else -1), index * 1.6, 0)
		Glow.tail(if index % 2 == 0 then "thread" else "flow", if index % 2 == 0 then CORE else GOLD, seconds * 0.8, 0.4, function(t)
			local angle = index * math.pi / 2 + t * seconds * (7 + index * 0.6)
			local wide = (2 + 0.35 * index) * size * (0.35 + 0.65 * Glow.out(math.min(1, t * 3)))
			return body().Position + up * tall * 0.5 + tilt * around(angle, wide), (if index % 2 == 0 then 0.5 else 1.1) * size
		end, index * 0.05, 1.8, 0.4)
	end
	for layer = 1, 2 do -- воронка под лапами
		Glow.quad("vortex", if layer == 1 then RED else HOT, seconds, function(t)
			local wide = (if layer == 1 then 9 else 6.4) * size * Glow.out(math.min(1, t * 4))
			local at = body().Position + up * (0.12 + 0.08 * layer)
			return CFrame.new(at) * CFrame.Angles(0, (if layer == 1 then 3 else 5) * t * seconds, 0), wide, wide, Glow.hold(t, 0.1, 0.25)
		end, nil, { bright = 1.1, near = 1 })
	end
	Glow.spray("flame", function()
		return body()
	end, {
		near = 1,
		rate = 26,
		seconds = seconds * 0.8,
		life = { 0.45, 0.8 },
		speed = { 2 * size, 5 * size },
		size = { 0.8 * size, 1.9 * size, 1.2 * size },
		seen = { 1, 0.9, 0 },
		color = FIRE,
		bright = 1.3,
		pull = up * 5,
		area = Vector3.new(6 * size, 0.3, 6 * size),
		shape = Enum.ParticleEmitterShape.Disc,
		rim = true,
	})
	Glow.spray("ember", function()
		return body()
	end, {
		rate = 46,
		seconds = seconds * 0.85,
		life = { 0.9, 1.9 },
		speed = { 3 * size, 9 * size },
		size = { 0.28 * size, 0.24 * size, 0 },
		color = COOL,
		bright = 1.9,
		spread = 20,
		drag = 0.8,
		area = Vector3.new(9 * size, 0.4, 9 * size),
		shape = Enum.ParticleEmitterShape.Disc,
	})
	for index = 1, 3 do -- вой: волны расходятся от пасти
		Glow.quad("ring", HOT, 0.55, function(t)
			local at = if mouth then mouth() else body().Position + up * tall
			local wide = (2 + 13 * Glow.out(t)) * size
			return Glow.facing(at, index), wide, wide, 0.8 * (1 - t) ^ 1.5
		end, seconds * 0.2 + index * 0.16, { bright = 0.99, near = 2 })
	end
	Glow.lamp(function()
		return body().Position + up * tall
	end, LAMP, 26 * size, 4, seconds)
end

-- Прыжок вулкана: земля лопается, вверх бьёт столб лавы, дугами летят её куски, трещины ещё долго остывают.
function Wolf.erupt(at: Vector3, radius: number)
	local size = radius / 6
	local turn = random() * 6
	local flat = CFrame.new(at + up * 0.25) * CFrame.Angles(0, turn, 0)
	shade(at + up * 6.5 * size, 14 * size, 1.1, 0.6)
	Glow.quad("dot", HOT, 0.2, function(t) -- вспышка
		local wide = 17 * size * (0.6 + 0.4 * t)
		return Glow.facing(at + up * 2 * size), wide, wide, 0.8 * (1 - t) ^ 1.6
	end, nil, { bright = 1.2, near = 4 })
	Glow.quad("burst", CORE, 0.24, function(t)
		local wide = 15 * size * (0.4 + 0.6 * Glow.out(t))
		return Glow.facing(at + up * 2 * size, turn), wide, wide, 1 - t
	end, nil, { bright = 1.4, near = 4, thick = 0.4 })
	for layer, color in { RED, HOT } do -- трещины: сначала белые, потом темнеют
		Glow.quad("crack", color, 2.6, function(t)
			local wide = radius * 2.5 * Glow.out(math.min(1, t * 12))
			local seen = if layer == 1 then math.min(1, (1 - t) * 1.6) else math.max(0, 1 - t * 2.4)
			return flat, wide, wide, seen * (0.9 + 0.1 * math.sin(t * 60))
		end, nil, { bright = if layer == 1 then 1.5 else 2.2, near = 1, thick = if layer == 1 then 0.8 else 0.3 })
	end
	for index = 1, 2 do
		Glow.quad("ring", if index == 1 then CORE else RED, 0.4 + index * 0.16, function(t)
			local wide = radius * (2.5 + index * 0.3) * Glow.out(t)
			return flat + up * 0.2 * index, wide, wide, (1 - t) ^ 1.2
		end, (index - 1) * 0.07, { bright = if index == 1 then 1.5 else 1.1, near = 1.5 })
	end
	for layer = 1, 3 do -- столб
		Glow.beam(if layer == 3 then "needle" else "flow", ({ AMBER, GOLD, CORE })[layer], 0.75, function(t, beam, first, last)
			local high = ({ 15, 12.5, 12 })[layer] * size * Glow.out(math.min(1, t * 3.2))
			first.WorldPosition, last.WorldPosition = at - up * 0.5, at + up * high
			local thick = ({ 6.4, 3.8, 1.5 })[layer] * size * (1 - t) ^ 0.8 * (1 + 0.1 * math.sin(t * 70 + layer))
			beam.Width0, beam.Width1 = thick, thick * (if layer == 3 then 1 else 0.55)
			beam.Transparency = Glow.window(-0.05 + math.max(0, t - 0.55) * 1.6, 1.02, 0.35, 1 - t ^ 3)
		end, 0.03, { face = true, bright = ({ 1.4, 1.5, 2 })[layer], thick = ({ 0.8, 0.6, 0.2 })[layer], near = layer * 0.2, segments = 10, long = if layer == 3 then nil else 8 * size, speed = 7 })
	end
	Glow.spray("flame", CFrame.new(at), {
		near = 2,
		count = 18,
		life = { 0.45, 0.95 },
		speed = { 8 * size, 30 * size },
		size = { 1.6 * size, 4.2 * size, 3 * size },
		seen = { 1, 0.85, 0 },
		color = FIRE,
		bright = 1.3,
		spread = 26,
		drag = 2.6,
		spin = 70,
		area = Vector3.new(3, 0.3, 3) * size,
		shape = Enum.ParticleEmitterShape.Disc,
	})
	Glow.spray("tear", CFrame.new(at), {
		count = 30,
		life = { 0.25, 0.55 },
		speed = { 20 * size, 48 * size },
		size = { 1.6 * size, 2 * size, 0 },
		squash = 1.2,
		color = FIRE,
		bright = 1.4,
		spread = 62,
		drag = 2.4,
		along = true,
		near = 1,
	})
	Glow.spray("smoke", CFrame.new(at), {
		count = 14,
		life = { 1.1, 2.1 },
		speed = { 4 * size, 13 * size },
		size = { 2 * size, 6 * size, 8 * size },
		seen = { 0, 0.32, 0 },
		color = ASH,
		spread = 50,
		drag = 1.7,
		pull = up * 3,
		spin = 30,
		dark = true,
		wait = 0.12,
	})
	for index = 1, 9 do -- куски лавы
		local push = around(index * 0.7 + turn, (5 + random() * 6) * size, (15 + random() * 9) * size)
		local fall = 38 * size
		local time = 2 * push.Y / fall
		Glow.tail("thread", if index % 3 == 0 then CORE else HOT, time, 0.35, function(t)
			local now = t * time
			return at + push * now - up * fall / 2 * now * now, (1.3 - 0.4 * t) * size
		end, 0.05, 2.2, 0.4)
		task.delay(0.05 + time, function()
			local spot = at + Vector3.new(push.X, 0, push.Z) * time + up * 0.3
			embers(spot, 4, size * 0.9, 9 * size)
			Glow.quad("dot", RED, 0.5, function(t)
				return CFrame.new(spot), 2.6 * size, 2.6 * size, 1 - t
			end, nil, { bright = 1.1, near = 1 })
		end)
	end
	embers(at + up, 46, size * 1.15, 38 * size, 0.04)
	Glow.lamp(at + up * 3 * size, LAMP, 34 * size, 7, 1)
end

-- Пепельная буря: огненный смерч. place каждый кадр отвечает, где середина и какой радиус; nil: буря кончилась.
-- inside: внутри сам игрок. Тогда смерч прозрачнее, а высокий огонь горит только позади, между камерой и телом он низкий.
function Wolf.storm(place: () -> (Vector3?, number?), seconds: number, inside: boolean?)
	local dense = if inside then 0.35 else 1
	local first, wide = place()
	if not first or not wide then
		return
	end
	local size = wide / 6
	local high = wide * 1.5
	local function base(): CFrame?
		local at = place()
		return at and CFrame.new(at + up * 0.3)
	end
	local function grow(t: number): number
		return math.min(1, t * seconds * 3.2, (1 - t) * seconds * 2.4)
	end
	for layer = 1, 2 do -- воронка на земле
		Glow.quad("vortex", if layer == 1 then RED else HOT, seconds, function(t)
			local at = place()
			if not at then
				return CFrame.new(first), 0, 0, 0
			end
			local across = wide * (if layer == 1 then 2.35 else 1.7) * Glow.out(grow(t))
			return CFrame.new(at + up * (0.2 + 0.1 * layer)) * CFrame.Angles(0, t * seconds * (if layer == 1 then 3.4 else 5.5), 0), across, across, grow(t)
		end, nil, { bright = 1.1, near = 1.2 })
	end
	local climb, every = math.min(1.15, seconds * 0.7), 0.13
	for index = 0, (seconds - climb) // every do -- ленты одна за другой вьются вверх: чем выше, тем шире круг
		local begin, speed = index * 2.4, 6.4 + (index % 3) * 1.1
		local thick = ({ 0.8, 1.3, 0.6 })[index % 3 + 1] * size
		local last = first
		Glow.tail("thread", ({ CORE, GOLD, HOT })[index % 3 + 1], climb, 0.4, function(t)
			local at = place()
			last = at or last
			local across = wide * (0.3 + 0.62 * t)
			return last + around(begin + t * climb * speed, across, 0.3 + high * t), if at then thick * math.min(1, t * 6, (1 - t) * 5) else 0
		end, index * every, 2.2, 0.3)
	end
	Glow.quad("smoke", SOOT, seconds, function(t) -- тёмное нутро смерча
		local at = place() or first
		return Glow.facing(at + up * high * 0.62, t * 2), wide * 2.1, wide * 2.1, if place() then 0.7 * dense * grow(t) else 0
	end, nil, { dark = true })
	for layer = 1, 3 do -- тело смерча: внизу узкое, вверху широкое
		local turn = random() * 6
		Glow.beam("whirl", ({ RED, AMBER, GOLD })[layer], seconds, function(t, beam, first, last)
			local at = place()
			if not at then
				return false
			end
			local time = t * seconds
			local rise = Glow.out(math.min(1, time * 2.6))
			local sway = around(time * 3 + turn, 0.5 * size)
			first.WorldCFrame = CFrame.new(at - up * 0.3) * CFrame.Angles(0, 0, math.pi / 2)
			last.WorldCFrame = CFrame.new(at + up * high * rise * (1.12 - 0.08 * layer) + sway) * CFrame.Angles(0, 0, math.pi / 2)
			beam.CurveSize0, beam.CurveSize1 = high * 0.3, high * 0.3
			local across = wide * ({ 1, 0.86, 0.6 })[layer] * grow(t) ^ 0.5 * (1 + 0.06 * math.sin(time * 9 + layer * 2))
			beam.Width0, beam.Width1 = across * 0.75, across * 2.1
			beam.Transparency = Glow.window(if inside then 0.12 else -0.12, 1, 0.42, ({ 0.75, 0.7, 0.6 })[layer] * dense * grow(t))
			return nil
		end, 0.04 * layer, {
			face = true,
			segments = 12,
			long = high * ({ 0.9, 0.7, 0.55 })[layer],
			speed = -({ 0.9, 1.3, 1.9 })[layer],
			bright = ({ 1.3, 1.5, 1.8 })[layer],
			thick = ({ 0.75, 0.5, 0.2 })[layer],
			near = layer * 0.15,
		})
	end
	local ground = Vector3.new(wide * 1.7, 0.4, wide * 1.7)
	local function behind(): CFrame? -- дальняя от камеры половина круга
		local at = base()
		local look = Workspace.CurrentCamera.CFrame.LookVector * Vector3.new(1, 0, 1)
		return at and at + look / math.max(look.Magnitude, 0.01) * wide * 0.62
	end
	if inside then
		Glow.spray("flame", base, { -- низкий огонь по всему краю
			rate = 40,
			seconds = seconds - 0.3,
			life = { 0.3, 0.55 },
			speed = { 1.5 * size, 4 * size },
			size = { 0.6 * size, 1.15 * size, 0.5 * size },
			seen = { 0.85, 0.75, 0 },
			color = FIRE,
			bright = 1.3,
			spread = 10,
			area = ground,
			shape = Enum.ParticleEmitterShape.Disc,
			rim = true,
		})
	end
	Glow.spray("flame", if inside then behind else base, {
		near = if inside then 0 else 1.5,
		rate = if inside then 26 else 34,
		seconds = seconds - 0.3,
		life = { 0.45, 0.85 },
		speed = { 7 * size, 16 * size },
		size = { 1.1 * size, 2.6 * size, 1.6 * size },
		seen = { 0.9, 0.85, 0 },
		color = FIRE,
		bright = 1.3,
		spread = 12,
		drag = 1,
		spin = 60,
		area = if inside then ground * Vector3.new(0.75, 1, 0.5) else ground,
		shape = Enum.ParticleEmitterShape.Disc,
		rim = not inside,
	})
	Glow.spray("smoke", if inside then behind else base, {
		rate = 16,
		seconds = seconds - 0.5,
		life = { 1, 1.7 },
		speed = { 6 * size, 11 * size },
		size = { 2 * size, 5 * size, 7 * size },
		seen = { 0, 0.4, 0 },
		color = ASH,
		spread = 14,
		spin = 60,
		dark = true,
		area = ground,
		shape = Enum.ParticleEmitterShape.Disc,
	})
	Glow.spray("ember", base, {
		rate = 80,
		seconds = seconds - 0.2,
		life = { 0.9, 2 },
		speed = { 6 * size, 18 * size },
		size = { 0.3 * size, 0.24 * size, 0 },
		color = COOL,
		bright = 1.9,
		spread = 30,
		drag = 0.9,
		area = ground,
		shape = Enum.ParticleEmitterShape.Disc,
	})
	Glow.spray("ember", base, { -- хлопья пепла
		rate = 30,
		seconds = seconds,
		life = { 1.4, 2.6 },
		speed = { 3 * size, 9 * size },
		size = { 0.2, 0.26, 0.16 },
		seen = { 0, 1, 0.8, 0 },
		color = Color3.fromRGB(120, 110, 106),
		spread = 40,
		drag = 0.8,
		pull = -up * 1.5,
		dark = true,
		area = ground + up * high,
		shape = Enum.ParticleEmitterShape.Cylinder,
	})
	Glow.lamp(function()
		local at = place()
		return at and at + up * 3 * size
	end, LAMP, wide * 3.4, 4.5, seconds, 0.12)
end

-- Язык пламени бьёт из точки вдоль её «вверх». wide и tall: какой он в полную силу. lean: наклон.
function Wolf.tongue(at: CFrame, wide: number, tall: number, seconds: number, wait: number?, lean: number?)
	local place, turn = at * CFrame.Angles(lean or 0, 0, 0), random() * 6
	for layer = 1, 2 do
		Glow.beam("tear", if layer == 1 then AMBER else GOLD, seconds, function(t, beam, first, last)
			local rise = math.min(1, t * 5) ^ 0.6
			local high = tall * rise * (0.85 + 0.15 * math.sin(t * seconds * 31 + turn)) * (if layer == 1 then 1 else 0.7)
			local sway = math.sin(t * seconds * 13 + turn) * 0.12 * wide
			first.WorldPosition, last.WorldPosition = place * Vector3.new(sway, high, sway), place * Vector3.new(0, -0.12 * tall, 0)
			local across = wide * (0.4 + 0.6 * rise) * (1 - t) ^ 0.6 * (if layer == 1 then 1 else 0.55)
			beam.Width0, beam.Width1 = across, across
			beam.Transparency = NumberSequence.new(1 - math.min(1, (1 - t) * 2.5))
		end, wait, { face = true, bright = if layer == 1 then 1.3 else 1.7, thick = if layer == 1 then 0.7 else 0.4, near = layer * 0.1 })
	end
end

-- Рывок: за волком рвутся огненные полосы.
function Wolf.dash(body: () -> CFrame, tall: number, size: number, seconds: number)
	for index = 1, 5 do
		local side, high = (index - 3) * 0.42 * size, tall * (0.22 + (index % 3) * 0.24)
		Glow.tail(if index % 2 == 0 then "thread" else "flow", ({ GOLD, CORE, AMBER })[index % 3 + 1], seconds, 0.34, function(t)
			return body() * Vector3.new(side, high, 0), (0.9 + 0.5 * (index % 2)) * size * (1 - 0.6 * t)
		end, nil, 1.4)
	end
	Glow.spray("flame", function()
		return body()
	end, {
		rate = 70,
		seconds = seconds,
		life = { 0.3, 0.55 },
		speed = { size, 4 * size },
		size = { 1.4 * size, 2.2 * size, 0.8 * size },
		seen = { 1, 0.8, 0 },
		color = FIRE,
		bright = 1.3,
		area = Vector3.new(1.6 * size, 0.4, 1.6 * size),
	})
	embers(body().Position + up * tall * 0.4, 12, size, 14 * size)
	Glow.lamp(function()
		return body().Position + up * tall * 0.5
	end, LAMP, 14 * size, 3.5, seconds + 0.2)
end

-- Для боя основной игры. Показ возвращается в миг удара. size: во сколько раз крупнее обычного.
local function wayOf(actor, target): Vector3
	local way = target.cframe.Position - actor.cframe.Position
	return Vector3.new(way.X, 0, way.Z).Unit
end
-- Перед телом врага, а не внутри него: вспышки видно целиком.
local function skinOf(target): Vector3
	local middle = target:middle()
	local thick = math.min(target:front(), target:height()) * 0.6
	return middle + (Workspace.CurrentCamera.CFrame.Position - middle).Unit * thick
end
local function mouthOf(actor): Vector3
	return actor.cframe * Vector3.new(0, actor:height() * 0.62, -actor:front() * 0.92)
end

local shows = {}

shows[1] = function(actor, target, size)
	Glow.dusk(0.35, 0.45)
	Wolf.jaws(function()
		return skinOf(target)
	end, size, wayOf(actor, target))
	task.wait(Wolf.SNAP)
	return 0.5
end
shows[2] = function(actor, target, size)
	local goal = target:middle()
	local function mouth(): CFrame
		return CFrame.lookAt(mouthOf(actor), goal)
	end
	Glow.dusk(0.8, 0.5)
	Wolf.breath(mouth, (goal - mouthOf(actor)).Magnitude + 1.5 * size, 0.85, 0.8 * size)
	task.wait(0.22)
	Wolf.impact(skinOf(target), 0.9 * size, wayOf(actor, target))
	return 0.6
end
shows[3] = function(actor, target, size)
	Glow.dusk(0.35, 0.45)
	Wolf.claws(skinOf(target), 0.95 * size, math.rad(-38))
	task.delay(0.16, function()
		Wolf.claws(skinOf(target), 0.95 * size, math.rad(38))
	end)
	task.wait(0.09)
	Wolf.impact(skinOf(target), 0.8 * size, wayOf(actor, target))
	return 0.6
end
shows[4] = function(actor, _, size)
	Glow.dusk(1.4, 0.8)
	Wolf.howl(function()
		return actor.cframe
	end, actor:height(), size, 1.9, function()
		return mouthOf(actor)
	end)
	return 0.3
end
shows[5] = function(_, target, size)
	Glow.dusk(0.9, 0.6)
	Wolf.erupt(target.cframe.Position + up * 0.1, 6.5 * size)
	return 1.1
end
shows[6] = function(_, target, size)
	local at = target.cframe.Position
	Glow.dusk(2.3, 0.75)
	Wolf.storm(function()
		return at, 3.8 * size -- особая и так крупнее в 1,35 раза
	end, 2.8)
	task.wait(0.35)
	Wolf.impact(skinOf(target), 1.2 * size, up)
	return 0.9
end
Wolf.shows = shows
Wolf.lead = { [1] = Wolf.SNAP }
-- Пробуждение: то же затмение, что у воя, но в полную силу.
function Wolf.charge(actor, size: number, seconds: number)
	Glow.dusk(seconds, 0.8)
	Wolf.howl(function()
		return actor.cframe
	end, actor:height(), size, seconds + 0.3, function()
		return mouthOf(actor)
	end)
end

return Wolf
