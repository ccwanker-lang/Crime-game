"""Measures the current map from screenshots/map_dump.json (area, density, travel distances) for docs/map_analysis.md."""
import json,re,math,numpy as np,heapq
from scipy.ndimage import distance_transform_edt as edt, label
X0,Z0,X1,Z1=-262,-445,240,440
W,H=X1-X0,Z1-Z0
LAND=[(-201,-141,83,105),(-72,100,140,440),(83,-141,140,105),(-262,-445,-30,-139),(-30,-445,240,-346)]
def m(): return np.zeros((H,W),bool)
def fill(a,x0,z0,x1,z1):
    a[max(0,round(z0-Z0)):max(0,round(z1-Z0)),max(0,round(x0-X0)):max(0,round(x1-X0))]=True
d=json.load(open('screenshots/map_dump.json')); mo=json.load(open('data/mountain/mountain.json'))
land=m(); [fill(land,*l) for l in LAND]
bld=m();road=m();pave=m();field=m();green=m();prop=m()
for i in d['items']:
    r=(i['x0'],i['z0'],i['x1'],i['z1']); w,h=r[2]-r[0],r[3]-r[1]; n=i['n']; k=i['k']
    if n.startswith('NPCs') or 'Border' in n: continue
    if k in('building','tower'): fill(bld,*r)
    elif k=='road' and w<=20 and h<=20 or n.endswith('Runway') or n.endswith('Taxiway'): fill(road,*r)
    elif k=='paved': fill(pave,*r)
    elif k=='field' : fill(field,*r)
    elif k=='green' and w*h<900: fill(green,*r)
    elif k=='prop' and w*h<900 and 'Mountain' not in n: fill(prop,*r)
for a in (mo['road'],mo['side_road']):
    for p,q in zip(a,a[1:]):
        for t in np.linspace(0,1,6):
            x=p[0]+(q[0]-p[0])*t; z=p[-1]+(q[-1]-p[-1])*t; fill(road,x-3.5,z-3.5,x+3.5,z+3.5)
km=1e6
A=land.sum(); hard=(bld|road|pave)&land
used=(hard|prop|green|field)&land
print('land km2',A/km,'bbox',W*H/km)
for n,a in dict(building=bld,road=road&~bld,paved=pave&~bld&~road,hard=hard,used=used).items(): print(n,round((a&land).sum()/km,4),round(100*(a&land).sum()/A,1),'%')
dh=edt(~bld)
for r in (10,15,25,50): print('land further than',r,'m from a building',round(100*((dh>r)&land).sum()/A,1),'%')
dr=edt(~(bld|road|pave)); 
for r in (8,12,20): print('land further than',r,'m from building/road/paving',round(100*((dr>r)&land).sum()/A,1),'%')
Z={'prison':(-200,-425,-105,-345),'army+airfield':(-104,-445,240,-346),'mountain pass':(-262,-345,-30,-139),'slums':(-125,-141,-10,-62),'estate':(-10,-141,102,-62),'farm':(-201,-141,-125,0),'docks':(-201,0,-114,105),'centre':(-114,-62,83,62),'southfield':(-72,62,102,138),'eastside':(102,-141,140,138),'city':(-72,138,140,345),'bayview':(-72,345,140,440)}
nb=[((i['x0']+i['x1'])/2,(i['z0']+i['z1'])/2,i['n']) for i in d['items'] if i['k'] in('building','tower') and not re.search('Gatehouse|^Jet_|/Jet_',i['n'])]
print('buildings',len(nb),len(nb)/(A/km))
for n,r in Z.items():
    z=m(); fill(z,*r); z&=land; a=z.sum(); c=sum(r[0]<=x<r[2] and r[1]<=y<r[3] for x,y,_ in nb)
    print(f"{n:15s} {a/km:.3f} km2 hard {100*(hard&z).sum()/a:4.0f}%  >12m empty {100*((dr>12)&z).sum()/a:4.0f}%  bld {c} ({c/(a/km):.0f}/km2)")
# road graph on 3 m grid
C=3; g=road[:H//C*C,:W//C*C].reshape(H//C,C,W//C,C).any(1).any(2).transpose(0,1) if False else road[:H//C*C,:W//C*C].reshape(H//C,C,W//C,C).any(axis=(1,3))
lb,n=label(g,np.ones((3,3))); sizes=np.bincount(lb.ravel()); print('road comps',sorted(sizes[1:])[-5:])
print('road length approx km',road.sum()/12/1000)
P={'prison':(-150,-352),'army':(-100,-355),'bunker':(-106,-254),'farm':(-150,-40),'docks':(-150,84),'slums':(-60,-100),'centre':(0,0),'estate':(54,-84),'city':(24,240),'bayview':(6,396)}
main=np.argmax(sizes[1:])+1; ys,xs=np.where(lb==main)
def snap(p):
    c=(p[0]-X0)/C; r=(p[1]-Z0)/C; k=np.argmin((xs-c)**2+(ys-r)**2); return (ys[k],xs[k]),math.hypot(xs[k]-c,ys[k]-r)*C
S={k:snap(v) for k,v in P.items()}; print({k:round(v[1]) for k,v in S.items()})
def dij(s):
    D={s:0};q=[(0,s)]
    while q:
        c,u=heapq.heappop(q)
        if c>D[u]: continue
        for dy in(-1,0,1):
            for dx in(-1,0,1):
                v=(u[0]+dy,u[1]+dx)
                if (dy or dx) and 0<=v[0]<g.shape[0] and 0<=v[1]<g.shape[1] and g[v]:
                    e=c+C*math.hypot(dy,dx)
                    if e<D.get(v,1e9): D[v]=e;heapq.heappush(q,(e,v))
    return D
for a,b in [('centre','slums'),('centre','estate'),('centre','docks'),('centre','farm'),('centre','city'),('city','bayview'),('docks','bayview'),('centre','bunker'),('centre','prison'),('prison','army'),('bayview','army'),('docks','city')]:
    L=dij(S[a][0]).get(S[b][0]); print(a,b,None if L is None else (round(L),'m walk',round(L/4.2),'s sprint',round(L/6.8),'s car',round(L/11),'s'))
print('=========')
import os
ent=set(os.path.basename(f)[:-5] for r,_,fs in os.walk('prefabs') for f in [os.path.join(r,x) for x in fs if x.endswith('.tscn')] if 'enterable = true' in open(f,encoding='utf-8',errors='ignore').read())
print('enterable prefabs',sorted(ent))
w=open('scenes/world/world.tscn',encoding='utf-8').read()
ext=dict(re.findall(r'\[ext_resource type="PackedScene"[^\]]*path="([^"]+)" id="([^"]+)"',w)); ext={v:k for k,v in ext.items()}
use=[]
from collections import Counter
C2=Counter()
for blk in re.split(r'\n(?=\[node )',w):
    h=re.match(r'\[node name="([^"]+)"[^\]]*instance=ExtResource\("([^"]+)"\)',blk)
    if not h: continue
    p=ext.get(h[2],'?'); b=os.path.basename(p)[:-5]
    if b in ent and 'enterable = false' not in blk or 'enterable = true' in blk:
        t=re.search(r'transform = Transform3D\(([^)]*)\)',blk); C2[h[1]]+=1
        if t: v=[float(q) for q in t[1].split(',')]; use.append((h[1],v[9],v[11]))
print('enterable buildings in world',sum(C2.values()),sorted(C2))
seg=[(b[0]-a[0],b[1]-a[1]) for r in d['routes'] for a,b in zip(r,r[1:])]
L=sum(math.hypot(*s) for s in seg); ax=sum(math.hypot(*s) for s in seg if min(abs(s[0]),abs(s[1]))<.35)
print('route share exactly N-S/E-W',ax/L)
ys2=[i['y0'] for i in d['items'] if i['k'] in('building','tower') and 'Mountain' not in i['n']]; print('building base heights p5/p95',np.percentile(ys2,[2,50,98]))
u=np.ones((H,W),bool)
for n,x,z in use:
    xi,zi=int(x-X0),int(z-Z0)
    if 0<=xi<W and 0<=zi<H:u[zi,xi]=False
du=edt(u); print('road: m to nearest enterable: median,p90',np.percentile(du[road],[50,90]),' share >60m',(du[road]>60).mean())
