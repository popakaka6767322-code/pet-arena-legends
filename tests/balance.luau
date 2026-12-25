-- Замер баланса: все существа друг против друга на 10, 30 и 100 уровнях, толковая игра с обеих сторон, лучший набор способностей.
-- luau -O2 tests/balance.luau -a 100 1: только замер, строка RES: победы в среднем и по уровням.
-- luau -O2 tests/balance.luau -a 100 6: ещё и подбор здоровья, новое значение после стрелки. Числа в Data.luau переносят руками.
local Data = require("../src/shared/Data") local Pets = require("../src/shared/Pets") local Battle = require("../src/shared/Battle")
local L = tonumber((...)) or 100
local R = math.random math.randomseed(7)
local function P(p) local v = p.power for k in p.effects do v *= Data.effects[k].power or 1 end return v end
local function value(b, side, slot)
	local p, f = Battle.active(b, side), Battle.active(b, 3 - side)
	local i = p.abilities[slot] local a = Data.species[p.species].abilities[i]
	local mul, acc = Data.familyMultiplier(p.family, f.family), a.accuracy or 1
	local pw = P(p)
	local v = 0
	if a.power then
		local d = pw * a.power * mul local eff = math.min(d, f.health + (f.effects.shield and f.effects.shield.amount or 0))
		if f.effects.dodge then acc = 0.1 end
		v += acc * eff / p.power + (d * .97 >= f.health and not f.effects.shield and acc or 0)
		if a.drain then v += acc * math.min(p.maxHealth - p.health, eff * a.drain) / p.power end
	else acc = 1 end
	if a.heal then v += math.min(p.maxHealth - p.health, pw * a.heal) / p.power end
	local e = a.effect
	if e then
		local x = 0 local first = p.speed > f.speed
		if e == "burn" then x = f.effects.burn and .2 or .85 elseif e == "poison" then x = f.effects.poison and .2 or .75
		elseif e == "shield" then x = p.effects.shield and .1 or 1.05 elseif e == "dodge" then x = p.effects.dodge and 0 or 1.1
		elseif e == "stun" then x = (f.stunImmune or f.effects.stun) and 0 or 1.1 else local E = Data.effects[e] local who = E.own and p or f
			if who.effects[e] then x = .05 else x = math.abs((E.power or 1) - 1) * (E.own and 2 * 1.35 or 2 * 1.2)
				local mine, his = p.speed * (E.own and E.speed or 1), f.speed * (E.own and 1 or E.speed or 1) if E.speed and not first and mine > his then x += .45 end end end
		if f.health < p.power * .8 * mul and e ~= "shield" and e ~= "dodge" then x *= .3 end
		v += acc * x
	end
	return v
end
local function pick(b, side)
	local best, slot = -1, nil
	for s, left in Battle.active(b, side).cooldowns do if left == 0 then local v = value(b, side, s) + R() * .05 if v > best then best, slot = v, s end end end
	return { kind = "ability", index = slot or 1 }
end
local function fight(x, y) local b = Battle.duel({ x }, { y }) local n = 0
	while not Battle.winner(b) and n < 120 do n += 1 Battle.resolve(b, pick(b, 1), pick(b, 2)) end return Battle.winner(b), n end
local names = {} for s in Data.species do table.insert(names, s) end table.sort(names)
local function make(s, set) local p = Pets.new(s, 2, L) if set then p.abilities = table.clone(set) end return p end
local function sets(s) local open, out = {}, {} local A = Data.species[s].abilities
	for i = 1, 6 do if A[i].level <= L then table.insert(open, i) end end
	if #open <= 3 then return { open } end
	for a = 1, #open do for b = a + 1, #open do for c = b + 1, #open do local q = { open[a], open[b], open[c] }
		for _, i in q do if A[i].power and not A[i].cooldown then table.insert(out, q) break end end end end end
	return out end

local LV = { 10, 30, 100 } local H0 = {} for _, s in names do H0[s] = Data.species[s].health end
local best = { {}, {}, {} } local rate = {}
local function measure(N, per) local tot = {}
	for k, l in LV do L = l local new = {}
		for _, s in names do local top = -1 local all = sets(s) if #all == 1 then new[s] = all[1] continue end
			for _, set in all do local w = (best[k][s] == set) and .02 * N or 0 for _ = 1, N do local o = names[R(#names)] local oa = sets(o) if fight(make(s, set), make(o, best[k][o] or oa[R(#oa)])) == 1 then w += 1 end end
				if w > top then top = w new[s] = set end end end
		best[k] = new local win = {}
		for i, a in names do for j = i + 1, #names do local c = names[j] for _ = 1, per do if fight(make(a, new[a]), make(c, new[c])) == 1 then win[a] = (win[a] or 0) + 1 else win[c] = (win[c] or 0) + 1 end end end end
		for _, s in names do tot[s] = tot[s] or {} tot[s][k] = 100 * (win[s] or 0) / (per * (#names - 1)) end
	end return tot end
local IT = tonumber((select(2, ...))) or 8
for it = 1, IT do local t = measure(it == IT and 60 or 30, it == IT and 20 or 6) local sq, lo, hi = 0, 100, 0
	for _, s in names do local m = (t[s][1] + t[s][2] + t[s][3]) / 3 rate[s] = m sq += (m - 50) ^ 2 lo = math.min(lo, m) hi = math.max(hi, m)
		if it < IT then local d = Data.species[s] d.health = math.clamp(d.health * (1 + (50 - m) / 100 * .55), H0[s] * .84, H0[s] * 1.2) end end
	print(("проход %d: разброс %.1f, от %.0f до %.0f"):format(it, math.sqrt(sq / #names), lo, hi))
	if it == IT then table.sort(names, function(x, y) return rate[x] > rate[y] end) for _, s in names do local d = Data.species[s] print(("RES %-13s %3.0f%%  (%2.0f %2.0f %2.0f)  hp %.1f -> %.1f  pw%.1f sp%.1f"):format(s, rate[s], t[s][1], t[s][2], t[s][3], H0[s], d.health, d.power, d.speed)) end end
end
