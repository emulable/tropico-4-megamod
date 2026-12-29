"""A small Lua 5.1 in Python, for checking the mod's files without starting the game.

  python -I tools/minilua.py check file.lua ...    full syntax check, and every global name a file reads or writes
                                                   that is found nowhere in the game's own Lua or exe
  python -I tools/minilua.py run test.lua ...      runs a test file (see offline/)

Numbers are whole 32-bit numbers and "/" drops the rest, as in the game. No coroutines: Sleep and friends have to be
stand-ins. It is slow and small; what it cannot do it says. It proves nothing about the game's engine functions."""
import os, re, sys

KEY = set("and break do else elseif end false for function if in local nil not or repeat return then true until while".split())
TOK = re.compile(r"""[ \t\r\n]+|--\[(?P<ceq>=*)\[|--[^\n]*|(?P<lb>\[(?P<leq>=*)\[)|(?P<num>0[xX][0-9a-fA-F]+|\d+\.?\d*(?:[eE][+-]?\d+)?|\.\d+)|(?P<name>[A-Za-z_]\w*)|(?P<str>"(?:\\.|\\\n|[^"\\\n])*"|'(?:\\.|\\\n|[^'\\\n])*')|(?P<op>\.\.\.|\.\.|==|~=|<=|>=|[-+*/%^\#<>=(){}\[\];:,.])""", re.S)
ESC = {"n": "\n", "t": "\t", "r": "\r", "a": "\a", "b": "\b", "f": "\f", "v": "\v"}

class LuaError(Exception):
    def __init__(self, value): self.value = value; Exception.__init__(self, str(value))

def lex(src, name):
    out, i, line = [], 0, 1
    if src.startswith("\ufeff"): i = 1
    while i < len(src):
        m = TOK.match(src, i)
        if not m: raise SyntaxError("%s:%d: unreadable near %r" % (name, line, src[i:i + 20]))
        t, j = m.group(), m.end()
        if m.group("ceq") is not None or m.group("lb"):
            eq = m.group("ceq") if m.group("ceq") is not None else m.group("leq")
            e = src.find("]" + eq + "]", j)
            if e < 0: raise SyntaxError("%s:%d: long text never ends" % (name, line))
            if m.group("lb"):
                s = src[j:e]
                out.append(("str", s[1:] if s.startswith("\n") else s, line))
            j = e + len(eq) + 2
        elif m.group("num"): out.append(("num", int(t, 16) if t[:2] in ("0x", "0X") else (int(t) if t.isdigit() else float(t)), line))
        elif m.group("name"): out.append((t if t in KEY else "name", t, line))
        elif m.group("str"):
            out.append(("str", re.sub(r"\\(\d{1,3}|.|\n)", lambda k: chr(int(k.group(1))) if k.group(1).isdigit() else ESC.get(k.group(1), k.group(1)), t[1:-1], flags=re.S), line))
        elif m.group("op"): out.append((t, t, line))
        line += src.count("\n", i, j); i = j
    out.append(("eof", "eof", line))
    return out

PREC = {"or": (1, 1), "and": (2, 2), "<": (3, 3), ">": (3, 3), "<=": (3, 3), ">=": (3, 3), "~=": (3, 3), "==": (3, 3), "..": (5, 4), "+": (6, 6), "-": (6, 6), "*": (7, 7), "/": (7, 7), "%": (7, 7), "^": (10, 9)}

class Parser:
    def __init__(self, src, name):
        self.t, self.i, self.name = lex(src, name), 0, name
        self.scopes, self.reads, self.writes, self.vararg = [set()], {}, {}, [True]
        self.loops, self.locals = [0], {}
        self.owner, self.outer, self.limits = [0], [set()], []    # which function a scope belongs to; the outer locals each function uses
    @property
    def k(self): return self.t[self.i][0]
    @property
    def line(self): return self.t[self.i][2]
    def fail(self, want): raise SyntaxError("%s:%d: expected %s, found %r" % (self.name, self.line, want, self.t[self.i][1]))
    def take(self, k):
        if self.k != k: self.fail(k)
        self.i += 1; return self.t[self.i - 1][1]
    def opt(self, k):
        if self.k == k: self.i += 1; return True
        return False
    def known(self, n):
        for i in range(len(self.scopes) - 1, -1, -1):
            if n in self.scopes[i]:
                for f in range(self.owner[i] + 1, len(self.outer)): self.outer[f].add((n, i))
                return True
        return False
    def block(self, names=()):
        self.scopes.append(set(names)); self.owner.append(len(self.outer) - 1); out = []
        while self.k not in ("eof", "end", "else", "elseif", "until"):
            if self.k == "return":
                ln = self.line; self.i += 1; ex = []
                if self.k not in ("eof", "end", "else", "elseif", "until", ";"): ex = self.exprs()
                self.opt(";"); out.append(("return", ex, ln))
                if self.k not in ("eof", "end", "else", "elseif", "until"): self.fail("the end of the block after return")
                break
            if self.k == "break":
                if not self.loops[-1]: self.fail("a loop around break")
                self.i += 1; self.opt(";"); out.append(("break",))
                if self.k not in ("eof", "end", "else", "elseif", "until"): self.fail("the end of the block after break")
                break
            out.append(self.stat()); self.opt(";")
        many = sum(len(x) for x, o in zip(self.scopes, self.owner) if o == self.owner[-1])
        if many > 190: self.limits.append("line %d: %d locals in one function (Lua allows 200)" % (self.line, many))
        self.last = self.scopes.pop(); self.owner.pop()
        return out
    def loop(self, names=()):
        self.loops[-1] += 1; b = self.block(names); self.loops[-1] -= 1; return b
    def stat(self):
        ln, k = self.line, self.k
        if k == "if":
            self.i += 1; arms = [(self.expr(), self.take("then") and self.block())]; other = None
            while True:
                if self.opt("elseif"): arms.append((self.expr(), self.take("then") and self.block()))
                elif self.opt("else"): other = self.block(); self.take("end"); break
                else: self.take("end"); break
            return ("if", arms, other)
        if k == "while":
            self.i += 1; c = self.expr(); self.take("do"); b = self.loop(); self.take("end"); return ("while", c, b)
        if k == "do":
            self.i += 1; b = self.block(); self.take("end"); return ("do", b)
        if k == "repeat":
            self.i += 1; self.loops[-1] += 1; b = self.block(); self.loops[-1] -= 1; self.take("until")
            self.scopes.append(self.last); c = self.expr(); self.scopes.pop(); return ("repeat", b, c)
        if k == "for":
            self.i += 1; names = [self.take("name")]
            if self.opt("="):
                a = self.expr(); self.take(","); b = self.expr(); c = self.expr() if self.opt(",") else None
                self.take("do"); body = self.loop(names); self.take("end"); return ("fornum", names[0], a, b, c, body, ln)
            while self.opt(","): names.append(self.take("name"))
            self.take("in"); ex = self.exprs(); self.take("do"); body = self.loop(names); self.take("end"); return ("forin", names, ex, body, ln)
        if k == "function":
            self.i += 1; n = self.take("name"); target, full, me = self.var(n, ln, self.k not in (".", ":")), n, False
            while self.k in (".", ":"):
                me = self.k == ":"; self.i += 1; f = self.take("name"); full += "." + f; target = ("index", target, ("const", f), ln)
                if me: break
            return ("set", [target], [self.func(full, me)], ln)
        if k == "local":
            self.i += 1
            if self.opt("function"):
                n = self.take("name"); self.scopes[-1].add(n); self.locals.setdefault(n, ln); return ("localfunc", n, self.func(n, False))
            names = [self.take("name")]
            while self.opt(","): names.append(self.take("name"))
            ex = self.exprs() if self.opt("=") else []
            self.scopes[-1].update(names)
            for n in names: self.locals.setdefault(n, ln)
            return ("local", names, ex, ln)
        start = self.i; e = self.suffixed()
        if self.k in ("=", ","):
            targets = [e]
            while self.opt(","): targets.append(self.suffixed())
            self.take("=")
            for t in targets:
                if t[0] not in ("name", "global", "index"): self.fail("something that can be assigned to")
                if t[0] == "global": self.reads[t[1]].pop(); self.writes.setdefault(t[1], []).append(ln)
            return ("set", targets, self.exprs(), ln)
        if e[0] not in ("call", "method"): self.i = start; self.fail("a statement")
        return ("call", e)
    def var(self, n, ln, write=False):
        if self.known(n): return ("name", n, ln)
        (self.writes if write else self.reads).setdefault(n, []).append(ln)
        return ("global", n, ln)
    def func(self, name, me):
        ln = self.line; self.take("("); ps, va = (["self"] if me else []), False
        while self.k != ")":
            if self.opt("..."): va = True; break
            ps.append(self.take("name"))
            if not self.opt(","): break
            if self.k == ")": self.fail("a name")
        self.take(")"); self.vararg.append(va); self.loops.append(0); self.outer.append(set()); b = self.block(ps); up = len(self.outer.pop()); self.loops.pop();
        if up > 55: self.limits.append("%s, line %d: uses %d locals from outside (Lua allows 60)" % (name, ln, up))
        self.vararg.pop(); self.take("end")
        return ("func", ps, va, b, "%s (%s:%d)" % (name, os.path.basename(self.name), ln))
    def exprs(self):
        out = [self.expr()]
        while self.opt(","): out.append(self.expr())
        return out
    def suffixed(self):
        ln = self.line
        if self.opt("("): e = ("paren", self.expr()); self.take(")")
        else: e = self.var(self.take("name"), ln)
        while True:
            ln = self.line
            if self.opt("."): e = ("index", e, ("const", self.take("name")), ln)
            elif self.opt("["): e = ("index", e, self.expr(), ln); self.take("]")
            elif self.opt(":"): n = self.take("name"); e = ("method", e, n, self.args(), ln)
            elif self.k in ("(", "str", "{"): e = ("call", e, self.args(), ln)
            else: return e
    def args(self):
        if self.k == "str": self.i += 1; return [("const", self.t[self.i - 1][1])]
        if self.k == "{": return [self.table()]
        self.take("(")
        a = [] if self.k == ")" else self.exprs()
        self.take(")"); return a
    def table(self):
        self.take("{"); items = []
        while self.k != "}":
            if self.opt("["): k = self.expr(); self.take("]"); self.take("="); items.append((k, self.expr()))
            elif self.k == "name" and self.t[self.i + 1][0] == "=": k = self.take("name"); self.i += 1; items.append((("const", k), self.expr()))
            else: items.append((None, self.expr()))
            if not (self.opt(",") or self.opt(";")): break
        self.take("}"); return ("table", items)
    def expr(self, limit=0):
        ln, k = self.line, self.k
        if k in ("not", "-", "#"): self.i += 1; e = ("un", k, self.expr(8), ln)
        elif k in ("num", "str"): self.i += 1; e = ("const", self.t[self.i - 1][1])
        elif k in ("nil", "true", "false"): self.i += 1; e = ("const", {"nil": None, "true": True, "false": False}[k])
        elif k == "...":
            if not self.vararg[-1]: self.fail("a function with ... around ...")
            self.i += 1; e = ("dots",)
        elif k == "{": e = self.table()
        elif k == "function": self.i += 1; e = self.func("function", False)
        else: e = self.suffixed()
        while self.k in PREC and PREC[self.k][0] > limit:
            op, ln = self.k, self.line; self.i += 1; e = ("bin", op, e, self.expr(PREC[op][1]), ln)
        return e

def parse(path):
    src = open(path, encoding="latin-1", newline="").read().replace("\r\n", "\n")
    p = Parser(src, path); body = p.block()
    if p.k != "eof": p.fail("the end of the file")
    return p, body

# ------------------------------------------------------------------------------------------------ running
class Table:
    __slots__ = ("a", "h", "meta")
    def __init__(self): self.a, self.h, self.meta = [], {}, None
    def get(self, k):
        if type(k) is int and 0 < k <= len(self.a): return self.a[k - 1]
        return self.h.get(key(k))
    def set(self, k, v):
        if k is None: raise LuaError("table index is nil")
        if type(k) is int:
            n = len(self.a)
            if 0 < k <= n:
                self.a[k - 1] = v
                while self.a and self.a[-1] is None: self.a.pop()
                return
            if k == n + 1 and v is not None:
                self.a.append(v); self.h.pop(k, None)
                while self.h and (len(self.a) + 1) in self.h: self.a.append(self.h.pop(len(self.a) + 1))
                return
        k = key(k)
        if v is None: self.h.pop(k, None)
        else: self.h[k] = v
    def keys(self): return [i + 1 for i in range(len(self.a)) if self.a[i] is not None] + [unkey(k) for k in list(self.h)]
def key(k): return ("b", k) if isinstance(k, bool) else k
def unkey(k): return k[1] if isinstance(k, tuple) else k
class Func:
    __slots__ = ("name", "run")
    def __init__(self, name, run): self.name, self.run = name, run
class Scope:
    __slots__ = ("v", "up", "dots")
    def __init__(self, up, dots): self.v, self.up, self.dots = {}, up, dots
class Break(Exception): pass
class Return(Exception):
    def __init__(self, v): self.v = v
def truth(v): return v is not None and v is not False
def i32(n): return ((n + 2 ** 31) % 2 ** 32) - 2 ** 31 if type(n) is int else n
def kind(v):
    if v is None: return "nil"
    if isinstance(v, bool): return "boolean"
    if isinstance(v, (int, float)): return "number"
    if isinstance(v, str): return "string"
    return "table" if isinstance(v, Table) else "function"
def text(v):
    if v is None: return "nil"
    if isinstance(v, bool): return "true" if v else "false"
    if isinstance(v, str): return v
    if isinstance(v, float): return "%.14g" % v
    if isinstance(v, int): return str(v)
    if isinstance(v, Table) and v.meta and v.meta.get("__tostring"): return text(first(call(v.meta.get("__tostring"), [v])))
    return "%s: %08x" % (kind(v), id(v) & 0xffffffff)
def first(l): return l[0] if l else None
def num(v):
    if isinstance(v, (int, float)) and not isinstance(v, bool): return v
    if isinstance(v, str):
        try: return int(v.strip(), 16) if v.strip()[:2].lower() == "0x" else int(v)
        except ValueError:
            try: return float(v)
            except ValueError: return None
class World:
    def __init__(self): self.G, self.strings, self.where = Table(), Table(), "?"; library(self)
W = None
def index(o, k, at="?"):
    if isinstance(o, Table):
        v = o.get(k)
        if v is not None or o.meta is None: return v
        h = o.meta.get("__index")
        if h is None: return None
        return first(call(h, [o, k])) if isinstance(h, Func) else index(h, k, at)
    if isinstance(o, str): return W.strings.get(k)
    raise LuaError("%s: attempt to index a %s value (field '%s')" % (at, kind(o), text(k)))
def store(o, k, v, at="?"):
    if not isinstance(o, Table): raise LuaError("%s: attempt to index a %s value (field '%s')" % (at, kind(o), text(k)))
    if o.meta is not None and o.get(k) is None:
        h = o.meta.get("__newindex")
        if isinstance(h, Func): call(h, [o, k, v]); return
        if h is not None: return store(h, k, v, at)
    o.set(k, v)
def call(f, args, at="?", what=None):
    if isinstance(f, Func):
        r = f.run(args); return r if isinstance(r, list) else [r]
    if isinstance(f, Table) and f.meta and f.meta.get("__call"): return call(f.meta.get("__call"), [f] + args, at)
    raise LuaError("%s: attempt to call a %s value (%s)" % (at, kind(f), what or "?"))
def arith(op, a, b, at):
    x, y = num(a), num(b)
    if x is None or y is None:
        for o in (a, b):
            m = isinstance(o, Table) and o.meta and o.meta.get({"+": "__add", "-": "__sub", "*": "__mul", "/": "__div", "%": "__mod", "^": "__pow"}[op])
            if m: return first(call(m, [a, b]))
        raise LuaError("%s: attempt to perform arithmetic on a %s value" % (at, kind(a if x is None else b)))
    if op == "+": return i32(x + y)
    if op == "-": return i32(x - y)
    if op == "*": return i32(x * y)
    if op in "/%" and y == 0: raise LuaError("%s: divided by zero" % at)
    if op == "/": q = abs(x) // abs(y); return q if (x < 0) == (y < 0) else -q
    if op == "%": return x % y
    return i32(x ** y)
def less(a, b, at, eq=False):
    if kind(a) == kind(b) and kind(a) in ("number", "string"): return a <= b if eq else a < b
    raise LuaError("%s: attempt to compare %s with %s" % (at, kind(a), kind(b)))
def same(a, b):
    if isinstance(a, bool) or isinstance(b, bool): return a is b
    if isinstance(a, (Table, Func)) or isinstance(b, (Table, Func)): return a is b
    return kind(a) == kind(b) and a == b

def equal(a, b):    # the == of a script: two tables with the same __eq are asked (points and boxes of the engine have one)
    if a is not b and isinstance(a, Table) and isinstance(b, Table) and a.meta and b.meta:
        f = a.meta.get("__eq")
        if f is not None and f is b.meta.get("__eq"): return truth(first(call(f, [a, b])))
    return same(a, b)

class Run:
    def __init__(self, path): self.p = os.path.basename(path)
    def at(self, ln): return "%s:%d" % (self.p, ln)
    def many(self, ex, s):
        out = []
        for i, e in enumerate(ex):
            if i == len(ex) - 1 and e[0] in ("call", "method", "dots"): out.extend(self.multi(e, s))
            else: out.append(self.ev(e, s))
        return out
    def multi(self, e, s):
        if e[0] == "dots": return list(s.dots or [])
        if e[0] == "call":
            f = self.ev(e[1], s); a = self.many(e[2], s); return call(f, a, self.at(e[3]), self.said(e[1]))
        if e[0] == "method":
            o = self.ev(e[1], s); f = index(o, e[2], self.at(e[4])); return call(f, [o] + self.many(e[3], s), self.at(e[4]), "method " + e[2])
        return [self.ev(e, s)]
    def said(self, e): return e[1] if e[0] in ("name", "global") else (self.said(e[1]) + "." + str(e[2][1]) if e[0] == "index" and e[2][0] == "const" else e[0])
    def ev(self, e, s):
        k = e[0]
        if k == "const": return e[1]
        if k == "name":
            c = s
            while e[1] not in c.v: c = c.up
            return c.v[e[1]]
        if k == "global": return index(W.G, e[1])
        if k == "index": return index(self.ev(e[1], s), self.ev(e[2], s), self.at(e[3]) + " " + self.said(e[1]))
        if k in ("call", "method", "dots"): return first(self.multi(e, s))
        if k == "paren": return self.ev(e[1], s)
        if k == "bin":
            op, at = e[1], self.at(e[4]); a = self.ev(e[2], s)
            if op == "and": return self.ev(e[3], s) if truth(a) else a
            if op == "or": return a if truth(a) else self.ev(e[3], s)
            b = self.ev(e[3], s)
            if op == "==": return equal(a, b)
            if op == "~=": return not equal(a, b)
            if op == "<": return less(a, b, at)
            if op == "<=": return less(a, b, at, True)
            if op == ">": return less(b, a, at)
            if op == ">=": return less(b, a, at, True)
            if op == "..":
                if kind(a) in ("string", "number") and kind(b) in ("string", "number"): return text(a) + text(b)
                raise LuaError("%s: attempt to concatenate a %s value" % (at, kind(a) if kind(a) not in ("string", "number") else kind(b)))
            return arith(op, a, b, at)
        if k == "un":
            v = self.ev(e[2], s)
            if e[1] == "not": return not truth(v)
            if e[1] == "-": return arith("-", 0, v, self.at(e[3]))
            if isinstance(v, Table): return len(v.a)
            if isinstance(v, str): return len(v)
            raise LuaError("%s: attempt to get length of a %s value" % (self.at(e[3]), kind(v)))
        if k == "table":
            t = Table(); n = 0
            for i, (kk, vv) in enumerate(e[1]):
                if kk is not None: t.set(self.ev(kk, s), self.ev(vv, s))
                elif i == len(e[1]) - 1 and vv[0] in ("call", "method", "dots"):
                    for v in self.multi(vv, s): n += 1; t.set(n, v)
                else: n += 1; t.set(n, self.ev(vv, s))
            return t
        if k == "func":
            _, ps, va, body, name = e
            def run(args):
                c = Scope(s, args[len(ps):] if va else None)
                for i, p in enumerate(ps): c.v[p] = args[i] if i < len(args) else None
                try: self.do(body, c)
                except Return as r: return r.v
                return []
            return Func(name, run)
        raise LuaError("cannot do " + k)
    def put(self, t, v, s):
        if t[0] == "name":
            c = s
            while t[1] not in c.v: c = c.up
            c.v[t[1]] = v
        elif t[0] == "global": store(W.G, t[1], v)
        else: store(self.ev(t[1], s), self.ev(t[2], s), v, self.at(t[3]) + " " + self.said(t[1]))
    def do(self, body, s):
        for st in body:
            k = st[0]
            if k == "call": self.multi(st[1], s)
            elif k == "local":
                v = self.many(st[2], s)
                if len(st[1]) and any(n in s.v for n in st[1]): s2 = Scope(s, s.dots); s = s2
                for i, n in enumerate(st[1]): s.v[n] = v[i] if i < len(v) else None
            elif k == "localfunc":
                if st[1] in s.v: s = Scope(s, s.dots)
                s.v[st[1]] = None; s.v[st[1]] = self.ev(st[2], s)
            elif k == "set":
                v = self.many(st[2], s)
                for i, t in enumerate(st[1]): self.put(t, v[i] if i < len(v) else None, s)
            elif k == "if":
                for c, b in st[1]:
                    if truth(self.ev(c, s)): self.do(b, Scope(s, s.dots)); break
                else:
                    if st[2]: self.do(st[2], Scope(s, s.dots))
            elif k == "do": self.do(st[1], Scope(s, s.dots))
            elif k == "return": raise Return(self.many(st[1], s))
            elif k == "break": raise Break()
            else:
                try: self.loop(k, st, s)
                except Break: pass
    def loop(self, k, st, s):
        if k == "while":
            while truth(self.ev(st[1], s)): self.do(st[2], Scope(s, s.dots))
        elif k == "repeat":
            while True:
                c = Scope(s, s.dots); self.do(st[1], c)
                if truth(self.ev(st[2], c)): break
        elif k == "fornum":
            a, b, step = num(self.ev(st[2], s)), num(self.ev(st[3], s)), num(self.ev(st[4], s)) if st[4] else 1
            if a is None or b is None or not step: raise LuaError("%s: 'for' needs numbers" % self.at(st[6]))
            while (a <= b) if step > 0 else (a >= b):
                c = Scope(s, s.dots); c.v[st[1]] = a; self.do(st[5], c); a += step
        elif k == "forin":
            v = (self.many(st[2], s) + [None] * 3)[:3]; f, state, ctl = v
            while True:
                r = call(f, [state, ctl], self.at(st[4]), "the iterator of for")
                if not r or r[0] is None: break
                ctl = r[0]; c = Scope(s, s.dots)
                for i, n in enumerate(st[1]): c.v[n] = r[i] if i < len(r) else None
                self.do(st[3], c)

def pattern(p):    # a Lua pattern as a Python one (no %f)
    cls = {"a": "A-Za-z", "d": "0-9", "l": "a-z", "s": r"\s", "u": "A-Z", "w": "A-Za-z0-9", "p": re.escape("!\"#$%&'()*+,-./:;<=>?@[\\]^_`{|}~"), "x": "0-9A-Fa-f"}
    out, i, inset = "", 0, False
    if p.startswith("^"): out, i = r"\A", 1
    while i < len(p):
        c = p[i]
        if c == "%":
            i += 1; c = p[i]
            if c == "f": raise LuaError("pattern %f is not supported here")
            if c == "b":    # (one pair inside another at most)
                x, y = re.escape(p[i + 1]), re.escape(p[i + 2]); one = "[^%s%s]" % (x, y)
                out += "%s(?:%s|%s%s*%s)*%s" % (x, one, x, one, y, y); i += 3
                continue
            if c.lower() in cls: out += cls[c] if inset and c in cls else ("[%s%s]" % ("^" if c.isupper() else "", cls[c.lower()]))
            else: out += re.escape(c)
        elif inset: out += c if c in "]^-" else re.escape(c); inset = c != "]"
        elif c == "[": out += "["; inset = True
        elif c == "-": out += "*?"
        elif c == "$" and i == len(p) - 1: out += r"\Z"
        elif c in ".*+?()": out += c
        else: out += re.escape(c)
        i += 1
    return re.compile(out, re.S)

def library(w):
    G = w.G
    def reg(t, name, f): t.set(name, Func(name, f))
    def arg(a, i, d=None): return a[i] if i < len(a) and a[i] is not None else d
    def pcall(a):
        try: return [True] + call(a[0], a[1:], "pcall")
        except LuaError as e: return [False, e.value]
        except RecursionError: return [False, "stack overflow"]
    def err(a): raise LuaError(arg(a, 0))
    def nxt(a):
        ks = a[0].keys(); i = 0
        if arg(a, 1) is not None: i = [n for n, k in enumerate(ks) if same(k, a[1])][0] + 1
        return [ks[i], a[0].get(ks[i])] if i < len(ks) else [None]
    def pairs(a):
        if not isinstance(arg(a, 0), Table): raise LuaError("bad argument #1 to 'pairs' (table expected, got %s)" % kind(arg(a, 0)))
        t, ks = a[0], iter(a[0].keys())
        def step(_):
            for k in ks:
                v = t.get(k)
                if v is not None: return [k, v]
            return [None]
        return [Func("next", step), t, None]
    def ipairs(a):
        if not isinstance(arg(a, 0), Table): raise LuaError("bad argument #1 to 'ipairs' (table expected, got %s)" % kind(arg(a, 0)))
        def step(b):
            i = (b[1] or 0) + 1; v = index(b[0], i); return [i, v] if v is not None else [None]
        return [Func("ipairs", step), a[0], 0]
    def setmeta(a): a[0].meta = arg(a, 1); return a[0]
    def rawset(a): a[0].set(a[1], arg(a, 2)); return a[0]
    reg(G, "pcall", pcall); reg(G, "error", err); reg(G, "next", nxt); reg(G, "pairs", pairs); reg(G, "ipairs", ipairs)
    reg(G, "setmetatable", setmeta); reg(G, "getmetatable", lambda a: a[0].meta if isinstance(a[0], Table) else None)
    reg(G, "rawget", lambda a: a[0].get(a[1])); reg(G, "rawset", rawset); reg(G, "type", lambda a: kind(arg(a, 0))); reg(G, "tostring", lambda a: text(arg(a, 0)))
    reg(G, "tonumber", lambda a: num(arg(a, 0))); reg(G, "print", lambda a: (print("\t".join(text(x) for x in a)), [])[1])
    reg(G, "select", lambda a: len(a) - 1 if a[0] == "#" else a[a[0]:]); reg(G, "unpack", lambda a: list(a[0].a))
    def asserts(a):
        if not truth(arg(a, 0)): raise LuaError(arg(a, 1, "assertion failed!"))
        return a
    reg(G, "assert", asserts); G.set("_G", G)
    S = w.strings; G.set("string", S); S.set("__index", S)
    def cut(a):
        s, i, j = a[0], arg(a, 1, 1), arg(a, 2, -1); n = len(s)
        i = max(n + i + 1, 1) if i < 0 else max(i, 1); j = n + j + 1 if j < 0 else min(j, n); return s[i - 1:j]
    def caps(m): return list(m.groups()) if m.groups() else [m.group()]
    def gsub(a):
        s, p, r, most = a[0], pattern(a[1]), a[2], arg(a, 3); n = [0]
        def sub(m):
            n[0] += 1; c = caps(m)
            if isinstance(r, str): return re.sub(r"%(.)", lambda k: m.group() if k.group(1) == "0" else (text(c[int(k.group(1)) - 1]) if k.group(1).isdigit() else k.group(1)), r)
            v = index(r, c[0]) if isinstance(r, Table) else first(call(r, c)); return text(v) if truth(v) else m.group()
        out = p.sub(sub, text(s), count=most or 0); return [out, n[0]]
    def find(a):
        if arg(a, 3): i = a[0].find(a[1], arg(a, 2, 1) - 1); return [i + 1, i + len(a[1])] if i >= 0 else [None]
        m = pattern(a[1]).search(a[0], arg(a, 2, 1) - 1); return [m.start() + 1, m.end()] + list(m.groups()) if m else [None]
    def match(a): m = pattern(a[1]).search(a[0], arg(a, 2, 1) - 1); return caps(m) if m else [None]
    def gmatch(a):
        it = pattern(a[1]).finditer(a[0])
        def step(_):
            for m in it: return caps(m)
            return [None]
        return Func("gmatch", step)
    def fmt(a):
        n = [0]
        def one(m):
            if m.group() == "%%": return "%"
            n[0] += 1; v = a[n[0]]; c = m.group()[-1]
            return m.group() % (text(v) if c == "s" else int(num(v)))
        return re.sub(r"%[-0-9.+ #]*[a-zA-Z%]", one, a[0])
    for n, f in (("sub", cut), ("gsub", gsub), ("find", find), ("match", match), ("gmatch", gmatch), ("format", fmt), ("lower", lambda a: re.sub("[A-Z]+", lambda m: m.group().lower(), a[0])), ("upper", lambda a: re.sub("[a-z]+", lambda m: m.group().upper(), a[0])),
                 ("len", lambda a: len(a[0])), ("rep", lambda a: a[0] * max(a[1], 0)), ("byte", lambda a: [ord(c) for c in cut([a[0], arg(a, 1, 1), arg(a, 2, arg(a, 1, 1))])] or [None]), ("char", lambda a: "".join(map(chr, a)))): reg(S, n, f)
    T = Table(); G.set("table", T)
    def insert(a):
        t = a[0]
        if len(a) == 2: t.set(len(t.a) + 1, a[1])
        else: t.a.insert(a[1] - 1, a[2])
        return []
    def remove(a):
        t, i = a[0], arg(a, 1, len(a[0].a)); return t.a.pop(i - 1) if 0 < i <= len(t.a) else None
    def sort(a):
        import functools
        lt = (lambda x, y: truth(first(call(a[1], [x, y])))) if arg(a, 1) else (lambda x, y: less(x, y, "table.sort"))
        a[0].a.sort(key=functools.cmp_to_key(lambda x, y: -1 if lt(x, y) else (1 if lt(y, x) else 0))); return []
    def tfind(a):    # the game's own: table.find(list, field, value) or (list, value)
        for i, v in enumerate(a[0].a):
            if same(index(v, a[1]) if len(a) > 2 else v, a[-1]): return i + 1
        return None
    for n, f in (("insert", insert), ("remove", remove), ("sort", sort), ("concat", lambda a: arg(a, 1, "").join(text(x) for x in a[0].a)), ("find", tfind)): reg(T, n, f)

def run(path):
    p, body = parse(path); s = Scope(None, []); W.where = path
    try: Run(path).do(body, s)
    except Return as r: return r.v
    return []

def start():
    global W
    W = World()
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    W.G.set("dofile", Func("dofile", lambda a: run(os.path.join(here, a[0]))))
    W.G.set("collectgarbage", Func("collectgarbage", lambda a: 0))
    W.G.set("ReadWholeFile", Func("ReadWholeFile", lambda a: open(a[0], "rb").read().decode("latin-1")))    # (for tests; not in the game)
    return W

def check(paths):
    game = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    words, bad = set(), 0
    for root in ("Packs/boot/persist/Game", "Packs/boot/persist/Game/HGE"):
        for d, _, fs in os.walk(os.path.join(game, root)):
            for f in fs:
                if f.endswith(".lua") and not re.match(r"(t4\w+|ui4k)\.lua$", f):
                    words.update(re.findall(r"[A-Za-z_]\w*", open(os.path.join(d, f), encoding="latin-1").read()))
    exe = open(os.path.join(game, "Tropico4.exe"), "rb").read()
    words.update(w.decode() for w in re.findall(rb"[A-Za-z_][A-Za-z_0-9]{2,}", exe))
    parsed, own = [], set()
    for path in paths:
        try:
            p, _ = parse(path); parsed.append((path, p)); own.update(p.writes)
            own.update(re.findall(r'(?:rawset\(_G, |GlobalVar\(|DefineClass\.)"?(\w+)', open(path, encoding="latin-1").read()))
        except SyntaxError as e: print("SYNTAX", e); bad += 1
    for path, p in parsed:
        odd = {n: l for n, l in p.reads.items() if l and n not in words and n not in own}
        made = {n: l for n, l in p.writes.items() if l}
        early = {n: l for n, l in p.reads.items() if l and n in p.locals and n not in own}
        print("%s: syntax right, %d global names read; sets %s" % (path, len([1 for l in p.reads.values() if l]), ", ".join(sorted(made)) or "none"))
        for t in p.limits: print("   TOO MANY? " + t); bad += ("Lua allows 200" in t and int(re.search(r": (\d+) locals", t).group(1)) >= 200) + t.count("Lua allows 60") and int(re.search(r"uses (\d+)", t).group(1)) > 60
        for n, l in sorted(early.items()): print("   OUT OF REACH? %s, read as a global in line %s, is a local from line %d on" % (n, ", ".join(map(str, l[:6])), p.locals[n]))
        for n, l in sorted(odd.items()): print("   UNKNOWN NAME %s, line %s" % (n, ", ".join(map(str, l[:6])))); bad += 1
    return bad

if __name__ == "__main__":
    sys.setrecursionlimit(20000)
    if len(sys.argv) < 3 or sys.argv[1] not in ("check", "run"): print(__doc__); sys.exit(2)
    if sys.argv[1] == "check": sys.exit(1 if check(sys.argv[2:]) else 0)
    code = 0
    for path in sys.argv[2:]:
        start()
        try: run(path)
        except LuaError as e: print("FAILED", path, text(e.value)); code = 1
    sys.exit(code)
