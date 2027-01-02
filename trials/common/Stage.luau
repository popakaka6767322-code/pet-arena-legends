-- Общее для проб: существа, которые живут в реальном времени, отметки ударов на земле, вспышки, замирание на ударах.
-- Правила каждой пробы лежат у неё самой, здесь только картинка.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Creature = require(script.Parent.Creature)
local Effects = require(script.Parent.Effects)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)
local Data = require(ReplicatedStorage.Shared.Data)
local Land = require(ReplicatedStorage.Shared.Land)

local kit = Effects.kit
local up = Vector3.yAxis

local Stage = {}

local folder = Ui.make("Folder", { Name = "Stage" }, Workspace)
Stage.folder = folder

local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = { Workspace.Terrain }
ray.IgnoreWater = true

-- По этой детали тоже можно ходить: мост.
function Stage.floor(part: BasePart)
	ray:AddToFilter(part)
end

-- Где земля в этой точке и куда она наклонена.
function Stage.ground(x: number, z: number): (Vector3, Vector3)
	local hit = Workspace:Raycast(Vector3.new(x, 130, z), up * -220, ray)
	if hit then
		return hit.Position, hit.Normal
	end
	return Vector3.new(x, Land.height(x, z), z), up
end

function Stage.family(species: string)
	return kit.matter[Data.species[species].family]
end

-- Далеко ли от камеры: далёкое не рисуем и не озвучиваем. 1 рядом, 0 дальше reach.
function Stage.near(at: Vector3, reach: number): number
	return math.max(0, 1 - (at - Workspace.CurrentCamera.CFrame.Position).Magnitude / reach)
end

-- Время

local pause, slow = 0, 0
local lost = 0 -- на сколько секунд игра отстала от настоящих часов из-за замираний и замедлений

-- Замирание на сильном ударе.
function Stage.stop(seconds: number)
	pause = math.max(pause, seconds)
end
-- Замедление после удачного уворота.
function Stage.drag(seconds: number)
	slow = math.max(slow, seconds)
end
-- Сколько времени проходит в игре за настоящие dt секунд.
function Stage.time(real: number): number
	local dt = math.min(real, 0.05)
	pause, slow = math.max(0, pause - dt), math.max(0, slow - dt)
	local passed = dt * (if pause > 0 then 0.04 elseif slow > 0 then 0.35 else 1)
	lost += real - passed
	return passed
end
-- Часы, которые замирают вместе с игрой.
function Stage.clock(): number
	return os.clock() - lost
end

-- Вибрация геймпада: power от 0 до 1, за seconds секунд затихает. Слабая не перебивает сильную.
local buzz = Ui.make("HapticEffect", { Type = Enum.HapticEffectType.Custom }, folder)
local buzzing, buzzed = 0, 0
function Stage.buzz(power: number, seconds: number)
	local now = os.clock()
	if UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad or (now < buzzed and power < buzzing) then
		return
	end
	buzzing, buzzed = power, now + seconds
	buzz:Stop()
	buzz:SetWaveformKeys({
		FloatCurveKey.new(0, power, Enum.KeyInterpolationMode.Linear),
		FloatCurveKey.new(seconds * 1000, 0, Enum.KeyInterpolationMode.Linear),
	})
	buzz:Play()
end

-- Существа

-- info: { name, size, reach } reach: с какого расстояния видна подпись
function Stage.body(species: string, info)
	local body = {
		species = species,
		size = info.size,
		busy = 0, -- до этой секунды играет удар, походку не включаем
		lean = up,
		popped = -9,
		tag = nil :: any,
		gone = false,
	} :: any
	body.creature = Creature.new(species, CFrame.new(0, -50, 0), folder)
	body.creature:resize(info.size)
	if info.name then
		body.tag = Ui.make("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one * 0.2 }, folder)
		local sign = Ui.make("BillboardGui", { Size = UDim2.fromOffset(150, 40), AlwaysOnTop = true, MaxDistance = info.reach or 90, LightInfluence = 0 }, body.tag)
		body.label = Ui.text({ Size = UDim2.new(1, 0, 0, 22), Text = info.name }, 18, sign)
		Ui.outline(body.label)
		body.bar = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 25), Size = UDim2.fromOffset(84, 9), BackgroundColor3 = Color3.fromRGB(14, 12, 20), Visible = false }, sign)
		body.fill = Ui.make("Frame", { Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2), BackgroundColor3 = Color3.fromRGB(222, 70, 52) }, body.bar)
	end
	return body
end

function Stage.remove(body)
	body.gone = true
	body.creature:destroy()
	if body.tag then
		body.tag:Destroy()
	end
end

-- Полоска здоровья над головой. Целому не показываем.
function Stage.health(body, share: number)
	if body.tag then
		body.bar.Visible = share < 0.999
		body.fill.Size = UDim2.new(math.clamp(share, 0, 1), -2, 1, -2)
	end
end

-- Новый размер: существо растёт рывком, с перехлёстом.
function Stage.grow(body, size: number)
	body.old, body.size, body.popped = body.creature.size, size, os.clock()
end

-- Ставит существо на землю. y: высота прыжка, tilt: нос вверх или вниз. Двуногие на склоне стоят ровно.
function Stage.place(body, x: number, z: number, look: Vector3, dt: number, y: number?, tilt: number?, straight: boolean?)
	local creature = body.creature
	local since = (os.clock() - body.popped) / 0.45
	if since < 1 then
		creature:resize(body.old + (body.size - body.old) * (1 + 2.4 * (since - 1) ^ 3 + 1.4 * (since - 1) ^ 2))
	elseif creature.size ~= body.size then
		creature:resize(body.size)
	end
	local at, normal = Stage.ground(x, z)
	if normal.Y < 0.84 then -- на краю обрыва не заваливается набок: клонится не больше чем на 33 градуса
		normal = Vector3.new(normal.X, 0, normal.Z).Unit * 0.54 + up * 0.84
	end
	body.lean = body.lean:Lerp(if straight or (y or 0) > 0 then up else normal, math.min(1, dt * 8)).Unit
	local right = look:Cross(body.lean).Unit
	creature.cframe = CFrame.fromMatrix(at + up * (y or 0), right, body.lean) * CFrame.Angles(tilt or 0, 0, 0)
	if body.tag then
		body.tag.CFrame = CFrame.new(at + up * ((y or 0) + creature:height() + 1.6))
	end
end

-- Походка по скорости. Занят ударом: бегут одни лапы, и только если удар это разрешил. air: лапы в воздухе.
function Stage.walk(body, speed: number, air: boolean?)
	local creature, data = body.creature, Creature.data(body.species)
	local size = creature.size
	local brisk = math.min(data.walk * 2, (data.walk + data.run) / 2) -- с такой скорости уже бежит
	local clip = if speed < 1.5 then "Idle" elseif speed < brisk * size then "Walk" else "Run"
	local pace = if clip == "Idle" then 1 else math.clamp(speed / size / (if clip == "Walk" then data.walk else data.run), 0.6, 2.6)
	if os.clock() < body.busy then
		if body.run then
			creature:stride(if clip == "Idle" or air then nil else clip, pace, if type(body.run) == "string" then body.run else nil)
		end
		return
	end
	creature:play(clip)
	creature.speed = pace
end

-- Кусок движения от from до to секунд, растянутый на seconds.
-- run: лапы при этом бегут. Вместо true можно назвать лапу, которая занята ударом, например "FUpR".
function Stage.act(body, clip: string, from: number, to: number, seconds: number, run: (boolean | string)?)
	local creature = body.creature
	creature:play(clip, (to - from) / seconds)
	creature.time, creature.fade = from, 0.4
	body.busy, body.run = os.clock() + seconds, run
	if not run then
		creature:stride(nil)
	end
end

-- Замах ровно на seconds, потом Stage.follow доводит удар до конца. heavy: бьёт обеими лапами сверху.
local HIT_AT = 0.45 -- доля движения, когда удар попадает
function Stage.windUp(body, heavy: boolean, seconds: number)
	local clip = if heavy then "Ultimate" else "Attack"
	body.clip, body.hit = clip, body.creature:length(clip) * HIT_AT
	Stage.act(body, clip, 0, body.hit, seconds)
end
function Stage.follow(body)
	if body.clip then
		Stage.act(body, body.clip, body.hit, body.hit + 0.4, 0.4)
		body.clip = nil
	end
end

-- Падает и рассыпается.
function Stage.fall(body, quick: boolean?)
	local creature, matter = body.creature, Stage.family(body.species)
	body.gone = true
	if body.tag then
		body.tag:Destroy()
		body.tag = nil
	end
	creature:play("Faint", if quick then 2.6 else 1.6)
	task.delay(if quick then 0.45 else 0.9, function()
		local at = creature.cframe.Position
		if Stage.near(at, 160) > 0 then
			kit.debris(creature:middle(), at.Y, matter, if quick then 6 else 14, 5 + 4 * creature.size)
			kit.puff(creature:middle(), matter, 14, 1.4 * creature.size, 9)
		end
		creature:destroy()
	end)
end

-- Отметки: куда придётся удар

local marks = {}
local DANGER = Creature.neon(Color3.fromRGB(255, 46, 30))

-- zone: { shape = "circle", x, z, radius } или { shape = "line", x, z, dx, dz, long, wide }. key: чей удар.
function Stage.mark(key: any, zone, seconds: number, color: Color3?)
	Stage.unmark(key)
	local at = Stage.ground(zone.x, zone.z)
	if zone.shape == "line" then
		local other = Stage.ground(zone.x + zone.dx * zone.long, zone.z + zone.dz * zone.long)
		at = Vector3.new(at.X, (at.Y + other.Y) / 2, at.Z)
	end
	local parts = {}
	for index = 1, 2 do -- бледное: всё место удара, яркое растёт и заполняет его к самому удару
		parts[index] = Ui.make("Part", {
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Shape = if zone.shape == "circle" then Enum.PartType.Cylinder else Enum.PartType.Block,
			Material = Enum.Material.Neon,
			Color = if color then Creature.neon(color) else DANGER,
			Transparency = if index == 1 then 0.82 else 0.6,
		}, folder)
	end
	marks[key] = { zone = zone, at = at, parts = parts, began = 0, seconds = seconds }
end
function Stage.unmark(key: any)
	local mark = marks[key]
	if mark then
		marks[key] = nil
		for _, part in mark.parts do
			part:Destroy()
		end
	end
end
Stage.halt = false -- мир замер на время сценки: отметки не заполняются и не торчат в крупном плане
local function drawMarks(dt: number)
	for key, mark in marks do
		for _, part in mark.parts do
			part.LocalTransparencyModifier = if Stage.halt then 1 else 0
		end
		if Stage.halt then
			continue
		end
		mark.began += dt
		local share, zone = math.min(1, mark.began / mark.seconds), mark.zone
		if mark.began > mark.seconds + 1 then -- хозяин удара пропал
			Stage.unmark(key)
			continue
		end
		for index, part in mark.parts do
			local full = if index == 1 then 1 else math.max(0.02, share)
			local high = if index == 1 then 2.4 else 2.6 -- низкая пластина тонет в склоне, эта видна с любой стороны
			if zone.shape == "circle" then
				part.Size = Vector3.new(high, zone.radius * 2 * full, zone.radius * 2 * full)
				part.CFrame = CFrame.new(mark.at) * CFrame.Angles(0, 0, math.pi / 2)
			else
				part.Size = Vector3.new(zone.wide * 2, high, zone.long * full)
				part.CFrame = CFrame.lookAt(mark.at, mark.at + Vector3.new(zone.dx, 0, zone.dz)) * CFrame.new(0, 0, -zone.long * full / 2)
			end
		end
	end
end

-- Удары

-- Три рваных следа когтей лицом к камере.
function Stage.claws(at: Vector3, matter, size: number, heavy: boolean?)
	local facing = CFrame.lookAt(at, Workspace.CurrentCamera.CFrame.Position)
		* CFrame.Angles(0, 0, math.rad(if heavy then 78 else 34) * (if math.random() < 0.5 then 1 else -1))
	local long = size * (if heavy then 1.15 else 0.7)
	for index = -1, 1 do
		for layer, paint in { matter, kit.bright(matter) } do
			local wide = if layer == 1 then 0.9 else 0.4
			kit.show("Blade", paint, 0.24, function(t)
				local cut = math.min(1, t * 5)
				return facing * CFrame.new(index * 0.95 * long, (1 - cut) * long * 1.5, -0.1 * layer),
					Vector3.new(long * wide * (1 - t * t) + 0.02, long * (0.2 + 0.7 * cut), long * wide * (1 - t))
			end, (index + 1) * 0.02)
		end
	end
end

-- Попадание в тело.
function Stage.hit(body, matter, heavy: boolean?)
	local creature = body.creature
	local size, middle = math.clamp(creature.size, 0.6, 2.2), creature:middle()
	Effects.flash(creature)
	kit.puff(middle, matter, if heavy then 14 else 7, 0.8 * size, 9)
	kit.debris(middle, creature.cframe.Position.Y, matter, if heavy then 9 else 4, 5 + 3 * size)
	if heavy then
		kit.flare(middle, matter, 2.6 * size)
	end
	if os.clock() > body.busy then
		Stage.act(body, "Hit", 0.05, 0.4, 0.3)
	end
end

-- Удар по земле: трещины, волна, обломки. radius: докуда достал.
function Stage.slam(at: Vector3, matter, radius: number)
	local close = Stage.near(at, 150)
	if close <= 0 then
		return
	end
	kit.wave(CFrame.new(at + up * 0.3), matter, radius, 0.5)
	kit.crack(at + up * 0.2, matter, radius * 0.7, 1.4)
	kit.debris(at + up, at.Y, matter, 10, 5 + radius * 0.6)
	kit.puff(at + up, matter, 14, 0.8 + radius * 0.1, 10, 2)
	kit.shake(close * math.min(1.2, 0.4 + radius * 0.05))
	Sfx.play("slam", math.clamp(1.35 - radius * 0.035, 0.65, 1.2))
end

-- Язык пламени стоит на земле и гаснет.
function Stage.flame(at: Vector3, matter, wide: number, tall: number, seconds: number, wait: number?)
	local turn = math.random() * 6
	kit.show("Flame", if math.random() < 0.5 then matter else kit.bright(matter), seconds, function(t)
		local rise, fall = math.min(1, t * 5) ^ 0.6, (1 - t) ^ 0.7
		return CFrame.new(at) * CFrame.Angles(0, turn + t * 5, 0), Vector3.new(wide * fall, tall * rise * (0.25 + 0.75 * fall), wide * fall)
	end, wait)
end

-- Струя из пасти, зовётся много раз подряд. kind: из какой детали.
function Stage.jet(body, matter, reach: number, kind: string?)
	local creature = body.creature
	local mouth = creature.cframe * CFrame.new(0, creature:height() * 0.6, -creature:front() * 0.9)
	local way = mouth * CFrame.Angles((math.random() - 0.6) * 0.22, (math.random() - 0.5) * 0.75, 0) * CFrame.Angles(-math.pi / 2, math.random() * 6, 0)
	local size = creature.size
	kit.show(kind or "Flame", if math.random() < 0.6 then matter else kit.bright(matter), 0.42, function(t)
		local wide = size * (0.25 + 1.1 * t)
		return way * CFrame.new(0, reach * 0.72 * kit.out(t), 0), Vector3.new(wide, size * (0.5 + 0.5 * t), wide), t * t
	end)
end

-- Дерево, фонарь или камень валится прочь от того, кто задел.
function Stage.topple(model: Model, from: Vector3)
	local pivot = model:GetPivot()
	local base = Vector3.new(pivot.X, Land.height(pivot.X, pivot.Z), pivot.Z)
	local away = (base - from) * Vector3.new(1, 0, 1)
	local axis = up:Cross(if away.Magnitude > 0.1 then away.Unit else Vector3.xAxis)
	Sfx.play("hit", 0.55)
	kit.shake(0.35)
	kit.debris(base + up, base.Y, kit.matter.Earth, 7, 8)
	task.spawn(function()
		local spent = 0
		while spent < 0.75 do
			spent += RunService.Heartbeat:Wait()
			local angle = 1.45 * math.min(1, spent / 0.75) ^ 2
			model:PivotTo(CFrame.new(base) * CFrame.fromAxisAngle(axis, angle) * CFrame.new(-base) * pivot)
		end
		kit.puff(base + up, kit.matter.Earth, 14, 2, 10, 2)
		model:Destroy()
	end)
end

-- Светящиеся шарики на земле: угли, монеты. Лишние прячем, а не удаляем.
function Stage.beads(color: Color3, size: number)
	local pool = {}
	return function(places: { Vector3 })
		for index, at in places do
			if not pool[index] then
				pool[index] = Ui.make("Part", {
					Shape = Enum.PartType.Ball,
					Size = Vector3.one * size,
					Material = Enum.Material.Neon,
					Color = Creature.neon(color),
					Anchored = true,
					CanCollide = false,
					CanQuery = false,
					CanTouch = false,
					CastShadow = false,
				})
			end
			pool[index].CFrame = CFrame.new(at)
			pool[index].Parent = folder
		end
		for index = #places + 1, #pool do
			pool[index].Parent = nil
		end
	end
end

RunService.Heartbeat:Connect(drawMarks)

return Stage
