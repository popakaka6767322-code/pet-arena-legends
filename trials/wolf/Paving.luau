-- Мостовая площади и арены: камни кольцами, каждый своего оттенка и чуть своей высоты. Ходят по невидимым ровным кругам над ними.
local Stage = require(script.Parent.Stage)
local Ui = require(script.Parent.Ui)

return function(folder: Instance)
	local random = Random.new(4)
	local paving = {}

	function paving.stone(size: Vector3, at: CFrame, material: Enum.Material, color: Color3): any
		return Ui.make("Part", { Size = size, CFrame = at, Material = material, Color = color, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }, folder)
	end

	-- Круг с верхом на высоте top.
	function paving.disk(at: CFrame, top: number, radius: number, material: Enum.Material, color: Color3): any
		local made = paving.stone(Vector3.new(4, radius * 2, radius * 2), at * CFrame.new(0, top - 2, 0) * CFrame.Angles(0, 0, math.pi / 2), material, color)
		made.Shape = Enum.PartType.Cylinder
		return made
	end

	-- По этому кругу ходят, его не видно.
	function paving.walk(at: CFrame, top: number, radius: number)
		local floor = paving.disk(at, top, radius, Enum.Material.SmoothPlastic, Color3.new())
		floor.Transparency, floor.CanCollide, floor.CanQuery = 1, true, true
		Stage.floor(floor)
	end

	function paving.shade(color: Color3): Color3
		local times = random:NextNumber(0.84, 1.1)
		return Color3.new(math.min(1, color.R * times), math.min(1, color.G * times), math.min(1, color.B * times * random:NextNumber(0.96, 1.03)))
	end

	-- rings: { от какого радиуса, до какого, сколько камней, цвет, материал }
	function paving.rings(middle: CFrame, floor: number, rings: { { any } })
		for number, ring in rings do
			local from, to, count = ring[1], ring[2], ring[3]
			local wide = 2 * to * math.tan(math.pi / count) - 0.22
			for index = 1, count do
				paving.stone(
					Vector3.new(wide, 1, to - from - 0.2),
					middle * CFrame.Angles(0, number * 0.37 + index * 2 * math.pi / count, 0) * CFrame.new(0, floor - 0.12 + random:NextNumber(-0.04, 0.05), (from + to) / 2),
					ring[5],
					paving.shade(ring[4])
				)
			end
		end
	end

	return paving
end
