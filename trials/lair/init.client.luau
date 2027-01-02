-- Проба «Логово»: игрок тащит чудовищ к себе, ворует у соседей и отбивает своё. Здесь управление, экран и ход игры.
if not game:IsLoaded() then
	game.Loaded:Wait()
end

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Land = require(ReplicatedStorage.Shared.Land)
local Raid = require(script.Raid)
Raid.level(Land, "GreenHills")
local Layout = require(ReplicatedStorage.Shared.Layout)
Raid.clear(Layout, Land, "GreenHills")

local Creature = require(script.Creature)
local Effects = require(script.Effects)
local Hero = require(script.Hero)
local Music = require(script.Music)
local Rocks = require(script.Rocks)
local Scenery = require(script.Scenery)
local Screen = require(script.Screen)
local Sfx = require(script.Sfx)
local Show = require(script.Show)
local Stage = require(script.Stage)
local Ui = require(script.Ui)

local island = Land.islands.GreenHills
local WARN = Color3.fromRGB(255, 104, 84)
local touch = Screen.touch

local function dry(x: number, z: number): boolean
	local height, _, inside, id = Land.at(x, z)
	return id == "GreenHills" and inside > 0.8 and height > -2.6
end
local rocks = Rocks(Layout, "GreenHills")
local world = Raid.new(dry, rocks, { island.x, island.z })
local playing = false

-- Экран

local gold, goldText = Screen.bar(1, Color3.fromRGB(236, 178, 48))
local grab, grabText = Screen.bar(5, Color3.fromRGB(120, 210, 120))
local BUTTONS = {
	{ name = "slap", icon = "swords", key = "ЛКМ", size = 88, x = 62, y = 66, color = Ui.red },
	{ name = "dash", icon = "arrow", key = "Q", size = 64, x = 148, y = 50 },
}
if touch then -- выше и левее кнопки прыжка
	BUTTONS[1].x, BUTTONS[1].y, BUTTONS[2].x, BUTTONS[2].y = 176, 70, 80, 176
end
local draw = {}
for _, info in BUTTONS do
	draw[info.name] = Screen.button(info)
end
Screen.keys({
	[Enum.UserInputType.MouseButton1] = "slap",
	[Enum.KeyCode.F] = "slap",
	[Enum.KeyCode.Q] = "dash",
	[Enum.KeyCode.LeftShift] = "dash",
	[Enum.KeyCode.ButtonR2] = "slap",
	[Enum.KeyCode.ButtonX] = "dash",
})

-- Стрелка вокруг середины экрана: куда бежать сейчас.
local pointer = Ui.icon("arrow", { AnchorPoint = Vector2.one / 2, Size = UDim2.fromOffset(42, 42), Visible = false }, Ui.gui)
local function point(at: { x: number, z: number }?, color: Color3?)
	local you = world.you
	pointer.Visible = at ~= nil and (at.x - you.x) ^ 2 + (at.z - you.z) ^ 2 > 22 ^ 2
	if at and pointer.Visible then
		local _, yaw = Workspace.CurrentCamera.CFrame:ToOrientation()
		local x, z = at.x - you.x, at.z - you.z
		local angle = math.atan2(x * math.cos(yaw) - z * math.sin(yaw), -(x * math.sin(yaw) + z * math.cos(yaw)))
		pointer.Position = UDim2.new(0.5, math.sin(angle) * 128, 0.5, -math.cos(angle) * 128)
		pointer.Rotation = math.deg(angle) - 90 -- на картинке стрелка смотрит вправо
		pointer.ImageColor3 = color or Color3.fromRGB(255, 190, 90)
	end
end

-- Кто сейчас уносит моё.
local function thief(): any
	for _, owner in world.owners do
		if owner.carry and owner.carry.owner == world.you then
			return owner
		end
	end
	return nil
end

local shielded = false -- игрок уже пробовал щит
local function guide(): (string, any, Color3?)
	local you = world.you
	local robber = thief()
	if robber then
		return `{robber.name} уносит: {Show.name(robber.carry)}. Догоните и ударьте!`, robber, WARN
	elseif you.carry then
		return "Несите в своё логово", you.lair, nil
	end
	local home = #Raid.home(world, you)
	if home == 0 then
		local near, away = nil, math.huge
		for _, beast in world.beasts do
			local gap = (beast.x - you.x) ^ 2 + (beast.z - you.z) ^ 2
			if (beast.state == "wild" or beast.state == "dizzy") and beast.kind.rank <= 2 and gap < away then
				near, away = beast, gap
			end
		end
		return if near and near.state == "dizzy" then "Подбегите и подберите его" else "Догоните дикое чудовище и ударьте дубинкой", near, nil
	end
	for _, beast in world.beasts do
		if beast.kind.rank == 4 and (beast.state == "wild" or beast.state == "dizzy") then
			return `{Show.name(beast)} на острове! Золотой столб света`, beast, nil
		end
	end
	if home >= 2 and not shielded and you.lock <= 0 then
		return "Встаньте на плиту в логове: щит не пустит воров", you.lair, nil
	elseif home >= 3 and you.stolen == 0 then
		local best = nil
		for _, beast in world.beasts do
			if beast.owner and beast.owner ~= you and beast.state == "home" and beast.owner.shield <= 0 and (not best or beast.kind.gold > best.kind.gold) then
				best = beast
			end
		end
		return "Украдите у соседа: постойте рядом с его чудовищем", best, nil
	end
	return `Накопите {Raid.GOAL} золота раньше соседей`, nil, nil
end

local function tell(event)
	local you = world.you
	if event.kind == "legend" then
		Screen.say(`{Show.name(event.beast)} на острове!`, "Легендарное чудовище. За ним побегут все", Color3.fromRGB(255, 190, 70))
	elseif event.kind == "take" and event.beast.owner == you then
		Screen.say("Вас грабят!", `{event.by.name} уносит: {Show.name(event.beast)}`, WARN)
		Sfx.play("thunder", 1.4)
	elseif event.kind == "take" and event.by == you and event.beast.owner then
		Screen.say("Стража проснулась!", "Уносите ноги. Красный круг: сюда сейчас прыгнут", WARN)
	elseif event.kind == "settle" and event.owner == you then
		Screen.say(`{Show.name(event.beast)} теперь ваше`, `+{event.beast.kind.gold} золота в секунду`)
	elseif event.kind == "settle" and event.victim == you then
		Screen.say(`{event.owner.name} унёс: {Show.name(event.beast)}`, "Его можно украсть обратно", WARN)
	elseif event.kind == "saved" and event.beast.owner == you then
		Screen.say("Отбили!", `{Show.name(event.beast)} бежит домой`)
	elseif event.kind == "free" and event.owner == you then
		Screen.say("Все гнёзда заняты", `Самое слабое ушло: {Show.name(event.beast)}`)
	elseif event.kind == "shield" and event.owner == you then
		shielded = true
		Screen.say("Логово закрыто", `Никто не войдёт {Raid.SHIELD} секунд`)
	elseif event.kind == "trip" and event.owner == you then
		Screen.pain(0.3)
	elseif event.kind == "dodge" and event.owner == you then
		Screen.say("Уворот!")
	end
end

local function clock(seconds: number): string
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function finish()
	task.wait(1.6)
	local you, won = world.you, world.won
	Screen.ask(if won == you then "Самое богатое логово ваше!" else `Первым разбогател {won.name}`, {
		`Партия шла {clock(world.time)}. Ваше золото: {math.floor(you.gold)}`,
		`Украдено вами: {you.stolen}. Украдено у вас: {you.lost}`,
	}, { { "Ещё раз" } })
	Show.clear()
	world = Raid.new(dry, rocks, { island.x, island.z })
	local root = Hero.get()
	if root then
		(root.Parent :: Model):PivotTo(CFrame.new(world.you.x, Land.height(world.you.x, world.you.z) + 4, world.you.z))
	end
end

local drawn = 0
local function frame(dt: number)
	local root, humanoid = Hero.get()
	if not root or not humanoid then
		return
	end
	local you = world.you
	if playing and not Screen.open then
		local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		look = if look.Magnitude > 0.01 then look.Unit else Vector3.zAxis
		local events = Raid.step(world, Stage.time(dt), {
			x = root.Position.X,
			z = root.Position.Z,
			fx = look.X,
			fz = look.Z,
			slap = Screen.wants("slap", true),
			dash = Screen.wants("dash"),
		})
		for _, event in events do
			Show.event(world, event)
			tell(event)
			if event.kind == "slap" and event.owner == you then
				Hero.swing(humanoid)
			elseif event.kind == "win" then
				task.spawn(finish)
			end
		end
		-- рывок и отброс двигают человечка, правила только говорят куда
		local go = humanoid.MoveDirection
		if you.rush > 0 then
			go = if go.Magnitude > 0.1 then go.Unit else look
			Hero.shove(root, go.X * 72, go.Z * 72)
		elseif you.kx ^ 2 + you.kz ^ 2 > 36 then
			Hero.shove(root, you.kx, you.kz)
		else
			Hero.shove(root)
		end
	end
	humanoid.WalkSpeed = if not playing or Screen.open or you.stun > 0 then 0 else Raid.pace(you)
	if humanoid.Sit ~= (you.stun > 0) then
		humanoid.Sit = you.stun > 0
	end
	Show.update(world, dt, root.CFrame)

	gold.Size = UDim2.fromScale(math.clamp(you.gold / Raid.GOAL, 0, 1), 1)
	goldText.Text = `{math.floor(you.gold)} из {Raid.GOAL}, +{Raid.income(world, you)} в секунду`
	local taking = you.from ~= nil and you.hold > 0
	;(grab.Parent :: any).Parent.Visible = taking
	if taking then
		grab.Size = UDim2.fromScale(math.clamp(you.hold, 0, 1), 1)
		grabText.Text = `Снимаете с гнезда: {Show.name(you.from)}`
	end
	for _, info in BUTTONS do
		draw[info.name](you.cools[info.name] / Raid.COOL[info.name], nil)
	end
	if not playing then
		return
	end
	local text, goal, color = guide()
	point(goal, color)
	drawn += dt
	if drawn > 0.3 then
		drawn = 0
		Screen.goal(text)
		local list = table.clone(world.owners)
		table.sort(list, function(a, b)
			return a.gold > b.gold
		end)
		local lines = {}
		for index, owner in list do
			lines[index] = { owner.name, math.floor(owner.gold), owner == you }
		end
		Screen.board(lines)
	end
end

-- Деревья и камни не пускают: те же круги, по которым бегают соседи
for _, rock in rocks do
	Ui.make("Part", {
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(14, rock.r * 2, rock.r * 2),
		CFrame = CFrame.new(rock.x, Land.height(rock.x, rock.z) + 5, rock.z) * CFrame.Angles(0, 0, math.pi / 2),
		Transparency = 1,
		Anchored = true,
		CanQuery = false,
	}, Stage.folder)
end

Effects.ready()
for species in Raid.kinds do
	Creature.warm(species)
end
Show.build(world)
task.spawn(Scenery.build, "GreenHills")
RunService:BindToRenderStep("Raid", Enum.RenderPriority.Camera.Value - 1, frame)

Screen.ask("Ваше логово", {
	if touch then "Большая кнопка: дубинка. Кнопка со стрелкой: рывок" else "Левая кнопка мыши: дубинка. Q: рывок. Правая кнопка мыши: камера",
	"Оглушайте диких чудовищ и носите их в своё логово",
	"Каждое приносит золото. Чем реже, тем больше",
	"Воруйте у соседей и отбивайте своё: они тоже воруют",
	`Кто первым накопит {Raid.GOAL} золота, тот и победил`,
}, { { "Начать" } })
playing = true
Screen.start()
Music.set(true)
