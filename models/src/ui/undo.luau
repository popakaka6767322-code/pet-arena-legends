-- распаковывает Art.luau тем же кодом, что в игре, и отдаёт точки для сравнения
local fs,serde,luau=require("@lune/fs"),require("@lune/serde"),require("@lune/luau")
local R="/home/user/pet-arena-legends/src/"
local Picture=luau.load(fs.readFile(R.."shared/Picture.luau"),{injectGlobals=true})() local Art=luau.load(fs.readFile(R.."client/Art.luau"))()
local COLOR={{quality=2,axis=vector.one},{quality=4.5,axis=vector.create(0,-0.344,1.772)},{quality=4.5,axis=vector.create(1.402,-0.714,0)}}
for name,info in Art do if type(info)=="table" and info.data then
 local raw=buffer.fromstring(serde.decompress("zstd",fs.readFile("gui/raw_"..name..".zst"))) local side=info.side
 local t=os.clock() local px=Picture.decode(raw,side*side,side,8,COLOR,function() end) for i=0,side*side-1 do buffer.writeu8(px,i*4+3,buffer.readu8(raw,i)) end
 print(name,side,math.round((os.clock()-t)*1000).." мс") fs.writeFile("gui/px_"..name..".bin",buffer.tostring(px)) end end
