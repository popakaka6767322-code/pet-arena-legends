-- Красивая часть карты: деревья, дома, камни, цветы, огни и сияние порталов. Преграды стоят на сервере.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Creature = require(script.Parent.Creature)
local Music = require(script.Parent.Music)
local Land = require(ReplicatedStorage.Shared.Land)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Pets = require(ReplicatedStorage.Shared.Pets)

local Scenery = {
	models = {}, -- [предмет из Layout.props] = модель
}

local SINK = 0.25 -- чуть утопить в землю, чтобы не было щели на склоне
local FLORA = {
	Square = { count = 70, kinds = { "Bush", "Flowers", "Flowers", "Fern" } },
	GreenHills = { count = 260, kinds = { "Flowers", "Fern", "Flowers", "Bush", "Fern", "Flowers", "Mushrooms" } },
	OldForest = { count = 280, kinds = { "Fern", "Mushrooms", "Fern", "Bush", "Fern", "Flowers" } },
	FireMountains = { count = 170, kinds = { "EmberGrass", "EmberGrass", "FireCrystal", "EmberGrass", "EmberGrass" } },
	SkyLimit = { count = 230, kinds = { "StarGrass", "StarGrass", "Flowers", "StarGrass", "SkyCrystal", "Flowers" } },
	Ruins = { count = 220, kinds = { "DryGrass", "DryGrass", "Urns", "DryGrass", "DryGrass", "Cactus" } },
}

local LIGHTS = { -- высота, вынос, цвет, дальность
	Lamp = { 3.8, -1.64, Color3.fromRGB(255, 200, 120), 18 },
	Campfire = { 1.4, 0, Color3.fromRGB(255, 150, 60), 24 },
	GoblinFire = { 1.6, 0, Color3.fromRGB(255, 150, 60), 32 },
	GlowCap = { 4, 0, Color3.fromRGB(96, 240, 220), 16 },
	Hut = { 7, 0, Color3.fromRGB(255, 190, 90), 18 },
	Pavilion = { 6.5, 0, Color3.fromRGB(120, 255, 190), 26 },
	Brazier = { 5, 0, Color3.fromRGB(255, 160, 70), 26 },
	SkullPike = { 5.6, 0, Color3.fromRGB(255, 140, 60), 16 },
	Forge = { 2.6, 0, Color3.fromRGB(255, 130, 50), 26 },
	Nest = { 2.4, 0, Color3.fromRGB(255, 190, 80), 24 },
	Temple = { 6, 0, Color3.fromRGB(255, 180, 90), 40 },
	SkyColumn = { 10, 0, Color3.fromRGB(150, 220, 255), 18 },
	TrialTower = { 26, 0, Color3.fromRGB(150, 220, 255), 40 },
	SkyTemple = { 5, 0, Color3.fromRGB(150, 220, 255), 34 },
	Astrolabe = { 9.9, 0, Color3.fromRGB(170, 230, 255), 40 },
	Obelisk = { 6.5, 0, Color3.fromRGB(255, 200, 100), 14 },
	FireGate = { 6, 0, Color3.fromRGB(255, 130, 60), 30 },
	FestiveTree = { 9, 7, Color3.fromRGB(255, 214, 140), 34 },
}

local WINTER = Workspace:GetAttribute("Event") == "Winter" -- на площади лежит снег
local WARM = { Mentor = true, FestiveTree = true } -- наставник отряхивается, на ели снег уже нарисован

local folder = Instance.new("Folder")
folder.Name = "Scenery"

-- Видна только та часть карты, где стоит герой: сотни деревьев на соседних островах телефону ни к чему.
local islands = {}
for id in Land.islands do
	islands[id] = Instance.new("Folder")
	islands[id].Name = id
end

local function place(id: string, kind: string, at: CFrame, scale: number, tint: string?): Model
	local snow = if WINTER and id == "Square" and not WARM[kind] then "Snow" else nil
	local model = Creature.still(kind, at, tint and Color3.fromHex(tint), snow)
	if scale ~= 1 then
		model.WorldPivot = at
		model:ScaleTo(scale)
		model:PivotTo(at)
	end
	model.Parent = islands[id]
	return model
end

local function light(model: Model, kind: string, at: CFrame, scale: number)
	local info = LIGHTS[kind]
	if not info then
		return
	end
	local holder = Instance.new("Part")
	holder.Size = Vector3.one * 0.2
	holder.Transparency = 1
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CFrame = at * CFrame.new(-info[2] * scale, info[1] * scale, 0)
	local lamp = Instance.new("PointLight")
	lamp.Color = info[3]
	lamp.Range = info[4]
	lamp.Brightness = 1.4
	lamp.Parent = holder
	if kind == "Campfire" or kind == "GoblinFire" then
		local fire = Instance.new("Fire")
		fire.Size = if kind == "GoblinFire" then 7 else 4
		fire.Heat = 8
		fire.Parent = holder
	end
	holder.Parent = model
end

local function buildFlora(id: string)
	local info, island = FLORA[id], Land.islands[id]
	if not info then
		return
	end
	local random = Random.new(5)
	local placed = 0
	for _ = 1, info.count * 6 do
		if placed >= info.count then
			return
		end
		local angle, r = random:NextNumber(0, 2 * math.pi), math.sqrt(random:NextNumber()) * island.radius
		local x, z = island.x + math.cos(angle) * r, island.z + math.sin(angle) * r
		local height, path, inside = Land.at(x, z)
		if height > 1 and path > 6 and inside > 0.93 and (id ~= "Square" or r > 58) then
			placed += 1
			local kind = info.kinds[random:NextInteger(1, #info.kinds)]
			local at = CFrame.new(x, height - 0.1, z) * CFrame.Angles(0, random:NextNumber(0, 6.28), 0)
			place(id, kind, at, random:NextNumber(0.9, 1.7))
			if placed % 30 == 0 then
				task.wait()
			end
		end
	end
end

-- Остров собираем, когда герой попал туда впервые: сперва то, что ближе к нему.
local dressed = {}
local function dress(id: string, from: Vector3)
	if dressed[id] then
		return
	end
	dressed[id] = true
	local props = {}
	for _, prop in Layout.props do
		if prop.island == id and Layout.stands(prop, Workspace:GetAttribute("Event")) then
			table.insert(props, prop)
		end
	end
	table.sort(props, function(a, b)
		if a.early ~= b.early then
			return a.early == true
		end
		return (a.x - from.X) ^ 2 + (a.z - from.Z) ^ 2 < (b.x - from.X) ^ 2 + (b.z - from.Z) ^ 2
	end)
	for index, prop in props do
		local at = CFrame.new(prop.x, prop.y - SINK, prop.z) * CFrame.Angles(0, prop.yaw, 0)
		Scenery.models[prop] = place(id, prop.kind, at, prop.scale, prop.tint)
		light(Scenery.models[prop], prop.kind, at, prop.scale)
		if index % 12 == 0 then
			task.wait()
		end
	end
	buildFlora(id)
end

-- Настроение острова: свет и дымка меняются, когда игрок туда попадает. Считаем по герою, а не по камере:
-- во время боя камера улетает на арену.
local MOODS = {
	OldForest = {
		light = {
			ClockTime = 17.3,
			Brightness = 1.7,
			Ambient = Color3.fromRGB(74, 84, 116),
			OutdoorAmbient = Color3.fromRGB(94, 108, 138),
		},
		air = { Density = 0.4, Haze = 2.4, Color = Color3.fromRGB(150, 190, 190), Decay = Color3.fromRGB(80, 90, 130) },
		motes = Color3.fromRGB(170, 255, 190),
	},
	Ruins = {
		light = {
			ClockTime = 16.8,
			Brightness = 2.6,
			Ambient = Color3.fromRGB(120, 92, 84),
			OutdoorAmbient = Color3.fromRGB(150, 122, 104),
		},
		air = { Density = 0.36, Haze = 2.2, Color = Color3.fromRGB(240, 206, 160), Decay = Color3.fromRGB(190, 120, 90) },
		motes = Color3.fromRGB(255, 220, 150),
	},
	FireMountains = {
		light = {
			ClockTime = 17.1, -- в 18 солнце уже на горизонте, и всё чернеет
			Brightness = 2.4,
			Ambient = Color3.fromRGB(150, 100, 90),
			OutdoorAmbient = Color3.fromRGB(180, 124, 108),
		},
		air = { Density = 0.42, Haze = 3, Color = Color3.fromRGB(200, 120, 90), Decay = Color3.fromRGB(150, 50, 40) },
		motes = Color3.fromRGB(255, 120, 40),
	},
	SkyLimit = {
		light = {
			ClockTime = 9.2,
			Brightness = 2.8,
			Ambient = Color3.fromRGB(116, 122, 160),
			OutdoorAmbient = Color3.fromRGB(146, 152, 190),
		},
		air = { Density = 0.28, Haze = 1.2, Color = Color3.fromRGB(214, 224, 255), Decay = Color3.fromRGB(255, 200, 190) },
		motes = Color3.fromRGB(255, 240, 180),
	},
}
if WINTER then
	MOODS.Square = {
		light = {
			ClockTime = 16.6,
			Brightness = 2.2,
			Ambient = Color3.fromRGB(104, 116, 152),
			OutdoorAmbient = Color3.fromRGB(134, 148, 186),
		},
		air = { Density = 0.36, Haze = 1.8, Color = Color3.fromRGB(214, 228, 246), Decay = Color3.fromRGB(150, 168, 205) },
		motes = Color3.fromRGB(210, 236, 255),
	}
end
local plain = { light = {}, air = {} }

-- Снег на земле. Цвет земли у Roblox общий для всей карты, поэтому у этого игрока он белый, пока он на площади.
local ground = {}
local function whiten(on: boolean)
	for _, name in { "Grass", "LeafyGrass", "Ground" } do
		local material = (Enum.Material :: any)[name]
		ground[name] = ground[name] or Workspace.Terrain:GetMaterialColor(material)
		Workspace.Terrain:SetMaterialColor(material, if on then Color3.fromRGB(236, 242, 252) else ground[name])
	end
end

local function followMood()
	local air = Lighting:WaitForChild("Atmosphere")
	for _, mood in MOODS do
		for key in mood.light do
			plain.light[key] = (Lighting :: any)[key]
		end
		for key in mood.air do
			plain.air[key] = (air :: any)[key]
		end
	end
	local cloud = Instance.new("Part") -- светлячки вокруг героя
	cloud.Size = Vector3.new(70, 16, 70)
	cloud.Transparency = 1
	cloud.Anchored = true
	cloud.CanCollide = false
	cloud.CanQuery = false
	cloud.CastShadow = false
	local motes = Instance.new("ParticleEmitter")
	motes.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	motes.LightEmission = 1
	motes.Rate = 16
	motes.Lifetime = NumberRange.new(4, 7)
	motes.Speed = NumberRange.new(0.4, 1.4)
	motes.SpreadAngle = Vector2.new(180, 180)
	motes.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, 0.32),
		NumberSequenceKeypoint.new(1, 0),
	})
	motes.Enabled = false
	motes.Parent = cloud
	local snow = Instance.new("ParticleEmitter")
	snow.Texture = "rbxasset://textures/particles/smoke_main.dds"
	snow.Rate = if WINTER then 130 else 0
	snow.Lifetime = NumberRange.new(4, 6)
	snow.Speed = NumberRange.new(3, 5)
	snow.EmissionDirection = Enum.NormalId.Bottom
	snow.SpreadAngle = Vector2.new(25, 25)
	snow.Size = NumberSequence.new(0.22)
	snow.LightEmission = 0.5
	snow.Enabled = false
	snow.Parent = cloud
	cloud.Parent = folder
	local current, lit = nil, nil -- остров и его настроение
	while true do
		local character = Players.LocalPlayer.Character
		if character then
			local at = character:GetPivot().Position
			local _, _, _, id = Land.at(at.X, at.Z)
			local mood = MOODS[id or current]
			cloud.CFrame = CFrame.new(at + Vector3.yAxis * 6)
			if id and id ~= current then
				current = id
				Music.place((Land.islands[id] :: any).music or id)
				task.spawn(dress, id, at)
				for name, part in islands do
					part.Parent = if name == id then folder else nil
				end
				if mood ~= lit then -- в пробах настроений нет: там светом управляет Nature.luau
					local look = mood or plain
					local info = TweenInfo.new(2)
					TweenService:Create(Lighting, info, look.light):Play()
					TweenService:Create(air, info, look.air):Play()
					lit = mood
				end
				motes.Enabled = mood ~= nil
				-- лаву вокруг Огненных гор видно издалека плоской красной полосой, поэтому с других островов она цвета моря
				Workspace.Terrain:SetMaterialColor(
					Enum.Material.CrackedLava,
					if id == "FireMountains" then Color3.fromRGB(255, 110, 36) else Color3.fromRGB(48, 132, 176)
				)
				if WINTER then
					snow.Enabled = id == "Square"
					whiten(id == "Square")
				end
				if mood then
					motes.Color = ColorSequence.new(mood.motes)
				end
			end
		end
		task.wait(0.5)
	end
end

local gates = {}

local function buildGates()
	for _, portal in Layout.portals do
		local color = Color3.fromHex(portal.tint)
		local swirl = Instance.new("Part")
		swirl.Shape = Enum.PartType.Cylinder
		swirl.Size = Vector3.new(0.3, 9, 9)
		swirl.CFrame = CFrame.new(portal.x, portal.y + 7.1, portal.z)
			* CFrame.Angles(0, portal.yaw + math.pi / 2, 0)
		swirl.Anchored = true
		swirl.CanCollide = false
		swirl.CanQuery = false
		swirl.CastShadow = false
		swirl.Material = Enum.Material.ForceField
		swirl.Color = color
		local sparks = Instance.new("ParticleEmitter")
		sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparks.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
		sparks.LightEmission = 1
		sparks.Rate = 26
		sparks.Lifetime = NumberRange.new(1, 2)
		sparks.Speed = NumberRange.new(0.5, 2)
		sparks.RotSpeed = NumberRange.new(-120, 120)
		sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
		sparks.Parent = swirl
		local glow = Instance.new("PointLight")
		glow.Color = color
		glow.Range = 22
		glow.Brightness = 2
		glow.Parent = swirl
		swirl.Parent = folder
		table.insert(gates, { portal = portal, swirl = swirl, sparks = sparks, glow = glow })
	end
end

-- Открытые порталы сияют, закрытые тёмные.
function Scenery.setProfile(profile)
	for _, gate in gates do
		local to = gate.portal.to
		local open = to == "Square" or (to ~= nil and Pets.unlocked(profile, to))
		gate.swirl.Transparency = if open then 0 else 1
		gate.sparks.Enabled = open
		gate.glow.Enabled = open
	end
end

Scenery.dress = dress -- заранее собрать остров, куда игрок попадёт позже

-- id: где игрок появляется
function Scenery.build(id: string)
	local island = Land.islands[id]
	islands[id].Parent = folder
	folder.Parent = Workspace
	task.spawn(followMood)
	buildGates()
	dress(id, Vector3.new(island.x + island.arrival[1], 0, island.z + island.arrival[2]))
end

RunService.PreRender:Connect(function()
	local turn = os.clock() * 0.9
	for _, gate in gates do
		local portal = gate.portal
		gate.swirl.CFrame = CFrame.new(portal.x, portal.y + 7.1, portal.z)
			* CFrame.Angles(0, portal.yaw + math.pi / 2, 0)
			* CFrame.Angles(turn, 0, 0)
	end
end)

return Scenery
