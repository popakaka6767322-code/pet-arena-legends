-- Бой на экране: арена, камера, показ событий и кнопки хода. Всё решает сервер, здесь только картинка.
-- Арена стоит высоко в небе и видна только этому игроку.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Creature = require(script.Parent.Creature)
local Effects = require(script.Parent.Effects)
local Music = require(script.Parent.Music)
local Sfx = require(script.Parent.Sfx)
local Ui = require(script.Parent.Ui)
local Wild = require(script.Parent.Wild)
local Data = require(ReplicatedStorage.Shared.Data)

local BattleEvent = ReplicatedStorage.BattleEvent

local Fight = { active = false, changed = function() end }

local ARENA = Vector3.new(0, 1500, 0)
local GAP = 8 -- от центра арены до бойца
local GONE_SECONDS = 15 -- побеждённое существо не видно столько времени

local CLIPS = {
	slash = "Attack",
	slam = "Attack",
	bolt = "Cast",
	beam = "Cast",
	burst = "Cast",
	rain = "Cast",
	storm = "Cast",
	aura = "Buff",
	heal = "Buff",
	shield = "Buff",
}
local HIT_AT = 0.45 -- доля движения, когда удар попадает

-- Что стоит вокруг арены: предметы, материал и цвет земли.
local THEMES = {
	Tower = {
		{ "Column", "Brazier", "Column", "Banner" },
		Enum.Material.Marble,
		Color3.fromRGB(176, 172, 196),
	},
	Square = { { "Column", "Banner", "Column", "Lamp" }, Enum.Material.Cobblestone, Color3.fromRGB(150, 145, 138) },
	GreenHills = { { "Oak", "Pine", "Rocks", "Oak", "Bush" }, Enum.Material.Grass, Color3.fromRGB(104, 158, 74) },
	OldForest = { { "Pine", "GlowCap", "DeadTree", "Totem", "Pine", "Oak" }, Enum.Material.LeafyGrass, Color3.fromRGB(74, 116, 70) },
	FireMountains = {
		{ "LavaCrag", "SkullPike", "Basalt", "CharTree", "LavaRocks", "FireCrystal" },
		Enum.Material.Basalt,
		Color3.fromRGB(84, 70, 72),
	},
	SkyLimit = {
		{ "SkyColumn", "CloudTree", "WingStatue", "SkyCrystal", "CloudTree", "SkyColumn" },
		Enum.Material.Grass,
		Color3.fromRGB(126, 178, 104),
	},
	Ruins = { { "Column", "Obelisk", "Palm", "Ruin", "Brazier", "Urns" }, Enum.Material.Sand, Color3.fromRGB(222, 192, 140) },
}

local stage = Ui.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, Ui.gui)

local function fighterPanel(right: boolean)
	local x = if right then 1 else 0
	local frame = Ui.make("Frame", {
		AnchorPoint = Vector2.new(x, 0),
		Position = UDim2.new(x, if right then -12 else 12, 0, 8),
		Size = UDim2.new(0.38, 0, 0, 68),
		BackgroundColor3 = Ui.panel,
		BackgroundTransparency = 0.12,
	}, stage)
	Ui.corner(frame)
	Ui.border(frame, nil, 1.5)
	local name = Ui.text({
		Position = UDim2.fromOffset(10, 4),
		Size = UDim2.new(1, -20, 0, 20),
		TextXAlignment = Enum.TextXAlignment.Left,
	}, 15, frame)
	local back = Ui.make("Frame", {
		Position = UDim2.fromOffset(10, 27),
		Size = UDim2.new(1, -20, 0, 16),
		BackgroundColor3 = Color3.fromRGB(64, 36, 48),
	}, frame)
	Ui.corner(back, 6)
	local fill = Ui.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.green }, back)
	Ui.corner(fill, 6)
	local health = Ui.text({ Size = UDim2.fromScale(1, 1), ZIndex = 2 }, 13, back)
	local effects = Ui.text({
		Position = UDim2.fromOffset(10, 46),
		Size = UDim2.new(1, -20, 0, 18),
		TextColor3 = Color3.fromRGB(255, 214, 130),
		TextXAlignment = Enum.TextXAlignment.Left,
	}, 12, frame)
	return { name = name, fill = fill, health = health, effects = effects }
end

local panels = { fighterPanel(false), fighterPanel(true) }
local timerLabel = Ui.text({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 10),
	Size = UDim2.new(0.16, 0, 0, 40),
	TextStrokeTransparency = 0.4,
	Text = "",
}, 30, stage)
local message = Ui.text({
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -92),
	Size = UDim2.new(0.8, 0, 0, 30),
	TextStrokeTransparency = 0.3,
	Text = "",
}, 20, stage)
local tip = Ui.text({ -- подсказка обучающего боя
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 84),
	Size = UDim2.new(0.62, 0, 0, 46),
	BackgroundTransparency = 0.1,
	BackgroundColor3 = Ui.panel,
	TextColor3 = Ui.gold,
	Text = "",
	Visible = false,
}, 17, stage)
Ui.corner(tip)
Ui.border(tip, nil, 1.5)
local actions = Ui.make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -10),
	Size = UDim2.new(0.97, 0, 0, 74),
	BackgroundTransparency = 1,
}, stage)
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

local function placeOf(side: number): CFrame
	-- крупные стоят дальше, чтобы морды не сходились
	local pet = state.sides[side].pets[state.sides[side].active]
	local x = math.max(GAP, Creature.data(pet.species).front + 3.5) * (if side == 1 then -1 else 1)
	-- повёрнуты друг к другу и немного к камере
	return CFrame.lookAt(ARENA + Vector3.new(x, 0, 0), ARENA + Vector3.new(0, 0, 3))
end

local function moveCamera(dt: number)
	local height = 5
	for _, entry in shown do
		height = math.max(height, entry.creature:height())
	end
	zoom += (zoomTo - zoom) * math.min(1, dt * 5)
	local back = (16 + height * 1.1) * zoom
	local sway = math.sin(os.clock() * 0.3) * 1.2
	local look = ARENA + Vector3.new(0, height * 0.42, 0)
	local eye = ARENA + Vector3.new(sway, height * 0.75 + 2.5, back) + Effects.shakeOffset(dt)
	Workspace.CurrentCamera.CFrame = CFrame.lookAt(eye, look)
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
	panel.name.Text = `{pet.name}, ур. {pet.level}, {Data.families[pet.family].name}`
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
	local creature = Creature.new(pet.species, placeOf(side), arena, pet.paint)
	Effects.aura(creature, state.sides[side].aura)
	shown[side] = { index = index, creature = creature, marks = {}, down = false }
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

local function play(event)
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
		if show.best then
			zoomTo = 0.8
			Effects.enter(actor, pet.family)
		end
		if melee then
			local reach = Creature.data(target.species).front + Creature.data(actor.species).front * 0.7
			local toward = (placeOf(3 - show.actor).Position - home.Position).Unit
			local spot = placeOf(3 - show.actor).Position - toward * reach
			actor:play("Run", 1.5)
			slide(actor, CFrame.lookAt(spot, spot + toward), 0.3)
		end
		local length = math.min(actor:length(clip), if show.best then 1.6 else 1.1)
		actor:play(clip, actor:length(clip) / length)
		task.wait(length * HIT_AT)
		Sfx.play(if show.missed then "miss" else show.fx)
		if show.missed then
			Effects.float(target, "Мимо", Ui.muted)
		else
			Effects.cast(show.fx, actor, target, pet.family)
		end
		if show.dealt then
			target:play("Hit")
			Sfx.play("hit", if show.strong then 0.75 else 1)
			Effects.flash(target)
			local color = if show.strong then Color3.fromRGB(255, 196, 60) else Ui.white
			Effects.float(target, `-{show.dealt}`, color, show.strong or show.best)
		end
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
		return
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
	disk(0, 2, 62, theme[3], theme[2])
	disk(-2, 5, 50, Color3.fromRGB(112, 98, 86), Enum.Material.Rock)
	disk(-7, 5, 32, Color3.fromRGB(94, 82, 74), Enum.Material.Rock)
	disk(0.06, 0.4, 26, theme[3]:Lerp(Color3.fromRGB(150, 130, 104), 0.55), Enum.Material.Ground)
	local home = arena
	task.spawn(function()
		local count = 11
		for index = 1, count do -- полукругом позади бойцов
			local angle = math.pi * (index - 1) / (count - 1)
			local radius = 22 + 4 * (index % 2)
			local spot = ARENA + Vector3.new(math.cos(angle) * radius * 1.12, -0.1, -math.sin(angle) * radius)
			local kind = theme[1][1 + index % #theme[1]]
			local model = Creature.still(kind, CFrame.new(spot) * CFrame.Angles(0, angle * 2, 0))
			if home.Parent then
				model.Parent = home
			end
		end
	end)
end

local function enter()
	Fight.active = true
	stage.Visible = true
	Music.battle(if state.guardian then "Guardian" else "Battle")
	buildArena(state.location)
	Workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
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
	tip.Visible = false
	Workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	Fight.active = false
	Fight.changed()
end

local waiting = nil -- ход, на который ждём ответ игрока

local function send(kind: string, index: number?)
	waiting = nil
	timerLabel.Text = ""
	tip.Visible = false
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
				Text = `{pet.name}, ур. {pet.level}\n{pet.health}/{pet.maxHealth}`,
			},
			16,
			actions,
			if usable
				then function()
					send("switch", index)
				end
				else nil
		)
	end
end

-- Выбор ловушки: обычных сколько угодно, хорошие куплены в магазине.
local function drawTraps(back: () -> ())
	Ui.clear(actions)
	local function choice(order: number, words: string, color: Color3, onClick: (() -> ())?)
		Ui.click({ LayoutOrder = order, Size = UDim2.fromScale(0.26, 1), BackgroundColor3 = color, Text = words }, 15, actions, onClick)
	end
	choice(0, `Обычная ловушка\n{math.floor(state.trapChance * 100)}%`, Ui.green, function()
		send("trap")
	end)
	for index, trap in Data.traps do
		local own = state.traps[index]
		choice(
			index,
			`{trap.name}: {own.count}\n{if own.works then `{math.floor(own.chance * 100)}%` else "не для эпических"}`,
			Color3.fromHex(trap.color):Lerp(Color3.new(), 0.45),
			if own.count > 0 and own.works
				then function()
					send("trap", index)
				end
				else nil
		)
	end
	Ui.click({ LayoutOrder = 9, Size = UDim2.fromScale(0.14, 1), Text = "Назад" }, 16, actions, back)
end

local function strength(ability, family: string, foeFamily: string): string
	local mul = Data.familyMultiplier(family, foeFamily)
	return if not ability.power or mul == 1 then "" elseif mul > 1 then " ▲" else " ▼"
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
	if state.tutorial then
		tip.Visible = true
		tip.Text = if state.trapChance > 0
			then "Соперник ослаблен! Бросьте ловушку, и существо станет вашим"
			else "Нажмите на способность, чтобы ударить. Знак ▲ значит, что ваша стихия сильнее"
	end
	for slot, index in pet.abilities do
		local ability = Data.species[pet.species].abilities[index]
		local left = pet.cooldowns[slot]
		local button = Ui.click(
			{
				LayoutOrder = slot,
				Size = UDim2.fromScale(0.2, 1),
				BackgroundColor3 = Ui.familyColor(pet.family),
				Text = `{ability.name}{strength(ability, pet.family, foe.family)}\n{if left > 0
					then `через {left}`
					else Ui.describe(ability)}`,
			},
			15,
			actions,
			if left == 0
				then function()
					send("ability", slot)
				end
				else nil
		)
		if index == 6 then
			Ui.border(button)
		end
	end
	local canSwitch = false
	for index, other in state.sides[1].pets do
		canSwitch = canSwitch or (index ~= state.sides[1].active and other.health > 0)
	end
	Ui.click(
		{ LayoutOrder = 4, Size = UDim2.fromScale(0.11, 1), Text = "Сменить" },
		15,
		actions,
		if canSwitch
			then function()
				drawSwitch()
				Ui.click({ LayoutOrder = 9, Size = UDim2.fromScale(0.14, 1), Text = "Назад" }, 16, actions, drawActions)
			end
			else nil
	)
	local trap = not state.duel and Ui.click(
		{
			LayoutOrder = 5,
			Size = UDim2.fromScale(0.11, 1),
			BackgroundColor3 = Ui.green,
			Text = if state.noTrap then "Не поймать" else `Ловушка\n{math.floor(state.trapChance * 100)}%`,
		},
		15,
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
			else nil
	)
	if trap and state.tutorial and state.trapChance > 0 then
		Ui.border(trap, nil, 4)
	end
	Ui.click({ LayoutOrder = 6, Size = UDim2.fromScale(0.11, 1), BackgroundColor3 = Ui.red, Text = if state.duel then "Сдаться" else "Уйти" }, 15, actions, function()
		send("flee")
	end)
end

local function drawResult(lines: { string })
	message.Text = ""
	tip.Visible = false
	local panel = Ui.window(UDim2.new(0.6, 0, 0, 90 + 26 * #lines), stage)
	for index, line in lines do
		Ui.text({
			Position = UDim2.new(0, 12, 0, 12 + (index - 1) * 26),
			Size = UDim2.new(1, -24, 0, 24),
			Text = line,
			TextColor3 = if index == 1 then Ui.gold else Ui.white,
		}, if index == 1 then 22 else 17, panel)
	end
	local done = Instance.new("BindableEvent")
	Ui.click({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.fromOffset(150, 44),
		BackgroundColor3 = Ui.green,
		Text = "Дальше",
	}, 18, panel, function()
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
		timerLabel.Text = tostring(left)
		task.wait(1)
	end
end

local queue = {}

local function run()
	while queue[1] do
		state = queue[1]
		waiting = nil
		timerLabel.Text = ""
		Ui.clear(actions)
		if not Fight.active then
			enter()
		end
		if #state.events == 0 then
			settle()
		end
		for _, event in state.events do
			local began = os.clock()
			play(event)
			task.wait(event.seconds - (os.clock() - began))
		end
		if state.result then
			local foe = state.sides[2].pets[1]
			local gone = foe.health <= 0 or shown[2].creature.hidden
			if not gone then
				settle()
			elseif not (state.tutorial or state.floor or state.duel) then
				Wild.leave(foe.species, foe.level, GONE_SECONDS)
			end
			Music.battle(nil)
			task.spawn(Sfx.tune, state.won)
			drawResult(state.result)
			exit()
		else
			settle()
			drawActions()
			waiting = state.turn
			task.spawn(countdown, state.turn)
		end
		table.remove(queue, 1)
	end
end

function Fight.start()
	BattleEvent.OnClientEvent:Connect(function(newState)
		table.insert(queue, newState)
		if #queue == 1 then
			run()
		end
	end)
end

return Fight
