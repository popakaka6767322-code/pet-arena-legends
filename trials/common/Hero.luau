-- Человечек игрока в пробах «Логово» и «Живой бой»: рывок, отброс, взмах дубинкой. Бегает он сам, обычным управлением Roblox.
local Players = game:GetService("Players")

local player = Players.LocalPlayer
local Hero = {}

local SWINGS = { R15 = "rbxassetid://522635514", R6 = "rbxassetid://129967390" } -- взмахи из самого Roblox
local swings: { [Humanoid]: any } = {}

-- Герой, если он есть и жив.
function Hero.get(): (BasePart?, Humanoid?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid and humanoid.Health > 0 then
		return root :: BasePart, humanoid
	end
	return nil, nil
end

-- Тянет героя с этой скоростью, пока зовут каждый кадр. Без чисел отпускает.
function Hero.shove(root: BasePart, x: number?, z: number?)
	local pull = root:FindFirstChild("Shove") :: LinearVelocity?
	if not x or not z then
		if pull then
			pull.Enabled = false
		end
		return
	end
	if not pull then
		local new = Instance.new("LinearVelocity")
		new.Name = "Shove"
		local at = Instance.new("Attachment")
		at.Parent = root
		new.Attachment0 = at
		new.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
		new.PrimaryTangentAxis = Vector3.xAxis
		new.SecondaryTangentAxis = Vector3.zAxis
		new.MaxForce = 1e6
		new.Parent = root
		pull = new
	end
	(pull :: LinearVelocity).PlaneVelocity = Vector2.new(x, z);
	(pull :: LinearVelocity).Enabled = true
end

function Hero.swing(humanoid: Humanoid)
	local track = swings[humanoid]
	if track == nil then
		local ok, got = pcall(function()
			local animation = Instance.new("Animation")
			animation.AnimationId = SWINGS[humanoid.RigType.Name]
			local new = (humanoid:FindFirstChildOfClass("Animator") :: Animator):LoadAnimation(animation)
			new.Priority = Enum.AnimationPriority.Action
			return new
		end)
		track = if ok then got else false -- взмаха нет: остаётся след дубинки
		swings[humanoid] = track
	end
	if track then
		track:Play(0.05, 1, 1.6)
	end
end

return Hero
