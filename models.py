"""Geometry, player figures and GLB writer for Ocean Duo. Python 3, stdlib only."""
from pathlib import Path
import math as m
import struct
import json

OUT = Path(__file__).resolve().parent / "OceanDuo"
PI, TAU, sin, cos = m.pi, m.tau, m.sin, m.cos
O = (0.,0.,0.)
def add(a,b): return tuple(x+y for x,y in zip(a,b))
def sub(a,b): return tuple(x-y for x,y in zip(a,b))
def mul(a,t): return tuple(x*t for x in a)
def length(a): return m.sqrt(sum(x*x for x in a))
def unit(a): return mul(a,1/max(length(a),1.e-12))
def cross(a,b):
    x,y,z=a
    u,v,w=b
    return y*w-z*v,z*u-x*w,x*v-y*u
def rot(v,angles):
    x,y,z=v
    a,b,c=angles
    y,z=y*cos(a)-z*sin(a),y*sin(a)+z*cos(a)
    x,z=x*cos(b)+z*sin(b),z*cos(b)-x*sin(b)
    return x*cos(c)-y*sin(c),y*cos(c)+x*sin(c),z
def rgb(col):
    def linear(c):
        return c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4
    return tuple(linear(v/255.) for v in bytes.fromhex(col))+(1.,)
def polar(t): return (cos(t),sin(t))
def spow(x,e): return m.copysign(abs(x)**e,x)
def quat(a,b,c):
    x,y,z = [sin(t/2) for t in (a,b,c)]
    i,j,k = [cos(t/2) for t in (a,b,c)]
    return (x*j*k-i*y*z, i*y*k+x*j*z, i*j*z-x*y*k, i*j*k+x*y*z)

navy="102e4c"
indigo="244c72"
night="101c35"
ink="171831"
ivory="fff2d6"
white="fffffb"
gold="ffbc39"
lemon="ffe880"
orange="ff6637"
tomato="da3640"
sea="0d92a1"
surf="35ddcb"
foam="acfff0"
aqua="256b90"
rose="ff927f"
pink="ffb5a2"
melon="ff6474"
berry="cb375b"
coffee="522938"
biscuit="ffc180"
fur="b96541"
cinnamon="d67a48"

# Sheets are ordered bottom to top. Each continuous surface gets angle-weighted
# (finite-difference) normals. Seams at the ends are closed with small flat discs.
class Piece:
    def __init__(self,id,parent,anchor):
        self.id,self.parent,self.anchor=id,parent,anchor
        self.pos,self.nrm,self.col,self.idx=[],[],[],[]
    def sheet(self,rows,hue):
        a,b=len(rows),len(rows[0])
        base=len(self.pos)
        for i,row in enumerate(rows):
            col=rgb(hue if isinstance(hue,str) else hue[i])
            for j,pos in enumerate(row):
                du=sub(row[(j+1)%b],row[j-1])
                dv=sub(rows[min(i+1,a-1)][j],rows[max(0,i-1)][j])
                normal=unit(cross(dv,du))
                self.pos.append(pos)
                self.nrm.append(normal if length(normal)>.5 else (0,1,0))
                self.col.append(col)
                if i+1<a:
                    u=base+i*b+j
                    v=base+i*b+(j+1)%b
                    self.idx.extend((u,u+b,v+b, u,v+b,v))
        for i,sgn in ((0,-1),(a-1,1)):
            row=rows[i]
            middle=tuple(sum(t)/b for t in zip(*row))
            start=len(self.pos)
            nn=mul(unit(cross(sub(row[1],middle),sub(row[0],middle))),sgn)
            col=rgb(hue if isinstance(hue,str) else hue[i])
            for p in [middle]+row:
                self.pos.append(p)
                self.nrm.append(nn)
                self.col.append(col)
            for k in range(b):
                u,v=start+1+k,start+1+(k+1)%b
                self.idx.extend((start,v,u) if sgn>0 else (start,u,v))
    def lathe(self,col,at,profile,n=20,r=O,square=1.):
        rows=[]
        for t in profile:
            y,w,d=t[:3]
            z=t[3] if len(t)>3 else 0
            x=t[4] if len(t)>4 else 0
            ring=[]
            for j in range(n):
                u,v=polar(TAU*j/n)
                ring.append(add(at,rot((x+w*spow(u,square),y,z+d*spow(v,square)),r)))
            rows.append(ring)
        self.sheet(rows,col)
    def oval(self,col,at,dim,r=O,n=14,h=9,e=1.):
        x,y,z=dim
        profile=[]
        for i in range(h+1):
            t=(i/h-.5)*(PI-.027)
            radius=cos(t)**e
            profile.append((y*spow(sin(t),e),x*radius,z*radius))
        self.lathe(col,at,profile,n,r,e)
    def band(self,col,at,dim,r=O,n=20):
        x,y,z=dim
        self.lathe(col,at,[(-y,x*.94,z*.94),(-.78*y,x,z),(.78*y,x,z),(y,x*.94,z*.94)],n,r)
    def line(self,col,pts,width,n=8):
        if isinstance(width,(float,int)):
            width=[width]*len(pts)
        rows=[]
        x=None
        for i,p in enumerate(pts):
            tangent=unit(sub(pts[min(i+1,len(pts)-1)],pts[max(0,i-1)]))
            if x is None:
                x=(1,0,0) if abs(tangent[0])<.9 else (0,1,0)
            z=unit(cross(x,tangent))
            x=unit(cross(tangent,z))
            rows.append([add(p,mul(add(mul(x,cos(TAU*j/n)),mul(z,sin(TAU*j/n))),width[i])) for j in range(n)])
        self.sheet(rows,col)
    def arc(self,col,at,dim,width,span=(0,TAU),n=20,twist=0):
        points=[]
        for j in range(n+1):
            t=span[0]+(span[1]-span[0])*j/n
            p=(dim[0]*cos(t),dim[1]*sin(t),0)
            points.append(add(at,rot(p,(twist,0,0))))
        self.line(col,points,width)

class Model:
    def __init__(self,name):
        self.name=name
        self.parts={}
    def joint(self,id,parent,pt):
        part=Piece(id,parent,pt)
        self.parts[id]=part
        return part
    def export(self,filename,player=True):
        scene={"asset":{"version":"2.0","generator":"Ocean Duo original figure maker 1.2"},
               "scene":0, "scenes":[{"name":self.name,"nodes":[0]}],
               "materials":[{"name":"Satin","pbrMetallicRoughness":{"metallicFactor":0.0,"roughnessFactor":.69}}],
               "nodes":[],"meshes":[],"buffers":[],"bufferViews":[],"accessors":[],"animations":[]}
        data=bytearray()
        def access(values,kind,target=None,index=False):
            rows=[(v,) for v in values] if kind=="SCALAR" else values
            # One view per array, four-byte aligned, vertex colors in linear RGB.
            packer=struct.Struct("<"+str(len(rows[0]))+("I" if index else "f"))
            begin=len(data)
            for row in rows:
                data.extend(packer.pack(*row))
            view={"buffer":0,"byteOffset":begin,"byteLength":len(data)-begin}
            if target:
                view["target"]=target
            item={"bufferView":len(scene["bufferViews"]),"componentType":5125 if index else 5126,
                  "count":len(rows),"type":kind}
            if kind in ("VEC3","SCALAR"):
                item["min"]=[min(a) for a in zip(*rows)]
                item["max"]=[max(a) for a in zip(*rows)]
            scene["bufferViews"].append(view)
            scene["accessors"].append(item)
            return len(scene["accessors"])-1
        ids={key:i for i,key in enumerate(self.parts)}
        for key,p in self.parts.items():
            n={"name":key,"translation":p.anchor,"mesh":len(scene["meshes"])}
            if p.parent:
                scene["nodes"][ids[p.parent]].setdefault("children",[]).append(ids[key])
            scene["nodes"].append(n)
            attrs={"POSITION":access(p.pos,"VEC3",34962),"NORMAL":access(p.nrm,"VEC3",34962),"COLOR_0":access(p.col,"VEC4",34962)}
            prim={"attributes":attrs,"indices":access(p.idx,"SCALAR",34963,True),"material":0}
            scene["meshes"].append({"name":key,"primitives":[prim]})
        clips=[("Idle",3.2),("Walk",.78),("Swim",1.3),("Drink",1.5)] if player else []
        if not player:
            del scene["animations"]
        for action,duration in clips:
            clip={"name":action,"channels":[],"samplers":[]}
            timeline=access([duration*i/24 for i in range(25)],"SCALAR")
            channels={}
            for frame in range(25):
                t=frame/24*TAU
                walk=1. if action=="Walk" else 0.
                swim=1. if action=="Swim" else 0.
                sip=(1-cos(t))*.5 if action=="Drink" else 0.
                def key(id,angles,path="rotation"):
                    if id in ids:
                        channels.setdefault((id,path),[]).append(quat(*angles) if path=="rotation" else angles)
                key("Body",(-swim*1.14-.075*walk,0,.026*sin(t)*walk))
                key("Body",(0,.95+.018*sin(t)+.038*walk*abs(sin(t)),0),"translation")
                key("Head",(.72*swim-.2*sip,.08*sin(t),.042*cos(t)))
                key("Straw",(1.07+.15*sip,0,0))
                key("Straw",(.7+.3*sip,.12+.95*sip,.7+.3*sip),"scale")
                blink=.075 if frame==18 else 1.
                key("Eyes",(1,blink,1),"scale")
                for side,sgn in (("L",-1),("R",1)):
                    step=sgn*sin(t)*(walk+.5*swim)
                    key("Arm"+side,(-.57*step+1.6*swim+.77*sip,0,sgn*(.19+.44*swim-.25*sip)))
                    key("Elbow"+side,(.16+.75*sip+.18*abs(step),0,0))
                    key("Leg"+side,(.62*step,0,0))
                    key("Knee"+side,(-.64*max(0,-sgn*cos(t))*(walk+swim),0,0))
                    key("Gill"+side,(0,sgn*.09*sin(t),sgn*.065*cos(t)))
                key("Tail",(.15*sin(t),.45*cos(t),0))
                key("Tie",(-.06*abs(sin(t)),0,.12*sin(t)))
            for (id,path),values in channels.items():
                sample={"input":timeline,"output":access(values,"VEC4" if path=="rotation" else "VEC3")}
                target={"node":ids[id],"path":path}
                clip["channels"].append({"sampler":len(clip["samplers"]),"target":target})
                clip["samplers"].append(sample)
            scene["animations"].append(clip)
        scene["buffers"].append({"byteLength":len(data)})
        meta=json.dumps(scene,separators=(",",":")).encode()
        meta+=b" "*(-len(meta)%4)
        head=struct.pack("<4sIII4s",b"glTF",2,28+len(meta)+len(data),len(meta),b"JSON")
        (OUT/filename).write_bytes(head+meta+struct.pack("<I4s",len(data),b"BIN\0")+data)

def anchor(p,at,size,hue):
    def point(x,y): return add(at,(x*size,y*size,-.004))
    p.arc(hue,point(0,.55),(.19*size,.19*size),.075*size,n=12)
    p.line(hue,[point(0,.37),point(0,-.64)],.088*size)
    p.line(hue,[point(-.38,.13),point(.38,.13)],.079*size)
    p.line(hue,[point(-.69,-.22),point(-.53,-.42),point(-.34,-.55),point(0,-.67),
                point(.34,-.55),point(.53,-.42),point(.69,-.22)],.091*size)
    for s in (-1,1):
        p.line(hue,[point(s*.54,-.41),point(s*.7,-.11)],[size*.17,.0009])

def button(p,pos,size,base=gold,highlight=lemon):
    p.oval(base,pos,(size,size,.57*size),n=10,h=6)
    p.oval(highlight,add(pos,(-size*.23,size*.29,-.48*size)),(.46*size,.19*size,.12*size),(0,0,.4),n=8,h=5)

def gaze(model,captain):
    eye=model.joint("Eyes","Head",(0,.05 if captain else .008,0))
    for s in (-1,1):
        x,z=(.152,-.279) if captain else (.178,-.253)
        p=(x*s,.0,z)
        ang=(0,-s*.39,.018*s)
        eye.oval(coffee if captain else berry,add(p,(0,.004,.006)),(.056,.076,.027),ang)
        eye.oval(ink,p,(.051,.066,.032),ang)
        eye.oval("7b443e" if captain else "21759c",add(p,(.007*s,-.033,-.022)),(.032,.023,.013),ang,n=11,h=7)
        eye.oval(white,add(p,(-.012+.009*s,.026,-.028)),(.018,.021,.013),ang,n=10,h=6)
        eye.oval(foam,add(p,(.018+.009*s,-.017,-.032)),(.009,.009,.006),ang,n=8,h=5)

def limbs(model,captain):
    for suffix,s in (("L",-1),("R",1)):
        color=navy if captain else sea
        edge=gold if captain else surf
        hand=fur if captain else pink
        arm=model.joint("Arm"+suffix,"Body",(s*(.302 if captain else .26),.146,0))
        arm.lathe(color,O,[(-.29,.089,.092),(-.236,.106,.112),(-.06,.123,.119),
                    (.005,.121,.121),(.068,.095,.102),(.103,.051,.056),(.112,.014,.017)],16)
        if captain:
            arm.oval(gold,(s*.014,.067,0),(.125,.054,.145),(0,0,-s*.25),e=.8)
            arm.oval(lemon,(s*.018,.094,-.01),(.102,.035,.112),(0,0,-s*.25))
            for q in range(-2,3):
                arm.line(gold,[(s*(.13-.012*abs(q)),.056,q*.04),(s*(.132-.009*abs(q)),-.009,q*.04)],[.016,.009])
        else:
            arm.band(navy,(0,-.11,0),(.121,.048,.12))
            arm.oval(foam,(s*.115,-.106,0),(.014,.032,.057))
        elbow=model.joint("Elbow"+suffix,"Arm"+suffix,(0,-.244,0))
        elbow.oval(color,(0,-.081,0),(.104,.179,.104))
        elbow.band(edge,(0,-.16,0),(.109,.041,.108))
        if captain:
            elbow.band(gold,(0,-.083,0),(.108,.012,.109))
        else:
            elbow.band(navy,(0,-.19,0),(.113,.023,.11))
        elbow.oval(hand,(0,-.255,-.007),(.106,.123,.098),e=.86)
        elbow.oval(cinnamon if captain else rose,(-s*.05,-.24,-.08),(.054,.075,.05),(.26,0,s*.15))
        # Two-piece trousers, boots with distinct toes, rubber soles and heel.
        leg=model.joint("Leg"+suffix,"Body",(s*.136,-.218,0))
        leg.oval(indigo if captain else navy,(0,-.143,0),(.132,.252,.132),e=.88)
        leg.band(navy if captain else sea,(0,-.237,0),(.128,.051,.132))
        shin=model.joint("Knee"+suffix,"Leg"+suffix,(0,-.323,0))
        shin.oval(navy,(0,-.128,0),(.115,.227,.112))
        shin.band(coffee if captain else aqua,(0,-.226,0),(.13,.096,.128))
        shin.band(gold if captain else surf,(0,-.154,0),(.134,.032,.133))
        toe=coffee if captain else sea
        shin.oval(toe,(0,-.306,-.057),(.136,.082,.205),e=.78)
        shin.oval(night,(0,-.377,-.061),(.139,.031,.21),e=.66)
        if not captain:
            shin.oval(surf,(0,-.354,-.283),(.164,.028,.213),(-.065,0,0),e=.73)
            for s1 in (-1,1):
                shin.line(foam,[(s1*.055,-.33,-.176),(s1*.135,-.323,-.418)],[.022,.009])

def drinking_tube(model,at):
    p=model.joint("Straw","Head",at)
    for j in range(9):
        p.band(white if j%2==0 else tomato,(0,-.047-.092*j,0),(.025,.048,.025),n=12)
    p.band(gold,(0,-.836,0),(.034,.026,.034),n=12)
    p.band(navy,(0,-.865,0),(.024,.005,.024),n=12)

def captain():
    m=Model("Harbour captain")
    p=m.joint("Body",None,(0,.95,0))
    p.lathe(navy,O,[(-.33,.16,.13),(-.31,.27,.189),(-.236,.328,.258),
        (-.145,.355,.281),(-.04,.361,.28),(.11,.329,.218),(.19,.28,.19),
        (.249,.22,.15),(.28,.11,.08)],28)
    p.band(indigo,(0,-.206,0),(.35,.036,.275),n=28)
    p.band(gold,(0,-.245,0),(.338,.012,.267),n=28)
    for s in (-1,1):
        for j,y in enumerate((.049,-.039,-.126)):
            button(p,(s*.118,y,(-.235,-.266,-.267)[j]),.025)
        p.oval(indigo,(s*.129,.137,-.202),(.075,.176,.036),(0,s*.43,-s*.74),e=.68)
    p.band(tomato,(0,.25,0),(.306,.057,.257),n=28)
    p.band(orange,(0,.216,0),(.314,.041,.266),n=28)
    knot=m.joint("Tie","Body",(-.016,.18,-.249))
    knot.oval(tomato,(0,-.046,-.036),(.062,.134,.034),(.31,0,-.32),e=.73)
    knot.oval(orange,(.048,-.063,-.043),(.051,.128,.03),(.39,0,.57),e=.73)
    knot.oval("ff8544",O,(.074,.069,.056),e=.82)
    # Back-mounted life ring in alternating cream and vermilion.
    for i in range(8):
        p.arc(orange if i%2==0 else ivory,(0,-.025,.275),(.196,.196),.062,
              (i*PI/4-.008,(i+1)*PI/4+.008),8)
    p.arc("ffd88b",(0,-.025,.271),(.273,.273),.012,n=40)
    for i in range(4):
        t=i*PI/2+PI/8
        p.line(navy,[(cos(t)*.122,sin(t)*.122-.025,.29),(cos(t)*.142,sin(t)*.142-.025,.336),
            (cos(t)*.245,sin(t)*.245-.025,.334),(cos(t)*.278,sin(t)*.278-.025,.26)],.021)
    h=m.joint("Head","Body",(0,.497,-.005))
    h.oval(fur,O,(.401,.333,.33),n=28,h=16)
    h.oval(cinnamon,(0,-.068,-.101),(.389,.235,.234),n=22,h=14)
    for s in (-1,1):
        h.oval(fur,(s*.38,.015,0),(.066,.075,.057))
        h.oval(coffee,(s*.402,.019,-.034),(.035,.044,.024))
        h.oval(coffee,(s*.159,.138,-.255),(.092,.027,.039),(0,-s*.405,s*.19))
        h.oval("eb7950",(s*.257,-.055,-.23),(.085,.044,.03),(0,-s*.64,0))
        h.line(ivory,[(s*.196,-.109,-.353),(s*.209,-.175,-.383),(s*.215,-.251,-.408),
            (s*.212,-.312,-.426),(s*.194,-.369,-.439),(s*.179,-.383,-.441)],
            [.052,.047,.039,.028,.013,.002],12)
        h.oval(biscuit,(s*.115,-.091,-.346),(.164,.108,.103),(0,-s*.14,-s*.21),n=20,h=11)
        for j in range(3):
            h.oval("a95839",(s*(.116+.035*j),-.068-.017*(j%2),-.446+.013*j),(.009,.009,.008),n=8,h=5)
            h.line(ivory,[(s*.181,-.084-.018*j,-.403),(s*.307,-.047-.039*j,-.389),
                (s*(.394-.015*j),-.071-.055*j,-.364)],[.007,.006,.001],6)
    h.oval(coffee,(0,-.016,-.422),(.087,.055,.048),e=.77)
    h.oval("b87164",(-.022,.003,-.462),(.036,.012,.009))
    h.oval(coffee,(0,-.174,-.36),(.078,.04,.05))
    # Officer's white peaked cap with curved visor and enamel anchor badge.
    center=(0,.196,0)
    h.lathe(ivory,center,[(-.026,.344,.297),(.065,.377,.328,-.009),
             (.13,.44,.382,-.03),(.19,.446,.379,-.04),(.245,.39,.33,-.05),
             (.265,.22,.204,-.058),(.27,.015,.013,-.064)],32,(.04,0,.046))
    h.band(navy,(0,.23,-.011),(.396,.063,.349),(.04,0,.046),n=32)
    h.oval(night,(0,.182,-.226),(.386,.044,.254),(-.112,0,.046),n=28,h=9,e=.87)
    h.arc(gold,(0,.184,-.23),(.367,.237),.012,(0,PI),n=27,twist=-PI/2-.112)
    h.line(gold,[(-.324,.216,-.211),(-.238,.207,-.31),(0,.2,-.37),
                 (.233,.223,-.31),(.326,.241,-.213)],.013)
    h.oval(navy,(0,.327,-.399),(.113,.12,.028))
    h.arc(gold,(0,.327,-.42),(.108,.113),.011,n=28)
    anchor(h,(0,.328,-.431),.109,gold)
    gaze(m,True)
    limbs(m,True)
    drinking_tube(m,(0,-.18,-.412))
    m.export("captain.glb")

def coral():
    m=Model("Coral the reef explorer")
    p=m.joint("Body",None,(0,.95,0))
    p.lathe(sea,O,[(-.314,.14,.12),(-.273,.265,.164),(-.13,.263,.2),
                 (.03,.247,.195),(.16,.29,.184),(.224,.244,.134),(.25,.136,.136)],24)
    p.oval(surf,(0,.019,-.108),(.211,.224,.117),e=.9)
    p.band(navy,(0,-.164,0),(.285,.06,.221))
    p.oval(gold,(0,-.164,-.217),(.075,.054,.029),e=.57)
    p.oval(navy,(0,-.164,-.242),(.043,.028,.012),e=.64)
    p.band(navy,(0,.219,0),(.288,.055,.239))
    p.band(surf,(0,.245,0),(.283,.041,.242))
    for s in (-1,1):
        p.line(aqua,[(s*.152,-.17,-.16),(s*.157,-.025,-.191),(s*.178,.144,-.168),
                   (s*.19,.211,-.108),(s*.183,.231,.031),(s*.148,.072,.191)],.034,9)
        p.oval(gold,(s*.172,.058,-.199),(.043,.031,.017),e=.62)
        # Compressed air tanks, brass valves and a braided hose.
        p.oval(foam,(s*.103,.037,.24),(.098,.264,.098),e=.68)
        p.band(aqua,(s*.103,.059,.24),(.102,.063,.101))
        p.band(navy,(s*.103,-.147,.24),(.101,.033,.1))
        p.band(gold,(s*.103,.31,.24),(.046,.036,.047))
        p.line(navy,[(s*.107,.331,.24),(s*.221,.313,.229),(s*.25,.26,.12),
                (s*.213,.239,.01)],.022)
    p.oval(gold,(0,.073,-.217),(.073,.073,.023))
    p.oval(navy,(0,.073,-.238),(.058,.058,.013))
    p.line(white,[(-.022,.052,-.253),(.022,.106,-.253)],[.017,.002])
    p.line(orange,[(-.035,.035,-.253),(0,.073,-.253)],[.001,.016])
    tail=m.joint("Tail","Body",(0,-.218,.133))
    tail.line(rose,[(0,.0,0),(0,-.048,.183),(0,-.046,.37),(0,-.011,.531),
                    (0,.069,.704),(0,.11,.744)],[.116,.108,.086,.057,.024,.002],14)
    tail.oval(melon,(0,-.025,.433),(.046,.15,.314),(-.17,0,0),n=20,h=12)
    tail.oval(pink,(0,.056,.602),(.038,.085,.192),(-.46,0,0))
    h=m.joint("Head","Body",(0,.496,-.021))
    h.oval(pink,O,(.416,.328,.307),n=30,h=18,e=.93)
    h.oval("ffd4ad",(0,-.12,-.033),(.37,.191,.265),n=28,h=13)
    for side,s in (("L",-1),("R",1)):
        # Fronds radiate from the base, three per side with short lamellae.
        fr=m.joint("Gill"+side,"Head",(s*.336,.0,.037))
        for j,(reach,dy) in enumerate(((.225,.347),(.35,.082),(.267,-.186))):
            def f(t,d=0.):
                u=reach*t-dy*d
                v=dy*t+reach*d
                return (s*u,v+.031*sin(t*PI),.075*t*t+.012*j)
            fr.line([berry,berry,melon,melon,rose,rose],[f(t) for t in (0,.21,.56,.8,.955,1.04)],
                    [.05,.064,.06,.045,.03,.004],12)
            for k in (-1,1):
                for v in (.35,.57,.765):
                    fr.line([melon,melon,rose],[f(v),f(v+.079,k*.194),f(v+.159,k*.236)],
                            [.029,.024,.004],7)
        h.oval(melon,(s*.263,-.071,-.228),(.081,.036,.017),(0,-s*.53,0))
        for j in range(3):
            h.oval(white,(s*(.225+.024*j),-.067+.01*(j%2),-.263+.015*j),(.01,.009,.009),n=8,h=5)
        h.oval(berry,(s*.042,-.021,-.305),(.009,.013,.008),n=8,h=6)
    h.line(berry,[(-.087,-.081,-.292),(-.059,-.097,-.297),(-.027,-.094,-.302),
                (0,-.078,-.305),(.027,-.094,-.302),(.059,-.097,-.297),(.087,-.081,-.292)],.009,8)
    # Large raised diving goggles leave the eyes and smile uncovered.
    h.band(navy,(0,.169,.004),(.386,.044,.287),(.028,0,0),n=28)
    h.band(surf,(0,.171,.002),(.389,.012,.29),(.028,0,0),n=28)
    h.oval(navy,(0,.225,-.247),(.106,.044,.036))
    for s in (-1,1):
        c=(s*.151,.231,-.202)
        angle=(.44,-s*.32,.0)
        for col,dim,offset in [(navy,(.163,.126,.069),0),(gold,(.148,.116,.052),-.039),
                               (aqua,(.133,.102,.049),-.057),("30bed7",(.119,.086,.031),-.078)]:
            h.oval(col,add(c,rot((0,0,offset),angle)),dim,angle,n=22,h=10,e=.71)
        h.oval(foam,add(c,rot((-.035,.027,-.109),angle)),(.051,.012,.006),(.4,-s*.31,.79))
        h.oval(white,add(c,rot((.018,.049,-.105),angle)),(.016,.016,.009))
    gaze(m,False)
    limbs(m,False)
    drinking_tube(m,(0,-.091,-.31))
    m.export("coral.glb")

if __name__ == "__main__":
    captain()
    coral()
