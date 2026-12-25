-- Окно магазина: ловушки, ауры и окрасы за монеты, пропуска и краска за Robux. Покупку проверяет сервер, здесь только витрина.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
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
local latest: any = nil -- профиль, который сейчас нарисован
local prices: { [string]: any } = {} -- [товар] = цена в Robux или false, если он не продаётся. nil: Roblox ещё не ответил

local draw

local function buyButton(price: number, props, parent, onClick: () -> ())
	local enough = coins >= price
	props.BackgroundColor3 = if enough then Ui.green else Ui.button
	props.Text = if enough then `Купить за {price}` else `{price}: не хватает {price - coins}`
	return Ui.click(props, 16, parent, if enough then onClick else nil, { icon = "coin" })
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
	Ui.make("UIStroke", { Color = Ui.bronze, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, dot)
end

local function cardAt(position: UDim2, size: UDim2, page): Frame
	local card = Ui.make("Frame", { Position = position, Size = size }, page)
	Ui.skin(card, "card")
	return card
end

local tabs = {}

tabs["Ловушки"] = function(profile, page)
	for index, trap in Data.traps do
		local card = cardAt(UDim2.new((index - 1) * 0.5, if index == 1 then 0 else 5, 0, 0), UDim2.new(0.5, -5, 0.77, 0), page)
		local niche = Ui.niche(nil, { Position = UDim2.fromOffset(12, 12), Size = UDim2.fromOffset(64, 64) }, card)
		Ui.icon("trap" .. trap.id, { Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10) }, niche)
		Ui.text({
			Position = UDim2.fromOffset(86, 12),
			Size = UDim2.new(1, -98, 0, 36),
			Text = trap.name,
			TextColor3 = Color3.fromHex(trap.color),
			TextXAlignment = Enum.TextXAlignment.Left,
		}, 20, card)
		local own = profile.traps[trap.id] or 0
		Ui.text({
			Position = UDim2.fromOffset(86, 50),
			Size = UDim2.new(1, -98, 0, 24),
			Text = `У вас: {own}`,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, 16, card)
		Ui.text({
			Position = UDim2.new(0.04, 0, 0, 78),
			Size = UDim2.new(0.92, 0, 1, -138),
			Text = `Шанс поймать больше в {trap.mul} раза`,
			TextColor3 = Ui.muted,
		}, 16, card)
		buyButton(trap.price, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -12),
			Size = UDim2.new(1, -24, 0, 46),
		}, card, function()
			ProfileEvent:FireServer("trap", trap.id)
		end)
	end
	Ui.text({
		Position = UDim2.fromScale(0.01, 0.8),
		Size = UDim2.fromScale(0.98, 0.2),
		Text = "Действуют на обычных и редких существ. Простые ловушки бесплатны и не кончаются. Любое побеждённое существо ловится и без ловушки",
		TextColor3 = Ui.muted,
		TextWrapped = true,
	}, 15, page)
end

tabs["Ауры"] = function(profile, page)
	for index, aura in Data.auras do
		if aura.pass then
			break -- особые в конце списка, они на вкладке Robux
		end
		local card = cardAt(UDim2.new((index - 1) % 3 / 3, 3, (index - 1) // 3 * 0.445, 0), UDim2.new(1 / 3, -6, 0.43, 0), page)
		local worn = profile.aura == aura.id
		if worn then
			Ui.border(card, Ui.good)
		end
		swatch({ aura.from, aura.to }, { Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(30, 30) }, card)
		Ui.text({
			Position = UDim2.fromOffset(52, 8),
			Size = UDim2.new(1, -62, 0, 34),
			Text = aura.name,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, 17, card)
		local props = {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -8),
			Size = UDim2.new(1, -18, 0, 40),
		}
		local function send()
			ProfileEvent:FireServer("aura", aura.id)
		end
		if profile.auras[aura.id] then
			local button: any = table.clone(props)
			button.Text = if worn then "Снять" else "Надеть"
			button.BackgroundColor3 = if worn then Ui.button else Ui.green
			Ui.click(button, 16, card, send)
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

	local niche = Ui.niche(Data.species[pet.species].family, { Position = UDim2.fromScale(0.075, 0), Size = UDim2.fromScale(0.3, 0.8) }, page)
	Ui.portrait(pet.species, { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8) }, niche, paintId, pet.stage)
	Ui.text({
		Position = UDim2.fromScale(0, 0.82),
		Size = UDim2.fromScale(0.45, 0.18),
		Text = `{Ui.title(pet)}\nСейчас: {if pet.paint then Shop.find(Data.paints, pet.paint).name else "родной цвет"}`,
	}, 15, page)
	for index, words in { "<", ">" } do
		local turn = Ui.click({
			Position = UDim2.fromScale(if index == 1 then 0 else 0.385, 0.28),
			Size = UDim2.fromScale(0.065, 0.24),
			Text = words,
		}, 26, page, if #order > 1
			then function()
				petId = order[(at - 1 + (if index == 1 then -1 else 1)) % #order + 1]
				draw(profile)
			end
			else nil, { icon = "arrow", alone = true })
		if index == 1 then
			turn.arrow.Rotation = 180
		end
	end

	for index, item in Data.paints do
		local button, words = Ui.click({
			Position = UDim2.new(0.48 + (index - 1) % 2 * 0.26, 0, (index - 1) // 2 * 0.24, 0),
			Size = UDim2.fromScale(0.25, 0.22),
			Text = item.name,
		}, 14, page, function()
			paintId = item.id
			draw(profile)
		end)
		if item.id == paintId then
			Ui.border(button)
		end
		words.Position, words.Size = UDim2.fromOffset(34, 5), UDim2.new(1, -42, 1, -10) -- слева кружок
		swatch({ item.dark, item.mid, item.light }, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 10, 0.5, 0),
			Size = UDim2.fromOffset(20, 20),
		}, button)
	end
	local props: any = { Position = UDim2.fromScale(0.48, 0.76), Size = UDim2.fromScale(if pet.paint then 0.36 else 0.51, 0.22) }
	if pet.paint == paintId then
		props.Text = "Уже перекрашен"
		Ui.click(props, 16, page)
	else
		local flask = profile.flasks > 0 or pet.flask
		if flask then
			local half = props.Size.X.Scale / 2
			props.Size = UDim2.fromScale(half - 0.005, 0.22)
			Ui.click({
				Position = UDim2.fromScale(0.48 + half, 0.76),
				Size = UDim2.fromScale(half - 0.01, 0.22),
				BackgroundColor3 = Ui.bronze,
				Text = if profile.flasks > 0 then `За флакон\nу вас {profile.flasks}` else "Флаконом с этого окраса",
			}, 14, page, function()
				ProfileEvent:FireServer("paint", petId, paintId, true)
			end, { icon = "flask" })
		end
		buyButton(paint.price, props, page, function()
			ProfileEvent:FireServer("paint", petId, paintId)
		end)
	end
	if pet.paint then
		Ui.click({ Position = UDim2.fromScale(0.85, 0.76), Size = UDim2.fromScale(0.14, 0.22), Text = "Вернуть родной" }, 13, page, function()
			ProfileEvent:FireServer("paint", petId, nil)
		end)
	end
end

-- Что показать внутри карточки товара за Robux.
local goods = {}

function goods.Storage(profile, card)
	Ui.icon("claw", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.37), Size = UDim2.fromScale(0.5, 0.25) }, card)
	Ui.text({
		Position = UDim2.fromScale(0.06, 0.64),
		Size = UDim2.fromScale(0.88, 0.11),
		Text = `Занято {#profile.pets} из {Pets.limit(profile)}`,
	}, 16, card)
end

function goods.Court(profile, card)
	local row = 0
	for _, aura in Data.auras do
		if aura.pass then
			local worn = profile.aura == aura.id
			local button, words = Ui.click({
				Position = UDim2.new(0.06, 24, 0.36 + row * 0.145, 0),
				Size = UDim2.new(0.88, -24, 0.135, 0),
				BackgroundColor3 = if worn then Ui.green else Ui.button,
				Text = if worn then `{aura.name}: надета` else aura.name,
			}, 13, card, if profile.passes.Court
				then function()
					ProfileEvent:FireServer("aura", aura.id)
				end
				else nil)
			words.TextTransparency = 0 -- до покупки не нажать, но прочесть нужно
			swatch({ aura.from, aura.to }, {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, -24, 0.5, 0),
				Size = UDim2.fromOffset(18, 18),
			}, button)
			row += 1
		end
	end
end

function goods.Flask(profile, card)
	Ui.icon("flask", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.37), Size = UDim2.fromScale(0.5, 0.25) }, card)
	Ui.text({
		Position = UDim2.fromScale(0.06, 0.63),
		Size = UDim2.fromScale(0.88, 0.14),
		Text = `У вас: {profile.flasks}. Красить на вкладке «Окрасы»`,
	}, 14, card)
end

tabs["Robux"] = function(profile, page)
	for index, item in Data.robux do
		local card = cardAt(UDim2.new((index - 1) / #Data.robux, 3, 0, 0), UDim2.new(1 / #Data.robux, -6, 1, 0), page)
		Ui.text({
			Position = UDim2.fromScale(0.06, 0.04),
			Size = UDim2.fromScale(0.88, 0.12),
			Text = item.name,
			TextColor3 = Ui.gold,
		}, 18, card)
		Ui.text({
			Position = UDim2.fromScale(0.06, 0.16),
			Size = UDim2.fromScale(0.88, 0.2),
			Text = item.about,
			TextColor3 = Ui.muted,
			TextWrapped = true,
		}, 14, card)
		goods[item.id](profile, card)
		local own, price = item.pass and profile.passes[item.id], prices[item.id]
		Ui.click({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -8),
			Size = UDim2.new(1, -18, 0.19, 0),
			BackgroundColor3 = Ui.green,
			Text = if own then "Куплено" elseif price == false then "Скоро" elseif price then `{price} Robux` else "Купить",
		}, 20, card, if own or price == false
			then nil
			else function()
				if item.pass then
					MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, item.product)
				else
					MarketplaceService:PromptProductPurchase(Players.LocalPlayer, item.product)
				end
			end)
	end
end

-- Цена бывает разной для разных игроков, поэтому спрашиваем её у Roblox с устройства игрока.
local function askPrices()
	for _, item in Data.robux do
		if item.product == 0 then
			prices[item.id] = false
		elseif prices[item.id] == nil then
			task.spawn(function()
				local success, info = pcall(function()
					return MarketplaceService:GetProductInfoAsync(item.product, if item.pass then Enum.InfoType.GamePass else Enum.InfoType.Product)
				end)
				if success then
					prices[item.id] = info.IsForSale and info.PriceInRobux or false
					draw(latest)
				end
			end)
		end
	end
end

function draw(profile)
	latest = profile
	if not frame or not frame.Parent then
		return
	end
	local home = frame :: Frame
	local old = home:FindFirstChild("Goods")
	if old then
		old:Destroy()
	end
	local goodsPage = Ui.make("Frame", { Name = "Goods", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, home)
	-- Вкладки и кошелёк стоят в строке заголовка, она над местом под содержимое.
	local top = Ui.make("Frame", { Position = UDim2.fromOffset(40, -Ui.HEAD - 2), Size = UDim2.new(1, -96, 0, 37), BackgroundTransparency = 1 }, goodsPage)
	for index, name in { "Ловушки", "Ауры", "Окрасы", "Robux" } do
		Ui.click({
			Position = UDim2.new((index - 1) / 4, -(index - 1) * 29, 0, 0),
			Size = UDim2.new(1 / 4, -34, 1, 0),
			BackgroundColor3 = if name == tab then Ui.bronze else Ui.button,
			Text = name,
		}, 15, top, function()
			tab = name
			draw(profile)
		end)
	end
	local _, purse = Ui.plate({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 108, 1, 0) }, 16, top, "coin")
	purse.Text = tostring(profile.coins)
	purse.TextColor3 = Ui.gold
	tabs[tab](profile, goodsPage)
end

function Market.open(home: Frame, profile)
	frame = home
	coins = profile.coins
	askPrices()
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
