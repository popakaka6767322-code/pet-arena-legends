-- Как выглядят способности: удары, снаряды, лучи, вихри, щиты. Собраны из деталей Fx* (пластины, кристаллы, руны).
-- Только картинка, на исход боя не влияет.
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Data = require(ReplicatedStorage.Shared.Data)
local Shop = require(ReplicatedStorage.Shared.Shop)
local Creature = require(script.Parent.Creature)
local Glow = require(script.Parent.Glow)
local Powers = require(script.Parent.Powers)

local Effects = {}

local WHITE = Color3.new(1, 1, 1)
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"

-- Из чего состоит каждая стихия: цвет пластин, свечение, самое яркое место, частицы и деталь, которой она бьёт.
local function matterOf(plate: string, glow: string, light: string, texture: string, shard: string)
	return {
		plate = Color3.fromHex(plate),
		color = Color3.fromHex(glow),
		light = Color3.fromHex(light),
		texture = texture,
		shard = shard,
	}
end
local MATTER = {
	Fire = matterOf("4A3A36", "FF6414", "FF9A30", FIRE, "Rock"),
	Water = matterOf("4F9CC8", "1FA2FF", "8FE2FF", SPARK, "Spire"),
	Air = matterOf("C4D6DE", "2CC4B4", "9CF5E4", SMOKE, "Blade"),
	Earth = matterOf("84705A", "52C93A", "C0F56A", SMOKE, "Rock"),
	Light = matterOf("E2BC5C", "FFA41E", "FFE07A", SPARK, "Spire"),
	Shadow = matterOf("43305F", "9A40FF", "D48CFF", SMOKE, "Spire"),
}

local folder = Instance.new("Folder")
folder.Name = "Effects"
folder.Parent = Workspace

-- Невидимая точка, на которой держатся частицы, свет и цифры урона.
local function anchor(at: Vector3, seconds: number): Part
	local part = Instance.new("Part")
	part.Size = Vector3.one * 0.2
	part.CFrame = CFrame.new(at)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Parent = folder
	Debris:AddItem(part, seconds)
	return part
end

local function tween(object: Instance, seconds: number, goal)
	TweenService:Create(object, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

-- Вспышка частиц в точке.
local function puff(at: Vector3, matter, count: number, size: number, speed: number, rise: number?)
	local holder = anchor(at, 1.7)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = matter.texture
	emitter.Color = ColorSequence.new(matter.light, matter.color)
	emitter.LightEmission = if matter.texture == SMOKE then 0.35 else 0.9
	emitter.Lifetime = NumberRange.new(0.3, 0.75)
	emitter.Speed = NumberRange.new(speed * 0.4, speed)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-160, 160)
	emitter.Drag = 3
	emitter.Acceleration = Vector3.new(0, rise or 0, 0)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	emitter.Enabled = false
	emitter.Parent = holder
	emitter:Emit(count)
	local light = Instance.new("PointLight")
	light.Color = matter.light
	light.Range = 16
	light.Brightness = 1.2
	light.Parent = holder
	tween(light, 0.5, { Brightness = 0 })
end

local shaking = 0
-- Камера боя спрашивает сдвиг каждый кадр.
function Effects.shakeOffset(dt: number): Vector3
	shaking = math.max(0, shaking - dt * 2.4)
	local power = shaking * shaking
	return Vector3.new(math.noise(os.clock() * 24, 1), math.noise(os.clock() * 24, 2), 0) * power * 1.6
end
local function shake(power: number)
	shaking = math.max(shaking, power)
end

-- Детали Fx* живут здесь: каждый кадр спрашиваем у look место, размер и прозрачность. t идёт от 0 до 1.
type Look = (t: number) -> (CFrame, number | Vector3, number?)
local live = {}

local function step()
	local now = os.clock()
	for index = #live, 1, -1 do
		local item = live[index]
		local t = (now - item.began) / item.seconds
		if t >= 1 then
			table.remove(live, index)
			for _, part in item.parts do
				part:Destroy()
			end
			continue
		end
		local at, scale, fade = item.look(math.max(t, 0))
		local grow = if typeof(scale) == "number" then Vector3.one * scale else scale
		for place, part in item.parts do
			part.Size = item.sizes[place] * grow
			part.CFrame = at * CFrame.new(item.centers[place] * grow)
			part.Transparency = if t < 0 then 1 else fade or 0
		end
	end
end

-- Показывает деталь. wait: через сколько секунд она появится. Нет сеток: вместо неё светящийся брусок.
local function show(kind: string, matter, seconds: number, look: Look, wait: number?)
	local info = Creature.data("Fx" .. kind)
	local parts, sizes, centers = Creature.pieces("Fx" .. kind) :: any, {}, {}
	if not parts then
		parts = { Instance.new("Part") }
		info = { meshes = { { glow = true, center = { 0, info.height / 2, 0 }, size = { 0.4, info.height, 0.4 } } } }
	end
	for index, part in parts do
		local mesh = info.meshes[index]
		sizes[index], centers[index] = Vector3.new(table.unpack(mesh.size)), Vector3.new(table.unpack(mesh.center))
		part.Color = if mesh.glow then Creature.neon(matter.color) else matter.plate
		part.Material = if mesh.glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.CastShadow = false
		part.Transparency = 1
		part.PivotOffset = CFrame.new()
		part.Parent = folder
	end
	local item = {
		parts = parts,
		sizes = sizes,
		centers = centers,
		began = os.clock() + (wait or 0),
		seconds = seconds,
		look = look,
	}
	table.insert(live, item)
	return item
end

-- Та же стихия, но деталь целиком цвета самого яркого места: сердцевина вспышек и лезвий.
local function bright(matter)
	local copy = table.clone(matter)
	copy.color = matter.light
	return copy
end

local function out(t: number): number
	return 1 - (1 - t) ^ 3
end
-- Быстро вырастает с перехлёстом, держится и исчезает. up, down: доли времени на рост и уход.
local function pop(t: number, up: number, down: number): number
	if t < up then
		local x = t / up
		return x * (1 + 0.6 * (1 - x))
	end
	return math.min(1, (1 - t) / down)
end
local function around(angle: number, radius: number, height: number?): Vector3
	return Vector3.new(math.cos(angle) * radius, height or 0, math.sin(angle) * radius)
end
local function roll(): CFrame
	return CFrame.Angles(math.random() * 6, math.random() * 6, 0)
end

local function foot(creature): Vector3
	return creature.cframe.Position + Vector3.yAxis * 0.2
end
-- Во сколько раз эффект больше обычного: крупным существам крупный.
local function sizeOf(creature): number
	return math.clamp(creature:height() / 5.5, 0.75, 1.9)
end

-- Обломки: вылетают, падают, подскакивают на полу и тают. toward: куда их несёт удар.
local function debris(at: Vector3, floor: number, matter, count: number, power: number, toward: Vector3?)
	for index = 1, count do
		local angle = index / count * 2 * math.pi + math.random()
		local push = around(angle, power * (0.35 + math.random() * 0.65), power * (0.6 + math.random() * 0.8))
			+ (toward or Vector3.zero) * power * (0.5 + math.random())
		local spark = index % 2 == 0
		local size = if spark then 0.25 + math.random() * 0.2 else 0.16 + math.random() * 0.26
		local seconds, turn, spin = 0.75 + math.random() * 0.45, roll(), math.random(6, 14)
		local kind = if spark then "Star" elseif matter.shard == "Rock" then "Rock" else "Spire"
		show(kind, if spark then bright(matter) else matter, seconds, function(t)
			local time = t * seconds
			local y = at.Y + push.Y * time - 24 * time * time
			local low = floor + size * 0.5
			if y < low then
				y = low + math.abs(math.sin((low - y) * 0.9)) * 0.5 * (1 - t)
			end
			local place = Vector3.new(at.X + push.X * time, y, at.Z + push.Z * time)
			return CFrame.new(place) * CFrame.Angles(time * spin, time * spin * 0.7, 0) * turn, size * math.min(1, (1 - t) * 3)
		end)
	end
end

-- Рваная волна: гребень, яркая жила и бледнеющий след. Обычно по земле, at поворачивает её лицом куда нужно.
local function wave(at: CFrame, matter, radius: number, seconds: number?, wait: number?)
	for index = 1, 3 do
		show("Ring", if index == 2 then bright(matter) else matter, seconds or 0.5, function(t)
			local wide = radius / 5 * (0.1 + 0.9 * out(t)) * (1 - (index - 1) * 0.13 * (1 - t * 0.5))
			return at * CFrame.Angles(0, t * (2 - index) + index, 0),
				Vector3.new(wide, (1 - t) * radius * 0.45 / index + 0.05, wide),
				math.min(1, (index - 1) * 0.3 + t * t)
		end, wait)
	end
end

-- Светящиеся трещины по земле.
local function crack(at: Vector3, matter, radius: number, seconds: number, wait: number?)
	local turn = CFrame.new(at + Vector3.yAxis * 0.06) * CFrame.Angles(0, math.random() * 6, 0)
	show("Crack", matter, seconds, function(t)
		local wide = radius / 4 * math.min(1, 0.25 + t * 9)
		return turn, Vector3.new(wide, 1, wide), math.max(0, t * 2 - 1)
	end, wait)
end

-- Четырёхконечная вспышка лицом к камере.
local function flare(at: Vector3, matter, size: number, seconds: number?)
	local facing = CFrame.lookAt(at, Workspace.CurrentCamera.CFrame.Position) * CFrame.new(0, 0, -1.5)
	local tilt = math.random() * 0.8
	for index, angle in { 0, math.pi / 2, math.pi / 4, -math.pi / 4 } do
		local long = if index < 3 then size else size * 0.55
		show("Star", bright(matter), seconds or 0.28, function(t)
			local thin = long * (1 - t) ^ 2
			return facing * CFrame.Angles(0, 0, angle + tilt + t * 0.5), Vector3.new(thin * 0.8, long * (0.4 + 0.6 * out(t)), thin * 0.3)
		end)
	end
end

-- Кристаллы вырываются из земли кругом, стоят миг и уходят обратно.
local function spikes(at: Vector3, matter, count: number, radius: number, tall: number, seconds: number)
	for index = 1, count do
		local angle = index / count * 2 * math.pi + math.random() * 0.4
		-- камера смотрит с +Z: ближние к ней ниже, чтобы не закрывали существо
		local high = tall / 5 * (0.55 + math.random() * 0.6) * (1 - math.max(0, math.sin(angle)) * 0.45)
		local place = CFrame.new(at + around(angle, radius * (0.8 + math.random() * 0.35), -0.3))
			* CFrame.Angles(0, -angle, 0)
			* CFrame.Angles(0, 0, -math.rad(16 + math.random() * 20))
			* CFrame.Angles(0, math.random() * 6, 0)
		show("Spire", matter, seconds, function(t)
			local grow = pop(t, 0.16, 0.3)
			return place, Vector3.new(high * math.min(1, grow + 0.15), high * grow, high * math.min(1, grow + 0.15))
		end, math.random() * 0.08)
	end
end

-- Рунный круг: раскрывается, медленно вращается и гаснет.
local function seal(at: CFrame, matter, radius: number, seconds: number)
	for index, wide in { 1, 0.62 } do
		show("Seal", if index == 1 then matter else bright(matter), seconds, function(t)
			local grow = radius / 5 * wide * math.min(1, out(math.min(1, t * 3)) + 0.05)
			return at * CFrame.new(0, 0.05 * index, 0) * CFrame.Angles(0, (if index == 1 then 1.6 else -2.4) * t, 0),
				Vector3.new(grow, 1, grow),
				math.max(0, t * 3 - 2)
		end)
	end
end

-- Искры слетаются в точку перед выстрелом.
local function gather(at: Vector3, matter, size: number, seconds: number)
	for index = 1, 9 do
		local from = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5).Unit * size * 2.6
		local facing = CFrame.lookAt(at + from, at) * CFrame.Angles(math.pi / 2, 0, 0)
		show("Star", bright(matter), seconds, function(t)
			return facing - from * t * t, Vector3.new(0.5, 0.9, 0.5) * size * 0.5 * math.min(1, t * 4)
		end, (index % 3) * 0.03)
	end
	show("Rock", matter, seconds + 0.06, function(t)
		return CFrame.new(at) * CFrame.Angles(t * 5, t * 7, 0), size * 0.5 * t
	end)
end

-- Летящая деталь: остриём вперёд, вращается, за ней светящийся хвост. arc: насколько подбросить.
local function throw(kind: string, from: Vector3, to: Vector3, matter, size: number, seconds: number, arc: number, wait: number?)
	local turn = if kind == "Rock" then CFrame.new() else CFrame.Angles(-math.pi / 2, 0, 0) -- остриём вперёд
	local function place(t: number): Vector3
		return from:Lerp(to, t) + Vector3.yAxis * arc * 4 * t * (1 - t)
	end
	show(kind, matter, seconds, function(t)
		local at = place(t)
		return CFrame.lookAt(at, place(t + 0.03)) * CFrame.Angles(if kind == "Rock" then t * 9 else 0, 0, t * 14) * turn,
			size * math.min(1, 0.3 + t * 5)
	end, wait)
	for index = 1, 5 do -- хвост: искры летят следом и сужаются
		local late = index * 0.055
		show("Star", if index % 2 == 0 then matter else bright(matter), seconds + late, function(t)
			local time = math.max(0, (t * (seconds + late) - late) / seconds)
			local at = place(time)
			local side = CFrame.lookAt(at, place(time + 0.03)) * CFrame.Angles(-math.pi / 2, 0, 0)
			local wide = size * (1.1 - index * 0.17)
			return side, Vector3.new(wide * 1.5, wide * math.min(1, t * 4) * 1.1, wide * 1.5), index * 0.12
		end, wait)
	end
end

-- Молния между точками: дважды вспыхивает, каждый раз другой стороной.
local function lightning(from: Vector3, to: Vector3, matter, wide: number, wait: number?)
	local along = CFrame.lookAt(from, to)
	local long = (to - from).Magnitude / 10
	for index = 1, 3 do
		local side = along * CFrame.Angles(0, 0, math.random() * 6)
		show("Bolt", if index == 2 then bright(matter) else matter, 0.16, function(t)
			local thin = wide * (1 - t * 0.7)
			return side, Vector3.new(thin, thin, long), t * t
		end, (wait or 0) + (index - 1) * 0.07)
	end
end

-- Вихрь: спиральные ленты вокруг существа, внутри кружат обломки.
local function whirl(at: Vector3, matter, size: number, tall: number, seconds: number, shards: number)
	for index = 1, 4 do
		local wide, spin = size * (0.62 + index * 0.14), 9 + index * 1.5
		show("Swirl", if index % 2 == 0 then bright(matter) else matter, seconds, function(t)
			local grow = math.min(1, out(math.min(1, t * 2.5)) + 0.05)
			return CFrame.new(at + around(index * 2 + t * 5, 0.3)) * CFrame.Angles(0, index * 1.3 - t * seconds * spin, 0),
				Vector3.new(wide * grow, tall / 6 * grow * (0.75 + index * 0.08), wide * grow),
				math.max(0.15 + index * 0.08, t * 4 - 3)
		end)
	end
	for index = 1, shards do
		local share, scale = index / shards, 0.14 + math.random() * 0.2
		local turn = roll()
		show(matter.shard, matter, seconds, function(t)
			local angle = share * 6 * math.pi - t * seconds * 10
			local place = around(angle, size * (1.4 + share * 1.7) * math.min(1, t * 4), share * tall * math.min(1, t * 3))
			return CFrame.new(at + place) * turn * CFrame.Angles(t * 12, t * 8, 0), size * scale * pop(t, 0.2, 0.25)
		end)
	end
end

-- Столб света над рунным кругом: узкие языки разной высоты, существо остаётся видно.
local function column(creature, matter)
	local size, tall, at = sizeOf(creature), creature:height(), foot(creature)
	for index = 1, 9 do
		local place = CFrame.new(at + around(index * 2.4, size * (2.2 + index % 3 * 0.35))) * CFrame.Angles(math.pi / 2, 0, index)
		show("Ray", if index % 2 == 0 then bright(matter) else matter, 0.6, function(t)
			local thin = size * 0.2 * math.sin(math.min(1, t * 1.1) * math.pi) + 0.01
			return place, Vector3.new(thin, thin, (tall + 3) / 10 * (0.4 + index * 5 % 9 * 0.09) * out(t)), 0.25 + t * 0.6
		end, index % 3 * 0.09)
	end
end

-- Искры и мелкие кристаллы поднимаются вокруг существа.
local function rise(creature, matter, count: number, kind: string)
	local size, tall, at = sizeOf(creature), creature:height(), foot(creature)
	for index = 1, count do
		local star = index % 3 == 0 or kind == "Star"
		local angle, lift = index * 2.4, 0.6 + math.random() * 0.6
		show(if star then "Star" else kind, if index % 2 == 0 then bright(matter) else matter, 0.8, function(t)
			local place = at + around(angle + t * 2.6, size * (2.7 - t * 0.8), (0.1 + t * lift) * (tall + 2))
			return CFrame.new(place) * CFrame.Angles(0, t * 9, 0), size * (if star then 0.55 else 0.3) * pop(t, 0.2, 0.4)
		end, index / count * 0.4)
	end
end

local HEAL = matterOf("8FD694", "30C860", "A8F5A0", SPARK, "Star")

-- Куда смотрит удар: от нападающего к цели, вдоль земли.
local function toward(actor, target): Vector3
	local way = target.cframe.Position - actor.cframe.Position
	return Vector3.new(way.X, 0, way.Z).Unit
end

-- Попадание в тело: вспышка, волна навстречу удару, обломки уносит дальше.
local function hit(target, matter, size: number, way: Vector3)
	local middle = target:middle()
	flare(middle, matter, 2.6 * size)
	wave(CFrame.lookAt(middle, middle + way) * CFrame.Angles(math.pi / 2, 0, 0), matter, 3.4 * size, 0.32)
	debris(middle, foot(target).Y, matter, 10, 6 * size, way)
	puff(middle, matter, 10, 0.9 * size, 10)
end

local shows = {}

function shows.slash(actor, target, matter, size)
	local camera = Workspace.CurrentCamera.CFrame.Position
	local middle = target:middle()
	local lean = math.rad(-34) * (if math.random() < 0.5 then 1 else -1)
	local facing = CFrame.lookAt(middle, camera) * CFrame.new(0, 0, -2 * size) * CFrame.Angles(0, 0, lean)
	for index = -1, 1 do
		local long = size * (1.3 - math.abs(index) * 0.22)
		for layer, paint in { matter, bright(matter) } do -- цветное лезвие и яркая жила внутри
			local wide = if layer == 1 then 1.5 else 0.7
			show("Blade", paint, 0.34, function(t)
				local cut = math.min(1, t * 4)
				return facing * CFrame.new(index * 1.5 * size + 0.35 * t, (1 - cut) * long * 1.6, -0.12 * layer),
					Vector3.new(long * wide * (1 - t * t) + 0.02, long * (0.15 + 0.85 * cut), long * wide * (1 - t))
			end, (index + 1) * 0.05)
		end
	end
	task.delay(0.08, hit, target, matter, size, toward(actor, target))
	shake(0.5)
end

function shows.slam(_, target, matter, size)
	local at = foot(target)
	crack(at, matter, 6.5 * size, 1.3)
	wave(CFrame.new(at), matter, 9 * size, 0.55)
	spikes(at, matter, 9, 3.4 * size, 3.6 * size, 0.85)
	debris(at + Vector3.yAxis, at.Y, matter, 16, 9 * size)
	puff(at, matter, 16, 1.8 * size, 13, 2)
	shake(1)
end

function shows.bolt(actor, target, matter, size, family)
	local own = sizeOf(actor)
	local from = actor:middle() + actor.cframe.LookVector * 2 * own
	gather(from, matter, own, 0.16)
	task.wait(0.14)
	local big = if matter.shard == "Rock" then 0.95 elseif matter.shard == "Spire" then 0.62 else 0.6
	throw(matter.shard, from, target:middle(), matter, big * size, 0.32, 1.2)
	for side = -1, 1, 2 do -- два малых по бокам
		local drift = Vector3.new(0, side * 0.7, side * 1.3) * size
		throw(matter.shard, from + drift, target:middle(), matter, big * size * 0.45, 0.32, 1.2 + side * 0.5)
	end
	if family == "Air" or family == "Light" then
		lightning(from, target:middle(), matter, 0.8 * size, 0.22)
	end
	task.wait(0.32)
	hit(target, matter, size * 1.1, toward(actor, target))
	shake(0.55)
end

function shows.beam(actor, target, matter, size)
	local own = sizeOf(actor)
	local from, to = actor:middle() + actor.cframe.LookVector * 2 * own, target:middle()
	local long, along = (to - from).Magnitude, CFrame.lookAt(from, to)
	gather(from, matter, own * 1.2, 0.14)
	task.wait(0.1)
	-- у истока шар шире луча, сам луч вытягивается из точки и к концу сужается
	show("Rock", bright(matter), 0.6, function(t)
		return CFrame.new(from) * CFrame.Angles(t * 9, t * 7, 0), size * (0.75 + math.sin(t * 40) * 0.08) * pop(t, 0.12, 0.3)
	end)
	for layer, wide in { 1.15, 0.75, 0.4 } do
		show("Ray", if layer == 3 then bright(matter) else matter, 0.56, function(t)
			local reach = math.min(1, 0.1 + t * 7)
			local thick = wide * size * pop(t, 0.16, 0.45) * (1 + math.sin(t * 60 + layer) * 0.08)
			return along * CFrame.Angles(0, 0, t * (layer - 2) * 9), Vector3.new(thick, thick, long / 10 * reach), if layer == 1 then 0.65 else 0
		end)
	end
	for index = 1, 2 do -- ленты обвивают луч
		show("Swirl", if index == 1 then bright(matter) else matter, 0.5, function(t)
			local thick = size * 0.42 * pop(t, 0.2, 0.4)
			return along * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, index * math.pi - t * 11, 0),
				Vector3.new(thick, long / 6 * math.min(1, t * 6), thick),
				t * t
		end)
	end
	for index = 1, 5 do
		lightning(from, to, matter, size, index * 0.07)
		show("Ring", if index % 2 == 0 then bright(matter) else matter, 0.3, function(t)
			local grow = size * (0.22 + t * 0.2)
			return along * CFrame.new(0, 0, -long * t) * CFrame.Angles(math.pi / 2, 0, 0), Vector3.new(grow, grow, grow), t * t
		end, index * 0.06)
	end
	task.wait(0.09)
	hit(target, matter, size, toward(actor, target))
	task.delay(0.2, debris, to, foot(target).Y, matter, 8, 6 * size, toward(actor, target))
	shake(0.6)
end

function shows.burst(_, target, matter, size)
	local at, middle = foot(target), target:middle()
	seal(CFrame.new(at), matter, 5 * size, 0.9)
	show("Rock", bright(matter), 0.24, function(t) -- ядро набухает и лопается
		return CFrame.new(middle) * CFrame.Angles(t * 6, t * 9, 0), size * (0.3 + 1.5 * t * t)
	end)
	task.wait(0.16)
	for index = 1, 16 do -- языки во все стороны
		local up = 1 - 1.5 * (index - 0.5) / 16
		local way = CFrame.lookAt(Vector3.zero, around(index * 2.4, math.sqrt(1 - up * up), up))
		local reach = size * (0.42 + math.random() * 0.34)
		show("Ray", if index % 3 == 0 then bright(matter) else matter, 0.42, function(t)
			local thin = size * 0.5 * (1 - t) ^ 1.5
			return CFrame.new(middle) * way * CFrame.new(0, 0, -reach * 4 * t), Vector3.new(thin, thin, reach * out(math.min(1, t * 2.5)))
		end)
	end
	flare(middle, matter, 4.4 * size, 0.34)
	wave(CFrame.new(at), matter, 8.5 * size, 0.5)
	spikes(at, matter, 11, 4 * size, 4.4 * size, 0.8)
	debris(middle, at.Y, matter, 18, 10 * size)
	puff(middle, matter, 16, 1.5 * size, 16)
	shake(0.8)
end

function shows.rain(_, target, matter, size, _, strike: boolean?)
	local at = foot(target)
	local high = target:height() + 8
	seal(CFrame.new(at), matter, 5 * size, 1.15)
	for index = 1, 8 do
		local spot = at + around(index * 2.4, if index == 3 then 0 else (1.2 + index * 0.28) * size)
		local top = spot + Vector3.new(-1.5, high, 0)
		local wait = 0.12 + index * 0.07
		if strike then
			lightning(top + Vector3.xAxis * 1.5, spot, matter, 0.75 * size, wait + 0.12)
		else
			throw(matter.shard, top, spot, matter, (if matter.shard == "Rock" then 0.85 else 0.62) * size, 0.2, 0, wait)
		end
		task.delay(wait + 0.2, function()
			wave(CFrame.new(spot), matter, 2.8 * size, 0.35)
			crack(spot, matter, 2.4 * size, 0.7)
			debris(spot + Vector3.yAxis * 0.4, at.Y, matter, 4, 5 * size)
			if not strike and matter.shard == "Spire" then -- кристалл остаётся торчать в земле
				local lean = CFrame.new(spot - Vector3.yAxis * 0.4) * CFrame.Angles(0, index, 0.35)
				show("Spire", matter, 0.55, function(t)
					return lean, size * 0.55 * math.min(1, (1 - t) * 4)
				end)
			end
			shake(0.6)
		end)
	end
	task.wait(0.5)
	flare(target:middle(), matter, 3 * size)
end

function shows.thunder(actor, target, matter, size, family)
	shows.rain(actor, target, matter, size, family, true)
end

function shows.storm(_, target, matter, size, family)
	local at = foot(target)
	wave(CFrame.new(at), matter, 7 * size, 0.5)
	whirl(at, matter, size, target:height() + size, 1.15, 14)
	if family == "Air" or family == "Light" then
		for index = 1, 3 do
			lightning(at + around(index * 2, 2, target:height() + 6), at + around(index * 3, 1.5), matter, 1.1 * size, index * 0.18)
		end
	end
	task.wait(0.35)
	flare(target:middle(), matter, 3 * size)
	debris(target:middle(), at.Y, matter, 12, 8 * size)
	puff(at, matter, 14, 1.4 * size, 11, 5)
	shake(0.6)
end

function shows.aura(actor, _, matter, size)
	seal(CFrame.new(foot(actor)), matter, 4.2 * size, 1.1)
	whirl(foot(actor), matter, size * 0.8, actor:height(), 0.8, 0)
	rise(actor, matter, 14, if matter.shard == "Blade" then "Star" else matter.shard)
	puff(actor:middle(), matter, 12, 0.7, 7, 6)
end

function shows.heal(actor, _, _, size)
	seal(CFrame.new(foot(actor)), HEAL, 4.2 * size, 1.2)
	column(actor, HEAL)
	rise(actor, HEAL, 26, "Star")
	puff(actor:middle(), HEAL, 14, 0.8, 6, 6)
end

-- Пластины слетаются со всех сторон и смыкаются вокруг середины. Дальше их держит сам щит из Effects.sync.
local function dome(middle: Vector3, matter, radius: number, seconds: number)
	local paint = table.clone(matter)
	paint.plate = matter.plate:Lerp(matter.color, 0.35)
	local count = 26
	for index = 1, count do
		local up = 1 - 1.75 * (index - 0.5) / count
		local side = math.sqrt(1 - up * up)
		local way = around(index * 2.4, side, up)
		show("Plate", paint, seconds, function(t)
			local shut = out(math.clamp(t * 2.6 - index / count * 0.5, 0, 1))
			local at = middle + way * radius * (2.3 - 1.3 * shut)
			local scale = radius * 0.4 * math.min(1, shut * 1.5 + 0.05)
			return CFrame.lookAt(at, at + way) * CFrame.Angles(0, 0, (1 - shut) * 4), scale, math.max(0.12, t * 4 - 3)
		end)
	end
end

function shows.shield(actor, _, matter, size)
	seal(CFrame.new(foot(actor)), matter, 3.8 * size, 0.9)
	dome(actor:middle(), matter, actor:height() * 0.62 + 0.6, 0.95)
	puff(actor:middle(), matter, 8, 0.6, 6)
end

RunService.Heartbeat:Connect(step)

-- Из этого же собирает свои показы Scenes.
Effects.kit = {
	matter = MATTER,
	anchor = anchor,
	tween = tween,
	puff = puff,
	shake = shake,
	show = show,
	bright = bright,
	out = out,
	pop = pop,
	around = around,
	roll = roll,
	debris = debris,
	wave = wave,
	crack = crack,
	bolt = lightning,
	flare = flare,
	seal = seal,
}

-- Собирает детали заранее, чтобы первый удар в бою уже был настоящим.
function Effects.ready()
	for _, kind in { "Rock", "Spire", "Plate", "Blade", "Ring", "Seal", "Crack", "Swirl", "Star", "Bolt", "Ray" } do
		Creature.pieces("Fx" .. kind)
	end
	Glow.prepare()
end

-- Мир на миг темнеет и окрашивается в цвет стихии, чтобы особую способность было видно лучше всего.
local function dim(matter, seconds: number)
	local shade = Instance.new("ColorCorrectionEffect")
	shade.Parent = Lighting
	Debris:AddItem(shade, seconds + 0.6)
	tween(shade, 0.25, { Brightness = -0.03, Contrast = 0.08, TintColor = WHITE:Lerp(matter.light, 0.3) })
	task.delay(seconds, tween, shade, 0.45, { Brightness = 0, Contrast = 0, TintColor = WHITE })
end

-- Свой вид способностей этого существа, если он есть и его картинки уже нарисованы.
local function powerOf(actor)
	return if Glow.ready() then Powers[actor.species] else nil
end

-- За сколько секунд до удара звать Effects.cast.
function Effects.lead(actor, slot: number?): number
	local power = powerOf(actor)
	return power and power.lead[slot] or 0
end

-- Показ способности. Возвращается в тот миг, когда она попадает. best: особая, всё крупнее и с ударной волной на всю арену.
-- slot: номер способности у существа, по нему находится её собственный вид.
function Effects.cast(fx: string, actor, target, family: string, best: boolean?, slot: number?)
	local matter = MATTER[family]
	local own = fx == "aura" or fx == "heal" or fx == "shield"
	local size = sizeOf(if own then actor else target) * (if best then 1.35 else 1)
	local power = powerOf(actor)
	if power and power.shows[slot] then
		shake(power.shows[slot](actor, target, size))
		return
	end
	shows[fx](actor, target, matter, size, family)
	if best and not own then
		local at = foot(target)
		flare(target:middle(), matter, 4.6 * size, 0.4)
		wave(CFrame.new(at), matter, 7 + 5 * size, 0.75)
		wave(CFrame.new(at), matter, 4 + 3 * size, 0.6, 0.12)
		crack(at, matter, 4 + 4 * size, 1.4)
		debris(target:middle(), at.Y, matter, 14, 13)
		shake(1.3)
	end
end

-- Существо собирает силу перед особой способностью: круг рун, кристаллы вокруг, искры слетаются к груди.
function Effects.charge(actor, family: string, seconds: number)
	local matter, size = MATTER[family], sizeOf(actor)
	local power = powerOf(actor)
	if power then
		power.charge(actor, size, seconds)
		return
	end
	dim(matter, seconds + 0.5)
	seal(CFrame.new(foot(actor)), matter, 6 * size, seconds + 0.5)
	spikes(foot(actor), matter, 8, 4.6 * size, 2.6 * size, seconds + 0.3)
	whirl(foot(actor), matter, size, actor:height(), seconds + 0.3, 10)
	gather(actor:middle(), matter, 1.7 * size, seconds)
end

function Effects.enter(creature, family: string)
	local matter, size, at = MATTER[family], sizeOf(creature), foot(creature)
	seal(CFrame.new(at), matter, 4.4 * size, 1.1)
	wave(CFrame.new(at), matter, 6 * size)
	column(creature, matter)
	rise(creature, matter, 10, if matter.shard == "Blade" then "Star" else matter.shard)
	puff(creature:middle(), matter, 18, 1.4, 12)
end

-- color и seen: каким цветом и насколько плотно вспыхивает тело, обычно белым.
function Effects.flash(creature, color: Color3?, seen: number?)
	if not creature.model then
		return
	end
	local glow = Instance.new("Highlight")
	glow.FillColor = color or WHITE
	glow.FillTransparency = 1 - (seen or 0.85)
	glow.OutlineTransparency = 1
	glow.DepthMode = Enum.HighlightDepthMode.Occluded
	glow.Adornee = creature.model
	glow.Parent = folder
	tween(glow, 0.3, { FillTransparency = 1 })
	Debris:AddItem(glow, 0.35)
end

-- Число или слово всплывает над существом.
function Effects.float(creature, text: string, color: Color3, big: boolean?)
	local at = creature:middle() + Vector3.new(math.random() - 0.5, 1.5, 0)
	local holder = anchor(at, 1.3)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(260, 60)
	gui.AlwaysOnTop = true
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.FontFace = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Heavy)
	label.Text = text
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.1
	label.TextSize = if big then 40 else 28
	label.Parent = gui
	gui.Parent = holder
	tween(gui, 1, { StudsOffsetWorldSpace = Vector3.yAxis * 3 })
	task.delay(0.55, tween, label, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
end

-- Ловушка: сфера летит, прячет существо, дрожит и либо ловит, либо лопается. kind: номер из Data.traps.
function Effects.trap(actor, target, caught: boolean, kind: number?)
	local matter = table.clone(MATTER.Light)
	if kind then
		matter.color = Color3.fromHex(Data.traps[kind].color)
	end
	local place = foot(target) + Vector3.yAxis * 1.7
	throw("Rock", actor:middle(), target:middle(), matter, 0.6, 0.4, 5)
	task.wait(0.4)
	Effects.flash(target)
	puff(target:middle(), matter, 30, 1.2, 12)
	target:hide(true)
	-- пластины смыкаются в шар с сердцевиной, шар трижды вздрагивает
	local function sway(time: number): Vector3
		return place + Vector3.xAxis * (if time > 0.22 and time < 0.88 then math.sin((time - 0.22) / 0.22 * math.pi) * 0.5 else 0)
	end
	for index = 1, 12 do
		local up = 1 - 2 * (index - 0.5) / 12
		local way = around(index * 2.4, math.sqrt(1 - up * up), up)
		show("Plate", matter, 1, function(t)
			local shut = out(math.min(1, t * 5))
			local at = sway(t) + way * (4.6 - 3 * shut)
			return CFrame.lookAt(at, at + way) * CFrame.Angles(0, 0, (1 - shut) * 4), 0.88 * math.min(1, shut + 0.05)
		end)
	end
	show("Rock", bright(matter), 1, function(t)
		return CFrame.new(sway(t)) * CFrame.Angles(t * 5, t * 7, 0), 1.05
	end)
	task.wait(0.96)
	if caught then
		show("Rock", bright(matter), 0.5, function(t) -- сердцевина улетает к хозяину вверх
			return CFrame.new(place + Vector3.yAxis * 7 * t * t) * CFrame.Angles(0, t * 9, 0), 1.05 * (1 - t)
		end)
		flare(place, matter, 5, 0.45)
		wave(CFrame.new(foot(target)), matter, 9)
		puff(place, matter, 40, 1.2, 18, 6)
	else
		target:hide(false)
		debris(place, foot(target).Y, matter, 18, 9)
		wave(CFrame.new(foot(target)), matter, 7)
		shake(0.5)
	end
end

-- Знаки эффектов, которые держатся несколько ходов: деталь, цвета, сколько их, размер и место каждой.
-- share: номер детали от 0 до 1, tall и wide: рост существа и радиус вокруг тела. Второе число: какая доля размера видна.
local VENOM = matterOf("4A6A34", "5CC832", "B4F05A", SMOKE, "Rock")
local RAGE = matterOf("5A2A26", "FF3A26", "FF9A6A", SPARK, "Star")
type Place = (share: number, time: number, tall: number, wide: number) -> (CFrame, number)

-- Детали вокруг тела поднимаются (или падают, если speed меньше нуля) и по пути вырастают и тают.
local function drift(speed: number): Place
	return function(share, time, tall, wide)
		local t = (time * speed + share * 61) % 1 -- 61 и 97: чтобы соседи не шли строем
		return CFrame.new(around(share * 97 + time * 0.7, wide, t * tall)) * CFrame.Angles(0, time * 3, 0), math.sin(t * math.pi)
	end
end
local function orbit(speed: number, far: number, high: number, tilt: number): Place
	return function(share, time, tall, wide)
		local angle = share * 2 * math.pi + time * speed
		return CFrame.new(around(angle, wide * far, tall * high)) * CFrame.Angles(0, -angle, 0) * CFrame.Angles(tilt, 0, 0), 1
	end
end
local LASTING: { [string]: { any } } = {
	burn = { "Star", MATTER.Fire, 18, 0.34, drift(1.3) },
	poison = { "Rock", VENOM, 12, 0.2, drift(0.5) },
	weaken = { "Star", MATTER.Shadow, 14, 0.3, drift(-0.6) },
	empower = { "Star", RAGE, 18, 0.34, drift(1.7) },
	haste = { "Star", MATTER.Air, 9, 0.36, orbit(6, 1.1, 0.1, math.pi / 2) },
	dodge = { "Blade", MATTER.Air, 5, 0.36, orbit(2.4, 1.1, 0.45, 0) },
	stun = { "Star", MATTER.Light, 6, 0.3, orbit(3, 0.45, 1.12, 0) },
	slow = {
		"Spire",
		MATTER.Water,
		10,
		0.3,
		function(share, _, _, wide) -- лёд держит за ноги
			return CFrame.new(around(share * 2 * math.pi, wide, -0.3)) * CFrame.Angles(0, -share * 2 * math.pi, 0) * CFrame.Angles(0, 0, 0.35),
				0.7 + share * 13 % 1 * 0.6
		end,
	},
	shield = {
		"Plate",
		matterOf("5A9CC8", "3CB4FF", "C4F2FF", SPARK, "Plate"),
		24,
		1,
		function(share, time, tall, wide)
			local up, radius = 0.95 - 1.5 * share, tall * 0.62 + 0.6
			local way = around(share * 57.6 + time * 0.8, math.sqrt(1 - up * up), up)
			local at = Vector3.yAxis * tall * 0.5 + way * radius
			return CFrame.lookAt(at, at + way), radius * 0.3
		end,
	},
}

-- marks: таблица показанных знаков этого существа, effects: какие должны быть.
function Effects.sync(marks, creature, effects)
	for key, items in marks do
		if not effects[key] then
			for _, item in items do
				item.seconds = 0 -- уберёт ближайший кадр
			end
			marks[key] = nil
		end
	end
	for key in effects do
		if marks[key] then
			continue
		end
		local kind, matter, count, big, place = table.unpack(LASTING[key])
		local tall, size = creature:height(), if key == "shield" then 1 else sizeOf(creature)
		local wide = math.max(size * 1.8, creature.entry.data.front * 0.62)
		marks[key] = {}
		for index = 1, count do
			marks[key][index] = show(kind, if index % 3 == 0 and key ~= "shield" then bright(matter) else matter, math.huge, function()
				local at, part = place((index - 0.5) / count, os.clock(), tall, wide)
				return CFrame.new(foot(creature)) * at, size * big * part, if key == "shield" then 0.45 else 0
			end)
		end
	end
end

-- Аура из магазина: частицы вокруг существа, ходят вместе с ним.
local LOOKS = { fire = FIRE, spark = SPARK, smoke = SMOKE }
function Effects.aura(creature, id: string?)
	local look = if id then Shop.find(Data.auras, id) elseif creature.paint == "Shiny" then Data.shine else nil
	if not look then
		return
	end
	local height = creature:height()
	local part = Instance.new("Part")
	part.Name = "Aura"
	part.Size = Vector3.new(height * 0.8, height * 0.7, height * 0.8)
	part.CFrame = CFrame.new(creature:middle())
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = LOOKS[look.look]
	emitter.Color = ColorSequence.new(Color3.fromHex(look.from), Color3.fromHex(look.to))
	emitter.Rate = look.rate
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, look.size), NumberSequenceKeypoint.new(1, 0) })
	emitter.Speed = NumberRange.new(0.1, 0.8)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, look.rise, 0)
	emitter.Lifetime = NumberRange.new(0.8, 1.6)
	emitter.LightEmission = if look.look == "smoke" then 0.2 else 0.9
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
	emitter.Parent = part
	creature.aura = part
	part.Parent = creature.parent
end

return Effects
