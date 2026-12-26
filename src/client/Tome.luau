-- Книга-лавка: вылетает с прилавка, раскрывается, перелистывается, а при покупке над ней загорается круг знаков.
-- Кадры сняты заранее (models/src/ui/tome.py) и лежат сжатыми на сервере. Пока они не пришли, вместо книги простые светлые листы.
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Creature = require(script.Parent.Creature)
local Sfx = require(script.Parent.Sfx)
local Skin = require(script.Parent.Skin)
local TomeArt = require(script.Parent.TomeArt) :: any
local Ui = require(script.Parent.Ui)

local Tome = {}

-- Чернила на светлой бумаге
Tome.ink = Color3.fromRGB(59, 33, 16)
Tome.soft = Color3.fromRGB(107, 71, 38)
Tome.head = Color3.fromRGB(122, 36, 18)
Tome.line = Color3.fromRGB(122, 74, 30)

local STAGE = Vector2.new(694, 369) -- в этих единицах записаны места в TomeArt
local WHOLE = Vector2.new(680, 320) -- сколько из них обязано поместиться на экран: на телефоне край обложки уходит за него
local PAGE = Vector2.new(275, 312)
local PAGES = { Vector2.new(35, 28.5), Vector2.new(309.8, 28.5) }
local SPINE = Vector2.new(309.8, 184)
local GOLD, WARM, HOT = Color3.fromRGB(255, 217, 138), Color3.fromRGB(255, 160, 64), Color3.fromRGB(255, 240, 200)
local FLIGHT = 9 -- столько первых кадров книга ещё закрыта

local sheets: { Content }? = nil -- картинки из Skins.Tome, когда собраны
local asked = false
local flown = false -- в первый раз книга летит дольше

type Book = {
	names: { string }, -- что написано на закладках
	onTab: (number) -> (),
	onClose: () -> (),
	fill: () -> (), -- пишет на страницах
	stage: Frame, -- всё, что относится к книге
	cover: Frame, -- раскрытая книга: обложка, листы, закладки, печать
	air: Frame, -- искры и знаки над книгой
	pages: { Frame },
	from: Vector2,
	tab: number,
	land: (() -> ())?, -- досрочно закончить начатое перелистывание
	party: Frame?, -- круг знаков при покупке
}
local book: Book? = nil

local function put(label, cell)
	label.ImageContent = (sheets :: { Content })[cell[1]]
	label.ImageRectOffset, label.ImageRectSize = Vector2.new(cell[2], cell[3]), Vector2.new(cell[4], cell[5])
end

local function place(label, cell)
	put(label, cell)
	label.Position, label.Size = UDim2.fromOffset(cell[6], cell[7]), UDim2.fromOffset(cell[8], cell[9])
end

-- Картинка из книги: ring, seal, glow, ray, dust, blot, bigSilver, bigGold, rune1..rune6. Белые красит ImageColor3.
function Tome.picture(name: string, props, parent): ImageLabel?
	if not sheets then
		return nil
	end
	local label = Ui.make("ImageLabel", { Name = name, BackgroundTransparency = 1 })
	put(label, TomeArt[name])
	for key, value in props do
		label[key] = value
	end
	label.Parent = parent
	return label
end

-- Показ на seconds секунд, step получает долю от 0 до 1. Если книгу закрыли, показ просто кончается.
local function play(owner: Instance, seconds: number, step: (number) -> (), done: (() -> ())?)
	local start, link = os.clock(), nil :: RBXScriptConnection?
	step(0)
	link = RunService.PreRender:Connect(function()
		local part = math.min((os.clock() - start) / seconds, 1)
		if part == 1 or not owner.Parent then
			(link :: RBXScriptConnection):Disconnect()
		end
		if owner.Parent then
			step(part)
			if part == 1 and done then
				done()
			end
		end
	end)
end

-- Знак или искра: летит из одной точки в другую и гаснет.
local function fling(home: Frame, name: string, from: Vector2, to: Vector2, size: number, life: number, color: Color3)
	local dot = Tome.picture(name, {
		AnchorPoint = Vector2.one / 2,
		Position = UDim2.fromOffset(from.X, from.Y),
		Size = UDim2.fromOffset(size, size),
		ImageColor3 = color,
		Rotation = math.random(-40, 40),
	}, home)
	if dot then
		TweenService:Create(dot, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(to.X, to.Y),
			Size = UDim2.fromOffset(size * 0.5, size * 0.5),
			ImageTransparency = 1,
			Rotation = math.random(-90, 90),
		}):Play()
		Debris:AddItem(dot, life)
	end
end

-- Сноп знаков и искр. turn: куда летят, в градусах, вверх это -90; wide: насколько в стороны.
local function burst(home: Frame, from: Vector2, count: number, turn: number, wide: number, reach: number)
	for index = 1, count do
		local angle = math.rad(turn + (math.random() - 0.5) * wide)
		local way = Vector2.new(math.cos(angle), math.sin(angle)) * reach * (0.35 + math.random() * 0.65)
		local sign = index % 3 == 0
		fling(
			home,
			if sign then `rune{math.random(6)}` else "glow",
			from + way * 0.3,
			from + way,
			if sign then math.random(22, 38) else math.random(8, 20),
			0.5 + math.random() * 0.6,
			if sign then GOLD elseif index % 2 == 0 then HOT else WARM
		)
	end
end

local function sheetAt(parent, side: number, layer: number): Frame
	return Ui.make("Frame", {
		Name = `Page{side}`,
		Position = UDim2.fromOffset(PAGES[side].X, PAGES[side].Y),
		Size = UDim2.fromOffset(PAGE.X, PAGE.Y),
		BackgroundTransparency = 1,
		ZIndex = layer,
	}, parent)
end

-- Чистый лист поверх написанного: тает, и слова будто проступают. Лежит рядом со страницей: её саму могут перерисовать.
local function veil(side: number, cover: Frame): ImageLabel
	local cell = TomeArt[if side == 1 then "left" else "right"]
	local scale = Vector2.new(cell[4] / cell[8], cell[5] / cell[9])
	local corner = (PAGES[side] - Vector2.new(cell[6], cell[7])) * scale
	return Ui.make("ImageLabel", {
		Name = "veil",
		Position = UDim2.fromOffset(PAGES[side].X, PAGES[side].Y),
		Size = UDim2.fromOffset(PAGE.X, PAGE.Y),
		BackgroundTransparency = 1,
		ImageContent = (sheets :: { Content })[cell[1]],
		ImageRectOffset = corner,
		ImageRectSize = PAGE * scale,
		ZIndex = 2, -- как у страниц, но создан позже, поэтому выше
	}, cover)
end

local function melt(label: ImageLabel, seconds: number)
	TweenService:Create(label, TweenInfo.new(seconds), { ImageTransparency = 1 }):Play()
	Debris:AddItem(label, seconds)
end

-- Место под книгу посреди экрана: на любом экране она одинаковая, только крупнее или мельче.
local function stageIn(home: Instance): any
	local stage = Ui.make("Frame", {
		Name = "Tome",
		AnchorPoint = Vector2.one / 2,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(STAGE.X, STAGE.Y),
		BackgroundTransparency = 1,
		ZIndex = 5,
	}, home)
	local scale = Ui.make("UIScale", {}, stage)
	local function fit()
		local size = Ui.gui.Size
		scale.Scale = math.min(size.X.Offset / WHOLE.X, size.Y.Offset / WHOLE.Y)
	end
	fit()
	local link = Ui.gui:GetPropertyChangedSignal("Size"):Connect(fit)
	stage.Destroying:Once(function()
		link:Disconnect()
	end)
	return stage
end

-- Кадр полёта, сжатый в scale раз и сдвинутый на shift.
local function frameAt(label, index: number, scale: number, shift: Vector2)
	local cell, middle = TomeArt.fly[index], STAGE / 2
	put(label, cell)
	local corner = middle + (Vector2.new(cell[6], cell[7]) - middle) * scale + shift
	label.Position, label.Size = UDim2.fromOffset(corner.X, corner.Y), UDim2.fromOffset(cell[8] * scale, cell[9] * scale)
end

-- Книга захлопывается и улетает туда, откуда прилетела. Окна уже нет, это только показ.
local function leave(now: Book)
	if not sheets then
		return
	end
	local stage = stageIn(Ui.gui)
	local label = Ui.make("ImageLabel", { BackgroundTransparency = 1 }, stage)
	local way, count = now.from - STAGE / 2, #TomeArt.fly
	Sfx.play("slash", 0.9)
	play(stage, 0.38, function(part)
		local gone = math.max(0, part * 1.6 - 0.6)
		frameAt(label, count - math.min(math.floor(part * count), count - 1), 1 - 0.85 * gone, way * gone * gone)
		label.ImageTransparency = gone ^ 3
	end, function()
		stage:Destroy()
	end)
end

-- Обложка, закладки и печать вокруг страниц.
local function bind(now: Book)
	local cover = now.cover
	for _, child in cover:GetChildren() do
		if not string.find(child.Name, "Page") then
			child:Destroy()
		end
	end
	if sheets then
		for _, side in { "left", "right" } do
			place(Ui.make("ImageLabel", { Name = side, BackgroundTransparency = 1, ZIndex = 0 }, cover), TomeArt[side])
		end
		place(Ui.make("ImageLabel", { Name = "chosen", BackgroundTransparency = 1 }, cover), TomeArt[`on{now.tab}`])
	else
		local board = Ui.make("Frame", { Position = UDim2.fromOffset(16, 12), Size = UDim2.fromOffset(588, 345), BackgroundColor3 = Color3.fromRGB(62, 40, 58), ZIndex = 0 }, cover)
		Ui.corner(board, 8)
		for side, at in PAGES do
			local paper = Ui.make("Frame", { Position = UDim2.fromOffset(at.X, at.Y), Size = UDim2.fromOffset(PAGE.X - 1, PAGE.Y), BackgroundColor3 = Color3.fromRGB(226, 205, 163), ZIndex = 0 }, cover)
			Ui.make("UIGradient", {
				Rotation = if side == 1 then 0 else 180,
				Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(205, 190, 170)),
			}, paper)
		end
	end
	for index, name in now.names do
		local cell = TomeArt[`on{index}`]
		local chosen = index == now.tab
		local button, words = Ui.click({
			Position = UDim2.fromOffset(cell[6] + 4, cell[7] + 7),
			Size = UDim2.fromOffset(cell[8] - 14, cell[9] - 14),
			BackgroundColor3 = if chosen then Ui.bronze else Ui.button,
			TextColor3 = if chosen then Color3.fromRGB(255, 233, 189) else Ui.white,
			Text = name,
			ZIndex = 3,
		}, 14, cover, function()
			now.onTab(index)
		end)
		if sheets then -- закладка уже нарисована, от кнопки нужны только слова
			button.body.Visible, button.trim.Visible = false, false
			words.Position, words.Size = UDim2.fromOffset(8, 5), UDim2.new(1, -12, 1, -10)
		end
	end
	local seal = Ui.click({
		AnchorPoint = Vector2.one / 2,
		Position = UDim2.fromOffset(639, 46),
		Size = UDim2.fromOffset(58, 58),
		BackgroundColor3 = Ui.red,
		Text = "X",
		ZIndex = 3,
	}, 18, cover, function()
		now.onClose()
		leave(now)
	end, { icon = "cross", alone = true })
	if sheets then
		for _, child in seal:GetChildren() do
			if child:IsA("GuiObject") then
				child.Visible = false
			end
		end
		Tome.picture("seal", { AnchorPoint = Vector2.one / 2, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) }, seal)
	end
end

-- Прилёт и раскрытие: около секунды в первый раз, дальше быстрее.
local function arrive(now: Book)
	local stage, cover, air = now.stage, now.cover, now.air
	local label = Ui.make("ImageLabel", { Name = "fly", BackgroundTransparency = 1, ZIndex = 2 }, stage)
	local way, middle = now.from - STAGE / 2, STAGE / 2
	local bend = Vector2.new(way.X * 0.9 - 150, way.Y * 0.1 - 70) -- дуга: сперва вверх и вбок, потом к середине
	local last = 0
	local trail = Ui.make("Frame", { Name = "trail", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0 }, stage) -- под книгой
	cover.Visible = false
	local veils = { veil(1, cover), veil(2, cover) }
	Sfx.play("slash", 0.7)
	play(stage, if flown then 0.35 else 0.6, function(part)
		local left = 1 - part
		local shift = way * left * left + bend * (2 * part * left)
		frameAt(label, 1 + math.min(math.floor(part * FLIGHT), FLIGHT - 1), 0.1 + 0.9 * part ^ 1.3, shift)
		label.Rotation = -38 * left * left
		while last < part do
			-- светящаяся дуга там, где книга пролетела, на ней знаки, вокруг искры
			local back = 1 - last
			local at = middle + way * back * back + bend * (2 * last * back)
			local turn = math.random() * 2 * math.pi
			local side = Vector2.new(math.cos(turn), math.sin(turn)) * (60 + 190 * last) -- наружу из-под книги
			fling(trail, "glow", at, at + Vector2.new(0, 8), 60 + 50 * last, 0.75, WARM)
			fling(trail, "glow", at, at + Vector2.new(0, 8), 44 + 20 * last, 0.75, HOT)
			fling(trail, `rune{math.random(6)}`, at + side * 0.6, at + side * 1.2 + Vector2.new(0, 22), 24 + 14 * last, 0.8, GOLD)
			fling(trail, "glow", at - side * 0.6, at - side * 1.3 + Vector2.new(0, 40), math.random(8, 18), 0.7, HOT)
			last += 0.03
		end
	end, function()
		local glow = Tome.picture("glow", { AnchorPoint = Vector2.one / 2, Position = UDim2.fromOffset(SPINE.X, SPINE.Y), ImageColor3 = HOT, ZIndex = 3 }, stage) :: ImageLabel
		local rays = {}
		for index = 1, 9 do
			rays[index] = Tome.picture("ray", { AnchorPoint = Vector2.one / 2, ImageColor3 = GOLD, ZIndex = 3 }, stage)
		end
		Sfx.play("aura", 1.3)
		label.Rotation = 0
		local count, blown = #TomeArt.fly - FLIGHT, false
		play(stage, if flown then 0.32 else 0.45, function(part)
			frameAt(label, FLIGHT + 1 + math.min(math.floor(part * count), count - 1), 1, Vector2.zero)
			local light = math.sin(math.pi * math.min(1, part * 1.05)) -- свет изнутри: вспыхнул и опал
			glow.Size = UDim2.fromOffset(200 + 420 * part, 260 + 260 * part)
			glow.ImageTransparency = 1 - 0.8 * light
			for index, ray in rays do
				local turn = (index - 5) * 17
				local long, up = 330 * part, math.rad(turn - 90)
				ray.Size = UDim2.fromOffset(34 + 40 * part, long)
				ray.Position = UDim2.fromOffset(SPINE.X + math.cos(up) * long / 2, SPINE.Y + 60 + math.sin(up) * long / 2)
				ray.Rotation = turn
				ray.ImageTransparency = 1 - 0.55 * light
			end
			if part > 0.35 and not blown then
				blown = true
				burst(air, SPINE + Vector2.new(0, 40), 42, -90, 130, 300)
			end
		end, function()
			flown = true
			label:Destroy()
			glow:Destroy()
			for _, ray in rays do
				ray:Destroy()
			end
			cover.Visible = true
			for _, blank in veils do
				melt(blank, 0.25)
			end
		end)
	end)
end

-- Открывает книгу в home. from: точка экрана, откуда она вылетает.
function Tome.open(home: Frame, from: Vector2, tab: number, names: { string }, onTab: (number) -> (), onClose: () -> (), fill: () -> ())
	local stage = stageIn(home)
	local function layer(index: number): Frame
		return Ui.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = index }, stage)
	end
	local cover = layer(1)
	local now: Book = {
		names = names,
		onTab = onTab,
		onClose = onClose,
		fill = fill,
		stage = stage,
		cover = cover,
		air = layer(5),
		pages = { sheetAt(cover, 1, 2), sheetAt(cover, 2, 2) },
		from = (from - Vector2.new(Ui.gui.Size.X.Offset, Ui.gui.Size.Y.Offset) / 2) / stage.UIScale.Scale + STAGE / 2,
		tab = tab,
	}
	book = now
	bind(now)
	fill()
	if sheets then
		arrive(now)
	else
		Tome.load()
	end
end

function Tome.pages(): { Frame }
	return (book :: Book).pages
end

-- Другой раздел: лист переворачивается вперёд или назад.
function Tome.turn(tab: number)
	local now = book :: Book
	if now.land then
		now.land()
	end
	local forward, old = tab > now.tab, now.pages
	local lifted, covered = if forward then 2 else 1, if forward then 1 else 2
	now.tab = tab
	now.pages = { sheetAt(now.cover, 1, 2), sheetAt(now.cover, 2, 2) }
	bind(now)
	now.fill()
	old[lifted]:Destroy() -- его место сразу занимает поднятый лист
	if not sheets then
		old[covered]:Destroy()
		return
	end
	local blank = veil(covered, now.cover)
	old[covered].ZIndex = 3
	local sheet = Ui.make("ImageLabel", { Name = "sheet", BackgroundTransparency = 1, ZIndex = 4 }, now.cover)
	local count, shed = #TomeArt.turn, 0
	local function land()
		if now.land then
			now.land = nil
			sheet:Destroy()
			old[covered]:Destroy()
			melt(blank, 0.2)
		end
	end
	now.land = land
	Sfx.play("slash", 1.5)
	play(sheet, 0.42, function(part)
		local index = 1 + math.min(math.floor(part * count), count - 1)
		local cell = TomeArt.turn[if forward then index else count + 1 - index]
		place(sheet, cell)
		if part > shed then -- с края листа сыплются искры
			shed += 0.09
			local edge = Vector2.new(if forward == (part < 0.5) then cell[6] + cell[8] else cell[6], cell[7] + math.random() * cell[9])
			burst(now.air, edge, 4, -90, 200, 60)
		end
	end, land)
end

-- Круг знаков над книгой. draw рисует купленное в квадрате 110 на 110. Повторная покупка сменяет круг.
function Tome.celebrate(draw: (Frame) -> (), title: string, note: string)
	local now = book
	if not now or not now.stage.Parent then
		return
	end
	Sfx.play("good")
	if now.party then
		now.party:Destroy()
	end
	local party = Ui.make("Frame", { Name = "party", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 6 }, now.stage)
	now.party = party
	local center = Vector2.new(SPINE.X, 160)
	local function middle(name: string, size: number, color: Color3, layer: number)
		return Tome.picture(name, {
			AnchorPoint = Vector2.one / 2,
			Position = UDim2.fromOffset(center.X, center.Y),
			Size = UDim2.fromOffset(size, size),
			ImageColor3 = color,
			ZIndex = layer,
		}, party)
	end
	local dark = Ui.make("Frame", { Position = UDim2.fromScale(-1, -1), Size = UDim2.fromScale(3, 3), BackgroundColor3 = Color3.fromRGB(11, 7, 26), BackgroundTransparency = 1, ZIndex = 0 }, party)
	local halo, ring, core = middle("glow", 520, WARM, 1), middle("ring", 250, GOLD, 3), middle("glow", 230, HOT, 3)
	local rays, coins = {}, {}
	if sheets then
		for index = 1, 12 do
			rays[index] = Tome.picture("ray", { AnchorPoint = Vector2.one / 2, ImageColor3 = GOLD, ZIndex = 2 }, party)
		end
		for index = 1, 7 do
			coins[index] = Ui.icon("coin", { AnchorPoint = Vector2.one / 2, Size = UDim2.fromOffset(24 - index, 24 - index), ZIndex = 5, Visible = false }, party)
		end
		burst(party, center, 36, 0, 360, 230)
	end
	local item = Ui.make("Frame", { AnchorPoint = Vector2.one / 2, Position = UDim2.fromOffset(center.X, center.Y), Size = UDim2.fromOffset(110, 110), BackgroundTransparency = 1, ZIndex = 4 }, party)
	local size = Ui.make("UIScale", {}, item)
	draw(item)
	local words = {}
	for index, text in { title, note } do
		local label: any = Ui.text({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromOffset(center.X, 266 + index * 23),
			Size = UDim2.fromOffset(420, 24),
			Text = text,
			TextColor3 = if index == 1 then GOLD else Ui.white,
			ZIndex = 6,
		}, if index == 1 then 21 else 16, party)
		Ui.outline(label, 2.5)
		words[index] = label
	end
	local purse = PAGES[2] + Vector2.new(112, 28) -- отсюда вылетают монеты
	play(party, 1.7, function(part)
		local come, go = math.min(1, part * 5), math.max(0, part * 5 - 4)
		local pop = 1 + 0.35 * math.sin(math.pi * come) -- чуть больше нужного, потом на место
		size.Scale = come * pop * (1 - go)
		dark.BackgroundTransparency = 1 - 0.65 * come * (1 - go)
		for index, label in words do
			label.TextTransparency = 1 - come * (1 - go)
			label.UIStroke.Transparency = label.TextTransparency
		end
		if not (sheets and ring and halo and core) then
			return
		end
		ring.Size = UDim2.fromOffset(250 * come * pop, 250 * come * pop)
		ring.Rotation = part * 70
		ring.ImageTransparency, halo.ImageTransparency, core.ImageTransparency = go, 1 - 0.6 * come * (1 - go), 1 - 0.75 * come * (1 - go)
		for index, ray in rays do
			local turn = index * 30 - part * 25
			local long, up = (if index % 2 == 0 then 190 else 250) * come, math.rad(turn - 90)
			ray.Size = UDim2.fromOffset(46, long)
			ray.Position = UDim2.fromOffset(center.X + math.cos(up) * long / 2, center.Y + math.sin(up) * long / 2)
			ray.Rotation = turn
			ray.ImageTransparency = 1 - 0.5 * come * (1 - go)
		end
		for index, coin in coins do
			local at = part * 3.6 - index * 0.13
			coin.Visible = at > 0 and at < 1
			local spot = purse * (1 - at) ^ 2 + (purse + Vector2.new(70, 60)) * (2 * at * (1 - at)) + center * at * at
			coin.Position = UDim2.fromOffset(spot.X, spot.Y)
			coin.Rotation = at * 200 + index * 40
		end
	end, function()
		party:Destroy()
	end)
end

-- Ждёт, пока погаснет круг знаков.
function Tome.rest()
	while book and book.party and book.party.Parent do
		task.wait(0.1)
	end
end

-- Просит картинки у сервера, один раз за игру. Книга, открытая раньше них, тут же одевается.
function Tome.load()
	if asked then
		return
	end
	asked = true
	task.spawn(function()
		local ok, problem = pcall(function()
			local list = {}
			for index, text in string.split(Skin.fetch("Tome"), "|") do
				list[index] = Skin.art(Creature.decode(text), 1024)
			end
			sheets = list
		end)
		if not ok then
			warn("Книга-лавка не собралась, показываю простые листы.", problem)
		elseif book and book.stage.Parent then
			bind(book)
			book.fill()
		end
	end)
end

return Tome
