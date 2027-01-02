-- Способности каменного голема: настоящие глыбы базальта с картинкой (FxSlabs), бирюзовый свет в их щелях и серая пыль.
-- Свет короткий, дальше работает форма: камень вырастает, стоит, трескается, падает и уходит в землю.
-- Глыбы без столкновений: это только картинка. Сценку «Восстание горы» из тех же глыб собирает Uprise.luau.
local Creature = require(script.Parent.Parent.Creature)
local Glow = require(script.Parent.Parent.Glow)

local up = Vector3.yAxis
local random = math.random
local PEAK = Color3.fromRGB(190, 255, 240)
local AQUA = Color3.fromRGB(13, 216, 172)
local DEEP = Color3.fromRGB(4, 58, 50)
local DARK = Color3.fromRGB(10, 18, 18)
local DUST = Color3.fromRGB(134, 129, 114)
local LAMP = Color3.fromRGB(226, 240, 240) -- бирюзовый нельзя: трава под ним кислотная

local NAME, LIGHTS = "FxSlabs", 9 -- куски с 1 по 9, за ними свет к кускам с 1 по 6
local TALL, LOW, CHIPS = { 1, 2, 3, 4, 5 }, 6, { 7, 8, 9 }

type Ground = (number, number) -> Vector3

local Golem = { AQUA = AQUA, LOW = LOW, TALL = TALL }

local function around(angle: number, radius: number, height: number?): Vector3
	return Vector3.new(math.cos(angle) * radius, height or 0, math.sin(angle) * radius)
end
local function pick(list: { number }): number
	return list[random(#list)]
end

-- Запас глыб: отыгравшая возвращается сюда, а не стирается. В одном ударе их десятки.
local stock: { { MeshPart } } = {}
local sizes: { Vector3 }, centers: { Vector3 } = {}, {}
local function fill(): boolean
	local parts = Creature.pieces(NAME)
	if not parts then
		return false
	end
	for index, part in parts do
		local info = Creature.data(NAME).meshes[index]
		sizes[index], centers[index] = Vector3.new(table.unpack(info.size)), Vector3.new(table.unpack(info.center))
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, index <= LIGHTS
		part.Material = if index > LIGHTS then Enum.Material.Neon else Enum.Material.Slate
		part.PivotOffset = CFrame.new()
		stock[index] = stock[index] or {}
		table.insert(stock[index], part)
	end
	return true
end
local function take(index: number): MeshPart
	local free = stock[index]
	if #free == 0 then
		fill()
	end
	return table.remove(free) :: MeshPart
end
local function give(index: number, part: MeshPart)
	part.Parent = nil
	table.insert(stock[index], part)
end

function Golem.ready(): boolean
	return (stock[1] ~= nil or fill()) and Glow.ready()
end
function Golem.prepare()
	Golem.ready()
end

-- Одна глыба. look каждый кадр отвечает: где её подножие, какой величины и насколько раскалены щели (1 добела, 0 темно). Нет места: убрать.
function Golem.slab(index: number, seconds: number, look: (number) -> (CFrame?, number, number), wait: number?)
	local part = take(index)
	local light = if index <= #TALL + 1 then take(LIGHTS + index) else nil
	local shown = false
	Glow.each(seconds, function(t)
		local at, size, heat = look(t)
		if not at then
			return false
		end
		part.Size = sizes[index] * size
		part.CFrame = at * CFrame.new(centers[index] * size)
		if light then
			light.Size = sizes[LIGHTS + index] * size
			light.CFrame = at * CFrame.new(centers[LIGHTS + index] * size)
			light.Color = Creature.neon(if heat > 0.6 then AQUA:Lerp(PEAK, (heat - 0.6) * 2.5) else DARK:Lerp(AQUA, heat / 0.6))
		end
		if not shown then
			shown, part.Parent = true, Glow.folder
			if light then
				light.Parent = Glow.folder
			end
		end
		return nil
	end, wait, function()
		give(index, part)
		if light then
			give(LIGHTS + index, light)
		end
	end)
end
local slab = Golem.slab

-- Высота куска над землёй при величине 1.
function Golem.tall(index: number): number
	return (centers[index] + sizes[index] / 2).Y
end

-- Глыба вырастает из земли, стоит hold секунд и уходит обратно. at: подножие, растёт вдоль «вверх» места. high: какой высоты. heat: насколько ярок свет сначала.
function Golem.thrust(index: number, at: CFrame, high: number, hold: number, wait: number?, heat: number?)
	local size, all, hot = high / Golem.tall(index), hold + 0.7, heat or 1
	local turn = CFrame.Angles(0, if random() < 0.5 then 0 else math.pi, 0)
	slab(index, all, function(t)
		local now = t * all
		local grow = 1 - math.exp(-now * 17) * math.cos(now * 12)
		local sink = math.max(0, now - hold) / 0.7
		return at * CFrame.new(0, high * (grow - 1 - 1.1 * sink * sink), 0) * turn, size, hot * math.exp(-now * 2.6)
	end, wait)
end
local thrust = Golem.thrust

-- Обломки: разлетаются, падают, лежат и уходят в землю. push отвечает, с какой скоростью летит каждый, fall: как быстро падают.
function Golem.chips(at: Vector3, count: number, size: number, fall: number, push: (number) -> Vector3, ground: Ground, wait: number?)
	for index = 1, count do
		local speed, scale = push(index), size * (0.5 + random() * 0.8)
		local axis, spin = Vector3.new(random() - 0.5, random() - 0.5, random() - 0.5).Unit, 6 + random() * 9
		local function land(drop: number): number -- когда упадёт, если земля ниже на drop
			return (speed.Y + math.sqrt(math.max(0, speed.Y * speed.Y + 2 * fall * drop))) / fall
		end
		local time = land(at.Y - ground(at.X, at.Z).Y)
		local spot = ground(at.X + speed.X * time, at.Z + speed.Z * time)
		time = math.max(0.1, land(at.Y - spot.Y))
		spot = at + speed * time - up * fall / 2 * time * time
		local floor = ground(spot.X, spot.Z).Y + 0.25 * scale
		local rests = 0.5 + random() * 0.7
		local all = time + rests + 0.3
		slab(pick(CHIPS), all, function(t)
			local now = t * all
			local turn = CFrame.fromAxisAngle(axis, math.min(now, time) * spin)
			if now < time then
				return CFrame.new(at + speed * now - up * fall / 2 * now * now) * turn, scale, 0
			end
			local sink = math.max(0, now - time - rests) / 0.3
			return CFrame.new(spot.X, floor - 1.6 * scale * sink, spot.Z) * turn, scale, 0
		end, wait)
	end
end
local chips = Golem.chips

-- Клубы пыли вдоль «вверх» места.
function Golem.dust(at: CFrame, count: number, size: number, speed: number, spread: number, wait: number?, area: Vector3?)
	Glow.spray("smoke", at, {
		count = count,
		life = { 0.7, 1.4 },
		speed = { speed * 0.35, speed },
		size = { size * 0.5, size * 1.2, size * 1.7 },
		seen = { 0.15, 0.55, 0.3, 0 },
		color = DUST,
		spread = spread,
		drag = 2.6,
		spin = 35,
		dark = true,
		area = area,
		wait = wait,
	})
end
local dust = Golem.dust

-- Каменная крошка и искры света.
function Golem.grit(at: CFrame, count: number, size: number, speed: number, spread: number, wait: number?)
	Glow.spray("shard", at, {
		count = count,
		life = { 0.35, 0.8 },
		speed = { speed * 0.3, speed },
		size = { 0.34 * size, 0.28 * size, 0.1 * size },
		color = Color3.fromRGB(52, 62, 60),
		spread = spread,
		spin = 300,
		pull = -up * 46,
		dark = true,
		wait = wait,
	})
	Glow.spray("ember", at, {
		count = math.ceil(count * 0.7),
		life = { 0.3, 0.75 },
		speed = { speed * 0.3, speed * 1.2 },
		size = { 0.4 * size, 0.28 * size, 0 },
		squash = { 1.5, 0.6, 0 },
		along = true,
		color = { PEAK, AQUA, DEEP },
		bright = 2.6,
		thick = 0.3,
		spread = spread,
		drag = 2.2,
		pull = -up * 14,
		near = 1,
		wait = wait,
	})
end
local grit = Golem.grit

-- Короткая вспышка там, где камень встретил цель.
function Golem.flare(at: Vector3, size: number, seconds: number, near: number?)
	local turn = random() * 6
	Glow.quad("burst", PEAK, seconds, function(t)
		local wide = size * (0.45 + 0.55 * Glow.out(t))
		return Glow.facing(at, turn), wide, wide, (1 - t) ^ 1.5
	end, nil, { bright = 1.9, near = near or 1.5, thick = 0.1 })
	Glow.quad("dot", AQUA, seconds * 1.7, function(t)
		local wide = size * (0.9 + 0.3 * t)
		return Glow.facing(at), wide, wide, 0.55 * (1 - t) ^ 1.6
	end, nil, { bright = 1.1, near = (near or 1.5) * 0.8, thick = 0 })
end
local flare = Golem.flare

-- Трещины звездой на земле. flat: земля в этом месте.
function Golem.cracks(flat: CFrame, wide: number, seconds: number, wait: number?)
	local place = flat * CFrame.Angles(0, random() * 6, 0)
	for layer, color in { DARK, AQUA, PEAK } do
		local life = if layer == 3 then seconds * 0.3 else seconds
		Glow.quad("crack", color, life, function(t)
			local across = wide * (if layer == 1 then 1.03 else 1) * Glow.out(math.min(1, t * life * 7))
			return place + place.YVector * (0.14 + 0.05 * layer), across, across, (1 - t) ^ (if layer == 2 then 1.5 else 0.8) * (if layer == 1 then 0.85 else 1)
		end, wait, { bright = if layer == 2 then 1.3 else 2, near = 0.3 + 0.1 * layer, thick = if layer == 3 then 0.2 else 0.8, dark = layer == 1 })
	end
end
local cracks = Golem.cracks

-- Ломаная трещина вдоль точек на земле: тёмный разлом, в нём свет, который стынет от начала к концу. pace: через сколько секунд открывается следующий кусок.
function Golem.rift(points: { Vector3 }, wide: number, seconds: number, pace: number)
	for index = 1, #points - 1 do
		local from, to = points[index] + up * 0.2, points[index + 1] + up * 0.2
		local long = (to - from).Magnitude
		local way = CFrame.lookAt((from + to) / 2, to)
		local thick = wide * (0.8 + random() * 0.5) * (if index == #points - 1 then 0.6 else 1)
		for layer, color in { DARK, AQUA, PEAK } do
			local life = (if layer == 3 then 0.45 else 1) * seconds
			Glow.quad("thread", color, life, function(t)
				local open = math.min(1, t * life * 14)
				return way + way.YVector * 0.05 * layer, thick * ({ 2.6, 1.25, 0.5 })[layer] * open, long * 1.25, if layer == 1 then math.min(0.9, (1 - t) * 2) else (1 - t) ^ 1.4
			end, (index - 1) * pace, { bright = ({ 1, 1.5, 2.4 })[layer], near = 0.25 + 0.12 * layer, thick = ({ 1, 0.7, 0.2 })[layer], dark = layer == 1 })
		end
	end
end
local rift = Golem.rift

-- Земля в точке: место и наклон, «вверх» прочь от неё.
local function floorOf(ground: Ground, x: number, z: number): CFrame
	local at = ground(x, z)
	local ahead, side = ground(x, z - 1.5) - at, ground(x + 1.5, z) - at
	return CFrame.fromMatrix(at, side.Unit, side:Cross(ahead).Unit)
end

-- Глыбы встают кругом и клонятся наружу. high: какой высоты, way: куда смотрит голем, там они выше, а за спиной ниже: оттуда глядит камера.
local function crown(at: Vector3, radius: number, count: number, high: number, hold: number, ground: Ground, wait: number?, way: Vector3?)
	local first = random() * 6
	for index = 1, count do
		local angle = first + index * 2 * math.pi / count + (random() - 0.5) * 0.35
		local out = around(angle, 1)
		local far = radius * (0.86 + random() * 0.24)
		local spot = ground(at.X + out.X * far, at.Z + out.Z * far)
		local place = CFrame.lookAt(spot, spot + out) * CFrame.Angles(-0.24 - random() * 0.24, 0, (random() - 0.5) * 0.3)
		local low = index % 3 == 0 or (way ~= nil and out:Dot(way) < -0.2)
		local tall = high * (if way then 1 + 0.55 * out:Dot(way) else 1)
		thrust(if low then LOW else pick(TALL), place, tall * (0.7 + random() * 0.6) * (if low then 0.75 else 1), hold + random() * 0.25, (wait or 0) + random() * 0.05)
	end
end

-- Волна пыли по земле во все стороны.
local function skirt(at: Vector3, radius: number, count: number, size: number)
	for index = 1, count do
		local angle = index * 2 * math.pi / count + random() * 0.3
		dust(Glow.along(at + around(angle, radius * 0.25, 0.6), around(angle, 1, 0.1)), 1, size * (0.8 + random() * 0.4), radius * 2.9, 5)
	end
end

-- Кулак летит: за ним тянется свет и пыль. hand: где он сейчас.
function Golem.swing(hand: () -> Vector3, size: number, seconds: number, going: () -> boolean)
	for layer = 1, 2 do
		Glow.tail(if layer == 1 then "stream" else "thread", if layer == 1 then AQUA else PEAK, seconds, 0.16, function(t)
			return hand(), if going() then (if layer == 1 then 1.5 else 0.5) * size * math.min(1, t * 3) else 0
		end, nil, if layer == 1 then 1.3 else 2, 0.4)
	end
	Glow.quad("dot", AQUA, seconds, function(t)
		if not going() then
			return nil, 0, 0, 0
		end
		local wide = 3.4 * size * t
		return Glow.facing(hand()), wide, wide, 0.8 * t
	end, nil, { bright = 1.4, near = 1.2 * size, thick = 0 })
end

-- Прямой удар кулаком: веер узких сколов вперёд, сжатый воздух и мятная вспышка. side: 1 правый, -1 левый. struck: попал.
function Golem.punch(at: Vector3, way: Vector3, side: number, size: number, struck: boolean, ground: Ground)
	local right = way:Cross(up).Unit
	for index = 1, if struck then 2 else 1 do -- сжатый воздух: обруч поперёк удара
		Glow.quad("ring", if index == 1 then PEAK else AQUA, 0.2 + 0.08 * index, function(t)
			local wide = (1.6 + (3.4 + 1.6 * index) * Glow.out(t)) * size
			return Glow.along(at + way * (0.4 + 2.4 * t * index) * size, way), wide, wide, (1 - t) ^ 1.3 * (if struck then 0.9 else 0.55)
		end, nil, { bright = 1.5, near = 1, thick = 0.2 })
	end
	if not struck then
		dust(Glow.along(at, way), 3, 1.5 * size, 12 * size, 16)
		return
	end
	flare(at + way * 0.5 * size, 7.5 * size, 0.17, 2 * size)
	for index = 1, 6 do -- сколы вылетают из кулака веером, второй удар уводит их влево
		local turn = (index - 3.5) * 0.24 + side * 0.18 + (random() - 0.5) * 0.12
		local out = (way * math.cos(turn) + right * math.sin(turn) + up * (0.1 + random() * 0.45)).Unit
		local long = (2.6 + random() * 2) * size
		local place, speed = CFrame.lookAt(at, at + out) * CFrame.Angles(-math.pi / 2, random() * 6, 0), (9 + random() * 6) * size
		local kind, seconds = pick(TALL), 0.42 + random() * 0.14
		local scale = long / Golem.tall(kind)
		slab(kind, seconds, function(t)
			local now = t * seconds
			local grow = 1 - math.exp(-now * 30)
			local far = speed / 5 * (1 - math.exp(-now * 5)) - long * 0.25
			return (place + out * far - up * 24 * size * now * now) * CFrame.Angles(t * 0.5, 0, 0), scale * grow * math.min(1, (1 - t) * 4), 1 - t
		end)
	end
	chips(at, 4, 0.34 * size, 46, function()
		return (way * (8 + random() * 9) + right * (side * 3 + (random() - 0.5) * 12)) * math.sqrt(size) + up * (6 + random() * 10)
	end, ground)
	grit(Glow.along(at, way + up * 0.25), 16, size, 26 * size, 42)
	dust(Glow.along(at, way + up * 0.1), 5, 2 * size, 17 * size, 30)
	Glow.lamp(at, LAMP, 16 * size, 3, 0.3, 0.04)
end

-- Оба кулака в землю: два ядра света, низкий вал и короткая корона глыб. hands: где кулаки, radius: докуда достаёт.
function Golem.slam(at: Vector3, way: Vector3, hands: { Vector3 }, radius: number, ground: Ground)
	local size = radius / 7
	local flat = floorOf(ground, at.X, at.Z)
	for _, hand in hands do
		local spot = ground(hand.X, hand.Z)
		flare(spot + up * 0.8 * size, 6.5 * size, 0.18, 2 * size)
		cracks(floorOf(ground, hand.X, hand.Z), radius * 0.95, 1.3)
		grit(CFrame.new(spot + up * 0.3), 14, size, 27 * size, 55)
		dust(CFrame.new(spot + up * 0.4), 4, 2.4 * size, 13 * size, 60)
	end
	Glow.quad("ring", AQUA, 0.36, function(t)
		local wide = radius * 2.25 * Glow.out(t)
		return flat + up * 0.5, wide, wide, (1 - t) ^ 1.2
	end, nil, { bright = 1.4, near = 1, thick = 0.3 })
	crown(at, radius * 0.8, 11, 3.2 * size, 0.5, ground, 0.04, way)
	chips(at + up * 0.8, 7, 0.45 * size, 50, function(index)
		return around(index * 0.9 + random() * 0.5, (7 + random() * 9) * size, 12 + random() * 9)
	end, ground)
	skirt(at, radius, 14, 2.5 * size)
	Glow.lamp(at + up * 2 * size, LAMP, 24 * size, 3.5, 0.45, 0.05)
end

-- Голем собирает силу: свет стекает по рукам к кулакам, у ног дрожит крошка. spot(кость) отвечает, где она.
local ARMS = { { "ClavL", "ForeL", "HandL", "FingL" }, { "ClavR", "ForeR", "HandR", "FingR" } }
function Golem.charge(spot: (string) -> Vector3, place: () -> Vector3, size: number, seconds: number, going: () -> boolean)
	for _, arm in ARMS do
		for index = 1, 3 do -- свет бежит от плеча к кулаку
			Glow.beam("thread", if index == 3 then PEAK else AQUA, seconds, function(t, beam, first, last)
				if not going() then
					return false
				end
				first.WorldPosition, last.WorldPosition = spot(arm[index]), spot(arm[index + 1])
				local wide = (0.9 + 0.3 * index) * size
				beam.Width0, beam.Width1 = wide, wide
				local lit = math.clamp(t * 3.2 - (index - 1) * 0.7, 0, 1)
				beam.Transparency = NumberSequence.new(1 - lit * (0.55 + 0.15 * index))
				return nil
			end, nil, { face = true, bright = 1.6, near = 1.1 * size, thick = 0.1 })
		end
		Glow.quad("dot", AQUA, seconds, function(t)
			if not going() then
				return nil, 0, 0, 0
			end
			local wide = (1 + 4.2 * t) * size
			return Glow.facing(spot(arm[4])), wide, wide, t
		end, nil, { bright = 1.5, near = 1.5 * size, thick = 0 })
		Glow.tail("stream", AQUA, seconds, 0.18, function(t)
			return spot(arm[4]), if going() then 1.6 * size * math.min(1, t * 2) else 0
		end, nil, 1.3, 0.4)
	end
	local function low(): CFrame?
		return if going() then CFrame.new(place() + up * 0.3) else nil
	end
	local wide = Vector3.new(7, 0.3, 7) * size
	Glow.spray("shard", low, { -- крошка подпрыгивает
		rate = 46,
		seconds = seconds,
		life = { 0.3, 0.55 },
		speed = { 3 * size, 9 * size },
		size = { 0.24 * size, 0.3 * size, 0.16 * size },
		color = Color3.fromRGB(56, 66, 63),
		spread = 12,
		spin = 260,
		pull = -up * 30,
		dark = true,
		area = wide,
		shape = Enum.ParticleEmitterShape.Disc,
	})
	Glow.spray("smoke", low, {
		rate = 16,
		seconds = seconds,
		life = { 0.6, 1.1 },
		speed = { 1 * size, 4 * size },
		size = { 1.2 * size, 2.6 * size, 3.4 * size },
		seen = { 0, 0.35, 0 },
		color = DUST,
		spread = 40,
		spin = 30,
		dark = true,
		area = wide,
		shape = Enum.ParticleEmitterShape.Disc,
	})
	Glow.lamp(function()
		return if going() then (spot("FingL") + spot("FingR")) / 2 else nil
	end, LAMP, 15 * size, 2.5, seconds, 0.7)
end

-- Разлом: земля раскалывается вперёд, и по обе стороны трещины одна за другой встают плиты. way: куда, long и wide: сколько задевает.
function Golem.fissure(at: Vector3, way: Vector3, long: number, wide: number, hands: { Vector3 }, ground: Ground)
	local right, size = way:Cross(up).Unit, wide / 2.9
	local PACE, ROWS = 0.032, 9
	local points = {}
	for index = 0, ROWS do
		local off = if index == 0 or index == ROWS then 0 else (if index % 2 == 0 then 1 else -1) * (0.25 + random() * 0.45) * size
		local spot = at + way * long * (0.1 + 0.9 * index / ROWS) + right * off
		points[index + 1] = ground(spot.X, spot.Z)
	end
	rift(points, 1.5 * size, 2, PACE)
	for _, hand in hands do
		local spot = ground(hand.X, hand.Z)
		flare(spot + up * size, 7.5 * size, 0.2, 2 * size)
		grit(CFrame.new(spot + up * 0.3), 14, size, 30 * size, 50)
	end
	cracks(floorOf(ground, points[2].X, points[2].Z), 8 * size, 1.6)
	for index = 1, ROWS do
		local share, late = index / ROWS, index * PACE
		local middle = points[index + 1]
		for side = -1, 1, 2 do
			local spot = middle + right * side * wide * (0.42 + random() * 0.26)
			local place = CFrame.lookAt(ground(spot.X, spot.Z), spot + way * 9) * CFrame.Angles(-0.28 - random() * 0.2, 0, -side * (0.34 + random() * 0.22)) * CFrame.Angles(0, (random() - 0.5) * 0.9, 0)
			local low = (index + side) % 4 == 0
			thrust(if low then LOW else pick(TALL), place, wide * (0.75 + 1.6 * share ^ 1.3) * (0.8 + random() * 0.45) * (if low then 0.7 else 1), 0.95 - 0.25 * share, late + random() * 0.02)
			dust(Glow.along(spot + up * 0.4, right * side + way * 0.7 + up * 0.5), 2, 2.1 * size, 11 * size, 24, late)
		end
		if index % 2 == 0 then
			grit(CFrame.new(middle + up * 0.4), 7, size, 24 * size, 34, late)
		end
	end
	local last = points[ROWS + 1]
	for index = -1, 1 do -- в конце разлома встают самые высокие: видно, докуда достал удар
		local spot = last + right * index * wide * 0.6 + way * (0.6 - math.abs(index)) * size
		local place = CFrame.lookAt(ground(spot.X, spot.Z), spot + way * 9) * CFrame.Angles(-0.3, 0, -index * 0.32)
		thrust(pick(TALL), place, wide * (if index == 0 then 3.3 else 2.5), 0.85, (ROWS + 1) * PACE)
	end
	task.delay((ROWS + 1) * PACE, function()
		chips(last + up, 6, 0.5 * size, 52, function()
			return (way * (6 + random() * 9) + right * (random() - 0.5) * 20) * size + up * (14 + random() * 10)
		end, ground)
		dust(CFrame.new(last + up * 0.5), 7, 3.2 * size, 15 * size, 55)
		flare(last + up * size, 7 * size, 0.18)
	end)
	Glow.lamp(function(t)
		return at + way * long * math.min(1, t * 2.4) + up * 2 * size
	end, LAMP, 22 * size, 3.5, 0.8, 0.04)
end

-- Нога поднимается для топота: свет стекает по голени к подошве, с неё сыплется крошка.
function Golem.raise(spot: (string) -> Vector3, size: number, seconds: number, going: () -> boolean)
	local leg = { "BUpR", "BLowR", "BFootR" }
	for index = 1, 2 do
		Glow.beam("thread", if index == 2 then PEAK else AQUA, seconds, function(t, beam, first, last)
			if not going() then
				return false
			end
			first.WorldPosition, last.WorldPosition = spot(leg[index]), spot(leg[index + 1])
			beam.Width0, beam.Width1 = 0.5 * size, 0.9 * size
			beam.Transparency = NumberSequence.new(1 - math.clamp(t * 3 - (index - 1) * 0.6, 0, 1) * 0.45)
			return nil
		end, nil, { face = true, bright = 1.6, near = 1.1 * size, thick = 0.1 })
	end
	Glow.quad("dot", AQUA, seconds, function(t)
		if not going() then
			return nil, 0, 0, 0
		end
		local wide = (1.5 + 4 * t) * size
		return Glow.facing(spot("BFootR")), wide, wide, t
	end, nil, { bright = 1.6, near = 1.5 * size, thick = 0 })
	grit(CFrame.new(spot("BFootR")), 10, 0.8 * size, 9 * size, 120)
end

-- Дрожь земли: один топот, и по земле кругом бежит вал низких плит. foot: нога, которая ударила.
function Golem.tremor(at: Vector3, radius: number, ground: Ground, foot: Vector3)
	local flat = floorOf(ground, at.X, at.Z)
	cracks(flat, radius * 2, 1.5)
	cracks(floorOf(ground, foot.X, foot.Z), radius * 0.9, 1.9)
	flare(ground(foot.X, foot.Z) + up * 0.1 * radius, radius * 0.8, 0.2, 2)
	for ring = 1, 3 do
		local far = radius * (0.1 + 0.28 * ring)
		crown(at, far, 4 + 4 * ring, radius * (0.1 + 0.035 * ring), 0.22, ground, 0.07 * (ring - 1))
	end
	Glow.quad("ring", AQUA, 0.45, function(t)
		local wide = radius * 2.2 * Glow.out(t)
		return flat + up * 0.5, wide, wide, (1 - t) ^ 1.2
	end, nil, { bright = 1.3, near = 1, thick = 0.3 })
	skirt(at, radius, 18, radius * 0.24)
	grit(CFrame.new(at + up * 0.4), 24, radius / 9, radius * 2.6, 70)
	Glow.lamp(at + up * 2, LAMP, radius * 2.4, 3, 0.5, 0.05)
end

-- Землетрясение: три толчка, каждый шире и выше прежнего. wave: который.
function Golem.quake(at: Vector3, hands: { Vector3 }, radius: number, wave: number, ground: Ground)
	local size = radius / 10
	for _, hand in hands do
		flare(ground(hand.X, hand.Z) + up * size, (5 + 2 * wave) * size, 0.2, 2)
	end
	local flat = floorOf(ground, at.X, at.Z)
	cracks(flat, radius * 2.1, 1.2 + 0.4 * wave)
	crown(at, radius * 0.84, 8 + 2 * wave, radius * (0.2 + 0.09 * wave), 0.35 + 0.15 * wave, ground)
	if wave > 1 then
		crown(at, radius * 0.5, 4 + 2 * wave, radius * (0.12 + 0.05 * wave), 0.3, ground, 0.03)
	end
	chips(at + up, 4 + 3 * wave, 0.55 * size, 50, function(index)
		return around(index * 0.8 + random() * 0.5, (8 + random() * 14) * size, 14 + random() * 6 * wave)
	end, ground)
	Glow.quad("ring", if wave == 3 then PEAK else AQUA, 0.45, function(t)
		local wide = radius * 2.3 * Glow.out(t)
		return flat + up * 0.5, wide, wide, (1 - t) ^ 1.2
	end, nil, { bright = 1.5, near = 1, thick = 0.3 })
	skirt(at, radius, 12 + 4 * wave, 3.2 * size)
	Glow.lamp(at + up * 3, LAMP, radius * 2.6, 2.5 + wave, 0.6, 0.05)
end

-- Голем вырывает валун из земли и замахивается. hand: где его кисть, seconds: до броска. Дальше камень ведёт Golem.boulder.
function Golem.lift(hand: () -> Vector3, size: number, seconds: number, going: () -> boolean, ground: Ground)
	local wait = seconds * 0.37 -- тут кисть у самой земли
	local long = seconds - wait
	for index = 1, 3 do
		local turn = CFrame.Angles(index * 2.1, index * 1.3, index * 0.7)
		slab(CHIPS[index], long, function(t)
			if not going() then
				return nil, 0, 0
			end
			return CFrame.new(hand()) * CFrame.Angles(t * 1.4, 0, t * 0.6) * CFrame.new(around(index * 2.1, 0.22 * size)) * turn, size * 0.95 * math.min(1, 0.5 + t * 2), 0
		end, wait)
	end
	Glow.quad("dot", AQUA, long, function(t)
		if not going() then
			return nil, 0, 0, 0
		end
		return Glow.facing(hand()), 4.4 * size, 4.4 * size, 0.7 * t
	end, wait, { bright = 1.3, thick = 0 })
	task.delay(wait, function()
		if not going() then
			return
		end
		local at = ground(hand().X, hand().Z)
		cracks(floorOf(ground, at.X, at.Z), 4.5 * size, 1.1)
		grit(CFrame.new(at + up * 0.3), 16, 0.8 * size, 15 * size, 50)
		dust(CFrame.new(at + up * 0.3), 4, 1.8 * size, 8 * size, 60)
		chips(at + up * 0.4 * size, 5, 0.16 * size, 50, function(index)
			return around(index * 1.3 + random() * 0.5, (2 + random() * 3) * size, 9 + random() * 7)
		end, ground)
	end)
end

-- Валун в полёте. look каждый кадр отвечает, где он и как повёрнут. Нет места: разбился.
function Golem.boulder(look: () -> CFrame?, size: number, seconds: number)
	for index = 1, 3 do -- три обломка, сросшиеся в один камень
		local turn = CFrame.Angles(index * 2.1, index * 1.3, index * 0.7)
		slab(CHIPS[index], seconds, function()
			local at = look()
			return at and at * CFrame.new(around(index * 2.1, 0.22 * size)) * turn, size * 0.95, 0
		end)
	end
	Glow.quad("dot", AQUA, seconds, function()
		local at = look()
		return at and Glow.facing(at.Position), 4.4 * size, 4.4 * size, 0.55
	end, nil, { bright = 1.2, thick = 0 })
	Glow.tail("thread", AQUA, seconds, 0.22, function()
		local at = look()
		return if at then at.Position else Vector3.zero, if at then 0.9 * size else 0
	end, nil, 1.6, 0.3)
	Glow.spray("smoke", function()
		return look()
	end, {
		rate = 40,
		seconds = seconds,
		life = { 0.4, 0.8 },
		speed = { 0, 2 },
		size = { 1.2 * size, 2 * size, 2.6 * size },
		seen = { 0.5, 0.35, 0 },
		color = DUST,
		spread = 180,
		spin = 40,
		dark = true,
	})
end

-- Валун разбился о землю или о врага.
function Golem.crash(at: Vector3, radius: number, ground: Ground)
	local size = radius / 5
	cracks(floorOf(ground, at.X, at.Z), radius * 1.9, 1.3)
	flare(at + up * size, 7 * size, 0.18, 2)
	crown(at, radius * 0.6, 7, 2.1 * size, 0.4, ground)
	chips(at + up * size, 9, 0.6 * size, 50, function(index)
		return around(index * 0.7 + random() * 0.5, (6 + random() * 11) * size, 12 + random() * 12)
	end, ground)
	grit(CFrame.new(at + up * 0.5), 22, size, 30 * size, 65)
	skirt(at, radius, 11, 2.4 * size)
	dust(CFrame.new(at + up * 0.5), 6, 3 * size, 14 * size, 50)
	Glow.lamp(at + up * 2, LAMP, 20 * size, 3, 0.4, 0.05)
end

-- Следы удара на том, кого задел голем: сколы и пыль.
function Golem.crumble(at: Vector3, size: number)
	flare(at, 3.6 * size, 0.14, 2 * size)
	grit(CFrame.new(at), 9, 0.8 * size, 17 * size, 180)
	dust(CFrame.new(at), 2, 1.5 * size, 7 * size, 180)
end

-- Рывок: голем таранит плечом, из-под ног летят камни и пыль.
function Golem.dash(body: () -> CFrame, size: number, seconds: number, ground: Ground)
	for index = -1, 1 do
		Glow.tail(if index == 0 then "stream" else "thread", if index == 0 then AQUA else PEAK, seconds, 0.3, function(t)
			return body() * Vector3.new(index * 1.9 * size, (3.4 - math.abs(index)) * size, 0), (if index == 0 then 2.4 else 0.8) * size * (1 - 0.6 * t)
		end, nil, 1.3, 0.4)
	end
	for index = 0, 4 do
		task.delay(index * seconds / 5, function()
			local at = body()
			local spot = ground(at.X, at.Z)
			dust(Glow.along(spot + up * 0.4, at.ZVector + up * 0.6), 3, 2.4 * size, 10 * size, 40)
			grit(Glow.along(spot + up * 0.3, at.ZVector + up), 6, 0.9 * size, 20 * size, 40)
		end)
	end
end

return Golem
