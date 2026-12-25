-- Расчёт боя. Выполняется только на сервере, клиент показывает готовые события. Без Roblox API.
-- Сторона 1: игрок, сторона 2: дикое существо или, в дуэли, второй игрок.
local Data = require("./Data")
local Pets = require("./Pets")

local Battle = {}

local function fighter(pet)
	local stats = Pets.stats(pet)
	return {
		name = Data.species[pet.species].name,
		species = pet.species,
		paint = Pets.look(pet),
		shiny = pet.shiny,
		stage = pet.stage,
		family = Data.species[pet.species].family,
		rarity = pet.rarity,
		level = pet.level,
		maxHealth = stats.health,
		health = stats.health,
		power = stats.power,
		speed = stats.speed,
		abilities = table.clone(pet.abilities),
		cooldowns = table.create(#pet.abilities, 0),
		effects = {},
		stunImmune = false,
	}
end

local function team(pets)
	local side = { active = 1, pets = {} }
	for _, pet in pets do
		table.insert(side.pets, fighter(pet))
	end
	return side
end

-- options: health и power (множители соперника), left (какая доля здоровья у него осталась), noTrap (хранителя не поймать), sureTrap (обучение)
function Battle.new(playerPets, wildPet, random: (() -> number)?, options)
	local wild = team({ wildPet })
	local foe = wild.pets[1]
	foe.power = math.round(foe.power * Data.wildPower * (options and options.power or 1))
	foe.maxHealth = math.round(foe.maxHealth * (options and options.health or 1))
	foe.health = math.ceil(foe.maxHealth * (options and options.left or 1))
	return {
		sides = { team(playerPets), wild },
		noTrap = options ~= nil and options.noTrap == true,
		sureTrap = options ~= nil and options.sureTrap == true,
		random = random or math.random,
		caught = false,
	}
end

function Battle.duel(firstPets, secondPets, random: (() -> number)?)
	return {
		sides = { team(firstPets), team(secondPets) },
		noTrap = true,
		sureTrap = false,
		random = random or math.random,
		caught = false,
	}
end

function Battle.active(battle, side: number)
	return battle.sides[side].pets[battle.sides[side].active]
end

-- show: что показать клиенту. actor: кто действует, fx: вид способности, dealt, healed и missed: итог,
-- effect и on: какой эффект на кого лёг, seconds: сколько длится показ.
local function log(battle, events, text: string, show)
	local a, b = battle.sides[1], battle.sides[2]
	table.insert(events, {
		text = text,
		show = show or {},
		seconds = show and show.seconds or 0.9,
		active = { a.active, b.active },
		health = { a.pets[a.active].health, b.pets[b.active].health },
	})
end

local function stat(pet, name: string): number
	local value = pet[name]
	for key in pet.effects do
		local effect = Data.effects[key]
		if effect.stat == name then
			value *= effect.mul
		end
	end
	return value
end

-- Возвращает урон, дошедший до здоровья.
local function hurt(pet, amount: number): number
	local shield = pet.effects.shield
	if shield then
		local absorbed = math.min(shield.amount, amount)
		shield.amount -= absorbed
		amount -= absorbed
		if shield.amount <= 0 then
			pet.effects.shield = nil
		end
	end
	local dealt = math.min(pet.health, amount)
	pet.health -= dealt
	return dealt
end

local function heal(battle, events, side: number, amount: number)
	local pet = Battle.active(battle, side)
	local healed = math.min(pet.maxHealth - pet.health, math.round(amount))
	if healed > 0 then
		pet.health += healed
		log(battle, events, `{pet.name}: +{healed} здоровья`, { on = side, healed = healed })
	end
end

local function applyEffect(battle, events, side: number, key: string)
	local effect = Data.effects[key]
	local source = Battle.active(battle, side)
	local target = if effect.own then source else Battle.active(battle, 3 - side)
	if target.health <= 0 then
		return
	end
	if key == "stun" and (target.stunImmune or target.effects.stun) then
		return
	end
	local ratio = effect.damage or effect.absorb
	target.effects[key] = {
		-- урон идёт уже в конце этого хода, остальные эффекты считаются со следующего
		left = effect.turns and effect.turns + (if effect.damage then 0 else 1),
		amount = ratio and math.max(1, math.round(stat(source, "power") * ratio)),
	}
	log(battle, events, `{target.name}: {effect.name}`, { on = if effect.own then side else 3 - side, effect = key })
end

local function useAbility(battle, events, side: number, slot: number)
	local pet, foe = Battle.active(battle, side), Battle.active(battle, 3 - side)
	local index = pet.abilities[slot]
	local ability = Data.species[pet.species].abilities[index]
	pet.cooldowns[slot] = if ability.cooldown then ability.cooldown + 1 else 0
	local awake = if index == 6 then Data.awakenings[pet.stage] else nil
	local more = if awake then awake.best else 1
	local show: any = { actor = side, fx = ability.fx, best = index == 6, seconds = if index == 6 then 2.8 else 2 }

	if ability.power then
		if foe.effects.dodge or battle.random() >= (ability.accuracy or 1) then
			foe.effects.dodge = nil
			show.missed = true
			log(battle, events, `{pet.name}: {ability.name}. Промах!`, show)
			return
		end
		local mul = Data.familyMultiplier(pet.family, foe.family)
		local damage = stat(pet, "power") * ability.power * more * mul * (0.95 + 0.1 * battle.random())
		local dealt = hurt(foe, math.max(1, math.round(damage)))
		show.dealt = dealt
		show.strong = mul > 1
		local note = if mul > 1 then " Сильный удар!" elseif mul < 1 then " Слабый удар." else ""
		log(battle, events, `{pet.name}: {ability.name}, урон {dealt}.{note}`, show)
		if ability.drain then
			heal(battle, events, side, dealt * ability.drain)
		end
	else
		log(battle, events, `{pet.name}: {ability.name}`, show)
	end
	if ability.heal then
		heal(battle, events, side, stat(pet, "power") * ability.heal * more)
	end
	if ability.effect then
		applyEffect(battle, events, side, ability.effect)
	end
end

local function switchTo(battle, events, side: number, index: number)
	Battle.active(battle, side).effects = {}
	battle.sides[side].active = index
	log(battle, events, `В бой идёт {Battle.active(battle, side).name}`, { enters = side })
end

local function endRound(battle, events)
	for side = 1, 2 do
		local pet = Battle.active(battle, side)
		for key, effect in table.clone(pet.effects) do
			if Data.effects[key].damage and pet.health > 0 then
				local dealt = hurt(pet, effect.amount)
				log(battle, events, `{pet.name}: {Data.effects[key].name}, урон {dealt}`, { on = side, effect = key, dealt = dealt })
			end
			if effect.left then
				effect.left -= 1
				if effect.left <= 0 then
					pet.effects[key] = nil
				end
			end
		end
		for _, other in battle.sides[side].pets do
			for slot, left in other.cooldowns do
				other.cooldowns[slot] = math.max(0, left - 1)
			end
		end
	end
end

-- trap: номер ловушки из Data.traps или nil для обычной
function Battle.trapChance(battle, trap: number?): number
	local wild = Battle.active(battle, 2)
	if battle.noTrap then
		return 0
	elseif battle.sureTrap then
		return if wild.health < wild.maxHealth then 1 else 0
	end
	local chance = Data.trapMaxChance * (1 - wild.health / wild.maxHealth)
	return if trap then math.min(Data.trapBestChance, chance * Data.traps[trap].mul) else chance
end

-- Хорошая ловушка не помогает поймать эпических и легендарных, поэтому бросать её на них нельзя.
function Battle.trapWorks(battle, trap: number?): boolean
	return not battle.noTrap and (trap == nil or (Data.traps[trap] ~= nil and not battle.sureTrap and Battle.active(battle, 2).rarity <= 2))
end

-- Существо повержено, но в команде есть живые: нужно выбрать замену.
function Battle.mustReplace(battle, side: number?): boolean
	return Battle.active(battle, side or 1).health <= 0 and Battle.winner(battle) == nil
end

-- Чьё решение нужно сейчас. Пока один выбирает замену, другой ждёт.
function Battle.expects(battle, side: number): boolean
	return Battle.mustReplace(battle, side) or not Battle.mustReplace(battle, 3 - side)
end

function Battle.winner(battle): number?
	for side = 2, 1, -1 do
		local alive = false
		for _, pet in battle.sides[side].pets do
			alive = alive or pet.health > 0
		end
		if not alive then
			return 3 - side
		end
	end
	return nil
end

-- kind и index приходят от клиента.
function Battle.isValid(battle, side: number, kind, index): boolean
	local own = battle.sides[side]
	if kind == "switch" then
		local pet = own.pets[index]
		return pet ~= nil and index ~= own.active and pet.health > 0
	elseif Battle.active(battle, side).health <= 0 then
		return false
	elseif kind == "ability" then
		return Battle.active(battle, side).cooldowns[index] == 0
	end
	return kind == "trap" and side == 1 and Battle.trapWorks(battle, index)
end

-- Действие, когда время вышло: первая готовая способность или первое живое существо.
function Battle.defaultAction(battle, side: number)
	for _, kind in { "ability", "switch" } do
		for index = 1, 3 do
			if Battle.isValid(battle, side, kind, index) then
				return { kind = kind, index = index }
			end
		end
	end
	error("нет доступного действия")
end

function Battle.wildAction(battle)
	local ready = {}
	for slot, left in Battle.active(battle, 2).cooldowns do
		if left == 0 then
			table.insert(ready, slot)
		end
	end
	return { kind = "ability", index = ready[1 + math.floor(battle.random() * #ready)] }
end

-- Один ход. Возвращает список событий для показа. second: действие второго игрока, у дикого своё.
function Battle.resolve(battle, action, second)
	local events = {}
	if Battle.mustReplace(battle, 1) or Battle.mustReplace(battle, 2) then
		for side = 1, 2 do
			if Battle.mustReplace(battle, side) then
				switchTo(battle, events, side, (if side == 1 then action else second).index)
			end
		end
		return events
	end

	local actions = { action, second or Battle.wildAction(battle) }
	for side = 1, 2 do
		if actions[side].kind == "switch" then
			switchTo(battle, events, side, actions[side].index)
		end
	end
	if action.kind == "trap" then
		battle.caught = battle.random() < Battle.trapChance(battle, action.index)
		log(battle, events, if battle.caught then "Ловушка сработала!" else "Существо вырвалось из ловушки", { trap = battle.caught, kind = action.index, seconds = 1.8 })
		if battle.caught then
			return events
		end
	end

	local mine, wild = stat(Battle.active(battle, 1), "speed"), stat(Battle.active(battle, 2), "speed")
	local first = if mine > wild or (mine == wild and battle.random() < 0.5) then 1 else 2
	for _, side in { first, 3 - first } do
		local pet = Battle.active(battle, side)
		if pet.health <= 0 then
			continue
		elseif pet.effects.stun then
			pet.effects.stun = nil
			pet.stunImmune = true
			log(battle, events, `{pet.name} пропускает ход`)
		elseif actions[side].kind == "ability" then
			pet.stunImmune = false
			useAbility(battle, events, side, actions[side].index)
		end
	end
	if Battle.winner(battle) == nil then
		endRound(battle, events)
	end
	return events
end

return Battle
