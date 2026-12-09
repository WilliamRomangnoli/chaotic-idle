"""Server-side projectile and zone geometry, matching training parameters."""
import math
from attack_execution import kind, execution

def clamp(x,lo,hi): return max(lo,min(hi,x))
def segment_distance(a,b):
    dx,dy=b[0]-a[0],b[1]-a[1]
    u=clamp(-(a[0]*dx+a[1]*dy)/(dx*dx+dy*dy),0,1) if dx*dx+dy*dy else 0
    return math.hypot(a[0]+u*dx,a[1]+u*dy)
ROCK_COUNT = 5
ROCK_FIRST = .20
ROCK_INTERVAL = .1125
ROCK_SPACING = 70.0
ROCK_LINE_HALF_WIDTH = 18.0

def rock_contains(x,y,fx,fy,pulse,tx,ty):
    dx,dy=tx-x,ty-y
    forward=dx*fx+dy*fy
    lateral=abs(-dx*fy+dy*fx)
    return pulse*ROCK_SPACING <= forward <= (pulse+1)*ROCK_SPACING and lateral <= ROCK_LINE_HALF_WIDTH

def rock_segment(x,y,fx,fy,pulse,a,b):
    # Clip the swept segment against the four half planes of the band.
    def margins(p):
        dx,dy=p[0]-x,p[1]-y
        f,l=dx*fx+dy*fy,-dx*fy+dy*fx
        return (f-pulse*ROCK_SPACING,(pulse+1)*ROCK_SPACING-f,ROCK_LINE_HALF_WIDTH-l,ROCK_LINE_HALF_WIDTH+l)
    lo,hi=0.,1.
    for m,n in zip(margins(a),margins(b)):
        if m<0 and n<0: return False
        if m<0: lo=max(lo,-m/(n-m))
        elif n<0: hi=min(hi,m/(m-n))
    return lo<=hi

def vine_contains(x,y,fx,fy,d,tx,ty):
    dx,dy=tx-x-fx*d,ty-y-fy*d
    return abs(dx*fx+dy*fy)<=22.5 and abs(dx*fy-dy*fx)<=90

def projectile_delay(k): return execution(k).get("projectile_delay", .25)

def projectile_position(a,age,target):
    i,k,x,y,fx,fy,start,bonus,distance=a
    d=clamp((age-projectile_delay(k))*execution(k).get("speed",525 if kind(k)=="projectile" else 240),0,execution(k).get("projectile_range",350 if kind(k)=="projectile" else 420))
    if kind(k)!="projectile":
        angle=math.atan2(fy,fx); desired=math.atan2(target['y']-y,target['x']-x)
        angle+=clamp(math.atan2(math.sin(desired-angle),math.cos(desired-angle)),-math.pi/3,math.pi/3)*min(1,d/160)
        fx,fy=math.cos(angle),math.sin(angle)
    return x+fx*(30+d),y+fy*(30+d)

def blocked(a, hits, patterns, players, now, dt):
    i,k,*_=a
    if now-a[6]<projectile_delay(k): return False
    target=players[1-i]; prev=projectile_position(a,max(projectile_delay(k),now-a[6]-dt),target); cur=projectile_position(a,now-a[6],target)
    for b in hits:
        j,c,x,y,fx,fy,start,_,d=b; age=now-start
        if j==i: continue
        if kind(c)=="barrier" and .35<=age<2.35:
            # Small swept steps prevent tunneling through the barrier.
            for n in range(9):
                u=n/8
                if vine_contains(x,y,fx,fy,d,prev[0]+u*(cur[0]-prev[0]),prev[1]+u*(cur[1]-prev[1])): return True
        if kind(k)=="projectile": continue
        if kind(c)=="projectile" and projectile_delay(c)<=age<=projectile_delay(c)+execution(c).get("projectile_range",350)/execution(c).get("speed",525)+dt:
            p0=projectile_position(b,age-dt,players[i]); p1=projectile_position(b,age,players[i])
            if segment_distance((p0[0]-prev[0],p0[1]-prev[1]),(p1[0]-cur[0],p1[1]-cur[1]))<=50: return True
        if kind(c)=="split" and .15<=age<=.8+dt:
            for sign in (-1,1):
                def pos(t):
                    u=clamp((t-.15)/.65,0,1); side=sign*min(65,d*65/220)*math.sin(math.pi*u)
                    return x+fx*d*u-fy*side,y+fy*d*u+fx*side
                p0,p1=pos(age-dt),pos(age)
                if segment_distance((p0[0]-prev[0],p0[1]-prev[1]),(p1[0]-cur[0],p1[1]-cur[1]))<=50: return True
    if kind(k)!="projectile":
        for j,c,x,y,fx,fy,start,remaining,_ in patterns:
            if j==i: continue
            age=now-start
            for n in remaining:
                if kind(c)=="wave":
                    if not age-dt<=ROCK_FIRST+n*ROCK_INTERVAL<=age: continue
                    if rock_segment(x,y,fx,fy,n,prev,cur): return True
                    continue
                else:
                    if not .25<=age<=.25+240/330+dt: continue
                    angle=math.atan2(fy,fx)+math.radians(-30+n*10)
                    def pos(t):
                        d=30+clamp((t-.25)*330,0,240)
                        return x+math.cos(angle)*d,y+math.sin(angle)*d
                    p0,p1=pos(age-dt),pos(age)
                if segment_distance((p0[0]-prev[0],p0[1]-prev[1]),(p1[0]-cur[0],p1[1]-cur[1]))<=50: return True
    return False


def wall_blocks(walls, now, a, b, escape=False):
    for x,y,fx,fy,start in walls:
        for j in range(ROCK_COUNT):
            age=now-start-ROCK_FIRST-j*ROCK_INTERVAL
            if not 0 <= age < 15: continue
            if escape and rock_contains(x,y,fx,fy,j,*a): continue
            if rock_segment(x,y,fx,fy,j,a,b): return True
    return False


def projectile_clashes(hits, players, now, dt):
    """One opposing pair per projectile; swept relative motion during common flight."""
    pairs=[]; used=set()
    for i,a in enumerate(hits):
        if i in used or kind(a[1]) != 'projectile': continue
        for j in range(i+1,len(hits)):
            b=hits[j]
            if j in used or a[0]==b[0] or kind(b[1])!='projectile': continue
            def end(v):
                e=execution(v[1]); return v[6]+projectile_delay(v[1])+e.get('projectile_range',350)/e.get('speed',525)
            lo=max(now-dt,a[6]+projectile_delay(a[1]),b[6]+projectile_delay(b[1])); hi=min(now,end(a),end(b))
            if hi<lo: continue
            a0,a1=[projectile_position(a,t-a[6],players[1-a[0]]) for t in (lo,hi)]
            b0,b1=[projectile_position(b,t-b[6],players[1-b[0]]) for t in (lo,hi)]
            r0=(a0[0]-b0[0],a0[1]-b0[1]); r1=(a1[0]-b1[0],a1[1]-b1[1])
            if segment_distance(r0,r1)>50: continue
            dx,dy=r1[0]-r0[0],r1[1]-r0[1]; den=dx*dx+dy*dy
            u=clamp(-(r0[0]*dx+r0[1]*dy)/den,0,1) if den else 0
            pos=tuple((a0[k]+b0[k]+u*(a1[k]+b1[k]-a0[k]-b0[k]))/2 for k in (0,1))
            pairs.append((a,b,pos)); used.update((i,j)); break
    return pairs
