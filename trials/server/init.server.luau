-- Сервер для проб «Лавовый волк» и «Логово»: строит один остров и отдаёт клиенту картинки существ. Сохранений нет.
-- Свойства Workspace в файле проекта: Island какой остров строить, Beast = true: вместо героя невидимая точка.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Land = require(ReplicatedStorage.Shared.Land)
local id = Workspace:GetAttribute("Island")
local raid = script:FindFirstChild("Raid") -- есть только в пробе «Логово»
if raid then
	(require(raid) :: any).level(Land, id)
end
local World = require(script.World)
local found = ReplicatedStorage:FindFirstChild("Isle") -- большой остров: есть только в пробе «Лавовый волк»
local isle = found and require(found) :: any
if isle then
	isle.raise(Land)
end

ReplicatedStorage.SkinFunction.OnServerInvoke = function(_, name)
	local pieces = type(name) == "string" and ServerStorage.Skins:FindFirstChild(name)
	if not pieces then
		return nil
	end
	local text = {}
	for index = 1, #pieces:GetChildren() do
		text[index] = require(pieces:FindFirstChild(tostring(index))) :: any
	end
	return table.concat(text)
end

-- Игрок сам чудовище, поэтому вместо человечка стоит невидимая точка. За ней следят свет острова, музыка и управление.
local function stand(player: Player)
	local island = Land.islands[id]
	local model = Instance.new("Model")
	model.Name = player.Name
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanQuery = false
	root.CFrame = CFrame.new(island.x + island.arrival[1], 5, island.z + island.arrival[2])
	root.Parent = model
	model.PrimaryPart = root
	local humanoid = Instance.new("Humanoid")
	humanoid.RequiresNeck = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.UseJumpPower = true
	humanoid.JumpPower = 0 -- и кнопка прыжка на телефоне не закрывает наши
	humanoid.Parent = model
	model.Parent = Workspace
	player.Character = model
end

if Workspace:GetAttribute("Beast") then
	Players.CharacterAutoLoads = false
	Players.PlayerAdded:Connect(stand)
	for _, player in Players:GetPlayers() do
		stand(player)
	end
else
	local x, z = Land.islands[id].x + (require(raid) :: any).SITES[1][1], Land.islands[id].z + (require(raid) :: any).SITES[1][2]
	local start = Instance.new("SpawnLocation") -- герой появляется посреди своего логова
	start.Size = Vector3.new(6, 1, 6)
	start.CFrame = CFrame.new(x, Land.height(x, z) - 0.4, z + 5)
	start.Transparency = 1
	start.Anchored = true
	start.CanCollide = false
	start.Neutral = true
	start.Duration = 0
	start.Parent = Workspace
end

World.land(id)
for name, color in if isle then isle.colors else {} do
	Workspace.Terrain:SetMaterialColor((Enum.Material :: any)[name], Color3.fromHex(color))
end
