-- Окно питомцев: слева карточки пойманных, посередине живая модель, справа удары. Вид в Gem.luau.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Catch = require(script.Parent.Catch)
local Creature = require(script.Parent.Creature)
local Gem = require(script.Parent.Gem)
local Hunt = require(script.Parent.Hunt)
local Screen = require(script.Parent.Screen)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)

local Pets = {}

local ALL = { "AshWolf", "StoneGolem", "RiverDrake", "ShadowPanther", "Sabertooth", "StormGriffin", "Cerberus", "FrostBear", "RuneRhino" }
local MOVES = { { "bite", "ЛКМ" }, { "heavy", "ПКМ" }, { "first", "Q" }, { "second", "E" }, { "best", "R" } }
local PLAIN = { bite = "Серия ударов", heavy = "Тяжёлый удар" } -- у них пока нет своих имён
local LEFT = Enum.TextXAlignment.Left

local function clock(seconds: number): string
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end
local function rest(world, hero: string): number
	return math.ceil(Hunt.tired(world, hero))
end
local function word(world, hero: string): string
	return Catch.word({ species = hero, rarity = world.ranks[hero] or 1 })
end

-- Живая модель: сама чуть поворачивается, пальцем или мышью можно повернуть как угодно. Возвращает, чем её остановить.
local function pose(hero: string, parent: GuiObject): () -> ()
	local view = Ui.portrait(hero, { Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 1, -12), Active = true }, parent)
	local middle = Vector3.new(table.unpack(Creature.data(hero).meshes[1].center)) * Creature.scale(nil)
	local home, last, turned, began, from = nil :: CFrame?, nil :: CFrame?, 0, os.clock(), nil :: Vector3?
	local links = {
		view.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				from = input.Position
			end
		end),
		UserInputService.InputChanged:Connect(function(input)
			if from and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				turned -= (input.Position.X - (from :: Vector3).X) * 0.012
				from = input.Position
			end
		end),
		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				from = nil
			end
		end),
		RunService.PreRender:Connect(function()
			local camera = view.CurrentCamera
			if camera then
				if camera.CFrame ~= last then -- портрет сам отошёл так, чтобы питомец влез
					home = camera.CFrame
				end
				local angle = turned + math.sin((os.clock() - began) * 0.6) * 0.45
				camera.CFrame = CFrame.new(middle) * CFrame.Angles(0, angle, 0) * CFrame.new(-middle) * (home :: CFrame)
				last = camera.CFrame
			end
		end),
	}
	return function()
		for _, link in links do
			link:Disconnect()
		end
		view:Destroy()
	end
end

-- Показывает отряд и ждёт выбора. action: слово на главной кнопке. Закрыли: остаётся нынешний питомец.
function Pets.choose(world, title: string, action: string): string
	Screen.open = true
	local now = world.you.species
	local picked = if rest(world, now) == 0 then now else world.pack[1]
	local room = Ui.gui.AbsoluteSize / Ui.scale.Scale
	local large = room.X >= 880 and room.Y >= 420
	local cardSize = if large then Vector2.new(112, 148) else Vector2.new(94, 128)
	local side, gap, top = if large then 256 else 216, 8, if large then 54 else 48
	local low = room.Y - 8
	local answer = Instance.new("BindableEvent")

	local sheet = Ui.make("Frame", { Name = "Pets", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 9 }, Ui.gui)
	local shade = Ui.make("TextButton", { Position = UDim2.fromOffset(-100, -100), Size = UDim2.new(1, 200, 1, 200), BackgroundTransparency = 0.06, BackgroundColor3 = Color3.new(1, 1, 1), AutoButtonColor = false, Text = "", ZIndex = -9 }, sheet) -- закрывает экран охоты, с вырезом сверху
	Ui.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("8FD8F2"), Color3.fromHex("3E7FB8")) }, shade)

	local headSize = Vector2.new(room.X - 20, top - 10)
	local head, headDress = Gem.plate({ Position = UDim2.fromOffset(10, 4), Size = UDim2.fromOffset(headSize.X, headSize.Y) }, headSize, sheet, Gem.pets[picked], 9, 2.8)
	local headText = Gem.text({ Position = UDim2.fromOffset(18, headSize.Y / 2 - 13), Size = UDim2.new(1, -310, 0, 26), Text = title, TextXAlignment = LEFT, FontFace = Ui.font }, if large then 23 else 19, head, Gem.pets[picked][4])
	local tally = Gem.text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -132, 0, headSize.Y / 2 - 9), Size = UDim2.fromOffset(150, 18), Text = `Поймано: {#world.pack} из {#ALL}`, TextXAlignment = Enum.TextXAlignment.Right }, 14, head, Gem.pets[picked][4])
	Gem.click({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Size = UDim2.fromOffset(118, headSize.Y - 4), Text = "Закрыть" }, Vector2.new(118, headSize.Y - 4), 15, head, Gem.red, function()
		answer:Fire(now)
	end)

	-- Карточки
	local wide = cardSize.X * 2 + gap
	local rows = math.ceil(#ALL / 2)
	local list = Ui.make("ScrollingFrame", {
		Position = UDim2.fromOffset(2, top - 6),
		Size = UDim2.fromOffset(wide + 20, low - top + 14),
		CanvasSize = UDim2.fromOffset(0, rows * (cardSize.Y + gap) + 12),
		BackgroundTransparency = 1,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = Gem.white,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, sheet)
	local order = table.clone(world.pack)
	for _, hero in ALL do
		if not table.find(order, hero) then
			table.insert(order, hero)
		end
	end
	local cards: { [string]: { dress: Gem.Dress, state: TextLabel } } = {}
	local pick: (string) -> ()
	for index, hero in order do
		local own = table.find(world.pack, hero) ~= nil
		local color = if own then Gem.ranks[world.ranks[hero] or 1] else Gem.grey
		local card = Ui.make("TextButton", { Position = UDim2.fromOffset(8 + (index - 1) % 2 * (cardSize.X + gap), 6 + (index - 1) // 2 * (cardSize.Y + gap)), Size = UDim2.fromOffset(cardSize.X, cardSize.Y), Text = "", AutoButtonColor = false }, list)
		local dress = Gem.dress(card, cardSize, 11, 2.8)
		dress.paint(color, if own then nil else "cool")
		local picture = cardSize.Y - 62
		if own then
			Ui.portrait(hero, { Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, picture) }, card)
		else
			Gem.text({ Position = UDim2.fromOffset(6, 6 + picture / 2 - 22), Size = UDim2.new(1, -12, 0, 44), Text = "?", FontFace = Ui.font }, 40, card, color[4])
		end
		local name = Gem.text({ Position = UDim2.new(0, 6, 1, -55), Size = UDim2.new(1, -12, 0, 16), Text = Hunt.heroes[hero].name }, 13, card, color[4])
		name.TextTransparency = if own then 0 else 0.1
		Gem.text({ Position = UDim2.new(0, 6, 1, -39), Size = UDim2.new(1, -12, 0, 14), Text = if own then `{word(world, hero)}, ур. {world.grown[hero][1]}` else "Не пойман" }, 11, card, color[4])
		if own then
			cards[hero] = { dress = dress, state = Gem.text({ Position = UDim2.new(0, 6, 1, -24), Size = UDim2.new(1, -12, 0, 15), Text = "" }, 12, card, color[4]) }
		end
		card.Activated:Connect(function()
			Sfx.play(if own then "click" else "bad", if own then 1 else 1.2)
			if own then
				pick(hero)
			end
		end)
	end

	-- Середина: модель и главная кнопка
	local left = 10 + wide + 14
	local stageSize = Vector2.new(room.X - left - side - 20, low - top - 54)
	local stage, stageDress = Gem.plate({ Position = UDim2.fromOffset(left, top), Size = UDim2.fromOffset(stageSize.X, stageSize.Y) }, stageSize, sheet, Gem.pets[picked], 16, 3)
	local go, goText, goDress = Gem.click({ Position = UDim2.fromOffset(left, low - 46), Size = UDim2.fromOffset(stageSize.X, 46), Text = action }, Vector2.new(stageSize.X, 46), 19, sheet, Gem.gold, function()
		if rest(world, picked) == 0 then
			answer:Fire(picked)
		else
			Sfx.play("bad", 1.2)
		end
	end)

	-- Справа: кто это и его удары
	local sideSize = Vector2.new(side, low - top)
	local stop = nil :: (() -> ())?
	local about = nil :: Frame?
	local function describe(hero: string)
		if about then
			about:Destroy()
		end
		local color, info = Gem.pets[hero], Hunt.heroes[hero]
		local ink = color[4]:Lerp(Color3.new(), 0.3)
		local panel = Gem.plate({ Position = UDim2.fromOffset(room.X - side - 10, top), Size = UDim2.fromOffset(sideSize.X, sideSize.Y) }, sideSize, sheet, color, 14, 3)
		about = panel
		local level, food = world.grown[hero][1], world.grown[hero][2] or 0
		local y = if large then 13 else 9
		Gem.text({ Position = UDim2.fromOffset(17, y), Size = UDim2.new(1, -34, 0, if large then 26 else 20), Text = info.name, TextColor3 = ink, TextXAlignment = LEFT, FontFace = Ui.font }, if large then 22 else 17, panel)
		y += if large then 28 else 21
		Gem.text({ Position = UDim2.fromOffset(17, y), Size = UDim2.new(1, -34, 0, 16), Text = `{word(world, hero)}, уровень {level}`, TextColor3 = ink, TextXAlignment = LEFT }, if large then 15 else 13, panel)
		y += if large then 22 else 18
		local share = if level >= Hunt.LAST then 1 else math.clamp(food / Hunt.need(level), 0, 1)
		local fill, text = Gem.bar({ Position = UDim2.fromOffset(13, y), Size = UDim2.new(1, -26, 0, if large then 18 else 14) }, 12, panel, Gem.growth)
		fill.Size = UDim2.fromScale(share, 1)
		text.Text = if level >= Hunt.LAST then "Наибольший уровень" else `Опыт {math.floor(share * 100)}%`
		y += if large then 26 else 19
		local step = math.min((sideSize.Y - y - 10) / #MOVES, 62)
		local rowSize = Vector2.new(side - 22, step - 4)
		for index, move in MOVES do
			local name, paint = move[1], Gem.shade(hero, move[1])
			if name == "best" then
				paint = color
			end
			local row = Gem.plate({ Position = UDim2.fromOffset(11, y + (index - 1) * step), Size = UDim2.fromOffset(rowSize.X, rowSize.Y) }, rowSize, panel, paint, 7, 2.2)
			local icon = Ui.make("ImageLabel", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.fromOffset(rowSize.Y - 4, rowSize.Y - 4), BackgroundTransparency = 1 }, row)
			Gem.move(hero, name, icon)
			local x = rowSize.Y + 10
			local key = large and not Screen.touch
			local words = PLAIN[name] or (if name == "best" then Hunt.best(world, hero).name else info[name].name)
			local need = Hunt.UNLOCK[name] or 1
			if level < need then
				words, icon.ImageTransparency = `{words}: с {need} уровня`, 0.5
			end
			Gem.text({ Position = UDim2.new(0, x, 0.5, if key then -2 else -8), Size = UDim2.new(1, -x - 8, 0, 17), Text = words, TextXAlignment = LEFT }, if large then 14 else 12, row, paint[4])
			if key then
				Gem.text({ Position = UDim2.new(0, x, 0.5, -15), Size = UDim2.new(1, -x - 8, 0, 12), Text = move[2], TextXAlignment = LEFT }, 10, row, paint[4])
			end
		end
	end
	local function refresh()
		for hero, card in cards do
			local left = rest(world, hero)
			card.state.Text = if left > 0 then `Отдых {clock(left)}` elseif hero == now then "С вами" else "Готов"
		end
		local left = rest(world, picked)
		goText.Text = if left > 0 then `Отдыхает ещё {clock(left)}` elseif picked == now then "Остаться" else action
	end
	function pick(hero: string)
		local color = Gem.pets[hero]
		for name, card in cards do
			card.dress.paint(Gem.ranks[world.ranks[name] or 1], if name == hero then "ready" else nil)
		end
		picked = hero
		headDress.paint(color)
		stageDress.paint(color)
		Gem.line(headText, color[4])
		Gem.line(tally, color[4])
		describe(hero)
		if stop then
			stop()
		end
		stop = pose(hero, stage)
		refresh()
	end
	pick(picked)
	goDress.paint(Gem.gold)
	go.Name = "Go"

	Screen.cancel = function()
		answer:Fire(now)
	end
	local open = true
	task.spawn(function()
		while open do
			refresh()
			task.wait(0.3)
		end
	end)
	local chosen = answer.Event:Wait()
	open = false
	if stop then
		stop()
	end
	sheet:Destroy()
	Screen.open, Screen.cancel = false, nil
	return chosen
end

return Pets
