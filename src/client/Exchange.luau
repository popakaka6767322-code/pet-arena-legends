-- Окно обмена существами. Все правила проверяет сервер, здесь показываем, что он прислал.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ui = require(script.Parent.Ui)
local Data = require(ReplicatedStorage.Shared.Data)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Trade = require(ReplicatedStorage.Shared.Trade)

local TradeEvent = ReplicatedStorage.TradeEvent

local Exchange = {}

local home: Frame? = nil
local picks = {} -- [id] = рамка на карточке своего существа
local latest = nil -- последнее, что прислал сервер

-- own: своё существо, нажатие кладёт его в обмен или забирает
local function drawPet(pet, own: boolean, props, parent)
	local card = Ui.click(props, 12, parent, function()
		if own then
			TradeEvent:FireServer("toggle", pet.id)
		end
	end)
	Ui.portrait(pet.species, { Size = UDim2.fromScale(1, 0.6), ZIndex = 2 }, card, Pets.look(pet), pet.stage)
	Ui.text({
		Position = UDim2.fromScale(0, 0.6),
		Size = UDim2.fromScale(1, 0.4),
		Text = `{Ui.title(pet)}\n{Data.rarities[pet.rarity].name}`,
		TextColor3 = Color3.fromHex(Data.rarities[pet.rarity].color),
		ZIndex = 3,
	}, 13, card)
	return card
end

local function countdown(state, words: TextLabel)
	for left = state.count, 1, -1 do
		if latest ~= state then
			return
		end
		words.Text = `Обмен через {left}... Любая правка его остановит`
		task.wait(1)
	end
	if latest == state then
		words.Text = "Обмениваемся..."
	end
end

local function drawOffers(state)
	local frame = home :: Frame
	local old = frame:FindFirstChild("Offers")
	if old then
		old:Destroy()
	end
	local offers = Ui.make("Frame", { Name = "Offers", Size = UDim2.fromScale(1, 0.66), BackgroundTransparency = 1 }, frame)
	local treasure = false -- отдаём эпическое, легендарное или пробуждённое
	for side, pets in { state.mine, state.theirs } do
		local half = Ui.make("Frame", {
			Position = UDim2.new((side - 1) * 0.5, 8, 0, 48),
			Size = UDim2.new(0.5, -16, 1, -92),
			BackgroundColor3 = Ui.card,
		}, offers)
		Ui.corner(half)
		if state.ready[side] then
			Ui.border(half, Ui.green, 3)
		end
		Ui.text({
			Position = UDim2.fromOffset(6, 3),
			Size = UDim2.new(1, -12, 0, 18),
			Text = (if side == 1 then "Вы отдаёте" else "Вы получаете") .. (if state.ready[side] then ", согласие есть" else ""),
			TextColor3 = if state.ready[side] then Color3.fromRGB(130, 240, 140) else Ui.muted,
		}, 14, half)
		for index, pet in pets do
			treasure = treasure or (side == 1 and (pet.rarity >= 3 or pet.stage ~= nil or pet.shiny))
			drawPet(pet, side == 1, {
				Position = UDim2.new((index - 1) / Trade.most, 4, 0, 23),
				Size = UDim2.new(1 / Trade.most, -8, 1, -27),
				BackgroundColor3 = Ui.panel,
				Text = "",
			}, half)
		end
	end

	local both = #state.mine > 0 and #state.theirs > 0
	local status = Ui.text({
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, -2),
		Size = UDim2.new(0.66, -20, 0, 38),
		Text = if not both
			then "Нажмите на своё существо внизу, чтобы предложить его. Обе стороны должны что-то отдать"
			elseif treasure then "Внимание: вы отдаёте редкое или пробуждённое существо! Вернуть его нельзя"
			elseif state.ready[1] then "Ждём согласия другого игрока"
			else "Проверьте существ и соглашайтесь. Вернуть обмен нельзя",
		TextColor3 = if treasure then Color3.fromRGB(255, 150, 120) else Ui.muted,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, 15, offers)
	local sure = not treasure
	local agree
	agree = Ui.click({
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -8, 1, 0),
		Size = UDim2.new(0.34, 0, 0, 40),
		BackgroundColor3 = if both then Ui.green else Ui.button,
		Text = if state.ready[1] then "Вы согласны" else "Согласиться",
	}, 18, offers, if both and not state.ready[1]
		then function()
			if sure then
				TradeEvent:FireServer("agree", state.version)
			else
				sure = true
				agree.Text = "Точно отдать?"
				agree.BackgroundColor3 = Ui.red
			end
		end
		else nil)
	if state.count then
		task.spawn(countdown, state, status)
	end
end

-- state: что прислал сервер, open: создаёт окно, profile: свои существа для выбора.
function Exchange.show(state, open: () -> Frame, profile)
	latest = state
	if not home or not home.Parent then
		local frame = open()
		home = frame
		table.clear(picks)
		Ui.text({
			Position = UDim2.fromOffset(14, 6),
			Size = UDim2.new(1, -80, 0, 34),
			Text = `Обмен с игроком {state.partner}`,
			TextColor3 = Ui.gold,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, 20, frame)
		local row = Ui.make("ScrollingFrame", {
			Position = UDim2.new(0, 8, 0.67, 0),
			Size = UDim2.new(1, -16, 0.33, -6),
			BackgroundTransparency = 1,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.X,
			ScrollingDirection = Enum.ScrollingDirection.X,
			ScrollBarThickness = 6,
		}, frame)
		Ui.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 6),
		}, row)
		for index, pet in profile.pets do
			local card = drawPet(pet, true, {
				LayoutOrder = -index, -- новые впереди
				Size = UDim2.new(0, 104, 1, -10),
				BackgroundColor3 = Ui.card,
				Text = "",
			}, row)
			picks[pet.id] = Ui.make("UIStroke", {
				Color = Ui.green,
				Thickness = 3,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Enabled = false,
			}, card)
		end
	end
	for id, stroke in picks do
		stroke.Enabled = false
		for _, pet in state.mine do
			stroke.Enabled = stroke.Enabled or pet.id == id
		end
	end
	drawOffers(state)
end

-- Обмен закончился: true, если окно было открыто и его надо закрыть.
function Exchange.close(): boolean
	local opened = home ~= nil and home.Parent ~= nil
	home, latest = nil, nil
	return opened
end

return Exchange
