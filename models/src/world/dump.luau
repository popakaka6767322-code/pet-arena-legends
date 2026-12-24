-- dump.luau Остров выход.json [событие]: земля, предметы, трава и существа острова из кода игры
local fs, luau, process, serde = require("@lune/fs"), require("@lune/luau"), require("@lune/process"), require("@lune/serde")
local R = "/home/user/pet-arena-legends/src/shared/"
local id, out, event = table.unpack(process.args)
local cache = {}
local function run(name)
	if not cache[name] then
		cache[name] = luau.load(fs.readFile(R .. name .. ".luau"), { debugName = name, environment = { script = { Parent = setmetatable({}, { __index = function(_, k) return k end }) }, require = function(m) return run((tostring(m):gsub("^%./", ""))) end } , injectGlobals = true })()
	end
	return cache[name]
end
local Land, Layout, Data = run("Land"), run("Layout"), run("Data")
local island = Land.islands[id]
local step, reach = 2, math.ceil(island.radius * 1.3 / 2) * 2
local grid, names, index = { h = {}, m = {} }, {}, {}
for z = -reach, reach, step do
	for x = -reach, reach, step do
		local px, pz = island.x + x, island.z + z
		table.insert(grid.h, math.round(Land.height(px, pz) * 100) / 100)
		local m = Land.material(px, pz)
		if not index[m] then table.insert(names, m) index[m] = #names end
		table.insert(grid.m, index[m])
	end
end
local function near(list, key)
	local got = {}
	for _, p in list do if p[key or "island"] == id then table.insert(got, p) end end
	return got
end
local props = {}
for _, p in near(Layout.props) do if Layout.stands(p, event ~= "" and event or nil) then table.insert(props, { p.kind, p.x - island.x, p.y, p.z - island.z, p.yaw, p.scale, p.tint or "" }) end end
local src = fs.readFile("/home/user/pet-arena-legends/src/client/Scenery.luau")
local flora = luau.load("return " .. src:match("local FLORA = (%b{})"))()[id]
local seed = 5
local function random(a, b) seed = (seed * 16807) % 2147483647 return a + (b - a) * seed / 2147483647 end
if flora then
	local placed = 0
	for _ = 1, flora.count * 6 do
		if placed >= flora.count then break end
		local angle, r = random(0, 2 * math.pi), math.sqrt(random(0, 1)) * island.radius
		local x, z = math.cos(angle) * r, math.sin(angle) * r
		local height, path, inside = Land.at(island.x + x, island.z + z)
		if height > 1 and path > 6 and inside > 0.93 and (id ~= "Square" or r > 58) then
			placed += 1
			table.insert(props, { flora.kinds[1 + math.floor(random(0, #flora.kinds - 0.001))], x, height - 0.1 + 0.25, z, random(0, 6.28), random(0.9, 1.7), "" })
		end
	end
end
local pets = {}
for _, s in Layout.spawns do if s.location == id then table.insert(pets, { s.species, s.x - island.x, s.y, s.z - island.z, 0, s.guardian and 1.6 or 1 }) end end
if id == "Square" then for _, a in Layout.altars do table.insert(pets, { a.species, a.x, a.y, a.z, a.yaw, 1 }) end end
local path = {}
for t = 0, 1, 0.05 do local ok, x, z = pcall(Land.pathAt, id, t) if ok and x then table.insert(path, { x, z }) end end
fs.writeFile(out, serde.encode("json", { step = step, n = 2 * reach / step + 1, reach = reach, h = grid.h, m = grid.m, names = names, props = props, pets = pets, water = Land.water, sea = island.sea or "Water", path = path }))
print(id, #props, "предметов", #pets, "существ", table.concat(names, " "))
