-- Экран охоты и боя питомцев: кнопки ударов, своё здоровье, подсказка, редкий зверь, список диких. Вид в Gem.luau.
-- Размеры в точках Ui.gui: на телефоне это точки экрана, на компьютере всё крупнее в Ui.scale раз.
local Gem = require(script.Parent.Gem)
local Hunt = require(script.Parent.Hunt)
local Prompts = require(script.Parent.Prompts)
local Screen = require(script.Parent.Screen)
local Stage = require(script.Parent.Stage)
local Ui = require(script.Parent.Ui)

local Hud = {}

local touch = Screen.touch
local MERRY = Ui.font
local NAME_LINE = Color3.fromHex("512B6B")

-- Всё, что красится в цвет питомца
local dyed: { (string) -> () } = {}
local species = "AshWolf"
function Hud.dye(name: string)
	if name ~= species then
		species = name
		for _, paint in dyed do
			paint(name)
		end
	end
end
local function dye(paint: (string) -> ())
	table.insert(dyed, paint)
	paint(species)
end

-- Кнопка удара. info: name, icon (если рисунок общий для всех, имя из Gem.icon), key, w, h, x и y от правого нижнего угла до середины, parent
-- Возвращает show(доля ожидания, запрет, сколько секунд осталось, светится ли золотом, слово внизу)
function Hud.button(info): (number, string?, number?, boolean?, string?) -> ()
	local size = Vector2.new(info.w, info.h)
	local button = Ui.make("TextButton", {
		Name = info.name,
		AnchorPoint = Vector2.one / 2,
		Position = UDim2.new(1, -info.x, 1, -info.y),
		Size = UDim2.fromOffset(info.w, info.h),
		Text = "",
		AutoButtonColor = false,
	}, info.parent)
	Screen.finger(button, info.name)
	local dress = Gem.dress(button, size)
	local most = math.min(info.w - 8, info.h - 8)
	if info.name == "dash" then -- след рывка широкий и низкий
		most = info.w - 8
	end
	local face = { AnchorPoint = Vector2.one / 2, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(most, most), BackgroundTransparency = 1 }
	local icon: ImageLabel
	if info.icon then
		icon = Gem.icon(info.icon, face, button)
	else
		icon = Ui.make("ImageLabel", face, button)
	end
	local key = Gem.text({ Position = UDim2.fromOffset(6, 3), Size = UDim2.fromOffset(info.w - 12, 12), Text = if touch then "" else info.key, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }, 10, button, NAME_LINE)
	local count = Gem.text({ AnchorPoint = Vector2.one / 2, Position = UDim2.fromScale(0.58, 0.6), Size = UDim2.new(1, -6, 0, math.min(24, info.h * 0.52)), Text = "", ZIndex = 4 }, 22, button, NAME_LINE)
	local word = Gem.text({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(1, -6, 0, 13), Text = "", ZIndex = 4 }, 12, button, NAME_LINE)
	local lock = Gem.icon("lock", { AnchorPoint = Vector2.one / 2, Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(most * 0.5, most * 0.5), Visible = false, ZIndex = 4 }, button)
	local back = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(0.68, 0, 0, 3), BackgroundTransparency = 0.1, ZIndex = 4, Visible = false }, button)
	local part = Ui.make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromHex("FFF0A8") }, back)

	local was, color = nil :: string?, Gem.shade(species, info.name)
	dye(function(name)
		color, was = Gem.shade(name, info.name), nil
		for _, label in { key, count, word } do
			Gem.line(label, color[4])
		end
		back.BackgroundColor3 = color[4]
		if not info.icon then
			Gem.move(name, info.name, icon)
		end
	end)
	return function(wait, locked, seconds, hot, text)
		wait = math.clamp(wait, 0, 1)
		local pressed = Screen.held[info.name] or Stage.clock() - (Screen.pressed[info.name] or -9) < 0.1
		local state = if locked then "lock" elseif wait > 0 then "cool" elseif pressed then "push" elseif hot then "ready" else "calm"
		if state ~= was then
			was = state
			dress.paint(color, if state == "lock" then "cool" else state)
			icon.ImageTransparency = if state == "lock" then 0.65 elseif state == "cool" then 0.32 else 0
			icon.Position = UDim2.new(0.5, 0, 0.5, if state == "push" then 2 else 0)
			lock.Visible, back.Visible = state == "lock", state == "cool"
		end
		word.Text = locked or text or ""
		count.Text = if state ~= "cool" or not seconds or seconds < 0.05 then "" elseif seconds < 9.95 then (string.gsub(string.format("%.1f", seconds), "%.", ",")) else tostring(math.ceil(seconds))
		if state == "cool" then
			if info.name == "best" then -- ультимейт не остывает, а копится
				count.Text = `{math.floor((1 - wait) * 100)}%`
			end
			part.Size = UDim2.fromScale(1 - wait, 1)
		end
	end
end

-- Плашка своего питомца. wide: размер
local PANEL = if touch then Vector2.new(218, 64) else Vector2.new(216, 110)
local SHORT = if touch then Vector2.new(218, 46) else Vector2.new(216, 86) -- без опыта, для боя питомцев
local status, frameDress = nil :: any, nil :: any
local heroName, rank
local lines: { { Frame | TextLabel } } = {}
local function buildStatus(parent)
	local corner = if touch then Vector2.zero else Vector2.new(0, 1)
	status, frameDress = Gem.plate({ Name = "Status", AnchorPoint = corner, Position = if touch then UDim2.fromOffset(10, 8) else UDim2.new(0, 14, 1, -14), Size = UDim2.fromOffset(PANEL.X, PANEL.Y) }, PANEL, parent, Gem.pets[species], if touch then 10 else 15, 2.8)
	local inside = if touch then 50 else 11
	if touch then
		rank = Gem.text({ Position = UDim2.fromOffset(9, 7), Size = UDim2.fromOffset(38, 16), Text = "" }, 13, status, NAME_LINE)
	else
		heroName = Gem.text({ Position = UDim2.fromOffset(15, 9), Size = UDim2.new(1, -76, 0, 19), Text = "", TextXAlignment = Enum.TextXAlignment.Left, FontFace = MERRY }, 17, status, NAME_LINE)
		rank = Gem.text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -15, 0, 11), Size = UDim2.fromOffset(52, 16), Text = "", TextXAlignment = Enum.TextXAlignment.Right }, 14, status, NAME_LINE)
	end
	local rows = if touch then { { 7, 15 }, { 25, 13 }, { 41, 15 } } else { { 32, 21 }, { 58, 16 }, { 78, 20 } }
	for index, color in { Gem.health, Gem.growth, Gem.rage } do
		local fill, label = Gem.bar({ Position = UDim2.fromOffset(inside, rows[index][1]), Size = UDim2.new(1, -inside - 11, 0, rows[index][2]) }, if touch then 12 else 14, status, color)
		lines[index] = { fill, label }
	end
	dye(function(name)
		local color = Gem.pets[name]
		frameDress.paint(color)
		for _, label in { heroName, rank } do
			if label then
				Gem.line(label, color[4])
			end
		end
	end)
end
-- Место для полос и кнопок: охота или арена
function Hud.place(arena: boolean)
	local size = if arena then SHORT else PANEL
	status.Size = UDim2.fromOffset(size.X, size.Y)
	if touch then
		status.Position = UDim2.fromOffset(10, if arena then 60 else 8)
	end
	local row = (lines[3][1].Parent :: any).Parent :: Frame
	;((lines[2][1].Parent :: any).Parent :: Frame).Visible = not arena
	row.Position = UDim2.fromOffset(row.Position.X.Offset, if arena then (if touch then 24 else 57) else (if touch then 41 else 78))
end
local function set(row: number, share: number, text: string)
	lines[row][1].Size = UDim2.fromScale(math.clamp(share, 0, 1), 1)
	;(lines[row][2] :: TextLabel).Text = text
end
-- grown: доля опыта до следующего уровня, nil на последнем
function Hud.status(name: string, level: number, health: number, most: number, grown: number?, rage: number)
	if heroName then
		heroName.Text = name
	end
	rank.Text = `ур. {level}`
	set(1, health / most, `{math.ceil(health)} / {math.ceil(most)}`)
	set(2, grown or 1, if grown then `Опыт {math.floor(grown * 100)}%` else "Наибольший уровень")
	set(3, rage, if rage < 1 then `Ультимейт {math.floor(rage * 100)}%` elseif touch then "Ультимейт готов!" else "R  Ультимейт готов!")
end

-- Подсказка сверху посередине. На телефоне между плашками тесно: слова встают в две строки, а если и так не влезть, подсказка ниже.
local HIGH = if touch then 38 else 30
local goal = Gem.plate({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(400, HIGH), Visible = false }, Vector2.new(if touch then 290 else 400, HIGH), Ui.gui, Gem.gold, 6, 2.4)
local goalText = Gem.text({ Position = UDim2.fromOffset(11, 6), Size = UDim2.new(1, -22, 1, -12), Text = "", TextColor3 = Gem.ink }, if touch then 13 else 15, goal)
local function fit()
	local room = Ui.gui.AbsoluteSize.X / Ui.scale.Scale - 2 * (if touch then 236 else 250)
	goal.Size = UDim2.fromOffset(if room < 230 then 380 else math.min(room, 400), HIGH)
	goal.Position = UDim2.new(0.5, 0, 0, if room < 230 then 78 else 8)
end
Ui.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()
function Hud.goal(text: string)
	goalText.Text = text
end
local started, hushed = false, false
function Hud.start(hidden: boolean?)
	started = not hidden
	goal.Visible = started and not hushed
end
-- Пока на экране кольцо сетки, подсказка молчит: она под ним.
function Hud.hush(on: boolean)
	hushed = on
	goal.Visible = started and not hushed
end

-- Справа сверху: тот, с кем бой
local FOE = Vector2.new(if touch then 206 else 226, 46)
local foe, foeDress = Gem.plate({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, if touch then -10 else -14, 0, 8), Size = UDim2.fromOffset(FOE.X, FOE.Y), Visible = false }, FOE, Ui.gui, Gem.red, 9, 2.8)
local foeName = Gem.text({ Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -68, 0, 15), Text = "", TextXAlignment = Enum.TextXAlignment.Left }, 14, foe, NAME_LINE)
local foeRank = Gem.text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 6), Size = UDim2.fromOffset(50, 15), Text = "", TextXAlignment = Enum.TextXAlignment.Right }, 13, foe, NAME_LINE)
local foeFill, foeText = Gem.bar({ Position = UDim2.fromOffset(9, 23), Size = UDim2.new(1, -18, 0, 15) }, 12, foe, Gem.foe)
local notch = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = Gem.white, ZIndex = 3 }, foeFill.Parent) -- отсюда держит сетка
local foeWas, ripeWas = nil :: any, nil :: any
Hud.fighting = false
-- mark: с какой доли здоровья держит сетка, ripe: уже можно бросать. name nil: боя нет.
function Hud.foe(name: string?, kind: string?, level: number?, health: number?, most: number?, mark: number?, ripe: boolean?)
	foe.Visible, Hud.fighting = name ~= nil, name ~= nil
	if not name then
		return
	end
	local color = Gem.pets[kind :: string] or Gem.red
	if foeWas ~= color then
		foeWas = color
		foeDress.paint(color)
		Gem.line(foeName, color[4])
		Gem.line(foeRank, color[4])
	end
	if ripeWas ~= ripe then
		ripeWas = ripe
		Gem.fill(foeFill, if ripe then Gem.ripe else Gem.foe)
	end
	foeName.Text, foeRank.Text = name, `ур. {level}`
	foeFill.Size = UDim2.fromScale(math.clamp(health :: number / most :: number, 0, 1), 1)
	foeText.Text = `{math.ceil(health :: number)} / {math.ceil(most :: number)}`
	notch.Visible = mark ~= nil
	notch.Position = UDim2.fromScale(mark or 0, 0)
end

-- Там же, пока боя нет: дикие питомцы. list: { имя, цвет редкости, сколько метров }
local wilds, wildsDress, well
local rows = {}
local ROW = 19
local function buildWilds(parent)
	local size = Vector2.new(FOE.X, 90)
	wilds, wildsDress = Gem.plate({ AnchorPoint = Vector2.new(1, 0), Position = foe.Position, Size = UDim2.fromOffset(size.X, size.Y), Visible = false }, size, parent, Gem.pets[species], 9, 2.8)
	Gem.icon("tracks", { Position = UDim2.fromOffset(9, 4), Size = UDim2.fromOffset(20, 20) }, wilds)
	local title = Gem.text({ Position = UDim2.fromOffset(32, 7), Size = UDim2.new(1, -45, 0, 15), Text = "Дикие питомцы", TextXAlignment = Enum.TextXAlignment.Left }, 13, wilds, NAME_LINE)
	well = Ui.make("Frame", { Position = UDim2.fromOffset(9, 25), Size = UDim2.new(1, -18, 1, -35), BackgroundTransparency = 0.12 }, wilds)
	Ui.corner(well, 3)
	dye(function(name)
		local color = Gem.pets[name]
		wildsDress.paint(color)
		Gem.line(title, color[4])
		well.BackgroundColor3 = color[4]:Lerp(Color3.new(), 0.35)
	end)
end
function Hud.wilds(list: { { any } })
	for index, line in list do
		rows[index] = rows[index]
			or {
				Gem.text({ Position = UDim2.fromOffset(7, 2 + (index - 1) * ROW), Size = UDim2.new(1, -62, 0, ROW - 3), TextXAlignment = Enum.TextXAlignment.Left }, 13, well),
				Gem.text({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -7, 0, 2 + (index - 1) * ROW), Size = UDim2.fromOffset(52, ROW - 3), TextXAlignment = Enum.TextXAlignment.Right }, 13, well),
			}
		rows[index][1].Text, rows[index][2].Text = line[1], `{line[3]} м`
		rows[index][1].TextColor3 = line[2]
	end
	for index, row in rows do
		row[1].Visible, row[2].Visible = index <= #list, index <= #list
	end
	wilds.Size = UDim2.fromOffset(FOE.X, 37 + ROW * #list)
	wilds.Visible = #list > 0 and not Hud.fighting
end

-- Кнопка слева сверху: сменить питомца или сдаться
function Hud.corner(text: string, icon: string, color: Gem.Tone?): TextButton
	local size = if touch then Vector2.new(126, 40) else Vector2.new(158, 40)
	local button = Ui.make("TextButton", { Position = UDim2.fromOffset(if touch then 10 else 14, if touch and not color then 78 else 8), Size = UDim2.fromOffset(size.X, size.Y), Text = "", AutoButtonColor = false, Visible = false }, Ui.gui)
	local dress = Gem.dress(button, size, 8, 2.6)
	Gem.icon(icon, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.fromOffset(31, 31) }, button)
	local label = Gem.text({ Position = UDim2.fromOffset(38, if touch then 10 else 17), Size = UDim2.new(1, -46, 0, 17), Text = text, TextXAlignment = Enum.TextXAlignment.Left }, 14, button, NAME_LINE)
	local key = if touch then nil else Gem.text({ Position = UDim2.fromOffset(38, 6), Size = UDim2.new(1, -46, 0, 12), Text = "Tab", TextXAlignment = Enum.TextXAlignment.Left }, 10, button, NAME_LINE)
	local own = color or Gem.pets[species]
	local function show()
		local state = button.GuiState
		dress.paint(own, if state == Enum.GuiState.Press then "push" else nil)
	end
	button:GetPropertyChangedSignal("GuiState"):Connect(show)
	dye(function(name)
		own = color or Gem.pets[name]
		show()
		for _, words in { label, key } do
			Gem.line(words, own[4])
		end
	end)
	button.Activated:Connect(function()
		Screen.press("swap")
	end)
	return button
end

-- Маленькая плашка отдыхающего питомца
function Hud.rest(hero: string): (Frame, TextLabel)
	local size = Vector2.new(if touch then 126 else 140, 36)
	local row = Gem.plate({ Size = UDim2.fromOffset(size.X, size.Y) }, size, Ui.gui, Gem.pets[hero], 7, 2.2)
	Ui.portrait(hero, { Position = UDim2.fromOffset(5, 3), Size = UDim2.fromOffset(38, 30) }, row)
	return row, Gem.text({ Position = UDim2.fromOffset(44, 10), Size = UDim2.new(1, -52, 0, 16), TextXAlignment = Enum.TextXAlignment.Left }, 13, row, Gem.pets[hero][4])
end
Hud.restTop = if touch then 124 else 54

-- Табличка «что можно сделать» у питомца на площади: в его цвете, клавиша на золоте.
function Prompts.draw(plate: TextButton, prompt: ProximityPrompt, words: string?): (boolean) -> ()
	local color = Gem.gold
	for hero, info in Hunt.heroes do
		if info.name == prompt.ObjectText then
			color = Gem.pets[hero]
		end
	end
	plate.BackgroundTransparency = 1
	local dress = Gem.dress(plate, Vector2.new(plate.Size.X.Offset, plate.Size.Y.Offset), 11, 2.8)
	dress.paint(color)
	local ink = if color == Gem.gold then nil else color[4]
	if words then
		local well = Gem.plate({ Position = UDim2.fromOffset(9, 9), Size = UDim2.fromOffset(40, 40) }, Vector2.new(40, 40), plate, if ink then Gem.gold else Gem.green, 8, 2.2)
		Gem.text({ Position = UDim2.fromOffset(4, 8), Size = UDim2.new(1, -8, 1, -16), Text = words, TextColor3 = if ink then Gem.ink else Gem.white }, 21, well)
	else -- на телефоне нажимают саму табличку
		Gem.icon("tracks", { Position = UDim2.fromOffset(9, 9), Size = UDim2.fromOffset(40, 40) }, plate)
	end
	local paint = if ink then Gem.white else Gem.ink
	Gem.text({ Position = UDim2.fromOffset(57, 8), Size = UDim2.new(1, -68, 0, 21), Text = prompt.ActionText, TextColor3 = paint, TextXAlignment = Enum.TextXAlignment.Left }, 17, plate, ink)
	Gem.text({ Position = UDim2.fromOffset(57, 31), Size = UDim2.new(1, -68, 0, 17), Text = prompt.ObjectText, TextColor3 = paint, TextXAlignment = Enum.TextXAlignment.Left }, 13, plate, ink)
	return function(pressed)
		dress.paint(color, if pressed then "push" else nil)
	end
end

-- Окно с вопросом вместо общего из Screen: те же слова и ответы, вид гранёный.
local function tint(color: Color3?): Gem.Tone
	return if color == Ui.button then Gem.pets[species] elseif color == Ui.bronze then Gem.gold elseif color == Ui.red then Gem.red else Gem.green
end
-- Окно: плашка, заголовок и светлый лист под слова. Возвращает лист и саму плашку.
function Hud.window(size: Vector2, title: string, color: Gem.Tone): (Frame, Frame)
	local frame = Gem.plate({ AnchorPoint = Vector2.one / 2, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size.X, size.Y), ZIndex = 9 }, size, Ui.gui, color, 20, 3.4)
	Gem.text({ Position = UDim2.fromOffset(26, 11), Size = UDim2.new(1, -52, 0, 27), Text = title, FontFace = MERRY }, 23, frame, color[4])
	local paper = Ui.make("Frame", { Position = UDim2.fromOffset(16, 44), Size = UDim2.new(1, -32, 1, -60), BackgroundColor3 = Color3.new(1, 1, 1) }, frame)
	Ui.corner(paper, 5)
	Ui.make("UIStroke", { Color = color[1]:Lerp(color[4], 0.4), Thickness = 1.5 }, paper)
	Ui.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromHex("FFFBEE"), Color3.fromHex("FFEBC2")) }, paper)
	return paper, frame
end
Hud.paperInk = Color3.fromHex("4E2C1B")
function Screen.ask(title: string, list: { string }, buttons: { { any } }): number
	Screen.open = true
	local wide = math.max(if touch then 500 else 540, #buttons * 172 + 60)
	local paper, frame = Hud.window(Vector2.new(wide, 130 + 24 * #list), title, Gem.pets[species])
	for index, text in list do
		Gem.text({ Position = UDim2.fromOffset(14, 10 + (index - 1) * 24), Size = UDim2.new(1, -28, 0, 20), Text = text, TextColor3 = Hud.paperInk }, 15, paper)
	end
	local answer = Instance.new("BindableEvent")
	for index, button in buttons do
		Gem.click({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, (index - (#buttons + 1) / 2) * 172, 1, -8), Size = UDim2.fromOffset(162, 42), Text = button[1] }, Vector2.new(162, 42), 16, paper, tint(button[2]), function()
			answer:Fire(index)
		end)
	end
	Screen.cancel = function()
		answer:Fire(0)
	end
	local chosen = answer.Event:Wait()
	frame:Destroy()
	Screen.open, Screen.cancel = false, nil
	return chosen
end

function Hud.build(hud: Frame, only: Frame)
	buildStatus(hud)
	buildWilds(only)
end

return Hud
