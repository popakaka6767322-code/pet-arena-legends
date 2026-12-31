-- Проба «Живой бой»: вся нынешняя игра, но в бою нет ходов. Призыватель сам бегает по арене, командует и уклоняется.
-- Правила в Duel.luau, здесь управление, камера и показ.
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent
local Creature = require(Client.Creature)
local Effects = require(Client.Effects)
local Fight = require(Client.Fight)
local Hero = require(Client.Hero)
local Scenes = require(Client.Scenes)
local Screen = require(Client.Screen)
local Sfx = require(Client.Sfx)
local Stage = require(Client.Stage)
local Ui = require(Client.Ui)
local Data = require(ReplicatedStorage.Shared.Data)
local Duel = require(Client.Duel)(Data)

local BattleEvent = ReplicatedStorage.BattleEvent
local kit = Effects.kit
local up = Vector3.yAxis
local GOLD = Color3.fromRGB(255, 206, 84)
local WARN = Color3.fromRGB(255, 104, 84)

-- Значок способности по её виду, у ударов стихией знак стихии.
local ICONS = { slash = "claw", slam = "skull", aura = "up", heal = "flask", shield = "gem" }

Screen.keys({
	[Enum.KeyCode.One] = "a1",
	[Enum.KeyCode.Two] = "a2",
	[Enum.KeyCode.Three] = "a3",
	[Enum.KeyCode.R] = "best",
	[Enum.KeyCode.E] = "back",
	[Enum.KeyCode.Q] = "dash",
	[Enum.KeyCode.LeftShift] = "dash",
	[Enum.KeyCode.F] = "trap",
	[Enum.KeyCode.Four] = "s1",
	[Enum.KeyCode.Five] = "s2",
	[Enum.KeyCode.ButtonX] = "a1",
	[Enum.KeyCode.ButtonY] = "a2",
	[Enum.KeyCode.ButtonB] = "a3",
	[Enum.KeyCode.ButtonR2] = "best",
	[Enum.KeyCode.ButtonL2] = "dash",
	[Enum.KeyCode.ButtonL1] = "back",
	[Enum.KeyCode.ButtonR1] = "trap",
})

local beads = Stage.beads(GOLD, 0.9)

-- Невидимая стена по краю арены, чтобы не упасть с неба.
local function fence(arena: Instance, middle: Vector3)
	for index = 1, 28 do
		local angle = index / 28 * 2 * math.pi
		local spot = middle + Vector3.new(math.cos(angle), 0, math.sin(angle)) * (Duel.EDGE + 1.5) + up * 12
		Ui.make("Part", {
			Anchored = true,
			Transparency = 1,
			CanQuery = false,
			Size = Vector3.new(6.5, 26, 1),
			CFrame = CFrame.lookAt(spot, Vector3.new(middle.X, spot.Y, middle.Z)),
		}, arena)
	end
end

-- То, во что Effects бросает заклинание, когда цель не существо, а место на полу.
local function spotAt(at: Vector3)
	return setmetatable({ species = "GoblinRaider", size = 1, cframe = CFrame.new(at) }, Creature) :: any
end

local taught = { zone = false, spark = false, back = false, best = false } -- чему игрок уже научился
local before: CFrame? = nil -- где игрок стоял до боя

function Fight.live(fight)
	local state, shown, middle = fight.state, fight.shown, fight.middle
	if state.duel then -- в пробе дуэлей нет
		Screen.say("В этой пробе дуэлей нет")
		BattleEvent:FireServer(state.turn, "flee")
		return
	end
	local root, humanoid = Hero.get()
	if not root or not humanoid then
		BattleEvent:FireServer(state.turn, "flee")
		return
	end
	local character = root.Parent :: Model
	Effects.ready()

	-- Арена вместо острова: пол ровный
	local land = Stage.ground
	function Stage.ground(x: number, z: number): (Vector3, Vector3)
		return Vector3.new(x, middle.Y + 0.05, z), up
	end
	fence(fight.arena, middle)

	local duel = Duel.new(state.sides, function(pet): number
		return Creature.data(pet.species).front * Creature.scale(pet.stage)
	end, { noTrap = state.noTrap, sure = state.tutorial })
	if not before then
		before = character:GetPivot()
	end
	character:PivotTo(CFrame.lookAt(middle + Vector3.new(duel.you.x, 3.2, duel.you.z), middle + Vector3.new(0, 3.2, 0)))

	-- Показ существ

	local bodies = {}
	local function bodyOf(side: number)
		local creature = shown[side].creature
		if not bodies[side] or bodies[side].creature ~= creature then
			bodies[side] = { species = creature.species, creature = creature, size = creature.size, busy = 0, lean = up, popped = -9 }
		end
		return bodies[side]
	end
	local function matterOf(unit)
		return kit.matter[unit.pet.family]
	end

	-- Экран

	local pad = Ui.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, fight.stage)
	local tip, tipText = Ui.plate({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 84), Size = UDim2.new(0.5, 0, 0, 38), Visible = false }, 15, pad)
	tipText.TextColor3 = Ui.gold
	local rage, rageText = Screen.bar(1, Color3.fromRGB(236, 178, 48), pad)
	local hearts = {}
	for index = 1, Duel.HEARTS do
		hearts[index] = Ui.make("Frame", { -- камни жизни призывателя
			AnchorPoint = Vector2.one / 2,
			Position = UDim2.new(0.5, (index - (Duel.HEARTS + 1) / 2) * 26, 1, -47),
			Size = UDim2.fromOffset(15, 15),
			Rotation = 45,
			BackgroundColor3 = Ui.red,
		}, pad)
		Ui.make("UIStroke", { Thickness = 2, Color = Color3.fromRGB(20, 16, 26) }, hearts[index])
	end
	if Screen.touch then -- справа внизу тесно от кнопок
		local bar = (rage.Parent :: Instance).Parent :: GuiObject
		bar.Position -= UDim2.fromScale(0.12, 0)
		fight.message.Position = UDim2.new(0.38, 0, 1, -58)
		for _, heart in hearts do
			heart.Position -= UDim2.fromScale(0.12, 0)
		end
	end
	local buttons, cluster = {}, nil :: any
	local leave = false
	local function drawButtons()
		if cluster then
			cluster:Destroy()
		end
		cluster = Ui.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, pad)
		buttons = {}
		local unit = duel.units[1]
		local touch = Screen.touch
		local function add(name: string, icon: string, key: string, label: string?, size: number, x: number, y: number, color: Color3?)
			buttons[name] = Screen.button({
				name = name, icon = icon, key = key, size = size, x = x, y = y, color = color, parent = cluster,
				label = if label then (if touch then label else `{key}  {label}`) else nil,
			})
		end
		for slot in unit.pet.abilities do
			local ability = Duel.ability(unit, slot)
			local color, place = Ui.familyColor(unit.pet.family), #unit.pet.abilities - slot
			if touch then -- справа внизу стоит кнопка прыжка, всё остальное вокруг неё; имя удара пишет полоса боя
				add("a" .. slot, ICONS[ability.fx] or unit.pet.family, "", nil, 58, 150 + place * 66, 42, color)
			else
				add("a" .. slot, ICONS[ability.fx] or unit.pet.family, tostring(slot), ability.name, 68, 62 + place * 104, 62, color)
			end
		end
		if touch then
			add("dash", "arrow", "", "Рывок", 54, 58, 128)
			add("back", "horn", "", "Назад!", 54, 126, 114)
			add("best", "star", "", "Особый", 60, 198, 114, Ui.red)
		else
			add("dash", "arrow", "Q", "Рывок", 58, 62, 170)
			add("back", "horn", "E", "Назад!", 58, 160, 164)
			add("best", "star", "R", "Особый", 74, 262, 172, Ui.red)
		end
		if not state.noTrap then
			add("trap", "trap", "F", nil, if touch then 50 else 58, if touch then 126 else 362, if touch then 184 else 164, Ui.green)
		end
		local place = 0
		for index, pet in duel.sides[1].pets do
			if index ~= unit.index then
				place += 1
				local mine = place
				Ui.click({
					Position = UDim2.fromOffset(12, 86 + (mine - 1) * 50),
					Size = UDim2.fromOffset(176, 44),
					BackgroundColor3 = Ui.familyColor(pet.family),
					Text = pet.name,
				}, 13, cluster, if pet.health > 0 then function()
					Screen.press("s" .. mine)
				end else nil, { icon = pet.family, note = if pet.health > 0 then `{if touch then "" else `{mine + 3}: `}{pet.health}/{pet.maxHealth}` else "повержен" })
			end
		end
		Ui.click({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 86), Size = UDim2.fromOffset(96, 34), BackgroundColor3 = Ui.button, Text = "Уйти" }, 13, cluster, function()
			leave = true
		end)
	end

	-- Камера за спиной призывателя, смотрит на соперника

	local yaw, near = nil :: number?, 0
	local veils = {} -- [место декорации] = насколько она прозрачна
	local function part(eye: Vector3, dt: number) -- деревья и колонны между камерой и игроком не закрывают бой
		local between = eye:Lerp(root.Position, 0.5)
		for _, thing in fight.arena:GetChildren() do
			local block = if thing:IsA("Model") then thing:FindFirstChildWhichIsA("BasePart", true) else nil
			local at = if block then block.CFrame.Position else middle
			if math.abs(at.X - middle.X) + math.abs(at.Z - middle.Z) > 27 then
				local close = (at.X - between.X) ^ 2 + (at.Z - between.Z) ^ 2 < 17 ^ 2
				local was = veils[at.X] or 0
				local veil = math.clamp(was + (if close then dt else -dt) * 5, 0, 1)
				if veil ~= was then
					veils[at.X] = veil
					for _, piece in thing:GetDescendants() do
						if piece:IsA("BasePart") then
							piece.LocalTransparencyModifier = veil
						end
					end
				end
			end
		end
	end
	function Fight.view(dt: number): (CFrame, number)
		local foe = duel.units[2]
		local at = root.Position
		local tall = if shown[2] then shown[2].creature:height() else 5
		local dx, dz = middle.X + foe.x - at.X, middle.Z + foe.z - at.Z
		local gap = math.sqrt(dx * dx + dz * dz)
		if gap > 5 or not yaw then
			local want = math.atan2(-dx, -dz)
			local off = (want - (yaw or want) + math.pi) % (2 * math.pi) - math.pi
			yaw = (yaw or want) + off * math.min(1, dt * 3.2)
		end
		near += (gap - near) * math.min(1, dt * 3)
		local far = 12.5 + tall * 0.5 + math.max(0, 9 - near) * 0.5
		local look = at:Lerp(middle + Vector3.new(foe.x, tall * 0.35, foe.z), 0.46)
		local back = CFrame.Angles(0, yaw :: number, 0)
		local eye = at + back:VectorToWorldSpace(Vector3.new(0, 0, far)) + up * (9.5 + tall * 0.35)
		part(eye, dt)
		return CFrame.lookAt(eye, look) + Effects.shakeOffset(dt), 66
	end

	local still = 0 -- до этой секунды соперника показывает ловушка
	local function redraw(dt: number)
		for side, unit in duel.units do
			local body = bodyOf(side)
			if side == 2 and os.clock() < still then
				continue
			end
			Stage.place(body, middle.X + unit.x, middle.Z + unit.z, Vector3.new(unit.fx, 0, unit.fz), dt, unit.y, nil, true)
			if unit.pet.health > 0 then
				Stage.walk(body, math.sqrt(unit.vx ^ 2 + unit.vz ^ 2))
			end
		end
		local places = {}
		for index, spark in duel.sparks do
			local t = math.min(1, spark.age / 0.35)
			local x, z = spark.fromX + (spark.x - spark.fromX) * t, spark.fromZ + (spark.z - spark.fromZ) * t
			places[index] = middle + Vector3.new(x, 1.1 + math.sin(t * math.pi) * 4 + 0.25 * math.sin(os.clock() * 5 + index), z)
			if spark.age > 7 and os.clock() * 6 % 1 < 0.4 then -- скоро погаснет: мигает
				places[index] -= up * 50
			end
		end
		beads(places)
	end

	local function name(unit): string
		return unit.pet.name
	end
	local best = false -- игрок попросил особый удар
	local on = {}

	function on.bite(event)
		Stage.windUp(bodyOf(1), false, 0.26)
	end
	function on.cast(event)
		local body, clip = bodyOf(1), fight.clips[event.ability.fx]
		body.clip, body.hit = clip, body.creature:length(clip) * 0.45
		Stage.act(body, clip, 0, body.hit, 0.38)
		fight.message.Text = `{name(event.unit)}: {event.ability.name}`
	end
	function on.blow(event)
		local actor, target = bodyOf(1), bodyOf(2)
		Stage.follow(actor)
		if event.bite then
			Stage.claws(target.creature:middle(), matterOf(event.unit), 2.2 * math.clamp(actor.creature:height() / 5, 0.6, 1.5))
			Sfx.play("hit", 1.15)
		else
			Sfx.play(event.ability.fx)
			local pet = event.unit.pet
			local slot = table.find(Data.species[pet.species].abilities, event.ability)
			Effects.cast(event.ability.fx, actor.creature, target.creature, pet.family, nil, slot)
		end
	end
	function on.wind(event)
		local body = bodyOf(2)
		local clip = if event.way == "chant" then "Buff" else fight.clips[event.way] or "Cast"
		body.clip, body.hit = clip, body.creature:length(clip) * 0.45
		Stage.act(body, clip, 0, body.hit, event.seconds)
		fight.message.Text = if event.way == "chant" then `{name(event.unit)} колдует: сбейте ударом!` else `{name(event.unit)}: {event.ability.name}`
	end
	function on.zone(event)
		local zone = event.zone
		local mark = table.clone(zone)
		mark.x, mark.z = middle.X + zone.x, middle.Z + zone.z
		Stage.mark(zone, mark, zone.left)
	end
	function on.strike(event)
		local zone, matter = event.zone, matterOf(event.unit)
		local body = bodyOf(2)
		Stage.unmark(zone)
		Stage.follow(body)
		local at = middle + Vector3.new(zone.x, 0.05, zone.z)
		local fx = zone.kind
		if zone.shape == "circle" then
			Stage.slam(at, matter, zone.radius)
			if fx ~= "slam" then
				for _ = 1, 3 do
					Stage.flame(at + kit.around(math.random() * 6, zone.radius * 0.6 * math.random()), matter, 2.4, 5, 0.6)
				end
			end
		else
			local way = Vector3.new(zone.dx, 0, zone.dz)
			local reach = math.min(zone.long, 30)
			if fx == "slash" then
				Stage.claws(at + way * (reach - 2) + up * 2.4, matter, 3.4, true)
			else
				Effects.cast(fx, body.creature, spotAt(at + way * reach), event.unit.pet.family)
			end
			for step = 1, 6 do
				kit.puff(at + way * reach * step / 6 + up, matter, 5, 1, 6, 2)
			end
		end
		if zone.first then
			Sfx.play(fx)
		end
	end
	function on.hit(event)
		local side = event.unit.side
		local body = bodyOf(side)
		Stage.hit(body, matterOf(duel.units[3 - side]), event.best or event.strong)
		if event.ability or event.effect then
			Effects.float(body.creature, `-{event.dealt}`, if event.effect then Color3.fromRGB(255, 150, 90) elseif event.strong then Color3.fromRGB(255, 196, 60) else Ui.white, event.strong or event.best)
		end
		if side == 1 then
			Sfx.play("hit", 0.8)
		end
		fight.setPanel(side, event.unit.pet.health)
	end
	function on.miss(event)
		Effects.float(bodyOf(event.unit.side).creature, "Мимо", Ui.muted)
	end
	function on.heal(event)
		Effects.float(bodyOf(event.unit.side).creature, `+{event.healed}`, Color3.fromRGB(130, 240, 140))
		fight.setPanel(event.unit.side, event.unit.pet.health)
	end
	function on.effect(event)
		Effects.float(bodyOf(event.unit.side).creature, Data.effects[event.effect].name, Color3.fromRGB(255, 226, 150))
	end
	function on.broken(event)
		for _, zone in duel.zones do
			Stage.unmark(zone)
		end
		Effects.float(bodyOf(2).creature, "Сорвано!", GOLD, true)
		Stage.act(bodyOf(2), "Hit", 0, 0.5, 0.45)
	end
	function on.back(event)
		local body = bodyOf(1)
		body.busy = 0
		Sfx.play("miss", 0.8)
		kit.puff(body.creature.cframe.Position + up, kit.matter.Earth, 10, 1.2, 7, 1)
	end
	function on.neat(event)
		taught.back = true
		Effects.float(bodyOf(1).creature, "Вовремя!", GOLD, true)
		Stage.drag(0.3)
		Sfx.play("good", 1.2)
	end
	function on.dash(event)
		Sfx.play("miss", 0.65)
		kit.puff(root.Position - up * 2, kit.matter.Earth, 8, 1.2, 6, 1)
	end
	function on.dodge(event)
		taught.zone = true
		Effects.float(spotAt(root.Position - up * 2), "Уворот!", GOLD, true)
		Stage.drag(0.25)
	end
	function on.heart(event)
		Screen.pain(0.35)
		kit.shake(0.9)
		Sfx.play("hit", 0.55)
		Effects.float(spotAt(root.Position - up * 2), "Вас задело!", WARN, true)
	end
	function on.spark(event)
		taught.spark = true
		Sfx.play("click")
		if event.full then
			Sfx.play("aura", 1.2)
			Screen.say("Особый удар готов!", if Screen.touch then "Кнопка со звездой" else "Клавиша R")
		end
	end
	function on.swap(event)
		fight.present(1, event.unit.index)
		local body = bodyOf(1)
		Stage.place(body, middle.X + event.unit.x, middle.Z + event.unit.z, Vector3.new(event.unit.fx, 0, event.unit.fz), 0, 0, nil, true)
		fight.setPanel(1, event.unit.pet.health)
		task.defer(Effects.enter, body.creature, event.unit.pet.family)
		if event.fallen then
			Screen.say(`В бой идёт {name(event.unit)}`, "Прошлый боец повержен", WARN)
		end
		drawButtons()
	end
	function on.trap(event)
		still = os.clock() + 1.6
		for _, zone in duel.zones do
			Stage.unmark(zone)
		end
		Sfx.play("trap")
		fight.message.Text = "Вы бросаете ловушку"
		task.spawn(Effects.trap, spotAt(root.Position - up * 2), bodyOf(2).creature, event.caught)
	end
	local function tell(events)
		for _, event in events do
			if on[event.kind] then
				on[event.kind](event)
			end
		end
	end

	-- Особый удар: большая сцена, как в нынешней игре. Живой бой на это время замирает.
	local function scene()
		taught.best = true
		duel.rage = 0
		for _, zone in duel.zones do
			Stage.unmark(zone)
		end
		table.clear(duel.zones)
		local own, foe = duel.units[1], duel.units[2]
		own.act, foe.act, foe.y = nil, nil, 0
		for side, unit in duel.units do
			local at = fight.placeOf(side)
			unit.x, unit.z = at.X - middle.X, at.Z - middle.Z
			unit.fx, unit.fz, unit.vx, unit.vz = if side == 1 then 1 else -1, 0, 0, 0
			local body = bodyOf(side)
			body.busy = 0
			body.creature.cframe = at
			body.creature:play("Idle")
		end
		humanoid.WalkSpeed = 0
		Hero.shove(root)
		character:PivotTo(CFrame.lookAt(middle + Vector3.new(own.x - 9, 3.2, 5), middle + Vector3.new(foe.x, 3.2, 0)))
		beads({})
		local function blow()
			duel.events = {}
			Duel.best(duel)
			tell(duel.events)
		end
		fight.stage.Visible = false
		if Scenes.has(own.pet.family, own.pet.species) then
			Scenes.run(bodyOf(1).creature, bodyOf(2).creature, own.pet.family, false, blow)
		else
			local actor = bodyOf(1).creature
			actor:play("Ultimate")
			Effects.charge(actor, own.pet.family, 0.7)
			task.wait(0.7)
			Effects.cast("burst", actor, bodyOf(2).creature, own.pet.family, true)
			blow()
			task.wait(0.6)
		end
		fight.stage.Visible = true
		yaw = nil
	end

	local function teach(): string?
		if state.tutorial and Duel.trapChance(duel) > 0 then
			return `Соперник ослаблен! Бросьте ловушку{if Screen.touch then "" else ": клавиша F"}`
		elseif not taught.zone and duel.time < 14 then
			return "Красное на полу: сейчас туда ударят. Отбегайте!"
		elseif not taught.spark then
			return "Собирайте искры: они копят особый удар"
		elseif duel.rage == Duel.RAGE and not taught.best then
			return `Особый удар готов{if Screen.touch then ": кнопка со звездой" else ": клавиша R"}`
		elseif not taught.back then
			return `Существо под ударом? {if Screen.touch then "Кнопка «Назад!»" else "Клавиша E"} отзовёт его к вам`
		end
		return nil
	end

	drawButtons()
	local speed, drawn, known = humanoid.WalkSpeed, 1, {}
	local last = os.clock()
	while not duel.over and not leave and not fight.late() and root.Parent and humanoid.Health > 0 do
		task.wait()
		local now = os.clock()
		local dt = Stage.time(now - last)
		last = now
		if not GuiService.TouchControlsEnabled then -- основная игра в бою прячет джойстик
			GuiService.TouchControlsEnabled = true
		end
		local you = duel.you
		local at = root.Position - middle
		local order = nil
		for slot in duel.units[1].cools do
			if Screen.wants("a" .. slot) then
				order = slot
			end
		end
		local swap, place = nil, 0
		for index in duel.sides[1].pets do
			if index ~= duel.units[1].index then
				place += 1
				if Screen.wants("s" .. place) then
					swap = index
				end
			end
		end
		tell(Duel.step(duel, math.max(dt, 1e-3), {
			x = at.X,
			z = at.Z,
			order = order,
			back = Screen.wants("back"),
			dash = Screen.wants("dash"),
			trap = Screen.wants("trap"),
			swap = swap,
		}))
		-- рывок и отброс призывателя
		local go = humanoid.MoveDirection
		if you.rush > 0 then
			go = if go.Magnitude > 0.1 then go.Unit else root.CFrame.LookVector
			Hero.shove(root, go.X * 72, go.Z * 72)
		elseif you.kx ^ 2 + you.kz ^ 2 > 36 then
			Hero.shove(root, you.kx, you.kz)
		else
			Hero.shove(root)
		end
		humanoid.WalkSpeed = Duel.SPEED
		redraw(dt)

		best = Screen.wants("best") and duel.rage == Duel.RAGE and not duel.over and now > still
		if best then
			scene()
			last = os.clock()
		end

		-- экран
		local unit = duel.units[1]
		rage.Size = UDim2.fromScale(duel.rage / Duel.RAGE, 1)
		rageText.Text = if duel.rage == Duel.RAGE then "Особый удар готов!" else `Искры: {duel.rage} из {Duel.RAGE}`
		for index, heart in hearts do
			heart.BackgroundColor3 = if index <= you.hearts then Color3.fromRGB(226, 52, 44) else Color3.fromRGB(44, 40, 56)
		end
		for slot, left in unit.cools do
			buttons["a" .. slot](left / ((1.6 + (Duel.ability(unit, slot).cooldown or 0) * 1.2) * Duel.TURN))
		end
		buttons.dash(duel.cools.dash / Duel.COOL.dash)
		buttons.back(duel.cools.back / Duel.COOL.back)
		buttons.best(1 - duel.rage / Duel.RAGE)
		drawn += dt
		if drawn > 0.2 then
			drawn = 0
			local words = teach()
			tip.Visible, tipText.Text = words ~= nil, words or ""
			if buttons.trap then
				local chance = Duel.trapChance(duel)
				buttons.trap(duel.cools.trap / Duel.COOL.trap, if chance <= 0 then "сперва ранить" else `{if Screen.touch then "" else "F  "}{math.floor(chance * 100)}%`)
			end
			for side, own in duel.units do
				local names = {}
				for key in own.effects do
					table.insert(names, Data.effects[key].name)
				end
				table.sort(names)
				local line = table.concat(names, ", ")
				if known[side] ~= line and shown[side] then
					known[side] = line
					fight.panels[side].effects.Text = line
					Effects.sync(shown[side].marks, shown[side].creature, own.effects)
				end
			end
		end
	end

	-- Бой кончился: досмотреть удар и сказать серверу
	Hero.shove(root)
	beads({})
	for _, zone in duel.zones do
		Stage.unmark(zone)
	end
	if root.Parent then
		humanoid.WalkSpeed = 0
	end
	if duel.over == "lost" and duel.you.hearts <= 0 then
		Screen.say("Вы ранены", "Отряд уносит вас с арены", WARN)
	end
	pad.Visible = false
	if duel.over then
		local ends = os.clock() + (if duel.over == "caught" then 2 else 1.3)
		while os.clock() < ends do
			local dt = task.wait()
			redraw(dt)
		end
	end
	pad:Destroy()
	Stage.ground = land
	if not fight.late() then
		if leave and not state.boss then
			BattleEvent:FireServer(state.turn, "flee")
		else
			local mine = {}
			for index, pet in duel.sides[1].pets do
				mine[index] = if duel.over == "won" or duel.over == "caught" then pet.health else 0
			end
			BattleEvent:FireServer(state.turn, "live", {
				caught = duel.over == "caught",
				foe = duel.units[2].pet.health,
				mine = mine,
				active = duel.units[1].index,
			})
		end
	end
	task.spawn(function() -- итог прочитан: назад на остров
		while Fight.active do
			task.wait()
		end
		Fight.view = nil
		if root.Parent and before then
			character:PivotTo(before)
			humanoid.WalkSpeed = speed
		end
		before = nil
	end)
end
