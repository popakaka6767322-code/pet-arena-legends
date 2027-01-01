-- Ловля на экране: кольцо, по которому затягивают сетку, полоса дикого питомца и карточка пойманного.
-- Кто пойман и когда нажимать, решает Hunt.luau.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Hunt = require(script.Parent.Hunt)
local Screen = require(script.Parent.Screen)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)
local Data = require(ReplicatedStorage.Shared.Data)

local Catch = {}

-- Редкость словом: { про него, про неё }
local WORDS = { { "Обычный", "Обычная" }, { "Редкий", "Редкая" }, { "Эпический", "Эпическая" }, { "Легендарный", "Легендарная" } }
function Catch.color(rarity: number): Color3
	return Color3.fromHex(Data.rarities[rarity].color)
end
function Catch.word(beast): string
	return WORDS[beast.rarity][if Hunt.heroes[beast.species].she then 2 else 1]
end

-- Кольцо

local SIDE = 150 -- до такого размера должно сжаться кольцо
local GOLD, WHITE, RED = Color3.fromRGB(255, 214, 90), Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 92, 72)
local hold = Ui.make("TextButton", { AnchorPoint = Vector2.one / 2, Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(330, 330), BackgroundTransparency = 1, Text = "", Visible = false, ZIndex = 6 }, Ui.gui)
hold.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch then -- на телефоне можно бить прямо по кольцу
		Screen.press("net")
	end
end)
local function circle(side: number, thick: number, color: Color3, fill: number): (Frame, UIStroke)
	local frame = Ui.make("Frame", { AnchorPoint = Vector2.one / 2, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(side, side), BackgroundColor3 = Color3.fromRGB(10, 10, 20), BackgroundTransparency = fill, ZIndex = 6 }, hold)
	Ui.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, frame)
	return frame, Ui.make("UIStroke", { Thickness = thick, Color = color, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, frame)
end
local _, rim = circle(SIDE, 7, WHITE, 0.9) -- почти прозрачный: внутри виден пойманный
local ring, edge = circle(SIDE * 3, 5, GOLD, 1)
local badge = Ui.make("Frame", { AnchorPoint = Vector2.one / 2, Position = UDim2.new(0.5, 0, 0.5, SIDE / 2), Size = UDim2.fromOffset(if Screen.touch then 74 else 42, 42), BackgroundColor3 = Color3.fromRGB(24, 20, 34), ZIndex = 7 }, hold)
Ui.corner(badge, 21)
local badgeRim = Ui.make("UIStroke", { Thickness = 4, Color = WHITE }, badge)
local key = Ui.text({ AnchorPoint = Vector2.one / 2, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -10, 0, 30), Text = if Screen.touch then "ЖМИ" else "F", ZIndex = 8 }, 27, badge)
local verdict = Ui.text({ AnchorPoint = Vector2.one / 2, Position = UDim2.new(0.5, 0, 0.5, -SIDE / 2 - 28), Size = UDim2.fromOffset(300, 36), Text = "", ZIndex = 7 }, 30, hold)
Ui.outline(verdict, 3)
local verdictRim = verdict:FindFirstChildOfClass("UIStroke") :: UIStroke
local line = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, SIDE / 2 + 32), Size = UDim2.fromOffset(300, 18), BackgroundTransparency = 1, ZIndex = 7 }, hold)
Ui.make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 7) }, line)
local pips = {}
local function pip(index: number): Frame
	if not pips[index] then
		pips[index] = Ui.make("Frame", { Size = UDim2.fromOffset(15, 15), Rotation = 45, LayoutOrder = index, ZIndex = 7 }, line)
		Ui.make("UIStroke", { Color = Color3.fromRGB(16, 12, 20), Thickness = 2 }, pips[index])
	end
	return pips[index]
end
local ropes = Ui.text({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, SIDE / 2 + 56), Size = UDim2.fromOffset(460, 24), Text = "", ZIndex = 7 }, 18, hold)
Ui.outline(ropes, 2)

local SAID = { great = { "Точно!", WHITE }, good = { "Держит!", GOLD }, miss = { "Мимо!", RED } }
local learned = false -- игрок хоть раз попал в такт: подсказка больше не нужна
-- Игрок затянул сетку или промахнулся.
function Catch.pull(kind: string)
	learned = learned or kind ~= "miss"
	verdict.Text, verdict.TextColor3, verdict.TextTransparency, verdictRim.Transparency = SAID[kind][1], SAID[kind][2], 0, 0
	local fade = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(verdict, fade, { TextTransparency = 1 }):Play()
	TweenService:Create(verdictRim, fade, { Transparency = 1 }):Play()
	rim.Color, rim.Thickness = SAID[kind][2], if kind == "great" then 18 else 12
	TweenService:Create(rim, TweenInfo.new(0.35), { Color = WHITE, Thickness = 7 }):Play()
end

local drawn = nil -- какую сетку показываем
-- Каждый кадр. net: сетка из Hunt или nil, at: где на экране пойманный, доли ширины и высоты.
function Catch.draw(net, at: Vector2?)
	local on = net ~= nil and net.on ~= nil
	hold.Visible = on
	if not on then
		drawn = nil
		return
	end
	if at then -- кольцо сжимается вокруг самого пойманного, но не заезжает на кнопки и полосы
		local place = UDim2.fromScale(math.clamp(at.X, 0.36, 0.62), math.clamp(at.Y, 0.4, 0.52))
		hold.Position = if drawn == net then hold.Position:Lerp(place, 0.15) else place
	end
	if drawn ~= net then
		drawn, verdict.TextTransparency, verdictRim.Transparency = net, 1, 1
	end
	local info, color = Hunt.NET, Catch.color(net.on.rarity)
	local left = net.beat - net.time
	local wait = net.lead > 0
	local side = if left > 0 then SIDE * (1 + 1.9 * left / net.beat) else SIDE * (1 + 2.2 * left)
	ring.Size = UDim2.fromOffset(side, side)
	edge.Transparency = if wait then 0.75 else 0
	edge.Color = if wait then color elseif math.abs(left) <= info.best then WHITE elseif left <= info.early then GOLD else color
	edge.Thickness = if not wait and left <= info.early then 9 else 5
	badgeRim.Color = if not wait and left <= info.early then GOLD else WHITE
	key.TextColor3 = badgeRim.Color
	for index = 1, math.max(net.need, #pips) do
		local dot = pip(index)
		dot.Visible = index <= net.need
		dot.BackgroundColor3 = if index <= net.got then GOLD else Color3.fromRGB(44, 44, 62)
	end
	local more = info.slips + 1 - net.slips
	ropes.Text = if not learned and more > 1
		then (if Screen.touch then "Бейте по кольцу, когда оно сожмётся до белого круга" else "Жмите F, когда кольцо сожмётся до белого круга")
		elseif more > 1 then `Сетка выдержит ещё {more - 1} {if more == 2 then "промах" else "промаха"}` else "Сетка вот-вот лопнет!"
	ropes.TextColor3 = if more > 1 then Ui.white else RED
end

-- Полоса того, с кем бой: дикий питомец или вепрь

local bar = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 48), Size = UDim2.new(0.4, 0, 0, 44), BackgroundTransparency = 1, Visible = false }, Ui.gui)
local who = Ui.text({ Size = UDim2.new(1, 0, 0, 20), Text = "" }, 17, bar)
Ui.outline(who, 2)
local life, lifeText = Ui.bar({ Position = UDim2.fromOffset(0, 21), Size = UDim2.new(1, 0, 0, 21) }, 14, bar, Color3.fromRGB(206, 58, 44))
local notch = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(Hunt.NET.weak, 0), Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = Color3.fromRGB(108, 255, 220), ZIndex = 3 }, life.Parent) -- отсюда держит сетка
function Catch.duel(world, beast)
	bar.Visible = beast ~= nil
	if not beast then
		return
	end
	local ripe = Hunt.ripe(world, beast)
	who.Text = if beast.kind == "boss" then `{beast.name}, уровень {beast.level}` else `{beast.name}, уровень {beast.level}. {Catch.word(beast)}`
	who.TextColor3 = if beast.kind == "boss" then RED else Catch.color(beast.rarity)
	life.Size = UDim2.fromScale(math.clamp(beast.hp / beast.max, 0, 1), 1)
	life.BackgroundColor3 = if ripe then Color3.fromRGB(60, 190, 160) elseif beast.fury then Color3.fromRGB(236, 84, 30) else Color3.fromRGB(206, 58, 44)
	notch.Visible = ripe ~= nil
	lifeText.Text = if beast.net then "Держите сетку!"
		elseif beast.down then "Без сил! Бросайте сетку"
		elseif ripe then (if Screen.touch then "Бросайте сетку!" else "Бросайте сетку: F")
		elseif beast.fury then "В ярости"
		else ""
end

-- Карточка пойманного. level: каким он будет у игрока, lines: что умеет. Ждёт кнопки, отвечает true: превратиться в него.
function Catch.card(beast, level: number, fresh: boolean, lines: { string }, same: boolean): boolean
	Screen.open = true
	local color, hero = Catch.color(beast.rarity), Hunt.heroes[beast.species]
	local dim = Ui.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(6, 6, 16), BackgroundTransparency = 1, ZIndex = 7 }, Ui.gui)
	TweenService:Create(dim, TweenInfo.new(0.3), { BackgroundTransparency = 0.35 }):Play()
	local page = Ui.window(UDim2.new(0.74, 0, 0, 340), Ui.gui, if fresh then "Новый питомец!" else "Питомец стал лучше!")
	local panel = page.Parent :: Frame
	panel.ZIndex = 9
	local grow = Ui.make("UIScale", { Scale = 0.6 }, panel)
	TweenService:Create(grow, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Scale = 1 }):Play()

	local left = Ui.make("Frame", { Size = UDim2.new(0.44, 0, 1, 0), BackgroundTransparency = 1, ClipsDescendants = true }, page)
	local wheel = Ui.make("Frame", { AnchorPoint = Vector2.one / 2, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1 }, left)
	for index = 1, 9 do -- прямые лучи света за питомцем
		local ray = Ui.make("Frame", { AnchorPoint = Vector2.one / 2, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(if index % 2 == 0 then 22 else 38, 460), Rotation = index * 20, BackgroundColor3 = color }, wheel)
		Ui.make("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 1) }) }, ray)
	end
	local spin = RunService.RenderStepped:Connect(function(dt)
		wheel.Rotation += dt * 14
	end)
	Ui.portrait(beast.species, { Size = UDim2.fromScale(1, 1), ZIndex = 2 }, left)

	local right = Ui.make("Frame", { Position = UDim2.fromScale(0.46, 0), Size = UDim2.fromScale(0.54, 1), BackgroundTransparency = 1 }, page)
	local function write(y: number, high: number, text: string, size: number, paint: Color3?)
		return Ui.text({ Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, high), Text = text, TextColor3 = paint or Ui.white, TextXAlignment = Enum.TextXAlignment.Left }, size, right)
	end
	write(0, 32, `{hero.name}, уровень {level}`, 27, Ui.gold)
	write(34, 24, `{Catch.word(beast)}  {string.rep("★", beast.rarity)}{string.rep("☆", #Hunt.RARITY - beast.rarity)}`, 20, color)
	local more = math.round((Hunt.RARITY[beast.rarity].gift - 1) * 100)
	write(62, 20, if more > 0 then `Сильнее и крепче обычного на {more}%` else "Поймайте такого же, но реже: он сильнее", 15, Color3.fromRGB(176, 182, 214))
	for index, text in lines do
		write(68 + index * 24, 22, text, 15)
	end
	local answer = Instance.new("BindableEvent")
	local function button(index: number, text: string, paint: Color3, value: boolean)
		Ui.click({ AnchorPoint = Vector2.new(0, 1), Position = UDim2.new((index - 1) * 0.5, if index == 1 then 0 else 6, 1, 0), Size = UDim2.new(0.5, -6, 0, 46), BackgroundColor3 = paint, Text = text }, 17, right, function()
			answer:Fire(value)
		end)
	end
	if same then
		button(1, "Дальше", Ui.green, false)
	else
		button(1, "Превратиться", Ui.green, true)
		button(2, "Не сейчас", Ui.button, false)
	end
	task.spawn(function()
		for index = 1, beast.rarity do
			task.wait(0.13)
			Sfx.play("good", 1 + index * 0.18)
		end
	end)
	local chosen = answer.Event:Wait()
	spin:Disconnect()
	dim:Destroy()
	panel:Destroy()
	Screen.open = false
	return chosen
end

return Catch
