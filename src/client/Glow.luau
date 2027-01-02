-- Мягкий свет: ленты, пятна, частицы и хвосты с картинками из GlowArt. Из него собраны способности в Powers.
-- Детали Fx* из Effects твёрдые и освещаются как предметы, а это складывается с тем, что позади, и поэтому сияет.
-- thick: насколько картинка закрывает то, что позади. 0: чистый свет, но рыжий огонь над зелёной травой желтеет.
-- Только картинка, на исход боя не влияет.
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local THICK = 0.6

local GlowArt = require(script.Parent.GlowArt)
local Skin = require(script.Parent.Skin)

local Glow = {}

local folder = Instance.new("Folder")
folder.Name = "Glow"
folder.Parent = Workspace
Glow.folder = folder
-- На этой невидимой детали держатся точки всех лент и хвостов.
local host = Instance.new("Part")
host.Anchored, host.CanCollide, host.CanQuery, host.CanTouch = true, false, false, false
host.Transparency = 1
host.Size = Vector3.one * 0.2
host.CFrame = CFrame.new()
host.Parent = folder

-- Картинки

local pictures: { [string]: Content } = {}
local asked, done = false, false

-- Картинку, которую давно не показывали, видеокарта забывает и первые кадры рисует вместо неё белый квадрат.
-- Поэтому каждая всегда висит перед камерой еле видной точкой.
local eye = host:Clone()
eye.Parent = folder
local pinned = 0
local function pin(picture: Content)
	local spot = Vector3.new((pinned % 8 - 3.5) * 0.02, (pinned // 8 - 1.5) * 0.02, -3)
	pinned += 1
	local first, last, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
	first.Position, last.Position = spot, spot + Vector3.new(0, 0.006, 0)
	first.Parent, last.Parent = eye, eye
	beam.Attachment0, beam.Attachment1 = first, last
	beam.TextureContent = picture
	beam.Width0, beam.Width1, beam.Segments = 0.006, 0.006, 1
	beam.FaceCamera = true
	beam.Transparency = NumberSequence.new(0.97)
	beam.Parent = folder
end
RunService.PreRender:Connect(function()
	if pinned > 0 then
		eye.CFrame = Workspace.CurrentCamera.CFrame
	end
end)

-- Рисует все картинки понемногу, чтобы кадры не падали. Пока не готово, показ идёт по-старому.
function Glow.prepare()
	if asked then
		return
	end
	asked = true
	task.spawn(function()
		for name in GlowArt.sides do
			local picture, baked = Skin.image(GlowArt.draw(name, Skin.rest))
			if not baked then
				return
			end
			pictures[name] = picture
			pin(picture)
		end
		done = true
	end)
end
function Glow.ready(): boolean
	return done
end

-- Картинка, собранная в другом месте. film: она из 16 кадров сеткой 4 на 4, частица проживает их все.
local films = { flame = true }
function Glow.learn(name: string, picture: Content, film: boolean?)
	pictures[name], films[name] = picture, film
	pin(picture)
end

-- Всё, что меняется каждый кадр. draw получает долю жизни от 0 до 1, ответ false: закончить раньше.
type Item = { began: number, seconds: number, draw: (number) -> any, finish: () -> () }
local live: { Item } = {}
RunService.PreRender:Connect(function()
	local now = os.clock()
	for index = #live, 1, -1 do
		local item = live[index]
		local t = (now - item.began) / item.seconds
		if t >= 0 and (t >= 1 or item.draw(t) == false) then
			table.remove(live, index)
			item.finish()
		end
	end
end)
local function add(seconds: number, wait: number?, draw: (number) -> any, finish: () -> ())
	table.insert(live, { began = os.clock() + (wait or 0), seconds = seconds, draw = draw, finish = finish })
end
-- Просто звать каждый кадр.
function Glow.each(seconds: number, draw: (number) -> any, wait: number?, finish: (() -> ())?)
	add(seconds, wait, draw, finish or function() end)
end

-- Плавности

function Glow.out(t: number): number
	return 1 - (1 - t) ^ 3
end
-- Быстро появляется за up, держится и тает за последние down.
function Glow.hold(t: number, up: number, down: number): number
	return math.clamp(math.min(t / up, (1 - t) / down), 0, 1)
end

-- Лежит в точке at лицом к камере: верх картинки вверх экрана. turn: поворот на экране.
function Glow.facing(at: Vector3, turn: number?): CFrame
	local camera = Workspace.CurrentCamera.CFrame
	return CFrame.fromMatrix(at, camera.XVector, camera.ZVector) * CFrame.Angles(0, turn or 0, 0)
end
-- Точка, у которой «вверх» смотрит вдоль way: туда полетят частицы.
function Glow.along(at: Vector3, way: Vector3): CFrame
	local side = if math.abs(way.Unit.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	return CFrame.lookAt(at, at + way, side) * CFrame.Angles(-math.pi / 2, 0, 0)
end

-- Ленты. Картинка идёт верхом от начала к концу, её левый край смотрит вдоль оси Y точек.

local function point(): Attachment
	local made = Instance.new("Attachment")
	made.Parent = host
	return made
end

-- face: лента всегда лицом к камере, segments: из скольких кусков, long и speed: повтор и бег картинки, dark: не светится, а закрывает.
type Look = { face: boolean?, segments: number?, long: number?, speed: number?, dark: boolean?, bright: number?, near: number?, thick: number? }

-- draw(t, лента, начало, конец) сам ставит точки, ширину и видимость.
function Glow.beam(picture: string, color: Color3, seconds: number, draw: (number, Beam, Attachment, Attachment) -> any, wait: number?, look: Look?)
	local info = look or {} :: Look
	local first, last, beam = point(), point(), Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = first, last
	if pictures[picture] then -- без картинки остаётся ровная полоска
		beam.TextureContent = pictures[picture]
	end
	beam.TextureMode = if info.long then Enum.TextureMode.Wrap else Enum.TextureMode.Stretch
	beam.TextureLength = info.long or 1
	beam.TextureSpeed = info.speed or 0
	beam.FaceCamera = info.face or false
	beam.Segments = info.segments or 1
	beam.CurveSize0, beam.CurveSize1 = 0, 0
	beam.LightEmission = if info.dark then 0 else 1 - (info.thick or THICK)
	beam.LightInfluence = 0
	beam.Brightness = info.bright or 1
	beam.ZOffset = info.near or 0
	beam.Color = ColorSequence.new(color)
	beam.Transparency = NumberSequence.new(1)
	beam.Enabled = false
	beam.Parent = folder
	add(seconds, wait, function(t)
		beam.Enabled = true
		return draw(t, beam, first, last)
	end, function()
		beam:Destroy()
		first:Destroy()
		last:Destroy()
	end)
end

local function seenOf(seen: number | NumberSequence): NumberSequence
	return if type(seen) == "number" then NumberSequence.new(1 - math.clamp(seen, 0, 1)) else seen
end

-- Плоская картинка. look каждый кадр отвечает: место, ширина, длина, видимость (число или Glow.window). Лежит в плоскости XZ, верхом к -Z.
-- Нет места: закончить раньше.
function Glow.quad(picture: string, color: Color3, seconds: number, look: (number) -> (CFrame?, number, number, number | NumberSequence), wait: number?, info: Look?)
	Glow.beam(picture, color, seconds, function(t, beam, first, last)
		local at, wide, long, seen = look(t)
		if not at then
			return false
		end
		local turn = CFrame.fromMatrix(Vector3.zero, at.ZVector, -at.XVector, -at.YVector)
		local half = at.ZVector * long / 2
		first.WorldCFrame = turn + (at.Position - half)
		last.WorldCFrame = turn + (at.Position + half)
		beam.Width0, beam.Width1 = wide, wide
		beam.Transparency = seenOf(seen)
	end, wait, info)
end

-- Видна только часть ленты от from до to, края мягкие. Ленте нужно много кусков (segments): видимость меняется на их стыках.
local STOPS = 12
function Glow.window(from: number, to: number, soft: number, seen: number): NumberSequence
	local keys = {}
	for index = 0, STOPS do
		local at = index / STOPS
		local part = math.clamp((at - from) / soft, 0, 1) * math.clamp((to - at) / soft, 0, 1)
		keys[index + 1] = NumberSequenceKeypoint.new(at, 1 - math.clamp(part * seen, 0, 1))
	end
	return NumberSequence.new(keys)
end

-- Дуга в плоскости XZ вокруг at. look отвечает: место, радиус, углы начала и конца, ширина, видимость (число или Glow.window).
-- Левый край картинки снаружи дуги.
function Glow.arc(picture: string, color: Color3, seconds: number, look: (number) -> (CFrame, number, number, number, number, number | NumberSequence), wait: number?, info: Look?)
	local more = table.clone(info or {} :: any)
	more.segments = more.segments or 22
	Glow.beam(picture, color, seconds, function(t, beam, first, last)
		local at, radius, from, to, wide, seen = look(t)
		for index, angle in { from, to } do
			local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local ahead, outward = at:VectorToWorldSpace(Vector3.new(-out.Z, 0, out.X)), at:VectorToWorldSpace(out)
			local spot = if index == 1 then first else last
			spot.WorldCFrame = CFrame.fromMatrix(at * (out * radius), ahead, outward, ahead:Cross(outward))
		end
		local bend = 4 / 3 * math.tan((to - from) / 4) * radius
		beam.CurveSize0, beam.CurveSize1 = bend, bend
		beam.Width0, beam.Width1 = wide, wide
		beam.Transparency = seenOf(seen)
	end, wait, more)
end

-- Хвост за летящей точкой. look отвечает: где она и какой ширины хвост. life: сколько секунд он держится.
-- Свои хвосты Roblox (Trail) не показывают картинки, нарисованные на устройстве, поэтому хвост собран из двух лент.
function Glow.tail(picture: string, color: Color3, seconds: number, life: number, look: (number) -> (Vector3, number), wait: number?, bright: number?, thick: number?)
	local times: { number }, places: { Vector3 } = {}, {}
	local function was(time: number): Vector3 -- где точка была в это время
		for index = #times, 2, -1 do
			if times[index - 1] <= time then
				local part = (time - times[index - 1]) / (times[index] - times[index - 1])
				return places[index - 1]:Lerp(places[index], math.clamp(part, 0, 1))
			end
		end
		return places[1]
	end
	local wide = 0
	local function put(spot: Attachment, time: number, span: number): number
		local at = was(time)
		local back = was(time - 0.02) - was(time + 0.02)
		if back.Magnitude < 1e-3 then
			spot.WorldPosition = at
			return 0
		end
		local way = back.Unit
		local side = if math.abs(way.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
		spot.WorldCFrame = CFrame.lookAt(at, at + way, side) * CFrame.Angles(0, math.pi / 2, 0)
		return back.Magnitude / 0.04 * span / 3
	end
	local all = seconds + life
	for half = 0, 1 do
		Glow.beam(picture, color, all, function(t, beam, first, last)
			local now = t * all
			local head = math.min(now, seconds)
			if half == 0 and now < seconds + 0.05 and head > (times[#times] or -1) then
				local at
				at, wide = look(head / seconds)
				table.insert(times, head)
				table.insert(places, at)
			end
			if #times < 2 then
				return nil
			end
			local span = (head - math.max(0, now - life)) / 2
			beam.CurveSize0 = put(first, head - span * half, span)
			beam.CurveSize1 = put(last, head - span * (half + 1), span)
			local fade = math.min(1, span * 2 / life * 1.4)
			beam.Width0 = wide * (if half == 0 then 1 else 0.62)
			beam.Width1 = wide * (if half == 0 then 0.62 else 0.08)
			beam.Transparency = if half == 0
				then NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.12, 1 - fade),
					NumberSequenceKeypoint.new(1, 1 - 0.75 * fade),
				})
				else NumberSequence.new(1 - 0.75 * fade, 1)
			return nil
		end, wait, { face = true, segments = 9, bright = bright, thick = thick, long = if picture == "flow" or picture == "stream" then 12 else nil })
	end
end

-- Частицы

local function sequence(values: any): NumberSequence
	if type(values) == "number" then
		return NumberSequence.new(values)
	end
	local keys = {}
	for index, value in values do
		keys[index] = NumberSequenceKeypoint.new((index - 1) / (#values - 1), value)
	end
	return NumberSequence.new(keys)
end
local function blend(colors: any): ColorSequence
	if typeof(colors) == "Color3" then
		return ColorSequence.new(colors)
	end
	local keys = {}
	for index, value in colors do
		keys[index] = ColorSequenceKeypoint.new((index - 1) / (#colors - 1), value)
	end
	return ColorSequence.new(keys)
end

-- count: сколько сразу. rate и seconds: сколько в секунду и как долго. place: место, частицы летят вдоль его «вверх».
-- size, seen: одно число или список по ходу жизни частицы. color: цвет или список. life, speed: { от, до }.
-- along: вытянута по полёту, squash: насколько, area: не из точки, а из такого объёма, shape: какой он формы.
type Spray = {
	count: number?,
	rate: number?,
	seconds: number?,
	life: { number },
	speed: { number },
	size: any,
	seen: any?,
	color: any,
	bright: number?,
	spread: number?,
	drag: number?,
	pull: Vector3?,
	along: boolean?,
	squash: any?,
	spin: number?,
	dark: boolean?,
	near: number?,
	thick: number?,
	area: Vector3?,
	shape: Enum.ParticleEmitterShape?,
	rim: boolean?,
	wait: number?,
	stuck: boolean?,
	lean: number?, -- насколько градусов повёрнута на экране, вместо любого поворота
	till: (() -> boolean)?, -- пока отвечает «да», частицы живут, потом исчезают все разом
}
function Glow.spray(picture: string, place: CFrame | ((number) -> CFrame?), info: Spray)
	if info.wait then
		local later = table.clone(info)
		later.wait = nil
		task.delay(info.wait, Glow.spray, picture, place, later)
		return
	end
	local emitter = Instance.new("ParticleEmitter")
	emitter.TextureContent = pictures[picture]
	if films[picture] then
		emitter.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		emitter.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	end
	emitter.Lifetime = NumberRange.new(info.life[1], info.life[2])
	emitter.Speed = NumberRange.new(info.speed[1], info.speed[2])
	emitter.Size = sequence(info.size)
	local seen = if type(info.seen) == "table" then table.clone(info.seen) else info.seen or { 1, 1, 0 }
	if type(seen) == "table" then
		for index, value in seen do
			seen[index] = 1 - value
		end
	else
		seen = 1 - seen
	end
	emitter.Transparency = sequence(seen)
	emitter.Color = blend(info.color)
	emitter.LightEmission = if info.dark then 0 else 1 - (info.thick or THICK)
	emitter.LightInfluence = if info.dark then 0.6 else 0
	emitter.Brightness = info.bright or 1
	emitter.SpreadAngle = Vector2.one * (info.spread or 0)
	emitter.Drag = info.drag or 0
	emitter.Acceleration = info.pull or Vector3.zero
	emitter.ZOffset = info.near or 0
	emitter.LockedToPart = info.stuck or false
	if info.squash then
		emitter.Squash = sequence(info.squash)
	end
	if info.along then
		emitter.Orientation = Enum.ParticleOrientation.VelocityParallel
		emitter.Rotation = NumberRange.new(-90) -- верх картинки вперёд
	elseif info.lean then
		emitter.Rotation = NumberRange.new(-info.lean, info.lean)
	elseif picture ~= "flame" then
		emitter.Rotation = NumberRange.new(0, 360)
	else
		emitter.Rotation = NumberRange.new(-25, 25)
	end
	if info.spin then
		emitter.RotSpeed = NumberRange.new(-info.spin, info.spin)
	end
	emitter.Rate = info.rate or 0
	emitter.Enabled = info.rate ~= nil

	local start = if type(place) == "function" then place(0) or CFrame.new() else place
	local holder
	if info.area then
		holder = Instance.new("Part")
		holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch = true, false, false, false
		holder.Transparency = 1
		holder.Size = info.area
		holder.CFrame = start
		emitter.Shape = info.shape or Enum.ParticleEmitterShape.Box
		emitter.ShapeStyle = if info.rim then Enum.ParticleEmitterShapeStyle.Surface else Enum.ParticleEmitterShapeStyle.Volume
		holder.Parent = folder
	else
		holder = point()
		holder.WorldCFrame = start
	end
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Parent = holder
	if info.count then
		emitter:Emit(info.count)
	end
	if info.till then -- гаснет разом, если стало не нужно
		task.spawn(function()
			while holder.Parent and info.till() do
				task.wait()
			end
			holder:Destroy()
		end)
	end
	if not info.rate then
		Debris:AddItem(holder, info.life[2] + 0.2)
		return
	end
	add(info.seconds or 1, nil, function(t)
		if type(place) ~= "function" then
			return nil
		end
		local at = place(t)
		if not at then
			return false
		end
		if holder:IsA("Attachment") then
			holder.WorldCFrame = at
		else
			holder.CFrame = at
		end
		return nil
	end, function()
		emitter.Enabled = false
		Debris:AddItem(holder, info.life[2] + 0.2)
	end)
end

-- Свет на земле и телах вокруг: вспыхивает и гаснет. place как у частиц.
function Glow.lamp(place: Vector3 | ((number) -> Vector3?), color: Color3, range: number, bright: number, seconds: number, up: number?)
	local holder = point()
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = color, math.min(range, 60), 0
	light.Parent = holder
	add(seconds, nil, function(t)
		local at = if type(place) == "function" then place(t) else place
		if not at then
			return false
		end
		holder.WorldPosition = at
		light.Brightness = bright * 0.4 * Glow.hold(t, up or 0.08, 0.6)
		return nil
	end, function()
		holder:Destroy()
	end)
end

-- Мир темнеет, а светлое становится ярче: на этом фоне свет виден лучше всего. deep: от 0 до 1, tint: чем отливает.
function Glow.dusk(seconds: number, deep: number, tint: Color3?)
	local shade = Instance.new("ColorCorrectionEffect")
	shade.Parent = Lighting
	Debris:AddItem(shade, seconds + 0.7)
	local function go(time: number, goal)
		TweenService:Create(shade, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
	end
	go(0.15, { Brightness = -0.14 * deep, Contrast = 0.12 * deep, TintColor = Color3.new(1, 1, 1):Lerp(tint or Color3.fromRGB(255, 176, 158), deep) })
	task.delay(seconds, go, 0.55, { Brightness = 0, Contrast = 0, TintColor = Color3.new(1, 1, 1) })
end

-- Белая вспышка на весь экран. tint: чем отливает, soft: игрок просил меньше мельканий.
function Glow.blink(soft: boolean, tint: Color3)
	local flash = Instance.new("ColorCorrectionEffect")
	flash.Brightness, flash.Contrast = if soft then 0.08 else 0.42, if soft then 0 else 0.25
	flash.TintColor = tint
	flash.Parent = Lighting
	TweenService:Create(flash, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0, Contrast = 0, TintColor = Color3.new(1, 1, 1) }):Play()
	task.delay(0.35, flash.Destroy, flash)
end

-- Небо темнеет на всю сценку. going: идёт ли она ещё, tint: чем отливает мир.
function Glow.gloom(seconds: number, going: () -> boolean, tint: Color3)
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
		shade.TintColor = Color3.new(1, 1, 1):Lerp(tint, deep)
	end)
end

return Glow
