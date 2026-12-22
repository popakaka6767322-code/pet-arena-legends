-- Питомцы из блоков, заглушки до настоящих моделей. Морда смотрит в сторону -Z.
local Data = require("./Data")

local PetModel = {}

local WHITE, BLACK = Color3.new(1, 1, 1), Color3.fromRGB(25, 25, 35)

-- { размер, смещение от центра тела, цвет, поворот в градусах, форма }
local extras = {
	Ember = {
		{ Vector3.new(0.6, 1.2, 0.4), Vector3.new(-0.7, 2.7, -1.6), Color3.fromRGB(90, 40, 30), Vector3.new(0, 0, 12) },
		{ Vector3.new(0.6, 1.2, 0.4), Vector3.new(0.7, 2.7, -1.6), Color3.fromRGB(90, 40, 30), Vector3.new(0, 0, -12) },
		{ Vector3.new(0.9, 0.9, 2.4), Vector3.new(0, 1, 2.4), Color3.fromRGB(255, 190, 70), Vector3.new(35, 0, 0) },
	},
	Droplet = {
		{ Vector3.new(1.8, 0.3, 2.2), Vector3.new(0, 0, 2.4), Color3.fromRGB(30, 90, 170), Vector3.new(15, 0, 0) },
		{ Vector3.new(0.3, 1.2, 1.2), Vector3.new(0, 2.6, -1.4), Color3.fromRGB(150, 220, 255), Vector3.zero },
	},
	Whirl = {
		{ Vector3.new(2.6, 0.3, 1.6), Vector3.new(-2.2, 0.8, 0), Color3.fromRGB(220, 245, 245), Vector3.new(0, 0, -25) },
		{ Vector3.new(2.6, 0.3, 1.6), Vector3.new(2.2, 0.8, 0), Color3.fromRGB(220, 245, 245), Vector3.new(0, 0, 25) },
		{ Vector3.new(0.4, 0.4, 0.8), Vector3.new(0, 1.2, -2.9), Color3.fromRGB(255, 180, 60), Vector3.zero },
	},
	Boulder = {
		{ Vector3.new(3.6, 2.6, 3.6), Vector3.new(0, 0.7, 0.4), Color3.fromRGB(110, 115, 120), Vector3.zero, "Ball" },
		{ Vector3.new(1, 0.8, 1), Vector3.new(0.4, 2, 0.6), Color3.fromRGB(95, 150, 80), Vector3.new(0, 30, 0) },
	},
	Ray = {
		{ Vector3.new(0.3, 1.6, 0.3), Vector3.new(-0.6, 2.9, -1.5), Color3.fromRGB(255, 245, 190), Vector3.new(0, 0, 20) },
		{ Vector3.new(0.3, 1.6, 0.3), Vector3.new(0.6, 2.9, -1.5), Color3.fromRGB(255, 245, 190), Vector3.new(0, 0, -20) },
	},
	Dusk = {
		{ Vector3.new(0.7, 0.9, 0.3), Vector3.new(-0.7, 2.6, -1.6), Color3.fromRGB(60, 35, 95), Vector3.new(0, 0, 20) },
		{ Vector3.new(0.7, 0.9, 0.3), Vector3.new(0.7, 2.6, -1.6), Color3.fromRGB(60, 35, 95), Vector3.new(0, 0, -20) },
		{ Vector3.new(0.4, 2.8, 0.4), Vector3.new(0, 1.6, 2), Color3.fromRGB(60, 35, 95), Vector3.new(20, 0, 0) },
	},
}

function PetModel.build(species: string): Model
	local color = Color3.fromHex(Data.families[Data.species[species].family].color)
	local model = Instance.new("Model")
	model.Name = species

	local function part(size, offset, partColor, rotation, shape)
		local p = Instance.new("Part")
		p.Size = size
		p.Color = partColor
		p.Material = Enum.Material.SmoothPlastic
		p.Shape = if shape == "Ball" then Enum.PartType.Ball else Enum.PartType.Block
		p.CFrame = CFrame.new(offset) * CFrame.Angles(math.rad(rotation.X), math.rad(rotation.Y), math.rad(rotation.Z))
		p.Anchored = true
		p.CanCollide = false
		p.Parent = model
		return p
	end

	model.PrimaryPart = part(Vector3.new(2.6, 2, 3.2), Vector3.zero, color, Vector3.zero)
	part(Vector3.new(2.2, 2, 2), Vector3.new(0, 1.2, -1.7), color:Lerp(WHITE, 0.2), Vector3.zero)
	for _, x in { -1, 1 } do
		part(Vector3.new(0.5, 0.6, 0.1), Vector3.new(x * 0.55, 1.4, -2.72), WHITE, Vector3.zero)
		part(Vector3.new(0.25, 0.35, 0.1), Vector3.new(x * 0.5, 1.35, -2.78), BLACK, Vector3.zero)
		for _, z in { -1, 1 } do
			part(Vector3.new(0.7, 1, 0.7), Vector3.new(x * 0.8, -1.4, z), color:Lerp(BLACK, 0.3), Vector3.zero)
		end
	end
	for _, extra in extras[species] do
		part(extra[1], extra[2], extra[3], extra[4], extra[5])
	end
	return model
end

-- Высота центра тела над землёй.
PetModel.standHeight = 1.9

return PetModel
