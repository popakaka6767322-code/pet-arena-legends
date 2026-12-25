if not game:IsLoaded() then
	game.Loaded:Wait()
end

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local Data = require(ReplicatedStorage.Shared.Data)
local Daily = require(ReplicatedStorage.Shared.Daily)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Match = require(ReplicatedStorage.Shared.Match)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Season = require(ReplicatedStorage.Shared.Season)
local Board = require(script.Board)
local Exchange = require(script.Exchange)
local Fight = require(script.Fight)
local Market = require(script.Market)
local Music = require(script.Music)
local Scenery = require(script.Scenery)
local Ui = require(script.Ui)
local Wild = require(script.Wild)

local ProfileEvent = ReplicatedStorage.ProfileEvent
local TradeEvent = ReplicatedStorage.TradeEvent

local profile: any = nil
local window: Frame? = nil -- открытое окно: коллекция, алтарь, магазин, обмен
local invite: Frame? = nil -- вызов на дуэль или обмен
local refreshHud

-- Цель и короткие сообщения

local goal = Ui.text({
	Position = UDim2.new(0.21, 0, 0, 8),
	Size = UDim2.new(0.58, -128, 0, 34),
	BackgroundTransparency = 0.25,
	BackgroundColor3 = Ui.panel,
	TextColor3 = Ui.gold,
	Text = "",
	Visible = false,
}, 17, Ui.gui)
Ui.corner(goal)

local badge = Ui.text({ -- босс на площади: видно, пока видна цель
	Position = UDim2.new(0, 0, 1, 4),
	Size = UDim2.new(1, 0, 0, 28),
	BackgroundTransparency = 0.25,
	BackgroundColor3 = Color3.fromHex("5A1620"),
	Text = "",
	Visible = false,
}, 16, goal)
Ui.corner(badge)

local purse = Ui.text({
	Position = UDim2.new(0.79, -120, 0, 8),
	Size = UDim2.fromOffset(120, 34),
	BackgroundTransparency = 0.25,
	BackgroundColor3 = Ui.panel,
	Text = "",
	Visible = false,
}, 16, Ui.gui)
Ui.corner(purse)

local musicButton = Ui.click({
	Position = UDim2.new(0.79, -120, 0, 46),
	Size = UDim2.fromOffset(120, 30),
	BackgroundTransparency = 0.25,
	BackgroundColor3 = Ui.panel,
	Text = "",
	Visible = false,
}, 14, Ui.gui, function()
	ProfileEvent:FireServer("quiet", not profile.quiet)
end)

local toast = Ui.text({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 52),
	Size = UDim2.new(0.7, 0, 0, 40),
	BackgroundTransparency = 0.1,
	BackgroundColor3 = Ui.card,
	Text = "",
	Visible = false,
	ZIndex = 8,
}, 18, Ui.gui)
Ui.corner(toast)
Ui.border(toast, nil, 1.5)

local toasts = 0
local function say(text: string)
	toasts += 1
	local mine = toasts
	toast.Text = text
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
	local sign = Ui.make("BillboardGui", { Size = UDim2.fromScale(2.4, 2.4), AlwaysOnTop = true, MaxDistance = 400 }, part)
	Ui.make("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Font = Enum.Font.GothamBlack,
		TextScaled = true,
		Text = "!",
		TextColor3 = Ui.gold,
		TextStrokeTransparency = 0,
	}, sign)
end

local function refreshGoal()
	marks:ClearAllChildren()
	if #profile.pets == 0 then
		goal.Text = "Подойдите к алтарю и выберите первого бойца"
		for _, altar in Layout.altars do
			mark(altar, 9)
		end
		return
	elseif not profile.tutorial then
		goal.Text = "Поговорите с наставником у фонтана"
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
			goal.Text = if best < guardian.level - 3
				then `{location.name}: сражайтесь и ловите, растите отряд до уровня {guardian.level - 2}`
				else `{location.name}: победите хранителя. {Data.species[guardian.species].name}, ур. {guardian.level}`
			return
		end
	end
	goal.Text = `Все хранители повержены! Башня испытаний ждёт, пройдено этажей: {profile.tower}`
end

-- Окна

local function closeWindow()
	if window then
		window:Destroy()
		window = nil
	end
	refreshHud()
end

local function openWindow(size: UDim2, onClose: (() -> ())?): Frame
	if window then
		window:Destroy()
	end
	toast.Visible = false
	local frame = Ui.window(size, Ui.gui)
	window = frame
	Ui.click({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 6),
		Size = UDim2.fromOffset(44, 38),
		BackgroundColor3 = Ui.red,
		Text = "X",
		ZIndex = 6,
	}, 20, frame, onClose or closeWindow)
	refreshHud()
	return frame
end

-- Алтарь: рассказ о существе и выбор первого бойца

-- onClick: что делает кнопка внизу, без него она не нажимается
local function openSpecies(species: string, caption: string, onClick: (() -> ())?)
	local data = Data.species[species]
	local family = Data.families[data.family]
	local frame = openWindow(UDim2.fromScale(0.86, 0.86))
	Ui.portrait(species, { Position = UDim2.fromScale(0.02, 0.06), Size = UDim2.fromScale(0.4, 0.88) }, frame)
	Ui.text({
		Position = UDim2.fromScale(0.43, 0.04),
		Size = UDim2.new(0.55, -56, 0.11, 0),
		Text = data.name,
		TextColor3 = Color3.fromHex(family.color),
		TextXAlignment = Enum.TextXAlignment.Left,
	}, 30, frame)
	Ui.text({
		Position = UDim2.fromScale(0.43, 0.16),
		Size = UDim2.fromScale(0.55, 0.14),
		Text = `Стихия: {family.name}, сильнее стихии «{Data.families[family.beats].name}». {data.about}`,
		TextColor3 = Ui.muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
	}, 16, frame)
	for index, ability in data.abilities do
		Ui.text({
			Position = UDim2.fromScale(0.43, 0.32 + (index - 1) * 0.077),
			Size = UDim2.fromScale(0.55, 0.068),
			Text = `ур. {ability.level}  {ability.name}: {Ui.describe(ability)}`,
			TextColor3 = if index == 6 then Ui.gold else Ui.white,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, 15, frame)
	end
	Ui.click({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0.43, 0.96),
		Size = UDim2.fromScale(0.54, 0.15),
		BackgroundColor3 = Ui.green,
		Text = caption,
	}, 22, frame, onClick)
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
	local frame = openWindow(UDim2.fromScale(0.86, 0.9), openPets)
	Ui.text({
		Position = UDim2.fromScale(0.04, 0.03),
		Size = UDim2.new(0.92, -50, 0.1, 0),
		Text = `{species.name}: пробуждение {stage} из {#Data.awakenings}`,
		TextColor3 = Ui.gold,
	}, 26, frame)
	Ui.portrait(pet.species, { Position = UDim2.fromScale(0.04, 0.15), Size = UDim2.fromScale(0.4, 0.42) }, frame, Pets.look(pet), pet.stage)
	Ui.text({ Position = UDim2.fromScale(0.45, 0.28), Size = UDim2.fromScale(0.1, 0.14), Text = "→", TextColor3 = Ui.gold }, 50, frame)
	Ui.portrait(pet.species, { Position = UDim2.fromScale(0.56, 0.15), Size = UDim2.fromScale(0.4, 0.42) }, frame, Pets.look(pet), stage)
	local lines = {
		`Здоровье {now.health} → {later.health}, Сила {now.power} → {later.power}`,
		if item.best > 1
			then `Особая способность «{best.name}» сильнее на {math.round(item.best * 100 - 100)}%`
			elseif Pets.open(pet, 6) then `Особая способность «{best.name}» уже открыта`
			else `Особая способность «{best.name}» откроется сразу, а не на {best.level} уровне`,
	}
	for index, line in { lines[1], lines[2], "Существо станет крупнее, ярче и обрастёт кристаллами своей стихии" } do
		Ui.text({
			Position = UDim2.fromScale(0.04, 0.5 + index * 0.08),
			Size = UDim2.fromScale(0.92, 0.07),
			Text = line,
			TextColor3 = if index == 3 then Ui.muted else Ui.white,
		}, 18, frame)
	end
	local ripe, rich = pet.level >= item.level, profile.coins >= item.price
	Ui.click({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.97),
		Size = UDim2.fromScale(0.6, 0.14),
		BackgroundColor3 = Ui.green,
		Text = if not ripe
			then `Нужен {item.level} уровень, сейчас {pet.level}`
			elseif not rich then `Нужно {item.price} монет, у вас {profile.coins}`
			else `Пробудить за {item.price} монет`,
	}, 22, frame, if ripe and rich
		then function()
			local gift = if item.best > 1
				then lines[2]
				elseif Pets.open(pet, 6) then "Кристаллы стихии проросли сквозь тело"
				else `Способность «{best.name}» открыта: выберите её в окне «Существа»`
			waking = { pet = pet, lines = { "Пробуждение!", lines[1], gift } }
			ProfileEvent:FireServer("awaken", pet.id)
		end
		else nil)
end

local function drawPet(pet, order: number, parent)
	local species = Data.species[pet.species]
	local rarity = Data.rarities[pet.rarity]
	local stats = Pets.stats(pet)
	local inTeam = table.find(profile.team, pet.id) ~= nil

	local card = Ui.make("Frame", {
		LayoutOrder = order,
		Size = UDim2.new(1, -10, 0, 104),
		BackgroundColor3 = Ui.card,
	}, parent)
	Ui.corner(card)
	if inTeam then
		Ui.border(card, Ui.green)
	end
	local next = Data.awakenings[(pet.stage or 0) + 1]
	local room = if next then -354 else -262 -- место справа под кнопки
	if next then
		Ui.click({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -160, 0, 8),
			Size = UDim2.fromOffset(86, 40),
			BackgroundColor3 = if pet.level >= next.level then Ui.gold:Lerp(Color3.new(), 0.35) else Ui.button,
			Text = "Пробудить",
		}, 14, card, function()
			openAwakening(pet)
		end)
	end
	Ui.portrait(pet.species, { Position = UDim2.fromOffset(4, 4), Size = UDim2.fromOffset(92, 96) }, card, Pets.look(pet), pet.stage)
	Ui.text({
		Position = UDim2.fromOffset(102, 6),
		Size = UDim2.new(1, room, 0, 22),
		Text = `{Ui.title(pet)}. {Data.families[species.family].name}, редкость {rarity.name}`,
		TextColor3 = Color3.fromHex(rarity.color),
		TextXAlignment = Enum.TextXAlignment.Left,
	}, 16, card)
	local xp = if pet.level < Data.maxLevel then `, опыт {pet.xp}/{Pets.xpToNext(pet.level)}` else ""
	Ui.text({
		Position = UDim2.fromOffset(102, 30),
		Size = UDim2.new(1, room, 0, 18),
		Text = `Здоровье {stats.health}, Сила {stats.power}, Скорость {stats.speed}{xp}`,
		TextColor3 = Ui.muted,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, 13, card)
	Ui.click({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 8),
		Size = UDim2.fromOffset(if inTeam then 146 else 84, 40),
		BackgroundColor3 = if inTeam then Ui.green else Ui.button,
		Text = if inTeam then "В отряде" else "В отряд",
	}, 14, card, function()
		ProfileEvent:FireServer("team", pet.id)
	end)
	if not inTeam then
		local sure = false
		local release
		release = Ui.click({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -98, 0, 8),
			Size = UDim2.fromOffset(56, 40),
			Text = "Отпус-\nтить",
		}, 12, card, function()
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
		Position = UDim2.fromOffset(102, 56),
		Size = UDim2.new(1, -110, 0, 42),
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
				Text = if open then ability.name else `{ability.name}\nур. {ability.level}`,
			},
			13,
			row,
			if open
				then function()
					ProfileEvent:FireServer("ability", pet.id, index)
					say(`{ability.name}: {Ui.describe(ability)}`)
				end
				else nil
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
		Ui.text({ Size = UDim2.new(1, -10, 0, 60), Text = "Таких существ у вас пока нет", TextColor3 = Ui.muted }, 18, list)
	end

	Ui.clear(chips)
	local function chip(order: number, name: string, color: string, on: boolean, onClick: () -> ())
		Ui.click({
			LayoutOrder = order,
			Size = UDim2.fromScale(((utf8.len(name) :: number) + 2) / 87, 1), -- вместе десять кнопок занимают всю ширину
			BackgroundColor3 = if on then Color3.fromHex(color):Lerp(Color3.new(), 0.4) else Ui.button,
			TextColor3 = if on then Ui.white else Color3.fromHex(color):Lerp(Ui.white, 0.3),
			Text = name,
		}, 14, chips, function()
			onClick()
			list.CanvasPosition = Vector2.zero
			drawPets()
		end)
	end
	for index, id in FAMILIES do
		local on = filter.family == id
		chip(index, Data.families[id].name, Data.families[id].color, on, function()
			filter.family = if on then nil else id
		end)
	end
	for index, rarity in Data.rarities do
		local on = filter.rarity == index
		chip(10 + index, rarity.name, rarity.color, on, function()
			filter.rarity = if on then nil else index
		end)
	end
end

local menu = Ui.make("Frame", { -- внизу посередине: слева джойстик, справа прыжок, сверху чат и список игроков
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -8),
	Size = UDim2.fromOffset(500, 46),
	BackgroundTransparency = 1,
	Visible = false,
}, Ui.gui)
Ui.make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 8),
}, menu)
local function menuButton(order: number, words: string, onClick: () -> ()): TextButton
	local button = Ui.click({ LayoutOrder = order, Size = UDim2.fromOffset(93, 46), Text = words }, 18, menu, onClick)
	Ui.border(button)
	return button
end

function openPets()
	local frame = openWindow(UDim2.fromScale(0.94, 0.94))
	title = Ui.text({
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -90, 0, 32),
		TextXAlignment = Enum.TextXAlignment.Left,
	}, 18, frame)
	filter = {}
	chips = Ui.make("Frame", {
		Position = UDim2.fromOffset(10, 50),
		Size = UDim2.new(1, -20, 0, 36),
		BackgroundTransparency = 1,
	}, frame)
	Ui.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0.007, 0),
	}, chips)
	list = Ui.make("ScrollingFrame", {
		Position = UDim2.fromOffset(10, 94),
		Size = UDim2.new(1, -20, 1, -104),
		BackgroundTransparency = 1,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
	}, frame)
	Ui.make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	drawPets()
end
local petsButton = menuButton(1, "Существа", openPets)

-- Книга существ: кто уже пойман, а кого и где ещё искать

local openBook

local function drawPage(order: number, species: string, place: string, known: boolean, parent)
	local shiny = profile.shiny[species]
	local data = Data.species[species]
	local cell = Ui.click({ LayoutOrder = order, Text = "", BackgroundColor3 = Ui.card }, 14, parent, function()
		if known then
			openSpecies(species, "Назад к книге", openBook)
		else
			say((place:gsub("\n", ", ")))
		end
	end)
	Ui.portrait(species, {
		Size = UDim2.fromScale(1, 0.6),
		ImageColor3 = if known then Ui.white else Color3.new(), -- непойманные видны силуэтом
	}, cell, if shiny then "Shiny" else nil)
	Ui.text({
		Position = UDim2.fromScale(0, 0.6),
		Size = UDim2.fromScale(1, 0.15),
		Text = if known then `{if shiny then "✨ " else ""}{data.name}` else "???",
		TextColor3 = if known then Color3.fromHex(Data.families[data.family].color) else Ui.muted,
	}, 15, cell)
	Ui.text({ Position = UDim2.fromScale(0, 0.75), Size = UDim2.fromScale(1, 0.25), Text = place, TextColor3 = Ui.muted }, 12, cell)
end

function openBook()
	local frame = openWindow(UDim2.fromScale(0.94, 0.94))
	local head = Ui.text({
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -90, 0, 32),
		TextXAlignment = Enum.TextXAlignment.Left,
	}, 18, frame)
	local pages = Ui.make("ScrollingFrame", {
		Position = UDim2.fromOffset(10, 50),
		Size = UDim2.new(1, -20, 1, -60),
		BackgroundTransparency = 1,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
	}, frame)
	Ui.make("UIGridLayout", {
		CellSize = UDim2.new(0.2, -10, 0, 150),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, pages)
	local found, total, shiny = 0, 0, 0
	local function page(species: string, place: string, known: boolean?)
		total += 1
		found += if known then 1 else 0
		drawPage(total, species, place, known == true, pages)
	end
	for _, species in Data.starters do
		page(species, "Алтарь на площади", profile.known[species])
	end
	for _, location in Data.locations do
		for _, species in location.wild do
			page(species, `{location.name}\nур. {location.min}–{location.max}`, profile.known[species])
		end
		for _, species in location.rares do
			page(species, `{location.name}\nредкое`, profile.known[species])
		end
		page(location.guardian.species, `{location.name}\nхранитель`, profile.guardians[location.id])
	end
	for _, event in Data.events do
		page(event.species, `{event.name}\n{event.dates}`, profile.known[event.species])
	end
	for _ in profile.shiny do
		shiny += 1
	end
	head.Text = `Книга существ: открыто {found} из {total}, ✨ сияющих: {shiny}`
end

menuButton(2, "Книга", function()
	openBook()
end)

-- Ежедневные задания

menuButton(3, "Задания", function()
	local frame = openWindow(UDim2.fromScale(0.7, 0.8))
	Ui.text({
		Position = UDim2.fromScale(0.03, 0.04),
		Size = UDim2.new(0.94, -56, 0.12, 0),
		Text = "Задания на сегодня",
		TextColor3 = Ui.gold,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, 24, frame)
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
		local row = Ui.click({
			Position = UDim2.fromScale(0.03, 0.18 + (index - 1) * 0.16),
			Size = UDim2.fromScale(0.94, 0.14),
			BackgroundColor3 = Ui.card,
			Text = "",
		}, 18, frame, task.onClick)
		row.BackgroundTransparency = 0
		if done or task.onClick then
			Ui.border(row, if done then Ui.green else Ui.gold)
		end
		Ui.text({
			Position = UDim2.fromScale(0.03, 0.1),
			Size = UDim2.fromScale(0.72, 0.8),
			Text = task.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
		}, 18, row)
		Ui.text({
			Position = UDim2.fromScale(0.77, 0.1),
			Size = UDim2.fromScale(0.2, 0.8),
			Text = if done then "Готово" else `{task.have} из {task.need}`,
			TextColor3 = if done then Color3.fromRGB(130, 240, 140) else Ui.muted,
		}, 18, row)
	end
	Ui.text({
		Position = UDim2.fromScale(0.03, 0.82),
		Size = UDim2.fromScale(0.94, 0.15),
		Text = if not daily
			then "Задания появятся после боя с наставником"
			elseif daily.gift then "Всё выполнено! Новые задания завтра"
			else "За каждое задание опыт отряду и монеты, за все три сразу эпическое существо в подарок",
		TextColor3 = Ui.muted,
		TextWrapped = true,
	}, 16, frame)
end)

local function openMarket()
	if profile and #profile.pets > 0 then
		Market.open(openWindow(UDim2.fromScale(0.94, 0.94)), profile)
	else
		say("Сначала выберите первого бойца у одного из четырёх алтарей")
	end
end
menuButton(4, "Магазин", openMarket)

local function watchShop(part: Instance)
	(part:WaitForChild("ProximityPrompt") :: ProximityPrompt).Triggered:Connect(openMarket)
end

-- Арена: поиск соперника по уровню

local me = Players.LocalPlayer
local arenaFrame: Frame? = nil

local function drawArena()
	local frame = arenaFrame
	if not frame or not frame.Parent then
		return
	end
	Ui.clear(frame.Page)
	local page, seeking, team = frame.Page, me:GetAttribute("Seek"), {}
	for index, id in profile.team do
		team[index] = Pets.find(profile, id)
		Ui.portrait(team[index].species, {
			Position = UDim2.fromScale((index - 1) * 0.16, 0),
			Size = UDim2.fromScale(0.16, 0.5),
		}, page, team[index].paint, team[index].stage)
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
			Position = UDim2.fromScale(0.51, (index - 1) * 0.125),
			Size = UDim2.fromScale(0.49, 0.11),
			Text = line,
			TextColor3 = if index == 1 then Ui.gold else Ui.white,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, if index == 1 then 22 else 16, page)
	end
	Ui.text({
		Position = UDim2.fromScale(0, 0.54),
		Size = UDim2.fromScale(1, 0.2),
		Text = problem
			or if seeking
				then "Ищем. Окно можно закрыть: гуляйте, ловите, сражайтесь. Дуэль начнётся сама, как только найдётся соперник"
				else "Дуэль меняет рейтинг. Опыта и монет за неё нет, существа не теряются",
		TextColor3 = if problem then Ui.gold else Ui.muted,
		TextWrapped = true,
	}, 17, page)
	Ui.click(
		{
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = UDim2.fromScale(0.5, 0.2),
			BackgroundColor3 = if seeking then Ui.red else Ui.green,
			Text = if seeking then "Отменить поиск" else "Найти соперника",
		},
		22,
		page,
		if seeking or not problem
			then function()
				ProfileEvent:FireServer("seek", not seeking)
			end
			else nil
	)
end

local arenaButton = menuButton(5, "Арена", function()
	local frame = openWindow(UDim2.fromScale(0.8, 0.8))
	arenaFrame = frame
	Ui.text({
		Position = UDim2.fromScale(0.03, 0.03),
		Size = UDim2.new(0.94, -56, 0.12, 0),
		Text = "Арена призывателей",
		TextColor3 = Ui.gold,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, 24, frame)
	Ui.make("Frame", {
		Name = "Page",
		Position = UDim2.fromScale(0.03, 0.18),
		Size = UDim2.fromScale(0.94, 0.78),
		BackgroundTransparency = 1,
	}, frame)
	drawArena()
end)

local function followSeek(player: Player)
	player:GetAttributeChangedSignal("Seek"):Connect(function()
		if player == me then
			arenaButton.Text = if me:GetAttribute("Seek") then "Ищем…" else "Арена"
			arenaButton.BackgroundColor3 = if me:GetAttribute("Seek") then Ui.green else Ui.button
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
		Position = UDim2.new(0.5, 0, 0, 52),
		Size = UDim2.fromOffset(360, 104),
		BackgroundColor3 = Ui.panel,
		ZIndex = 9,
	}, Ui.gui)
	Ui.corner(frame)
	Ui.border(frame)
	invite = frame
	Ui.text({
		Position = UDim2.fromOffset(10, 6),
		Size = UDim2.new(1, -20, 0, 40),
		Text = if ask.kind == "Trade"
			then `{ask.name} предлагает обменяться существами`
			else `{ask.name} вызывает вас на дуэль! Рейтинг {ask.rating}`,
		TextWrapped = true,
	}, 17, frame)
	for index, agreed in { true, false } do
		Ui.click({
			Position = UDim2.new((index - 1) * 0.5, 10, 0, 52),
			Size = UDim2.new(0.5, -20, 0, 44),
			BackgroundColor3 = if agreed then Ui.green else Ui.button,
			Text = if agreed then "Принять" else "Отказаться",
		}, 18, frame, function()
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

ProfileEvent.OnClientEvent:Connect(function(newProfile, saves, words: string?, ask)
	if ask then
		drawInvite(ask)
		return
	elseif words then
		say(words)
		return
	end
	profile = newProfile
	local woken = waking and Pets.find(profile, waking.pet.id)
	if woken and woken.stage ~= waking.pet.stage then
		task.spawn(Fight.awaken, woken, waking.lines)
	end
	waking = nil
	petsButton.Text = if saves then "Существа" else "Существа (без сохранения)"
	Scenery.setProfile(profile)
	refreshGoal()
	refreshHud()
	purse.Text = `Монеты: {profile.coins}`
	musicButton.Text = if profile.quiet then "Музыка выключена" else "Музыка включена"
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
			return openWindow(UDim2.fromScale(0.94, 0.96), function()
				TradeEvent:FireServer("cancel")
			end)
		end, profile)
	elseif Exchange.close() then
		closeWindow()
	end
end)

Fight.start()
Board.start()
Wild.start(say, badge)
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
Scenery.build()
if profile then
	Scenery.setProfile(profile)
end
