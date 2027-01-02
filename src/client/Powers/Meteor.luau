-- Падение метеорита: ультимейт лавового волка на охоте. Только картинка: камень в небе, огненный хвост, взрыв, воронка.
-- Огонь тут не нарисован формулами, а посчитан в объёме (models/src/fx/fire_sim.py): blast это клуб огня в воздухе, lick вспышка от земли.
-- Когда что происходит, решает trials/wolf/Scene.luau.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Creature = require(script.Parent.Parent.Creature)
local Glow = require(script.Parent.Parent.Glow)
local Skin = require(script.Parent.Parent.Skin)

local up = Vector3.yAxis
local random = math.random
local WHITE = Color3.new(1, 1, 1)
local CORE = Color3.fromRGB(255, 226, 158)
local HOT = Color3.fromRGB(255, 126, 30)
local RED = Color3.fromRGB(255, 56, 10)
local DEEP = Color3.fromRGB(120, 14, 4)
local LAMP = Color3.fromRGB(255, 200, 146) -- рыжее нельзя: стволы рядом становятся чисто красными
local CRUST, STONE = Color3.fromRGB(74, 50, 44), Color3.fromRGB(62, 54, 54) -- корка камня в огне и остывшая
local COOL = { CORE, HOT, RED, DEEP }
local DUST = Color3.fromRGB(128, 104, 86)

local Meteor = {}

-- Картинки и сетки. Просим заранее: собираются они около секунды.
local asked, done = false, false
function Meteor.prepare()
	if asked then
		return
	end
	asked = true
	task.spawn(function()
		local sheets = string.split(Skin.fetch("FxFire"), "|")
		for index, name in { "blast", "lick" } do
			Glow.learn(name, Skin.fire(Creature.decode(sheets[index]), 1024), true)
		end
		for _, name in { "FxMeteor", "FxScorch" } do
			while not Creature.pieces(name) do
				task.wait(0.1)
			end
		end
		done = true
	end)
end
function Meteor.ready(): boolean
	return done and Glow.ready()
end

local function around(angle: number, radius: number, height: number?): Vector3
	return Vector3.new(math.cos(angle) * radius, height or 0, math.sin(angle) * radius)
end

-- Сетка из глыб: look каждый кадр отвечает, где она, какой величины (можно разной по осям), насколько раскалена (1 добела, 0 остыла) и насколько прозрачна.
local function rock(name: string, seconds: number, look: (number) -> (CFrame?, any, number, number?))
	local parts = Creature.pieces(name)
	if not parts then
		return
	end
	local info = Creature.data(name).meshes
	local sizes, centers = {}, {}
	for index, part in parts do
		sizes[index], centers[index] = Vector3.new(table.unpack(info[index].size)), Vector3.new(table.unpack(info[index].center))
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Material = if info[index].glow then Enum.Material.Neon else Enum.Material.Slate
		part.PivotOffset = CFrame.new()
		part.Transparency = 1
		part.Parent = Glow.folder
	end
	Glow.each(seconds, function(t)
		local at, size, heat, fade = look(t)
		if not at then
			return false
		end
		for index, part in parts do
			part.Size = sizes[index] * size
			part.CFrame = at * CFrame.new(centers[index] * size)
			part.Transparency = fade or 0
			if info[index].glow then -- белый, рыжий, красный, чёрный
				local color = if heat > 0.66 then HOT:Lerp(CORE, (heat - 0.66) * 3) elseif heat > 0.33 then RED:Lerp(HOT, (heat - 0.33) * 3) else Color3.fromRGB(26, 18, 18):Lerp(RED, heat * 3)
				part.Color = color
			else
				part.Color = STONE:Lerp(CRUST, heat)
			end
		end
		return nil
	end, nil, function()
		for _, part in parts do
			part:Destroy()
		end
	end)
end

-- Угли: вылетают вдоль «вверх» места и медленно гаснут.
local function embers(at: CFrame, count: number, size: number, speed: number, spread: number)
	Glow.spray("ember", at, {
		count = count,
		life = { 0.7, 2.2 },
		speed = { speed * 0.2, speed },
		size = { 0.42 * size, 0.3 * size, 0 },
		squash = { 1.2, 0.5, 0 },
		along = true,
		color = COOL,
		bright = 3,
		thick = 0.3,
		spread = spread,
		drag = 2.4,
		pull = Vector3.new(0, -9, 0),
	})
end

-- Волк копит жар: угли и язычки слетаются к лапам. place: где он стоит, going: идёт ли ещё сценка.
function Meteor.charge(place: () -> CFrame, size: number, seconds: number, going: () -> boolean)
	local function low(): CFrame?
		return if going() then place() + up * 0.3 else nil
	end
	for layer = 1, 2 do
		Glow.quad("vortex", if layer == 1 then RED else HOT, seconds, function(t)
			if not going() then
				return nil, 0, 0, 0
			end
			local wide = (if layer == 1 then 15 else 10) * size * (1.15 - 0.45 * t)
			return CFrame.new(place().Position + up * (0.15 + 0.1 * layer)) * CFrame.Angles(0, t * seconds * (3 + 2 * layer), 0), wide, wide, Glow.hold(t, 0.25, 0.25) * 0.9
		end, nil, { bright = 1.3, near = 0.6 })
	end
	for index = 1, 14 do -- искры по спирали внутрь
		local angle, far, late = random() * 6.28, (6 + random() * 4) * size, random() * 0.35 * seconds
		local time = seconds - late
		Glow.tail("thread", if index % 3 == 0 then CORE else HOT, time, 0.22, function(t)
			local pull = 1 - t ^ 1.6
			return place().Position + around(angle + t * 4.5, far * pull + 0.6 * size, (0.4 + 3.6 * t * t) * size), if going() then 0.42 * size * math.min(1, t * 5) else 0
		end, late, 2.2, 0.3)
	end
	Glow.spray("lick", low, {
		rate = 16,
		seconds = seconds * 0.8,
		life = { 0.5, 0.8 },
		speed = { 0.5, 2 },
		size = { 1.4 * size, 2.4 * size, 2.6 * size },
		seen = { 0.9, 0.9, 0 },
		color = WHITE,
		bright = 1.5,
		lean = 12,
		area = Vector3.new(7, 0.3, 7) * size,
		shape = Enum.ParticleEmitterShape.Disc,
		rim = true,
	})
	Glow.lamp(function()
		return if going() then place().Position + up * 2.5 * size else nil
	end, LAMP, 26 * size, 5, seconds, 0.7)
end

-- Вой: за спиной волка встаёт стена огня, от лап расходятся кольца. body: где волк, near: камера ещё перед мордой (потом стена закрыла бы всё).
function Meteor.howl(body: CFrame, size: number, near: () -> boolean)
	local at, back, side = body.Position, -body.LookVector, body.RightVector
	for index = 1, 5 do
		local aside = (index - 3) * 5.2 * size
		local wide = (17 - 2.2 * math.abs(index - 3)) * size
		Glow.spray("lick", CFrame.new(at + back * (7 - 0.9 * math.abs(index - 3)) * size + side * aside + up * wide * 0.36), {
			count = 1,
			life = { 1.25 + 0.06 * index, 1.3 + 0.06 * index },
			till = near,
			speed = { 0, 0 },
			size = { wide * 0.8, wide, wide * 1.05 },
			seen = { 1, 1, 0.8, 0 },
			color = WHITE,
			bright = 1.5,
			thick = 0.85,
			lean = 6,
			near = -2,
		})
	end
	for index = 1, 3 do -- кольца поднимаются вверх и расходятся
		Glow.quad("ring", if index == 2 then CORE else HOT, 0.65, function(t)
			if not near() then
				return nil, 0, 0, 0
			end
			local wide = (6 + 15 * Glow.out(t)) * size
			return CFrame.new(at + up * (0.3 + (index - 1) * 3.2 * t) * size), wide, wide, (1 - t) ^ 1.2
		end, (index - 1) * 0.12, { bright = 1.6, near = 0.5, thick = 0.2 })
	end
	embers(CFrame.new(at + up * 0.5), 60, size, 34 * size, 60)
end

-- Вой выбрасывает огонь в небо. mouth: где пасть.
function Meteor.roar(mouth: () -> Vector3, size: number, going: () -> boolean)
	local function jet(): CFrame?
		return if going() then CFrame.new(mouth()) else nil
	end
	Glow.spray("blast", jet, {
		rate = 42,
		seconds = 0.5,
		life = { 0.45, 0.8 },
		speed = { 34 * size, 62 * size },
		size = { 0.9 * size, 3.2 * size, 5.4 * size },
		seen = { 1, 0.9, 0 },
		color = WHITE,
		bright = 1.7,
		spread = 6,
		drag = 1.6,
		spin = 60,
		near = 1,
	})
	for layer = 1, 2 do -- белая жила внутри
		Glow.beam(if layer == 1 then "flow" else "needle", if layer == 1 then HOT else CORE, 0.6, function(t, beam, first, last)
			if not going() then
				return false
			end
			local from = mouth()
			first.WorldPosition, last.WorldPosition = from, from + up * 60 * size * Glow.out(math.min(1, t * 2.5))
			local wide = (if layer == 1 then 3.4 else 1.1) * size * (1 - t) ^ 0.7
			beam.Width0, beam.Width1 = wide, wide * 0.5
			beam.Transparency = Glow.window(math.max(0, t - 0.4) * 1.5, 1, 0.3, 1 - t ^ 3)
			return nil
		end, nil, { face = true, bright = 1.8, thick = 0.3, segments = 10, near = layer * 0.2, long = if layer == 1 then 12 * size else nil, speed = 6 })
	end
	embers(CFrame.new(mouth()), 40, size * 1.2, 60 * size, 16)
end

-- Камень летит с неба. where(t) отвечает, где он в доле пути t. radius: его величина.
function Meteor.fall(where: (number) -> Vector3, radius: number, seconds: number, going: () -> boolean)
	local from, to = where(0), where(1)
	local way = (to - from).Unit
	local spun = CFrame.Angles(random() * 6, random() * 6, 0)
	local function head(t: number): CFrame?
		return if going() then Glow.along(where(t), -way) else nil
	end
	-- небо над ним раскрывается
	local turn = random() * 6
	Glow.quad("burst", CORE, 0.45, function(t)
		local wide = radius * 13 * (0.3 + 0.7 * Glow.out(t))
		return Glow.facing(from, turn), wide, wide, (1 - t) ^ 1.4
	end, nil, { bright = 1.7, thick = 0.2, near = 2 })
	Glow.spray("blast", CFrame.new(from), {
		count = 9,
		life = { 0.9, 1.5 },
		speed = { 10, 46 },
		size = { radius * 1.5, radius * 5, radius * 7 },
		seen = { 1, 0.95, 0 },
		color = WHITE,
		bright = 1.5,
		spread = 180,
		drag = 2.6,
		spin = 20,
	})
	rock("FxMeteor", seconds, function(t)
		if not going() then
			return nil, 0, 0
		end
		return CFrame.new(where(t)) * CFrame.fromAxisAngle(way:Cross(up).Unit, t * seconds * 4.5) * spun, radius * math.min(1, 0.4 + t * 4), 0.75 + 0.25 * t
	end)
	-- раскалённый воздух перед камнем
	for layer = 1, 2 do
		Glow.quad("dot", if layer == 1 then HOT else CORE, seconds, function(t)
			if not going() then
				return nil, 0, 0, 0
			end
			local wide = radius * (if layer == 1 then 5.6 else 3.2) * (0.9 + 0.1 * math.sin(t * 90))
			return Glow.facing(where(t) + way * radius * (if layer == 1 then 0.2 else 0.75)), wide, wide, (if layer == 1 then 0.4 else 0.7) * math.min(1, t * 5)
		end, nil, { bright = if layer == 1 then 1.1 else 1.6, near = if layer == 1 then -radius else radius, thick = 0 })
	end
	Glow.spray("blast", head, { -- пламя рвётся назад и становится дымом
		rate = 74,
		seconds = seconds,
		life = { 0.5, 0.95 },
		speed = { 6, 26 },
		size = { radius * 1.7, radius * 3.1, radius * 4.2 },
		seen = { 1, 0.95, 0 },
		color = WHITE,
		bright = 1.5,
		spread = 24,
		spin = 50,
		near = 1,
	})
	Glow.spray("tear", head, { -- рваные струи вдоль полёта
		rate = 60,
		seconds = seconds,
		life = { 0.16, 0.34 },
		speed = { 60, 130 },
		size = { radius * 0.5, radius * 0.8, 0 },
		squash = 1.5,
		color = { CORE, HOT, RED },
		bright = 1.8,
		spread = 16,
		along = true,
		near = radius * 0.8,
	})
	Glow.spray("ember", head, {
		rate = 110,
		seconds = seconds,
		life = { 0.6, 1.5 },
		speed = { 8, 50 },
		size = { 0.7, 0.5, 0 },
		squash = { 1, 0.4, 0 },
		along = true,
		color = COOL,
		bright = 3,
		spread = 50,
		drag = 1.5,
		pull = Vector3.new(0, -16, 0),
	})
	for index = 1, 5 do -- светлые нити вокруг хвоста
		local angle = index * 1.257
		local right = way:Cross(up).Unit
		local over = right:Cross(way)
		Glow.tail("thread", if index % 2 == 0 then CORE else HOT, seconds, 0.3, function(t)
			local spin = angle + t * 9
			return where(t) + (right * math.cos(spin) + over * math.sin(spin)) * radius * 1.05, if going() then radius * 0.22 * math.min(1, t * 6) else 0
		end, nil, 2.2, 0.2)
	end
	Glow.lamp(function(t)
		return if going() then where(t) + way * radius * 1.5 else nil
	end, LAMP, 60, 9, seconds, 0.3)
	Glow.quad("dot", RED, seconds, function(t) -- отсвет там, куда он упадёт: чем ближе, тем меньше и ярче
		if not going() then
			return nil, 0, 0, 0
		end
		local wide = radius * (9 - 5 * t)
		return CFrame.new(to + up * 0.4), wide, wide, 0.25 + 0.75 * t * t
	end, nil, { bright = 1.2, near = 0.5, thick = 0.2 })
end

-- Белая вспышка на весь экран. soft: игрок просил меньше мельканий.
local function blink(soft: boolean)
	local flash = Instance.new("ColorCorrectionEffect")
	flash.Brightness, flash.Contrast = if soft then 0.08 else 0.42, if soft then 0 else 0.25
	flash.TintColor = Color3.fromRGB(255, 232, 196)
	flash.Parent = Lighting
	TweenService:Create(flash, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0, Contrast = 0, TintColor = WHITE }):Play()
	task.delay(0.35, flash.Destroy, flash)
end

-- Горящие камни разлетаются, падают, дымятся и остывают.
local function shrapnel(at: Vector3, size: number, ground: (number, number) -> Vector3)
	for index = 1, 15 do
		local big = index <= 5
		local push = around(index * 2.4 + random() * 0.6, (10 + random() * 17) * size, (18 + random() * 20) * size)
		local fall, scale = 46 * size, size * (if big then 0.75 + random() * 0.5 else 0.25 + random() * 0.3)
		local axis, spin = Vector3.new(random() - 0.5, random() - 0.5, random() - 0.5).Unit, 5 + random() * 9
		local time = 2 * push.Y / fall
		local spot = ground(at.X + push.X * time, at.Z + push.Z * time)
		local function fly(now: number): Vector3
			return at + push * now - up * fall / 2 * now * now + up * (spot.Y - at.Y) * (now / time) ^ 2
		end
		local rested, all = CFrame.fromAxisAngle(axis, time * spin), time + 2.6 + random() * 1.4
		rock("FxMeteor", all, function(t)
			local now = t * all
			if now < time then
				return CFrame.new(fly(now)) * CFrame.fromAxisAngle(axis, now * spin), scale, 1 - 0.25 * now / time
			end
			local lie = (now - time) / (all - time)
			return CFrame.new(spot + up * scale * (0.35 - 1.6 * math.max(0, lie - 0.75) * 4)) * rested, scale, 0.75 * (1 - lie) ^ 1.5
		end)
		if big then
			Glow.spray("blast", function(t)
				return CFrame.new(fly(t * time))
			end, {
				rate = 26,
				seconds = time,
				life = { 0.35, 0.75 },
				speed = { 0, 3 },
				size = { scale * 2.2, scale * 3.6, scale * 4.6 },
				seen = { 1, 0.8, 0 },
				color = WHITE,
				bright = 1.5,
				spread = 180,
				spin = 60,
			})
		else
			Glow.tail("thread", if index % 2 == 0 then CORE else HOT, time, 0.3, function(t)
				return fly(t * time), scale * 1.5 * (1 - 0.4 * t)
			end, nil, 2.2, 0.3)
		end
		task.delay(time, function()
			embers(CFrame.new(spot + up * 0.3), if big then 12 else 5, size * 0.8, 15 * size, 60)
			if big then
				Glow.spray("lick", CFrame.new(spot + up * scale * 1.3), { count = 1, life = { 0.8, 1.1 }, speed = { 0, 0 }, size = { scale * 4, scale * 5 }, seen = { 1, 1, 0 }, color = WHITE, bright = 1.4, lean = 8 })
			end
		end)
	end
end

-- Удар. at: куда, normal: наклон земли, radius: докуда достаёт волна, ground: где земля в любой точке. soft: меньше вспышек.
function Meteor.impact(at: Vector3, normal: Vector3, radius: number, ground: (number, number) -> Vector3, soft: boolean)
	local size = radius / 13
	local side = if math.abs(normal.X) > 0.9 then Vector3.zAxis else Vector3.xAxis
	local flat = CFrame.fromMatrix(at, side:Cross(normal):Cross(normal).Unit * -1, normal) * CFrame.Angles(0, random() * 6, 0)
	local turn = random() * 6
	blink(soft)
	-- мгновенная вспышка
	Glow.quad("burst", WHITE, 0.3, function(t)
		local wide = 62 * size * (0.35 + 0.65 * Glow.out(t))
		return Glow.facing(at + up * 5 * size, turn), wide, wide, (1 - t) ^ 1.5
	end, nil, { bright = 2.4, near = 6 * size, thick = 0 })
	for layer = 1, 2 do
		Glow.quad("dot", if layer == 1 then HOT else CORE, if layer == 1 then 0.7 else 0.28, function(t)
			local wide = (if layer == 1 then 62 else 34) * size * (0.8 + 0.2 * t)
			return Glow.facing(at + up * 5 * size), wide, wide, (if layer == 1 then 0.5 else 1) * (1 - t) ^ 1.6
		end, nil, { bright = if layer == 1 then 1.1 else 2, near = 5 * size, thick = 0 })
	end
	-- главный клуб огня и языки от земли
	Glow.spray("blast", CFrame.new(at + up * 4 * size), {
		count = 9,
		life = { 1.1, 1.9 },
		speed = { 3 * size, 15 * size },
		size = { 12 * size, 25 * size, 31 * size, 35 * size },
		seen = { 1, 1, 0.9, 0 },
		color = WHITE,
		bright = 1.45,
		thick = 0.85,
		spread = 75,
		drag = 2.2,
		spin = 14,
		near = 2,
	})
	for index = 1, 4 do
		local wide = (if index == 1 then 40 else 24 + random() * 8) * size
		local spot = at + (if index == 1 then Vector3.zero else around(turn + index * 2.1, 6.5 * size))
		Glow.spray("lick", CFrame.new(ground(spot.X, spot.Z) + up * wide * 0.4), {
			count = 1,
			life = { 1.25 + index * 0.12, 1.3 + index * 0.12 },
			speed = { 0, 0 },
			size = { wide * 0.72, wide, wide * 1.06 },
			seen = { 1, 1, 0.9, 0 },
			color = WHITE,
			bright = 1.45,
			thick = 0.85,
			lean = 5,
			near = 3 + index,
		})
	end
	Glow.spray("blast", CFrame.new(at + up * 1.5 * size), { -- корона: клубы разлетаются низко над землёй
		count = 26,
		life = { 0.55, 1.15 },
		speed = { 30 * size, 62 * size },
		size = { 3.5 * size, 8 * size, 11 * size },
		seen = { 1, 0.95, 0 },
		color = WHITE,
		bright = 1.45,
		thick = 0.8,
		spread = 82,
		drag = 3.4,
		spin = 40,
	})
	Glow.spray("tear", CFrame.new(at + up), {
		count = 30,
		life = { 0.18, 0.42 },
		speed = { 60 * size, 130 * size },
		size = { 1.1 * size, 1.9 * size, 0 },
		squash = 2.2,
		color = { CORE, HOT, RED },
		bright = 2,
		spread = 78,
		drag = 2.6,
		along = true,
		near = 2,
	})
	embers(CFrame.new(at + up), 120, size * 1.5, 78 * size, 80)
	-- волна по земле: гребень света, за ним пыль
	for index = 1, 2 do
		Glow.quad("ring", if index == 1 then CORE else HOT, 0.4 + 0.25 * index, function(t)
			local wide = radius * (2.3 + 0.7 * index) * Glow.out(t)
			return flat + normal * (0.3 + 0.2 * index), wide, wide, (1 - t) ^ 1.3
		end, (index - 1) * 0.05, { bright = 1.9, near = 1.5, thick = 0.2 })
	end
	for index = 1, 30 do
		local angle = index * math.pi / 15 + random() * 0.2
		Glow.spray("smoke", Glow.along(at + around(angle, 3 * size, 1.2 * size), around(angle, 1, 0.12)), {
			count = 1,
			life = { 0.9, 1.7 },
			speed = { 34 * size, 52 * size },
			size = { 3 * size, 8 * size, 12 * size },
			seen = { 0.1, 0.62, 0.3, 0 },
			color = { Color3.fromRGB(214, 128, 70), DUST, DUST },
			spread = 5,
			drag = 2.7,
			spin = 30,
			dark = true,
		})
	end
	shrapnel(at + up * 1.5, size, ground)

	-- воронка: остывает добела, докрасна, дочерна и уходит в землю
	local wide, cools = radius * 0.72, 11
	rock("FxScorch", cools, function(t)
		local now = t * cools
		local sink = math.max(0, now - cools + 2) / 2
		return flat + normal * (0.12 - sink * wide * 0.5), Vector3.new(1, 0.55, 1) * wide * math.min(1, 0.5 + now * 7), (1 - math.min(1, now / 8.5)) ^ 1.15 * (0.96 + 0.04 * math.sin(now * 11))
	end)
	for layer, color in { RED, HOT } do -- трещины разбегаются дальше воронки
		Glow.quad("crack", color, if layer == 1 then 7 else 2.4, function(t)
			local across = radius * 3.1 * Glow.out(math.min(1, t * (if layer == 1 then 26 else 9)))
			return flat + normal * 0.22, across, across, if layer == 1 then math.min(1, (1 - t) * 1.5) else (1 - t) ^ 1.5
		end, nil, { bright = if layer == 1 then 1.6 else 2.4, near = 0.4, thick = if layer == 1 then 0.8 else 0.3 })
	end
	Glow.quad("dot", Color3.fromRGB(16, 10, 9), 10, function(t) -- копоть
		return flat + normal * 0.14, radius * 2.7, radius * 2.7, math.min(0.85, (1 - t) * 3)
	end, nil, { dark = true })
	Glow.spray("lick", CFrame.new(at + up * 1.6 * size), { -- догорает по краю
		rate = 9,
		seconds = 4.5,
		life = { 0.7, 1.2 },
		speed = { 0, 1 },
		size = { 3 * size, 4.6 * size, 5 * size },
		seen = { 0.95, 0.95, 0 },
		color = WHITE,
		bright = 1.5,
		lean = 10,
		area = Vector3.new(wide * 1.7, 0.2, wide * 1.7),
		shape = Enum.ParticleEmitterShape.Disc,
		wait = 0.7,
	})
	Glow.spray("smoke", CFrame.new(at + up * 3 * size), { -- столб дыма
		rate = 7,
		seconds = 5,
		life = { 2.2, 3.6 },
		speed = { 7 * size, 13 * size },
		size = { 5 * size, 11 * size, 17 * size },
		seen = { 0, 0.5, 0.3, 0 },
		color = { Color3.fromRGB(96, 54, 38), Color3.fromRGB(50, 44, 44), Color3.fromRGB(70, 66, 66) },
		spread = 12,
		drag = 0.5,
		spin = 18,
		dark = true,
		area = Vector3.new(wide, 0.5, wide),
		shape = Enum.ParticleEmitterShape.Disc,
		wait = 0.5,
	})
	Glow.spray("ember", CFrame.new(at + up), {
		rate = 34,
		seconds = 5,
		life = { 1.4, 3 },
		speed = { 5 * size, 15 * size },
		size = { 0.34 * size, 0.26 * size, 0 },
		color = COOL,
		bright = 2.6,
		spread = 34,
		drag = 0.7,
		pull = up * 2,
		area = Vector3.new(wide * 1.6, 0.3, wide * 1.6),
		shape = Enum.ParticleEmitterShape.Disc,
		wait = 0.3,
	})
	Glow.lamp(at + up * 7 * size, LAMP, 60, 9, 1.3, 0.02)
	Glow.lamp(at + up * 3 * size, LAMP, 30 * size, 2.4, 7, 0.02)
end

-- Небо темнеет и наливается жаром, пока камень летит. going: идёт ли ещё сценка.
function Meteor.gloom(seconds: number, going: () -> boolean)
	local shade = Instance.new("ColorCorrectionEffect")
	shade.Parent = Lighting
	local spent, left = 0, 1
	local step
	step = RunService.PreRender:Connect(function(dt)
		spent += dt
		if spent > seconds or not going() then
			left -= dt / 0.9
		end
		if left <= 0 then
			step:Disconnect()
			shade:Destroy()
			return
		end
		local deep = math.min(1, spent / 0.45) * left
		shade.Brightness, shade.Contrast, shade.Saturation = -0.17 * deep, 0.16 * deep, 0.08 * deep
		shade.TintColor = WHITE:Lerp(Color3.fromRGB(255, 190, 164), deep)
	end)
end

return Meteor
