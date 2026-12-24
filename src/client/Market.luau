-- Окно магазина: ловушки, ауры и окрасы за монеты. Покупку проверяет сервер, здесь только витрина.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)
local Data = require(ReplicatedStorage.Shared.Data)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Shop = require(ReplicatedStorage.Shared.Shop)

local ProfileEvent = ReplicatedStorage.ProfileEvent

local Market = {}

local frame: Frame? = nil
local tab = "Ловушки"
local petId, paintId = nil :: number?, Data.paints[1].id -- что примеряем на вкладке окрасов
local coins = 0

local draw

local function buyButton(price: number, props, parent, onClick: () -> ())
	local enough = coins >= price
	props.BackgroundColor3 = if enough then Ui.green else Ui.button
	props.Text = if enough then `Купить за {price}` else `{price}: не хватает {price - coins}`
	return Ui.click(props, 17, parent, if enough then onClick else nil)
end

-- Кружок с переходом цветов: вид товара
local function swatch(colors: { string }, props, parent)
	local dot = Ui.make("Frame", { BackgroundColor3 = Ui.white }, parent)
	for key, value in props do
		dot[key] = value
	end
	Ui.corner(dot, 30)
	local points = {}
	for index, color in colors do
		points[index] = ColorSequenceKeypoint.new((index - 1) / (#colors - 1), Color3.fromHex(color))
	end
	Ui.make("UIGradient", { Color = ColorSequence.new(points), Rotation = 60 }, dot)
end

local tabs = {}

tabs["Ловушки"] = function(profile, page)
	for index, trap in Data.traps do
		local card = Ui.make("Frame", {
			Position = UDim2.new((index - 1) * 0.5, 6, 0, 0),
			Size = UDim2.new(0.5, -12, 0.74, 0),
			BackgroundColor3 = Ui.card,
		}, page)
		Ui.corner(card)
		swatch({ "FFFFFF", trap.color, "3A3A52" }, { Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(52, 52) }, card)
		Ui.text({
			Position = UDim2.fromOffset(74, 10),
			Size = UDim2.new(1, -84, 0, 30),
			Text = trap.name,
			TextColor3 = Color3.fromHex(trap.color),
			TextXAlignment = Enum.TextXAlignment.Left,
		}, 20, card)
		local own = profile.traps[trap.id] or 0
		Ui.text({
			Position = UDim2.fromOffset(74, 40),
			Size = UDim2.new(1, -84, 0, 24),
			Text = `У вас: {own}`,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, 16, card)
		Ui.text({
			Position = UDim2.fromScale(0.04, 0.44),
			Size = UDim2.fromScale(0.92, 0.2),
			Text = `Шанс поймать больше в {trap.mul} раза`,
			TextColor3 = Ui.muted,
		}, 16, card)
		buyButton(trap.price, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -10),
			Size = UDim2.new(1, -24, 0, 44),
		}, card, function()
			ProfileEvent:FireServer("trap", trap.id)
		end)
	end
	Ui.text({
		Position = UDim2.fromScale(0.02, 0.78),
		Size = UDim2.fromScale(0.96, 0.2),
		Text = "Действуют на обычных и редких существ. Простые ловушки бесплатны и не кончаются. Любое побеждённое существо ловится и без ловушки",
		TextColor3 = Ui.muted,
		TextWrapped = true,
	}, 15, page)
end

tabs["Ауры"] = function(profile, page)
	for index, aura in Data.auras do
		local card = Ui.make("Frame", {
			Position = UDim2.new((index - 1) % 3 / 3, 5, (index - 1) // 3 * 0.44, 0),
			Size = UDim2.new(1 / 3, -10, 0.42, 0),
			BackgroundColor3 = Ui.card,
		}, page)
		Ui.corner(card)
		local worn = profile.aura == aura.id
		if worn then
			Ui.border(card, Ui.green)
		end
		swatch({ aura.from, aura.to }, { Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(34, 34) }, card)
		Ui.text({
			Position = UDim2.fromOffset(52, 8),
			Size = UDim2.new(1, -60, 0, 34),
			Text = aura.name,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, 17, card)
		local props = {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -6),
			Size = UDim2.new(1, -16, 0, 38),
		}
		local function send()
			ProfileEvent:FireServer("aura", aura.id)
		end
		if profile.auras[aura.id] then
			local button: any = table.clone(props)
			button.Text = if worn then "Снять" else "Надеть"
			button.BackgroundColor3 = if worn then Ui.button else Ui.green
			Ui.click(button, 17, card, send)
		else
			buyButton(aura.price, props, card, send)
		end
	end
	Ui.text({
		Position = UDim2.fromScale(0.02, 0.89),
		Size = UDim2.fromScale(0.96, 0.1),
		Text = "Аура светится вокруг вашего спутника и бойцов. Её видят все игроки, на силу она не влияет",
		TextColor3 = Ui.muted,
	}, 15, page)
end

tabs["Окрасы"] = function(profile, page)
	-- сначала отряд, потом остальные
	local order = table.clone(profile.team)
	for _, pet in profile.pets do
		if not table.find(order, pet.id) then
			table.insert(order, pet.id)
		end
	end
	local at = table.find(order, petId) or 1
	petId = order[at]
	local pet = Pets.find(profile, petId)
	local paint = Shop.find(Data.paints, paintId)

	Ui.portrait(pet.species, { Position = UDim2.fromScale(0.08, 0), Size = UDim2.fromScale(0.3, 0.8) }, page, paintId)
	Ui.text({
		Position = UDim2.fromScale(0.02, 0.8),
		Size = UDim2.fromScale(0.42, 0.18),
		Text = `{Data.species[pet.species].name}, ур. {pet.level}\nСейчас: {if pet.paint then Shop.find(Data.paints, pet.paint).name else "родной цвет"}`,
	}, 15, page)
	for index, words in { "<", ">" } do
		Ui.click({
			Position = UDim2.fromScale(if index == 1 then 0 else 0.38, 0.28),
			Size = UDim2.fromScale(0.07, 0.24),
			Text = words,
		}, 26, page, if #order > 1
			then function()
				petId = order[(at - 1 + (if index == 1 then -1 else 1)) % #order + 1]
				draw(profile)
			end
			else nil)
	end

	for index, item in Data.paints do
		local button = Ui.click({
			Position = UDim2.new(0.48 + (index - 1) % 2 * 0.26, 0, (index - 1) // 2 * 0.24, 0),
			Size = UDim2.fromScale(0.25, 0.22),
			BackgroundColor3 = Ui.card,
			Text = item.name,
		}, 16, page, function()
			paintId = item.id
			draw(profile)
		end)
		if item.id == paintId then
			Ui.border(button)
		end
		swatch({ item.dark, item.mid, item.light }, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.fromOffset(20, 20),
		}, button)
	end
	local props: any = { Position = UDim2.fromScale(0.48, 0.76), Size = UDim2.fromScale(if pet.paint then 0.36 else 0.51, 0.22) }
	if pet.paint == paintId then
		props.Text = "Уже перекрашен"
		Ui.click(props, 17, page)
	else
		buyButton(paint.price, props, page, function()
			ProfileEvent:FireServer("paint", petId, paintId)
		end)
	end
	if pet.paint then
		Ui.click({ Position = UDim2.fromScale(0.85, 0.76), Size = UDim2.fromScale(0.14, 0.22), Text = "Вернуть родной" }, 14, page, function()
			ProfileEvent:FireServer("paint", petId, nil)
		end)
	end
end

function draw(profile)
	if not frame or not frame.Parent then
		return
	end
	local home = frame :: Frame
	local old = home:FindFirstChild("Goods")
	if old then
		old:Destroy()
	end
	local goods = Ui.make("Frame", {
		Name = "Goods",
		Position = UDim2.fromOffset(10, 8),
		Size = UDim2.new(1, -20, 1, -18),
		BackgroundTransparency = 1,
	}, home)
	for index, name in { "Ловушки", "Ауры", "Окрасы" } do
		Ui.click({
			Position = UDim2.new((index - 1) * 0.19, 0, 0, 0),
			Size = UDim2.new(0.18, 0, 0, 38),
			BackgroundColor3 = if name == tab then Ui.gold:Lerp(Color3.new(), 0.35) else Ui.button,
			Text = name,
		}, 18, goods, function()
			tab = name
			draw(profile)
		end)
	end
	Ui.text({
		Position = UDim2.fromScale(0.58, 0),
		Size = UDim2.new(0.42, -56, 0, 38),
		Text = `Монеты: {profile.coins}`,
		TextColor3 = Ui.gold,
	}, 20, goods)
	tabs[tab](profile, Ui.make("Frame", {
		Position = UDim2.fromOffset(0, 48),
		Size = UDim2.new(1, 0, 1, -48),
		BackgroundTransparency = 1,
	}, goods))
end

function Market.open(home: Frame, profile)
	frame = home
	coins = profile.coins
	draw(profile)
end

-- Пришёл новый профиль: перерисовать, если окно открыто.
function Market.refresh(profile)
	if frame and frame.Parent then
		if profile.coins < coins then
			Sfx.play("good")
		end
		coins = profile.coins
		draw(profile)
	end
end

return Market
