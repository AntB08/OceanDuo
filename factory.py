"""Generate original Ocean Duo 1.4 toy courier, drinkware and sky sculptures."""
from helpers import Helper, Low
from models import *
import wave, random

violet="772fe3"
lilac="d982ff"
ice="76fcff"
jade="07c8c0"
cobalt="2450bb"
amber="ff9028"

def drone():
    obj=Helper("drone")
    p=obj.part()
    p.o(navy,(0,0,0),(.815,.445,.69),e=.54,n=18,h=10)
    p.o(orange,(-.11,.162,0),(.75,.351,.716),e=.57,n=16,h=8)
    p.o(ivory,(-.038,-.271,0),(.742,.172,.677),e=.65,n=16,h=6)
    p.o(ink,(.724,.071,0),(.181,.291,.629),e=.59,n=16,h=7)
    for s in (-1,1):
        p.o(ice,(.899,.094,s*.247),(.035,.141,.068),e=.77,n=9,h=6)
        p.o(white,(.914,.162,s*.245),(.024,.043,.033))
        p.o(amber,(-.748,.128,s*.374),(.143,.186,.202),e=.69)
        p.o(lemon,(-.88,.17,s*.36),(.055,.078,.147))
        p.o(navy,(0,.14,s*.71),(.315,.136,.026),e=.48)
        for k in (-1,0,1):
            p.o(ice,(k*.134,.14,s*.74),(.039,.084,.013),(0,0,-.32),e=.47)
        p.rod(navy,[(-.465,-.213,s*.331),(-.477,-.593,s*.47),(.509,-.593,s*.47),(.459,-.225,s*.336)],.057)
    p.o("ffcc55",(-.018,-.565,0),(.416,.176,.387),e=.36)
    p.o(tomato,(0,-.576,0),(.137,.192,.4),e=.38)
    p.band(navy,(-.213,.503,0),(.209,.066,.209))
    p.o(ice,(-.213,.586,0),(.139,.099,.139))
    for j,(sx,sz) in enumerate([(-1,1),(1,1),(-1,-1),(1,-1)]):
        x,z=sx*.937,sz*1.029
        p.rod(navy,[(sx*.334,.141,sz*.286),(x,.226,z)],[.144,.101])
        p.band(white,(x,.212,z),(.164,.139,.164),n=10)
        p.band(navy,(x,.296,z),(.174,.078,.174),n=10)
        p.arc(navy,(x,.396,z),(.724,.724),.049,n=24,twist=PI/2)
        p.arc(orange if sx<0 else ice,(x,.41,z),(.724,.724),.055,span=(.22,1.98),n=9,twist=PI/2)
        q=obj.part("Fan"+str(j))
        q.anchor=(x,.401,z)
        q.band(gold,O,(.105,.075,.105),n=10)
        for i in range(3):
            a=TAU*i/3
            q.o(indigo,(.338*cos(a),0,.338*sin(a)),(.324,.025,.089),(0,-a,.021),e=.71)
            q.o(foam,(.559*cos(a),.002,.559*sin(a)),(.068,.031,.083),(0,-a,.021),e=.67)
    obj.save()

def twinkle(p,pt,r,c):
    p.o(c,pt,(r,.23*r,.23*r),n=6,h=4)
    p.o(c,pt,(.2*r,r*1.36,.2*r),n=6,h=4)

def cups():
    obj=Helper("cups")
    p=obj.part()
    p.lathe([cobalt,aqua,"038fc5",jade,ice,gold,gold],O,[
        (-.75,.388,.388),(-.654,.558,.558),(-.415,.726,.726),(-.07,.845,.845),
        (.443,.882,.882),(.512,.887,.887),(.558,.845,.845)],32)
    p.band(gold,(0,-.734,0),(.53,.063,.53),n=28)
    p.band(navy,(0,.564,0),(.788,.008,.788),n=32)
    p.o(surf,(0,.56,0),(.753,.056,.753),n=24,h=8)
    p.arc(gold,(.819,.011,0),(.464,.405),.074,span=(-1.8,1.8),n=19)
    for i in range(9):
        x,z=polar(TAU*i/9)
        p.o(lemon,(x*.819,-.29,z*.819),(.079,.064,.082))
    r=obj.part("Saturn")
    r.arc(gold,O,(1.27,1.27),.066,n=48,twist=PI/2)
    r.arc(ivory,O,(1.388,1.388),.025,n=48,twist=PI/2)
    r.o(tomato,(-1.27,0,0),(.164,.164,.164))
    r.o(lemon,(0,0,1.27),(.089,.089,.089))

    q=obj.part("Galaxy")
    q.anchor=(3.25,0,0)
    q.lathe([navy,violet,"35167e","211358","4627a3",lilac],O,[
        (-.861,.722,.722),(-.677,.78,.78),(-.231,.785,.785),(.341,.797,.797),(.759,.796,.796),(.84,.757,.757)],28,square=.79)
    for y in [-.755,.769]:
        q.band(gold,(0,y,0),(.843,.058,.843),n=24)
    q.arc(violet,(.794,.04,0),(.5,.501),.136,span=(-1.75,1.75))
    q.arc(ice,(.811,.051,0),(.506,.504),.094,span=(-1.7,1.7))
    q.o(cobalt,(0,.829,0),(.761,.044,.761),n=24)
    for j in range(3):
        q.rod([lilac,ice,white][j],[(.84*cos(t),-.616+.113*i,.84*sin(t)) for i in range(13) for t in [i*.38+j*TAU/3]],.038)
    for j in range(17):
        x,z=polar(j*2.39)
        twinkle(q,(.84*x,sin(j*2.09)*.59,.84*z),.054+.024*(j%3),ivory if j%2 else ice)
    r=obj.part("Swirl")
    r.anchor=q.anchor
    for j in range(3):
        pts=[(.03*i*cos(t),.859+.015*sin(t),.03*i*sin(t)) for i in range(1,24) for t in [i*.231+TAU*j/3]]
        r.rod([white,lilac,ice][j],pts,[.06-i*.0023 for i in range(23)])
    r.o(white,(0,.927,0),(.146,.146,.146))

    c=obj.part("Infinity")
    c.anchor=(6.54,0,0)
    c.lathe([amber,gold,lemon,gold,amber,gold,lemon],O,[
        (-1.085,.673,.673),(-.946,.667,.667),(-.803,.286,.286),(-.591,.139,.139),
        (-.323,.111,.111),(-.218,.268,.268),(-.178,.303,.303)],28)
    c.lathe([gold,orange,tomato,"ae244c","5c2273",gold,lemon],O,[
        (-.236,.161,.161),(-.133,.466,.466),(.041,.616,.616),(.379,.782,.782),
        (.78,.837,.837),(.906,.921,.921),(.981,.892,.892)],30)
    c.o("2d1f6c",(0,.98,0),(.846,.019,.846),n=28)
    for s in (-1,1):
        c.arc(gold,(s*.783,.466,0),(.491,.391),.077,span=(-1.95,1.95) if s>0 else (PI-1.95,PI+1.95))
        c.arc(lemon,(s*.883,.516,0),(.246,.219),.039)
        c.o(ice,(s*1.255,.466,0),(.124,.156,.124))
        pts=[]
        for i in range(45):
            t=TAU*i/44
            x=.609*cos(t)
            y=.492+.218*sin(2*t)
            pts.append((x,y,s*m.sqrt((.788+.15*(y-.3))**2-x*x)))
        c.rod(lemon,pts,.065)
    c.o(ice,(0,-.464,0),(.22,.193,.22))
    r=obj.part("Crown")
    r.anchor=c.anchor
    r.o(lemon,(0,1.006,0),(.524,.105,.524),n=18)
    for i in range(9):
        x,z=polar(i*TAU/9)
        r.o(white if i%2 else ice,(.675*x,1.054,.675*z),(.06,.069,.061))
    obj.save()

def sky():
    obj=Helper("cosmic")
    p=obj.part()
    p.o("ffac2d",O,(5.25,5.25,5.25),n=20,h=12)
    p.o(lemon,O,(5.02,5.75,5.02),n=18,h=12)
    for j in range(3):
        p.arc([gold,ivory,orange][j],O,(8.1+2*j,8.1+2*j),.433-j*.078,n=48,twist=PI/2-.158+j*.29)
    for s in (-1,1):
        p.rod(ice,[(0,0,0),(0,9*s,0),(0,19*s,0)],[1.592,.898,.027],11)
        p.o(white,(s*8.15,0,0),(1.24,1.24,1.24))
    q=obj.part("Rift")
    q.anchor=(38,0,0)
    for r,col,w in [(11.5,violet,.962),(10.8,ice,.343),(13.1,lilac,.286)]:
        q.arc(col,O,(r,r),w,n=60)
    for i in range(24):
        x,y=polar(i*TAU/24)
        q.rod(gold if i%2==0 else foam,[(9.93*x,9.93*y,0),(x*(7.95 if i%2==0 else 9.15),y*(7.95 if i%2==0 else 9.15),0)],[.451 if i%2==0 else .282,.177])
        if i%4==0:
            q.o(lemon,(13.1*x,13.1*y,0),(.838,.838,.838))
    q.rod(ice,[(-1.833,0,0),(6,0,0),(7.7,0,0)],[.574,.472,.018])
    q.rod(lemon,[(0,1.7,0),(0,-5,0),(0,-6,0)],[.639,.539,.012])
    q.o(white,O,(1.27,1.27,1.27))
    r=obj.part("Maw")
    r.anchor=(76,0,0)
    r.o(ink,O,(14.35,12.148,6.851),n=24,h=15)
    r.o("a32672",(0,-1.11,4.031),(13.807,10.392,4.104),n=20,h=12)
    r.o("200e44",(0,-1.37,5.277),(13.108,9.748,3.719),n=20,h=14)
    r.o(melon,(0,-7.3,7.44),(6.353,2.52,1.85),n=16,h=8)
    for s in (-1,1):
        r.o(white,(s*6.394,9.994,3.633),(4.247,5.849,3.201),(0,0,-s*.309),n=16,h=11)
        r.o(night,(s*5.766,9.146,6.162),(2.348,3.334,1.683))
        r.o(foam,(s*5.57-.695,10.469,7.578),(.975,1.055,.588))
        for i in range(3):
            r.rod(ivory,[(s*(2.03+3.356*i),7.181-i*.848,7.1),(s*(2.02+3.339*i),5.725-i*.795,7.593),
                         (s*(1.9+3.1*i),3.36-i*1.04,8.776)],[1.85,1.683,.165],10)
        for i in range(3):
            r.o([ice,lilac,gold][i],(s*(16.12+2.6*i),7.65-4.698*i,0),(1.253,.994,1.152))
    obj.save()

def sound(name,seconds,make):
    rng=random.Random(741)
    count=int(seconds*24000)
    samples=bytearray()
    bass=0.
    for i in range(count):
        t=i/24000
        x=rng.uniform(-1,1)
        bass+=.062*(x-bass)
        sample=make(t,x,bass)
        samples.extend(struct.pack("<h",int(m.tanh(sample)*30000)))
    with wave.open(str(OUT/(name+".wav")),"wb") as w:
        w.setparams((1,2,24000,0,"NONE","not compressed"))
        w.writeframes(samples)

def splash(t,noise,bass):
    kick=sin(TAU*(44*t+4.9*(1-m.exp(-20*t))))*1.55*m.exp(-7.3*t)
    pop=noise*.38*m.exp(-37*t)+bass*3.1*m.exp(-4.75*t)
    note=0.
    for j,f in enumerate((523.25,783.99,1046.5,1318.51)):
        s=t-.137-.049*j
        if s>0:
            note+=(sin(TAU*f*s)+.21*sin(TAU*f*2.013*s))*.147*m.exp(-6.51*s)*min(1,s*200)
    return (kick+pop+note)*min(1,t*710)*min(1,(1.45-t)*14)

def whirr(t,x,b):
    carrier=TAU*107*t+.431*sin(TAU*2*t)
    return .245*(sin(carrier)+.35*sin(2*carrier)+.27*sin(TAU*109*t))*(.81+.185*sin(TAU*19*t))+.079*b

if __name__=="__main__":
    drone()
    cups()
    sky()
    sound("arrival",1.45,splash)
    sound("hover",1.,whirr)
