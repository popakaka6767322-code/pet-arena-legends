-- Затмение: ультимейт теневой пантеры на охоте. Только картинка: чёрный диск в небе, дорога тени по земле, когти, которые её рвут.
-- Дым, порезы и искры берёт из ShadowPanther.luau. Когда что происходит, решает trials/wolf/Scene.luau.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")

local Glow = require(script.Parent.Parent.Glow)
local Panther = require(script.Parent.ShadowPanther)

local CORE, EDGE, VIOLET, DEEP, INK, MIST, LAMP = Panther.CORE, Panther.EDGE, Panther.VIOLET, Panther.DEEP, Panther.INK, Panther.MIST, Panther.LAMP
local up = Vector3.yAxis
local random = math.random

type Ground = (number, number) -> (Vector3, Vector3)

local Eclipse = { prepare = Glow.prepare, ready = Glow.ready }

local function around(angle: number, radius: number, height: number?): Vector3
	return Vector3.new(math.cos(angle) * radius, height or 0, math.sin(angle) * radius)
end
local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- Свет гаснет, пока going отвечает «да», потом быстро возвращается. deep: насколько темно в каждую секунду.
function Eclipse.dim(going: () -> boolean, deep: () -> number)
	local shade = Instance.new("ColorCorrectionEffect")
	shade.Parent = Lighting
	local left, last = 1, 0
	local step
	step = RunService.PreRender:Connect(function(dt)
		if going() then
			last = deep()
		else
			left -= dt / 0.8
		end
		if left <= 0 then
			step:Disconnect()
			shade:Destroy()
			return
		end
		local now = last * smooth(left)
		shade.Brightness, shade.Contrast, shade.Saturation = -0.19 * now, 0.2 * now, -0.1 * now
		shade.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(158, 138, 226), now)
	end)
end

-- Швы на теле разгораются. times: во сколько раз в каждую секунду, nil: пора вернуть как было.
function Eclipse.kindle(model: Model, times: () -> number?)
	local usual = {}
	for _, inside in model:GetDescendants() do
		if inside:IsA("SurfaceAppearance") then
			usual[inside] = inside.EmissiveStrength
		end
	end
	local step
	step = RunService.PreRender:Connect(function()
		local now = times()
		for surface, strength in usual do
			surface.EmissiveStrength = strength * (now or 1)
		end
		if not now or not model.Parent then
			step:Disconnect()
		end
	end)
end

-- Блеск в глазу: тонкий луч поперёк экрана и мягкий свет. spot: где глаз.
function Eclipse.glint(spot: () -> Vector3, size: number, seconds: number)
	for layer = 1, 2 do
		Glow.quad("needle", if layer == 1 then VIOLET else CORE, seconds, function(t)
			local shine = math.sin(math.min(1, t * 1.1) * math.pi) ^ 0.7
			return Glow.facing(spot(), math.pi / 2 + 0.1), (if layer == 1 then 0.5 else 0.2) * size * shine, (if layer == 1 then 5.5 else 3.6) * size * (0.4 + 0.6 * shine), shine
		end, nil, { bright = if layer == 1 then 1.8 else 2.4, near = 0.5 + 0.1 * layer, thick = 0 })
	end
	Glow.quad("dot", EDGE, seconds, function(t)
		local wide = 1.3 * size * Glow.hold(t, 0.25, 0.4)
		return Glow.facing(spot()), wide, wide, 0.9
	end, nil, { bright = 1.5, near = 0.5, thick = 0.2 })
end

-- Чёрный диск над лесом: вокруг него тонкая кайма и корона. at: где в небе, rise: от 0 до 1, насколько закрыл солнце, nil: кончилось.
function Eclipse.disc(at: Vector3, radius: number, rise: () -> number?)
	local last, gone = 0, 0
	local before = os.clock()
	local function now(): number
		local value = rise()
		if value then
			last, before = value, os.clock()
			gone = 0
		else
			gone = (os.clock() - before) / 0.7
		end
		return last * (1 - math.min(1, gone))
	end
	local seen = 0
	local function draw(picture: string, color: Color3, wide: number, spin: number, look: any, strength: number)
		Glow.quad(picture, color, 8, function(t)
			if gone >= 1 then
				return nil, 0, 0, 0
			end
			local across = 2 * radius * wide * (1 + 0.012 * math.sin(t * 50 * (1 + spin)))
			return Glow.facing(at, spin * t * 8), across, across, strength * seen
		end, nil, look)
	end
	Glow.each(8, function()
		seen = smooth(now())
		return if gone >= 1 then false else nil
	end)
	draw("dot", DEEP, 4.6, 0, { bright = 1.1, thick = 0.5 }, 0.9) -- зарево
	draw("dot", VIOLET, 2.6, 0, { bright = 1.2, near = 2, thick = 0.4 }, 0.8)
	draw("corona", VIOLET, 1 / 0.6, 0.05, { bright = 2, near = 4, thick = 0.2 }, 1)
	draw("corona", EDGE, 1.06 / 0.6, -0.035, { bright = 1.6, near = 6, thick = 0 }, 0.9)
	draw("disc", Color3.fromRGB(3, 1, 8), 1.06 / 0.6, 0, { dark = true, near = 8 }, 1)
	for layer = 1, 2 do -- кайма: тонкая и почти белая, с одной стороны ярче
		Glow.arc("needle", if layer == 1 then EDGE else CORE, 8, function(t)
			local half = math.pi * (if layer == 1 then 0.98 else 0.5)
			local plane = Glow.facing(at) * CFrame.Angles(0, 0.9 + 0.02 * t, 0)
			return plane, radius * 1.02, -half, half, radius * (if layer == 1 then 0.1 else 0.16), if gone >= 1 then 0 else Glow.window(-0.02, 1.02, if layer == 1 then 0.1 else 0.45, seen)
		end, nil, { bright = 2.6, near = 10, thick = 0, segments = 40 })
	end
	Glow.quad("star", CORE, 8, function(t) -- последний луч солнца на краю
		local value = math.clamp(1 - math.abs(last - 0.72) / 0.28, 0, 1) * (1 - math.min(1, gone))
		if gone >= 1 then
			return nil, 0, 0, 0
		end
		local spot = Glow.facing(at) * Vector3.new(radius * 0.72, 0, -radius * 0.72)
		return Glow.facing(spot, 0.3), radius * 2.4 * value, radius * 2.4 * value, value
	end, nil, { bright = 2.4, near = 12, thick = 0 })
end

-- Дорога тени: от лап пантеры к врагам бежит неровная тёмная полоса, по краям тонкий свет, а вокруг врагов набирается озеро.
-- seconds: за сколько добегает, hold: сколько лежит потом, going: не пропустил ли игрок.
function Eclipse.creep(from: Vector3, to: Vector3, size: number, radius: number, seconds: number, hold: number, ground: Ground, going: () -> boolean)
	local flat = (to - from) * Vector3.new(1, 0, 1)
	local way, long = flat.Unit, flat.Magnitude
	local right = way:Cross(up).Unit
	local count = math.clamp(math.ceil(long / (2.4 * size)), 5, 14)
	local bend = (random() - 0.5) * 3 * size
	local function path(share: number): Vector3
		return from + way * long * share + right * (bend * math.sin(share * math.pi * 1.6) + 0.7 * size * math.sin(share * 17))
	end
	local function lying(spot: Vector3, toward: Vector3): CFrame
		local at, normal = ground(spot.X, spot.Z)
		return CFrame.fromMatrix(at, toward:Cross(normal).Unit, normal)
	end
	-- под тенью свет чуть шире неё: в темноте виден только её край
	local function shine(flat: CFrame, wide: number, deep: number, last: number, wait: number)
		Glow.quad("smoke", VIOLET, last, function(t)
			local grow = Glow.out(math.min(1, t * last * 6))
			return flat * CFrame.new(0, 0.06, 0), (wide * 1.1 + 1.9 * size) * grow, (deep * 1.05 + 1.2 * size) * grow, Glow.hold(t, 0.04, 0.4) * (0.75 + 0.25 * math.sin(t * last * 9 + wait * 20))
		end, wait, { bright = 1.5, near = 0.2, thick = 0.5 })
	end
	for index = 0, count do
		local share = index / count
		local late = share ^ 0.8 * seconds
		local wide = (5.5 + 3 * share + random() * 1.5) * size
		local deep = 1.9 * long / count + 2.6 * size
		shine(lying(path(share), way), wide, deep, hold + seconds - late, late)
		Panther.blot(lying(path(share), way), wide, deep, hold + seconds - late, 0.95, late)
		if index % 2 == 1 and index < count then -- рукава в стороны
			local side = if index % 4 == 1 then 1 else -1
			local toward = (way * 0.7 + right * side).Unit
			for step = 1, 3 do
				local spot = path(share) + toward * step * 2.3 * size
				shine(lying(spot, toward), (3.4 - 0.7 * step) * size, 4.2 * size, hold + seconds - late - 0.05 * step, late + 0.06 * step)
				Panther.blot(lying(spot, toward), (3.4 - 0.7 * step) * size, 4.2 * size, hold + seconds - late - 0.05 * step, 0.85, late + 0.06 * step)
			end
		end
		task.delay(late, function()
			if going() then
				local at = ground(path(share).X, path(share).Z)
				Panther.smoke(CFrame.new(at + up * 0.5 * size), 3, 2 * size, 5 * size, 70)
				Panther.sparks(at + up * 0.4 * size, 4, 0.9 * size, 9 * size)
			end
		end)
	end
	for side = -1, 1, 2 do -- светлая кромка бежит впереди тени
		for layer = 1, 2 do
			Glow.tail(if layer == 1 then "flow" else "thread", if layer == 1 then VIOLET else CORE, seconds, 0.6, function(t)
				local share = t ^ 1.25
				local spot = path(share) + right * side * (2.1 + 0.9 * share + 0.4 * math.sin(t * 23 + side)) * size
				return ground(spot.X, spot.Z) + up * 0.35 * size, if going() then (if layer == 1 then 1.5 else 0.5) * size else 0
			end, nil, if layer == 1 then 1.9 else 2.6, if layer == 1 then 0.5 else 0.1)
		end
	end
	-- озеро тени под врагами
	local pool = lying(to, way)
	local all = seconds * 0.45 + hold
	shine(pool, radius * 2.3, radius * 2.3, all, seconds * 0.5)
	for layer = 1, 3 do
		local turn = random() * 6
		Glow.quad(if layer == 2 then "dot" else "smoke", INK, all, function(t)
			local grow = Glow.out(math.min(1, t * all / (seconds * 0.5)))
			local across = radius * 2.7 * grow * (if layer == 2 then 0.9 else 1)
			return pool * CFrame.new(0, 0.12 * layer, 0) * CFrame.Angles(0, turn + (layer - 2) * t, 0), across, across, 0.95 * Glow.hold(t, 0.03, 0.3)
		end, seconds * 0.55, { dark = true, near = 0.5 })
	end
	Glow.spray("ember", pool * CFrame.new(0, 0.5, 0), {
		rate = 55,
		seconds = math.max(0.1, hold * 0.7),
		life = { 0.7, 1.5 },
		speed = { 2 * size, 8 * size },
		size = { 0.34 * size, 0.26 * size, 0 },
		color = Panther.COOL,
		bright = 2.3,
		spread = 20,
		drag = 0.6,
		area = Vector3.new(radius * 1.8, 0.3, radius * 1.8),
		shape = Enum.ParticleEmitterShape.Disc,
		wait = seconds * 0.7,
	})
	Glow.spray("smoke", pool * CFrame.new(0, 0.6, 0), {
		rate = 26,
		seconds = math.max(0.1, hold * 0.7),
		life = { 0.8, 1.4 },
		speed = { size, 4 * size },
		size = { 1.6 * size, 3.4 * size, 4 * size },
		seen = { 0, 0.6, 0.4, 0 },
		color = { INK, MIST, MIST },
		spread = 30,
		spin = 20,
		dark = true,
		area = Vector3.new(radius * 2, 0.4, radius * 2),
		shape = Enum.ParticleEmitterShape.Disc,
		wait = seconds * 0.6,
	})
end

-- Удар: когти величиной с поляну рвут озеро тени, из него встают клинки, и тень захлопывается. way: куда бьёт, soft: меньше мельканий.
function Eclipse.strike(at: Vector3, normal: Vector3, way: Vector3, radius: number, ground: Ground, soft: boolean)
	local size = radius / 13
	local flat = CFrame.fromMatrix(at, way:Cross(normal).Unit, normal)
	local right = way:Cross(up).Unit
	Glow.blink(soft, Color3.fromRGB(226, 206, 255))
	-- след двух лап в воздухе: по три когтя крест-накрест, во всю поляну
	for side = -1, 1, 2 do
		for index = 1, 3 do
			local off, long = (index - 2) * 5.4 * size, 19 * size
			Panther.rip(function(): CFrame
				return Glow.facing(at + up * 7.5 * size, math.rad(36) * side) * CFrame.new(off - long, 0, 0)
			end, long, -1.02, 1.02, 7.5 * size, 0.55, 1, (if side == 1 then 0.1 else 0) + index * 0.03, 6 * size)
		end
	end
	-- борозды по земле прочь от пантеры
	for index = -3, 3 do
		local long = radius * (2.7 - 0.22 * math.abs(index))
		for layer = 1, 3 do
			Glow.quad("needle", ({ INK, VIOLET, CORE })[layer], if layer == 1 then 2.4 else 1.1, function(t)
				local grow = Glow.out(math.min(1, t * (if layer == 1 then 14 else 6)))
				return flat * CFrame.new(index * 0.27 * radius, 0.3 + 0.08 * layer, 0) * CFrame.Angles(0, -index * 0.06, 0), ({ 4.6, 3, 1.1 })[layer] * size * (1 - t) ^ 1.1, long * grow, 1 - t * t
			end, 0.04 + math.abs(index) * 0.02, { dark = layer == 1, bright = ({ 1, 2, 2.8 })[layer], near = 1 + layer * 0.3, thick = ({ 1, 0.5, 0 })[layer] })
		end
	end
	-- клинки тени: дальние выше
	for index = 1, 26 do
		local angle, far = index * 2.4, radius * math.sqrt(index / 26) * 1.05
		local spot = at + around(angle, far)
		local foot = ground(spot.X, spot.Z)
		local out = (around(angle, 1) + way * 0.8) * 0.28
		local tall = (7 + random() * 9) * size * (1.25 - 0.5 * far / radius)
		Panther.blade(CFrame.new(foot) * CFrame.Angles(out.Z, 0, -out.X), 3.4 * size, tall, 0.75 + random() * 0.25, 0.05 + 0.16 * far / radius + random() * 0.05)
	end
	local turn = random() * 6
	Glow.quad("burst", CORE, 0.28, function(t)
		local wide = 52 * size * (0.35 + 0.65 * Glow.out(t))
		return Glow.facing(at + up * 4 * size, turn), wide, wide, (1 - t) ^ 1.5
	end, nil, { bright = 1.9, near = 7 * size, thick = 0 })
	Glow.quad("star", CORE, 0.5, function(t)
		local wide = 46 * size * (1 - t) ^ 0.7
		return Glow.facing(at + up * 5 * size, 0.2), wide, wide, 1 - t
	end, nil, { bright = 2.2, near = 8 * size, thick = 0 })
	Glow.quad("ring", EDGE, 0.5, function(t)
		local wide = radius * 3.2 * Glow.out(t)
		return flat + normal * 0.4, wide, wide, (1 - t) ^ 1.3
	end, nil, { bright = 1.6, near = 1.5, thick = 0.3 })
	for index = 1, 24 do -- вал тени по земле
		local angle = index * math.pi / 12 + random() * 0.2
		Panther.smoke(Glow.along(at + around(angle, 4 * size, 1.4 * size), around(angle, 1, 0.16)), 1, 6.5 * size, 52 * size, 8)
	end
	Panther.smoke(CFrame.new(at + up * 2 * size), 16, 5.5 * size, 26 * size, 60, 0.05)
	Panther.sparks(at + up * 2 * size, 70, 2 * size, 75 * size)
	Glow.spray("tear", CFrame.new(at + up * size), {
		count = 34,
		life = { 0.25, 0.6 },
		speed = { 30 * size, 78 * size },
		size = { 2.6 * size, 3.2 * size, 0 },
		squash = 1.2,
		color = Panther.COOL,
		bright = 1.6,
		spread = 70,
		drag = 2.6,
		along = true,
		near = 2,
	})
	Panther.blot(flat, radius * 2.7, radius * 2.7, 2.6, 0.9) -- на земле остаётся мягкий сумрак
	Glow.spray("ember", CFrame.new(at + up), {
		rate = 48,
		seconds = 1.8,
		life = { 1, 2.2 },
		speed = { 3 * size, 12 * size },
		size = { 0.4 * size, 0.3 * size, 0 },
		color = Panther.COOL,
		bright = 2.3,
		spread = 30,
		drag = 0.8,
		pull = up * 1.5,
		area = Vector3.new(radius * 1.8, 0.3, radius * 1.8),
		shape = Enum.ParticleEmitterShape.Disc,
		wait = 0.2,
	})
	Glow.lamp(at + up * 6 * size - way * 3 * size, LAMP, 60, 6, 1.1, 0.02)
	Glow.lamp(at + right * radius * 0.5 + up * 3 * size, LAMP, 34 * size, 3, 1.6, 0.05)
end

-- Где в небе висит диск, если смотреть из from вдоль way.
function Eclipse.sky(from: Vector3, way: Vector3): (Vector3, number)
	return from + way * 300 + up * 178, 54
end

return Eclipse
