-- Преграды острова для правил проб. Без Roblox API, чтобы на том же острове играли роботы из tests/.

-- Что сломает зверь такого размера: сперва фонари и палатки, потом деревья, потом камни.
local SOFT = {
	Lamp = 4, Tent = 4, Cart = 4, DeadTree = 5, Pine = 6, Oak = 7, Ruin = 8, RuneStone = 8, Rocks = 9, Crag = 10,
	Palisade = 4, GoblinTent = 5, Spruce = 6, ValleyTree = 7, BoulderLow = 9, BoulderSlate = 10, BoulderTall = 10,
}

-- Преграды острова кругами: { x, z, r, prop = номер предмета, soft = с какого размера ломается }
return function(layout, id: string)
	local result = {}
	for index, prop in layout.props do
		if prop.island ~= id then
			continue
		end
		for _, solid in layout.solid[prop.kind] or {} do
			if solid[2] > 1.5 then
				local x, z = solid[4] * prop.scale, solid[6] * prop.scale
				local cos, sin = math.cos(prop.yaw), math.sin(prop.yaw)
				table.insert(result, {
					x = prop.x + x * cos + z * sin,
					z = prop.z - x * sin + z * cos,
					r = (solid[1] + solid[3]) / 4 * prop.scale,
					prop = index,
					soft = SOFT[prop.kind] or math.huge,
				})
			end
		end
	end
	return result
end
