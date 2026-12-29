# python -I tools/fontcheck.py <folder with the fonts> <Fonts folder with the own-*.ttf made of them>: has every letter of a font kept its glyph in the copy that t4fonts.lua mended?
import struct,sys,glob,os
def table(d):
    n=struct.unpack(">H",d[4:6])[0]; return {d[12+16*i:16+16*i].decode("latin-1"):struct.unpack(">II",d[20+16*i:28+16*i]) for i in range(n)}
def subs(d):
    q=table(d)["cmap"][0]; return [(p,e,q+o,struct.unpack(">H",d[q+o:q+o+2])[0]) for p,e,o in (struct.unpack(">HHI",d[q+4+8*i:q+12+8*i]) for i in range(struct.unpack(">H",d[q+2:q+4])[0]))]
def read4(d,q):
    c=struct.unpack(">H",d[q+6:q+8])[0]//2; g=lambda at,f="H": struct.unpack(">%d%s"%(c,f),d[at:at+2*c]); E=g(q+14); A=g(q+16+2*c); D=g(q+16+4*c); r=q+16+6*c; R=g(r); m={}; wraps=0; far=0
    for i in range(c):
        for u in range(A[i],min(E[i],65534)+1):
            if R[i]: at=r+2*i+R[i]+2*(u-A[i]); x=struct.unpack(">H",d[at:at+2])[0] if at+2<=len(d) else 0; x=(x+D[i])%65536 if x else 0; far=max(far,at-r-2*i)
            else: x=(u+D[i])%65536; wraps+=(u+(D[i]-65536 if D[i]>32767 else D[i]))!=x
            if x: m[u]=x
    return m,wraps,far,c
def read12(d,q):
    m={}
    for i in range(struct.unpack(">I",d[q+12:q+16])[0]):
        a,b,g=struct.unpack(">III",d[q+16+12*i:q+28+12*i])
        for u in range(a,min(b,65534)+1): m[u]=g+u-a
    return m
bad=0
for p in sorted(glob.glob(sys.argv[1]+"/*.ttf")):
    o=sys.argv[2]+"/own-"+os.path.basename(p)
    if not os.path.exists(o): print(os.path.basename(p),"has no copy"); bad+=1; continue
    a,b=open(p,"rb").read(),open(o,"rb").read(); A={}
    for pl,e,q,f in subs(a):
        if f==12: A.update(read12(a,q))
    for pl,e,q,f in subs(a):
        if f==4 and pl in(0,3): A.update(read4(a,q)[0])
    s=subs(b); x=[q for pl,e,q,f in s if (pl,e)==(3,1) and f==4]; B,w,far,c=read4(b,x[0]) if x else ({},0,0,0)
    lost=[u for u in A if A[u] and B.get(u)!=A[u]]; bad+=bool(lost) or w>0
    print("%-42s letters %5d lost %d wraps %d runs %d farthest list %d indexes %s"%(os.path.basename(p),len(A),len(lost),w,c,far," ".join("%d.%d/%d"%(pl,e,f) for pl,e,q,f in s)))
print("all right" if not bad else "%d with something wrong"%bad)
