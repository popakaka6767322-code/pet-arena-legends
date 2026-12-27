if not game:IsLoaded() then
	game.Loaded:Wait()
end

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Data = require(ReplicatedStorage.Shared.Data)
local Daily = require(ReplicatedStorage.Shared.Daily)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Match = require(ReplicatedStorage.Shared.Match)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Season = require(ReplicatedStorage.Shared.Season)
local Board = require(script.Board)
local Creature = require(script.Creature)
local Exchange = require(script.Exchange)
local Fight = require(script.Fight)
local Market = require(script.Market)
local Music = require(script.Music)
local Prompts = require(script.Prompts)
local Scenery = require(script.Scenery)
local Tome = require(script.Tome)
local Ui = require(script.Ui)
local Wild = require(script.Wild)

local ProfileEvent = ReplicatedStorage.ProfileEvent
local TradeEvent = ReplicatedStorage.TradeEvent

local profile: any = nil
local window: Frame? = nil -- открытое окно: коллекция, алтарь, магазин, обмен
local invite: Frame? = nil -- вызов на дуэль или обмен
local refreshHud

-- Цель и короткие сообщения

local goal, goalText = Ui.plate({
	Position = UDim2.new(0.21, 0, 0, 8),
	Size = UDim2.new(0.58, -120, 0, 40),
	Visible = false,
}, 15, Ui.gui, "scroll")
goalText.TextColor3 = Ui.gold

local badge, badgeText = Ui.plate({ -- босс на площади: видно, пока видна цель
	Position = UDim2.new(0, 0, 1, 6),
	Size = UDim2.new(1, 0, 0, 34),
	Visible = false,
}, 14, goal, "skull")
Ui.border(badge, Color3.fromRGB(255, 84, 70))

local purse, purseText = Ui.plate({
	Position = UDim2.new(0.79, -112, 0, 8),
	Size = UDim2.fromOffset(112, 40),
	Visible = false,
}, 17, Ui.gui, "coin")

local musicButton = Ui.click({
	Position = UDim2.new(0.79, -48, 0, 54),
	Size = UDim2.fromOffset(48, 44),
	Text = "Музыка",
	Visible = false,
}, 12, Ui.gui, function()
	ProfileEvent:FireServer("quiet", not profile.quiet)
end, { icon = "horn", alone = true })
local silence = Ui.icon("cross", { -- перечёркивает рог, когда музыка выключена
	AnchorPoint = Vector2.one / 2,
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(30, 30),
	ImageColor3 = Color3.fromRGB(255, 96, 80),
	Visible = false,
	ZIndex = 2,
}, musicButton)

local toast, toastText = Ui.plate({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 54),
	Size = UDim2.new(0.7, 0, 0, 46),
	Visible = false,
	ZIndex = 8,
}, 17, Ui.gui)
Ui.border(toast)

local toasts = 0
local function say(text: string)
	toasts += 1
	local mine = toasts
	toastText.Text = text
	toast.Visible = true
	task.delay(4.5, function()
		if toasts == mine then
			toast.Visible = false
		end
	end)
end

-- Золотой знак «!» там, куда игроку сейчас идти.
local marks = Ui.make("Folder", { Name = "Marks" }, Workspace)
local function mark(place, height: number)
	local part = Ui.make("Part", {
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		Transparency = 1,
		Size = Vector3.one,
		CFrame = CFrame.new(place.x, place.y + height, place.z),
	}, marks)
	local sign = Ui.make("BillboardGui", {
		Size = UDim2.fromScale(3.2, 3.2),
		AlwaysOnTop = true,
		MaxDistance = 400, -- с других островов не видно
		DistanceUpperLimit = 35, -- дальше знак уже не мельчает
	}, part)
	Ui.outline(Ui.text({ Size = UDim2.fromScale(1, 1), Text = "!", TextColor3 = Ui.gold }, 100, sign), 3)
end

local function refreshGoal()
	marks:ClearAllChildren()
	if #profile.pets == 0 then
		goalText.Text = "Подойдите к алтарю и выберите первого бойца"
		for _, altar in Layout.altars do
			mark(altar, 10)
		end
		return
	elseif not profile.tutorial then
		goalText.Text = "Поговорите с наставником у фонтана"
		mark(Layout.mentor, 9)
		return
	end
	for _, location in Data.locations do
		if not profile.guardians[location.id] then
			local best = 0
			for _, id in profile.team do
				best = math.max(best, Pets.find(profile, id).level)
			end
			local guardian = location.guardian
			goalText.Text = if best < guardian.level - 3
				then `{location.name}: сражайтесь и ловите, растите отряд до уровня {guardian.level - 2}`
				else `{location.name}: победите хранителя. {Data.species[guardian.species].name}, ур. {guardian.level}`
			for _, portal in Layout.portals do
				if portal.from == "Square" and portal.to == location.id then
					mark(portal, 19)
				end
			end
			return
		end
	end
	goalText.Text = `Все хранители повержены! Башня испытаний ждёт, пройдено этажей: {profile.tower}`
end

-- Окна

local function closeWindow()
	if window then
		window:Destroy()
		window = nil
	end
	refreshHud()
end

-- Пустое место на весь экран над затемнённым миром. slowly: мир темнеет не сразу.
local function openBack(slowly: boolean?): Frame
	if window then
		window:Destroy()
	end
	toast.Visible = false
	local back = Ui.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5 }, Ui.gui)
	window = back
	local dark = Ui.make("Frame", { -- мир позади темнеет до самых краёв экрана и не ловит нажатия
		Position = UDim2.fromScale(-1, -1),
		Size = UDim2.fromScale(3, 3),
		BackgroundColor3 = Color3.fromRGB(8, 7, 16),
		BackgroundTransparency = if slowly then 1 else 0.45,
		Active = true,
	}, back)
	if slowly then
		TweenService:Create(dark, TweenInfo.new(0.8), { BackgroundTransparency = 0.4 }):Play()
	end
	refreshHud()
	return back
end

-- Возвращает место под содержимое и надпись заголовка.
local function openWindow(size: UDim2, words: string, icon: string, onClose: (() -> ())?): (Frame, TextLabel)
	local back = openBack()
	local page, head = Ui.window(size, back, words, icon)
	Ui.click({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -20, 0, 12),
		Size = UDim2.fromOffset(48, 37),
		BackgroundColor3 = Ui.red,
		Text = "X",
	}, 18, page.Parent, onClose or closeWindow, { icon = "cross", alone = true })
	return page, head :: TextLabel
end

-- Алтарь: рассказ о существе и выбор первого бойца

-- onClick: что делает кнопка внизу, без него она не нажимается
local function openSpecies(species: string, caption: string, onClick: (() -> ())?)
	local data = Data.species[species]
	local family = Data.families[data.family]
	local page, head = openWindow(UDim2.fromScale(0.94, 0.96), data.name, data.family)
	head.TextColor3 = Color3.fromHex(family.color):Lerp(Ui.white, 0.3)
	local niche = Ui.niche(data.family, { Size = UDim2.fromScale(0.36, 1) }, page)
	Ui.portrait(species, { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8) }, niche)
	Ui.text({
		Position = UDim2.fromScale(0.385, 0),
		Size = UDim2.fromScale(0.6, 0.17),
		Text = `Стихия: {family.name}, сильнее стихии «{Data.families[family.beats].name}». {data.about}`,
		TextColor3 = Ui.muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
	}, 16, page)
	for index, ability in data.abilities do
		local y, color = 0.185 + (index - 1) * 0.1, if index == 6 then Ui.gold else Ui.white
		if index % 2 == 1 then -- светлее через строку, чтобы глаз не сбивался
			local stripe = Ui.make("Frame", {
				Position = UDim2.fromScale(0.375, y),
				Size = UDim2.fromScale(0.625, 0.098),
				BackgroundColor3 = Ui.white,
				BackgroundTransparency = 0.94,
			}, page)
			Ui.corner(stripe, 4)
		end
		for _, part in
			{
				{ 0.385, 0.06, `ур. {ability.level}`, Ui.muted, 13 },
				{ 0.452, 0.215, ability.name, color, 13 },
				{ 0.675, 0.32, Ui.describe(ability), Ui.white, 13 },
			}
		do
			Ui.text({
				Position = UDim2.fromScale(part[1], y + 0.004),
				Size = UDim2.fromScale(part[2], 0.09),
				Text = part[3],
				TextColor3 = part[4],
				TextXAlignment = Enum.TextXAlignment.Left,
			}, part[5], page)
		end
	end
	Ui.click({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0.38, 1),
		Size = UDim2.new(0.62, 0, 0.19, 0),
		BackgroundColor3 = Ui.green,
		Text = caption,
	}, 20, page, onClick)
end

local function openAltar(species: string)
	if profile and #profile.pets == 0 then
		openSpecies(species, "Призвать", function()
			ProfileEvent:FireServer("starter", species)
			closeWindow()
			say(`{Data.species[species].name} теперь с вами!`)
		end)
	else
		openSpecies(species, "Первый боец уже выбран")
	end
end

local function watchAltar(part: Instance)
	(part:WaitForChild("ProximityPrompt") :: ProximityPrompt).Triggered:Connect(function()
		openAltar(part:GetAttribute("Species") :: string)
	end)
end

-- Коллекция

-- Праздник: гость на площади и строка в заданиях показывают, сколько побед уже есть

local function openGuest()
	local event = Season.now(Workspace:GetServerTimeNow())
	if not event or not profile then
		say("Праздник закончился. До встречи в следующем году!")
		return
	end
	local season = profile.season
	openSpecies(
		event.species,
		if season and season.given
			then "Уже ваш боец"
			else `Победы: {if season then season.wins else 0} из {event.need}. Праздник до {event.last}`,
		closeWindow
	)
end

local function watchGuest(part: Instance)
	(part:WaitForChild("ProximityPrompt") :: ProximityPrompt).Triggered:Connect(openGuest)
end

local FAMILIES = { "Fire", "Water", "Air", "Earth", "Light", "Shadow" }
local list: ScrollingFrame? = nil
local title: TextLabel? = nil
local chips: Frame? = nil
local filter: { family: string?, rarity: number? } = {} -- что показывать в коллекции, пусто: всё

local openPets
local waking = nil -- существо, пробуждения которого ждём от сервера

-- Окно пробуждения: каким существо станет, что получит и сколько это стоит.
local function openAwakening(pet)
	local species, stage = Data.species[pet.species], (pet.stage or 0) + 1
	local item, best = Data.awakenings[stage], species.abilities[6]
	local after = table.clone(pet)
	after.stage = stage
	local now, later = Pets.stats(pet), Pets.stats(after)
	local words = `{species.name}: пробуждение {stage} из {#Data.awakenings}`
	local page = openWindow(UDim2.fromScale(0.94, 0.96), words, species.family, openPets)
	for index, step in { pet.stage or 0, stage } do
		local niche = Ui.niche(species.family, { Position = UDim2.fromScale((index - 1) * 0.57, 0), Size = UDim2.fromScale(0.43, 0.48) }, page)
		Ui.portrait(
			pet.species,
			{ Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8) },
			niche,
			Pets.look(pet),
			if step > 0 then step else nil
		)
		if index == 2 then
			Ui.border(niche)
		end
	end
	Ui.icon("arrow", { AnchorPoint = Vector2.one / 2, Position = UDim2.fromScale(0.5, 0.24), Size = UDim2.new(0.12, 0, 0.3, 0) }, page)
	local lines = {
		`Здоровье {now.health}, станет {later.health}. Сила {now.power}, станет {later.power}`,
		if item.best > 1
			then `Особая способность «{best.name}» сильнее на {math.round(item.best * 100 - 100)}%`
			elseif Pets.open(pet, 6) then `Особая способность «{best.name}» уже открыта`
			else `Особая способность «{best.name}» откроется сразу, а не на {best.level} уровне`,
	}
	for index, line in { lines[1], lines[2], "Существо станет крупнее, ярче и обрастёт кристаллами своей стихии" } do
		Ui.text({
			Position = UDim2.fromScale(0, 0.4 + index * 0.1),
			Size = UDim2.fromScale(1, 0.09),
			Text = line,
			TextColor3 = if index == 3 then Ui.muted else Ui.white,
		}, 17, page)
	end
	local ripe, rich = pet.level >= item.level, profile.coins >= item.price
	Ui.click({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromScale(0.62, 0.19),
		BackgroundColor3 = Ui.green,
		Text = if not ripe
			then `Нужен {item.level} уровень, сейчас {pet.level}`
			elseif not rich then `Нужно {item.price} монет, у вас {profile.coins}`
			else `Пробудить за {item.price} монет`,
	}, 20, page, if ripe and rich
		then function()
			local gift = if item.best > 1
				then lines[2]
				elseif Pets.open(pet, 6) then "Кристаллы стихии проросли сквозь тело"
				else `Способность «{best.name}» открыта: выберите её в окне «Существа»`
			waking = { pet = pet, lines = { "Пробуждение!", lines[1], gift } }
			ProfileEvent:FireServer("awaken", pet.id)
		end
		else nil, { icon = if ripe then "coin" else "lock" })
end

local function drawPet(pet, order: number, parent)
	local species = Data.species[pet.species]
	local rarity = Data.rarities[pet.rarity]
	local stats = Pets.stats(pet)
	local inTeam = table.find(profile.team, pet.id) ~= nil

	local card = Ui.make("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, -10, 0, 116),
	}, parent)
	Ui.skin(card, "card")
	if inTeam then
		Ui.border(card, Ui.good)
	end
	local next = Data.awakenings[(pet.stage or 0) + 1]
	local room = if next then -379 else -284 -- место справа под кнопки
	if next then
		Ui.click({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -175, 0, 9),
			Size = UDim2.fromOffset(90, 42),
			BackgroundColor3 = if pet.level >= next.level then Ui.bronze else Ui.button,
			Text = "Пробудить",
		}, 13, card, function()
			openAwakening(pet)
		end)
	end
	local niche = Ui.niche(species.family, { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(92, 100) }, card)
	Ui.portrait(pet.species, { Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4) }, niche, Pets.look(pet), pet.stage)
	Ui.icon(species.family, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -4), Size = UDim2.fromOffset(24, 24), ZIndex = 2 }, niche)
	Ui.outline(Ui.text({
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -5, 1, -5),
		Size = UDim2.fromOffset(61, 15),
		Text = rarity.name,
		TextColor3 = Color3.fromHex(rarity.color),
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 2,
	}, 11, niche))
	Ui.text({
		Position = UDim2.fromOffset(108, 8),
		Size = UDim2.new(1, room, 0, 22),
		Text = Ui.title(pet),
		TextColor3 = Color3.fromHex(rarity.color),
		TextXAlignment = Enum.TextXAlignment.Left,
	}, 16, card)
	local xp = if pet.level < Data.maxLevel then `, опыт {pet.xp}/{Pets.xpToNext(pet.level)}` else ""
	Ui.text({
		Position = UDim2.fromOffset(108, 32),
		Size = UDim2.new(1, room, 0, 18),
		Text = `Здоровье {stats.health}, Сила {stats.power}, Скорость {stats.speed}{xp}`,
		TextColor3 = Ui.muted,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, 13, card)
	Ui.click({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -9, 0, 9),
		Size = UDim2.fromOffset(if inTeam then 161 else 72, 42),
		BackgroundColor3 = if inTeam then Ui.green else Ui.button,
		Text = if inTeam then "В отряде" else "В отряд",
	}, 13, card, function()
		ProfileEvent:FireServer("team", pet.id)
	end, if inTeam then { icon = "check" } else nil)
	if not inTeam then
		local sure = false
		local release
		release = Ui.click({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -86, 0, 9),
			Size = UDim2.fromOffset(84, 42),
			Text = "Отпустить",
		}, 13, card, function()
			if sure then
				ProfileEvent:FireServer("release", pet.id)
			else
				sure = true
				release.Text = "Точно?"
				release.BackgroundColor3 = Ui.red
			end
		end)
	end

	local row = Ui.make("Frame", {
		Position = UDim2.fromOffset(108, 58),
		Size = UDim2.new(1, -117, 0, 50),
		BackgroundTransparency = 1,
	}, card)
	Ui.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0.01, 0),
	}, row)
	for index, ability in species.abilities do
		local chosen = table.find(pet.abilities, index) ~= nil
		local open = Pets.open(pet, index)
		Ui.click(
			{
				LayoutOrder = index,
				Size = UDim2.fromScale(0.158, 1),
				BackgroundColor3 = if chosen then Ui.familyColor(species.family) else Ui.button,
				Text = ability.name,
			},
			11,
			row,
			if open
				then function()
					ProfileEvent:FireServer("ability", pet.id, index)
					say(`{ability.name}: {Ui.describe(ability)}`)
				end
				else nil,
			if open then nil else { note = `ур. {ability.level}`, share = 0.34 }
		)
	end
end

local function drawPets()
	if not list or not title or not chips or not list.Parent then
		return
	end
	Ui.clear(list)
	local shown = 0
	for index, pet in profile.pets do
		local family = Data.species[pet.species].family
		if (not filter.family or filter.family == family) and (not filter.rarity or filter.rarity == pet.rarity) then
			shown += 1
			drawPet(pet, if table.find(profile.team, pet.id) then index - 1000 else -index, list)
		end
	end
	local filtered = filter.family ~= nil or filter.rarity ~= nil
	title.Text = `Существа: {#profile.pets} из {Pets.limit(profile)}. `
		.. if filtered
			then `Показано: {shown}`
			else `Отряд {#profile.team} из {Data.teamSize}, способностей в бой до {Data.loadoutSize}`
	if shown == 0 then
		Ui.text({ Size = UDim2.new(1, -10, 0, 60), Text = "Таких существ у вас пока нет", TextColor3 = Ui.muted }, 17, list)
	end

	Ui.clear(chips)
	-- icon: стихии обозначены значками. Редкости делят оставшуюся ширину по длине слов.
	local function chip(order: number, name: string, color: string, on: boolean, icon: string?, onClick: () -> ())
		local share = ((utf8.len(name) :: number) + 3) / 45
		local chosen = Ui.click({
			LayoutOrder = order,
			Size = if icon then UDim2.new(0, 48, 1, 0) else UDim2.new(share, -math.ceil(share * 6 * 53 + 5), 1, 0),
			BackgroundColor3 = if on then Color3.fromHex(color):Lerp(Color3.new(), 0.4) else Ui.button,
			TextColor3 = if on then Ui.white else Color3.fromHex(color):Lerp(Ui.white, 0.3),
			Text = name,
		}, 13, chips, function()
			onClick()
			list.CanvasPosition = Vector2.zero
			drawPets()
		end, if icon then { icon = icon, alone = true } else nil)
		if on then
			Ui.border(chosen)
		end
	end
	for index, id in FAMILIES do
		local on = filter.family == id
		chip(index, Data.families[id].name, Data.families[id].color, on, id, function()
			filter.family = if on then nil else id
		end)
	end
	for index, rarity in Data.rarities do
		local on = filter.rarity == index
		chip(10 + index, rarity.name, rarity.color, on, nil, function()
			filter.rarity = if on then nil else index
		end)
	end
end

local menu = Ui.make("Frame", { -- внизу посередине: слева джойстик, справа прыжок, сверху чат и список игроков
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -8),
	Size = UDim2.fromOffset(470, 64),
	BackgroundTransparency = 1,
	Visible = false,
}, Ui.gui)
Ui.make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 8),
}, menu)
local function menuButton(order: number, words: string, icon: string, onClick: () -> ()): TextButton
	local button = Ui.click(
		{ LayoutOrder = order, Size = UDim2.fromOffset(86, 64), BackgroundColor3 = Color3.fromRGB(56, 56, 84), Text = words },
		13,
		menu,
		onClick,
		{ icon = icon, above = true }
	)
	return button
end

function openPets()
	local page
	page, title = openWindow(UDim2.fromScale(0.96, 0.97), "", "claw")
	filter = {}
	chips = Ui.make("Frame", { Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1 }, page)
	Ui.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 5),
	}, chips)
	list = Ui.make("ScrollingFrame", {
		Position = UDim2.fromOffset(0, 45),
		Size = UDim2.new(1, 0, 1, -45),
		BackgroundTransparency = 1,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = Ui.gold,
	}, page)
	Ui.make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	drawPets()
end
menuButton(1, "Существа", "claw", openPets)

-- Книга существ: кто уже пойман, а кого и где ещё искать

local openBook

local function drawPage(order: number, species: string, place: string, known: boolean, parent)
	local shiny = profile.shiny[species]
	local data = Data.species[species]
	local cell = Ui.tile({ LayoutOrder = order }, parent, function()
		if known then
			openSpecies(species, "Назад к книге", openBook)
		else
			say((place:gsub("\n", ", ")))
		end
	end)
	if shiny then
		Ui.border(cell)
	end
	local niche = Ui.niche(data.family, { Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 0.58, -8) }, cell)
	Ui.portrait(species, {
		Position = UDim2.fromOffset(2, 2),
		Size = UDim2.new(1, -4, 1, -4),
		ImageColor3 = if known then Color3.new(1, 1, 1) else Color3.new(), -- непойманные видны силуэтом
	}, niche, if shiny then "Shiny" else nil)
	Ui.icon(if known then data.family else "lock", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 4, 1, -4),
		Size = UDim2.fromOffset(22, 22),
		ZIndex = 2,
	}, niche)
	Ui.text({
		Position = UDim2.new(0, 8, 0.59, 0),
		Size = UDim2.new(1, -16, 0.15, 0),
		Text = if known then `{if shiny then "✨ " else ""}{data.name}` else "???",
		TextColor3 = if known then Color3.fromHex(Data.families[data.family].color):Lerp(Ui.white, 0.35) else Ui.muted,
	}, 14, cell)
	Ui.text({ Position = UDim2.new(0, 8, 0.74, 0), Size = UDim2.new(1, -16, 0.26, -8), Text = place, TextColor3 = Ui.muted }, 12, cell)
end

function openBook()
	local page, head = openWindow(UDim2.fromScale(0.96, 0.97), "", "book")
	local pages = Ui.make("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = Ui.gold,
	}, page)
	Ui.make("UIGridLayout", {
		CellSize = UDim2.new(0.2, -10, 0, 158),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, pages)
	local found, total, shiny = 0, 0, 0
	local function add(species: string, place: string, known: boolean?)
		total += 1
		found += if known then 1 else 0
		drawPage(total, species, place, known == true, pages)
	end
	for _, species in Data.starters do
		add(species, "Алтарь на площади", profile.known[species])
	end
	for _, location in Data.locations do
		for _, species in location.wild do
			add(species, `{location.name}\nур. {location.min}–{location.max}`, profile.known[species])
		end
		for _, species in location.rares do
			add(species, `{location.name}\nредкое`, profile.known[species])
		end
		add(location.guardian.species, `{location.name}\nхранитель`, profile.guardians[location.id])
	end
	for _, event in Data.events do
		add(event.species, `{event.name}\n{event.dates}`, profile.known[event.species])
	end
	for _ in profile.shiny do
		shiny += 1
	end
	head.Text = `Книга существ: открыто {found} из {total}, ✨ сияющих: {shiny}`
end

menuButton(2, "Книга", "book", function()
	openBook()
end)

-- Ежедневные задания

menuButton(3, "Задания", "scroll", function()
	local page = openWindow(UDim2.fromScale(0.78, 0.94), "Задания на сегодня", "scroll")
	local daily, season = profile.daily, profile.season
	local rows = {}
	for _, task in if daily then daily.tasks else {} do
		table.insert(rows, { text = Daily.describe(task), have = task.have, need = task.need })
	end
	local event = Season.now(Workspace:GetServerTimeNow())
	if event and season then
		local text = `Праздник до {event.last}: {Data.species[event.species].name}`
		table.insert(rows, { text = text, have = season.wins, need = event.need, onClick = openGuest } :: any)
	end
	for index, task in rows :: { any } do
		local done = task.have >= task.need
		local row = Ui.tile({ Position = UDim2.fromScale(0, (index - 1) * 0.205), Size = UDim2.new(1, 0, 0.205, -6) }, page, task.onClick)
		if done or task.onClick then
			Ui.border(row, if done then Ui.good else Ui.gold)
		end
		Ui.text({
			Position = UDim2.fromOffset(14, 5),
			Size = UDim2.new(0.68, -20, 1, -10),
			Text = task.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
		}, 17, row)
		if done then
			Ui.icon("check", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(28, 28) }, row)
		end
		local fill, words = Ui.bar({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, if done then -46 else -12, 0.5, 0),
			Size = UDim2.new(0.32, if done then -46 else -12, 0, 20),
		}, 13, row, if done then Ui.green else Ui.bronze)
		fill.Size = UDim2.fromScale(math.min(1, task.have / task.need), 1)
		words.Text = if done then "Готово" else `{task.have} из {task.need}`
	end
	Ui.text({
		Position = UDim2.fromScale(0, 0.83),
		Size = UDim2.fromScale(1, 0.17),
		Text = if not daily
			then "Задания появятся после боя с наставником"
			elseif daily.gift then "Всё выполнено! Новые задания завтра"
			else "За каждое задание опыт отряду и монеты, за все три сразу эпическое существо в подарок",
		TextColor3 = Ui.muted,
		TextWrapped = true,
	}, 15, page)
end)

-- counter: прилавок, с него книга и взлетает. Из меню она вылетает снизу.
local function openMarket(counter: BasePart?)
	if profile and #profile.pets > 0 then
		local size, from = Ui.gui.Size, nil :: Vector2?
		if counter then
			local spot, seen = (Workspace.CurrentCamera :: Camera):WorldToScreenPoint(counter.Position)
			from = if seen then Vector2.new(spot.X, spot.Y) / Ui.scale.Scale else nil
		end
		Market.open(openBack(true), from or Vector2.new(size.X.Offset / 2, size.Y.Offset * 1.1), profile, closeWindow)
	else
		say("Сначала выберите первого бойца у одного из четырёх алтарей")
	end
end
menuButton(4, "Магазин", "pouch", function()
	openMarket()
end)

local function watchShop(part: Instance)
	(part:WaitForChild("ProximityPrompt") :: ProximityPrompt).Triggered:Connect(function()
		openMarket(part :: BasePart)
	end)
end

-- Арена: поиск соперника по уровню

local me = Players.LocalPlayer
local arenaFrame: Frame? = nil

local function drawArena()
	local page = arenaFrame
	if not page or not page.Parent then
		return
	end
	Ui.clear(page)
	local seeking, team = me:GetAttribute("Seek"), {}
	for index, id in profile.team do
		local pet = Pets.find(profile, id)
		team[index] = pet
		local niche = Ui.niche(Data.species[pet.species].family, {
			Position = UDim2.fromScale((index - 1) * 0.17, 0),
			Size = UDim2.new(0.17, -6, 0.52, 0),
		}, page)
		Ui.portrait(pet.species, { Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4) }, niche, pet.paint, pet.stage)
	end
	local level, others = Match.level(team), 0
	for _, player in Players:GetPlayers() do
		others += if player ~= me and player:GetAttribute("Seek") then 1 else 0
	end
	local near, far = Match.range(level, 0), Match.range(level, Match.widen)
	local problem = if not profile.tutorial
		then "Арена откроется после боя с наставником"
		elseif #team < Data.teamSize then `Нужен полный отряд: существ сейчас {#team} из {Data.teamSize}`
		else nil
	for index, line in
		{
			`Рейтинг: {profile.rating}`,
			`Уровень отряда: {level}`,
			`Соперник: ±{near} ур., через {Match.widen} с ±{far}`,
			`Сейчас ищут ещё: {others}`,
		}
	do
		Ui.text({
			Position = UDim2.fromScale(0.53, (index - 1) * 0.13),
			Size = UDim2.fromScale(0.47, 0.12),
			Text = line,
			TextColor3 = if index == 1 then Ui.gold else Ui.white,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, if index == 1 then 20 else 15, page)
	end
	Ui.text({
		Position = UDim2.fromScale(0, 0.55),
		Size = UDim2.fromScale(1, 0.21),
		Text = problem
			or if seeking
				then "Ищем. Окно можно закрыть: гуляйте, ловите, сражайтесь. Дуэль начнётся сама, как только найдётся соперник"
				else "Дуэль меняет рейтинг. Опыта и монет за неё нет, существа не теряются",
		TextColor3 = if problem then Ui.gold else Ui.muted,
		TextWrapped = true,
	}, 16, page)
	Ui.click(
		{
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.fromScale(0.54, 0.21),
			BackgroundColor3 = if seeking then Ui.red else Ui.green,
			Text = if seeking then "Отменить поиск" else "Найти соперника",
		},
		20,
		page,
		if seeking or not problem
			then function()
				ProfileEvent:FireServer("seek", not seeking)
			end
			else nil,
		{ icon = if seeking then "cross" else "swords" }
	)
end

local arenaButton = menuButton(5, "Арена", "swords", function()
	arenaFrame = openWindow(UDim2.fromScale(0.86, 0.94), "Арена призывателей", "swords")
	drawArena()
end)

local function followSeek(player: Player)
	player:GetAttributeChangedSignal("Seek"):Connect(function()
		if player == me then
			arenaButton.Text = if me:GetAttribute("Seek") then "Ищем…" else "Арена"
			arenaButton.BackgroundColor3 = if me:GetAttribute("Seek") then Ui.green else Color3.fromRGB(56, 56, 84)
		end
		drawArena()
	end)
end
Players.PlayerAdded:Connect(followSeek)
for _, player in Players:GetPlayers() do
	followSeek(player)
end

-- Чат, список игроков и джойстик рисуются поверх окон, поэтому на это время прячем их.
function refreshHud()
	local free = not (Fight.active or window)
	menu.Visible = free and profile ~= nil and #profile.pets > 0
	goal.Visible = free and profile ~= nil
	purse.Visible = goal.Visible
	musicButton.Visible = goal.Visible
	ProximityPromptService.Enabled = free
	GuiService.TouchControlsEnabled = free
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, free)
end

function Fight.changed()
	if Fight.active then
		toast.Visible = false
		if invite then
			invite:Destroy()
		end
		closeWindow()
	else
		refreshHud()
	end
end

-- Вызов на дуэль или обмен: согласиться или отказаться

local function drawInvite(ask)
	local frame = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 54),
		Size = UDim2.fromOffset(390, 116),
		ZIndex = 9,
	}, Ui.gui)
	Ui.skin(frame, "card")
	Ui.border(frame)
	invite = frame
	Ui.icon(if ask.kind == "Trade" then "pouch" else "swords", { Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(42, 42) }, frame)
	Ui.text({
		Position = UDim2.fromOffset(62, 9),
		Size = UDim2.new(1, -74, 0, 44),
		Text = if ask.kind == "Trade"
			then `{ask.name} предлагает обменяться существами`
			else `{ask.name} вызывает вас на дуэль! Рейтинг {ask.rating}`,
		TextWrapped = true,
	}, 17, frame)
	for index, agreed in { true, false } do
		Ui.click({
			Position = UDim2.new((index - 1) * 0.5, if index == 1 then 12 else 5, 0, 60),
			Size = UDim2.new(0.5, -17, 0, 46),
			BackgroundColor3 = if agreed then Ui.green else Ui.button,
			Text = if agreed then "Принять" else "Отказаться",
		}, 17, frame, function()
			frame:Destroy()
			ProfileEvent:FireServer("answer", agreed)
		end)
	end
	task.delay(ask.seconds, function()
		frame:Destroy()
	end)
end

local function hideOwnPrompt(prompt: Instance)
	if prompt:GetAttribute("Owner") == Players.LocalPlayer.UserId then
		prompt:Destroy()
	end
end

-- Заранее собирает то, что игрок увидит следом: первый бой или арену и существ самого дальнего открытого места.
local function prepare()
	if not profile.tutorial then
		Fight.warm("Square")
		Creature.warm(Data.tutorial.species)
		return
	end
	for index = #Data.locations, 1, -1 do
		local location = Data.locations[index]
		if Pets.unlocked(profile, location.id) then
			Fight.warm(location.id)
			for _, species in location.wild do
				Creature.warm(species)
			end
			return
		end
	end
end

local warned = false -- предупредили ли, что прогресс не сохранится

ProfileEvent.OnClientEvent:Connect(function(newProfile, saves, words: string?, ask)
	if ask then
		drawInvite(ask)
		return
	elseif words then
		Tome.rest() -- не закрывать надписью круг знаков
		say(words)
		return
	end
	profile = newProfile
	local woken = waking and Pets.find(profile, waking.pet.id)
	if woken and woken.stage ~= waking.pet.stage then
		task.spawn(Fight.awaken, woken, waking.lines)
	end
	waking = nil
	if not saves and not warned then
		warned = true
		say("Прогресс не сохранится: место не опубликовано или сохранение недоступно")
	end
	Scenery.setProfile(profile)
	task.delay(5, prepare)
	refreshGoal()
	refreshHud()
	purseText.Text = tostring(profile.coins)
	musicButton.Text = if profile.quiet then "Без музыки" else "Музыка"
	silence.Visible = profile.quiet == true
	Music.set(not profile.quiet)
	drawPets()
	Market.refresh(profile)
	drawArena()
end)

TradeEvent.OnClientEvent:Connect(function(state)
	if state then
		Exchange.show(state, function()
			if invite then
				invite:Destroy()
			end
			return openWindow(UDim2.fromScale(0.96, 0.97), `Обмен с игроком {state.partner}`, "pouch", function()
				TradeEvent:FireServer("cancel")
			end)
		end, profile)
	elseif Exchange.close() then
		closeWindow()
	end
end)

Fight.start()
Board.start()
Prompts.start()
Wild.start(say, badge, badgeText)
for _, part in CollectionService:GetTagged("Altar") do
	task.spawn(watchAltar, part)
end
CollectionService:GetInstanceAddedSignal("Altar"):Connect(watchAltar)
for _, part in CollectionService:GetTagged("Shop") do
	task.spawn(watchShop, part)
end
CollectionService:GetInstanceAddedSignal("Shop"):Connect(watchShop)
for _, part in CollectionService:GetTagged("Guest") do
	task.spawn(watchGuest, part)
end
CollectionService:GetInstanceAddedSignal("Guest"):Connect(watchGuest)
for _, prompt in CollectionService:GetTagged("PlayerPrompt") do
	hideOwnPrompt(prompt)
end
CollectionService:GetInstanceAddedSignal("PlayerPrompt"):Connect(hideOwnPrompt)
Scenery.build("Square")
task.delay(5, Tome.load) -- чтобы книга-лавка была готова к первому открытию
if profile then
	Scenery.setProfile(profile)
end
