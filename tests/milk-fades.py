# =============================================================================
# Does milk.frag read every state in between? A control that fades from one state
# into another passes through mixtures of the codes the shell paints (theme/Theme.qml),
# and a mixture that means something else is a flash. This paints such fades in
# eight bits as the shell does, 49 steps each, runs them through the real shader and
# looks for pixels that leave the range between their first and their last frame.
#   nix build .#checks.x86_64-linux.milk-fades -L
# Software rendering (llvmpipe): no graphics card, no compositor. It sees neither
# damage, nor the first and last frame of a layer, nor HDR.
#   milk-fades.py <directory of libEGL.so.1> <milk.frag> [profile.frag]
# Codes here and in Theme.qml have to agree.
# =============================================================================
import ctypes as C, numpy as np, sys, itertools
e=C.CDLL(sys.argv[1]+"/libEGL.so.1"); V=C.c_void_p
e.eglGetPlatformDisplay.restype=V; e.eglGetPlatformDisplay.argtypes=[C.c_uint,V,V]; e.eglCreateContext.restype=V; e.eglCreateContext.argtypes=[V]*4; e.eglMakeCurrent.argtypes=[V]*4; e.eglInitialize.argtypes=[V]*3; e.eglGetProcAddress.restype=V
d=e.eglGetPlatformDisplay(0x31DD,None,None); e.eglInitialize(d,None,None); e.eglBindAPI(0x30A0); a=(C.c_int*5)(0x3098,3,0x30FB,2,0x3038); c=e.eglCreateContext(d,None,None,C.cast(a,V)); assert e.eglMakeCurrent(d,None,None,c)
I,U,F=C.c_int,C.c_uint,C.c_float
def G(n,res,*arg): return C.CFUNCTYPE(res,*arg)(e.eglGetProcAddress(n.encode()))
assert b"llvmpipe" in G("glGetString",C.c_char_p,U)(0x1F01)
mk=G("glCreateShader",U,U); src=G("glShaderSource",None,U,I,V,V); comp=G("glCompileShader",None,U); iv=G("glGetShaderiv",None,U,U,V); lg=G("glGetShaderInfoLog",None,U,I,V,V); prg=G("glCreateProgram",U); att=G("glAttachShader",None,U,U); link=G("glLinkProgram",None,U); piv=G("glGetProgramiv",None,U,U,V); use=G("glUseProgram",None,U); loc=G("glGetUniformLocation",I,U,C.c_char_p)
u1i=G("glUniform1i",None,I,I); u1=G("glUniform1f",None,I,F); u2=G("glUniform2f",None,I,F,F); u4=G("glUniform4f",None,I,F,F,F,F); gen=G("glGenTextures",None,I,V); bt=G("glBindTexture",None,U,U); act=G("glActiveTexture",None,U); ti=G("glTexImage2D",None,U,I,I,I,I,I,U,U,V); tp=G("glTexParameteri",None,U,U,I); mip=G("glGenerateMipmap",None,U)
gf=G("glGenFramebuffers",None,I,V); bf=G("glBindFramebuffer",None,U,U); ft=G("glFramebufferTexture2D",None,U,U,U,U,I); vp=G("glViewport",None,I,I,I,I); da=G("glDrawArrays",None,U,I,I); rp=G("glReadPixels",None,I,I,I,I,U,U,V); err=G("glGetError",U); db=G("glDrawBuffers",None,I,V)
VERT="""#version 300 es
out vec2 v_texcoord;
flat out highp float faded; flat out highp vec4 way;
void main(){ vec2 p=vec2(gl_VertexID&1,gl_VertexID>>1); v_texcoord=p; gl_Position=vec4(p*2.0-1.0,0.0,1.0);
faded=1.0; way=vec4(1.0,1.0,1.0,0.0);
}"""
def sh(kind,text):
    s=mk(kind); b=C.c_char_p(text.encode()); src(s,1,C.byref(b),None); comp(s); k=I(); iv(s,0x8B81,C.byref(k))
    if not k.value: t=C.create_string_buffer(4000); lg(s,4000,None,t); sys.exit(t.value.decode())
    return s
def program(frag,film=False):
    f=lambda t:t.replace("#version 300 es","#version 300 es\n#define FILM 1",1) if film else t
    p=prg(); att(p,sh(0x8B31,f(VERT))); att(p,sh(0x8B30,f(frag))); link(p); k=I(); piv(p,0x8B82,C.byref(k)); assert k.value; return p
def tex(px,mips=False,near=False,fl=False):
    h,w=px.shape[:2]; t=U(); gen(1,C.byref(t)); bt(0x0DE1,t); px=np.ascontiguousarray(px)
    ti(0x0DE1,0,0x881A if fl else 0x8058,w,h,0,0x1908,0x1406 if fl else 0x1401,px.ctypes.data_as(V) if px is not None else None)
    if mips: mip(0x0DE1)
    tp(0x0DE1,0x2801,0x2703 if mips else 0x2600 if near else 0x2601); tp(0x0DE1,0x2800,0x2600 if near else 0x2601); tp(0x0DE1,0x2802,0x812F); tp(0x0DE1,0x2803,0x812F); return t.value
def b8(x): return np.rint(np.clip(x,0,1)*255).astype(np.uint8)
def target(w,h): t=tex(np.zeros((h,w,4),np.uint8)); f=U(); gf(1,C.byref(f)); bf(0x8D40,f); ft(0x8D40,0x8CE0,0x0DE1,t,0); return f.value,t
# The same program that reads GlassRegion.qml in the plugin. Two areas
# have the same mean light, with fine detail in the first switch only.
def profiles():
    p=program(open(sys.argv[3]).read())
    t=tex(np.zeros((39,64,4),np.float32),fl=True)
    f=U(); gf(1,C.byref(f)); bf(0x8D40,f); ft(0x8D40,0x8CE0,0x0DE1,t,0)
    def read_profile(scale,sheet=True,marked=True,areas=None):
        w,h=round(640*scale),round(480*scale)
        y,x=(np.mgrid[:h,:w]+.5)/scale
        px=np.ones((h,w,4))
        # As in GlassRegion: key, coarse x/y and width, fine x/y and height
        if areas is not None:
            px[(y>=5)&(y<8)&(x<3),:3]=[.5,1,len(areas)/255]
            for i,(left,top,width,height,radius,role) in enumerate(areas):
                col=(x>=8+4*i)&(x<12+4*i)
                for j,(value,extra) in enumerate([(1024+left,radius/128),(1024+top,role/255),(width,0),(height,0)]):
                    px[col&(y>=2*j)&(y<2*j+2),:3]=[int(value//32)/255,value%32/32,extra]
        elif marked:
            px[(y>=5)&(y<8)&(x<3),:3]=[0,1,1]
            px[(x>=5)&(x<8)&(y<3),:3]=[4/255,2/255,444/765]
            px[(x>=5)&(x<8)&(y>=5)&(y<8),:3]=[0,0,164/255]
        wall=np.ones((h,w,4))
        wall[:,:,:3]=[.8,.85,.9]
        if areas is not None:
            wall[y<200,:3]=[.26,.24,.39]
        noise=(y>208)&(y<292)&(x>64)&(x<280)
        wall[noise,:3]=np.random.default_rng(42).random((noise.sum(),1))
        # A band of alternating colours beside a flat area of the same size.
        if areas is not None:
            bars=(y>318)&(y<402)&(x>110)&(x<310)
            wall[bars,:3]=np.where((x[bars,None]%16)<8,[.8,.46,.17],[.09,.18,.33])
        use(p); vp(0,0,64,39)
        for i,(name,source) in enumerate([(b'drawnTex',px),(b'wallTex',wall)]):
            act(0x84C0+i); tex(b8(source),True); u1i(loc(p,name),i)
        for name,value in [('scale',scale),('sheet',sheet),('white',0.),('fade',1.)]:
            u1(loc(p,name.encode()),float(value))
        da(5,0,4)
        result=np.empty((39,64,4),np.float32)
        rp(0,0,64,39,0x1908,0x1406,result.ctypes.data_as(V))
        assert not err() and np.isfinite(result).all()
        return result if areas is not None else result[:2,:5]
    for scale in [1.,1.25,2.]:
        boxes,style=read_profile(scale)
        assert np.allclose(boxes[0]/scale,[64,32,444,164],atol=1)
        assert np.allclose(boxes[4]/scale,[292,304,216,84],atol=1)
        assert style[0,1]>.95 and style[0,2]<.05,style
        assert style[1,0]>2. and style[2,0]==0.,style
        assert not read_profile(scale,marked=False).any()
        island=read_profile(scale,False)
        assert not island[:,1:].any() and island[1,0,3]==0.
        # A partial slider above a chart, a gauge, and a nested active tab.
        areas=[(64,32,151.5,56,28,0),(64,32,444,56,28,0),(64,208,216,84,11,3),
               (292,208,216,220,15,4),(54,318,44,44,22,0)]
        table=read_profile(scale,areas=areas)
        assert np.allclose(table[0,1:6]/scale,np.array(areas)[:,:4],atol=.4)
        assert np.allclose(table[2,1,:3],[.26,.24,.39],atol=.01)
        assert abs(table[2,1,3]/scale-28)<.4
        assert list(table[3+4,10,:2])==[1,2] and table[3+4,32,0]==2
        assert table[1,3,0]>2 and table[1,4,0]>=5.59
        bar=read_profile(scale,False,areas=areas)
        assert bar[1,5,1]>.93 and not bar[1,1:,3].any()
        keys=read_profile(scale,areas=[(65,210,48,48,10,6),(40,110,550,300,0,6)])
        assert np.all(keys[1,1:3,0]>=4.19) and keys[1,1,1]>=.73
        assert list(keys[3+17,9,:2])==[1,2]
        assert bar[1,3,0]>2 and bar[1,4,0]>=5.59
        # Both left-aligned text and centred captions can compete with
        # repeated edges. Preserve detail in the adjacent quiet control.
        for role in [2,5]:
            labels=read_profile(scale,areas=[(110,318,200,84,12,role),(330,318,200,84,12,role)])
            assert labels[1,1,0]>3 and labels[1,2,0]==0,labels[1,1:3]
        assert not read_profile(scale,marked=False).any()
    print("Wallpaper profiles passed",flush=True)

if len(sys.argv)>3:
    profiles()

W,H,TOP=128,352,128; SC=1.25   # (a sheet fades out over its last 188 px: only the first 128 rows are judged)
class Milk:
    def __init__(s,path):
        t=open(path).read(); s.p=program(t); s.f=program(t,True); s.out=target(W,H); s.q=target(W//4,H//4); s.far=target(W//16,H//16)
        y,x=np.mgrid[0:256,0:256]/255.; wall=np.stack([.25+.6*y,.55+.3*np.sin(9*x)*y,.95-.5*y,1+0*x],2); s.wall=tex(b8(wall),True)
        s.li={0:tex(np.array([[[.5,.1,.8,1],[.45,.6,.75,1],[.5,.5,.35,.85],[.35,.7,.95,1],[.8,.8,.5,1]]],np.float32),near=True,fl=True)}
        s.mid=tex(np.zeros((8,8,4),np.float32),fl=True)
        s.tone={0:[tex(b8(np.full((2,2,4),v))) for v in ([.16,.33,.50,.4],[.22,.40,.57,.4])],1:[tex(b8(np.full((2,2,4),v))) for v in ([.80,.87,.93,.4],[.87,.92,.96,.4])]}
    def draw(s,paint,light,sheet):
        dr=tex(paint)
        def run(p,to,w,h,b,**u):
            use(p); bf(0x8D40,to); vp(0,0,w,h)
            for i,(n,t) in enumerate(b.items()): act(0x84C0+i); bt(0x0DE1,t); u1i(loc(p,n.encode()),i)
            for n,v in u.items():
                l=loc(p,n.encode())
                (u1i if isinstance(v,int) else u1 if isinstance(v,float) else u2 if len(v)==2 else u4)(l,*(v if isinstance(v,tuple) else (v,)))
            da(5,0,4)
        run(s.f,s.q[0],W//4,H//4,dict(tex=dr),mode=0,white=0.,texel=(1/W,1/H),uvOffset=(0.,0.),uvScale=(1.,1.))
        run(s.f,s.far[0],W//16,H//16,dict(tex=s.q[1]),mode=1,white=0.,texel=(4/W,4/H),uvOffset=(0.,0.),uvScale=(1.,1.))
        run(s.p,s.out[0],W,H,dict(drawnTex=dr,wallTex=s.wall,paneTex=s.tone[light][0],chipTex=s.tone[light][1],lightTex=s.li[0],filmTex=s.q[1],farTex=s.far[1],middleTex=s.mid),
            sheet=float(sheet),white=0.,sizePx=(float(W),float(H)),origin=(0.,0.),frame=(float(W),float(H)),scale=SC,light=float(light))
        o=np.zeros((H,W,4),np.uint8); rp(0,0,W,H,0x1908,0x1401,o.ctypes.data_as(V)); k=err(); assert not k,hex(k); C.CFUNCTYPE(None,I,V)(e.eglGetProcAddress(b"glDeleteTextures"))(1,C.byref(U(dr))); return o.astype(int)
Y,X=np.mgrid[0:H,0:W]+.5
def box(x0,y0,x1,y1,r):
    qx=np.abs(X-(x0+x1)/2)-(x1-x0)/2+r; qy=np.abs(Y-(y0+y1)/2)-(y1-y0)/2+r; return np.clip(.5-(np.hypot(np.maximum(qx,0),np.maximum(qy,0))+np.minimum(np.maximum(qx,qy),0)-r),0,1)
CARD=box(14.3,14.3,113.6,113.6,22); GL=np.maximum.reduce([np.clip(.5+9.3-np.hypot(X-42,Y-46),0,1),box(66.3,30.2,69.6,62.4,.5),box(78.2,30.6,79.9,62.1,.2),box(78.2,44.1,96.7,46.0,.2),box(34.6,80.3,92.2,82.1,.2),box(34.2,92.4,58.7,97.9,1)])
def paint(*layers):
    d=np.zeros((H,W,4)); d[...,3]=np.rint(.30*255)/255
    for m,(col,al) in layers:
        a=(m*al)[...,None]; s=np.concatenate([np.array(col,float)*a,a],2); d=np.rint((s+d*(1-a))*255)/255
    return b8(d)
K=(0,0,0); CH=(K,.2857); OVER=(K,.177); T=lambda c,s=1.:(c,.9*s); wh=(1,1,1); yl=(1,.86,.45); rd=(1,.45,.42)
def dyed(c): return (tuple(.2593*max(v,.26) for v in c),.7714)
mix=lambda a,b,t:(tuple(p+(q-p)*t for p,q in zip(a[0],b[0])),a[1]+(b[1]-a[1])*t); at=lambda a,t:(a[0],a[1]*t)
kinds=dict(white=T(wh),quiet=T(wh,.6),trace=T(wh,.2),yellow=T(yl),red=T(rd))
cases={}
for n,g in kinds.items():
    cases[f"hover over pane, {n} type"]=lambda t,g=g:[(CARD,at(CH,t)),(GL,g)]
    cases[f"hover over chip, {n} type"]=lambda t,g=g:[(CARD,CH),(CARD,at(CH,t)),(GL,g)]
    cases[f"{n} type fades in on two chips"]=lambda t,g=g:[(CARD,CH),(CARD,CH),(GL,at(g,t))]
    cases[f"{n} type fades in on pane"]=lambda t,g=g:[(GL,at(g,t))]
    cases[f"{n} type fades in on chip"]=lambda t,g=g:[(CARD,CH),(GL,at(g,t))]
NEW={f"hover over {n} dye":(lambda t,q=q:[(CARD,dyed(q)),(CARD,at(OVER,t)),(GL,T(wh))]) for n,q in dict(yellow=yl,red=rd).items()}
NEW|={f"{n} fades in on pane":(lambda t,g=g:[(GL,at((g,.9),t))]) for n,g in dict(figure=(1,0,0),headline=(0,1,0),loud=(1,.7,0),lean=(1,.2,0)).items()}
NEW|={f"white type fades in on {n} dye":(lambda t,q=q:[(CARD,dyed(q)),(GL,at(T(wh),t))]) for n,q in dict(yellow=yl,red=rd).items()}
NEW|={f"{n} dye fades in on pane":(lambda t,q=q:[(CARD,at(dyed(q),t)),(GL,at(T(wh),t))]) for n,q in dict(yellow=yl,red=rd).items()}
# windows: a dye with a channel that is 0 (what is on, a color that says something, not tinted)
WIN={n:(tuple(.2593*v for v in c),.7714) for n,c in dict(on=(0,.36,1),says=(1,.62,0),open=(1,0,0)).items()}
for n,w in WIN.items():
    NEW|={f"chip turns window ({n})":lambda t,w=w:[(CARD,mix(CH,w,t)),(GL,T(wh))],
          f"hover over window ({n})":lambda t,w=w:[(CARD,w),(CARD,at(OVER,t)),(GL,T(wh))],
          f"window ({n}) fades in on pane":lambda t,w=w:[(CARD,at(w,t)),(GL,at(T(wh),t))],
          f"window ({n}) fades in on chip":lambda t,w=w:[(CARD,CH),(CARD,at(w,t)),(GL,T(wh))],
          f"type fades in on window ({n})":lambda t,w=w:[(CARD,w),(GL,at(T(wh),t))]}
# (a button in the bar under the pointer: the chip there takes its color, and the type that has it already keeps it)
NEW |= {f"hover turns {n} under its type":(lambda t,q=q:[(CARD,mix(OVER,dyed(q),t)),(GL,T(q))]) for n,q in dict(yellow=yl,red=rd).items()}
NEW |= {f"{n} dye comes under its type":(lambda t,q=q:[(CARD,at(dyed(q),t)),(GL,T(q))]) for n,q in dict(yellow=yl,red=rd).items()}
# (a dye that rises under a label turning dark is brighter in between, by itself: about 47, on a red window 59)
MOST = 62
m, failed, cases = Milk(sys.argv[2]), 0, cases | NEW
for light, sheet in itertools.product((0, 1), (0, 1)):
    worst = (0, "")
    for name, layers in cases.items():
        seen = np.stack([m.draw(paint(*layers(i / 48)), light, sheet)[:TOP, :, :3] for i in range(49)])
        over = np.maximum(seen - np.maximum(seen[0], seen[-1]), np.minimum(seen[0], seen[-1]) - seen).max(3)
        most = int(over.max())
        worst = max(worst, (most, name))
        if most > MOST:
            failed += 1
            print(f"FLASH {'light' if light else 'dark'} {'sheet' if sheet else 'island'}: {name}, by {most} at step {int(over.max((1, 2)).argmax())} of 48")
    print(f"{'light' if light else 'dark'} {'sheet' if sheet else 'island'}: {len(cases)} fades, at most {worst[0]} outside ({worst[1]})", flush=True)
# ---- ink on a dye: whatever it is painted in, at its edge there is nothing but the glass, the ink and what lies
# between the two. Any other color there is a fringe
def hued(h, start, span):   # as in Theme.qml: the channel between the highest and the lowest says the hue
    c = np.array([max(0, min(1, abs((h * 6 - o) % 6 - 3) - 1)) for o in (0, 2, 4)]); low, high = c.argmin(), c.argmax()
    return tuple(0. if i == low else 1. if i == high else start + span * float(v) for i, v in enumerate(c))
HUES = [i / 12 + .02 for i in range(12)]
GLASS = {f"on {h:.2f}": tuple(.2593 * v for v in hued(h, .14, .32)) for h in HUES} | {f"says {h:.2f}": tuple(.2593 * v for v in hued(h, .56, .44)) for h in HUES}
GLASS = {n: (c, .7714) for n, c in GLASS.items()} | dict(open=((.2593, 0, 0), .7714), yellow=dyed(yl), red=dyed(rd), gray=((.218, .238, .2593), .7714))
INKS = dict(white=wh, figure=(1, 0, 0), headline=(0, 1, 0)) | {f"loud {h:.2f}": hued(h, .56, .44) for h in HUES[::2]} | {f"lean {h:.2f}": hued(h, .14, .32) for h in HUES[1::4]} | dict(yellow=yl, blue=(.14, .6, 1))
# The wallpaper can vary across the sign. Check its edge in both schemes.
FRINGE = (54, 60)
for light, sheet in itertools.product((0, 1), (0, 1)):
    worst = (0, "")
    for (n, g), under in itertools.product(GLASS.items(), (0, 1)):
        ground = [(CARD, CH)] * under + [(CARD, g)]
        bare = m.draw(paint(*ground), light, sheet)[:TOP, :, :3].astype(float)
        for ink, q in INKS.items():
            seen = m.draw(paint(*ground, (GL, T(q))), light, sheet)[:TOP, :, :3].astype(float)
            full = np.median(seen[GL[:TOP] > .999], 0)
            way = full - bare
            t = np.clip(((seen - bare) * way).sum(2) / np.maximum((way * way).sum(2), 1), 0, 1)[..., None]
            off = np.abs(seen - bare - t * way).max(2) * (box(20, 20, 108, 108, 16)[:TOP] > .99)
            most = int(off.max())
            worst = max(worst, (most, f"{ink} on {n}"))
            if most > FRINGE[light]:
                failed += 1
                if failed < 40: print(f"FRINGE {'light' if light else 'dark'} {'sheet' if sheet else 'island'}: {ink} on {n}{', on a chip' if under else ''}, off by {most} at {np.unravel_index(off.argmax(), off.shape)}, {int((off > FRINGE[light]).sum())} px")
    print(f"{'light' if light else 'dark'} {'sheet' if sheet else 'island'}: {len(GLASS) * 2 * len(INKS)} inks on glass, at most {worst[0]} beside it ({worst[1]})", flush=True)

# ---- a solid sign: in its middle no edge is near enough to say what it stands on, and it must not show. A step from
# one pixel to the next there is a box in the sign
JUMP = 9
SIGN = box(30, 30, 98, 98, 10)
inner = SIGN[:TOP] * 0
inner[34:94, 34:94] = 1
for light, sheet in itertools.product((0, 1), (0, 1)):
    worst = (0, "")
    for (n, ground), (ink, q) in itertools.product(dict(pane=[], chip=[(CARD, CH)], two=[(CARD, CH), (CARD, CH)], half=[(CARD, CH), (CARD, (CH[0], .177))]).items(), INKS.items()):
        seen = m.draw(paint(*ground, (SIGN, T(q))), light, sheet)[:TOP, :, :3].astype(float)
        both = max(float((np.abs(np.diff(seen, axis=k)).max(2) * (inner[1:] if k == 0 else inner[:, 1:])).max()) for k in (0, 1))
        worst = max(worst, (both, f"{ink} on {n}"))
        if both > JUMP: failed += 1; print(f"BOX {'light' if light else 'dark'} {'sheet' if sheet else 'island'}: {ink} on {n}, a step of {both:.0f}")
    print(f"{'light' if light else 'dark'} {'sheet' if sheet else 'island'}: solid signs, a step of at most {worst[0]:.0f} ({worst[1]})", flush=True)

# ---- a sign engraved in a window (Theme.qml, etched) is a whole chip on it, the pointer's own (hoverOn()) a part of
# one: the sign has to show with the pointer and without, and the glass around it stays as it is
CUT = box(44, 44, 84, 84, 6)
deep, far = box(52, 52, 76, 76, 1)[:TOP] > .99, (CARD[:TOP] > .999) & (box(36, 36, 92, 92, 8)[:TOP] < .001)
for light, (n, w), over in itertools.product((0, 1), WIN.items(), (0, 1)):
    ground = [(CARD, CH), (CARD, w)] + [(CARD, OVER)] * over
    bare, seen = (m.draw(paint(*ground, *sign), light, 1)[:TOP, :, :3].astype(float) for sign in ([], [(CUT, CH)]))
    cut, rest = float((bare - seen)[deep].mean()), float(np.abs(bare - seen)[far].max())
    if cut < 8 or rest > 8: failed += 1; print(f"ENGRAVED {'light' if light else 'dark'}: on {n}{', under the pointer' if over else ''}, {cut:.0f} deep, {rest:.0f} beside it")
    else: print(f"engraved {'light' if light else 'dark'}: on {n}{', under the pointer' if over else ''}, {cut:.0f} deep, {rest:.0f} beside it")

# ---- and a bar that fills its track (a pane or a chip that ends where it does), whole and on its way
BAR = box(20, 57.5, 108, 70.5, 6.5)
inner = inner * 0
inner[61:68, 30:98] = 1      # (its outermost two pixels are a lighter rim as long as it is faint)
for light, sheet in itertools.product((0, 1), (0, 1)):
    worst = (0, "")
    for (n, ground), (ink, q), s in itertools.product(dict(track=[(BAR, CH)], both=[(CARD, CH), (BAR, CH)]).items(), INKS.items(), (.4, .6, .8, 1)):
        seen = m.draw(paint(*ground, (BAR, T(q, s))), light, sheet)[:TOP, :, :3].astype(float)
        both = float((np.abs(np.diff(seen, axis=0)).max(2) * inner[1:]).max())
        worst = max(worst, (both, f"{ink} {s} on {n}"))
        if both > JUMP: failed += 1; print(f"BAR {'light' if light else 'dark'} {'sheet' if sheet else 'island'}: {ink} {s} on {n}, a step of {both:.0f}")
    print(f"{'light' if light else 'dark'} {'sheet' if sheet else 'island'}: bars, a step of at most {worst[0]:.0f} ({worst[1]})", flush=True)
# Reversing a fine pattern keeps every mip above level zero identical.
# Island backgrounds must ignore fine detail. Ink and sheets still show it.
stripes = (np.arange(W) % 2).astype(float)
walls = [tex(b8(np.broadcast_to((.18 + .64 * a)[None, :, None], (H, W, 4))), True)
         for a in (stripes, 1 - stripes)]
old_wall = m.wall
for light, sheet in itertools.product((0, 1), (0, 1)):
    for label, layers in {
        "type": [(GL, T(wh))],
        "accent": [(GL, T((.37, 1, .84)))],
        "graph": [(GL, T(wh, .62))],
        "dye": [(CARD, dyed(yl)), (GL, T(yl))],
        "transport": [(CARD, WIN["on"]), (GL, T(wh))],
        "engraving": [(CARD, WIN["on"]), (CUT, CH)],
        "tile": [(CARD, CH), (GL, T(wh))],
    }.items():
        pair = []
        for m.wall in walls:
            pair.append(m.draw(paint(*layers), light, sheet)[:TOP, :, :3])
        mark = (CUT if label == "engraving" else GL)[:TOP]
        mask = mark > .99
        if label == "graph": mask &= Y[:TOP] > 75
        delta = np.abs(pair[0] - pair[1]).mean(2)
        # An engraving is part of the glass. Allow one level of rounding in the blur.
        if not sheet and label == "engraving":
            if delta[mask].mean() > 1:
                failed += 1
                print(f"SHARP engraving light={light}")
        elif delta[mask].mean() < 5:
            failed += 1
            print(f"OPAQUE {label} light={light} sheet={sheet}")
        if not sheet and delta[mark == 0].mean() > 1:
            failed += 1
            print(f"SHARP island background {label} light={light}")
        if label == "transport":
            if max(frame[mask].mean() for frame in pair) > 65:
                failed += 1
                print(f"PALE transport ink light={light} sheet={sheet}")
            # Outside the round sign, well inside the control. Local frosting
            # would average the two stripe phases to the same gray here.
            if sheet and delta[46, 54:61].mean() < 20:
                failed += 1
                print(f"FROST around transport ink light={light} sheet={sheet}")
m.wall = old_wall
sys.exit(1 if failed else 0)
