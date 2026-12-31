-- Бой на экране: арена, камера, показ событий и кнопки хода. Всё решает сервер, здесь только картинка.
-- Арена стоит высоко в небе и видна только этому игроку.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Creature = require(script.Parent.Creature)
local Effects = require(script.Parent.Effects)
local Music = require(script.Parent.Music)
local Scenes = require(script.Parent.Scenes)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)
local Wild = require(script.Parent.Wild)
local Data = require(ReplicatedStorage.Shared.Data)

local BattleEvent = ReplicatedStorage.BattleEvent

-- live и view ставит только проба trials/live: бой в реальном времени вместо выбора хода и его камера
local Fight = { active = false, changed = function() end, live = nil :: any, view = nil :: any }

local ARENA = Vector3.new(0, 1500, 0)
local GAP = 7 -- от центра арены до бойца
local GONE_SECONDS = 15 -- побеждённое существо не видно столько времени

local CLIPS = {
	slash = "Attack",
	slam = "Attack",
	bolt = "Cast",
	beam = "Cast",
	burst = "Cast",
	rain = "Cast",
	thunder = "Cast",
	storm = "Cast",
	aura = "Buff",
	heal = "Buff",
	shield = "Buff",
}
local HIT_AT = 0.45 -- доля движения, когда удар попадает

-- Что стоит вокруг арены: предметы, материал и цвет земли, каменный пол и его окрас.
local THEMES = {
	Tower = {
		{ "Column", "Brazier", "Column", "Banner" },
		Enum.Material.Marble,
		Color3.fromRGB(176, 172, 196),
		"SkyLimit",
	},
	Square = {
		{ "Column", "Banner", "Column", "Lamp" },
		Enum.Material.Cobblestone,
		Color3.fromRGB(150, 145, 138),
		"GreenHills",
		"Square",
	},
	GreenHills = {
		{ "Oak", "Pine", "Rocks", "Oak", "Bush" },
		Enum.Material.Grass,
		Color3.fromRGB(104, 158, 74),
		"GreenHills",
	},
	OldForest = {
		{ "Pine", "GlowCap", "DeadTree", "Totem", "Pine", "Oak" },
		Enum.Material.LeafyGrass,
		Color3.fromRGB(74, 116, 70),
		"OldForest",
	},
	FireMountains = {
		{ "LavaCrag", "SkullPike", "Basalt", "CharTree", "LavaRocks", "FireCrystal" },
		Enum.Material.Basalt,
		Color3.fromRGB(84, 70, 72),
		"FireMountains",
	},
	SkyLimit = {
		{ "SkyColumn", "CloudTree", "WingStatue", "SkyCrystal", "CloudTree", "SkyColumn" },
		Enum.Material.Grass,
		Color3.fromRGB(126, 178, 104),
		"SkyLimit",
	},
	Ruins = {
		{ "Column", "Obelisk", "Palm", "Ruin", "Brazier", "Urns" },
		Enum.Material.Sand,
		Color3.fromRGB(222, 192, 140),
		"Ruins",
	},
}

local stage = Ui.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, Ui.gui)

-- Панель бойца: знак стихии у края экрана, имя, здоровье и действующие эффекты. У соперника всё отражено.
local function fighterPanel(right: boolean)
	local x = if right then 1 else 0
	local side = if right then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
	local left = if right then 12 else 62 -- где начинаются надписи: с другой стороны знак
	local frame = Ui.make("Frame", {
		AnchorPoint = Vector2.new(x, 0),
		Position = UDim2.new(x, if right then -12 else 12, 0, 6),
		Size = UDim2.new(0.39, 0, 0, 72),
	}, stage)
	Ui.make("UISizeConstraint", { MaxSize = Vector2.new(330, 72) }, frame)
	Ui.skin(frame, "card")
	local crest = Ui.make("Frame", { Position = UDim2.new(x, if right then -57 else 9, 0, 12), Size = UDim2.fromOffset(48, 48) }, frame)
	Ui.skin(crest, "slot")
	local name = Ui.text({ Position = UDim2.fromOffset(left, 7), Size = UDim2.new(1, -74, 0, 20), TextXAlignment = side }, 15, frame)
	local fill, health = Ui.bar({ Position = UDim2.fromOffset(left, 29), Size = UDim2.new(1, -74, 0, 19) }, 13, frame, Ui.green)
	fill.AnchorPoint, fill.Position = Vector2.new(x, 0), UDim2.fromScale(x, 0) -- тает от середины экрана к краю
	local effects = Ui.text({
		Position = UDim2.fromOffset(left, 49),
		Size = UDim2.new(1, -74, 0, 17),
		TextColor3 = Color3.fromRGB(255, 214, 130),
		TextXAlignment = side,
	}, 12, frame)
	return { frame = frame, crest = crest, name = name, fill = fill, health = health, effects = effects }
end

local panels = { fighterPanel(false), fighterPanel(true) }
local timer = Ui.icon("gem", { -- камень с секундами на ход
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 2),
	Size = UDim2.fromOffset(78, 78),
	Visible = false,
}, stage)
local timerLabel = Ui.text({
	AnchorPoint = Vector2.one / 2,
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.5, 0.42),
	Text = "",
}, 24, timer)
Ui.outline(timerLabel, 2)
local message = Ui.text({
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -92),
	Size = UDim2.new(0.8, 0, 0, 30),
	Text = "",
}, 19, stage)
Ui.outline(message, 2)
local tip, tipText = Ui.plate({ -- подсказка обучающего боя: над кнопками, чтобы не закрывать бойцов
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -90),
	Size = UDim2.new(0.7, 0, 0, 44),
	Visible = false,
}, 15, stage)
tipText.TextColor3 = Ui.gold
Ui.border(tip)

local function setTimer(left: number?)
	timer.Visible = left ~= nil
	timerLabel.Text = if left then tostring(left) else ""
end

-- Подсказка встаёт на место строки о ходе боя.
local function setTip(words: string?)
	tip.Visible, message.Visible = words ~= nil, words == nil
	tipText.Text = words or ""
end
local actions = Ui.make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -8),
	Size = UDim2.new(0.98, 0, 0, 78),
	BackgroundTransparency = 1,
}, stage)
Ui.make("UISizeConstraint", { MaxSize = Vector2.new(800, 78) }, actions)
Ui.make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0.01, 0),
}, actions)

local arena: any = nil
local state: any = nil
local shown: any = {} -- [сторона] = { index, creature, marks, down }
local zoom, zoomTo = 1, 1
local FIELD = 55 -- угол камеры в бою, уже обычного: по краям меньше искажений
local wide = 70 -- какой угол был до боя
local away = 20 -- насколько камера отошла; при смене бойцов меняется плавно

-- крупные стоят дальше, чтобы морды не сходились
local function gapOf(pet): number
	return math.max(GAP, Creature.data(pet.species).front * Creature.scale(pet.stage) + 3.5)
end

local function placeOf(side: number): CFrame
	local pet = state.sides[side].pets[state.sides[side].active]
	local x = gapOf(pet) * (if side == 1 then -1 else 1)
	-- повёрнуты друг к другу и немного к камере
	return CFrame.lookAt(ARENA + Vector3.new(x, 0, 0), ARENA + Vector3.new(0, 0, 3))
end

local function moveCamera(dt: number)
	local camera = Workspace.CurrentCamera
	local view = Scenes.view or Fight.view
	if view then
		camera.CFrame, camera.FieldOfView = view(dt)
		return
	end
	camera.FieldOfView = FIELD
	local height, width = 5, GAP + 3 -- что должно попасть в кадр: рост и расстояние от центра до спины
	for _, entry in shown do
		height = math.max(height, entry.creature:height())
		width = math.max(width, gapOf(entry.pet) + math.max(3, entry.creature:front() * 0.7))
	end
	-- По высоте бойцы занимают около половины экрана: сверху полоски здоровья, снизу кнопки. На узком экране отходим дальше.
	local half = math.tan(math.rad(camera.FieldOfView / 2))
	local screen = camera.ViewportSize
	local back = 2 + math.max(14, height * 0.96 / half, width / (0.9 * half * screen.X / math.max(screen.Y, 1)))
	zoom += (zoomTo - zoom) * math.min(1, dt * 5)
	away += (back - away) * math.min(1, dt * 4)
	local sway = math.sin(os.clock() * 0.3) * 0.8
	local look = ARENA + Vector3.new(0, height * 0.4, 0)
	local eye = look + Vector3.new(sway, away * 0.3, away) * zoom + Effects.shakeOffset(dt)
	camera.CFrame = CFrame.lookAt(eye, look)
end

local function dismiss(side: number)
	local entry = shown[side]
	shown[side] = nil
	if entry then
		Effects.sync(entry.marks, entry.creature, {})
		entry.creature:destroy()
	end
end

local function setPanel(side: number, health: number)
	local pet = state.sides[side].pets[shown[side].index]
	local panel = panels[side]
	panel.name.Text = `{Ui.title(pet)}, {Data.families[pet.family].name}`
	Ui.clear(panel.crest)
	Ui.skin(panel.crest, "slot")
	Ui.icon(pet.family, { Position = UDim2.fromOffset(5, 5), Size = UDim2.new(1, -10, 1, -10) }, panel.crest)
	panel.name.TextColor3 = Color3.fromHex(Data.rarities[pet.rarity].color)
	panel.health.Text = `{health}/{pet.maxHealth}`
	TweenService:Create(panel.fill, TweenInfo.new(0.35), { Size = UDim2.fromScale(health / pet.maxHealth, 1) }):Play()
	if health <= 0 and not shown[side].down then
		shown[side].down = true
		Effects.sync(shown[side].marks, shown[side].creature, {})
		shown[side].creature:play("Faint")
		Sfx.play("faint")
	end
end

local function present(side: number, index: number): boolean
	if shown[side] and shown[side].index == index then
		return false
	end
	dismiss(side)
	local pet = state.sides[side].pets[index]
	local creature = Creature.new(pet.species, placeOf(side), arena, pet.paint, pet.stage)
	Effects.aura(creature, state.sides[side].aura)
	shown[side] = { index = index, pet = pet, creature = creature, marks = {}, down = false }
	return true
end

-- Плавно передвинуть бойца: к сопернику для удара и обратно.
local function slide(creature, to: CFrame, seconds: number)
	local from, began = creature.cframe, os.clock()
	while true do
		local t = math.min(1, (os.clock() - began) / seconds)
		creature.cframe = from:Lerp(to, t)
		if t >= 1 then
			return
		end
		task.wait()
	end
end

-- Возвращает true, если игрок пропустил показ.
local function play(event): boolean
	local show = event.show
	message.Text = event.text
	for side = 1, 2 do
		if present(side, event.active[side]) then
			local family = state.sides[side].pets[event.active[side]].family
			task.defer(Effects.enter, shown[side].creature, family)
		end
	end

	if show.actor then
		local actor, target = shown[show.actor].creature, shown[3 - show.actor].creature
		local pet = state.sides[show.actor].pets[shown[show.actor].index]
		local clip = if show.best then "Ultimate" else CLIPS[show.fx]
		local home = placeOf(show.actor)
		local melee = show.fx == "slash" or show.fx == "slam"
		local function strike()
			if show.dealt then
				target:play("Hit")
				Sfx.play("hit", if show.strong then 0.75 else 1)
				Effects.flash(target)
				local color = if show.strong then Color3.fromRGB(255, 196, 60) else Ui.white
				Effects.float(target, `-{show.dealt}`, color, show.strong or show.best)
			elseif show.missed then
				Effects.float(target, "Мимо", Ui.muted)
			end
		end
		if show.best and Scenes.has(pet.family, pet.species) then
			stage.Visible = false
			local skipped = Scenes.run(actor, target, pet.family, show.missed, strike)
			stage.Visible = true
			for side = 1, 2 do
				setPanel(side, event.health[side])
			end
			return skipped
		end
		if show.best then
			zoomTo = 0.8
		end
		if melee then
			local reach = target:front() + actor:front() * 0.7
			local toward = (placeOf(3 - show.actor).Position - home.Position).Unit
			local spot = placeOf(3 - show.actor).Position - toward * reach
			actor:play("Run", 1.5)
			slide(actor, CFrame.lookAt(spot, spot + toward), 0.3)
		end
		local length = math.min(actor:length(clip), if show.best then 1.6 else 1.1)
		if show.best then
			Effects.charge(actor, pet.family, length * HIT_AT)
		end
		actor:play(clip, actor:length(clip) / length)
		task.wait(math.max(0, length * HIT_AT - (if show.missed then 0 else Effects.lead(actor, show.slot))))
		Sfx.play(if show.missed then "miss" else show.fx)
		if not show.missed then
			Effects.cast(show.fx, actor, target, pet.family, show.best, show.slot)
		end
		strike()
		for side = 1, 2 do
			setPanel(side, event.health[side])
		end
		if melee then
			task.wait(length * 0.35)
			slide(actor, home, 0.25)
			if not shown[show.actor].down then
				actor:play("Idle")
			end
		end
		zoomTo = 1
		return show.best and event.seconds > 3 -- сцена не собралась, её время не ждём
	end

	if show.trap ~= nil then
		Sfx.play("trap")
		Effects.trap(shown[1].creature, shown[2].creature, show.trap, show.kind)
	elseif show.healed then
		Sfx.play("heal")
		Effects.float(shown[show.on].creature, `+{show.healed}`, Color3.fromRGB(130, 240, 140))
	elseif show.dealt then
		shown[show.on].creature:play("Hit")
		Effects.float(shown[show.on].creature, `-{show.dealt}`, Color3.fromRGB(255, 150, 90))
	elseif show.effect then
		local entry = shown[show.on]
		local now = {}
		for key in entry.marks do
			now[key] = true
		end
		now[show.effect] = true
		Effects.sync(entry.marks, entry.creature, now)
		Effects.float(entry.creature, Data.effects[show.effect].name, Color3.fromRGB(255, 226, 150))
	end
	for side = 1, 2 do
		setPanel(side, event.health[side])
	end
	return false
end

-- Собирает пол и декорации арены заранее.
function Fight.warm(location: string)
	local theme = THEMES[location] or THEMES.GreenHills
	Creature.warm("Floor" .. theme[4], theme[5])
	Creature.warm("Seal" .. theme[4], theme[5])
	for _, kind in theme[1] do
		Creature.warm(kind)
	end
end

local function buildArena(location: string)
	local theme = THEMES[location] or THEMES.GreenHills
	arena = Ui.make("Folder", { Name = "Arena" }, Workspace)
	local function disk(top: number, height: number, width: number, color: Color3, material: Enum.Material)
		Ui.make("Part", {
			Anchored = true,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(height, width, width),
			CFrame = CFrame.new(ARENA + Vector3.yAxis * (top - height / 2)) * CFrame.Angles(0, 0, math.pi / 2),
			Color = color,
			Material = material,
		}, arena)
	end
	disk(-0.3, 2, 96, theme[3], theme[2])
	disk(-2.3, 5, 78, Color3.fromRGB(112, 98, 86), Enum.Material.Rock)
	disk(-7.3, 5, 52, Color3.fromRGB(94, 82, 74), Enum.Material.Rock)
	disk(-0.06, 1, 50, theme[3]:Lerp(Color3.fromRGB(110, 104, 98), 0.7), Enum.Material.Slate) -- под каменным полом, пока он собирается
	local lamp = Ui.make("Part", { -- мягкий свет от камеры: тёмные бойцы не сливаются с фоном
		Anchored = true,
		CanCollide = false,
		Transparency = 1,
		Size = Vector3.one,
		CFrame = CFrame.new(ARENA + Vector3.new(0, 15, 17)),
	}, arena)
	Ui.make("PointLight", { Brightness = 0.3, Range = 45, Color = Color3.fromRGB(255, 240, 222) }, lamp)
	local home = arena
	local function stand(kind: string, at: CFrame, paint: string?)
		local model = Creature.still(kind, at, nil, paint)
		if home.Parent then
			model.Parent = home
		end
	end
	task.spawn(function()
		stand("Seal" .. theme[4], CFrame.new(ARENA) * CFrame.Angles(0, math.pi, 0), theme[5]) -- верх герба от камеры
		for quarter = 1, 4 do
			stand("Floor" .. theme[4], CFrame.new(ARENA) * CFrame.Angles(0, quarter * math.pi / 2, 0), theme[5])
		end
	end)
	task.spawn(function()
		for row, count in { 11, 12 } do -- полукругом позади бойцов в два ряда, задние стоят в просветах
			for index = 1, count do
				local angle = math.pi * (index - row / 2) / 11
				local radius = (if row == 1 then 30 else 40) + 3 * (index % 2)
				local spot = ARENA + Vector3.new(math.cos(angle) * radius * 1.08, -0.4, -math.sin(angle) * radius)
				stand(theme[1][1 + (index * row) % #theme[1]], CFrame.new(spot) * CFrame.Angles(0, angle * 2 + row, 0))
			end
		end
	end)
end

local function enter()
	Fight.active = true
	stage.Visible = true
	Music.battle(if state.guardian then "Guardian" else "Battle")
	buildArena(state.location)
	task.spawn(function() -- детали сцен особых ударов собираются, пока игрок выбирает ход
		for _, side in state.sides or {} do -- у показа пробуждения бойцов нет
			for _, pet in side.pets do
				Scenes.has(pet.family, pet.species)
			end
		end
	end)
	Workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
	wide, Workspace.CurrentCamera.FieldOfView = Workspace.CurrentCamera.FieldOfView, FIELD
	zoom, zoomTo = 1.5, 1 -- камера подъезжает к бойцам
	RunService:BindToRenderStep("Fight", Enum.RenderPriority.Camera.Value + 1, moveCamera)
	Fight.changed()
end

local function exit()
	RunService:UnbindFromRenderStep("Fight")
	dismiss(1)
	dismiss(2)
	arena:Destroy()
	stage.Visible = false
	setTip(nil)
	Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	Workspace.CurrentCamera.FieldOfView = wide
	Fight.active = false
	Fight.changed()
end

local waiting = nil -- ход, на который ждём ответ игрока

local function send(kind: string, index: number?)
	waiting = nil
	setTimer(nil)
	setTip(nil)
	Ui.clear(actions)
	message.Text = if state.duel then "Ждём, что решит соперник" else ""
	BattleEvent:FireServer(state.turn, kind, index)
end

local function drawSwitch()
	Ui.clear(actions)
	for index, pet in state.sides[1].pets do
		local usable = index ~= state.sides[1].active and pet.health > 0
		Ui.click(
			{
				LayoutOrder = index,
				Size = UDim2.fromScale(0.24, 1),
				BackgroundColor3 = Ui.familyColor(pet.family),
				Text = `{pet.name}, ур. {pet.level}`,
			},
			14,
			actions,
			if usable
				then function()
					send("switch", index)
				end
				else nil,
			{ icon = pet.family, note = `Здоровье {pet.health}/{pet.maxHealth}` }
		)
	end
end

-- Выбор ловушки: обычных сколько угодно, хорошие куплены в магазине.
local function drawTraps(back: () -> ())
	Ui.clear(actions)
	local function choice(order: number, icon: string, words: string, note: string, color: Color3, onClick: (() -> ())?)
		local props = { LayoutOrder = order, Size = UDim2.fromScale(0.27, 1), BackgroundColor3 = color, Text = words }
		Ui.click(props, 14, actions, onClick, { icon = icon, note = note })
	end
	choice(0, "trap", "Обычная ловушка", `Шанс {math.floor(state.trapChance * 100)}%`, Ui.green, function()
		send("trap")
	end)
	for index, trap in Data.traps do
		local own = state.traps[index]
		choice(
			index,
			"trap" .. trap.id,
			`{trap.name}: {own.count}`,
			if own.works then `Шанс {math.floor(own.chance * 100)}%` else "Не для эпических",
			Color3.fromHex(trap.color):Lerp(Color3.new(), 0.45),
			if own.count > 0 and own.works
				then function()
					send("trap", index)
				end
				else nil
		)
	end
	Ui.click({ LayoutOrder = 9, Size = UDim2.fromScale(0.14, 1), Text = "Назад" }, 14, actions, back)
end

local function drawActions()
	if state.wait then
		Ui.clear(actions)
		message.Text = "Соперник выбирает, кого отправить в бой"
		return
	elseif state.mustReplace then
		message.Text = "Боец повержен. Кого отправить в бой?"
		drawSwitch()
		return
	end
	Ui.clear(actions)
	message.Text = if state.floor
		then `Башня испытаний, этаж {state.floor}. Ваш ход`
		elseif state.duel then `Дуэль с игроком {state.duel}. Ваш ход`
		else "Ваш ход"
	local pet = state.sides[1].pets[state.sides[1].active]
	local foe = state.sides[2].pets[state.sides[2].active]
	local mul = Data.familyMultiplier(pet.family, foe.family)
	if state.tutorial then
		setTip(
			if state.trapChance > 0
				then "Соперник ослаблен! Бросьте ловушку, и существо станет вашим"
				elseif mul > 1 then "Нажмите на способность, чтобы ударить. Зелёная стрелка: ваша стихия сильнее"
				elseif mul < 1 then "Нажмите на способность, чтобы ударить. Красная стрелка: стихия соперника сильнее"
				else "Нажмите на способность, чтобы ударить соперника"
		)
	end
	for slot, index in pet.abilities do
		local ability = Data.species[pet.species].abilities[index]
		local left = pet.cooldowns[slot]
		local button = Ui.click(
			{
				LayoutOrder = slot,
				Size = UDim2.fromScale(0.2, 1),
				BackgroundColor3 = Ui.familyColor(pet.family),
				Text = ability.name,
			},
			14,
			actions,
			if left == 0
				then function()
					send("ability", slot)
				end
				else nil,
			{ note = if left > 0 then `через {left}` else Ui.describe(ability) }
		)
		if index == 6 then
			Ui.border(button)
		end
		if ability.power and mul ~= 1 then -- стихия сильнее или слабее соперника
			Ui.icon("up", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, 3, 0, -5),
				Size = UDim2.fromOffset(24, 24),
				Rotation = if mul > 1 then 0 else 180,
				ImageColor3 = if mul > 1 then Color3.fromRGB(110, 240, 90) else Color3.fromRGB(255, 90, 76),
				ZIndex = 3,
			}, button)
		end
	end
	local canSwitch = false
	for index, other in state.sides[1].pets do
		canSwitch = canSwitch or (index ~= state.sides[1].active and other.health > 0)
	end
	Ui.click(
		{ LayoutOrder = 4, Size = UDim2.fromScale(0.105, 1), Text = "Сменить" },
		12,
		actions,
		if canSwitch
			then function()
				drawSwitch()
				Ui.click({ LayoutOrder = 9, Size = UDim2.fromScale(0.14, 1), Text = "Назад" }, 14, actions, drawActions)
			end
			else nil,
		{ icon = "claw", above = true }
	)
	local trap = not state.duel and Ui.click(
		{
			LayoutOrder = 5,
			Size = UDim2.fromScale(0.125, 1),
			BackgroundColor3 = Ui.green,
			Text = if state.noTrap then "Не поймать" else `Ловушка {math.floor(state.trapChance * 100)}%`,
		},
		12,
		actions,
		if state.trapChance > 0
			then function()
				for _, own in state.traps do
					if own.count > 0 then
						drawTraps(drawActions)
						return
					end
				end
				send("trap")
			end
			else nil,
		{ icon = "trap", above = true }
	)
	if trap and state.tutorial and state.trapChance > 0 then
		Ui.border(trap)
	end
	Ui.click({ LayoutOrder = 6, Size = UDim2.fromScale(0.105, 1), BackgroundColor3 = Ui.red, Text = if state.duel then "Сдаться" else "Уйти" }, 12, actions, function()
		send("flee")
	end, { icon = "cross", above = true })
end

local function drawResult(lines: { string }, low: boolean?) -- low: внизу экрана, чтобы не закрыть существо
	message.Text = ""
	setTip(nil)
	setTimer(nil)
	local page, head = Ui.window(UDim2.new(0.66, 0, 0, 102 + 25 * #lines), stage, lines[1])
	local panel = page.Parent :: Frame
	local title = head :: TextLabel
	title.Size, title.TextXAlignment = UDim2.new(1, -48, 0, 31), Enum.TextXAlignment.Center
	if low then
		panel.AnchorPoint, panel.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -8)
	end
	for index = 2, #lines do
		Ui.text({ Position = UDim2.fromOffset(0, (index - 2) * 25 + 2), Size = UDim2.new(1, 0, 0, 22), Text = lines[index] }, 16, page)
	end
	local done = Instance.new("BindableEvent")
	Ui.click({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(170, 46),
		BackgroundColor3 = Ui.green,
		Text = "Дальше",
	}, 18, page, function()
		done:Fire()
	end)
	done.Event:Wait()
	panel:Destroy()
end

local function settle()
	for side = 1, 2 do
		local own = state.sides[side]
		local pet = own.pets[own.active]
		present(side, own.active)
		setPanel(side, pet.health)
		local names = {}
		for key in pet.effects do
			table.insert(names, Data.effects[key].name)
		end
		table.sort(names)
		panels[side].effects.Text = table.concat(names, ", ")
		Effects.sync(shown[side].marks, shown[side].creature, if pet.health > 0 then pet.effects else {})
	end
end

local function countdown(turn: number)
	for left = state.seconds, 1, -1 do
		if waiting ~= turn then
			return
		end
		setTimer(left)
		task.wait(1)
	end
end

-- Показ пробуждения: существо собирает силу, вспыхивает и предстаёт новым. pet: каким оно стало.
local function awaken(pet, lines: { string })
	local family = Data.species[pet.species].family
	state = { location = "Square", guardian = true }
	for _, panel in panels do
		panel.frame.Visible = false
	end
	Ui.clear(actions)
	enter()
	local function show(stage: number?)
		dismiss(1)
		local creature = Creature.new(pet.species, CFrame.lookAt(ARENA, ARENA + Vector3.new(-3, 0, 1.8)), arena, pet.paint, stage)
		shown[1] = { pet = pet, creature = creature, marks = {} }
		return creature
	end
	local creature = show(if pet.stage > 1 then pet.stage - 1 else nil)
	message.Text = `{Data.species[pet.species].name} пробуждается...`
	task.wait(1.2)
	zoomTo = 0.7
	creature:play("Buff", creature:length("Buff") / 2)
	Effects.charge(creature, family, 2)
	Sfx.play("storm")
	task.wait(2)
	creature = show(pet.stage)
	creature:play("Ultimate")
	Effects.enter(creature, family)
	Effects.cast("burst", creature, creature, family, true)
	Sfx.play("burst")
	task.wait(creature:length("Ultimate") * 0.7)
	zoomTo = 0.85
	task.spawn(Sfx.tune, true)
	drawResult(lines, true)
	Music.battle(nil)
	exit()
	for _, panel in panels do
		panel.frame.Visible = true
	end
end

local queue = {}

function Fight.awaken(pet, lines: { string })
	table.insert(queue, { awaken = pet, lines = lines })
	if #queue == 1 then
		Fight.run()
	end
end

function Fight.run()
	while queue[1] do
		if queue[1].awaken then
			awaken(queue[1].awaken, queue[1].lines)
			table.remove(queue, 1)
			continue
		end
		state = queue[1]
		waiting = nil
		setTimer(nil)
		Ui.clear(actions)
		if not Fight.active then
			enter()
		end
		if #state.events == 0 then
			settle()
		end
		for _, event in state.events do
			local began = os.clock()
			local skipped = play(event)
			task.wait(if skipped then 1 else event.seconds - (os.clock() - began))
		end
		if state.result then
			local foe = state.sides[2].pets[1]
			local gone = foe.health <= 0 or shown[2].creature.hidden
			if not gone then
				settle()
			elseif not (state.tutorial or state.floor or state.duel or state.boss) then
				Wild.leave(foe.species, foe.level, GONE_SECONDS)
			end
			Music.battle(nil)
			task.spawn(Sfx.tune, state.won)
			drawResult(state.result)
			exit()
		else
			settle()
			if Fight.live then
				Fight.live({
					state = state,
					shown = shown,
					panels = panels,
					stage = stage,
					message = message,
					arena = arena,
					middle = ARENA,
					clips = CLIPS,
					placeOf = placeOf,
					present = present,
					setPanel = setPanel,
					late = function(): boolean -- сервер уже закончил бой сам
						return #queue > 1
					end,
				})
			else
				drawActions()
				waiting = state.turn
				task.spawn(countdown, state.turn)
			end
		end
		table.remove(queue, 1)
	end
end

function Fight.start()
	Effects.ready()
	BattleEvent.OnClientEvent:Connect(function(newState)
		table.insert(queue, newState)
		if #queue == 1 then
			Fight.run()
		end
	end)
end

return Fight
