-- Способности Теневой пантеры: тень поглощает свет, складывается и движется вместе со зверем, а светится только тонкая кромка.
-- Движения к ним сделаны в Blender и лежат в Moves (Claw1, Claw2, Claw3, Heavy, Veil, Leap, Ambush, Dash), здесь только тень и свет.
local Glow = require(script.Parent.Parent.Glow)

local CORE = Color3.fromRGB(246, 236, 255)
local EDGE = Color3.fromRGB(214, 172, 255)
local VIOLET = Color3.fromRGB(150, 62, 255)
local DEEP = Color3.fromRGB(66, 20, 140)
local INK = Color3.fromRGB(12, 7, 24) -- сама тень
local MIST = Color3.fromRGB(52, 36, 84) -- её край, где она уже дым
local LAMP = Color3.fromRGB(176, 120, 255)
local COOL = { CORE, EDGE, VIOLET, DEEP } -- так гаснет искра
local up = Vector3.yAxis
local random = math.random

local Panther = { DUSK = Color3.fromRGB(176, 158, 226), GLOW = VIOLET, LAMP = LAMP, COOL = COOL, INK = INK, MIST = MIST, CORE = CORE, EDGE = EDGE, VIOLET = VIOLET, DEEP = DEEP }

local function around(angle: number, radius: number, height: number?): Vector3
	return Vector3.new(math.cos(angle) * radius, height or 0, math.sin(angle) * radius)
end

-- Фиолетовые искры: разлетаются и гаснут в воздухе.
function Panther.sparks(at: Vector3, count: number, size: number, speed: number, wait: number?)
	Glow.spray("ember", CFrame.new(at), {
		count = count,
		life = { 0.35, 1 },
		speed = { speed * 0.25, speed },
		size = { 0.36 * size, 0.28 * size, 0 },
		squash = { 1.1, 0.5, 0 },
		along = true,
		color = COOL,
		bright = 2.6,
		thick = 0.3,
		spread = 180,
		drag = 3.4,
		pull = Vector3.new(0, -4, 0),
		wait = wait,
	})
end
local sparks = Panther.sparks

-- Тёмное пятно лицом к камере: на нём кромка видна и днём.
local function shade(at: Vector3, wide: number, seconds: number, seen: number)
	local turn = random() * 6
	Glow.quad("smoke", INK, seconds, function(t)
		local across = wide * (0.7 + 0.3 * Glow.out(t))
		return Glow.facing(at, turn), across, across, seen * Glow.hold(t, 0.08, 0.75)
	end, nil, { dark = true })
end

-- Клубы тени. way: куда плывут.
function Panther.smoke(place: CFrame, count: number, size: number, speed: number, spread: number, wait: number?)
	Glow.spray("smoke", place, {
		count = count,
		life = { 0.5, 1.1 },
		speed = { speed * 0.35, speed },
		size = { 0.7 * size, 1.5 * size, 2 * size },
		seen = { 0.2, 0.75, 0.45, 0 },
		color = { INK, INK, MIST },
		spread = spread,
		drag = 3,
		spin = 40,
		dark = true,
		wait = wait,
	})
end
local smoke = Panther.smoke

-- Пятно тени на земле. flat: место и наклон земли, wide и long: размер.
function Panther.blot(flat: CFrame, wide: number, long: number, seconds: number, seen: number, wait: number?)
	local flip = if random() < 0.5 then math.pi else 0
	for layer = 1, 2 do
		Glow.quad(if layer == 1 then "smoke" else "dot", INK, seconds, function(t)
			local grow = Glow.out(math.min(1, t * seconds * 6)) * (if layer == 1 then 1 else 0.85)
			return flat * CFrame.new(0, 0.1 * layer, 0) * CFrame.Angles(0, flip, 0), wide * grow, long * grow, seen * Glow.hold(t, 0.05, 0.55)
		end, wait, { dark = true, near = 0.4 })
	end
end

-- Порез тени: тёмная лента и светлая кромка снаружи. plane: плоскость дуги, from и to: углы, по ним бежит начало пореза.
-- wide: ширина тёмной ленты, last: сколько секунд висит белая нить.
function Panther.rip(plane: () -> CFrame, radius: number, from: number, to: number, wide: number, seconds: number, last: number, wait: number?, near: number?)
	local close = near or 2
	Glow.arc("slash", INK, last, function(t)
		local time = t * last / seconds
		return plane(), radius - 0.3 * wide, from, to, wide * 1.35, Glow.window((time - 0.5) * 0.9 - 0.2, time * 3.6, 0.24, 0.95 * (1 - t) ^ 0.7)
	end, wait, { dark = true, near = close - 0.2 })
	for layer = 1, 2 do
		Glow.arc("slash", if layer == 1 then VIOLET else EDGE, seconds, function(t)
			local fade = (1 - t) ^ 1.1
			return plane(), radius + (0.02 + 0.1 * layer) * wide, from, to, wide * (if layer == 1 then 0.95 else 0.45), Glow.window((t - 0.3) * 1.3 - 0.12, t * 3.6, 0.2, fade)
		end, wait, { bright = if layer == 1 then 1.7 else 1.9, near = close + layer * 0.1, thick = if layer == 1 then 0.7 else 0.3 })
	end
	Glow.arc("needle", CORE, last, function(t)
		local time = t * last / seconds
		return plane(), radius + 0.34 * wide, from, to, 0.34 * wide * ((1 - t) ^ 1.4 + 0.08), Glow.window(-0.1 + t * 0.5, math.min(time * 3.6, 1.1 - t * 0.5), 0.14, 1 - t ^ 3)
	end, wait, { bright = 2.8, near = close + 0.4, thick = 0.1 })
end
local rip = Panther.rip

-- Попадание: белая искра, лучи и клочья тени по ходу удара.
function Panther.impact(at: Vector3, size: number, way: Vector3)
	local turn = random() * 6
	shade(at, 8 * size, 0.5, 0.75)
	Glow.quad("dot", VIOLET, 0.28, function(t)
		local wide = 7.5 * size * (0.7 + 0.3 * t)
		return Glow.facing(at), wide, wide, 0.75 * (1 - t) ^ 1.5
	end, nil, { bright = 1, near = 2 })
	Glow.quad("burst", EDGE, 0.2, function(t)
		local wide = 6 * size * (0.45 + 0.55 * Glow.out(t))
		return Glow.facing(at, turn), wide, wide, 1 - t * t
	end, nil, { bright = 1.6, near = 3, thick = 0.2 })
	Glow.quad("star", CORE, 0.26, function(t)
		local wide = 7 * size * (1 - t * 0.7)
		return Glow.facing(at, 0.5 + t * 0.3), wide, wide, 1 - t
	end, nil, { bright = 2.2, near = 3.5, thick = 0 })
	Glow.spray("tear", Glow.along(at, way), {
		count = 11,
		life = { 0.16, 0.36 },
		speed = { 14 * size, 34 * size },
		size = { 1.2 * size, 1.4 * size, 0 },
		squash = 1.1,
		color = COOL,
		bright = 1.5,
		spread = 55,
		drag = 3,
		along = true,
	})
	smoke(Glow.along(at, way), 5, 1.5 * size, 12 * size, 60)
	sparks(at, 18, size, 26 * size)
	Glow.lamp(at, LAMP, 18 * size, 5, 0.4)
end

-- Тень достала тело. Бывает по несколько раз в секунду, поэтому скромно.
function Panther.bruise(at: Vector3, size: number)
	local turn = random() * 6
	Glow.quad("burst", EDGE, 0.2, function(t)
		local wide = 4.2 * size * (0.4 + 0.6 * Glow.out(t))
		return Glow.facing(at, turn), wide, wide, 1 - t
	end, nil, { bright = 1.5, near = 2.5, thick = 0.3 })
	smoke(CFrame.new(at), 2, 1.3 * size, 6 * size, 180)
	sparks(at, 6, size, 17 * size)
end

-- След когтей: две-три дуги рассекают воздух. lean: наклон на экране, count: сколько дуг.
function Panther.claws(at: Vector3, size: number, lean: number, count: number?)
	local many = count or 2
	local radius = 4.2 * size
	shade(at, 8.5 * size, 0.55, 0.7)
	for index = 1, many do
		local off = (index - (many + 1) / 2) * 1.7 * size
		local open = math.rad(60 - 7 * math.abs(index - (many + 1) / 2))
		local wait = (index - 1) * 0.03
		rip(function(): CFrame
			return Glow.facing(at, lean) * CFrame.new(off - radius, 0, 0)
		end, radius, -open, open, 2.5 * size, 0.36, 0.6, wait)
		task.delay(wait + 0.05, function()
			local place = Glow.facing(at, lean) * CFrame.new(off - radius, 0, 0)
			for step = -1, 1 do
				local angle = step * open * 0.6
				local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
				local ahead = place:VectorToWorldSpace(Vector3.new(-out.Z, 0, out.X))
				smoke(Glow.along(place * (out * radius), ahead), 2, 1.1 * size, 9 * size, 30)
			end
			sparks(at, 7, 0.9 * size, 20 * size)
		end)
	end
	Glow.lamp(at, LAMP, 14 * size, 4, 0.35)
end

-- Хищный захват: две ленты тени падают сверху с двух сторон и сходятся на враге. Звать за Panther.FALL секунд до удара.
Panther.FALL = 0.22
function Panther.grip(where: () -> Vector3, size: number)
	local at = where()
	local radius = 6.4 * size
	Glow.each(Panther.FALL, function()
		at = where()
	end)
	shade(at + up * 1.5 * size, 13 * size, 0.75, 0.75)
	for side = -1, 1, 2 do
		for index = 1, 2 do
			local off = (1.1 + (index - 1) * 1.5) * size
			rip(function(): CFrame
				return Glow.facing(at + up * 1.9 * size, side * 0.3) * CFrame.Angles(0, if side == 1 then 0 else math.pi, 0) * CFrame.new(off - radius, 0, 0)
			end, radius, if side == 1 then -1.05 else 1.05, if side == 1 then 0.72 else -0.72, 3 * size, 0.5, 0.75, (index - 1) * 0.035, 2.2)
		end
	end
end
-- Лапы упали на землю: продольная полоса сумрака и светлые борозды.
function Panther.slam(at: Vector3, normal: Vector3, way: Vector3, size: number)
	local flat = CFrame.fromMatrix(at, way:Cross(normal).Unit, normal)
	Panther.blot(flat * CFrame.new(0, 0, -2 * size), 6.5 * size, 15 * size, 0.95, 0.9)
	for index = -2, 2 do -- борозды от когтей
		local long = (11 - 1.6 * math.abs(index)) * size
		for layer = 1, 2 do
			Glow.quad("needle", if layer == 1 then VIOLET else CORE, 0.5, function(t)
				local grow = Glow.out(math.min(1, t * 6))
				return flat * CFrame.new(index * 0.95 * size, 0.25, -long * 0.35) * CFrame.Angles(0, -index * 0.05, 0), (if layer == 1 then 1.5 else 0.6) * size * (1 - t) ^ 1.3, long * grow, 1 - t * t
			end, math.abs(index) * 0.012, { bright = if layer == 1 then 1.7 else 2.6, near = 1 + layer * 0.2, thick = if layer == 1 then 0.5 else 0 })
		end
	end
	local spot = at + up * size
	Glow.quad("star", CORE, 0.24, function(t)
		local wide = 10 * size * (1 - t * 0.6)
		return Glow.facing(spot, 0.3), wide, wide, 1 - t
	end, nil, { bright = 2, near = 4, thick = 0 })
	for side = -1, 1, 2 do
		smoke(Glow.along(spot, way + flat.XVector * side * 1.3 + up * 0.15), 7, 2.3 * size, 22 * size, 28)
	end
	sparks(spot, 26, size, 30 * size)
	Glow.lamp(spot, LAMP, 20 * size, 5, 0.45)
end

-- Тень льётся за телом: для рывка и прыжка. body: где зверь, spots: точки, за которыми тянется свет.
function Panther.wake(body: () -> CFrame, tall: number, size: number, seconds: number, spots: { () -> Vector3 }?)
	local points = spots
		or {
			function()
				return body() * Vector3.new(-0.9 * size, tall * 0.3, 0)
			end,
			function()
				return body() * Vector3.new(0.9 * size, tall * 0.3, 0)
			end,
			function()
				return body() * Vector3.new(0, tall * 0.72, 0)
			end,
		}
	for index, spot in points do
		Glow.tail("flow", VIOLET, seconds, 0.34, function(t)
			return spot(), 1.5 * size * (1 - 0.5 * t)
		end, nil, 1.5, 0.5)
		Glow.tail("thread", if index % 2 == 0 then CORE else EDGE, seconds, 0.42, function(t)
			return spot(), 0.55 * size * (1 - 0.5 * t)
		end, nil, 2.2, 0.2)
	end
	Glow.spray("smoke", function()
		return body() * CFrame.new(0, tall * 0.35, 1.2 * size)
	end, {
		rate = 55,
		seconds = seconds,
		life = { 0.25, 0.5 },
		speed = { 0.5 * size, 3 * size },
		size = { 2.6 * size, 3.2 * size, 1.6 * size },
		seen = { 0.4, 0.5, 0 },
		color = { INK, INK, MIST },
		spread = 180,
		spin = 50,
		dark = true,
		area = Vector3.new(1.6 * size, tall * 0.5, 2 * size),
	})
	sparks(body().Position + up * tall * 0.4, 10, size, 14 * size)
	Glow.lamp(function()
		return body().Position + up * tall * 0.5
	end, LAMP, 14 * size, 3, seconds + 0.2)
end

-- Прыжок из мрака: пантера вытекает из пятна тени, за ней тянется низкая полоса.
function Panther.spring(at: Vector3, normal: Vector3, way: Vector3, size: number)
	local flat = CFrame.fromMatrix(at, way:Cross(normal).Unit, normal)
	Panther.blot(flat, 8 * size, 10 * size, 0.9, 0.95)
	for index = -1, 1 do -- рваные языки назад и вбок
		Glow.spray("tear", Glow.along(at + up * 0.5 * size + flat.XVector * index * 1.2 * size, -way + flat.XVector * index * 0.7 + up * 0.5), {
			count = 4,
			life = { 0.2, 0.42 },
			speed = { 9 * size, 22 * size },
			size = { 1.1 * size, 0.9 * size, 0 },
			squash = 1.9,
			color = { EDGE, VIOLET, DEEP },
			bright = 1.7,
			thick = 0.25,
			spread = 22,
			drag = 3,
			along = true,
			near = 1,
		})
	end
	smoke(Glow.along(at + up * size, -way + up * 0.3), 8, 2 * size, 14 * size, 50)
	Glow.lamp(at + up * size, LAMP, 15 * size, 3.5, 0.4)
end
-- Приземлилась: борозды вперёд по земле, тень плещет в стороны. radius: докуда достаёт.
function Panther.land(at: Vector3, normal: Vector3, way: Vector3, radius: number)
	local size = radius / 6
	local flat = CFrame.fromMatrix(at, way:Cross(normal).Unit, normal)
	Panther.blot(flat, radius * 2.5, radius * 2.5, 1.1, 0.95)
	Panther.slam(at + way * 1.5 * size, normal, way, 1.15 * size)
	for index = 1, 16 do
		local angle = index * math.pi / 8 + random() * 0.3
		smoke(Glow.along(at + around(angle, radius * 0.25, 0.9 * size), around(angle, 1, 0.1)), 1, 3.4 * size, radius * 3.6, 8)
	end
	for index = 1, 9 do -- клинки тени встают из земли
		local angle = index * 2.4 + random() * 0.6
		local foot = at + around(angle, radius * (0.25 + 0.6 * random()))
		Panther.blade(CFrame.new(foot) * CFrame.Angles(math.sin(angle) * 0.35, 0, -math.cos(angle) * 0.35), 1.7 * size, (3.6 + random() * 2.6) * size, 0.5, random() * 0.06)
	end
end

-- Клинок тени: тёмный язык со светлой жилой бьёт из точки вдоль её «вверх».
function Panther.blade(at: CFrame, wide: number, tall: number, seconds: number, wait: number?)
	for layer = 1, 3 do
		Glow.beam("tear", ({ INK, VIOLET, EDGE })[layer], seconds, function(t, beam, first, last)
			local rise = math.min(1, t * 6) ^ 0.5 * (1 - 0.35 * math.max(0, t - 0.5) * 2)
			local high = tall * rise * ({ 1.12, 1, 0.66 })[layer]
			first.WorldPosition, last.WorldPosition = at * Vector3.new(0, high, 0), at * Vector3.new(0, -0.12 * tall, 0)
			local across = wide * ({ 1.9, 1, 0.45 })[layer] * (1 - t) ^ 0.6
			beam.Width0, beam.Width1 = across, across
			beam.Transparency = NumberSequence.new(1 - math.min(1, (1 - t) * 2.5) * (if layer == 1 then 0.9 else 1))
		end, wait, { face = true, dark = layer == 1, bright = ({ 1, 1.5, 2 })[layer], thick = ({ 1, 0.6, 0.2 })[layer], near = layer * 0.15 })
	end
end

-- Дымная завеса: из-под лопаток в обе стороны стелется низкая мгла. Своё тело и врагов она не прячет.
function Panther.veil(at: Vector3, normal: Vector3, way: Vector3, radius: number, size: number)
	local flat = CFrame.fromMatrix(at, way:Cross(normal).Unit, normal)
	Panther.blot(flat, radius * 2.3, radius * 2.3, 2.3, 0.8)
	for index = 1, 26 do -- волна мглы до самого края
		local angle = index * math.pi / 13 + random() * 0.2
		smoke(Glow.along(at + around(angle, 0.16 * radius, 0.8 * size), around(angle, 1, 0.06)), 1, 2.4 * size + 0.14 * radius, radius * 3.4, 6)
	end
	for side = -1, 1, 2 do -- два берега
		Glow.spray("smoke", flat * CFrame.new(side * radius * 0.5, 0.9 * size, -radius * 0.15), {
			count = 15,
			life = { 1.4, 2.5 },
			speed = { 0.5 * size, 2.5 * size },
			size = { 1.6 * size, 0.2 * radius + 2.6 * size, 0.26 * radius + 3 * size },
			seen = { 0, 0.62, 0.45, 0 },
			color = { INK, MIST, MIST },
			spread = 70,
			drag = 1,
			spin = 16,
			dark = true,
			area = Vector3.new(radius * 0.75, 0.6 * size, radius * 1.35),
		})
	end
	for index = 1, 10 do -- светлые пряди бегут по мгле наружу и тают
		local side = if index % 2 == 0 then 1 else -1
		local angle = side * (0.5 + index * 0.13) + math.atan2(way.Z, way.X)
		local reach, bend = radius * (0.75 + 0.3 * random()), (random() - 0.5) * 1.2
		local long = 0.6 + random() * 0.5
		Glow.tail(if index % 3 == 0 then "thread" else "flow", ({ VIOLET, EDGE, CORE })[index % 3 + 1], long, 0.55, function(t)
			local far = reach * Glow.out(t)
			return at + around(angle + bend * t, 0.8 * size + far, (0.7 + 0.9 * math.sin(t * 7 + index)) * size), (if index % 3 == 0 then 0.5 else 1.1) * size * (1 - 0.6 * t)
		end, 0.02 + index * 0.012, 1.7, 0.4)
	end
	sparks(at + up * size, 20, size, 30 * size)
	Glow.lamp(at + up * 2 * size, LAMP, 20 * size, 3.5, 0.6)
end

-- Охота в сумерках: мгла идёт вместе с пантерой, и из неё сами бьют когти. place: где середина и какой радиус, nil: кончилось.
function Panther.haunt(place: () -> (Vector3?, number?), seconds: number)
	local first, wide = place()
	if not first or not wide then
		return
	end
	local size = wide / 6
	local function base(): CFrame?
		local at = place()
		return at and CFrame.new(at + up * 0.5)
	end
	local function grow(t: number): number
		return math.min(1, t * seconds * 3, (1 - t) * seconds * 2.2)
	end
	for layer = 1, 2 do
		local turn = random() * 6
		Glow.quad(if layer == 1 then "dot" else "smoke", INK, seconds, function(t)
			local at = place()
			if not at then
				return CFrame.new(first), 0, 0, 0
			end
			local across = wide * 2.5 * Glow.out(grow(t))
			return CFrame.new(at + up * (0.12 * layer)) * CFrame.Angles(0, turn + t * seconds * 0.5 * (layer * 2 - 3), 0), across, across, (if layer == 1 then 0.75 else 0.9) * grow(t)
		end, nil, { dark = true, near = 0.5 })
	end
	local ground = Vector3.new(wide * 1.8, 0.5, wide * 1.8)
	Glow.spray("smoke", base, { -- низкая мгла по краю
		rate = 46,
		seconds = seconds - 0.5,
		life = { 0.7, 1.3 },
		speed = { 0.8 * size, 3 * size },
		size = { 1.4 * size, 3.2 * size, 3.8 * size },
		seen = { 0, 0.6, 0.4, 0 },
		color = { INK, MIST, MIST },
		spread = 40,
		spin = 30,
		dark = true,
		area = ground,
		shape = Enum.ParticleEmitterShape.Disc,
		rim = true,
	})
	Glow.spray("ember", base, {
		rate = 60,
		seconds = seconds - 0.3,
		life = { 0.7, 1.6 },
		speed = { 3 * size, 10 * size },
		size = { 0.3 * size, 0.24 * size, 0 },
		color = COOL,
		bright = 2,
		spread = 25,
		drag = 0.9,
		area = ground,
		shape = Enum.ParticleEmitterShape.Disc,
	})
	for index = 0, seconds // 0.16 do -- клинки по краю
		local angle = index * 2.4
		task.delay(0.1 + index * 0.16, function()
			local at = place()
			if at then
				local foot = at + around(angle, wide * (0.72 + random() * 0.3))
				Panther.blade(CFrame.new(foot) * CFrame.Angles(math.sin(angle) * 0.45, 0, -math.cos(angle) * 0.45), 1.3 * size, (2.6 + random() * 2.4) * size, 0.45)
			end
		end)
	end
	for index = 0, (seconds - 0.6) // 0.42 do -- когти сами бьют из мглы
		task.delay(0.25 + index * 0.42, function()
			local at = place()
			if at then
				local spot = at + around(index * 2.4 + 0.7, wide * 0.62, 1.9 * size)
				Panther.claws(spot, 0.72 * size, math.rad(40) * (if index % 2 == 0 then 1 else -1), 2)
			end
		end)
	end
	Glow.lamp(function()
		local at = place()
		return at and at + up * 2.5 * size
	end, LAMP, wide * 3, 3, seconds, 0.12)
end

-- Тень сгущается под зверем перед ударом. going: не сорвался ли приём.
function Panther.gather(body: () -> CFrame, size: number, seconds: number, going: () -> boolean)
	for index = 1, 7 do
		local angle = index * 0.9 + random() * 0.4
		local far = (4.5 + random() * 2.5) * size
		Glow.tail("flow", if index % 2 == 0 then VIOLET else EDGE, seconds * 0.9, 0.22, function(t)
			local near = (1 - t * t) * far + 0.6 * size
			return body().Position + around(angle + t * 1.1, near, (0.5 + 1.1 * t) * size), if going() then 0.8 * size * math.min(1, t * 4) else 0
		end, nil, 1.5, 0.5)
	end
	Glow.quad("dot", INK, seconds + 0.25, function(t)
		local at = body()
		local wide = 9 * size * Glow.out(math.min(1, t * 2))
		return at * CFrame.new(0, 0.15, 0), wide, wide, if going() or t * (seconds + 0.25) > seconds then 0.85 * Glow.hold(t, 0.2, 0.25) else 0
	end, nil, { dark = true, near = 0.4 })
end

return Panther
