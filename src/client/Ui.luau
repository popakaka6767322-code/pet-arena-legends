-- Кирпичики интерфейса: кнопки, надписи, окна. Рассчитано на телефон.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Art = require(script.Parent.Art)
local Creature = require(script.Parent.Creature)
local Look = require(script.Parent.Look)
local Sfx = require(script.Parent.Sfx)
local Data = require(ReplicatedStorage.Shared.Data)

local Ui = {}

Ui.panel = Color3.fromRGB(20, 22, 36)
Ui.card = Color3.fromRGB(33, 35, 54)
Ui.button = Color3.fromRGB(74, 72, 104)
Ui.green = Color3.fromRGB(58, 132, 78)
Ui.red = Color3.fromRGB(160, 46, 46)
Ui.gold = Color3.fromRGB(240, 196, 104)
Ui.bronze = Color3.fromRGB(168, 112, 40) -- выбранная вкладка и другие золотые кнопки
Ui.white = Color3.fromRGB(246, 240, 226)
Ui.muted = Color3.fromRGB(190, 184, 176)
Ui.good = Color3.fromRGB(140, 236, 140)

Ui.font = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)

function Ui.make(class: string, props, parent: Instance?): any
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

function Ui.corner(parent, radius: number?)
	Ui.make("UICorner", { CornerRadius = UDim.new(0, radius or 10) }, parent)
end

-- Виды рамок. corner: сколько точек картинки занимает угол, он не тянется. color и line: простой вид, если картинок нет.
local SKINS = {
	window = { corner = 124, color = Ui.panel, line = Ui.gold },
	card = { corner = 42, color = Ui.card, line = Ui.bronze },
	slot = { corner = 42, color = Color3.fromRGB(12, 13, 24), line = Color3.fromRGB(92, 74, 52) },
	body = { corner = 42 },
	trim = { corner = 42, line = Ui.gold },
	edge = { corner = 42 },
}

-- Надевает на прямоугольник рисованную рамку. tint красит её, scale меняет толщину.
function Ui.skin(object, kind: string, tint: Color3?, scale: number?): any
	local skin = SKINS[kind]
	object.BackgroundTransparency = 1
	if Look[kind] then
		local side = Art[kind].side
		return Ui.make("ImageLabel", {
			Name = kind,
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ImageContent = Look[kind],
			ImageColor3 = tint or Color3.new(1, 1, 1),
			ScaleType = Enum.ScaleType.Slice,
			SliceCenter = Rect.new(skin.corner, skin.corner, side - skin.corner, side - skin.corner),
			SliceScale = (scale or 1) / 3,
			ZIndex = 0, -- под всем, что лежит внутри
		}, object)
	end
	local plain = Ui.make("Frame", {
		Name = kind,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = if skin.color then 0 else 1,
		BackgroundColor3 = skin.color or Ui.panel,
		ZIndex = 0,
	}, object)
	Ui.corner(plain, 8)
	local line = tint or skin.line
	if line then
		Ui.make("UIStroke", { Color = line, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, plain)
	end
	return plain
end

-- Светящаяся обводка: выбранное, готовое, важное.
function Ui.border(object, color: Color3?): any
	return Ui.skin(object, "edge", color or Ui.gold)
end

-- Значок по имени из Art.luau: coin, trap, Fire и другие.
function Ui.icon(name: string, props, parent): ImageLabel
	local place = (table.find(Art.names, name) :: number) - 1
	local row = Art.icons.side // Art.cell
	local icon = Ui.make("ImageLabel", {
		Name = name,
		BackgroundTransparency = 1,
		ImageRectSize = Vector2.one * Art.cell,
		ImageRectOffset = Vector2.new(place % row, place // row) * Art.cell,
		ScaleType = Enum.ScaleType.Fit,
	})
	if Look.icons then
		icon.ImageContent = Look.icons
	end
	for key, value in props do
		icon[key] = value
	end
	icon.Parent = parent
	return icon
end

function Ui.text(props, maxSize: number, parent): TextLabel
	local label = Ui.make("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = Ui.font,
		TextColor3 = Ui.white,
		TextScaled = true,
	})
	for key, value in props do
		label[key] = value
	end
	Ui.make("UITextSizeConstraint", { MaxTextSize = maxSize, MinTextSize = 8 }, label)
	label.Parent = parent
	return label
end

-- Тёмный контур вокруг букв: для кнопок и надписей прямо поверх мира.
function Ui.outline(label, thickness: number?)
	Ui.make("UIStroke", { Color = Color3.fromRGB(16, 12, 20), Thickness = thickness or 1.5 }, label)
end

-- Плашка с надписью поверх мира. Прятать надо плашку, а слова менять у надписи.
function Ui.plate(props, maxSize: number, parent, icon: string?): (Frame, TextLabel)
	local plate = Ui.make("Frame", props, parent)
	Ui.skin(plate, "card")
	local left = if icon then 34 else 10
	if icon then
		Ui.icon(icon, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 7, 0.5, 0), Size = UDim2.fromOffset(24, 24) }, plate)
	end
	return plate, Ui.text({ Position = UDim2.fromOffset(left, 4), Size = UDim2.new(1, -left - 10, 1, -8), Text = "" }, maxSize, plate)
end

-- Нажатие, звук и отклик: наведённое светлее, нажатое темнее. paint красит вид под нужный цвет.
local function press(button, color: () -> Color3, paint: (Color3) -> (), onClick: (() -> ())?)
	local function show()
		local state, now = button.GuiState, color()
		paint(
			if not onClick
				then now
				elseif state == Enum.GuiState.Press then now:Lerp(Color3.new(), 0.3)
				elseif state == Enum.GuiState.Hover then now:Lerp(Color3.new(1, 1, 1), 0.15)
				else now
		)
	end
	for _, name in { "GuiState", "BackgroundColor3", "Text" } do
		button:GetPropertyChangedSignal(name):Connect(show)
	end
	show()
	button.Active = onClick ~= nil
	if onClick then
		button.Activated:Connect(function()
			Sfx.play("click")
			onClick()
		end)
	end
end

-- Кнопка в золотой оковке. Цвет и слова можно менять прямо у неё: BackgroundColor3 и Text. Без onClick она не нажимается.
-- more: icon значок слева, above значок над словами, alone только значок, note вторая строка мельче, share её доля высоты.
type More = { icon: string?, above: boolean?, alone: boolean?, note: string?, share: number? }
function Ui.click(props, maxSize: number, parent, onClick: (() -> ())?, more: More?): (TextButton, TextLabel)
	local extra: More = more or {}
	local button = Ui.make("TextButton", {
		AutoButtonColor = false,
		BackgroundColor3 = Ui.button,
		BackgroundTransparency = 1,
		TextColor3 = Ui.white,
		TextTransparency = 1, -- слова показывает надпись внутри, она ложится поверх рамки
	})
	for key, value in props do
		button[key] = value
	end
	local body, trim = Ui.skin(button, "body"), Ui.skin(button, "trim")
	Ui.make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(0.47, Color3.fromRGB(222, 222, 222)),
			ColorSequenceKeypoint.new(0.53, Color3.fromRGB(184, 184, 184)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(140, 140, 140)),
		}),
	}, body)
	local alone = extra.alone and Look.icons ~= nil
	local left, top, bottom = 6, 5, if extra.note then extra.share or 0.46 else 0
	if extra.icon and alone then
		Ui.icon(extra.icon, { AnchorPoint = Vector2.one / 2, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -14, 1, -14) }, button)
	elseif extra.icon and extra.above then
		Ui.icon(extra.icon, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5), Size = UDim2.new(1, -20, 1, -27) }, button)
	elseif extra.icon then
		left = 33
		Ui.icon(extra.icon, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(24, 24) }, button)
	end
	local label = Ui.text({
		Position = if extra.above then UDim2.new(0, 5, 1, -23) else UDim2.fromOffset(left, top),
		Size = if extra.above then UDim2.new(1, -10, 0, 18) else UDim2.new(1, -left - 6, 1 - bottom, -2 * top + (if extra.note then 4 else 0)),
		TextColor3 = button.TextColor3,
		Visible = not alone,
	}, maxSize, button)
	Ui.outline(label)
	if extra.note then
		Ui.text({
			Position = UDim2.new(0, left, 1 - bottom, -2),
			Size = UDim2.new(1, -left - 6, bottom, -4),
			Text = extra.note,
			TextTransparency = if onClick then 0.08 else 0.25,
		}, math.max(10, maxSize - 3), button)
	end
	if not onClick then -- недоступная: тёмная рамка и серые слова. Прозрачной не делаем, на светлом полу слова пропадали
		label.TextColor3 = Color3.fromRGB(186, 182, 196)
		if Look.body then
			trim.ImageTransparency = 0.6
		end
	end
	press(button, function()
		return button.BackgroundColor3
	end, function(color)
		label.Text = button.Text
		if not onClick then
			color = color:Lerp(Color3.fromRGB(44, 42, 56), 0.7)
		end
		if Look.body then
			body.ImageColor3 = color
		else
			body.BackgroundTransparency, body.BackgroundColor3 = 0, color
		end
	end, onClick)
	button.Parent = parent
	return button, label
end

-- Карточка, на которую можно нажать: страница книги, строка задания. Внутри пусто.
function Ui.tile(props, parent, onClick: (() -> ())?): TextButton
	local button = Ui.make("TextButton", { AutoButtonColor = false, BackgroundTransparency = 1, Text = "" })
	for key, value in props do
		button[key] = value
	end
	local card = Ui.skin(button, "card")
	press(button, function()
		return Color3.new(1, 1, 1):Lerp(Color3.new(), 0.13) -- запас, чтобы при наведении стать светлее
	end, function(color)
		if Look.card then
			card.ImageColor3 = color
		end
	end, onClick)
	button.Parent = parent
	return button
end

-- Полоса: здоровье, опыт, ход задания. Возвращает заливку, её длину меняют через Size, и надпись поверх.
function Ui.bar(props, maxSize: number, parent, color: Color3): (Frame, TextLabel)
	local back = Ui.make("Frame", props, parent)
	Ui.skin(back, "slot", nil, 0.5)
	local inside = Ui.make("Frame", { Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4), BackgroundTransparency = 1 }, back)
	local fill = Ui.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color }, inside)
	Ui.corner(fill, 2)
	Ui.make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(0.4, Color3.fromRGB(215, 215, 215)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(130, 130, 130)),
		}),
	}, fill)
	local label = Ui.text({ Size = UDim2.fromScale(1, 1), Text = "", ZIndex = 2 }, maxSize, back)
	Ui.outline(label)
	return fill, label
end

-- Золотая черта, к концу тает.
function Ui.rule(props, parent)
	props.BackgroundColor3 = Ui.gold
	local line = Ui.make("Frame", props, parent)
	Ui.make("UIGradient", {
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.25), NumberSequenceKeypoint.new(0.8, 0.25), NumberSequenceKeypoint.new(1, 1) }),
	}, line)
end

Ui.HEAD = 42 -- сколько места сверху занимает заголовок окна

-- Окно в каменной раме. Возвращает место под содержимое и надпись заголовка. Без заголовка содержимому достаётся всё окно.
function Ui.window(size: UDim2, parent, title: string?, icon: string?): (Frame, TextLabel?)
	local frame = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = size,
	}, parent)
	Ui.make("UISizeConstraint", { MaxSize = Vector2.new(840, 450) }, frame) -- на планшете окно не вытягивается
	Ui.skin(frame, "window")
	if Look.stone then -- еле заметные грани камня внутри рамы
		Ui.make("ImageLabel", {
			Name = "stone",
			Position = UDim2.fromOffset(15, 15),
			Size = UDim2.new(1, -30, 1, -30),
			BackgroundTransparency = 1,
			ImageContent = Look.stone,
			ImageColor3 = Color3.fromRGB(120, 130, 190),
			ImageTransparency = 0.9,
			ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(110, 110),
			ZIndex = 0,
		}, frame)
	end
	for _, y in { 0, 1 } do
		Ui.icon("gem", { AnchorPoint = Vector2.one / 2, Position = UDim2.new(0.5, 0, y, if y == 0 then 8 else -8), Size = UDim2.fromOffset(26, 26), ZIndex = 0 }, frame)
	end
	local top = if title then 14 + Ui.HEAD else 17
	local page = Ui.make("Frame", {
		Name = "Page",
		Position = UDim2.fromOffset(19, top),
		Size = UDim2.new(1, -38, 1, -top - 18),
		BackgroundTransparency = 1,
	}, frame)
	if not title then
		return page
	end
	local left = 24
	if icon then
		left = 58
		Ui.icon(icon, { Position = UDim2.fromOffset(21, 16), Size = UDim2.fromOffset(32, 32) }, frame)
	end
	local head = Ui.text({
		Position = UDim2.fromOffset(left, 16),
		Size = UDim2.new(1, -left - 74, 0, 31),
		Text = title,
		TextColor3 = Ui.gold,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, 23, frame)
	Ui.outline(head)
	Ui.rule({ Position = UDim2.fromOffset(20, 50), Size = UDim2.new(1, -40, 0, 1) }, frame)
	return page, head
end

function Ui.clear(frame)
	for _, child in frame:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

-- Чуть темнее, чтобы на кнопках читался белый текст.
function Ui.familyColor(family: string): Color3
	return Color3.fromHex(Data.families[family].color):Lerp(Color3.new(), 0.25)
end

-- Имя со знаком сияющего и звездой за каждое пробуждение.
function Ui.name(pet): string
	return `{if pet.shiny then "✨ " else ""}{Data.species[pet.species].name}{string.rep("★", pet.stage or 0)}`
end

function Ui.title(pet): string
	return `{Ui.name(pet)}, ур. {pet.level}`
end

-- Углубление, подсвеченное снизу цветом стихии: место под существо.
function Ui.niche(family: string?, props, parent): Frame
	local niche = Ui.make("Frame", props, parent)
	Ui.skin(niche, "slot")
	if family then
		local light = Ui.make("Frame", {
			Position = UDim2.fromOffset(3, 3),
			Size = UDim2.new(1, -6, 1, -6),
			BackgroundColor3 = Color3.fromHex(Data.families[family].color),
			ZIndex = 0,
		}, niche)
		Ui.corner(light, 4)
		Ui.make("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 0.92), NumberSequenceKeypoint.new(1, 0.5) }),
		}, light)
	end
	return niche
end

-- Картинка существа для карточки.
function Ui.portrait(species: string, props, parent, paint: string?, stage: number?): ViewportFrame
	local view = Ui.make("ViewportFrame", {
		Name = species,
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(170, 170, 190),
		LightColor = Color3.fromRGB(255, 244, 225),
		LightDirection = Vector3.new(0.4, -1, 0.7),
	})
	for key, value in props do
		view[key] = value
	end
	view.Parent = parent
	task.spawn(function()
		local world = Ui.make("WorldModel", {}, view)
		local camera = Ui.make("Camera", { FieldOfView = 30 }, view)
		local body = Creature.data(species).meshes[1]
		local half = Vector3.new(table.unpack(body.size)) * Creature.scale(stage) / 2
		local middle = Vector3.new(table.unpack(body.center)) * Creature.scale(stage)
		local from = CFrame.lookAt(Vector3.new(-0.55, 0.18, -0.85).Unit, Vector3.zero)
		local function aim() -- отходит ровно настолько, чтобы существо влезло в окошко целиком
			local tall = math.tan(math.rad(15))
			local wide = tall * (if view.AbsoluteSize.Y > 0 then view.AbsoluteSize.X / view.AbsoluteSize.Y else 1)
			local away = 0
			for corner = 0, 7 do
				local sign = Vector3.new(corner % 2, corner // 2 % 2, corner // 4) * 2 - Vector3.one
				local at = from:VectorToObjectSpace(half * sign)
				away = math.max(away, at.Z + 0.97 * math.max(math.abs(at.X) / wide, math.abs(at.Y) / tall)) -- углы коробки пустые
			end
			camera.CFrame = from.Rotation + middle + from.Position * away
		end
		aim()
		view:GetPropertyChangedSignal("AbsoluteSize"):Connect(aim)
		view.CurrentCamera = camera
		local draft: Model?
		local model = Creature.still(species, CFrame.new(), nil, paint, function(ghost)
			draft = ghost
			ghost.Parent = world
		end, stage)
		if not view.Parent then
			model:Destroy()
			return -- окно уже закрыли
		end
		if draft then
			draft:Destroy()
		end
		model.Parent = world
	end)
	return view
end

local EFFECT_WORDS = {
	burn = "поджигает",
	poison = "отравляет",
	slow = "замедляет и ослабляет",
	weaken = "ослабляет врага",
	empower = "усиливает удары",
	haste = "ускоряет, удары сильнее",
	shield = "даёт щит",
	dodge = "уклонение от удара",
	stun = "оглушает",
}

-- Что делает способность, коротко.
function Ui.describe(ability): string
	local words = {}
	if ability.power then
		table.insert(words, `урон {math.round(ability.power * 100)}%`)
	end
	if ability.heal then
		table.insert(words, "лечит")
	end
	if ability.drain then
		table.insert(words, "крадёт здоровье")
	end
	if ability.effect then
		table.insert(words, EFFECT_WORDS[ability.effect])
	end
	if ability.cooldown then
		table.insert(words, `раз в {ability.cooldown + 1} хода`)
	end
	return table.concat(words, ", ")
end

local screen = Ui.make("ScreenGui", {
	Name = "Game",
	ResetOnSpawn = false,
	ClipToDeviceSafeArea = false, -- затемнение под окном доходит до краёв экрана
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, Players.LocalPlayer:WaitForChild("PlayerGui"))

-- Всё нарисовано под телефон. На большом экране интерфейс растёт целиком, поэтому буквы и кнопки не теряются.
Ui.gui = Ui.make("Frame", { Name = "Root", BackgroundTransparency = 1 }, screen)
Ui.scale = Ui.make("UIScale", {}, Ui.gui)
local function fit()
	local size = screen.AbsoluteSize
	local times = math.clamp(math.min(size.X / 960, size.Y / 450), 1, 2.4)
	Ui.scale.Scale = times
	Ui.gui.Size = UDim2.fromOffset(size.X / times, size.Y / times)
end
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()

return Ui
