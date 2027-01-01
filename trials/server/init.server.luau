-- Сервер для проб «Лавовый волк» и «Логово»: строит один остров и отдаёт клиенту картинки существ. Сохранений нет.
-- Свойства Workspace в файле проекта: Island какой остров строить, Beast = true: игрок появляется человечком на площади,
-- а на острове он сам зверь, и вместо человечка стоит невидимая точка.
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
local found = ReplicatedStorage:FindFirstChild("Isle") -- большой остров и площадь: есть только в пробе «Лавовый волк»
local isle = found and require(found) :: any
local plaza = found and require(ReplicatedStorage.Plaza) :: any
if isle then
	local Layout = require(ReplicatedStorage.Shared.Layout)
	isle.raise(Land, Layout)
	plaza.raise(Land, Layout)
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

-- На острове игрок сам чудовище, поэтому вместо человечка стоит невидимая точка. За ней следят свет острова, музыка и управление.
local function stand(player: Player)
	local island, old = Land.islands[id], player.Character
	local model = Instance.new("Model")
	model.Name = player.Name
	model:SetAttribute("Beast", true)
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
	if old then
		old:Destroy()
	end
end

-- Игрок появляется человечком на площади. Пропал или погиб: появляется снова.
local function wake(player: Player)
	player:LoadCharacterAsync()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Died:Once(function()
			task.wait(2)
			if player.Parent and player.Character == character then
				wake(player)
			end
		end)
	end
end

if Workspace:GetAttribute("Beast") then
	World.land(plaza.id) -- сначала площадь: игрок уже ждёт
	World.obstacles(plaza.id)
	local at = Land.islands[plaza.id]
	local x, z = at.x + at.arrival[1], at.z + at.arrival[2]
	local start = Instance.new("SpawnLocation")
	start.Size = Vector3.new(8, 1, 6)
	start.CFrame = CFrame.new(x, Land.height(x, z) - 0.6, z)
	start.Transparency = 1
	start.Anchored = true
	start.Neutral = true
	start.Duration = 0
	start.Parent = Workspace
	-- игрок вошёл в портал охоты (true) или вернулся с неё (false)
	ReplicatedStorage.Transform.OnServerEvent:Connect(function(player, beast)
		local character = player.Character
		if character and (beast == true) ~= (character:GetAttribute("Beast") == true) then
			(if beast == true then stand else wake)(player)
		end
	end)
	Players.PlayerAdded:Connect(wake)
	for _, player in Players:GetPlayers() do
		task.spawn(wake, player)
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
