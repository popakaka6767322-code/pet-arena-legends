-- Красивая часть карты: деревья, дома, камни, цветы, огни и сияние порталов. Преграды стоят на сервере.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Creature = require(script.Parent.Creature)
local Land = require(ReplicatedStorage.Shared.Land)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Pets = require(ReplicatedStorage.Shared.Pets)

local Scenery = {}

local SINK = 0.25 -- чуть утопить в землю, чтобы не было щели на склоне
local FLORA = {
	Square = { count = 70, kinds = { "Bush", "Flowers", "Flowers", "Fern" } },
	GreenHills = { count = 260, kinds = { "Flowers", "Fern", "Flowers", "Bush", "Fern", "Flowers", "Mushrooms" } },
}

local LIGHTS = { -- высота, вынос, цвет, дальность
	Lamp = { 4.8, 1.35, Color3.fromRGB(255, 200, 120), 18 },
	Campfire = { 1.6, 0, Color3.fromRGB(255, 150, 60), 24 },
}

local folder = Instance.new("Folder")
folder.Name = "Scenery"

local function place(kind: string, at: CFrame, scale: number, tint: string?): Model
	local model = Creature.still(kind, at, tint and Color3.fromHex(tint))
	if scale ~= 1 then
		model.WorldPivot = at
		model:ScaleTo(scale)
		model:PivotTo(at)
	end
	model.Parent = folder
	return model
end

local function light(kind: string, at: CFrame)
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
	holder.CFrame = at * CFrame.new(-info[2], info[1], 0)
	local lamp = Instance.new("PointLight")
	lamp.Color = info[3]
	lamp.Range = info[4]
	lamp.Brightness = 1.4
	lamp.Parent = holder
	if kind == "Campfire" then
		local fire = Instance.new("Fire")
		fire.Size = 4
		fire.Heat = 8
		fire.Parent = holder
	end
	holder.Parent = folder
end

local gates = {}

local function buildGates()
	for _, portal in Layout.portals do
		local color = Color3.fromHex(portal.tint)
		local swirl = Instance.new("Part")
		swirl.Shape = Enum.PartType.Cylinder
		swirl.Size = Vector3.new(0.3, 9, 9)
		swirl.CFrame = CFrame.new(portal.x, portal.y + 6.6, portal.z)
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
			place(kind, at, random:NextNumber(0.9, 1.7))
			if placed % 30 == 0 then
				task.wait()
			end
		end
	end
end

function Scenery.build()
	folder.Parent = Workspace
	buildGates()
	-- сначала площадь: игрок появляется там
	local props = table.clone(Layout.props)
	table.sort(props, function(a, b)
		return a.x * a.x + a.z * a.z < b.x * b.x + b.z * b.z
	end)
	for index, prop in props do
		local at = CFrame.new(prop.x, prop.y - SINK, prop.z) * CFrame.Angles(0, prop.yaw, 0)
		place(prop.kind, at, prop.scale, prop.tint)
		light(prop.kind, at)
		if index % 12 == 0 then
			task.wait()
		end
	end
	for id in Land.islands do
		buildFlora(id)
	end
end

RunService.PreRender:Connect(function()
	local turn = os.clock() * 0.9
	for _, gate in gates do
		local portal = gate.portal
		gate.swirl.CFrame = CFrame.new(portal.x, portal.y + 6.6, portal.z)
			* CFrame.Angles(0, portal.yaw + math.pi / 2, 0)
			* CFrame.Angles(turn, 0, 0)
	end
end)

return Scenery
