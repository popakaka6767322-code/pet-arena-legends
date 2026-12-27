-- Правила пробы «Живой бой»: нынешний бой, но без ходов. Существо дерётся само, призыватель бегает рядом, командует и уклоняется.
-- Без Roblox API: на этих же правилах в tests/trial_live.luau играет робот.
-- shortcut: бой считается у игрока, сервер верит итогу. Для настоящей игры его надо перенести на сервер.
-- Data приходит снаружи: путь к нему в Roblox и в проверке разный.
return function(Data)
	local Duel = {}

	Duel.EDGE = 23 -- радиус арены
	Duel.HEARTS = 4
	Duel.SPEED = 22 -- бег призывателя
	Duel.RAGE = 12 -- столько искр на особый удар
	Duel.COOL = { dash = 1.6, back = 3.6, trap = 5, swap = 3 }
	Duel.TURN = 2.6 -- столько секунд живого боя идут за один ход: по ним считаются перезарядки и действие эффектов
	local MINE, BITE, FOE, BEST = 0.17, 0.09, 1.5, 2.6 -- доли урона пошагового боя: способности, укус, соперник, особый удар
	local LIFE = 9 -- искра гаснет

	-- Чем бьёт соперник. wind: сколько секунд видно отметку. at: где круг. Полоса всегда от соперника к цели.
	Duel.ways = {
		slash = { shape = "line", wind = 0.75, long = 7, wide = 2.4, lunge = true },
		slam = { shape = "circle", wind = 0.95, radius = 6.2, at = "target", lunge = true },
		bolt = { shape = "line", wind = 0.8, long = 44, wide = 1.9 },
		beam = { shape = "line", wind = 1, long = 44, wide = 2.6 },
		burst = { shape = "circle", wind = 1.1, radius = 9.5, at = "self" },
		rain = { shape = "circle", wind = 1.05, radius = 3.8, at = "target", count = 5, spread = 9, step = 0.12 },
		storm = { shape = "circle", wind = 1.3, radius = 8.5, at = "target" },
		thunder = { shape = "circle", wind = 0.85, radius = 4.2, at = "target", count = 3, step = 0.45, chase = true },
		chant = { shape = "none", wind = 1.4 }, -- усиление или лечение: ударом его можно сорвать
	}

	local function say(duel, kind: string, more)
		more.kind = kind
		table.insert(duel.events, more)
	end

	local function flat(x: number, z: number): (number, number, number)
		local long = math.sqrt(x * x + z * z)
		if long < 1e-4 then
			return 0, 0, 0
		end
		return x / long, z / long, long
	end

	local function stat(unit, name: string): number
		local value = unit.pet[name]
		for key in unit.effects do
			value *= Data.effects[key][name] or 1
		end
		return value
	end

	local function unit(duel, side: number, index: number, x: number, z: number)
		local pet = duel.sides[side].pets[index]
		local new = {
			side = side,
			index = index,
			pet = pet,
			girth = duel.girth(pet), -- от середины до морды
			x = x,
			z = z,
			y = 0,
			vx = 0,
			vz = 0,
			fx = if side == 1 then 1 else -1,
			fz = 0,
			rest = 1.2, -- до следующего удара
			safe = 0,
			act = nil :: any,
			effects = {}, -- [эффект] = { left, amount, tick }
			cools = table.create(#pet.abilities, 0),
		}
		duel.units[side] = new
		return new
	end

	-- sides: как в Battle, girth(pet): длина от середины до морды, options: noTrap, sure (обучение), random
	function Duel.new(sides, girth, options)
		local duel = {
			time = 0,
			sides = sides,
			girth = girth,
			noTrap = options.noTrap,
			sure = options.sure,
			random = options.random or math.random,
			units = {},
			you = { x = -14, z = 9, hearts = Duel.HEARTS, safe = 0, rush = 0, kx = 0, kz = 0 },
			cools = { dash = 0, back = 0, trap = 0, swap = 0 },
			rage = 0,
			sparks = {},
			zones = {}, -- отметки соперника, которые ещё не ударили
			bites = 0,
			focus = 0, -- сколько ударов подряд в одну цель
			aim = "mine",
			over = nil :: string?, -- won, lost, caught
			events = {},
		}
		unit(duel, 1, sides[1].active, -8, 0)
		unit(duel, 2, sides[2].active, 8, 0)
		return duel
	end

	local function other(duel, own)
		return duel.units[3 - own.side]
	end

	local function finish(duel, how: string)
		if not duel.over then
			duel.over = how
			say(duel, "over", { how = how })
		end
	end

	local function hurt(duel, target, amount: number, more)
		local pet = target.pet
		if target.effects.dodge then
			target.effects.dodge = nil
			say(duel, "miss", { unit = target })
			return
		end
		local shield = target.effects.shield
		if shield then
			local absorbed = math.min(shield.amount, amount)
			shield.amount -= absorbed
			amount -= absorbed
			if shield.amount <= 0 then
				target.effects.shield = nil
			end
		end
		local dealt = math.min(pet.health, math.max(if shield then 0 else 1, math.round(amount)))
		pet.health -= dealt
		more.unit, more.dealt = target, dealt
		say(duel, "hit", more)
		if pet.health > 0 then
			return
		end
		target.act, target.effects = nil, {}
		say(duel, "down", { unit = target })
		if target.side == 2 then
			finish(duel, "won")
			return
		end
		for index, next in duel.sides[1].pets do -- на место поверженного сразу выходит следующий
			if next.health > 0 then
				duel.sides[1].active = index
				duel.cools.swap = Duel.COOL.swap
				unit(duel, 1, index, target.x, target.z).safe = 1.2
				say(duel, "swap", { unit = duel.units[1], fallen = true })
				return
			end
		end
		finish(duel, "lost")
	end

	local function drop(duel, count: number) -- искры падают вокруг соперника: за ними надо подойти
		local foe = duel.units[2]
		for _ = 1, count do
			local angle, r = duel.random() * 2 * math.pi, foe.girth + 3 + duel.random() * 6
			local x, z = foe.x + math.cos(angle) * r, foe.z + math.sin(angle) * r
			local dx, dz, long = flat(x, z)
			if long > Duel.EDGE - 2 then
				x, z = dx * (Duel.EDGE - 2), dz * (Duel.EDGE - 2)
			end
			table.insert(duel.sparks, { x = x, z = z, fromX = foe.x, fromZ = foe.z, age = 0 })
		end
	end

	local function apply(duel, source, key: string)
		local effect = Data.effects[key]
		local target = if effect.own then source else other(duel, source)
		if target.pet.health <= 0 then
			return
		end
		if key == "stun" then
			target.act = nil
			if target.side == 2 then
				say(duel, "broken", { unit = target })
				table.clear(duel.zones)
			end
		end
		local ratio = effect.damage or effect.absorb
		target.effects[key] = {
			left = if key == "stun" then 1.6 elseif effect.turns then effect.turns * Duel.TURN else 20,
			amount = if ratio then math.max(1, math.round(stat(source, "power") * ratio * (if effect.absorb then 0.6 else MINE))) else 0,
			tick = Duel.TURN,
		}
		say(duel, "effect", { unit = target, effect = key })
	end

	local function heal(duel, own, amount: number)
		local healed = math.min(own.pet.maxHealth - own.pet.health, math.round(amount))
		if healed > 0 then
			own.pet.health += healed
			say(duel, "heal", { unit = own, healed = healed })
		end
	end

	function Duel.ability(own, slot: number)
		return Data.species[own.pet.species].abilities[own.pet.abilities[slot]]
	end

	-- Удар дошёл: урон, лечение и эффект как в пошаговом бою. share: какая доля урона.
	local function land(duel, own, ability, share: number, best: boolean?)
		local target = other(duel, own)
		if ability.power then
			local mul = Data.familyMultiplier(own.pet.family, target.pet.family)
			local awake = if best and own.pet.stage then Data.awakenings[own.pet.stage] else nil
			local damage = stat(own, "power") * ability.power * mul * share * (0.92 + 0.16 * duel.random()) * (if awake then awake.best else 1)
			if target.act and target.act.way == "chant" and target.side == 2 then
				target.act, target.rest = nil, 1.6
				say(duel, "broken", { unit = target })
			end
			hurt(duel, target, damage, { strong = mul > 1, weak = mul < 1, ability = ability, best = best })
			if ability.drain then
				heal(duel, own, damage * ability.drain)
			end
		end
		if ability.heal then
			heal(duel, own, stat(own, "power") * ability.heal * 0.6)
		end
		if ability.effect then
			apply(duel, own, ability.effect)
		end
	end

	-- Шестая способность: копится искрами, показывается большой сценой. Возвращает призывателю сердце. Сцену ведёт клиент и зовёт это в миг удара.
	function Duel.best(duel)
		local own = duel.units[1]
		land(duel, own, Data.species[own.pet.species].abilities[6], MINE * BEST, true)
		duel.units[2].rest = math.max(duel.units[2].rest, 1.4)
		duel.you.hearts = math.min(Duel.HEARTS, duel.you.hearts + 1)
	end

	function Duel.trapChance(duel): number
		local pet = duel.units[2].pet
		if duel.noTrap then
			return 0
		elseif duel.sure then
			return if pet.health < pet.maxHealth * 0.6 then 1 else 0
		end
		return Data.trapMaxChance * (1 - pet.health / pet.maxHealth)
	end

	local function inside(zone, x: number, z: number, wide: number): boolean
		local dx, dz = x - zone.x, z - zone.z
		if zone.shape == "circle" then
			return dx * dx + dz * dz < (zone.radius + wide) ^ 2
		end
		local along = dx * zone.dx + dz * zone.dz
		return along > -wide and along < zone.long + wide and math.abs(dx * zone.dz - dz * zone.dx) < zone.wide + wide
	end
	Duel.inside = inside

	local function run(own, x: number, z: number, speed: number, dt: number): number
		local dx, dz, long = flat(x - own.x, z - own.z)
		local step = math.min(long, speed * dt)
		own.vx, own.vz = dx * step / dt, dz * step / dt
		own.x += dx * step
		own.z += dz * step
		return long - step
	end

	local function clamp(own, edge: number)
		local dx, dz, long = flat(own.x, own.z)
		if long > edge then
			own.x, own.z = dx * edge, dz * edge
		end
	end

	local function face(own, x: number, z: number)
		local dx, dz, long = flat(x - own.x, z - own.z)
		if long > 0.1 then
			own.fx, own.fz = dx, dz
		end
	end

	-- Своё существо: само кусает, по команде бьёт способностью или отскакивает к призывателю.
	local function stepMine(duel, own, input, dt: number)
		local foe = duel.units[2]
		local rate = math.clamp((stat(own, "speed") / foe.pet.speed) ^ 0.5, 0.8, 1.3)
		for slot, left in own.cools do
			own.cools[slot] = math.max(0, left - dt * rate)
		end
		own.rest -= dt * rate
		if own.effects.stun then
			own.vx, own.vz = 0, 0
			return
		end
		local contact = own.girth + foe.girth * 0.8 + 0.6
		local act = own.act
		if input.back and duel.cools.back <= 0 then
			duel.cools.back = Duel.COOL.back
			own.act, own.safe = { name = "back", time = 0, long = 0.45 }, 0.7
			for _, zone in duel.zones do
				if inside(zone, own.x, own.z, 1) and zone.left < 0.75 then -- в последний миг: искры и соперник открыт
					own.neat = true
				end
			end
			say(duel, "back", { unit = own })
			return
		end
		if act then
			act.time += dt
			if act.name == "back" then
				local ax, az, long = flat(own.x - foe.x, own.z - foe.z)
				local x, z = duel.you.x + ax * 3, duel.you.z + az * 3
				if (x - foe.x) ^ 2 + (z - foe.z) ^ 2 < (long + 4) ^ 2 then -- призыватель у самого соперника: просто прочь
					x, z = own.x + ax * 9, own.z + az * 9
				end
				run(own, x, z, 34, dt)
				clamp(own, Duel.EDGE - 2)
				if own.neat then
					own.neat = nil
					drop(duel, 2)
					foe.rest = math.max(foe.rest, 1.4)
					say(duel, "neat", { unit = own })
				end
			else
				face(own, foe.x, foe.z)
				if act.melee and act.time < act.hit then -- бросок к сопернику
					local dx, dz, long = flat(own.x - foe.x, own.z - foe.z)
					if long > contact then
						run(own, foe.x + dx * contact, foe.z + dz * contact, (long - contact) / math.max(dt, act.hit - act.time), dt)
					end
				else
					own.vx, own.vz = 0, 0
				end
				if not act.done and act.time >= act.hit then
					act.done = true
					say(duel, "blow", { unit = own, ability = act.ability, bite = act.name == "bite" })
					if act.name == "bite" then
						duel.bites += 1
						land(duel, own, { power = 1 }, BITE)
						if duel.bites % 3 == 0 and not duel.over then
							drop(duel, 1)
						end
					else
						land(duel, own, act.ability, MINE)
						if not duel.over then
							drop(duel, 1)
						end
					end
				end
			end
			if act.time >= act.long then
				own.act = nil
			end
			return
		end
		local slot = input.order
		if slot and own.cools[slot] == 0 then
			local ability = Duel.ability(own, slot)
			own.cools[slot] = (1.6 + (ability.cooldown or 0) * 1.2) * Duel.TURN
			own.act = { name = "cast", time = 0, long = 0.85, hit = 0.38, ability = ability, melee = ability.fx == "slash" or ability.fx == "slam" }
			own.rest = math.max(own.rest, 0.9)
			say(duel, "cast", { unit = own, ability = ability })
			return
		end
		-- держится у соперника сбоку и понемногу обходит его
		local dx, dz = flat(own.x - foe.x, own.z - foe.z)
		local turn = 0.35 * dt * (if math.floor(duel.time / 5) % 2 == 0 then 1 else -1)
		dx, dz = dx * math.cos(turn) - dz * math.sin(turn), dx * math.sin(turn) + dz * math.cos(turn)
		local away = contact + (if own.rest < 0.4 then 0 else 2)
		local gap = run(own, foe.x + dx * away, foe.z + dz * away, 15 * rate, dt)
		clamp(own, Duel.EDGE - 1.5)
		face(own, foe.x, foe.z)
		if own.rest <= 0 and gap < 1.5 then
			own.rest = 1.5
			own.act = { name = "bite", time = 0, long = 0.6, hit = 0.26, melee = true }
			say(duel, "bite", { unit = own })
		end
	end

	local function zoneOf(duel, foe, way, tx: number, tz: number, index: number)
		if way.shape == "line" then
			local dx, dz, long = flat(tx - foe.x, tz - foe.z)
			if long == 0 then
				dx, dz = foe.fx, foe.fz
			end
			local reach = if way.lunge then math.min(long + foe.girth * 0.5 + 2, 20) else way.long
			return { shape = "line", x = foe.x, z = foe.z, dx = dx, dz = dz, long = math.max(reach, foe.girth + way.long * 0.6), wide = way.wide + foe.girth * 0.1 }
		end
		local x, z = tx, tz
		if way.at == "self" then
			x, z = foe.x, foe.z
		elseif index > 1 and way.spread then
			local angle, r = duel.random() * 2 * math.pi, way.spread * math.sqrt(duel.random())
			x, z = x + math.cos(angle) * r, z + math.sin(angle) * r
		end
		return { shape = "circle", x = x, z = z, radius = way.radius + (if way.at == "self" then foe.girth * 0.7 elseif way.count then 0 else foe.girth * 0.15) }
	end

	-- Соперник: отметка на земле, удар, передышка. Бьёт то существо, то призывателя.
	local function stepFoe(duel, foe, dt: number)
		local mine, you = duel.units[1], duel.you
		local rate = math.clamp((stat(foe, "speed") / mine.pet.speed) ^ 0.5, 0.8, 1.25)
		if duel.sure then
			rate *= 0.75 -- наставник не торопится
		elseif foe.pet.health < foe.pet.maxHealth * 0.4 then
			rate *= 1.2
		end
		for slot, left in foe.cools do
			foe.cools[slot] = math.max(0, left - dt * rate)
		end
		foe.vx, foe.vz = 0, 0
		if foe.effects.stun then
			return
		end
		local tx, tz = mine.x, mine.z
		if duel.aim == "you" then
			tx, tz = you.x, you.z
		end
		local act = foe.act
		if act then
			act.time += dt
			local way = Duel.ways[act.way]
			if way.lunge and act.time > act.wind - 0.22 then -- прыжок туда, где отметка
				local zone = act.zone
				local x, z = zone.x, zone.z
				if zone.shape == "line" then
					local go = math.max(0, zone.long - foe.girth - 1)
					x, z = zone.x + zone.dx * go, zone.z + zone.dz * go
				end
				run(foe, x, z, 80, dt)
				foe.y = if act.way == "slam" then math.sin(math.clamp((act.time - act.wind + 0.22) / 0.22, 0, 1) * math.pi) * 4 else 0
			end
			if act.time >= act.wind then
				foe.y = 0
				if act.way == "chant" then
					land(duel, foe, act.ability, FOE)
				end
				foe.act = nil
				foe.rest = (1.05 + 0.5 * duel.random()) / rate
			end
			return
		end
		foe.rest -= dt
		-- между ударами разворачивается и подходит, но не вплотную к краю
		local dx, dz, long = flat(tx - foe.x, tz - foe.z)
		face(foe, tx, tz)
		if long > foe.girth + 8 then
			run(foe, foe.x + dx * 4, foe.z + dz * 4, 8 * rate, dt)
		elseif foe.x ^ 2 + foe.z ^ 2 > 12 ^ 2 then
			run(foe, 0, 0, 6, dt)
		end
		if foe.rest > 0 then
			return
		end
		local ready = {}
		for slot, left in foe.cools do
			local ability = Duel.ability(foe, slot)
			if left == 0 and not (ability.heal and not ability.power and foe.pet.health > foe.pet.maxHealth * 0.8) then
				table.insert(ready, slot)
			end
		end
		local slot = ready[1 + math.floor(duel.random() * #ready)]
		if not slot then
			foe.rest = 0.3
			return
		end
		local ability = Duel.ability(foe, slot)
		local kind = if ability.power then ability.fx else "chant"
		local way = Duel.ways[kind] or Duel.ways.burst
		foe.cools[slot] = (if ability.power then ability.cooldown or 0 else (ability.cooldown or 0) + 2) * Duel.TURN
		-- кого бить: не больше двух раз подряд одного
		local aim = if duel.random() < 0.5 then "you" else "mine"
		duel.focus = if aim == duel.aim then duel.focus + 1 else 0
		if duel.focus >= 2 then
			aim, duel.focus = if aim == "you" then "mine" else "you", 0
		end
		duel.aim = aim
		if aim == "you" then
			tx, tz = you.x, you.z
		else
			tx, tz = mine.x, mine.z
		end
		face(foe, tx, tz)
		local wind = way.wind / rate
		foe.act = { way = kind, time = 0, wind = wind, ability = ability }
		say(duel, "wind", { unit = foe, way = kind, seconds = wind, ability = ability })
		for index = 1, if way.shape == "none" then 0 else way.count or 1 do
			local late = (index - 1) * (way.step or 0)
			local zone: any = { left = wind + late, wait = if way.chase then late else 0, index = index, way = way, ability = ability, kind = kind, first = index == 1 }
			if not way.chase or index == 1 then
				for key, value in zoneOf(duel, foe, way, tx, tz, index) do
					zone[key] = value
				end
			end
			foe.act.zone = foe.act.zone or zone
			zone.seconds = wind + (if way.chase then 0 else late)
			table.insert(duel.zones, zone)
			if zone.shape then
				say(duel, "zone", { zone = zone })
			end
		end
	end

	local function stepZones(duel, dt: number)
		local you, mine, foe = duel.you, duel.units[1], duel.units[2]
		for index = #duel.zones, 1, -1 do
			local zone = duel.zones[index]
			if not zone then
				break -- удар всё закончил
			end
			zone.left -= dt
			if not zone.shape then -- гроза: следующие круги ложатся туда, куда цель убежала
				zone.wait -= dt
				if zone.wait <= 0 then
					local tx, tz = mine.x, mine.z
					if duel.aim == "you" then
						tx, tz = you.x, you.z
					end
					for key, value in zoneOf(duel, foe, zone.way, tx, tz, 1) do
						zone[key] = value
					end
					say(duel, "zone", { zone = zone })
				end
				continue
			end
			if zone.left > 0 then
				continue
			end
			table.remove(duel.zones, index)
			say(duel, "strike", { unit = foe, zone = zone })
			if you.safe <= 0 and inside(zone, you.x, you.z, 0.4) then
				local dx, dz = flat(you.x - foe.x, you.z - foe.z)
				you.hearts = math.max(if duel.sure then 1 else 0, you.hearts - 1) -- наставник не добивает
				you.safe, you.kx, you.kz = 1.6, dx * 46, dz * 46
				say(duel, "heart", { left = you.hearts })
				if you.hearts <= 0 then
					finish(duel, "lost")
					return
				end
			elseif you.rush > 0 and inside(zone, you.x, you.z, 3) then
				say(duel, "dodge", {})
			end
			if mine.safe <= 0 and inside(zone, mine.x, mine.z, mine.girth * 0.25) then
				mine.safe = 0.35 -- круги дождя рядом не бьют дважды
				land(duel, foe, zone.ability, FOE / (if duel.sure then 2.5 elseif zone.way.count then 1.4 else 1))
				if duel.over then
					return
				end
				mine = duel.units[1]
			end
		end
	end

	-- input: { x, z (где призыватель, его двигает Roblox), order (номер способности), back, dash, swap (номер бойца), trap }
	function Duel.step(duel, dt: number, input)
		duel.events = {}
		if duel.over then
			return duel.events
		end
		duel.time += dt
		local you, mine, foe = duel.you, duel.units[1], duel.units[2]
		you.x, you.z = input.x, input.z
		you.safe, you.rush = math.max(0, you.safe - dt), math.max(0, you.rush - dt)
		local fade = math.exp(-7 * dt)
		you.kx *= fade
		you.kz *= fade
		for key, left in duel.cools do
			duel.cools[key] = math.max(0, left - dt)
		end
		if input.dash and duel.cools.dash <= 0 then
			duel.cools.dash = Duel.COOL.dash
			you.rush, you.safe = 0.24, math.max(you.safe, 0.36)
			say(duel, "dash", {})
		end
		local swap = input.swap and duel.sides[1].pets[input.swap]
		if swap and swap.health > 0 and input.swap ~= mine.index and duel.cools.swap <= 0 then
			duel.cools.swap = Duel.COOL.swap
			duel.sides[1].active = input.swap
			mine = unit(duel, 1, input.swap, mine.x, mine.z)
			mine.safe = 0.8
			say(duel, "swap", { unit = mine })
		end
		if input.trap and duel.cools.trap <= 0 and Duel.trapChance(duel) > 0 then
			duel.cools.trap = Duel.COOL.trap
			local caught = duel.random() < Duel.trapChance(duel)
			table.clear(duel.zones)
			foe.act, foe.rest = nil, if caught then 9 else 0.5 -- вырвался и сразу бьёт
			say(duel, "trap", { caught = caught })
			if caught then
				finish(duel, "caught")
				return duel.events
			end
		end
		for _, own in { mine, foe } do
			own.safe = math.max(0, own.safe - dt)
			for key, effect in table.clone(own.effects) do
				effect.left -= dt
				effect.tick -= dt
				if effect.tick <= 0 and Data.effects[key].damage then
					effect.tick = Duel.TURN
					hurt(duel, own, effect.amount, { effect = key })
					if duel.over then
						return duel.events
					end
				end
				if effect.left <= 0 and own.effects[key] == effect then
					own.effects[key] = nil
				end
			end
		end
		mine = duel.units[1]
		stepMine(duel, mine, input, dt)
		if not duel.over then
			stepFoe(duel, foe, dt)
		end
		if not duel.over then
			stepZones(duel, dt)
		end
		mine = duel.units[1]
		-- друг в друга не входят
		local dx, dz, long = flat(mine.x - foe.x, mine.z - foe.z)
		local least = (mine.girth + foe.girth) * 0.62
		if long < least and foe.y == 0 then
			if long == 0 then
				dx = 1
			end
			mine.x += dx * (least - long) * math.min(1, dt * 12)
			mine.z += dz * (least - long) * math.min(1, dt * 12)
		end
		for _, own in duel.units do -- и на призывателе не стоят: обходят
			local ax, az, away = flat(own.x - you.x, own.z - you.z)
			local room = own.girth * 0.7 + 1.4 - away
			if room > 0 and own.y == 0 then
				if away == 0 then
					ax = 1
				end
				own.x += ax * room * math.min(1, dt * 8)
				own.z += az * room * math.min(1, dt * 8)
			end
		end
		clamp(mine, Duel.EDGE - 1.5)
		clamp(foe, Duel.EDGE - 4)
		for index = #duel.sparks, 1, -1 do
			local spark = duel.sparks[index]
			spark.age += dt
			if spark.age > 0.35 and (spark.x - you.x) ^ 2 + (spark.z - you.z) ^ 2 < 3.2 ^ 2 then
				table.remove(duel.sparks, index)
				duel.rage = math.min(Duel.RAGE, duel.rage + 1)
				say(duel, "spark", { full = duel.rage == Duel.RAGE })
			elseif spark.age > LIFE then
				table.remove(duel.sparks, index)
			end
		end
		return duel.events
	end

	return Duel
end
