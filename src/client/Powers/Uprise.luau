-- Восстание горы: ультимейт каменного голема на охоте. Только картинка: столбы от первого удара, гребень от второго, стена скал от третьего.
-- Глыбы, пыль и трещины берёт из StoneGolem.luau. Когда что происходит, решает trials/wolf/Scene.luau.
local Glow = require(script.Parent.Parent.Glow)
local Golem = require(script.Parent.StoneGolem)

local up = Vector3.yAxis
local random = math.random
local WHITE = Color3.new(1, 1, 1)
local PEAK = Color3.fromRGB(190, 255, 240)
local DUST = Color3.fromRGB(134, 129, 114)
local LAMP = Color3.fromRGB(226, 240, 240) -- бирюзовый нельзя: трава под ним кислотная
local AQUA, TALL, LOW = Golem.AQUA, Golem.TALL, Golem.LOW

type Ground = (number, number) -> Vector3

local Uprise = { prepare = Golem.prepare, ready = Golem.ready }

local function around(angle: number, radius: number, height: number?): Vector3
	return Vector3.new(math.cos(angle) * radius, height or 0, math.sin(angle) * radius)
end

-- Камни отрываются от земли, висят вокруг голема и дрожат, а с последним ударом падают. free: когда отпустить.
function Uprise.lift(place: () -> Vector3, size: number, seconds: number, going: () -> boolean)
	for index = 1, 13 do
		local angle, far = index * 2.4, (4.4 + random() * 4.5) * size
		local high, late = (1.2 + random() * 4.6) * size, random() * 0.35 * seconds
		local scale, spin = (0.3 + random() * 0.45) * size, CFrame.Angles(random() * 6, random() * 6, 0)
		local all = seconds + 0.5 - late
		local drop: number? = nil
		Golem.slab(6 + index % 3 + 1, all, function(t)
			local now = t * all
			if not going() then
				drop = drop or now
			end
			local rise = Glow.out(math.min(1, now / (seconds * 0.7)))
			local fall = if drop then 60 * (now - drop) ^ 2 else 0
			local tremble = around(now * 47 + index, 0.05 * size)
			local at = place() + around(angle + now * 0.35, far) + tremble
			return CFrame.new(at + up * (high * rise - 0.5 * size - fall)) * spin * CFrame.Angles(now * 0.5, now * 0.3, 0), scale, 0
		end, late)
	end
end

-- Луч света из трещины вверх.
local function shaft(at: Vector3, wide: number, tall: number, seconds: number, wait: number?)
	for layer = 1, 2 do
		Glow.beam("tear", if layer == 1 then AQUA else PEAK, seconds, function(t, beam, first, last)
			first.WorldPosition, last.WorldPosition = at + up * tall * Glow.out(math.min(1, t * 2.5)), at - up
			local across = wide * (if layer == 1 then 1 else 0.45) * (1 - t) ^ 0.7
			beam.Width0, beam.Width1 = across, across
			beam.Transparency = NumberSequence.new(1 - (1 - t) ^ 1.2)
		end, wait, { face = true, bright = if layer == 1 then 1.5 else 2.3, thick = if layer == 1 then 0.35 else 0.1, near = layer })
	end
end

-- Первый удар: по бокам голема встают столбы, не выше его самого. hold: сколько стоят, hand: с какой стороны потом камера, там они ниже.
function Uprise.pillars(at: Vector3, fist: Vector3, way: Vector3, tall: number, hold: number, hand: number, ground: Ground)
	local right, size = way:Cross(up).Unit, tall / 7.4
	local spot = ground(fist.X, fist.Z)
	Golem.cracks(CFrame.new(spot), 17 * size, 2.4)
	Golem.flare(spot + up * size, 10 * size, 0.22, 2 * size)
	Golem.grit(CFrame.new(spot + up * 0.4), 24, 1.2 * size, 34 * size, 60)
	Golem.dust(CFrame.new(spot + up * 0.5), 8, 3.4 * size, 18 * size, 75)
	for side = -1, 1, 2 do
		for index = 1, 4 do
			local off = at + right * side * (6.6 + index * 0.9 + random() * 0.6) * size + way * (index * 2.6 - (if side == hand then 1.5 else 5.5)) * size
			local foot = ground(off.X, off.Z)
			local late = 0.03 + index * 0.05 + (if side > 0 then 0 else 0.06)
			local place = CFrame.lookAt(foot, foot + way) * CFrame.Angles((random() - 0.5) * 0.2, (random() - 0.5) * 1.2, -side * (0.1 + random() * 0.18))
			Golem.thrust(TALL[(index + (if side > 0 then 0 else 2)) % #TALL + 1], place, tall * (0.5 + 0.13 * index) * (if side == hand then 0.55 else 1.1), hold - late + random() * 0.3, late)
			Golem.dust(CFrame.new(foot + up * 0.4), 2, 2.8 * size, 12 * size, 50, late)
			shaft(foot, 2.4 * size, tall * 0.9, 0.32, late)
		end
	end
	Glow.lamp(at + up * 4 * size, LAMP, 34 * size, 3.5, 0.7, 0.05)
end

-- Второй удар: от кулака к врагам бежит неровный каменный гребень. to: докуда.
function Uprise.ridge(fist: Vector3, to: Vector3, tall: number, seconds: number, hold: number, ground: Ground)
	local size = tall / 7.4
	local flat = (to - fist) * Vector3.new(1, 0, 1)
	local way, long = flat.Unit, flat.Magnitude
	local right = way:Cross(up).Unit
	local count = math.clamp(math.ceil(long / (2.1 * size)), 6, 13)
	local pace = seconds / count
	local points = {}
	for index = 0, count do
		local off = if index == 0 then 0 else (if index % 2 == 0 then 1 else -1) * (0.3 + random() * 0.8) * size
		local spot = fist + way * long * index / count + right * off
		points[index + 1] = ground(spot.X, spot.Z)
	end
	Golem.rift(points, 2.2 * size, 2.6, pace)
	Golem.flare(points[1] + up * size, 10 * size, 0.22, 2 * size)
	Golem.cracks(CFrame.new(points[1]), 13 * size, 2)
	for index = 1, count do
		local share, late = index / count, index * pace
		for side = -1, 1, 2 do
			local spot = points[index + 1] + right * side * (1 + random() * 0.9) * size
			local foot = ground(spot.X, spot.Z)
			local low = (index + side) % 5 == 0
			local place = CFrame.lookAt(foot, foot + way) * CFrame.Angles(-0.25 - random() * 0.25, (random() - 0.5) * 0.8, -side * (0.22 + random() * 0.25))
			Golem.thrust(if low then LOW else TALL[random(#TALL)], place, tall * (0.28 + 0.34 * share) * (0.75 + random() * 0.5), hold - late, late)
		end
		local middle = points[index + 1]
		Golem.dust(Glow.along(middle + up * 0.5, way + up * 0.8), 3, 2.7 * size, 14 * size, 50, late)
		if index % 2 == 0 then
			Golem.grit(CFrame.new(middle + up * 0.4), 8, 1.1 * size, 30 * size, 40, late)
		end
	end
	Glow.lamp(function(t)
		return fist + way * long * math.min(1, t * 1.5) + up * 3 * size
	end, LAMP, 30 * size, 3.5, seconds * 1.5, 0.04)
end

-- Одна скала стены: вырастает, стоит, потом оседает или валится вперёд, прочь от голема. high: высота, topple: валится.
local function cliff(index: number, foot: CFrame, high: number, late: number, topple: boolean, ground: Ground)
	local size = high / Golem.tall(index)
	local stands = (if topple then 1.05 else 1.3) + random() * 0.25
	local falls, rests = 0.62 + random() * 0.14, if topple then 1.5 else 2.2
	local all = stands + falls + rests + 0.6
	local thud = false
	Golem.slab(index, all, function(t)
		local now = t * all
		local grow = 1 - math.exp(-now * 12) * math.cos(now * 9)
		local after = math.clamp((now - stands) / falls, 0, 1)
		local sink = math.max(0, now - stands - falls - rests) / 0.6
		local heat = math.exp(-now * 0.55)
		if topple then
			if after >= 1 and not thud then -- грохнулась
				thud = true
				local top = foot * CFrame.Angles(-1.35, 0, 0) * Vector3.new(0, high * 0.6, 0)
				for part = 1, 3 do
					local spot = (foot.Position):Lerp(top, part / 3)
					Golem.dust(CFrame.new(ground(spot.X, spot.Z) + up), 3, high * 0.24, high * 0.9, 80)
				end
			end
			return foot * CFrame.new(0, high * (grow - 1) - high * 0.3 * sink, 0) * CFrame.Angles(-1.32 * after ^ 2.4, 0, 0), size, heat
		end
		local low = 1 - 0.8 * after * after * (3 - 2 * after) -- от скалы остаётся невысокий гребень
		return foot * CFrame.new(0, high * (grow - 1 - (1 - low) - 0.3 * sink), 0), size, heat
	end, late)
end

-- Последний удар: из земли под врагами встаёт стена скал. fists: кулаки голема, at: середина, way: прочь от голема, radius: докуда достаёт, tall: рост голема.
function Uprise.wall(fists: { Vector3 }, at: Vector3, normal: Vector3, way: Vector3, radius: number, tall: number, ground: Ground, soft: boolean)
	local right, size = way:Cross(up).Unit, radius / 13
	local flat = CFrame.fromMatrix(at, way:Cross(normal).Unit, normal)
	local big = tall / 7.4
	Glow.blink(soft, Color3.fromRGB(206, 255, 240))
	for _, fist in fists do
		local spot = ground(fist.X, fist.Z)
		Golem.flare(spot + up * big, 13 * big, 0.24, 2 * big)
		Golem.cracks(CFrame.new(spot), 12 * big, 2.2)
		Golem.dust(CFrame.new(spot + up * 0.5), 6, 3.2 * big, 20 * big, 75)
		local points = { spot }
		local off = at + right * (fist - at):Dot(right) * 2.2 - way * radius * 0.55
		for index = 1, 5 do
			local mid = spot:Lerp(off, index / 5) + right * (random() - 0.5) * 3 * big
			points[index + 1] = ground(mid.X, mid.Z)
		end
		Golem.rift(points, 2 * big, 2.4, 0.016)
	end

	-- ряды: ближний ниже всех, дальний выше голема втрое. Края подковой загнуты к голему
	local half = radius * 1.3
	for row, share in { 0.75, 1.4, 2.2, 3.1 } do
		local high = tall * share
		local count = math.clamp(math.ceil(2 * half / (high * 0.44)), 5, 9)
		local deep = radius * (-0.55 + 0.4 * (row - 1))
		for index = 1, count do
			local along = (index - 0.5 + (if row % 2 == 0 then 0.25 else -0.25) + (random() - 0.5) * 0.4) / count * 2 - 1
			local spot = at + right * along * half * (0.85 + 0.06 * row) + way * (deep - 0.3 * radius * along * along + (random() - 0.5) * 0.12 * radius)
			local foot = ground(spot.X, spot.Z)
			local late = 0.1 * (row - 1) + 0.07 * math.abs(along) + random() * 0.04
			local mine = high * (1 - 0.34 * along * along) * (0.8 + random() * 0.42)
			local kind = if row == 1 and index % 3 == 0 then LOW else TALL[(index + row * 2) % #TALL + 1]
			if kind == LOW then
				mine *= 0.7
			end
			local face = CFrame.lookAt(foot, foot + way + right * along * 0.5)
			local place = face * CFrame.Angles(-0.04 - 0.05 * row - random() * 0.12, 0, -along * 0.25 + (random() - 0.5) * 0.16) * CFrame.Angles(0, (random() - 0.5) * 0.5, 0)
			cliff(kind, place, mine, late, row == 4 or (row == 3 and index % 2 == 0), ground)
			Golem.dust(CFrame.new(foot + up * 0.5), 2, 3.4 * size, 17 * size, 60, late)
			if (index + row) % 2 == 0 then
				shaft(foot, 3.6 * size, mine * 1.25, 0.42, late)
			end
			if row < 3 then
				Golem.grit(CFrame.new(foot + up * 0.5), 9, 1.5 * size, 46 * size, 36, late)
			end
		end
	end

	-- свет в корнях: короткий, белый
	local turn = random() * 6
	Glow.quad("burst", WHITE, 0.26, function(t)
		local wide = 50 * size * (0.35 + 0.65 * Glow.out(t))
		return Glow.facing(at + up * 3 * size, turn), wide, wide, (1 - t) ^ 1.5
	end, nil, { bright = 1.7, near = 5 * size, thick = 0 })
	for index = 1, 2 do
		Glow.quad("ring", if index == 1 then PEAK else AQUA, 0.4 + 0.25 * index, function(t)
			local wide = radius * (2.3 + 0.7 * index) * Glow.out(t)
			return flat + normal * (0.3 + 0.2 * index), wide, wide, (1 - t) ^ 1.3
		end, (index - 1) * 0.05, { bright = 1.5, near = 1.5, thick = 0.3 })
	end
	Golem.cracks(flat, radius * 3, 5)
	Glow.quad("dot", Color3.fromRGB(14, 20, 19), 7, function(t) -- развороченная земля
		return flat + normal * 0.12, radius * 2.7, radius * 2.7, math.min(0.6, (1 - t) * 2)
	end, nil, { dark = true })

	-- обломки взлетают выше скал и сыплются
	Golem.chips(at + up * 2, 16, 1.25 * size, 48 * size, function(index)
		return around(index * 0.79 + random() * 0.5, (6 + random() * 17) * size, (26 + random() * 22) * size) + way * 6 * size
	end, ground, 0.08)
	Golem.grit(CFrame.new(at + up), 60, 2 * size, 74 * size, 62, 0.05)
	for index = 1, 24 do -- вал пыли по земле
		local angle = index * math.pi / 12 + random() * 0.2
		Golem.dust(Glow.along(at + around(angle, 4 * size, 1.4 * size), around(angle, 1, 0.14)), 1, 6.5 * size, 50 * size, 6)
	end
	Glow.spray("smoke", CFrame.new(at + way * 2 * size + up * size), { -- за скалами поднимается пыль
		rate = 15,
		seconds = 1.9,
		life = { 1.4, 2.5 },
		speed = { 5 * size, 15 * size },
		size = { 4 * size, 9 * size, 13 * size },
		seen = { 0, 0.42, 0.25, 0 },
		color = DUST,
		spread = 20,
		drag = 0.9,
		spin = 20,
		dark = true,
		area = Vector3.new(radius * 1.8, 1, radius * 1.1),
		shape = Enum.ParticleEmitterShape.Disc,
		wait = 0.12,
	})
	Glow.spray("ember", CFrame.new(at + up), { -- искры из остывающих трещин
		rate = 42,
		seconds = 3.6,
		life = { 1, 2.3 },
		speed = { 3 * size, 12 * size },
		size = { 0.36 * size, 0.28 * size, 0 },
		color = { PEAK, AQUA, Color3.fromRGB(4, 90, 76) },
		bright = 2.3,
		spread = 30,
		drag = 0.8,
		pull = up * 1.5,
		area = Vector3.new(radius * 1.7, 0.3, radius * 1.7),
		shape = Enum.ParticleEmitterShape.Disc,
		wait = 0.3,
	})
	Glow.lamp(at - way * radius * 0.7 + up * 5 * size, LAMP, 60, 5, 1.3, 0.02)
	Glow.lamp(at + up * 2 * size, LAMP, 30 * size, 2.4, 4.5, 0.05)
end

return Uprise
