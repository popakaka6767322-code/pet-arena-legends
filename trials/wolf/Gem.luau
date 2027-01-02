--!native
--!optimize 2
-- Гранёный вид экранов пробы 1: срезанные углы, золотая кромка, грани и цвет питомца. Форму рисуют формулы на устройстве игрока.
local TweenService = game:GetService("TweenService")

local Creature = require(script.Parent.Creature)
local IconArt = require(script.Parent.IconArt) :: any
local MoveArt = require(script.Parent.MoveArt) :: any
local Sfx = require(script.Parent.Sfx)
local Skin = require(script.Parent.Skin)
local Ui = require(script.Parent.Ui)

local Gem = {}

Gem.font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
Gem.white = Color3.fromRGB(255, 249, 233)

-- Цвета: низ, середина, верх, обводка
export type Tone = { Color3 }
local function tone(...: string): Tone
	local list = {}
	for index, hex in { ... } do
		list[index] = Color3.fromHex(hex)
	end
	return list
end
Gem.pets = {
	AshWolf = tone("C3322B", "F57B28", "FFE0A0", "7C2C25"),
	RiverDrake = tone("007E86", "12D0C5", "B6FFF0", "005B68"),
	StoneGolem = tone("B0771C", "EFB33C", "D0F9A2", "704810"),
	ShadowPanther = tone("6925A5", "AE55F1", "E1B9FF", "4A176F"),
	Sabertooth = tone("086BAF", "1CBEF0", "AFEFFF", "11487A"),
	StormGriffin = tone("5375B7", "83BAF6", "E4F6FF", "344E83"),
	Cerberus = tone("A82153", "E64A73", "FFB7CF", "671733"),
	FrostBear = tone("3162BE", "60C8FF", "CFF7FF", "233C86"),
	RuneRhino = tone("A64024", "F37B35", "FFD19A", "692A16"),
} :: { [string]: Tone }
Gem.gold = tone("D29028", "F2CA56", "FFF1B6", "8A5414")
Gem.green = tone("3D935B", "7EDD80", "D7FFC6", "23613C")
Gem.red = tone("A3232B", "EC5A4C", "FFC9AE", "651420")
Gem.grey = tone("5F7F9E", "93B4CC", "DCEBF4", "3B5570")
Gem.ranks = { -- цвет редкости
	tone("369B4B", "72DA65", "D4FFC4", "236B42"),
	tone("166CB8", "37BFF1", "D5F9FF", "175B9D"),
	tone("6925A5", "AE55F1", "E1B9FF", "4A176F"),
	tone("B77616", "F5BD33", "FFF3AA", "87520D"),
}
Gem.ink = Color3.fromHex("663A22") -- буквы на золоте

-- Кнопки ударов: соседние оттенки цвета питомца, чтобы не сливались. Рывок, прыжок и сетка у всех одинаковые.
local SHADES: { [string]: { [string]: Tone } } = {
	ShadowPanther = {
		bite = tone("A32C9B", "E968D7", "FFC7F0"),
		heavy = tone("6C30B7", "A98AFA", "E4D9FF"),
		first = tone("5431B3", "8367F4", "D9CFFF"),
		second = tone("A42C79", "EC6CA4", "FFD6EC"),
	},
	Sabertooth = {
		bite = tone("0872B8", "28B8F4", "BAEFFF"),
		heavy = tone("3041AC", "7692F7", "C8DAFF"),
		first = tone("078F9A", "2EC9CC", "B6FFF3"),
		second = tone("266BC5", "65CCFF", "D7F9FF"),
	},
}
local SAME: { [string]: Tone } = {
	dash = tone("3D699E", "6FC9DD", "C8F6FF"),
	jump = tone("4B70B9", "84B9F7", "DEECFF"),
	net = tone("3D935B", "7EDD80", "D7FFC6"),
}
local TURN = { bite = -0.035, heavy = 0.03, first = -0.075, second = 0.065 } -- на какую долю круга сдвинут оттенок
local PLUM = Color3.fromHex("512B6B")
function Gem.shade(species: string, name: string): Tone
	local own = SHADES[species] or {}
	SHADES[species] = own
	local found = SAME[name] or own[name]
	if not found then
		found = {}
		for index = 1, 3 do
			local hue, strong, bright = Gem.pets[species][index]:ToHSV()
			found[index] = Color3.fromHSV((hue + (TURN[name] or 0)) % 1, strong, bright)
		end
		own[name] = found
	end
	found[4] = found[4] or found[1]:Lerp(PLUM, 0.45)
	return found
end

-- Картинки

local function smooth(value: number): number
	return math.clamp(value + 0.5, 0, 1)
end
-- draw отвечает: яркость и видимость точки, от 0 до 1.
local function picture(side: number, draw: (number, number) -> (number, number)): Content
	local pixels = buffer.create(side * side * 4)
	for row = 0, side - 1 do
		if row % 16 == 0 then
			Skin.rest()
		end
		for column = 0, side - 1 do
			local light, seen = draw(column + 0.5, row + 0.5)
			local shade = math.floor(light * 255 + 0.5)
			buffer.writeu32(pixels, (row * side + column) * 4, shade * 0x10101 + math.floor(seen * 255 + 0.5) * 0x1000000)
		end
	end
	return (Skin.image(pixels))
end
-- Насколько точка вышла за восьмиугольник со срезами cut. Внутри меньше нуля.
local function outside(x: number, y: number, side: number, cut: number): number
	local ax, ay = math.abs(x - side / 2), math.abs(y - side / 2)
	return math.max(ax - side / 2, ay - side / 2, (ax + ay - side + cut) * 0.7071)
end

local CUT, FULL = 30, 72 -- в точках картинки: срез угла и вся сторона
local SOFT, PAD = 112, 26 -- мягкое пятно вокруг: сторона и поле
local made: { [string]: Content } = {}
local waiting: { [string]: { (Content) -> () } } = {}
-- Картинка по имени: рисуется один раз, потом достаётся всем, кто просил.
local function ask(name: string, make: () -> Content, use: (Content) -> ())
	if made[name] then
		use(made[name])
	elseif waiting[name] then
		table.insert(waiting[name], use)
	else
		waiting[name] = { use }
		task.spawn(function()
			local ok, result = pcall(make)
			if ok then
				made[name] = result
				for _, give in waiting[name] do
					give(result)
				end
			else
				warn("Картинка кнопок не собралась.", name, result)
			end
			waiting[name] = nil
		end)
	end
end
local function shape(use)
	ask("shape", function()
		return picture(FULL, function(x, y)
			return 1, smooth(-outside(x, y, FULL, CUT))
		end)
	end, use)
end
local function soft(use)
	ask("soft", function()
		return picture(SOFT, function(x, y)
			local far = math.clamp(1 - outside(x - PAD, y - PAD, SOFT - 2 * PAD, CUT * 0.7) / PAD, 0, 1)
			return 1, far * far
		end)
	end, use)
end
-- Четыре большие грани. wide и tall: какую долю ширины и высоты занимает срез угла.
local function facets(wide: number, tall: number, use)
	wide, tall = math.round(wide * 50) / 50, math.round(tall * 50) / 50
	ask(`facets {wide} {tall}`, function()
		local side = 128
		return picture(side, function(x, y)
			x, y = x / side, y / side
			local top = smooth((0.58 - 0.44 * x - y) * side * 0.9)
			local left = smooth((0.52 - 0.34 * y - x) * side * 0.9)
			local near = smooth((0.3 + 0.57 * (1 - y) - x) * side * 0.8)
			local deep = smooth((x + 1.15 * y - 1.66) * side * 0.65)
			local light = top * (0.18 + 0.26 * left) + (1 - top) * near * 0.15
			local dark = (1 - top) * deep * 0.2
			local corner = math.min(x, 1 - x) / math.max(wide, 0.02) + math.min(y, 1 - y) / math.max(tall, 0.02)
			local seen = (light + dark) * smooth((corner - 1) * math.min(wide, tall) * side * 0.7)
			return light / math.max(light + dark, 0.001), seen
		end)
	end, use)
end

-- Полотно под кнопкой или плашкой

local function slice(content: Content?, label: ImageLabel, cut: number)
	label.ScaleType = Enum.ScaleType.Slice
	label.SliceCenter = Rect.new(CUT + 3, CUT + 3, FULL - CUT - 3, FULL - CUT - 3)
	label.SliceScale = math.max(cut, 1) / CUT
	if content then
		label.ImageContent = content
	end
end
local function ramp(low: Color3, middle: Color3, top: Color3): ColorSequence
	return ColorSequence.new({ ColorSequenceKeypoint.new(0, top), ColorSequenceKeypoint.new(0.45, middle), ColorSequenceKeypoint.new(1, low) })
end
local RIM = ramp(Color3.fromHex("E3B556"), Color3.fromHex("FFEAAC"), Color3.fromHex("FFF9E0"))
local READY = ramp(Color3.fromHex("C98A1C"), Color3.fromHex("FFD45E"), Color3.fromHex("FFF6C8"))
local GLOW = Color3.fromHex("FFCF5A")

export type Dress = { paint: (Tone, string?) -> () }
-- Надевает гранёный вид на прямоугольник. size: его размер, нужен граням. cut: срез угла, rim: толщина золота.
-- paint(цвет, как): "cool" остывает, "push" нажата, "hover" под мышью, "ready" горит золотом.
function Gem.dress(object: GuiObject, size: Vector2, cut: number?, rim: number?): Dress
	local own = cut or math.min(size.X, size.Y) * 0.17
	local thick = rim or 2.6
	object.BackgroundTransparency = 1
	local function layer(name: string, inset: number, order: number): ImageLabel
		return Ui.make("ImageLabel", {
			Name = name,
			Position = UDim2.fromOffset(inset, inset),
			Size = UDim2.new(1, -2 * inset, 1, -2 * inset),
			BackgroundTransparency = 1,
			ZIndex = order,
		}, object)
	end
	local glow = layer("glow", -7, -6)
	glow.Position += UDim2.fromOffset(0, 2)
	glow.ScaleType, glow.SliceScale = Enum.ScaleType.Slice, 0.4
	glow.SliceCenter = Rect.new(SOFT / 2 - 3, SOFT / 2 - 3, SOFT / 2 + 3, SOFT / 2 + 3)
	soft(function(content)
		glow.ImageContent = content
	end)
	local deep = thick + 1
	local parts = { line = layer("line", 0, -5), rim = layer("rim", 1, -4), edge = layer("edge", deep, -3), body = layer("body", deep + 1.2, -2) }
	local insets = { line = 0, rim = 1, edge = deep, body = deep + 1.2 }
	for name, label in parts do
		slice(nil, label, own - 0.586 * insets[name])
		shape(function(content)
			label.ImageContent = content
		end)
	end
	local gold = Ui.make("UIGradient", { Rotation = 90, Color = RIM }, parts.rim) :: UIGradient
	local fill = Ui.make("UIGradient", { Rotation = 90 }, parts.body) :: UIGradient
	local shine = layer("facets", insets.body, -1)
	local inner = own - 0.586 * insets.body
	facets(inner / (size.X - 2 * insets.body), inner / (size.Y - 2 * insets.body), function(content)
		shine.ImageContent = content
	end)
	local pulse = nil :: Tween?
	return {
		paint = function(color: Tone, how: string?)
			local low, middle, top, line = color[1], color[2], color[3], color[4]
			if how == "cool" then
				middle, top = middle:Lerp(low, 0.5), top:Lerp(low, 0.36)
			elseif how == "push" then
				middle, top = middle:Lerp(low, 0.48), top:Lerp(low, 0.32)
			elseif how == "hover" then
				low, middle = low:Lerp(middle, 0.3), middle:Lerp(top, 0.3)
			end
			fill.Color = ramp(low, middle, top)
			parts.line.ImageColor3 = line
			parts.edge.ImageColor3 = low:Lerp(line, 0.4)
			gold.Color = if how == "ready" then READY else RIM
			shine.ImageTransparency = if how == "cool" then 0.35 else 0
			local push = insets.body + (if how == "push" then 1.6 else 0)
			parts.body.Position, parts.body.Size = UDim2.fromOffset(push, push), UDim2.new(1, -2 * push, 1, -2 * push)
			if pulse then
				pulse:Cancel()
				pulse = nil
			end
			local wide = if how == "ready" then 12 else 7
			glow.Position, glow.Size = UDim2.fromOffset(-wide, if how == "ready" then -wide else 2 - wide), UDim2.new(1, 2 * wide, 1, 2 * wide)
			glow.ImageColor3 = if how == "ready" then GLOW else line
			glow.ImageTransparency = if how == "ready" then 0 else 0.5
			if how == "ready" then
				pulse = TweenService:Create(glow, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { ImageTransparency = 0.45 })
				;(pulse :: Tween):Play()
			end
		end,
	}
end

-- Плашка: рамка с местом внутри.
function Gem.plate(props, size: Vector2, parent: Instance, color: Tone, cut: number?, rim: number?): (Frame, Dress)
	local frame = Ui.make("Frame", props, parent)
	local dress = Gem.dress(frame, size, cut, rim)
	dress.paint(color)
	return frame, dress
end

-- Надпись. line: цвет обводки букв, без него буквы без обводки.
function Gem.text(props, size: number, parent: Instance, line: Color3?): TextLabel
	props.FontFace = props.FontFace or Gem.font
	props.TextColor3 = props.TextColor3 or Gem.white
	local label = Ui.text(props, size, parent)
	if line then
		Ui.make("UIStroke", { Color = line, Thickness = if size >= 18 then 2 else 1.4 }, label)
	end
	return label
end
function Gem.line(label: TextLabel, color: Color3)
	(label:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = color
end

-- Полоса: пустое место, цвет, блеск сверху
Gem.health = tone("9D365F", "ED4658", "FFAA95")
Gem.growth = tone("B56820", "FFD744", "FFF3B5")
Gem.rage = tone("A76A17", "FFCF41", "FFF7C2")
Gem.foe = tone("2058AF", "31BDEC", "C2F7FF")
Gem.ripe = tone("1D7A5E", "35DDA0", "CFFFE6")
function Gem.fill(fill: Frame, color: Tone)
	local back = (fill.Parent :: Frame).Parent :: Frame
	back.BackgroundColor3 = color[1]
	;(back:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = color[1]:Lerp(Color3.new(), 0.3)
	;(fill:FindFirstChildOfClass("UIGradient") :: UIGradient).Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, color[3]),
		ColorSequenceKeypoint.new(0.13, color[3]),
		ColorSequenceKeypoint.new(0.2, color[2]:Lerp(color[3], 0.25)),
		ColorSequenceKeypoint.new(0.62, color[2]),
		ColorSequenceKeypoint.new(1, color[2]:Lerp(color[1], 0.3)),
	})
end
-- Возвращает заливку, её длину меняют через Size, и надпись поверх.
function Gem.bar(props, size: number, parent: Instance, color: Tone): (Frame, TextLabel)
	local back = Ui.make("Frame", props, parent)
	Ui.corner(back, 3)
	Ui.make("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, back)
	local inside = Ui.make("Frame", { Position = UDim2.fromOffset(1, 1), Size = UDim2.new(1, -2, 1, -2), BackgroundTransparency = 1 }, back)
	local fill = Ui.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1) }, inside)
	Ui.corner(fill, 2)
	Ui.make("UIGradient", { Rotation = 90 }, fill)
	Gem.fill(fill, color)
	return fill, Gem.text({ Position = UDim2.fromOffset(4, 1), Size = UDim2.new(1, -8, 1, -2), Text = "", ZIndex = 4 }, size, back, color[1]:Lerp(Color3.new(), 0.45))
end

-- Кнопка со словами. size: её размер, нужен граням. На золоте буквы тёмные, иначе белые с обводкой.
function Gem.click(props, size: Vector2, high: number, parent: Instance, color: Tone, onClick: () -> ()): (TextButton, TextLabel, Dress)
	local words = props.Text or ""
	props.Text, props.AutoButtonColor, props.BackgroundTransparency = "", false, 1
	local button = Ui.make("TextButton", props, parent)
	local dress = Gem.dress(button, size, math.min(size.Y * 0.2, 10), 2.6)
	local gold = color == Gem.gold
	local label = Gem.text({ Position = UDim2.new(0, 9, 0.5, -high * 0.62), Size = UDim2.new(1, -18, 0, high * 1.24), Text = words, TextColor3 = if gold then Gem.ink else Gem.white, ZIndex = 3 }, high, button, if gold then nil else color[4])
	local function show()
		local state = button.GuiState
		dress.paint(color, if state == Enum.GuiState.Press then "push" elseif state == Enum.GuiState.Hover then "hover" else nil)
	end
	show()
	button:GetPropertyChangedSignal("GuiState"):Connect(show)
	button.Activated:Connect(function()
		Sfx.play("click")
		onClick()
	end)
	return button, label, dress
end

-- Общий значок, одинаковый у всех питомцев: jump, net, swap, flag, lock, tracks
function Gem.icon(name: string, props, parent: Instance): ImageLabel
	local index = (table.find(IconArt.names, name) :: number) - 1
	props.BackgroundTransparency = 1
	local icon = Ui.make("ImageLabel", props, parent)
	icon.ImageRectSize = Vector2.one * IconArt.cell
	icon.ImageRectOffset = Vector2.new(index % 3, index // 3) * IconArt.cell
	ask("icons", function()
		return Skin.art(Creature.decode(IconArt.sheet), IconArt.side)
	end, function(content)
		icon.ImageContent = content
	end)
	return icon
end

-- Рисунок удара на значок. Лист у каждого питомца свой, собирается, когда понадобился.
function Gem.move(species: string, name: string, icon: ImageLabel)
	local index = (table.find(MoveArt.names, name) :: number) - 1
	icon.ImageRectSize = Vector2.one * MoveArt.cell
	icon.ImageRectOffset = Vector2.new(index % 3, index // 3) * MoveArt.cell
	icon:SetAttribute("Pet", species)
	ask(`moves {species}`, function()
		return Skin.art(Creature.decode(MoveArt[species]), MoveArt.side)
	end, function(content)
		if icon:GetAttribute("Pet") == species then
			icon.ImageContent = content
		end
	end)
end

return Gem
