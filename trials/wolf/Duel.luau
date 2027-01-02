-- Бой питомцев у игрока: окно в портале, ожидание соперника, сам бой и его итог. Бой считает сервер (trials/server/Duels.luau),
-- здесь то же самое считается сразу, чтобы питомец слушался без задержки (trials/common/Bout.luau). Камера и кнопки в init.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Arena = require(script.Parent.Arena)
local Catch = require(script.Parent.Catch)
local Gem = require(script.Parent.Gem)
local Hunt = require(script.Parent.Hunt)
local Screen = require(script.Parent.Screen)
local Sfx = require(script.Parent.Sfx)
local Show = require(script.Parent.Show)
local Ui = require(script.Parent.Ui)
local Bout = (require(script.Parent.Bout) :: any)(Hunt)
local Ring = require(ReplicatedStorage.Ring)

local Duel = {}
Duel.view = nil :: any -- бой, который сейчас на экране
Duel.waiting = false -- игрок ждёт соперника на площади

local remote, snaps = ReplicatedStorage.Duel, ReplicatedStorage.DuelSnap
local place, player = Ring.place(), Players.LocalPlayer
local RED, GREEN, GREY = Color3.fromRGB(255, 104, 84), Color3.fromRGB(140, 226, 130), Color3.fromRGB(206, 210, 230)
-- Какую долю уровня питомец получает за бой: { победа, поражение }
local GAIN = { 0.25, 0.08 } -- опыт за бой с игроком: победа и поражение. За бой с компьютером записан в Bout.BOTS

-- Сверху: слева своё здоровье, справа соперника, посередине время. Под ними выигранные раунды.
local head = Ui.make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = if Screen.touch then UDim2.new(1, -292, 0, 62) else UDim2.new(0.66, 0, 0, 62), BackgroundTransparency = 1, Visible = false }, Ui.gui) -- на телефоне слева кнопка «Сдаться»
local clock = Gem.plate({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(74, 46) }, Vector2.new(74, 46), head, Gem.gold)
local clockText = Gem.text({ Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -16, 1, -16), Text = "", TextColor3 = Gem.ink }, 26, clock)
local halves = {}
for index = 1, 2 do
	local left = index == 1
	local life, text = Gem.bar({ AnchorPoint = Vector2.new(if left then 0 else 1, 0), Position = UDim2.fromScale(if left then 0 else 1, 0), Size = UDim2.new(0.5, -44, 0, 27) }, 16, head, if left then Gem.ripe else Gem.health)
	if left then -- у обоих полоса тает от середины к краю экрана
		life.AnchorPoint, life.Position = Vector2.zero, UDim2.fromScale(0, 0)
	else
		life.AnchorPoint, life.Position = Vector2.new(1, 0), UDim2.new(1, 0, 0, 0)
	end
	local owner = Ui.text({
		AnchorPoint = Vector2.new(if left then 0 else 1, 0),
		Position = UDim2.new(if left then 0 else 1, if left then 4 else -4, 0, 30),
		Size = UDim2.new(0.5, -100, 0, 20),
		TextXAlignment = if left then Enum.TextXAlignment.Left else Enum.TextXAlignment.Right,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextColor3 = GREY,
	}, 15, head)
	Ui.outline(owner)
	local pips = {}
	for number = 1, Bout.WINS do
		pips[number] = Ui.make("Frame", {
			AnchorPoint = Vector2.new(if left then 1 else 0, 0),
			Position = UDim2.new(0.5, (if left then -1 else 1) * (30 + number * 20), 0, 33),
			Size = UDim2.fromOffset(14, 14),
			Rotation = 45,
			BorderSizePixel = 0,
		}, head)
		Ui.make("UIStroke", { Color = Ui.gold, Thickness = 1.5 }, pips[number])
	end
	halves[index] = { life = life, text = text, owner = owner, pips = pips }
end

local id, sides, index = 0, nil :: any, 1
local result = nil :: any -- чем кончился бой
local sent, last, heat = 0, 0, 0

-- Бой найден: готовим его к показу.
local function open(number: number, both: { any }, mine: number)
	id, sides, index = number, both, mine
	result, last, heat = nil, 0, 0
	Show.clear()
	Duel.view = Bout.join(place, sides, index)
	Duel.waiting = false
end

local function against(): any
	return sides[3 - index]
end
function Duel.robot(): boolean
	return against().bot ~= nil
end

-- Игрок на арене и всё видит.
function Duel.ready()
	head.Visible = true
	local you, foe = Duel.view.world.you, Duel.view.world.foe
	for number, beast in { you, foe } do
		halves[number].owner.Text = if number == 1 then "Вы" else against().owner
		halves[number].owner.TextColor3 = if number == 1 then Ui.gold else GREY
		halves[number].text.Text, halves[number].text.TextColor3 = beast.name, Catch.color(beast.rarity)
	end
	remote:FireServer("ready")
end

function Duel.close()
	Duel.view = nil
	head.Visible = false
	Show.clear()
end

function Duel.quit()
	remote:FireServer("quit")
end
function Duel.cancel()
	if Duel.waiting then
		Duel.waiting = false
		remote:FireServer("cancel")
	end
end

-- Бой с компьютером: сначала игрок решает, насколько тот силён. again: такой же, как в прошлый раз.
local level = 2
function Duel.computer(again: boolean?)
	if not again then
		local buttons, lines = {}, { "Здоровье и удары у всех честные, разница в том, как он играет" }
		for index, bot in Bout.BOTS do
			buttons[index] = { bot.name, if index == 1 then Ui.green elseif index == 2 then Ui.bronze else Ui.button }
			table.insert(lines, `{bot.name}: {bot.about}. Победа даёт {math.round(bot.gain * 100)}% уровня`)
		end
		local answer = Screen.ask("С кем сразиться?", lines, buttons)
		if answer == 0 then
			return
		end
		level = answer
	end
	remote:FireServer("bot", level)
end

-- Окно, когда игрок вошёл в портал боёв.
function Duel.offer()
	local other = if remote:GetAttribute("WaitsId") ~= player.UserId then remote:GetAttribute("Waits") else nil
	if Duel.waiting then
		local answer = Screen.ask("Ждём соперника", { "Бой начнётся сам, как только кто-нибудь войдёт в портал", "Пока можно гулять по площади" }, { { "Ждать дальше" }, { "С компьютером", Ui.bronze }, { "Не ждать", Ui.button } })
		if answer == 2 then
			Duel.cancel()
			Duel.computer()
		elseif answer == 3 then
			Duel.cancel()
		end
		return
	end
	local answer = Screen.ask("Бои питомцев", {
		`Один на один, до {Bout.WINS} побед. Вы сами становитесь своим питомцем`,
		"Уровни в бою равняются, все приёмы открыты. Редкость остаётся",
		"За бой питомец получает опыт. Проигравший ничего не теряет",
		if other then `{other} уже ждёт соперника!` else "Сейчас никто не ждёт",
	}, { { if other then "Принять бой" else "Ждать игрока" }, { "С компьютером", Ui.bronze }, { "Назад", Ui.button } })
	if answer == 1 then
		Duel.waiting = true
		remote:FireServer("find")
		if not other then
			Screen.say("Ждём соперника", "Пока можно гулять по площади. Бой начнётся сам")
		end
	elseif answer == 2 then
		Duel.computer()
	end
end

local function phase(event)
	local view = Duel.view
	if event.phase == "ready" then
		if event.round == 1 and Screen.cancel then -- соперник ждать больше не стал: окно с подсказками закрываем
			Screen.cancel()
		end
		Show.again(view.world)
		last = 4
		Screen.say(`Раунд {event.round}`, if event.round == 1 then `Первый до {Bout.WINS} побед` else `Счёт {event.wins[1]} : {event.wins[2]}`)
		Duel.face()
	elseif event.phase == "fight" then
		Screen.say("Бой!")
		Sfx.play("thunder", 1.2)
	elseif event.phase == "over" then
		local why = if event.late then "Время вышло, считаем здоровье. " else ""
		if event.won == nil or event.winner == 0 then
			Screen.say("Ничья", "Раунд не считается", Ui.gold)
		elseif event.won then
			Screen.say("Раунд ваш!", `{why}Счёт {event.wins[1]} : {event.wins[2]}`, GREEN)
			task.spawn(Sfx.tune, true)
		else
			Screen.say("Раунд проигран", `{why}Счёт {event.wins[1]} : {event.wins[2]}`, RED)
			Sfx.play("bad", 0.8)
		end
	elseif event.phase == "end" then
		result = { won = event.won == true, fled = event.fled, wins = event.wins, robot = Duel.robot(), owner = against().owner }
		local bot = against().bot
		result.gain = if not bot then GAIN[if result.won then 1 else 2] elseif result.won then bot.gain else bot.gain / 3
		if result.fled then -- кто-то сдался или вышел. Сразу: опыта нет, иначе его копили бы без боя
			local foe = view.world.foe
			local fought = event.round >= 2 or (result.won and foe.hp < foe.max * 0.6)
			result.gain *= if fought then 0.5 else 0
		end
		task.spawn(Duel.over, result)
	end
end

-- Кадр боя. input: то же, что на охоте.
function Duel.step(dt: number, input)
	local view = Duel.view
	local events, left = {}, math.min(dt, 0.25)
	while left > 1e-4 do -- сервер не верит кадрам длиннее двадцатой доли секунды
		local part = math.min(left, 0.05)
		left -= part
		table.move(Bout.play(view, input, part), 1, 1000, #events + 1, events)
	end
	for _, event in events do
		if event.kind == "phase" then
			phase(event)
		else
			Show.event(view.world, event)
			if event.beast == view.world.you and event.kind == "hurt" then
				Screen.pain(event.amount / view.world.you.max)
			end
		end
	end
	sent += dt
	if sent > 1 / 40 then
		sent = 0
		local list = Bout.pack(view)
		if list then
			remote:FireServer("keys", Bout.wrap(list))
		end
	end

	local you, foe = view.world.you, view.world.foe
	for number, beast in { you, foe } do
		local half = halves[number]
		half.life.Size = UDim2.fromScale(math.clamp(beast.hp / beast.max, 0, 1), 1)
		for pip, mark in half.pips do
			mark.BackgroundColor3 = if view.wins[number] >= pip then Ui.gold else Color3.fromRGB(24, 22, 34)
		end
	end
	local seconds = math.ceil(view.left)
	clockText.Text = if view.phase == "fight" or view.phase == "ready" then tostring(seconds) else "–"
	clockText.TextColor3 = if view.phase == "fight" and seconds <= 10 then Color3.fromRGB(206, 40, 30) else Gem.ink
	if (view.phase == "ready" or (view.phase == "fight" and seconds <= 5)) and seconds < last and seconds > 0 then
		Sfx.play("click", if view.phase == "ready" then 0.8 else 1.2)
	end
	last = if view.phase == "ready" or seconds <= 5 then seconds else 6
	local worn = 1 - math.min(you.hp / you.max, foe.hp / foe.max)
	heat += ((if view.phase == "fight" then 0.25 + 0.75 * worn else 0.1) - heat) * math.min(1, dt)
	Arena.step(dt, heat)
end

-- go: бой найден, пора на арену, или false, если игроку сейчас нельзя. face: повернуть камеру к сопернику.
-- over(итог): бой кончился. heard(имя): другой игрок ждёт соперника.
function Duel.start(more: { go: (boolean) -> boolean, face: () -> (), over: (any) -> (), heard: (string?) -> () })
	Duel.face, Duel.over = more.face, more.over
	remote.OnClientEvent:Connect(function(what, number, a, b)
		if what == "open" then
			local again = Duel.view ~= nil
			if more.go(again) then
				open(number, a, b)
				if again then
					Duel.ready()
				end
			else
				Duel.waiting = false
				remote:FireServer("quit")
			end
		elseif what == "news" and number == id and Duel.view then
			Bout.heard(Duel.view, a)
		end
	end)
	snaps.OnClientEvent:Connect(function(number, letter)
		if number == id and Duel.view then
			Bout.snapped(Duel.view, Bout.unwrap(letter))
		end
	end)
	local function heard()
		local name = remote:GetAttribute("Waits")
		more.heard(if name and remote:GetAttribute("WaitsId") ~= player.UserId then name else nil)
	end
	remote:GetAttributeChangedSignal("WaitsId"):Connect(heard)
	heard()
end

return Duel
