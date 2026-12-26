-- Сцены особых ударов: четыре секунды с живой камерой и своим небом. Пока есть только у Пепельного волка.
-- Только картинка: урон считает сервер. Любое нажатие пропускает показ.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")

local Creature = require(script.Parent.Creature)
local Effects = require(script.Parent.Effects)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)

local kit = Effects.kit
local FIRE = kit.matter.Fire

-- Камера сцены. Пока она есть, камера боя берёт место и угол отсюда.
local Scenes = { view = nil :: ((dt: number) -> (CFrame, number))? }

local WHITE = Color3.new(1, 1, 1)
local PARTS = { "Slab", "Rift", "Crater", "Flame", "Sky" }
local HIT, LONG = 2.5, 3.9 -- когда волк бьёт и когда сцена кончается, секунды
local SMOOTH = 1 / 14 -- пламя меняет форму столько раз в секунду, как в рисованном мультфильме

-- У этих деталей свои цвета в точках, поэтому красить их не надо.
local LAVA = table.clone(FIRE)
LAVA.color, LAVA.plate = WHITE, Color3.fromHex("6E5B54")
local STONE = table.clone(FIRE)
STONE.plate = Color3.fromHex("6E5B54")
local ASH = table.clone(FIRE)
ASH.plate, ASH.color, ASH.light, ASH.texture =
	Color3.fromHex("2A2220"), Color3.fromHex("241C1A"), Color3.fromHex("4A3A34"), "rbxasset://textures/particles/smoke_main.dds"

-- Свет на арене, пока небо закрыто плитами.
local GLOOM = {
	Brightness = 0.75,
	Ambient = Color3.fromRGB(56, 38, 44),
	OutdoorAmbient = Color3.fromRGB(66, 42, 42),
}

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function within(time: number, from: number, to: number): number
	return math.clamp((time - from) / (to - from), 0, 1)
end

-- Полёт волка: секунда, доля пути, высота, наклон. Между строками путь плавный.
local FLIGHT = { { 1.5, 0, 0, 0 }, { 1.7, 0.24, 5, 34 }, { 1.95, 0.45, 8.6, 22 }, { 2.27, 0.58, 9.4, -6 } }
local function flight(time: number): (number, number, number)
	if time >= HIT then
		return 1, 0, -40 * (1 - within(time, HIT, HIT + 0.09))
	elseif time >= 2.27 then
		local fall = within(time, 2.27, HIT) ^ 1.7
		return 0.58 + 0.42 * fall, 9.4 * (1 - fall), -6 - 44 * math.min(1, within(time, 2.27, HIT) * 2.2)
	end
	local row = 1
	while row < 3 and time > FLIGHT[row + 1][1] do
		row += 1
	end
	local a, b = FLIGHT[row], FLIGHT[row + 1]
	local before, after = FLIGHT[math.max(1, row - 1)], FLIGHT[math.min(4, row + 2)]
	local t = within(time, a[1], b[1])
	local function through(column: number): number
		local p, q, r, s = before[column], a[column], b[column], after[column]
		return 0.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s) * t * t + (3 * q - p - 3 * r + s) * t * t * t)
	end
	return through(2), math.max(0, through(3)), through(4)
end

-- Время после удара: рывок, потом почти стоит, потом снова обычное.
local function slow(t: number): number
	return if t < 0.13 then t * 1.5 elseif t < 0.6 then 0.195 + (t - 0.13) * 0.42 else 0.39 + (t - 0.6)
end

-- Чёрные полосы и нажатие для пропуска.
local function curtain(onSkip: () -> ())
	local frame = Ui.make("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 50,
	}, Ui.gui)
	local bars = {}
	for index = 0, 1 do
		bars[index] = Ui.make("Frame", {
			AnchorPoint = Vector2.new(0, index),
			Position = UDim2.new(0, -90, index, if index == 0 then -90 else 90), -- запас закрывает вырез экрана
			Size = UDim2.new(1, 180, 0, 90),
			BackgroundColor3 = Color3.new(),
		}, frame)
		kit.tween(bars[index], 0.22, { Size = UDim2.new(1, 180, 0.11, 90) })
	end
	Ui.text({
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -8),
		Size = UDim2.fromOffset(260, 18),
		Text = "Нажми, чтобы пропустить",
		TextColor3 = Ui.muted,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, 13, frame)
	frame.Activated:Connect(onSkip)
	return function()
		frame.Active = false
		for _, bar in bars do
			kit.tween(bar, 0.3, { Size = UDim2.new(1, 180, 0, 90) })
		end
		task.delay(0.3, frame.Destroy, frame)
	end
end

-- Можно ли показать сцену: детали собраны и у существа есть её движение.
function Scenes.has(species: string): boolean
	if species ~= "AshWolf" then
		return false
	end
	for _, kind in PARTS do
		if not Creature.pieces("Fx" .. kind) then
			return false
		end
	end
	return true
end

-- «Пепельная буря»: оскал, вой раскалывает небо и арену, прыжок над разломом, удар, волк в воронке.
-- Ждёт до конца сцены. onHit: миг удара. Возвращает true, если показ пропустили.
function Scenes.run(actor, target, missed: boolean?, onHit: () -> ()): boolean
	local began, skipped = os.clock(), false
	local function clock(): number
		return os.clock() - began
	end
	local home, stood = actor.cframe, target.cframe
	local size = actor:height() / 5.35 -- пробуждённый волк крупнее
	local start, goal = home.Position, stood.Position
	local way = Vector3.new(goal.X - start.X, 0, goal.Z - start.Z)
	local far = way.Magnitude
	way = way.Unit
	-- вдоль удара, вверх, к обычной камере: так сцена одинакова для обеих сторон
	local function spot(along: number, up: number, side: number): Vector3
		return start + way * along + Vector3.new(0, up, side)
	end
	local land = far - 2.7 * size -- лапы попадают туда, где стоит враг
	local ahead = CFrame.lookAt(Vector3.zero, way)

	local items = {}
	local function show(kind: string, matter, seconds: number, look, wait: number?)
		local item = kit.show(kind, matter, seconds, look, wait)
		table.insert(items, item)
		return item
	end
	local glows = {} -- сколько светится шкура обычно: у пробуждённых и окрашенных по-своему
	for _, part in actor.model:GetChildren() do
		local surface = part:FindFirstChildWhichIsA("SurfaceAppearance")
		if surface then
			glows[surface] = surface.EmissiveStrength
		end
	end
	local lamps = {}
	-- Свет от лавы: загорается, дрожит и гаснет.
	local function lamp(at: Vector3, range: number, power: number, from: number, to: number)
		local holder = kit.anchor(at, LONG)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = Color3.fromHex("FF7A2A"), range, 0
		light.Parent = holder
		table.insert(lamps, { holder = holder, light = light, power = power, from = from, to = to })
	end

	-- Небо: пролом в нём там, где волк зависнет для камеры снизу.
	local bulk = math.max(0, target:front() - 2) * 0.8 -- крупного врага камера обходит шире
	local low = spot(far + 1.5, 1, 5.5 + bulk)
	local peak = spot(land * 0.53, 9.4 + 2.6 * size, 0)
	local middle = start + way * far / 2
	local pole = ((peak - low).Unit * 82 + low - middle).Unit
	local tilt = CFrame.new(middle) * CFrame.lookAt(Vector3.zero, pole) * CFrame.Angles(-math.pi / 2, 0, 0)
	local sky = show("Sky", LAVA, LONG + 1, function()
		return tilt * CFrame.Angles(0, clock() * 0.03, 0), 7.6, 1 - within(clock(), 0.02, 0.32)
	end)
	sky.parts[1].Material, sky.parts[1].Color = Enum.Material.Neon, WHITE

	-- Язык лавы. lean: наклон наружу, up: во сколько раз выше обычного.
	local function flame(at: CFrame, wide: number, up: number, seconds: number, wait: number?, lean: number?)
		local turn = math.random() * 6
		show("Flame", LAVA, seconds, function(t)
			local rise = math.min(1, t * 5) ^ 0.6
			local fall = (1 - t) ^ 0.7
			local beat = clock() // SMOOTH
			return at * CFrame.Angles(lean or 0, 0, 0) * CFrame.Angles(0, turn + beat * 2.4, 0),
				Vector3.new(wide * (0.3 + 0.7 * rise) * fall, up * rise * (0.8 + 0.2 * fall) * (1 + 0.12 * math.sin(beat * 2)), wide * (0.3 + 0.7 * rise) * fall)
		end, wait)
	end
	-- Волна по полу: тонкий рваный гребень, расходится и тает.
	local function ripple(at: Vector3, radius: number, seconds: number, wait: number?)
		show("Ring", FIRE, seconds, function(t)
			local wide = radius / 5 * (0.08 + 0.92 * kit.out(t))
			return CFrame.new(at) * CFrame.Angles(0, t, 0), Vector3.new(wide, 1.6 * (1 - t) + 0.1, wide), 0.5 + 0.5 * t
		end, wait)
	end
	-- Разлом бежит из точки, плиты по краям встают дыбом.
	local function rift(at: Vector3, angle: number, long: number, wide: number, speed: number, wait: number?)
		local place = CFrame.new(at + Vector3.yAxis * 0.05) * ahead * CFrame.Angles(0, angle, 0)
		show("Rift", LAVA, LONG, function(t)
			local run = kit.out(math.min(1, t * LONG / speed))
			return place, Vector3.new(wide * (0.15 + 0.85 * run), 0.2 + 1.1 * run, long / 10 * (0.04 + 0.96 * run))
		end, wait)
	end
	-- Плита взлетает и падает. slowed: летит по замедленному времени удара.
	local function slab(at: Vector3, push: Vector3, big: number, seconds: number, wait: number?, slowed: boolean?)
		local turn, spin = kit.roll(), 1.5 + math.random() * 3
		show("Slab", STONE, seconds, function(t)
			local time = if slowed then slow(t * seconds) else t * seconds
			local y = at.Y + push.Y * time - 21 * time * time
			local place = Vector3.new(at.X + push.X * time, math.max(start.Y + 0.15, y), at.Z + push.Z * time)
			return CFrame.new(place) * CFrame.Angles(time * spin, time * spin * 0.6, time) * turn, big * math.min(1, t * 12, (1 - t) * 6)
		end, wait)
	end

	-- Куда враг отлетает от удара. При промахе он отскакивает раньше.
	local flung = spot(far + 6 * size, 0, -5.5 * size)
	local fled = if missed then HIT - 0.3 else HIT

	-- Что и когда происходит.
	local plan = {
		{ 0, function() -- оскал
			actor:play("Scene")
			Sfx.play("storm", 0.6)
			kit.crack(spot(2, 0.2, 0), FIRE, 5 * size, 1.4)
			for surface, usual in glows do -- швы на шкуре разгораются
				kit.tween(surface, 0.9, { EmissiveStrength = usual * 2.5 })
			end
			lamp(spot(4.5, 0.6, 1.5), 16, 2.5, 0.1, 1.3)
			for index = 1, 22 do -- искры тянутся вверх мимо морды
				local at = spot(math.random() * 8 - 4, 0, math.random() * 5 - 3.5)
				local lift, drift = 3 + math.random() * 4, math.random() * 6
				show("Star", if index % 3 == 0 then kit.bright(FIRE) else FIRE, 0.75, function(t)
					return CFrame.new(at + Vector3.new(math.sin(t * 5 + drift) * 0.3, t * lift, 0)), 0.1 * math.sin(t * math.pi) + 0.01
				end, index * 0.05)
			end
		end },
		{ 0.75, function() -- вой: небо раскаляется
			Sfx.play("aura", 0.5)
			ripple(spot(0, 0.2, 0), 11 * size, 0.6)
			lamp(spot(1, 6, 0), 34, 3, 0.8, 2.6)
		end },
		{ 1.08, function() -- разломы бегут к врагу
			Sfx.play("slam", 0.7)
			kit.shake(0.8)
			rift(spot(2.4, 0, 0), 0, far + 1, 1.25, 0.3)
			rift(spot(1.6, 0, 1), math.rad(-34), 11, 0.9, 0.36, 0.04)
			rift(spot(1.6, 0, -1), math.rad(38), 12, 0.95, 0.36, 0.05)
			for index = 1, 9 do
				local side = if index % 2 == 0 then 1 else -1
				local at = spot(3 + index * far / 10, 0.2, side * (1 + math.random() * 1.4))
				slab(at, Vector3.new(0, 7 + math.random() * 5, side * (1.5 + math.random() * 2)) + way * 2, 0.45 + math.random() * 0.45, 0.85, index * 0.026)
			end
			for index = 1, 3 do
				lamp(spot(index * far / 4 + 1, 1.2, 0.5), 18, 4, 1.1 + index * 0.05, HIT)
			end
			target:play("Hit", 0.7)
		end },
		{ 1.42, function() -- прыжок, из разлома бьёт лава
			Sfx.play("burst", 0.8)
			for index = 1, 6 do
				local at = CFrame.new(spot(1 + index * far / 7.5, 0, if index % 2 == 0 then 1.9 else -1.6))
				flame(at, 0.7 + math.random() * 0.4, 1.1 + math.random() * 0.8, 0.95, 0.05 + index * 0.07)
			end
		end },
		{ 1.5, function()
			local at = spot(0, 0.2, 0)
			kit.wave(CFrame.new(at), FIRE, 8 * size, 0.45)
			kit.debris(at + Vector3.yAxis, at.Y, FIRE, 12, 9)
			kit.puff(at, ASH, 14, 2, 12, 3)
		end },
		{ 2.27, function() -- камнем вниз в огненном коконе
			Sfx.play("bolt", 0.6)
			for index = 1, 6 do
				local angle, wide = (if way.X > 0 then 1 else -1) * math.pi / 2 + (index - 3.5) * 0.78, 0.5 + math.random() * 0.3
				show("Flame", LAVA, HIT - 2.27, function(t)
					local body = actor.cframe * CFrame.new(0, 2.6 * size, -1.2 * size)
					local fall = (spot(land, 0, 0) - spot(land * 0.58, 9.4, 0)).Unit
					local back = CFrame.lookAt(body.Position, body.Position - fall) * CFrame.Angles(-math.pi / 2, 0, 0)
					return back * CFrame.Angles(0, angle, 0) * CFrame.new(0, -1.5 * size, 0.35 * size) * CFrame.Angles(0.36, clock() // SMOOTH * 2.4, 0),
						Vector3.new(wide, (0.6 + wide) * 1.5 * math.min(1, t * 3), wide) * size
				end)
			end
		end },
		{ HIT, function()
			local at = spot(far, 0.1, 0)
			Sfx.play("slam", 0.55)
			Sfx.play("burst", 0.6)
			kit.shake(1.5)
			show("Crater", LAVA, 3, function(t)
				local grow = kit.pop(math.min(0.5, t * 6), 0.4, 0.001)
				return CFrame.new(at), Vector3.new(0.92, 0.3 + 0.85 * grow, 0.92) * (0.35 + 0.65 * grow) * 0.74 * size
			end)
			for index = 1, 7 do
				rift(at + kit.around(index * 0.9, 3.6 * size), -index * 0.9 - math.pi / 2 + (if way.X > 0 then 0 else math.pi), 7 + math.random() * 5, 0.8, 0.2)
			end
			ripple(at + Vector3.yAxis * 0.2, 34, 0.8)
			ripple(at + Vector3.yAxis * 0.6, 22, 0.6, 0.06)
			-- столб лавы и венец языков вокруг него
			flame(CFrame.new(at), 2.6 * size, 3.8, 0.85)
			flame(CFrame.new(at) * CFrame.Angles(0, 2, 0), 1.7 * size, 4.8, 0.7)
			for index = 1, 11 do
				local out = CFrame.new(at) * CFrame.Angles(0, index * 2 * math.pi / 11, 0)
				flame(out * CFrame.new(0, 0, 2.4 * size), 1.1 + math.random() * 0.7, 1.7 + math.random() * 1.1, 0.72 + math.random() * 0.2, 0, math.rad(34 + math.random() * 26))
			end
			for index = 1, 20 do
				local angle = index * 2.4
				local push = kit.around(angle, 5 + math.random() * 9, 13 + math.random() * 15)
				slab(at + kit.around(angle, 2 + math.random() * 3), push, 0.5 + (index * 7 % 5) * 0.24, 1.5, 0, true)
			end
			for index = 1, 14 do -- по арене волной встают плиты
				local out = kit.around(index * 2.4, 7.5 + index * 0.5)
				slab(at + out, Vector3.yAxis * (9 + math.random() * 4) + out.Unit * 2, 0.7 + math.random() * 0.5, 0.95, 0.05 + index * 0.014)
			end
			kit.debris(at + Vector3.yAxis * 2, at.Y, FIRE, 26, 17)
			kit.puff(at + Vector3.yAxis, ASH, 26, 4.5, 24, 6)
			kit.puff(at + Vector3.yAxis * 2, FIRE, 26, 2.4, 26, 4)
			lamp(at + Vector3.yAxis * 4, 46, 9, HIT, HIT + 0.75)
			lamp(at + Vector3.yAxis * 1, 22, 5, HIT, LONG + 1)
			onHit()
		end },
		{ 3.08, function() -- волк встаёт, за ним стена огня и пепельный вихрь
			for index = 1, 9 do
				local at = CFrame.new(spot(land - 5.5 * size - index % 3 * 1.6, 0, (index - 5) * 2.3))
				flame(at, 1.1 + math.random() * 0.6, 1.5 + index * 5 % 4 * 0.35, 1.5)
			end
			for index = 1, 26 do -- пепел и искры кружат
				local angle, high, reach = index * 2.4, math.random() * 8, 4 + math.random() * 7
				show(if index % 2 == 0 then "Star" else "Rock", if index % 2 == 0 then FIRE else STONE, 1.2, function(t)
					local at = spot(land, high + t * 2, 0) + kit.around(angle - t * 2.6, reach)
					return CFrame.new(at) * CFrame.Angles(t * 7, t * 5, 0), 0.2 * math.min(1, t * 8)
				end)
			end
			lamp(spot(land - 6, 4, -2), 30, 6, 3.05, LONG + 1)
			lamp(spot(land + 6, 3, 5), 16, 1.6, 3.05, LONG + 1)
		end },
		{ 3.42, function()
			Sfx.play("storm", 0.8)
			kit.shake(0.55)
			ripple(spot(land, 0.4, 0), 18 * size, 0.6)
		end },
	}

	-- Шесть планов: с какой секунды, откуда, куда и какой угол. t: доля плана.
	local shots = {
		{ 0, function(t)
			return spot(11.4, 1.9, 5.4):Lerp(spot(10.4, 1.1, 4.4), t), spot(2.6, 3.1, 0.2):Lerp(spot(3.6, 1.9, 0.2), smooth(t * 1.5)), 42 - 8 * t, -5
		end },
		{ 0.75, function(t)
			return spot(far + 6.6, 1.8, 7.6 + bulk):Lerp(spot(far + 7.4, 1.6, 7.6 + bulk), t), spot(4, 5, -0.9):Lerp(spot(4.3, 4.2, -0.9), t), 28 + 3 * t, 3
		end },
		{ 1.46, function(t)
			local body = actor.cframe * Vector3.new(0, 2.6 * size, 0)
			return low:Lerp(low + Vector3.yAxis * 0.5 - way * 0.6, t), body, 62 - 22 * smooth(t * 1.3), -7 + 10 * t
		end },
		{ 2.27, function(t)
			local body = actor.cframe * Vector3.new(0, 2.6 * size, 0)
			return body + way * (5 - 1.5 * t) + Vector3.new(0, 0.4 + 0.8 * t, 10.5), body - way * 0.6 + Vector3.yAxis * 0.7, 56, 9
		end },
		{ HIT, function(t)
			return spot(far - 7.5, 2.4, 16):Lerp(spot(far - 9, 3.1, 18.5), kit.out(t)), spot(far - 0.5, 5.6, 0):Lerp(spot(far - 1, 4.6, 0), smooth(t)), 60 + 4 * kit.out(t), 0
		end },
		{ 3.08, function(t)
			return spot(land + 14.5, 2.9, 8):Lerp(spot(land + 12.6, 2.5, 6.8), smooth(t)), spot(land + 1, 2.9, -0.2):Lerp(spot(land + 1.4, 3.6, -0.2), smooth(t)), 38 - 4 * smooth(t), 4 - 4 * t
		end },
	}

	local grade = Instance.new("ColorCorrectionEffect")
	grade.Parent = Lighting
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	local saved, haze = {}, if air then air.Density else 0
	for key in GLOOM do
		saved[key] = (Lighting :: any)[key]
	end
	local calm = GuiService.ReducedMotionEnabled

	Scenes.view = function(dt: number): (CFrame, number)
		local time = clock()
		local index = 1
		while shots[index + 1] and time >= shots[index + 1][1] do
			index += 1
		end
		local ends = if shots[index + 1] then shots[index + 1][1] else LONG
		local eye, look, field, lean = shots[index][2](within(time, shots[index][1], ends))
		local moved = if calm then Vector3.zero else Effects.shakeOffset(dt)
		return CFrame.lookAt(eye + moved, look) * CFrame.Angles(0, 0, math.rad(lean)), field
	end
	local close = curtain(function()
		skipped = true
	end)

	local step, struck = 1, false
	while true do
		local time = clock()
		if skipped or time >= LONG then
			break
		end
		-- волк и враг
		local share, high, lean = flight(time)
		local pivot = start + way * land * share + Vector3.yAxis * (high + 2.6 * size)
		local face = home.Rotation:Lerp(ahead, smooth(time * 3))
		actor.cframe = CFrame.new(pivot) * face * CFrame.Angles(math.rad(lean), 0, 0) * CFrame.new(0, -2.6 * size, 0)
		local thrown = kit.out(within(time, fled, fled + 0.5))
		target.cframe = stood.Rotation + goal:Lerp(flung, thrown) + Vector3.yAxis * math.sin(thrown * math.pi) * 2.4
		-- небо, свет и цвет
		local dark, heat = smooth(time / 0.32), smooth(within(time, 0.75, 1.15))
		sky.parts[2].Color = WHITE:Lerp(Color3.new(), 0.86 * (1 - heat) - 0.12 * heat * math.sin(time * 9) ^ 2)
		for key, value in GLOOM do
			(Lighting :: any)[key] = if type(value) == "number" then saved[key] + (value - saved[key]) * dark else saved[key]:Lerp(value, dark)
		end
		if air then
			air.Density = haze * (1 - dark)
		end
		for _, item in lamps do
			local on = within(time, item.from, item.from + 0.08) * (1 - within(time, item.to - 0.25, item.to))
			item.light.Brightness = item.power * on * (0.85 + 0.15 * math.sin(time * 31))
		end
		local flash = time - HIT -- два кадра удара: белый и чёрный
		grade.Brightness = if calm or flash < 0 then 0 elseif flash < 0.034 then 0.45 elseif flash < 0.1 then -0.12 else 0
		grade.Contrast = if calm or flash < 0 or flash >= 0.1 then 0.08 * dark else 1
		grade.Saturation = if calm or flash < 0 or flash >= 0.1 then 0.1 * dark else -1
		while plan[step] and time >= plan[step][1] do
			plan[step][2]()
			struck = struck or plan[step][1] == HIT
			step += 1
		end
		task.wait()
	end

	-- Назад к бою: всё убираем под чёрным кадром, который быстро светлеет.
	for _, item in items do
		item.seconds = 0
	end
	for _, item in lamps do
		item.holder:Destroy()
	end
	for key, value in saved do
		(Lighting :: any)[key] = value
	end
	if air then
		air.Density = haze
	end
	for surface, usual in glows do
		kit.tween(surface, 0.4, { EmissiveStrength = usual })
	end
	actor.cframe, target.cframe = home, stood
	actor:play("Idle")
	Scenes.view = nil
	grade.Contrast, grade.Saturation, grade.Brightness = 0, 0, -1
	kit.tween(grade, 0.45, { Brightness = 0 })
	task.delay(0.5, grade.Destroy, grade)
	close()
	if not struck then
		onHit()
	end
	return skipped
end

return Scenes
