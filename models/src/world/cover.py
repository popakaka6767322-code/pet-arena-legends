# cover.py: расстановка для обложки и иконки -> arena/cover, arena/icon
import json,math,os,arena
P=math.pi
def save(name,pets,keep):
    f=f'arena/{name}/FireMountains.json'; os.makedirs(f'arena/{name}',exist_ok=True); os.environ['OUT']=f; arena.make('FireMountains','AshWolf','Nightmare'); J=json.load(open(f)); J.pop('lamp',None)
    J['props']=[p for p in J['props'] if p[0].startswith(('Seal','Floor')) or keep and p[3]<-6]; J['pets']=pets; json.dump(J,open(f,'w'))
save('cover',[['AshWolf+2@Ultimate:.4',-5.4,0,3,P+.95,1.25],['Nightmare+2@Ultimate:.4',7.3,0,1,P-1.0,.84],['BoneDragon+1@Buff:.45',12.5,0,-16,P-.45,1.2],['FlameLord+1@Buff:.5',-14.5,0,-17,P+.5,1.35]],True)
save('icon',[['AshWolf+2@Cast:.4',0,0,0,P+.55,1.0]],False)
