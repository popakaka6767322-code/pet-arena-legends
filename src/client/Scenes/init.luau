-- Сцены особых ударов: четыре секунды с живой камерой и своим небом, у каждой стихии своя (соседние файлы),
-- а бьёт почти каждое существо своей вещью (Signs).
-- Только картинка: урон считает сервер. Любое нажатие пропускает показ.
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")

local Creature = require(script.Parent.Creature)
local Effects = require(script.Parent.Effects)
local Sfx = require(script.Parent.Sfx)
local Signs = require(script.Signs)
local Ui = require(script.Parent.Ui)

local kit = Effects.kit

-- Камера сцены. Пока она есть, камера боя берёт место и угол отсюда.
local Scenes = { view = nil :: ((dt: number) -> (CFrame, number))? }

local WHITE = Color3.new(1, 1, 1)
local SMOOTH = 1 / 14 -- пламя меняет форму столько раз в секунду, как в рисованном мультфильме
-- Крупные детали, без которых сцену не показать. Первая: небо.
local PARTS = {
	Fire = { "Sky", "Slab", "Rift", "Crater", "Flame" },
	Water = { "Aurora", "Slab", "Wave", "Ice", "Pool" },
	Air = { "Vortex", "Slab", "Funnel", "Core", "Pit" },
	Earth = { "Cave", "Slab", "Fissure", "Pit", "Jaw", "Chin", "Jet" },
	Light = { "Heaven", "Slab", "Halo", "Lance", "Orb", "Pit" },
	Shadow = { "Night", "Slab", "Iris", "Lid", "Tendril", "Puddle", "Jet" },
}

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function within(time: number, from: number, to: number): number
	return math.clamp((time - from) / (to - from), 0, 1)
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

-- Собраны ли детали сцены этого существа. Первый вызов собирает их, поэтому бой зовёт её заранее.
function Scenes.has(family: string, species: string): boolean
	local sign = Signs.of[species]
	local parts = table.clone(if sign then Signs.parts[family] else PARTS[family])
	if sign then
		table.insert(parts, sign.kind)
		if sign.act == "bite" then
			table.insert(parts, sign.kind .. "Jaw")
		end
	end
	local ready = true
	for _, kind in parts do -- спрашиваем про все сразу: первый же вопрос и начинает сборку детали
		ready = Creature.pieces("Fx" .. kind) ~= nil and ready
	end
	return ready
end

-- Всё, из чего сцены собирают показ: место, размеры бойцов, детали, свет.
local function stageOf(actor, target, family: string, missed: boolean?)
	local began = os.clock()
	local matter = kit.matter[family]
	local home, stood = actor.cframe, target.cframe
	local start, goal = home.Position, stood.Position
	local way = Vector3.new(goal.X - start.X, 0, goal.Z - start.Z)
	local far = way.Magnitude
	way = way.Unit
	local s = {
		actor = actor,
		target = target,
		missed = missed == true,
		matter = matter,
		way = way,
		far = far, -- между бойцами
		floor = start.Y,
		ahead = CFrame.lookAt(Vector3.zero, way),
		tall = actor:height(),
		high = target:height(),
		size = math.max(actor:height(), actor:front() * 1.1) / 5.35, -- во сколько раз боец крупнее волка
		foe = math.max(target:height(), target:front() * 1.1) / 5.35,
		kit = kit,
		play = Sfx.play,
		smooth = smooth,
		within = within,
		slow = slow,
		smoke = table.clone(matter), -- дым цвета пластин
		items = {},
		lamps = {},
		eyes = {}, -- где камера сейчас и где будет через миг: при смене плана она прыгает
		eye = start, -- где камера сцены
		glows = {}, -- сколько светится шкура обычно: у пробуждённых и окрашенных по-своему
	}
	s.smoke.texture, s.smoke.color, s.smoke.light = "rbxasset://textures/particles/smoke_main.dds", matter.plate, matter.plate:Lerp(WHITE, 0.25)
	s.own = table.clone(matter) -- у крупных деталей свои цвета в точках, их не красим
	s.own.color = WHITE
	s.hot = table.clone(matter) -- языки, разломы и воронки: у огня свои цвета, остальные серые и красятся
	s.hot.color = if family == "Fire" then WHITE elseif family == "Shadow" then matter.color else matter.light
	for _, part in actor.model:GetChildren() do
		local surface = part:FindFirstChildWhichIsA("SurfaceAppearance")
		if surface then
			s.glows[surface] = surface.EmissiveStrength
		end
	end

	function s.clock(): number
		return os.clock() - began
	end
	-- вдоль удара, вверх, к обычной камере: так сцена одинакова для обеих сторон
	function s.spot(along: number, up: number, side: number): Vector3
		return start + way * along + Vector3.new(0, up, side)
	end
	-- Боец разворачивается лицом к врагу.
	function s.face(time: number): CFrame
		return home.Rotation:Lerp(s.ahead, smooth(time * 3))
	end
	-- Враг: стоит на месте со сдвигом. При промахе с секунды at отскакивает назад, и сдвиг его не касается.
	function s.move(time: number, at: number, shift: CFrame)
		if s.missed then
			local t = kit.out(within(time, at, at + 0.4))
			shift = CFrame.new(way * t * 9 * s.foe + Vector3.new(0, math.sin(t * math.pi) * 3, -4 * t))
		end
		target.cframe = CFrame.new(goal) * shift * stood.Rotation
	end
	-- Особое движение так, чтобы удар пришёлся на секунду at.
	function s.strike(at: number)
		local left = at - s.clock()
		actor:play("Ultimate", 0.72 / math.max(0.2, left))
	end
	-- Швы на шкуре разгораются.
	function s.shine(times: number, seconds: number)
		for surface, usual in s.glows do
			kit.tween(surface, seconds, { EmissiveStrength = usual * times })
		end
	end
	function s.show(kind: string, stuff, seconds: number, look, wait: number?)
		local item = kit.show(kind, stuff, seconds, look, wait)
		table.insert(s.items, item)
		return item
	end
	-- Свет: загорается, дрожит и гаснет.
	function s.lamp(at: Vector3, range: number, power: number, from: number, to: number, color: Color3?)
		local holder = kit.anchor(at, 6)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = color or matter.light:Lerp(matter.color, 0.4), range, 0
		light.Parent = holder
		-- 0.35: в самой игре точечный свет сильнее, чем в просмотре сцен, и выбеливает бойцов
		table.insert(s.lamps, { holder = holder, light = light, power = power * 0.35, from = from, to = to })
	end
	-- Язык пламени, воды или света. lean: наклон наружу, up: во сколько раз выше обычного.
	function s.flame(at: CFrame, wide: number, up: number, seconds: number, wait: number?, lean: number?)
		local turn = math.random() * 6
		s.show(if family == "Fire" then "Flame" else "Jet", s.hot, seconds, function(t)
			local rise = math.min(1, t * 5) ^ 0.6
			local fall = (1 - t) ^ 0.7
			local beat = s.clock() // SMOOTH
			return at * CFrame.Angles(lean or 0, 0, 0) * CFrame.Angles(0, turn + beat * 2.4, 0),
				Vector3.new(wide * (0.3 + 0.7 * rise) * fall, up * rise * (0.8 + 0.2 * fall) * (1 + 0.12 * math.sin(beat * 2)), wide * (0.3 + 0.7 * rise) * fall)
		end, wait)
	end
	-- Волна по полу: тонкий рваный гребень, расходится и тает.
	function s.ripple(at: Vector3, radius: number, seconds: number, wait: number?)
		s.show("Ring", matter, seconds, function(t)
			local wide = radius / 5 * (0.08 + 0.92 * kit.out(t))
			return CFrame.new(at) * CFrame.Angles(0, t, 0), Vector3.new(wide, 1.6 * (1 - t) + 0.1, wide), 0.5 + 0.5 * t
		end, wait)
	end
	-- Разлом бежит из точки, плиты по краям встают дыбом.
	function s.rift(at: Vector3, angle: number, long: number, wide: number, speed: number, wait: number?)
		local place = CFrame.new(at + Vector3.yAxis * 0.05) * s.ahead * CFrame.Angles(0, angle, 0)
		s.show(if family == "Fire" then "Rift" else "Fissure", s.hot, 4, function(t)
			local run = kit.out(math.min(1, t * 4 / speed))
			return place, Vector3.new(wide * (0.15 + 0.85 * run), 0.2 + 1.1 * run, long / 10 * (0.04 + 0.96 * run))
		end, wait)
	end
	-- Воронка с торчащими плитами.
	function s.crater(at: Vector3, size: number, seconds: number)
		s.show(if family == "Fire" then "Crater" else "Pit", s.hot, seconds, function(t)
			local grow = kit.pop(math.min(0.5, t * seconds * 2), 0.4, 0.001)
			return CFrame.new(at), Vector3.new(0.92, 0.3 + 0.85 * grow, 0.92) * (0.35 + 0.65 * grow) * 0.74 * size
		end)
	end
	-- Обломок взлетает и падает. slowed: летит по замедленному времени удара. Плиты пола, если kind не задан.
	function s.chunk(at: Vector3, push: Vector3, big: number, seconds: number, wait: number?, slowed: boolean?, kind: string?, stuff)
		local turn, spin = kit.roll(), 1.5 + math.random() * 3
		s.show(kind or "Slab", stuff or matter, seconds, function(t)
			local time = if slowed then slow(t * seconds) else t * seconds
			local y = at.Y + push.Y * time - 21 * time * time
			local place = Vector3.new(at.X + push.X * time, math.max(start.Y + 0.15, y), at.Z + push.Z * time)
			local clear = 1 -- вплотную к камере обломок исчезает
			for _, eye in s.eyes do
				clear = math.min(clear, math.clamp((place - eye).Magnitude / 4 - 1.25, 0, 1))
			end
			return CFrame.new(place) * CFrame.Angles(time * spin, time * spin * 0.6, time) * turn, big * math.min(1, t * 12, (1 - t) * 6) * clear
		end, wait)
	end
	-- Искры тянутся вверх вокруг точки.
	function s.sparks(at: Vector3, count: number, wide: number, seconds: number, spread: number, wait: number?)
		for index = 1, count do
			local from = at + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 2 * wide
			local lift, drift = 3 + math.random() * 4, math.random() * 6
			s.show("Star", if index % 3 == 0 then kit.bright(matter) else matter, seconds, function(t)
				return CFrame.new(from + Vector3.new(math.sin(t * 5 + drift) * 0.3, t * lift, 0)), 0.1 * math.sin(t * math.pi) + 0.01
			end, (wait or 0) + index * spread)
		end
	end
	return s
end

-- Показывает сцену стихии и ждёт её конца. onHit: миг удара. Возвращает true, если показ пропустили.
function Scenes.run(actor, target, family: string, missed: boolean?, onHit: () -> ()): boolean
	local skipped, struck = false, false
	local home, stood = actor.cframe, target.cframe
	local s = stageOf(actor, target, family, missed)
	-- hit, long: секунды удара и конца; light: свет арены; pole(time): куда смотрит верхушка неба; plan: что и когда происходит;
	-- shots: с какой секунды какой план; move(time): где бойцы; sky(time): яркость неба; mood(time): сдвиг цвета кадра; shade(time): полная темнота; dawn: когда светлеет; stand: где боец в последнем плане
	s.sign = Signs.of[actor.species] -- своя огромная вещь, если есть
	local scene = (require(script:FindFirstChild(family)) :: any)(s)
	if s.sign then
		scene = Signs.scene(s, scene, s.sign)
	end
	local clock, plan, shots = s.clock, scene.plan, scene.shots

	local middle = s.spot(s.far / 2, 0, 0)
	local sky = s.show(PARTS[family][1], s.own, scene.long + 1, function()
		local up = CFrame.lookAt(middle, middle + scene.pole(clock())) * CFrame.Angles(-math.pi / 2, 0, 0)
		return up * CFrame.Angles(0, clock() * (scene.spin or 0.03), 0), 7.6, 1 - within(clock(), 0.02, 0.32)
	end)
	for _, part in sky.parts do
		part.Material, part.Color = Enum.Material.Neon, WHITE
	end

	local grade = Instance.new("ColorCorrectionEffect")
	grade.Parent = Lighting
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	local saved, haze = {}, if air then air.Density else 0
	for key in scene.light do
		saved[key] = (Lighting :: any)[key]
	end
	local calm = GuiService.ReducedMotionEnabled

	local function shot(time: number)
		local index = 1
		while shots[index + 1] and time >= shots[index + 1][1] do
			index += 1
		end
		local ends = if shots[index + 1] then shots[index + 1][1] else scene.long
		return shots[index][2](within(time, shots[index][1], ends), time)
	end
	Scenes.view = function(dt: number): (CFrame, number)
		local eye, look, field, lean = shot(clock())
		s.eye = eye
		local moved = if calm then Vector3.zero else Effects.shakeOffset(dt)
		return CFrame.lookAt(eye + moved, look) * CFrame.Angles(0, 0, math.rad(lean or 0)), field
	end
	local close = curtain(function()
		skipped = true
	end)

	local step = 1
	local fine, problem = pcall(function() -- ошибка в показе не должна остановить бой
		while true do
			local time = clock()
			if skipped or time >= scene.long then
				break
			end
			scene.move(time)
			s.eyes = { (shot(time)), (shot(time + 0.05)) }
			-- небо, свет и цвет
			local night = if scene.shade then scene.shade(time) else 0 -- гасит свет совсем, видны только светящиеся детали
			local dark = smooth(time / 0.32) * (if scene.dawn then 1 - smooth(within(time, scene.dawn, scene.dawn + 0.5)) else 1)
			sky.parts[#sky.parts].Color = WHITE:Lerp(Color3.new(), 1 - scene.sky(time))
			for key, value in scene.light do
				(Lighting :: any)[key] = if type(value) == "number"
					then (saved[key] + (value - saved[key]) * dark) * (1 - night)
					else saved[key]:Lerp(value, dark):Lerp(Color3.new(), night)
			end
			if air then
				air.Density = haze * (1 - smooth(time / 0.32))
			end
			for _, item in s.lamps do
				local on = within(time, item.from, item.from + 0.08) * (1 - within(time, item.to - 0.25, item.to))
				item.light.Brightness = item.power * on * (0.85 + 0.15 * math.sin(time * 31))
			end
			local flash = time - scene.hit -- два кадра удара: белый и чёрный
			local frozen = not calm and flash >= 0 and flash < 0.1
			local light, contrast, colour = 0, 0.08 * dark, 0.1 * dark
			if scene.mood then
				light, contrast, colour = scene.mood(time)
			end
			grade.Brightness = if not frozen then light elseif flash < 0.034 then 0.45 else -0.12
			grade.Contrast = if frozen then 1 else contrast
			grade.Saturation = if frozen then -1 else colour
			while plan[step] and time >= plan[step][1] do
				plan[step][2]()
				step += 1
			end
			if not struck and time >= scene.hit then
				struck = true
				onHit()
			end
			task.wait()
		end
	end)
	if not fine then
		warn(`Сцена {actor.species}: {problem}`)
	end

	-- Назад к бою: всё убираем под чёрным кадром, который быстро светлеет.
	for _, item in s.items do
		item.seconds = 0
	end
	for _, item in s.lamps do
		item.holder:Destroy()
	end
	for key, value in saved do
		(Lighting :: any)[key] = value
	end
	if air then
		air.Density = haze
	end
	for surface, usual in s.glows do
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
