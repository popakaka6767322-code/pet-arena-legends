-- Дикие существа, стартовые на алтарях и спутники игроков. Ходят только на экране: сервер знает лишь место.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Creature = require(script.Parent.Creature)
local Effects = require(script.Parent.Effects)
local Ui = require(script.Parent.Ui)
local Data = require(ReplicatedStorage.Shared.Data)
local Land = require(ReplicatedStorage.Shared.Land)
local Layout = require(ReplicatedStorage.Shared.Layout)

local Wild = { news = nil :: any }

local SHOW, FORGET = 170, 210 -- ближе показываем, дальше убираем
local ROAM = 6
local NOTICE = 16 -- с этого расстояния существо смотрит на игрока

local folder = Instance.new("Folder")
folder.Name = "Creatures"
folder.Parent = Workspace

local onGround = RaycastParams.new()
onGround.FilterType = Enum.RaycastFilterType.Include
onGround.FilterDescendantsInstances = { Workspace.Terrain }

local function ground(x: number, z: number, near: number): number
	local hit = Workspace:Raycast(Vector3.new(x, near + 12, z), Vector3.new(0, -40, 0), onGround)
	return if hit then hit.Position.Y else Land.height(x, z)
end

-- Двигает существо к точке и подбирает шаг или бег под скорость. Возвращает true, когда дошло.
local function walkTo(creature, target: Vector3, speed: number, dt: number): boolean
	local position = creature.cframe.Position
	local offset = Vector3.new(target.X - position.X, 0, target.Z - position.Z)
	if offset.Magnitude < 0.3 then
		creature:play("Idle")
		return true
	end
	local data = creature.entry and creature.entry.data
	local walk, run = data and data.walk or 4, data and data.run or 14
	local fast = speed > (walk + run) / 2
	creature:play(if fast then "Run" else "Walk")
	creature.speed = math.clamp(speed / (if fast then run else walk), 0.6, 1.9)

	local step = offset.Unit * math.min(offset.Magnitude, speed * dt)
	local spot = position + step
	local height = ground(spot.X, spot.Z, position.Y)
	local facing = CFrame.lookAt(Vector3.zero, offset.Unit)
	local turned = creature.cframe.Rotation:Lerp(facing, math.min(1, dt * 7))
	creature.cframe = CFrame.new(spot.X, height, spot.Z) * turned
	return false
end

local function turnTo(creature, target: Vector3, dt: number)
	local position = creature.cframe.Position
	local offset = Vector3.new(target.X - position.X, 0, target.Z - position.Z)
	if offset.Magnitude > 0.5 then
		local facing = CFrame.lookAt(Vector3.zero, offset.Unit)
		creature.cframe = CFrame.new(position) * creature.cframe.Rotation:Lerp(facing, math.min(1, dt * 4))
	end
end

local function nameplate(part: BasePart, shiny: boolean)
	local species = Data.species[part:GetAttribute("Species")]
	local guardian, rare = part:GetAttribute("Guardian"), part:GetAttribute("Rare")
	local gui = Instance.new("BillboardGui")
	local times = Ui.scale.Scale
	gui.Size = UDim2.fromOffset(260 * times, 50 * times)
	gui.StudsOffsetWorldSpace = Vector3.yAxis * (Creature.data(part:GetAttribute("Species") :: string).height + 0.6)
	gui.MaxDistance = if shiny then 500 elseif guardian then 160 else 80
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.RichText = true
	label.FontFace = Ui.font
	label.TextSize = (if guardian or shiny then 20 else 16) * times
	label.TextStrokeTransparency = 0.35
	label.TextColor3 = Color3.new(1, 1, 1)
	local note = if shiny then "Сияет! " elseif guardian then "Хранитель, " elseif rare then "Редкая встреча, " else ""
	local color = if guardian or rare or shiny
		then "FFD76A"
		else Color3.fromHex(Data.families[species.family].color):Lerp(Color3.new(1, 1, 1), 0.4):ToHex() -- светлее: стихия земли терялась на траве
	label.Text = `{if shiny then "✨ " else ""}{species.name}\n<font color="#{color}">{note}ур. {part:GetAttribute("Level")}</font>`
	label.Parent = gui
	gui.Parent = part
	return gui
end

local wild = {} -- [точка сервера] = { part, home, creature?, target?, wait, hiddenUntil, plate }

local function addWild(part)
	wild[part] = {
		part = part,
		home = part.CFrame.Position - Vector3.yAxis * 2,
		wait = math.random() * 5,
		hiddenUntil = 0,
		plate = nameplate(part, false),
	}
end

local function removeWild(part)
	local entry = wild[part]
	wild[part] = nil
	if entry then
		entry.plate:Destroy()
		if entry.creature then
			entry.creature:destroy()
		end
	end
end

-- Побеждённое существо ненадолго уходит, но только у этого игрока.
function Wild.leave(species: string, level: number, seconds: number)
	for part, entry in wild do
		if part:GetAttribute("Species") == species and part:GetAttribute("Level") == level then
			entry.hiddenUntil = os.clock() + seconds
			entry.shone = part:GetAttribute("Shiny") -- одно сияние: одно существо каждому, дальше оно для нас обычное
		end
	end
end

local FLAT = Vector3.new(1, 0, 1)
local function sameIsland(a: Vector3, b: Vector3): boolean
	for _, island in Land.islands do
		local center, reach = Vector3.new(island.x, 0, island.z), island.radius * 1.3
		if ((a - center) * FLAT).Magnitude < reach and ((b - center) * FLAT).Magnitude < reach then
			return true
		end
	end
	return false
end

local function stepWild(entry, dt: number, hero: Vector3?, camera: Vector3)
	local part = entry.part
	local shine = part:GetAttribute("Shiny")
	local paint = if shine ~= entry.shone then shine and "Shiny" else nil
	if paint ~= entry.paint then
		entry.paint, entry.told = paint, nil
		entry.plate:Destroy()
		entry.plate = nameplate(part, paint ~= nil)
		if entry.creature then
			entry.creature:destroy()
			entry.creature = nil
		end
	end
	if paint and not entry.told and hero and sameIsland(entry.home, hero) then
		entry.told = true
		Wild.news(`Где-то на этом острове сияет существо: {Data.species[part:GetAttribute("Species")].name}. Успейте поймать!`)
	end
	local hidden = os.clock() < entry.hiddenUntil
	local distance = (entry.home - camera).Magnitude
	if hidden or distance > FORGET then
		if entry.creature then
			entry.creature:destroy()
			entry.creature = nil
		end
	elseif not entry.creature and distance < SHOW then
		local yaw = CFrame.Angles(0, math.random() * 2 * math.pi, 0)
		entry.creature = Creature.new(part:GetAttribute("Species"), CFrame.new(entry.home) * yaw, folder, paint)
		Effects.aura(entry.creature)
	end
	entry.plate.Enabled = not hidden
	local prompt = part:FindFirstChildWhichIsA("ProximityPrompt")
	if prompt then
		prompt.Enabled = not hidden
	end
	local creature = entry.creature
	if not creature then
		return
	end

	entry.wait -= dt
	if hero and (hero - creature.cframe.Position).Magnitude < NOTICE then
		entry.target = nil
		creature:play("Idle")
		creature.speed = 1
		turnTo(creature, hero, dt)
	elseif entry.target then
		if walkTo(creature, entry.target, creature.entry and creature.entry.data.walk or 4, dt) then
			entry.target = nil
			creature.speed = 1
			entry.wait = 2 + math.random() * 5
		end
	elseif entry.wait < 0 and not part:GetAttribute("Guardian") then
		local angle = math.random() * 2 * math.pi
		entry.target = entry.home + Vector3.new(math.cos(angle), 0, math.sin(angle)) * ROAM * math.random()
	end
	part.CFrame = CFrame.new(creature.cframe.Position + Vector3.yAxis * 2) -- подсказка идёт за существом
end

local companions = {} -- [Player] = { look, creature }

local function stepCompanion(player: Player, dt: number)
	local species, paint, aura = player:GetAttribute("Companion"), player:GetAttribute("Paint"), player:GetAttribute("Aura")
	local stage = player:GetAttribute("Stage")
	local look = `{species} {paint} {aura} {stage}`
	local entry = companions[player]
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if entry and (entry.look ~= look or not root) then
		entry.creature:destroy()
		companions[player], entry = nil, nil
	end
	if not species or not root then
		return
	end
	local side = root.CFrame * CFrame.new(4.5, 0, 3.5)
	if not entry then
		local at = CFrame.new(side.X, ground(side.X, side.Z, root.Position.Y), side.Z)
		entry = { look = look, creature = Creature.new(species, at * root.CFrame.Rotation, folder, paint, stage) }
		Effects.aura(entry.creature, aura)
		companions[player] = entry
	end
	local creature = entry.creature
	local position = creature.cframe.Position
	local away = Vector3.new(side.X - position.X, 0, side.Z - position.Z).Magnitude
	if away > 45 then -- портал или большой прыжок
		creature.cframe = CFrame.new(side.X, ground(side.X, side.Z, root.Position.Y), side.Z) * root.CFrame.Rotation
	elseif away > 3.5 or entry.moving then
		entry.moving = not walkTo(creature, side.Position, math.clamp(away * 2.6, 3, 30), dt) and away > 0.8
	else
		creature:play("Idle")
		creature.speed = 1
	end
end

-- Босс у чёрных врат: сам он, полоса общего здоровья над ним и строка на экране под целью, где бы игрок ни был.
local function addBoss(part: BasePart, badge: Frame, words: TextLabel)
	local species = part:GetAttribute("Species") :: string
	local lair, name = Layout.lair, Data.species[species].name
	local at = CFrame.new(lair.x, lair.y, lair.z) * CFrame.Angles(0, lair.yaw, 0)
	local creature = Creature.new(species, at, folder, nil, Data.boss.stage)
	Effects.enter(creature, Data.species[species].family)
	local gui = Ui.make("BillboardGui", {
		Size = UDim2.fromOffset(320, 62),
		StudsOffsetWorldSpace = Vector3.yAxis * (creature:height() + 1),
		MaxDistance = 260,
	}, part)
	local label = Ui.text({ Size = UDim2.fromScale(1, 0.62), TextColor3 = Ui.gold, TextStrokeTransparency = 0.3 }, 24, gui)
	local fill = Ui.bar({ Position = UDim2.fromScale(0, 0.66), Size = UDim2.fromScale(1, 0.34) }, 14, gui, Ui.red)
	badge.Visible = true
	while part.Parent do
		local left = part:GetAttribute("Left") :: number
		local seconds = math.max(0, math.ceil(part:GetAttribute("Ends") :: number - Workspace:GetServerTimeNow()))
		local health, clock = `{math.ceil(left * 100)}%`, string.format("%d:%02d", seconds // 60, seconds % 60)
		label.Text = `{name}, {health}`
		fill.Size = UDim2.fromScale(left, 1)
		words.Text = `Босс на площади: {name}, здоровье {health}, уйдёт через {clock}`
		task.wait(0.25)
	end
	badge.Visible = false
	creature:play("Faint")
	task.wait(3)
	creature:destroy()
end

-- say: показать игроку короткое сообщение, badge: плашка для босса и надпись на ней
function Wild.start(say: (string) -> (), badge: Frame, words: TextLabel)
	Wild.news = say
	for _, part in CollectionService:GetTagged("Boss") do
		task.spawn(addBoss, part, badge, words)
	end
	CollectionService:GetInstanceAddedSignal("Boss"):Connect(function(part)
		addBoss(part, badge, words)
	end)
	for _, altar in Layout.altars do
		Creature.new(altar.species, CFrame.new(altar.x, altar.y - 0.25, altar.z) * CFrame.Angles(0, altar.yaw, 0), folder)
	end
	local function addGuest(part) -- существо идущего праздника
		local guest = Layout.guest
		Creature.new(
			part:GetAttribute("Species") :: string,
			CFrame.new(guest.x, guest.y, guest.z) * CFrame.Angles(0, guest.yaw, 0),
			folder
		)
	end
	for _, part in CollectionService:GetTagged("Guest") do
		addGuest(part)
	end
	CollectionService:GetInstanceAddedSignal("Guest"):Connect(addGuest)
	for _, part in CollectionService:GetTagged("Wild") do
		addWild(part)
	end
	CollectionService:GetInstanceAddedSignal("Wild"):Connect(addWild)
	CollectionService:GetInstanceRemovedSignal("Wild"):Connect(removeWild)
	Players.PlayerRemoving:Connect(function(player)
		if companions[player] then
			companions[player].creature:destroy()
			companions[player] = nil
		end
	end)

	RunService.Heartbeat:Connect(function(dt)
		local character = Players.LocalPlayer.Character
		local hero = character and character:GetPivot().Position
		local camera = Workspace.CurrentCamera.CFrame.Position
		for _, entry in wild do
			stepWild(entry, dt, hero, camera)
		end
		for _, player in Players:GetPlayers() do
			stepCompanion(player, dt)
		end
	end)
end

return Wild
