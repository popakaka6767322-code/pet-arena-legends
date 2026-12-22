-- Расчёт боя. Выполняется только на сервере, клиент показывает готовые события. Без Roblox API.
-- Сторона 1: игрок, сторона 2: дикий питомец.
local Data = require("./Data")
local Pets = require("./Pets")

local Battle = {}

local function fighter(pet)
	local stats = Pets.stats(pet)
	return {
		name = Data.species[pet.species].name,
		species = pet.species,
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

function Battle.new(playerPets, wildPet, random: (() -> number)?)
	local wild = team({ wildPet })
	wild.pets[1].power = math.round(wild.pets[1].power * Data.wildPower)
	return {
		sides = { team(playerPets), wild },
		random = random or math.random,
		caught = false,
	}
end

function Battle.active(battle, side: number)
	return battle.sides[side].pets[battle.sides[side].active]
end

local function log(battle, events, text: string, actor: number?)
	local a, b = battle.sides[1], battle.sides[2]
	table.insert(events, {
		text = text,
		actor = actor,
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
		log(battle, events, `{pet.name}: +{healed} здоровья`)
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
	log(battle, events, `{target.name}: {effect.name}`)
end

local function useAbility(battle, events, side: number, slot: number)
	local pet, foe = Battle.active(battle, side), Battle.active(battle, 3 - side)
	local ability = Data.abilities[pet.family][pet.abilities[slot]]
	pet.cooldowns[slot] = if ability.cooldown then ability.cooldown + 1 else 0

	if ability.power then
		if foe.effects.dodge or battle.random() >= (ability.accuracy or 1) then
			foe.effects.dodge = nil
			log(battle, events, `{pet.name}: {ability.name}. Промах!`, side)
			return
		end
		local mul = Data.familyMultiplier(pet.family, foe.family)
		local damage = stat(pet, "power") * ability.power * mul * (0.95 + 0.1 * battle.random())
		local dealt = hurt(foe, math.max(1, math.round(damage)))
		local note = if mul > 1 then " Сильный удар!" elseif mul < 1 then " Слабый удар." else ""
		log(battle, events, `{pet.name}: {ability.name}, урон {dealt}.{note}`, side)
		if ability.drain then
			heal(battle, events, side, dealt * ability.drain)
		end
	else
		log(battle, events, `{pet.name}: {ability.name}`, side)
	end
	if ability.heal then
		heal(battle, events, side, stat(pet, "power") * ability.heal)
	end
	if ability.effect then
		applyEffect(battle, events, side, ability.effect)
	end
end

local function switchTo(battle, events, side: number, index: number)
	Battle.active(battle, side).effects = {}
	battle.sides[side].active = index
	log(battle, events, `В бой идёт {Battle.active(battle, side).name}`)
end

local function endRound(battle, events)
	for side = 1, 2 do
		local pet = Battle.active(battle, side)
		for key, effect in table.clone(pet.effects) do
			if Data.effects[key].damage and pet.health > 0 then
				local dealt = hurt(pet, effect.amount)
				log(battle, events, `{pet.name}: {Data.effects[key].name}, урон {dealt}`)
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

function Battle.trapChance(battle): number
	local wild = Battle.active(battle, 2)
	return Data.trapMaxChance * (1 - wild.health / wild.maxHealth)
end

-- Питомец игрока повержен, но в команде есть живые: нужно выбрать замену.
function Battle.mustReplace(battle): boolean
	return Battle.active(battle, 1).health <= 0 and Battle.winner(battle) == nil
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
	return kind == "trap" and side == 1
end

-- Действие, когда время вышло: первая готовая способность или первый живой питомец.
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

-- Один ход. Возвращает список событий для показа.
function Battle.resolve(battle, action)
	local events = {}
	if Battle.mustReplace(battle) then
		switchTo(battle, events, 1, action.index)
		return events
	end

	local actions = { action, Battle.wildAction(battle) }
	if action.kind == "switch" then
		switchTo(battle, events, 1, action.index)
	elseif action.kind == "trap" then
		battle.caught = battle.random() < Battle.trapChance(battle)
		log(battle, events, if battle.caught then "Ловушка сработала!" else "Питомец вырвался из ловушки")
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
