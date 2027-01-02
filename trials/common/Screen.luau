-- Общий экран проб: кнопки умений с перезарядкой, таблица, крупные слова, красная вспышка, окна начала и конца.
local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Stage = require(script.Parent.Stage)
local Ui = require(script.Parent.Ui)

local Screen = {}

-- Палец или клавиатура: чем игрок пользуется, говорит сам Roblox.
Screen.touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch

task.spawn(function() -- своё меню игроков закрывало бы нашу таблицу. Сразу после входа Roblox может ответить ошибкой
	for _ = 1, 20 do
		if pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.PlayerList, false) then
			break
		end
		task.wait(0.5)
	end
	for _, kind in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.Health, Enum.CoreGuiType.EmotesMenu } do
		pcall(StarterGui.SetCoreGuiEnabled, StarterGui, kind, false)
	end
end)

-- Крупные слова посередине: выросли, победили.
local big = Ui.text({ AnchorPoint = Vector2.one / 2, Position = UDim2.fromScale(0.5, 0.27), Size = UDim2.new(0.8, 0, 0, 46), Text = "", TextColor3 = Ui.gold }, 40, Ui.gui)
Ui.outline(big, 3)
local small = Ui.text({ AnchorPoint = Vector2.one / 2, Position = UDim2.new(0.5, 0, 0.27, 38), Size = UDim2.new(0.8, 0, 0, 26), Text = "" }, 21, Ui.gui)
Ui.outline(small, 2)
local said = 0
function Screen.say(text: string, note: string?, color: Color3?)
	said += 1
	local mine = said
	big.Text, small.Text, big.TextColor3 = text, note or "", color or Ui.gold
	for _, label in { big, small } do
		label.TextTransparency = 0
		;(label:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = 0
	end
	task.delay(2.2, function()
		if said == mine then
			for _, label in { big, small } do
				TweenService:Create(label, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
				TweenService:Create(label:FindFirstChildOfClass("UIStroke") :: UIStroke, TweenInfo.new(0.5), { Transparency = 1 }):Play()
			end
		end
	end)
end

-- Цель сверху посередине и полоса под ней.
local goal, goalText = Ui.plate({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.new(0.46, 0, 0, 36) }, 15, Ui.gui, "scroll")
goalText.TextColor3 = Ui.gold
function Screen.goal(text: string)
	goalText.Text = text
end
goal.Visible = false

-- Полоса внизу посередине. row 1 нижняя.
function Screen.bar(row: number, color: Color3, parent: Instance?): (Frame, TextLabel)
	return Ui.bar({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 16 - row * 27), Size = UDim2.new(0.34, 0, 0, 23) }, 15, parent or Ui.gui, color)
end

-- Таблица справа сверху. Строки: { имя, число, свой? }
local board = Ui.make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Size = UDim2.fromOffset(178, 0), Visible = false }, Ui.gui)
Ui.skin(board, "card")
local rows = {}
function Screen.board(list: { { any } })
	board.Visible = #list > 0
	board.Size = UDim2.fromOffset(178, 14 + #list * 20)
	for index, line in list do
		local row = rows[index]
		if not row then
			row = {
				Ui.text({ Position = UDim2.fromOffset(12, 7 + (index - 1) * 20), Size = UDim2.new(1, -62, 0, 19), TextXAlignment = Enum.TextXAlignment.Left }, 14, board),
				Ui.text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 7 + (index - 1) * 20), Size = UDim2.fromOffset(46, 19), TextXAlignment = Enum.TextXAlignment.Right }, 14, board),
			}
			rows[index] = row
		end
		row[1].Text, row[2].Text = `{index}. {line[1]}`, tostring(line[2])
		for _, label in row do
			label.TextColor3 = if line[3] then Ui.gold else Ui.white
			label.Visible = true
		end
	end
	for index = #list + 1, #rows do
		for _, label in rows[index] do
			label.Visible = false
		end
	end
end

-- Ранило: край экрана на миг краснеет.
local pain = Ui.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(190, 20, 10), BackgroundTransparency = 1, ZIndex = 0 }, Ui.gui)
function Screen.pain(share: number)
	pain.BackgroundTransparency = 1 - math.clamp(0.12 + share, 0, 0.45)
	TweenService:Create(pain, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
end

-- Кнопки умений справа внизу. info: { name, icon, key, size, x, y, label, parent } x и y от правого нижнего угла до середины
-- кнопки, label: подпись под кнопкой вместо клавиши.
-- Возвращает show(доля перезарядки, запрет, другой значок) и таблицу held: какие кнопки сейчас прижаты пальцем.
Screen.held = {} :: { [string]: boolean }
Screen.pressed = {} :: { [string]: number } -- когда нажали последний раз, по часам Stage.clock
function Screen.press(name: string)
	Screen.pressed[name] = Stage.clock()
end
-- Палец или мышь на кнопке это то же, что клавиша умения.
function Screen.finger(button: GuiObject, name: string)
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			Screen.held[name] = true
			Screen.press(name)
		end
	end)
	button.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			Screen.held[name] = false
		end
	end)
end
function Screen.button(info): (number, string?, string?) -> ()
	local button = Ui.click({
		AnchorPoint = Vector2.one / 2,
		Position = UDim2.new(1, -info.x, 1, -info.y),
		Size = UDim2.fromOffset(info.size, info.size),
		BackgroundColor3 = info.color or Ui.button,
		Text = info.word or "",
	}, 13, info.parent or Ui.gui, function() end, { icon = info.icon, alone = true })
	local cover = Ui.make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 5, 1, -5),
		Size = UDim2.new(1, -10, 0, 0),
		BackgroundColor3 = Color3.fromRGB(8, 8, 16),
		BackgroundTransparency = 0.3,
		ZIndex = 3,
	}, button)
	local lock = Ui.icon("lock", { AnchorPoint = Vector2.one / 2, Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.44, 0.44), Visible = false, ZIndex = 4 }, button)
	local words = Ui.text({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.new(1, 34, 0, 18), Text = "", ZIndex = 5 }, 13, button)
	Ui.outline(words, 2)
	Screen.finger(button, info.name)
	local icon, face = info.icon, button:FindFirstChild(info.icon)
	return function(wait: number, locked: string?, other: string?)
		if other and other ~= icon then
			icon = other
			local new = Ui.icon(other, {}, nil)
			face.ImageRectOffset = new.ImageRectOffset
			new:Destroy()
		end
		local part = if locked then 1 else math.clamp(wait, 0, 1)
		cover.Size = UDim2.new(1, -10, part, -10 * part)
		lock.Visible = locked ~= nil
		words.Text = locked or info.label or (if Screen.touch then "" else info.key)
	end
end

-- Клавиши и мышь. keys: [Enum.KeyCode или Enum.UserInputType] = имя умения
function Screen.keys(keys)
	UserInputService.InputBegan:Connect(function(input, taken)
		local name = keys[input.KeyCode] or keys[input.UserInputType]
		local mouse = input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.MouseButton2
		if name and not (mouse and taken) and not UserInputService:GetFocusedTextBox() and not GuiService.MenuIsOpen then
			Screen.held[name] = true
			Screen.press(name)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local name = keys[input.KeyCode] or keys[input.UserInputType]
		if name then
			Screen.held[name] = false
		end
	end)
end

-- Нажато сейчас или только что: чуть раннее нажатие не пропадает.
function Screen.wants(name: string, hold: boolean?): boolean
	return (hold and Screen.held[name]) or Stage.clock() - (Screen.pressed[name] or -9) < 0.2
end

-- Окно: заголовок, строки, кнопки { слово, цвет }. Ждёт нажатия и возвращает номер кнопки.
Screen.open = false
Screen.cancel = nil :: (() -> ())? -- закрыть то окно, которое открыто: ask вернёт 0
function Screen.ask(title: string, lines: { string }, buttons: { { any } }): number
	Screen.open = true
	local page = Ui.window(UDim2.new(0.62, 0, 0, 118 + 25 * #lines), Ui.gui, title)
	local panel = page.Parent :: Frame
	panel.ZIndex = 9
	local limit = panel:FindFirstChildOfClass("UISizeConstraint") :: UISizeConstraint
	limit.MinSize = Vector2.new(#buttons * 190 + 50, 0) -- на узком экране кнопки не вылезают за край
	for index, line in lines do
		Ui.text({ Position = UDim2.fromOffset(0, (index - 1) * 25), Size = UDim2.new(1, 0, 0, 22), Text = line }, 16, page)
	end
	local answer = Instance.new("BindableEvent")
	for index, button in buttons do
		Ui.click({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, (index - (#buttons + 1) / 2) * 190, 1, 0),
			Size = UDim2.fromOffset(180, 46),
			BackgroundColor3 = button[2] or Ui.green,
			Text = button[1],
		}, 18, page, function()
			answer:Fire(index)
		end)
	end
	Screen.cancel = function()
		answer:Fire(0)
	end
	local chosen = answer.Event:Wait()
	panel:Destroy()
	Screen.open, Screen.cancel = false, nil
	return chosen
end

-- Цветная пелена на весь экран, пока игрок переносится. seen: 1 закрыть, 0 открыть. Ждёт, пока закроется или откроется.
local veil = nil :: Frame?
function Screen.veil(seen: number, seconds: number, color: Color3?)
	local sheet = veil
		or Ui.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, Ui.make("ScreenGui", {
			Name = "Veil",
			DisplayOrder = 100,
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
		}, Ui.gui.Parent.Parent))
	veil = sheet
	sheet.BackgroundColor3 = color or sheet.BackgroundColor3
	TweenService:Create(sheet, TweenInfo.new(seconds), { BackgroundTransparency = 1 - seen }):Play()
	task.wait(seconds)
end

-- Показать цель, когда игра началась. hidden: убрать, её место занято.
function Screen.start(hidden: boolean?)
	goal.Visible = not hidden
end

return Screen
