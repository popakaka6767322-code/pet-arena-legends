-- Кирпичики интерфейса: кнопки, надписи, окна. Рассчитано на телефон.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Creature = require(script.Parent.Creature)
local Sfx = require(script.Parent.Sfx)
local Data = require(ReplicatedStorage.Shared.Data)

local Ui = {}

Ui.panel = Color3.fromRGB(28, 25, 46)
Ui.card = Color3.fromRGB(44, 40, 70)
Ui.button = Color3.fromRGB(70, 64, 108)
Ui.green = Color3.fromRGB(60, 150, 88)
Ui.red = Color3.fromRGB(172, 62, 66)
Ui.gold = Color3.fromRGB(236, 190, 96)
Ui.white = Color3.new(1, 1, 1)
Ui.muted = Color3.fromRGB(184, 180, 212)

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

function Ui.border(parent, color: Color3?, thickness: number?)
	Ui.make("UIStroke", {
		Color = color or Ui.gold,
		Thickness = thickness or 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, parent)
end

function Ui.text(props, maxSize: number, parent): TextLabel
	local label = Ui.make("TextLabel", {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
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

function Ui.click(props, maxSize: number, parent, onClick: (() -> ())?): TextButton
	local result = Ui.make("TextButton", {
		BackgroundColor3 = Ui.button,
		Font = Enum.Font.GothamBold,
		TextColor3 = Ui.white,
		TextScaled = true,
	})
	for key, value in props do
		result[key] = value
	end
	Ui.corner(result)
	Ui.make("UIPadding", {
		PaddingLeft = UDim.new(0, 5),
		PaddingRight = UDim.new(0, 5),
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 4),
	}, result)
	Ui.make("UITextSizeConstraint", { MaxTextSize = maxSize, MinTextSize = 8 }, result)
	if onClick then
		result.Activated:Connect(function()
			Sfx.play("click")
			onClick()
		end)
	else
		result.Active = false
		result.AutoButtonColor = false
		result.BackgroundTransparency = 0.55
		result.TextTransparency = 0.45
	end
	result.Parent = parent
	return result
end

function Ui.window(size: UDim2, parent): Frame
	local frame = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = size,
		BackgroundColor3 = Ui.panel,
		ZIndex = 5,
	}, parent)
	Ui.corner(frame, 14)
	Ui.border(frame)
	return frame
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

-- Имя со знаком сияющего, звезда за каждое пробуждение и уровень.
function Ui.title(pet): string
	return `{if pet.shiny then "✨ " else ""}{Data.species[pet.species].name}{string.rep("★", pet.stage or 0)}, ур. {pet.level}`
end

-- Картинка существа для карточки.
function Ui.portrait(species: string, props, parent, paint: string?, stage: number?): ViewportFrame
	local view = Ui.make("ViewportFrame", {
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
		local height = Creature.data(species).height * Creature.scale(stage)
		local camera = Ui.make("Camera", { FieldOfView = 30 }, view)
		local look = Vector3.new(0, height * 0.52, 0)
		camera.CFrame = CFrame.lookAt(look + Vector3.new(-0.55, 0.18, -0.85).Unit * height * 2.5, look)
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

Ui.gui = Ui.make("ScreenGui", {
	Name = "Game",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, Players.LocalPlayer:WaitForChild("PlayerGui"))

return Ui
