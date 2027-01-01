-- Острова, преграды, порталы и дикие существа. Карта собирается кодом при запуске сервера.
-- Сервер ставит только невидимые преграды и точки, красивую часть рисует клиент по той же раскладке.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Data = require(ReplicatedStorage.Shared.Data)
local Land = require(ReplicatedStorage.Shared.Land)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Season = require(ReplicatedStorage.Shared.Season)

local VOXEL = 4
local BOTTOM, TOP = -28, 48 -- у острова может быть своя вершина: island.top
local CHUNK = 32 -- столбцов рельефа за один раз
local FIGHT_REACH = 60 -- клиент водит существ вокруг их места, поэтому проверяем с запасом
local RARE_SECONDS = { stay = { 150, 240 }, away = { 60, 150 } }

local World = {}
local shines = 0 -- сколько раз кто-нибудь начинал сиять, это число и есть номер сияния

local function invisible(name: string, size: Vector3, cframe: CFrame, collide: boolean): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Anchored = true
	part.Transparency = 1
	part.CanCollide = collide
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = Workspace
	return part
end

local function buildIsland(island)
	local wide = island.wide or math.ceil(island.radius * 1.3 / VOXEL) * VOXEL
	local long = island.long or wide
	local ground = Land.ground or Land.height -- у большого острова из проб есть мост: под ним земля ниже
	local layers = ((island.top or TOP) - BOTTOM) / VOXEL
	local sea = (Enum.Material :: any)[island.sea or "Water"]
	local columns, rows = 2 * wide / VOXEL, 2 * long / VOXEL
	for start = 0, columns - 1, CHUNK do
		local width = math.min(CHUNK, columns - start)
		local corner = Vector3.new(island.x - wide + start * VOXEL, BOTTOM, island.z - long)
		local materials, occupancy = table.create(width), table.create(width)
		for x = 1, width do
			materials[x], occupancy[x] = table.create(layers), table.create(layers)
			for y = 1, layers do
				materials[x][y], occupancy[x][y] = table.create(rows), table.create(rows)
			end
			for z = 1, rows do
				local px, pz = corner.X + (x - 0.5) * VOXEL, corner.Z + (z - 0.5) * VOXEL
				local height, surface = ground(px, pz), (Enum.Material :: any)[Land.material(px, pz)]
				local level = if Land.level then Land.level(px, pz) else Land.water
				for y = 1, layers do
					local floor = BOTTOM + (y - 1) * VOXEL
					local solid = math.clamp((height - floor) / VOXEL, 0, 1)
					local water = math.clamp((level - floor) / VOXEL, 0, 1)
					if solid > 0 then
						materials[x][y][z], occupancy[x][y][z] = surface, solid
					elseif water > 0 then
						materials[x][y][z], occupancy[x][y][z] = sea, water
					else
						materials[x][y][z], occupancy[x][y][z] = Enum.Material.Air, 0
					end
				end
			end
		end
		Workspace.Terrain:WriteVoxels(
			Region3.new(corner, corner + Vector3.new(width * VOXEL, layers * VOXEL, rows * VOXEL)),
			VOXEL,
			materials,
			occupancy
		)
		task.wait()
	end
end

-- only: построить один остров, так делают пробы из trials/
function World.land(only: string?)
	local terrain = Workspace.Terrain
	local colors = {
		Grass = Color3.fromRGB(104, 158, 74),
		LeafyGrass = Color3.fromRGB(82, 138, 66),
		Ground = Color3.fromRGB(146, 112, 78),
		Sand = Color3.fromRGB(222, 204, 158),
		Rock = Color3.fromRGB(122, 122, 130),
		Cobblestone = Color3.fromRGB(168, 162, 154),
		Sandstone = Color3.fromRGB(198, 146, 98),
		Limestone = Color3.fromRGB(222, 208, 180),
		Mud = Color3.fromRGB(84, 72, 56),
		Basalt = Color3.fromRGB(62, 54, 60),
		Slate = Color3.fromRGB(94, 80, 80),
		Asphalt = Color3.fromRGB(134, 108, 94),
		CrackedLava = Color3.fromRGB(255, 110, 36),
		Snow = Color3.fromRGB(244, 247, 255),
		Ice = Color3.fromRGB(150, 206, 250),
		Pavement = Color3.fromRGB(232, 220, 196),
	}
	for name, color in colors do
		terrain:SetMaterialColor((Enum.Material :: any)[name], color)
	end
	terrain.WaterColor = Color3.fromRGB(48, 132, 176)
	terrain.WaterTransparency = 0.6
	terrain.WaterWaveSize = 0.12
	for id, island in Land.islands do
		if only and id ~= only then
			continue
		end
		-- море вокруг острова до самого горизонта
		terrain:FillBlock(
			CFrame.new(island.x, (BOTTOM + Land.water) / 2, island.z),
			Vector3.new(1200, Land.water - BOTTOM, if (island :: any).long then 1700 else 1200),
			(Enum.Material :: any)[(island :: any).sea or "Water"]
		)
	end
	if only then
		buildIsland(Land.islands[only])
		return
	end
	buildIsland(Land.islands.Square) -- сначала площадь: игроки уже могли появиться
	for id, island in Land.islands do
		if id ~= "Square" then
			buildIsland(island)
		end
	end
end

-- only: преграды одного острова, так делают пробы из trials/
function World.obstacles(only: string?)
	for _, prop in Layout.props do
		if prop.own or (only and prop.island ~= only) or not Layout.stands(prop, Workspace:GetAttribute("Event")) then
			continue
		end
		local base = CFrame.new(prop.x, prop.y, prop.z) * CFrame.Angles(0, prop.yaw, 0)
		for _, solid in Layout.solid[prop.kind] or {} do
			local size = Vector3.new(solid[1], solid[2], solid[3]) * prop.scale
			local cframe = base * CFrame.new(Vector3.new(solid[4], solid[5], solid[6]) * prop.scale)
			if solid[7] then
				local part = invisible(
					prop.kind,
					Vector3.new(size.Y, size.X, size.Z),
					cframe * CFrame.Angles(0, 0, math.rad(90)),
					true
				)
				part.Shape = Enum.PartType.Cylinder
			else
				invisible(prop.kind, size, cframe, true)
			end
		end
	end
end

local function promptOn(part: BasePart, action: string, object: string, reach: number): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.MaxActivationDistance = reach
	prompt.RequiresLineOfSight = false
	prompt.HoldDuration = 0
	prompt.Style = Enum.ProximityPromptStyle.Custom -- рисует client/Prompts.luau
	prompt.Parent = part
	return prompt
end

function World.teleport(player: Player, id: string)
	local island = Land.islands[id]
	local character = player.Character
	if not island or not character then
		return
	end
	local x, z = island.x + island.arrival[1], island.z + island.arrival[2]
	local spread = Vector3.new(math.random(-4, 4), 0, math.random(-3, 3))
	local at = Vector3.new(x, Land.height(x, z) + 4, z) + spread
	character:PivotTo(CFrame.lookAt(at, Vector3.new(island.x, at.Y, island.z)))
end

-- «Вызвать на дуэль» и «Обменяться» над каждым игроком. Свои надписи клиент прячет сам.
function World.challenge(player: Player, onChallenge: (Player, string) -> ())
	local function mark(character: Model)
		local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
		if not root then
			return
		end
		local function add(kind: string, action: string, key: Enum.KeyCode, pad: Enum.KeyCode, shift: number)
			local prompt = promptOn(root, action, player.DisplayName, 10)
			prompt.Name = kind
			prompt:SetAttribute("Owner", player.UserId)
			prompt.KeyboardKeyCode = key
			prompt.GamepadKeyCode = pad
			prompt.UIOffset = Vector2.new(0, shift)
			prompt.HoldDuration = 0.4
			prompt.Triggered:Connect(function(from)
				onChallenge(from, kind)
			end)
			CollectionService:AddTag(prompt, "PlayerPrompt")
		end
		add("Duel", "Вызвать на дуэль", Enum.KeyCode.F, Enum.KeyCode.ButtonX, 0)
		add("Trade", "Обменяться", Enum.KeyCode.R, Enum.KeyCode.ButtonY, 80)
	end
	player.CharacterAdded:Connect(mark)
	if player.Character then
		mark(player.Character)
	end
end

local function whichIsland(position: Vector3): string?
	for id, island in Land.islands do
		if (Vector3.new(position.X, 0, position.Z) - Vector3.new(island.x, 0, island.z)).Magnitude < island.radius * 1.35 then
			return id
		end
	end
	return nil
end

-- Раз в несколько минут одно существо локации начинает сиять: номер сияния стоит на его точке.
local function shineOn(parts: { Part })
	while true do
		task.wait(math.random(table.unpack(Data.shine.away)))
		local part = parts[math.random(#parts)]
		shines += 1
		part:SetAttribute("Shiny", shines)
		task.wait(Data.shine.stay)
		part:SetAttribute("Shiny", nil)
	end
end

-- Босс перед чёрными вратами. ends: время сервера, когда он уйдёт. Возвращает точку: в Left пишут остаток здоровья.
function World.boss(species: string, ends: number, onFight: (Player) -> ()): Part
	local lair = Layout.lair
	local part = invisible("Boss", Vector3.one, CFrame.new(lair.x, lair.y + 3, lair.z), false)
	part:SetAttribute("Species", species)
	part:SetAttribute("Ends", ends)
	part:SetAttribute("Left", 1)
	promptOn(part, "Сразиться вместе со всеми", `Босс: {Data.species[species].name}`, 26).Triggered:Connect(onFight)
	CollectionService:AddTag(part, "Boss") -- самого босса показывает клиент
	return part
end

-- handlers: fight(player, spawn, номер сияния), portal(player, portal), mentor(player), tower(player)
function World.build(handlers)
	local square = Land.islands.Square
	local spawnAt = Vector3.new(square.arrival[1], Land.height(square.arrival[1], square.arrival[2]) + 0.1, square.arrival[2])
	local pad = Instance.new("SpawnLocation")
	pad.Anchored = true
	pad.Size = Vector3.new(12, 0.4, 8)
	pad.CFrame = CFrame.lookAt(spawnAt, spawnAt - Vector3.zAxis)
	pad.Transparency = 1
	pad.Neutral = true
	pad.Duration = 0
	pad.Parent = Workspace -- раньше рельефа: на ней можно стоять, пока острова строятся

	-- shortcut: украшения ставим при запуске сервера, в уже идущей игре они не появятся и не исчезнут
	local event = Season.now(os.time())
	Workspace:SetAttribute("Event", event and event.id)

	World.land()
	World.obstacles()

	if event then
		local guest = Layout.guest
		local part = invisible("Guest", Vector3.one, CFrame.new(guest.x, guest.y + 3, guest.z), false)
		part:SetAttribute("Species", event.species)
		promptOn(part, "Узнать о празднике", Data.species[event.species].name, 12)
		CollectionService:AddTag(part, "Guest") -- существо и рассказ о празднике показывает клиент
	end

	for _, altar in Layout.altars do
		local part = invisible("Altar", Vector3.one, CFrame.new(altar.x, altar.y + 2, altar.z), false)
		part:SetAttribute("Species", altar.species)
		promptOn(part, "Осмотреть", Data.species[altar.species].name, 13)
		CollectionService:AddTag(part, "Altar") -- выбор показывает клиент
	end

	local mentor = Layout.mentor
	local mentorPart = invisible("Mentor", Vector3.one, CFrame.new(mentor.x, mentor.y + 3, mentor.z), false)
	promptOn(mentorPart, "Поговорить", "Наставник Альдер", 12).Triggered:Connect(handlers.mentor)

	local stall = Layout.stall
	local counter = CFrame.new(stall.x, stall.y + 3, stall.z) * CFrame.Angles(0, stall.yaw, 0) * CFrame.new(0, 0, -2.6)
	local shop = invisible("Shop", Vector3.one, counter, false)
	promptOn(shop, "Посмотреть товары", "Торговец Мирза", 12)
	CollectionService:AddTag(shop, "Shop") -- окно показывает клиент

	local tower = Layout.tower
	local door = CFrame.new(tower.x, tower.y + 4, tower.z) * CFrame.Angles(0, tower.yaw, 0) * CFrame.new(0, 0, -10)
	promptOn(invisible("Tower", Vector3.one, door, false), "Бросить вызов", "Башня испытаний", 13).Triggered:Connect(handlers.tower)

	for _, portal in Layout.portals do
		local gate = invisible(
			"Portal",
			Vector3.new(8, 9, 2),
			CFrame.new(portal.x, portal.y + 6, portal.z) * CFrame.Angles(0, portal.yaw, 0),
			false
		)
		gate.CanTouch = true
		local busy = {}
		gate.Touched:Connect(function(hit)
			local player = Players:GetPlayerFromCharacter(hit.Parent)
			if player and not busy[player] then
				busy[player] = true
				handlers.portal(player, portal)
				task.wait(1.5)
				busy[player] = nil
			end
		end)
	end

	local common = {} -- [локация] = обычные существа
	for _, spawn in Layout.spawns do
		local part = invisible("Wild", Vector3.one, CFrame.new(spawn.x, spawn.y + 2, spawn.z), false)
		part.Parent = nil
		part:SetAttribute("Species", spawn.species)
		part:SetAttribute("Level", spawn.level)
		part:SetAttribute("Guardian", spawn.guardian == true)
		part:SetAttribute("Rare", spawn.rare == true)
		local prompt =
			promptOn(part, "Сразиться", `{Data.species[spawn.species].name}, ур. {spawn.level}`, if spawn.guardian then 18 else 13)
		prompt.Triggered:Connect(function(player)
			local character = player.Character
			if character and (character:GetPivot().Position - Vector3.new(spawn.x, spawn.y, spawn.z)).Magnitude < FIGHT_REACH then
				handlers.fight(player, spawn, part:GetAttribute("Shiny"))
			end
		end)
		CollectionService:AddTag(part, "Wild")
		if spawn.rare then
			task.spawn(function()
				while true do
					task.wait(math.random(table.unpack(RARE_SECONDS.away)))
					part.Parent = Workspace
					task.wait(math.random(table.unpack(RARE_SECONDS.stay)))
					part.Parent = nil
				end
			end)
		else
			part.Parent = Workspace
			if not spawn.guardian then
				common[spawn.location] = common[spawn.location] or {}
				table.insert(common[spawn.location], part)
			end
		end
	end
	for _, parts in common do
		task.spawn(shineOn, parts)
	end

	-- кто уплыл в море, наступил в лаву или упал в облака, возвращается к порталу своего острова
	task.spawn(function()
		local last = {}
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				local character = player.Character
				local position = character and character:GetPivot().Position
				local id = position and whichIsland(position)
				if id then
					last[player.UserId] = id
				end
				local burned = position
					and id
					and position.Y < math.max(Land.height(position.X, position.Z), Land.water) + 4
					and Land.burns(id, position.X, position.Z)
				if position and (not id or burned or position.Y < BOTTOM + 6) then
					World.teleport(player, last[player.UserId] or "Square")
				end
			end
		end
	end)
end

return World
