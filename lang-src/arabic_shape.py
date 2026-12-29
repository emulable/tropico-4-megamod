# Joins Arabic letters: gives every letter the form it has at the start, in the middle, at the end of a word or alone
# (Unicode's "presentation forms", U+FE70..FEFF), and makes lam-alef one sign. The text stays in reading order.
# Used by build.py;  python -I shape.py  runs a short check.
import unicodedata as U,re
F={}	# letter -> {initial, medial, final, isolated}
LIG={}	# lam + alef -> forms
for c in range(0xFE70,0xFEFD):
    d=U.decomposition(chr(c)).split()
    if len(d)==2 and d[0][1:-1] in("initial","medial","final","isolated"): F.setdefault(chr(int(d[1],16)),{})[d[0][1:-1]]=chr(c)
    if len(d)==3 and int(d[1],16)==0x644: LIG.setdefault(chr(int(d[2],16)),{})[d[0][1:-1]]=chr(c)
MARKS=re.compile("[\u064B-\u065F\u0670]")
def before(c): return c=="\u0640" or c in F and "final" in F[c]	# can be tied to the letter before it
def after(c): return c=="\u0640" or c in F and "initial" in F[c]	# ... and to the one after it
def word(w):
    # vowel marks do not stop letters from joining: they are set aside and put back after their letter
    mk=[]; base=""
    for c in w:
        if MARKS.match(c):
            if base: mk[-1]+=c
        else: base+=c; mk.append("")
    w=base; out=[]; i=0; tied=False
    while i<len(w):
        c=w[i]; nx=w[i+1] if i+1<len(w) else ""
        if c=="\u0644" and nx in LIG:
            out.append(LIG[nx]["final" if tied else "isolated"]+mk[i]+mk[i+1]); tied=False; i+=2; continue
        if c in F:
            f=F[c]; to_next=after(c) and nx!="" and before(nx)
            k=("medial" if to_next else "final") if tied and before(c) else ("initial" if to_next else "isolated")
            out.append(c if k=="isolated" else f.get(k) or c); tied=to_next	# newer fonts keep the letter standing alone only at its plain number
        else:
            out.append(c); tied=c=="\u0640"
        out[-1]+=mk[i]
        i+=1
    return "".join(out)
# "build" (ابنِ) and "son of" (ابن) are written alike without the vowel mark: the command gets its kasra
BUILD=re.compile("(?<![\\w])([وف]?)ابن(?= (?!(?:عم|عمي|أخو|أخويا|بلد|التشوباكابرا|بينولتيمو)(?![\\w])))")
def shape(s):	# tags and %s1 are left alone
    s=BUILD.sub("\\1ابنِ",s)
    return "".join(p if i%2 else re.sub("[\u0600-\u06FF]+",lambda m:word(m.group()),p) for i,p in enumerate(re.split(r"(<[^>]*>|%[sd]\d*)",s)))
if __name__=="__main__":
    n=lambda s:[U.name(c).replace("ARABIC LETTER ","").replace("ARABIC LIGATURE ","") for c in s]
    for w in("سلام","الرئيس","لا","بناء","مدرسة"): print([hex(ord(c)) for c in w],"->",n(shape(w)))
