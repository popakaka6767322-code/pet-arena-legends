-- Как выглядят способности: удары, снаряды, лучи, вихри, щиты. Только картинка, на исход боя не влияет.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Data = require(ReplicatedStorage.Shared.Data)
local Shop = require(ReplicatedStorage.Shared.Shop)

local Effects = {}

local WHITE = Color3.new(1, 1, 1)
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"

-- Из чего состоят снаряды и вихри каждой стихии.
local MATTER = {
	Fire = { color = Color3.fromRGB(255, 132, 44), light = Color3.fromRGB(255, 220, 120), texture = FIRE, shape = "Ball" },
	Water = { color = Color3.fromRGB(56, 160, 240), light = Color3.fromRGB(170, 230, 255), texture = SPARK, shape = "Ball" },
	Air = { color = Color3.fromRGB(150, 236, 226), light = Color3.fromRGB(235, 255, 250), texture = SMOKE, shape = "Block" },
	Earth = { color = Color3.fromRGB(150, 122, 92), light = Color3.fromRGB(120, 230, 140), texture = SMOKE, shape = "Block" },
	Light = { color = Color3.fromRGB(255, 214, 96), light = Color3.fromRGB(255, 250, 214), texture = SPARK, shape = "Ball" },
	Shadow = { color = Color3.fromRGB(136, 74, 220), light = Color3.fromRGB(226, 160, 255), texture = SMOKE, shape = "Ball" },
}

local folder = Instance.new("Folder")
folder.Name = "Effects"
folder.Parent = Workspace

local function piece(shape: string, size: Vector3, cframe: CFrame, color: Color3, seconds: number, solid: boolean?): Part
	local part = Instance.new("Part")
	part.Shape = (Enum.PartType :: any)[shape]
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = if solid then Enum.Material.Slate else Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = folder
	Debris:AddItem(part, seconds + 0.1)
	return part
end

local function tween(object: Instance, seconds: number, goal, style: Enum.EasingStyle?, direction: Enum.EasingDirection?)
	local info = TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
	TweenService:Create(object, info, goal):Play()
end

-- Вспышка частиц в точке.
local function puff(at: Vector3, matter, count: number, size: number, speed: number, rise: number?)
	local holder = piece("Ball", Vector3.one * 0.2, CFrame.new(at), WHITE, 1.6)
	holder.Transparency = 1
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = matter.texture
	emitter.Color = ColorSequence.new(matter.light, matter.color)
	emitter.LightEmission = if matter.texture == SMOKE then 0.35 else 0.9
	emitter.Lifetime = NumberRange.new(0.45, 1)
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
	light.Brightness = 4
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

-- Осколки разлетаются от точки и падают.
local function shards(at: Vector3, matter, count: number, spread: number, solid: boolean?)
	for index = 1, count do
		local angle = index / count * 2 * math.pi + math.random()
		local size = Vector3.new(math.random(), math.random(), math.random()) * 0.6 + Vector3.one * 0.25
		local turn = CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		local part = piece("Block", size, CFrame.new(at) * turn, if index % 3 == 0 then matter.light else matter.color, 0.9, solid)
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle)) * spread * (0.6 + math.random() * 0.6)
		tween(part, 0.4, { CFrame = CFrame.new(at + out + Vector3.yAxis * (1 + math.random() * 2.5)) * turn * turn })
		task.delay(0.4, function()
			tween(part, 0.45, {
				CFrame = CFrame.new(at + out * 1.35 - Vector3.yAxis * 1.5) * turn,
				Size = Vector3.one * 0.05,
			}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end)
	end
end

-- Кольцо по земле.
local function wave(at: Vector3, matter, radius: number)
	local ring = piece("Cylinder", Vector3.new(0.25, 1, 1), CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 2), matter.light, 0.6)
	ring.Transparency = 0.35
	tween(ring, 0.55, { Size = Vector3.new(0.05, radius * 2, radius * 2), Transparency = 1 })
end

local function foot(creature): Vector3
	return creature.cframe.Position + Vector3.yAxis * 0.2
end

local function claws(target, matter)
	local middle = target:middle()
	local toCamera = CFrame.lookAt(middle, Workspace.CurrentCamera.CFrame.Position) * CFrame.new(0, 0, -2.4)
	for index = -1, 1 do
		local cut = piece(
			"Block",
			Vector3.new(0.16, 0.3, 0.08),
			toCamera * CFrame.Angles(0, 0, math.rad(-38)) * CFrame.new(index * 0.85, 0, 0),
			if index == 0 then matter.light else matter.color,
			0.45
		)
		tween(cut, 0.12, { Size = Vector3.new(0.34, 5 - math.abs(index), 0.08) })
		task.delay(0.14, tween, cut, 0.26, { Size = Vector3.new(0.02, 5.4, 0.08), Transparency = 1 })
	end
end

-- Снаряд с хвостом летит по дуге.
local function throw(from: Vector3, to: Vector3, matter, size: number, seconds: number, arc: number, solid: boolean?): Part
	local ball = piece(matter.shape, Vector3.one * size, CFrame.new(from), if solid then matter.color else matter.light, seconds, solid)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = Vector3.yAxis * size * 0.45, -Vector3.yAxis * size * 0.45
	a.Parent, b.Parent = ball, ball
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a, b
	trail.Color = ColorSequence.new(matter.light, matter.color)
	trail.Transparency = NumberSequence.new(0.15, 1)
	trail.LightEmission = 0.8
	trail.Lifetime = 0.3
	trail.Parent = ball
	local began = os.clock()
	local connection
	connection = RunService.Heartbeat:Connect(function()
		local t = (os.clock() - began) / seconds
		if t >= 1 or not ball.Parent then
			connection:Disconnect()
			ball:Destroy()
			return
		end
		local at = from:Lerp(to, t) + Vector3.yAxis * arc * 4 * t * (1 - t)
		ball.CFrame = CFrame.new(at) * CFrame.Angles(t * 9, t * 6, 0)
	end)
	return ball
end

-- Молния из ломаных кусочков.
local function lightning(from: Vector3, to: Vector3, color: Color3)
	local last = from
	for step = 1, 6 do
		local jitter = if step == 6 then 0 else 1.3
		local point = from:Lerp(to, step / 6) + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 2 * jitter
		local length = (point - last).Magnitude
		local part = piece("Block", Vector3.new(0.35, 0.35, length), CFrame.lookAt(last:Lerp(point, 0.5), point), color, 0.35)
		tween(part, 0.32, { Transparency = 1, Size = Vector3.new(0.05, 0.05, length) })
		last = point
	end
end

-- Кусочки кружат вокруг цели и поднимаются.
local function whirl(target, matter, seconds: number, count: number)
	local center = foot(target)
	local height = target:height()
	local parts = {}
	for index = 1, count do
		local size = if matter.shape == "Block" then Vector3.new(0.9, 0.12, 0.45) else Vector3.one * (0.35 + math.random() * 0.4)
		parts[index] = piece(matter.shape, size, CFrame.new(center), if index % 3 == 0 then matter.light else matter.color, seconds)
	end
	local began = os.clock()
	local connection
	connection = RunService.Heartbeat:Connect(function()
		local t = (os.clock() - began) / seconds
		if t >= 1 then
			connection:Disconnect()
			return
		end
		for index, part in parts do
			local share = index / count
			local angle = share * 6 * math.pi + t * 13
			local radius = 1.4 + 2.6 * share * math.sin(math.pi * math.min(1, t * 1.6 + 0.2))
			local at = center + Vector3.new(math.cos(angle) * radius, share * (height + 2) * math.min(1, t * 3), math.sin(angle) * radius)
			part.CFrame = CFrame.new(at) * CFrame.Angles(0, -angle, 0.4)
			part.Transparency = math.max(0, t * 3 - 2)
		end
	end)
end

-- Искры поднимаются вокруг существа.
local function rise(creature, matter, count: number)
	local at = foot(creature)
	wave(at, matter, 4)
	for index = 1, count do
		local angle = index / count * 2 * math.pi
		local spot = at + Vector3.new(math.cos(angle), 0, math.sin(angle)) * (2 + math.random())
		local part = piece("Block", Vector3.new(0.14, 0.9, 0.14), CFrame.new(spot), matter.light, 1)
		task.delay(math.random() * 0.3, tween, part, 0.65, {
			CFrame = CFrame.new(spot + Vector3.yAxis * (creature:height() + 1)),
			Transparency = 1,
		})
	end
	puff(creature:middle(), matter, 18, 0.8, 7, 6)
end

local HEAL = { color = Color3.fromRGB(80, 220, 120), light = Color3.fromRGB(214, 255, 190), texture = SPARK, shape = "Ball" }

local shows = {}

function shows.slash(_, target, matter)
	claws(target, matter)
	puff(target:middle(), matter, 14, 0.9, 12)
	shake(0.5)
end

function shows.slam(_, target, matter)
	local at = foot(target)
	wave(at, matter, 9)
	shards(at, matter, 14, 6, true)
	puff(at, matter, 26, 1.8, 14, 2)
	shake(1)
end

function shows.bolt(actor, target, matter, family)
	local from = actor:middle() + actor.cframe.LookVector * 1.5
	throw(from, target:middle(), matter, 1.3, 0.4, 1.6, family == "Earth")
	task.wait(0.4)
	puff(target:middle(), matter, 24, 1.3, 13)
	shards(target:middle(), matter, 6, 3, family == "Earth")
	shake(0.55)
end

function shows.beam(actor, target, matter)
	local from, to = actor:middle() + actor.cframe.LookVector * 1.5, target:middle()
	local length = (to - from).Magnitude
	local facing = CFrame.lookAt(from:Lerp(to, 0.5), to) * CFrame.Angles(0, math.pi / 2, 0)
	for index, color in { matter.color, matter.light } do
		local beam = piece("Cylinder", Vector3.new(length, 0.1, 0.1), facing, color, 0.75)
		beam.Transparency = if index == 1 then 0.45 else 0
		local width = if index == 1 then 1.7 else 0.7
		tween(beam, 0.12, { Size = Vector3.new(length, width, width) })
		task.delay(0.42, tween, beam, 0.3, { Size = Vector3.new(length, 0.02, 0.02), Transparency = 1 })
	end
	task.wait(0.15)
	puff(to, matter, 30, 1.1, 15)
	shake(0.6)
end

function shows.burst(_, target, matter)
	local middle = target:middle()
	local ball = piece("Ball", Vector3.one, CFrame.new(middle), matter.light, 0.55)
	tween(ball, 0.5, { Size = Vector3.one * 11, Transparency = 1, Color = matter.color })
	wave(foot(target), matter, 7)
	shards(foot(target), matter, 12, 5)
	puff(middle, matter, 30, 1.5, 17)
	shake(0.8)
end

function shows.rain(_, target, matter, family)
	local at = foot(target)
	for index = 1, 7 do
		local spot = at + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * (if index == 4 then 0 else 7)
		local top = spot + Vector3.new(-3, 17, 0)
		task.delay((index - 1) * 0.09, function()
			if family == "Air" or family == "Light" then
				lightning(top + Vector3.xAxis * 3, spot, matter.light)
			else
				throw(top, spot, matter, if family == "Earth" then 1.7 else 1.2, 0.28, 0, family == "Earth")
				task.wait(0.28)
			end
			puff(spot, matter, 10, 1.3, 11)
			shards(spot, matter, 4, 2.6, family == "Earth")
			shake(0.6)
		end)
	end
	task.wait(0.45)
end

function shows.storm(_, target, matter)
	whirl(target, matter, 1.15, 34)
	task.wait(0.35)
	puff(target:middle(), matter, 26, 1.2, 12, 5)
	shake(0.6)
end

function shows.aura(actor, _, matter)
	rise(actor, matter, 14)
end

function shows.heal(actor)
	rise(actor, HEAL, 16)
end

function shows.shield(actor, _, matter)
	wave(foot(actor), matter, 5)
	puff(actor:middle(), matter, 12, 0.7, 6)
end

-- Показ способности. Возвращается в тот миг, когда она попадает.
function Effects.cast(fx: string, actor, target, family: string)
	shows[fx](actor, target, MATTER[family], family)
end

function Effects.enter(creature, family: string)
	local matter = MATTER[family]
	wave(foot(creature), matter, 6)
	puff(creature:middle(), matter, 26, 1.4, 12)
end

function Effects.flash(creature)
	if not creature.model then
		return
	end
	local glow = Instance.new("Highlight")
	glow.FillColor = WHITE
	glow.FillTransparency = 0.15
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
	local holder = piece("Ball", Vector3.one * 0.1, CFrame.new(at), WHITE, 1.2)
	holder.Transparency = 1
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 60)
	gui.AlwaysOnTop = true
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBlack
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
	local place = foot(target) + Vector3.yAxis * 1.2
	throw(actor:middle(), target:middle(), matter, 1.1, 0.4, 5)
	task.wait(0.4)
	Effects.flash(target)
	puff(target:middle(), matter, 30, 1.2, 12)
	target:hide(true)
	local orb = piece("Ball", Vector3.one * 2, CFrame.new(place), matter.color, 2)
	orb.Material = Enum.Material.ForceField
	local core = piece("Ball", Vector3.one * 1.1, CFrame.new(place), matter.light, 2)
	for turn = 1, 3 do
		tween(orb, 0.12, { CFrame = CFrame.new(place + Vector3.xAxis * (if turn % 2 == 0 then 0.5 else -0.5)) })
		task.wait(0.22)
	end
	if caught then
		tween(orb, 0.4, { Size = Vector3.one * 7, Transparency = 1 })
		tween(core, 0.4, { CFrame = CFrame.new(place + Vector3.yAxis * 6), Transparency = 1 })
		puff(place, matter, 50, 1.4, 20, 6)
	else
		orb:Destroy()
		core:Destroy()
		target:hide(false)
		shards(place, matter, 14, 5)
		shake(0.5)
	end
end

-- Знаки эффектов, которые держатся, пока действует эффект.
local LASTING = {
	burn = { FIRE, Color3.fromRGB(255, 160, 60), 16, 1.5, 5 },
	poison = { SMOKE, Color3.fromRGB(120, 210, 70), 9, 0.9, 2 },
	slow = { SPARK, Color3.fromRGB(110, 190, 255), 10, 0.5, -3 },
	weaken = { SMOKE, Color3.fromRGB(110, 80, 150), 8, 1.1, -2 },
	empower = { SPARK, Color3.fromRGB(255, 96, 70), 18, 0.7, 7 },
	haste = { SPARK, Color3.fromRGB(190, 255, 240), 18, 0.5, 4 },
	dodge = { SMOKE, Color3.fromRGB(225, 255, 250), 10, 1.2, 1 },
	stun = { SPARK, Color3.fromRGB(255, 226, 90), 14, 0.9, 0 },
}

-- marks: таблица показанных знаков этого существа, effects: какие должны быть.
function Effects.sync(marks, creature, effects)
	for key, mark in marks do
		if not effects[key] then
			mark:Destroy()
			marks[key] = nil
		end
	end
	local height = creature:height()
	for key in effects do
		if marks[key] then
			continue
		end
		local color = Color3.fromHex(Data.families.Earth.color)
		local mark = piece("Ball", Vector3.one * (height * 1.25 + 1), CFrame.new(creature:middle()), color, 600)
		if key == "shield" then
			mark.Material = Enum.Material.ForceField
			mark.Color = Color3.fromRGB(130, 220, 255)
		else
			local look = LASTING[key]
			mark.Transparency = 1
			mark.Shape = Enum.PartType.Block
			mark.Size = Vector3.new(3.2, height * 0.8, 3.2)
			if key == "stun" then
				mark.Size = Vector3.new(2.6, 0.4, 2.6)
				mark.CFrame += Vector3.yAxis * height * 0.6
			end
			local emitter = Instance.new("ParticleEmitter")
			emitter.Texture = look[1]
			emitter.Color = ColorSequence.new(look[2])
			emitter.Rate = look[3]
			emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, look[4]), NumberSequenceKeypoint.new(1, 0) })
			emitter.Acceleration = Vector3.new(0, look[5], 0)
			emitter.Speed = NumberRange.new(0.2, 1)
			emitter.Lifetime = NumberRange.new(0.5, 1.1)
			emitter.LightEmission = if look[1] == SMOKE then 0.2 else 0.9
			emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
			emitter.Parent = mark
		end
		marks[key] = mark
	end
end

-- Аура из магазина: частицы вокруг существа, ходят вместе с ним.
local LOOKS = { fire = FIRE, spark = SPARK, smoke = SMOKE }
function Effects.aura(creature, id: string?)
	local look = id and Shop.find(Data.auras, id)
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
