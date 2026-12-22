if not game:IsLoaded() then
	game.Loaded:Wait()
end

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Data = require(ReplicatedStorage.Shared.Data)
local Pets = require(ReplicatedStorage.Shared.Pets)
local PetModel = require(ReplicatedStorage.Shared.PetModel)

local BattleEvent = ReplicatedStorage.BattleEvent
local ProfileEvent = ReplicatedStorage.ProfileEvent

local PANEL = Color3.fromRGB(26, 30, 48)
local BUTTON = Color3.fromRGB(58, 66, 100)
local GREEN = Color3.fromRGB(64, 156, 92)
local RED = Color3.fromRGB(180, 66, 66)
local WHITE = Color3.new(1, 1, 1)
local MUTED = Color3.fromRGB(170, 178, 205)

-- Кирпичики интерфейса

local function make(class: string, props, parent: Instance?): any
	local object = Instance.new(class) :: any
	for key, value in props do
		object[key] = value
	end
	if object:IsA("GuiObject") then
		object.BorderSizePixel = 0
	end
	object.Parent = parent
	return object
end

local function corner(parent, radius: number?)
	make("UICorner", { CornerRadius = UDim.new(0, radius or 10) }, parent)
end

local function text(props, maxSize: number, parent): TextLabel
	local label = make("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		TextColor3 = WHITE,
		TextScaled = true,
	}, nil)
	for key, value in props do
		label[key] = value
	end
	make("UITextSizeConstraint", { MaxTextSize = maxSize, MinTextSize = 8 }, label)
	label.Parent = parent
	return label
end

local function button(props, maxSize: number, parent, onClick: (() -> ())?): TextButton
	local result = make("TextButton", {
		BackgroundColor3 = BUTTON,
		Font = Enum.Font.GothamBold,
		TextColor3 = WHITE,
		TextScaled = true,
	}, nil)
	for key, value in props do
		result[key] = value
	end
	corner(result)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 5),
		PaddingRight = UDim.new(0, 5),
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 4),
	}, result)
	make("UITextSizeConstraint", { MaxTextSize = maxSize, MinTextSize = 8 }, result)
	if onClick then
		result.Activated:Connect(onClick)
	else
		result.Active = false
		result.AutoButtonColor = false
		result.BackgroundTransparency = 0.55
		result.TextTransparency = 0.45
	end
	result.Parent = parent
	return result
end

local function clear(frame)
	for _, child in frame:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

-- Чуть темнее, чтобы на кнопках читался белый текст.
local function familyColor(family: string): Color3
	return Color3.fromHex(Data.families[family].color):Lerp(Color3.new(), 0.25)
end

local gui = make("ScreenGui", {
	Name = "Game",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, Players.LocalPlayer:WaitForChild("PlayerGui"))

-- Коллекция и стартовый питомец

local profile = nil
local inBattle = false

local petsButton = button({
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -12, 0.35, 0),
	Size = UDim2.fromOffset(120, 46),
	Text = "Питомцы",
	Visible = false,
}, 18, gui, function() end)

local starterPanel: Frame? = nil
local refreshHud

local petsPanel = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.94, 0.94),
	BackgroundColor3 = PANEL,
	Visible = false,
	ZIndex = 5,
}, gui)
corner(petsPanel, 14)
local petsTitle = text({
	Position = UDim2.fromOffset(16, 8),
	Size = UDim2.new(1, -90, 0, 32),
	TextXAlignment = Enum.TextXAlignment.Left,
}, 18, petsPanel)
button({
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -8, 0, 6),
	Size = UDim2.fromOffset(44, 38),
	BackgroundColor3 = RED,
	Text = "X",
}, 20, petsPanel, function()
	petsPanel.Visible = false
	refreshHud()
end)
local petsList = make("ScrollingFrame", {
	Position = UDim2.fromOffset(10, 50),
	Size = UDim2.new(1, -20, 1, -60),
	BackgroundTransparency = 1,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollBarThickness = 6,
}, petsPanel)
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, petsList)

local function drawPet(pet, order: number)
	local species = Data.species[pet.species]
	local rarity = Data.rarities[pet.rarity]
	local stats = Pets.stats(pet)
	local inTeam = table.find(profile.team, pet.id) ~= nil

	local card = make("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, -10, 0, 98),
		BackgroundColor3 = Color3.fromRGB(38, 44, 68),
	}, petsList)
	corner(card)
	local stripe = make("Frame", {
		Size = UDim2.new(0, 8, 1, 0),
		BackgroundColor3 = familyColor(species.family),
	}, card)
	corner(stripe)
	text({
		Position = UDim2.fromOffset(18, 6),
		Size = UDim2.new(1, -170, 0, 22),
		Text = `{species.name}, ур. {pet.level}. {Data.families[species.family].name}, {rarity.name}`,
		TextColor3 = Color3.fromHex(rarity.color),
		TextXAlignment = Enum.TextXAlignment.Left,
	}, 16, card)
	local xp = if pet.level < Data.maxLevel then `, опыт {pet.xp}/{Pets.xpToNext(pet.level)}` else ""
	text({
		Position = UDim2.fromOffset(18, 28),
		Size = UDim2.new(1, -170, 0, 18),
		Text = `Здоровье {stats.health}, Сила {stats.power}, Скорость {stats.speed}{xp}`,
		TextColor3 = MUTED,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, 13, card)
	button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 8),
		Size = UDim2.fromOffset(136, 38),
		BackgroundColor3 = if inTeam then GREEN else BUTTON,
		Text = if inTeam then "В команде" else "Взять в команду",
	}, 14, card, function()
		ProfileEvent:FireServer("team", pet.id)
	end)

	local row = make("Frame", {
		Position = UDim2.fromOffset(18, 52),
		Size = UDim2.new(1, -26, 0, 40),
		BackgroundTransparency = 1,
	}, card)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0.01, 0),
	}, row)
	for index, ability in Data.abilities[species.family] do
		local chosen = table.find(pet.abilities, index) ~= nil
		local open = ability.level <= pet.level
		button(
			{
				LayoutOrder = index,
				Size = UDim2.fromScale(0.158, 1),
				BackgroundColor3 = if chosen then familyColor(species.family) else BUTTON,
				Text = if open then ability.name else `{ability.name}\nур. {ability.level}`,
			},
			13,
			row,
			if open
				then function()
					ProfileEvent:FireServer("ability", pet.id, index)
				end
				else nil
		)
	end
end

local function drawPets()
	petsTitle.Text = `Питомцы: {#profile.pets}. Команда {#profile.team} из {Data.teamSize}, способностей в бой до {Data.loadoutSize}`
	clear(petsList)
	for index, pet in profile.pets do
		drawPet(pet, if table.find(profile.team, pet.id) then index - 1000 else -index)
	end
end

-- Чат, список игроков и джойстик рисуются поверх окон, поэтому на это время прячем их.
function refreshHud()
	local free = not (inBattle or petsPanel.Visible or starterPanel)
	petsButton.Visible = free
	ProximityPromptService.Enabled = free
	GuiService.TouchControlsEnabled = free
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, free)
end

petsButton.Activated:Connect(function()
	petsPanel.Visible = true
	drawPets()
	refreshHud()
end)

local function drawStarter()
	local panel = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.9, 0.7),
		BackgroundColor3 = PANEL,
	}, gui)
	corner(panel, 14)
	text({
		Position = UDim2.fromScale(0.05, 0.06),
		Size = UDim2.fromScale(0.9, 0.16),
		Text = "Выберите первого питомца",
	}, 26, panel)
	local row = make("Frame", {
		Position = UDim2.fromScale(0.04, 0.28),
		Size = UDim2.fromScale(0.92, 0.64),
		BackgroundTransparency = 1,
	}, panel)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0.02, 0),
	}, row)
	for order, id in Data.speciesOrder do
		local species = Data.species[id]
		if species.starter then
			local family = Data.families[species.family]
			button({
				LayoutOrder = order,
				Size = UDim2.fromScale(0.235, 1),
				BackgroundColor3 = familyColor(species.family),
				Text = `{species.name}\n{family.name}\nсильнее стихии\n«{Data.families[family.beats].name}»`,
			}, 20, row, function()
				ProfileEvent:FireServer("starter", id)
			end)
		end
	end
	starterPanel = panel
end

ProfileEvent.OnClientEvent:Connect(function(newProfile, saves)
	profile = newProfile
	if #profile.pets == 0 then
		if not starterPanel then
			drawStarter()
			refreshHud()
		end
		return
	end
	if starterPanel then
		starterPanel:Destroy()
		starterPanel = nil
	end
	refreshHud()
	petsButton.Text = if saves then "Питомцы" else "Питомцы (без сохранения)"
	if petsPanel.Visible then
		drawPets()
	end
end)

-- Бой: арена стоит высоко в небе и видна только этому игроку

local ARENA = Vector3.new(0, 1500, 0)

local battleGui = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, gui)

local function fighterPanel(right: boolean)
	local x = if right then 1 else 0
	local frame = make("Frame", {
		AnchorPoint = Vector2.new(x, 0),
		Position = UDim2.new(x, if right then -12 else 12, 0, 8),
		Size = UDim2.new(0.38, 0, 0, 66),
		BackgroundColor3 = PANEL,
		BackgroundTransparency = 0.15,
	}, battleGui)
	corner(frame)
	local name = text({
		Position = UDim2.fromOffset(10, 4),
		Size = UDim2.new(1, -20, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Left,
	}, 15, frame)
	local back = make("Frame", {
		Position = UDim2.fromOffset(10, 26),
		Size = UDim2.new(1, -20, 0, 16),
		BackgroundColor3 = Color3.fromRGB(60, 40, 50),
	}, frame)
	corner(back, 6)
	local fill = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = GREEN }, back)
	corner(fill, 6)
	local health = text({ Size = UDim2.fromScale(1, 1), ZIndex = 2 }, 13, back)
	local effects = text({
		Position = UDim2.fromOffset(10, 44),
		Size = UDim2.new(1, -20, 0, 18),
		TextColor3 = Color3.fromRGB(255, 214, 130),
		TextXAlignment = Enum.TextXAlignment.Left,
	}, 12, frame)
	return { name = name, fill = fill, health = health, effects = effects }
end

local panels = { fighterPanel(false), fighterPanel(true) }
local timerLabel = text({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 10),
	Size = UDim2.new(0.16, 0, 0, 40),
	TextStrokeTransparency = 0.4,
}, 30, battleGui)
local message = text({
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -86),
	Size = UDim2.new(0.8, 0, 0, 30),
	TextStrokeTransparency = 0.3,
}, 20, battleGui)
local actions = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -10),
	Size = UDim2.new(0.97, 0, 0, 68),
	BackgroundTransparency = 1,
}, battleGui)
make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0.01, 0),
}, actions)

local arena: Folder? = nil
local shown = {} -- [сторона] = { index, model }
local state = nil
local busy = false

local function petPosition(side: number): CFrame
	local x = if side == 1 then -8 else 8
	local position = ARENA + Vector3.new(x, PetModel.standHeight, 0)
	-- повёрнуты друг к другу и немного к камере
	return CFrame.lookAt(position, ARENA + Vector3.new(0, PetModel.standHeight, 4))
end

local function showPet(side: number, index: number, health: number)
	local pet = state.sides[side].pets[index]
	if not shown[side] or shown[side].index ~= index then
		if shown[side] then
			shown[side].model:Destroy()
		end
		local model = PetModel.build(pet.species)
		model:PivotTo(petPosition(side))
		model.Parent = arena
		shown[side] = { index = index, model = model }
	end
	if health <= 0 then
		shown[side].model:PivotTo(petPosition(side) * CFrame.new(0, -0.6, 0) * CFrame.Angles(0, 0, math.rad(90)))
	end
	local panel = panels[side]
	panel.name.Text = `{pet.name}, ур. {pet.level}, {Data.families[pet.family].name}`
	panel.name.TextColor3 = Color3.fromHex(Data.rarities[pet.rarity].color)
	panel.health.Text = `{health}/{pet.maxHealth}`
	TweenService:Create(panel.fill, TweenInfo.new(0.3), { Size = UDim2.fromScale(health / pet.maxHealth, 1) }):Play()
end

local function lunge(side: number)
	local model = shown[side].model
	local home, target = petPosition(side), petPosition(3 - side)
	for _, amount in { 0.15, 0.35, 0.5, 0.35, 0.15, 0 } do
		model:PivotTo(home + (target.Position - home.Position) * amount)
		task.wait(0.04)
	end
end

local function enterBattle()
	inBattle = true
	petsPanel.Visible = false
	battleGui.Visible = true
	refreshHud()

	arena = make("Folder", { Name = "Arena" }, Workspace)
	make("Part", {
		Anchored = true,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2, 34, 34),
		CFrame = CFrame.new(ARENA - Vector3.yAxis) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(122, 170, 104),
		Material = Enum.Material.Grass,
	}, arena)
	local camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(ARENA + Vector3.new(0, 7, 21), ARENA + Vector3.new(0, 2, 0))
end

local function leaveBattle()
	inBattle = false
	battleGui.Visible = false
	refreshHud()
	if arena then
		arena:Destroy()
		arena = nil
	end
	table.clear(shown)
	Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
end

local function send(kind: string, index: number?)
	clear(actions)
	timerLabel.Text = ""
	BattleEvent:FireServer(state.turn, kind, index)
end

local function hint(ability, family: string, foeFamily: string): string
	if not ability.power then
		return if ability.heal then "лечение" else Data.effects[ability.effect].name
	end
	local mul = Data.familyMultiplier(family, foeFamily)
	return if mul > 1 then "сильно ▲" elseif mul < 1 then "слабо ▼" else "обычно"
end

local function drawSwitch()
	clear(actions)
	for index, pet in state.sides[1].pets do
		local usable = index ~= state.sides[1].active and pet.health > 0
		button(
			{
				LayoutOrder = index,
				Size = UDim2.fromScale(0.24, 1),
				BackgroundColor3 = familyColor(pet.family),
				Text = `{pet.name}, ур. {pet.level}\n{pet.health}/{pet.maxHealth}`,
			},
			16,
			actions,
			if usable
				then function()
					send("switch", index)
				end
				else nil
		)
	end
end

local function drawActions()
	if state.mustReplace then
		message.Text = "Питомец повержен. Кого отправить в бой?"
		drawSwitch()
		return
	end
	clear(actions)
	message.Text = "Ваш ход"
	local pet = state.sides[1].pets[state.sides[1].active]
	local foe = state.sides[2].pets[state.sides[2].active]
	for slot, index in pet.abilities do
		local ability = Data.abilities[pet.family][index]
		local left = pet.cooldowns[slot]
		button(
			{
				LayoutOrder = slot,
				Size = UDim2.fromScale(0.2, 1),
				BackgroundColor3 = familyColor(pet.family),
				Text = `{ability.name}\n{if left > 0 then `через {left}` else hint(ability, pet.family, foe.family)}`,
			},
			17,
			actions,
			if left == 0
				then function()
					send("ability", slot)
				end
				else nil
		)
	end
	local canSwitch = false
	for index, other in state.sides[1].pets do
		canSwitch = canSwitch or (index ~= state.sides[1].active and other.health > 0)
	end
	button(
		{ LayoutOrder = 4, Size = UDim2.fromScale(0.11, 1), Text = "Сменить" },
		15,
		actions,
		if canSwitch
			then function()
				drawSwitch()
				button({ LayoutOrder = 9, Size = UDim2.fromScale(0.14, 1), Text = "Назад" }, 16, actions, drawActions)
			end
			else nil
	)
	button(
		{
			LayoutOrder = 5,
			Size = UDim2.fromScale(0.11, 1),
			BackgroundColor3 = GREEN,
			Text = `Ловушка\n{math.floor(state.trapChance * 100)}%`,
		},
		15,
		actions,
		if state.trapChance > 0
			then function()
				send("trap")
			end
			else nil
	)
	button({ LayoutOrder = 6, Size = UDim2.fromScale(0.11, 1), BackgroundColor3 = RED, Text = "Уйти" }, 15, actions, function()
		send("flee")
	end)
end

local function drawResult(lines: { string })
	message.Text = ""
	local panel = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.6, 0, 0, 90 + 26 * #lines),
		BackgroundColor3 = PANEL,
		ZIndex = 4,
	}, battleGui)
	corner(panel, 14)
	for index, line in lines do
		text({
			Position = UDim2.new(0, 12, 0, 12 + (index - 1) * 26),
			Size = UDim2.new(1, -24, 0, 24),
			Text = line,
			TextColor3 = if index == 1 then Color3.fromRGB(255, 214, 90) else WHITE,
		}, if index == 1 then 22 else 17, panel)
	end
	button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.fromOffset(150, 44),
		BackgroundColor3 = GREEN,
		Text = "Дальше",
	}, 18, panel, function()
		panel:Destroy()
		leaveBattle()
	end)
end

local function drawEffects()
	for side = 1, 2 do
		local pet = state.sides[side].pets[state.sides[side].active]
		local names = {}
		for key in pet.effects do
			table.insert(names, Data.effects[key].name)
		end
		table.sort(names)
		panels[side].effects.Text = table.concat(names, ", ")
	end
end

BattleEvent.OnClientEvent:Connect(function(newState)
	while busy do
		task.wait()
	end
	busy = true
	state = newState
	clear(actions)
	timerLabel.Text = ""
	if not inBattle then
		enterBattle()
	end
	for _, event in state.events do
		local started = os.clock()
		message.Text = event.text
		if event.actor then
			lunge(event.actor)
		end
		for side = 1, 2 do
			showPet(side, event.active[side], event.health[side])
		end
		task.wait(state.eventSeconds - (os.clock() - started))
	end
	for side = 1, 2 do
		local active = state.sides[side].active
		showPet(side, active, state.sides[side].pets[active].health)
	end
	drawEffects()
	busy = false

	if state.result then
		drawResult(state.result)
		return
	end
	drawActions()
	local turn = state.turn
	for left = state.seconds, 1, -1 do
		if state.turn ~= turn or timerLabel.Text == "" and left < state.seconds then
			return
		end
		timerLabel.Text = tostring(left)
		task.wait(1)
	end
end)
