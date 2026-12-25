# Предметы карты: что из 3D-генератора и какого размера в игре.
# H или W или L: высота, ширина (x) или длина (y) в шагах Roblox. t: треугольников, z: сторона картинки, glow: что светится, trunk: ноль по стволу, а не по середине.
CY=(165,205,.45,.6); BL=(185,220,.5,.6); OR=(10,48,.75,.62); LAVA=(-8,48,.72,.42); GOLD=(35,52,.6,.8); PU=(265,315,.45,.65); FIRE=(8,55,.6,.6)
T=dict(
 Altar=dict(white=1,W=9.6,t=2600,z=768,glow=[LAVA]), Portal=dict(white=1,H=14.6,t=5200,z=768,glow=[CY,BL]), Fountain=dict(W=13.4,t=5000,z=768,glow=[(165,195,.5,.65),OR]), Stall=dict(H=9.2,t=6000,z=768,glow=[]),
 HouseRed=dict(H=12.4,t=6500,z=1024,glow=[(30,50,.62,.8)]), HouseBlue=dict(H=12.4,t=6500,z=1024,glow=[(30,50,.62,.8)]), Lamp=dict(H=6.6,t=2200,z=512,ROT=-90,trunk=1,glow=[(28,50,.6,.75)]), Banner=dict(H=11.5,t=2200,z=512,glow=[]),
 Mentor=dict(H=6.8,t=7000,z=768,glow=[(275,315,.4,.6)]), TrialTower=dict(H=31.4,t=6500,z=1024,glow=[(160,215,.42,.62)]), Cart=dict(H=3.7,t=4000,z=768,glow=[]), FestiveTree=dict(H=17.2,t=6000,z=768,glow=[(38,52,.6,.85)],trunk=1),
 Oak=dict(H=16,t=3000,z=768,trunk=1), Pine=dict(H=15.6,t=2400,z=768,trunk=1), Bush=dict(W=3.8,t=800,z=512), Rocks=dict(W=5.4,t=900,z=512), Crag=dict(H=8,t=1800,z=512), RuneStone=dict(H=7.2,t=1500,z=512,glow=[CY]),
 Tent=dict(W=7.6,t=4500,z=768), Campfire=dict(W=3.8,t=1800,z=512,glow=[FIRE,LAVA]), DeadTree=dict(H=10.4,t=2600,z=512,trunk=1), Ruin=dict(H=6,t=1500,z=512), Column=dict(H=9.9,t=1600,z=512), Mushrooms=dict(H=1.9,t=900,z=512),
 Elder=dict(H=31,t=5000,z=1024,trunk=1,glow=[CY]), GlowCap=dict(H=6.9,t=1600,z=512,trunk=1,glow=[(165,200,.4,.7)]), RootArch=dict(W=17.5,t=4000,z=768,glow=[CY,BL]), Hut=dict(H=12.4,t=6000,z=768,glow=[(38,56,.6,.75)]),
 Pavilion=dict(W=12.8,t=6000,z=768,glow=[(145,175,.35,.6)]), Totem=dict(H=8.6,t=3000,z=512,glow=[(165,200,.5,.6)]), Obelisk=dict(H=13.2,t=1400,z=512,glow=[(36,50,.7,.85)]), Gate=dict(W=18.6,t=4000,z=768),
 Temple=dict(W=27.5,t=7000,z=1024), Statue=dict(H=13,t=5000,z=768,glow=[(38,56,.75,.9)]), GiantBones=dict(L=19,t=5000,z=768), SandRocks=dict(W=5.8,t=900,z=512), SandCrag=dict(H=8,t=1800,z=512), Palm=dict(H=11,t=2400,z=512,trunk=1),
 Cactus=dict(H=5.8,t=2000,z=512,trunk=1), Urns=dict(H=3.2,t=2400,z=512), Brazier=dict(H=6.4,t=2200,z=512,glow=[FIRE,LAVA]), LavaRocks=dict(W=5.7,t=900,z=512,glow=[LAVA]), LavaCrag=dict(H=9,t=2000,z=512,glow=[LAVA]),
 Basalt=dict(H=9,t=1400,z=512,glow=[LAVA]), CharTree=dict(H=9.4,t=2400,z=512,trunk=1,glow=[LAVA]), SkullPike=dict(H=7,t=2400,z=512,glow=[(10,50,.8,.7)]), FireGate=dict(W=18.6,t=6000,z=768,glow=[LAVA]), MazeWall=dict(W=8.7,t=2600,z=768,glow=[(12,50,.65,.6)]),
 Forge=dict(H=12.6,t=5000,z=768,glow=[LAVA]), Throne=dict(H=15.6,t=5500,z=768,glow=[(8,48,.72,.42)]), Nest=dict(W=8,t=4500,z=768,glow=[LAVA],sink=.2), FireCrystal=dict(H=3.3,t=700,z=512,glow=[(8,50,.7,.6)]),
 SkyCrystal=dict(glb='FireCrystal',H=3.3,t=700,z=512,glow=[(8,50,.7,.6)],hue=180), SkyGate=dict(H=17.6,t=6500,z=1024,glow=[(185,215,.6,.55)]), SkyColumn=dict(H=11.2,t=2200,z=512,glow=[(185,210,.45,.7)]), SkyTemple=dict(W=19.4,t=8000,z=1024),
 SkyBell=dict(H=10.8,t=3600,z=768), Astrolabe=dict(H=15.8,t=5000,z=768,glow=[(165,190,.35,.7)]), WingStatue=dict(H=11,t=6000,z=768,glow=[(180,215,.55,.55)]), CloudTree=dict(H=15.8,t=3200,z=768,trunk=1,glow=[(42,54,.75,.8)]),
 IceRocks=dict(W=5.6,t=900,z=512,glow=[(165,190,.25,.85)]), IceCrag=dict(H=9.4,t=2200,z=512,glow=[(170,190,.4,.8)]), FloatRock=dict(top=.92,W=9.2,t=2600,z=512,glow=[(190,212,.5,.85)]),
 **{f'Floor{l}':dict(floor=1,t=800,z=1024,sink=1/1.78) for l in 'GreenHills OldForest Ruins FireMountains SkyLimit'.split()}, **{f'Seal{l}':dict(floor=1,t=300,z=512) for l in 'GreenHills OldForest Ruins FireMountains SkyLimit'.split()},      # пол арены: четверть кольца и герб посередине
)
