-- Лавка в виде книги: ловушки, ауры и окрасы за монеты, пропуска и краска за Robux. Покупку проверяет сервер, здесь только витрина.
-- Сама книга и её движения в Tome.luau, здесь то, что написано на страницах. Страница 275 на 312.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Tome = require(script.Parent.Tome)
local Ui = require(script.Parent.Ui)
local Data = require(ReplicatedStorage.Shared.Data)
local Pets = require(ReplicatedStorage.Shared.Pets)
local Shop = require(ReplicatedStorage.Shared.Shop)

local ProfileEvent = ReplicatedStorage.ProfileEvent

local Market = {}

local TABS = { "Ловушки", "Ауры", "Окрасы", "Robux" }

local window: Instance? = nil
local tab = 1
local petId, paintId = nil :: number?, Data.paints[1].id -- что примеряем на вкладке окрасов
local coins = 0
local latest: any = nil -- профиль, который сейчас нарисован
local prices: { [string]: any } = {} -- [товар] = цена в Robux или false, если он не продаётся. nil: Roblox ещё не ответил

local draw

local function at(x: number, y: number, w: number, h: number): { [string]: any }
	return { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h) }
end

-- Строка чернилами. left: прижать к левому краю.
local function write(box, words: string, size: number, color: Color3, page, left: boolean?): TextLabel
	box.Text, box.TextColor3 = words, color
	box.TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center
	return Ui.text(box, size, page)
end

-- Черта с ромбом посередине
local function rule(y: number, page)
	for _, part in { { 40, 88 }, { 147, 88 }, { 134, 7 } } do
		local gem = part[2] == 7
		Ui.make("Frame", {
			Position = UDim2.fromOffset(part[1], if gem then y - 3 else y),
			Size = UDim2.fromOffset(part[2], if gem then 7 else 1),
			BackgroundColor3 = Tome.line,
			Rotation = if gem then 45 else 0,
		}, page)
	end
end

local function heading(words: string, page)
	write(at(20, 16, 235, 25), words, 18, Tome.head, page)
	rule(44, page)
end

local function purse(page)
	Ui.icon("coin", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(126, 17), Size = UDim2.fromOffset(23, 23) }, page)
	write(at(132, 16, 120, 25), tostring(coins), 18, Tome.head, page, true)
	rule(44, page)
end

local function note(words: string, page)
	local label = write(at(24, 267, 227, 28), words, 11, Tome.soft, page)
	label.TextWrapped = true
end

local function buyButton(price: number, props, size: number, parent, onClick: () -> ())
	local enough = coins >= price
	props.BackgroundColor3 = if enough then Ui.green else Ui.button
	props.Text = if enough then `Купить за {price}` else `{price}: не хватает {price - coins}`
	return Ui.click(props, size, parent, if enough then onClick else nil, { icon = "coin" })
end

-- Светлая подложка с золотой каймой: выбранное и надетое
local function mark(props, page)
	props.BackgroundColor3, props.BackgroundTransparency, props.ZIndex = Color3.fromRGB(255, 207, 106), 0.7, 0
	local back = Ui.make("Frame", props, page)
	Ui.corner(back, 6)
	Ui.make("UIStroke", { Color = Color3.fromRGB(200, 135, 44), Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, back)
end

local function blend(colors: { string }): ColorSequence
	local points = {}
	for index, color in colors do
		points[index] = ColorSequenceKeypoint.new((index - 1) / (#colors - 1), Color3.fromHex(color))
	end
	return ColorSequence.new(points)
end

-- Шар с пылью внутри: так светится аура
local function orb(aura, props, parent)
	props.BackgroundColor3 = Color3.fromRGB(13, 11, 22)
	local ball = Ui.make("Frame", props, parent)
	Ui.corner(ball, 60)
	Ui.make("UIStroke", { Color = Ui.bronze, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ball)
	local whole = function(size: number, color: Color3)
		return { AnchorPoint = Vector2.one / 2, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(size, size), ImageColor3 = color }
	end
	local from, to = Color3.fromHex(aura.from), Color3.fromHex(aura.to)
	if Tome.picture("glow", whole(1.1, to), ball) then
		Tome.picture("glow", whole(1.1, to), ball)
		Tome.picture("glow", whole(0.62, from), ball)
		local dust = Tome.picture("dust", whole(1, from:Lerp(Ui.white, 0.5)), ball) :: any
		TweenService:Create(dust, TweenInfo.new(16, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = 360 }):Play()
	else
		ball.BackgroundColor3 = Ui.white
		Ui.make("UIGradient", { Color = blend({ aura.from, aura.to }), Rotation = 60 }, ball)
	end
end

-- Клякса краски
local function blot(paint, props, parent)
	local colors = blend({ paint.light, paint.mid, paint.dark })
	local drop = Tome.picture("blot", props, parent)
	if not drop then
		props.BackgroundColor3 = Ui.white
		drop = Ui.make("Frame", props, parent)
		Ui.corner(drop, 30)
	end
	Ui.make("UIGradient", { Color = colors, Rotation = 55 }, drop)
end

local function trapPicture(trap, props, parent)
	if not Tome.picture(`big{trap.id}`, props, parent) then
		Ui.icon(`trap{trap.id}`, props, parent)
	end
end

local tabs: { (any, Frame, Frame) -> () } = {}

tabs[1] = function(profile, left, right)
	heading("Ловушки", left)
	purse(right)
	for index, trap in Data.traps do
		local page = if index == 1 then left else right
		Tome.picture("ring", { Position = UDim2.fromOffset(80, 50), Size = UDim2.fromOffset(115, 115), ImageColor3 = Tome.line, ImageTransparency = 0.2 }, page)
		trapPicture(trap, at(101, 71, 73, 73), page)
		write(at(20, 166, 235, 22), trap.name, 17, Tome.ink, page)
		write(at(20, 187, 235, 17), `Шанс поймать больше в {trap.mul} раза`, 13, Tome.soft, page)
		write(at(20, 203, 235, 18), `У вас: {profile.traps[trap.id] or 0}`, 14, Tome.soft, page)
		buyButton(trap.price, at(38, 223, 199, 44), 17, page, function()
			ProfileEvent:FireServer("trap", trap.id)
		end)
	end
	note("Действуют на обычных и редких существ", left)
	note("Простые ловушки бесплатны, ими ловится любое существо", right)
end

tabs[2] = function(profile, left, right)
	heading("Ауры", left)
	purse(right)
	for index, aura in Data.auras do
		if aura.pass then
			break -- особые в конце списка, они в разделе Robux
		end
		local page, y = if index <= 3 then left else right, 48 + (index - 1) % 3 * 73
		local worn = profile.aura == aura.id
		if worn then
			mark(at(17, y, 241, 72), page)
		end
		orb(aura, at(24, y + 9, 54, 54), page)
		write(at(88, y + 2, 164, 22), aura.name, 15, Tome.ink, page, true)
		local box: any = at(87, y + 25, 166, 44)
		local function send()
			ProfileEvent:FireServer("aura", aura.id)
		end
		if profile.auras[aura.id] then
			box.Text = if worn then "Снять" else "Надеть"
			box.BackgroundColor3 = if worn then Ui.button else Ui.green
			Ui.click(box, 15, page, send)
		else
			buyButton(aura.price, box, 15, page, send)
		end
	end
	note("Аура светится вокруг вашего спутника и бойцов", left)
	note("Её видят все игроки, на силу она не влияет", right)
end

tabs[3] = function(profile, left, right)
	-- сначала отряд, потом остальные
	local order = table.clone(profile.team)
	for _, pet in profile.pets do
		if not table.find(order, pet.id) then
			table.insert(order, pet.id)
		end
	end
	local place = table.find(order, petId) or 1
	petId = order[place]
	local pet = Pets.find(profile, petId)
	local paint = Shop.find(Data.paints, paintId)

	heading("Окрасы", left)
	purse(right)
	local niche = Ui.niche(Data.species[pet.species].family, at(64, 50, 147, 156), left)
	Ui.portrait(pet.species, { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8) }, niche, paintId, pet.stage)
	write(at(20, 207, 235, 21), Ui.title(pet), 15, Tome.ink, left)
	write(at(20, 227, 235, 18), `Сейчас: {if pet.paint then Shop.find(Data.paints, pet.paint).name else "родной цвет"}`, 13, Tome.soft, left)
	for index, words in { "<", ">" } do
		local box: any = at(if index == 1 then 18 else 215, 104, 42, 48)
		box.Text = words
		local turn = Ui.click(box, 26, left, if #order > 1
			then function()
				petId = order[(place - 1 + (if index == 1 then -1 else 1)) % #order + 1]
				draw(profile)
			end
			else nil, { icon = "arrow", alone = true })
		if index == 1 then
			turn.arrow.Rotation = 180
		end
	end
	if pet.paint then
		local box: any = at(58, 249, 159, 44)
		box.Text = "Вернуть родной"
		Ui.click(box, 14, left, function()
			ProfileEvent:FireServer("paint", petId, nil)
		end)
	end

	for index, item in Data.paints do
		local x, y = 17 + (index - 1) % 2 * 121, 49 + (index - 1) // 2 * 51
		local box: any = at(x, y, 120, 49)
		box.Text, box.TextTransparency, box.BackgroundTransparency, box.ZIndex = item.name, 1, 1, 2
		Ui.make("TextButton", box, right).Activated:Connect(function()
			paintId = item.id
			draw(profile)
		end)
		if item.id == paintId then
			mark(at(x, y, 120, 49), right)
		end
		blot(item, at(x + 2, y + 6, 37, 37), right)
		write(at(x + 40, y + 8, 79, 33), item.name, 13, if item.id == paintId then Tome.head else Tome.ink, right, true)
	end
	local flask = pet.paint ~= paintId and (profile.flasks > 0 or pet.flask)
	local box: any = at(38, if flask then 205 else 224, 199, 44)
	if pet.paint == paintId then
		box.Text = "Уже перекрашен"
		Ui.click(box, 16, right)
	else
		buyButton(paint.price, box, 16, right, function()
			ProfileEvent:FireServer("paint", petId, paintId)
		end)
	end
	if flask then
		local other: any = at(38, 251, 199, 44)
		other.BackgroundColor3 = Ui.bronze
		other.Text = if profile.flasks > 0 then `За флакон, у вас {profile.flasks}` else "Флаконом с этого окраса"
		Ui.click(other, 14, right, function()
			ProfileEvent:FireServer("paint", petId, paintId, true)
		end, { icon = "flask" })
	end
end

local function robuxButton(item, profile, box, page)
	local own, price = item.pass and profile.passes[item.id], prices[item.id]
	box.BackgroundColor3 = Ui.green
	box.Text = if own then "Куплено" elseif price == false then "Скоро" elseif price then `{price} Robux` else "Купить"
	Ui.click(box, 17, page, if own or price == false
		then nil
		else function()
			if item.pass then
				MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, item.product)
			else
				MarketplaceService:PromptProductPurchase(Players.LocalPlayer, item.product)
			end
		end)
end

tabs[4] = function(profile, left, right)
	-- слева место для существ и флакон, справа свита с тремя особыми аурами
	for index, goods in
		{
			{ id = "Storage", icon = "claw", state = `Занято {#profile.pets} из {Pets.limit(profile)}` },
			{ id = "Flask", icon = "flask", state = `У вас: {profile.flasks}. Красить в разделе «Окрасы»` },
		}
	do
		local item, y = Shop.find(Data.robux, goods.id), 16 + (index - 1) * 142
		Ui.icon(goods.icon, at(20, y + 16, 50, 50), left)
		write(at(20, y, 235, 20), item.name, 16, Tome.head, left)
		write(at(76, y + 19, 179, 43), item.about, 12, Tome.soft, left).TextWrapped = true
		write(at(20, y + 61, 235, 17), goods.state, 12, Tome.ink, left)
		robuxButton(item, profile, at(38, y + 79, 199, 44), left)
	end
	rule(149, left)

	local court = Shop.find(Data.robux, "Court")
	heading(court.name, right)
	write(at(24, 50, 227, 32), court.about, 12, Tome.soft, right).TextWrapped = true
	local row = 0
	for _, aura in Data.auras do
		if aura.pass then
			local worn = profile.aura == aura.id
			local y, box = 85 + row * 48, nil :: any
			orb(aura, at(22, y + 3, 38, 38), right)
			box = at(68, y, 186, 44)
			box.BackgroundColor3 = if worn then Ui.green else Ui.button
			box.Text = if worn then `{aura.name}: надета` else aura.name
			local _, words = Ui.click(box, 14, right, if profile.passes.Court
				then function()
					ProfileEvent:FireServer("aura", aura.id)
				end
				else nil)
			words.TextTransparency = 0 -- до покупки не нажать, но прочесть нужно
			row += 1
		end
	end
	robuxButton(court, profile, at(38, 243, 199, 44), right)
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
	if not window or not window.Parent then
		return
	end
	local pages = Tome.pages()
	for _, page in pages do
		Ui.clear(page)
	end
	tabs[tab](profile, pages[1], pages[2])
end

-- home: пустое окно на весь экран, from: откуда вылетает книга.
function Market.open(home: Frame, from: Vector2, profile, onClose: () -> ())
	window, latest, coins = home, profile, profile.coins
	askPrices()
	Tome.open(home, from, tab, TABS, function(index)
		if index ~= tab then
			tab = index
			Tome.turn(tab)
		end
	end, onClose, function()
		draw(latest)
	end)
end

-- Что купили: как это нарисовать в круге знаков, название и строка под ним. Ничего не купили: nil.
local function bought(old, new): (((Frame) -> ())?, string, string)
	local whole = { Size = UDim2.fromScale(1, 1) }
	for _, trap in Data.traps do
		local have = new.traps[trap.id] or 0
		if have > (old.traps[trap.id] or 0) and new.coins < old.coins then
			return function(home)
				trapPicture(trap, whole, home)
			end, trap.name, `Теперь у вас: {have}`
		end
	end
	for _, aura in Data.auras do
		if new.auras[aura.id] and not old.auras[aura.id] then
			return function(home)
				orb(aura, whole, home)
			end, aura.name, "Аура ваша навсегда"
		end
	end
	local pet, before = Pets.find(new, petId), Pets.find(old, petId)
	if pet and before and pet.paint and pet.paint ~= before.paint then
		return function(home)
			Ui.portrait(pet.species, { AnchorPoint = Vector2.one / 2, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.5, 1.5) }, home, pet.paint, pet.stage)
		end, `{Shop.find(Data.paints, pet.paint).name} окрас`, Ui.title(pet)
	end
	for _, item in Data.robux do
		local flask = item.id == "Flask" and new.flasks > old.flasks and pet and before and pet.paint == before.paint
		if flask or item.pass and new.passes[item.id] and not old.passes[item.id] then
			return function(home)
				Ui.icon(if flask then "flask" elseif item.id == "Storage" then "claw" else "star", whole, home)
			end, item.name, if flask then `Теперь у вас: {new.flasks}` else "Куплено навсегда"
		end
	end
	return nil, "", ""
end

-- Пришёл новый профиль: перерисовать, если книга открыта, и показать покупку.
function Market.refresh(profile)
	if window and window.Parent then
		local picture, title, line = bought(latest, profile)
		coins = profile.coins
		draw(profile)
		if picture then
			Tome.celebrate(picture, title, line)
		end
	end
end

return Market
