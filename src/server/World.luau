-- Остров и дикие питомцы. Карта собирается кодом при запуске сервера.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Data = require(ReplicatedStorage.Shared.Data)
local PetModel = require(ReplicatedStorage.Shared.PetModel)

local ISLAND, SHORE, WALL = 110, 130, 200
local WILD_PER_SPECIES = 2

local World = {}

local function block(props)
	local part = Instance.new("Part")
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(part :: any)[key] = value
	end
	part.Parent = Workspace
	return part
end

local function onGround(x: number, z: number): Vector3
	local hit = Workspace:Raycast(Vector3.new(x, 100, z), Vector3.new(0, -200, 0))
	return if hit then hit.Position else Vector3.new(x, 0, z)
end

local function randomSpot(random: Random, minRadius: number): Vector3
	local angle, radius = random:NextNumber(0, 2 * math.pi), random:NextNumber(minRadius, ISLAND - 12)
	return onGround(math.cos(angle) * radius, math.sin(angle) * radius)
end

function World.build(onFight: (Player, string) -> ())
	local terrain = Workspace.Terrain
	terrain:FillBlock(CFrame.new(0, -26, 0), Vector3.new(1000, 8, 1000), Enum.Material.Sand)
	terrain:FillBlock(CFrame.new(0, -12, 0), Vector3.new(1000, 20, 1000), Enum.Material.Water)
	terrain:FillCylinder(CFrame.new(0, -12, 0), 22, SHORE, Enum.Material.Sand)
	terrain:FillCylinder(CFrame.new(0, -10, 0), 20, ISLAND, Enum.Material.Grass)

	for _, side in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
		block({
			Name = "Wall",
			CFrame = CFrame.lookAt(side * WALL, Vector3.zero),
			Size = Vector3.new(WALL * 2, 300, 4),
			Transparency = 1,
		})
	end

	local spawnPad = Instance.new("SpawnLocation")
	spawnPad.Anchored = true
	spawnPad.Size = Vector3.new(14, 1, 14)
	spawnPad.Position = onGround(0, 0) + Vector3.new(0, 0.5, 0)
	spawnPad.Color = Color3.fromRGB(235, 225, 200)
	spawnPad.Material = Enum.Material.Marble
	spawnPad.Parent = Workspace

	local random = Random.new(7) -- одинаковый остров на всех серверах
	-- питомцы раньше деревьев: иначе луч вниз поставит их на крону
	for _, species in Data.speciesOrder do
		for _ = 1, WILD_PER_SPECIES do
			local model = PetModel.build(species)
			model:PivotTo(
				CFrame.new(randomSpot(random, 30) + Vector3.new(0, PetModel.standHeight, 0))
					* CFrame.Angles(0, random:NextNumber(0, 2 * math.pi), 0)
			)

			local family = Data.families[Data.species[species].family]
			local tag = Instance.new("BillboardGui")
			tag.Size = UDim2.fromOffset(160, 44)
			tag.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
			tag.MaxDistance = 90
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.Text = `{Data.species[species].name}\n{family.name}`
			label.TextColor3 = Color3.fromHex(family.color):Lerp(Color3.new(1, 1, 1), 0.4)
			label.TextStrokeTransparency = 0.3
			label.Font = Enum.Font.GothamBold
			label.TextSize = 18
			label.Parent = tag
			tag.Parent = model.PrimaryPart

			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Сразиться"
			prompt.ObjectText = Data.species[species].name
			prompt.MaxActivationDistance = 12
			prompt.RequiresLineOfSight = false
			prompt.Triggered:Connect(function(player)
				onFight(player, species)
			end)
			prompt.Parent = model.PrimaryPart
			model.Parent = Workspace
		end
	end

	for _ = 1, 40 do
		local spot, height = randomSpot(random, 25), random:NextNumber(8, 13)
		block({
			Name = "Trunk",
			Size = Vector3.new(1.6, height, 1.6),
			Position = spot + Vector3.new(0, height / 2, 0),
			Color = Color3.fromRGB(110, 78, 52),
			Material = Enum.Material.Wood,
		})
		block({
			Name = "Leaves",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * random:NextNumber(8, 11),
			Position = spot + Vector3.new(0, height + 2, 0),
			Color = Color3.fromRGB(86, 150, 78):Lerp(Color3.fromRGB(150, 190, 90), random:NextNumber()),
			Material = Enum.Material.Grass,
			CanCollide = false,
		})
	end
end

return World
