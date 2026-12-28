"""Preview of ../../sisi-franz.be without a clock (needs Pillow).

Translates the Berry file itself to Python (only the language features it uses), so there is
no second copy of the drawing code. It does not replace a test on a real clock.

python3 render.py test                              every scene in 25 ms steps, and the flow
python3 render.py gif <scene|all>                   one GIF per scene
python3 render.py sheet <scene|all> [n] [from to]   contact sheet (PNG), times in ms
python3 render.py cover                             ../cover.gif
python3 render.py overview                          ../overview.png
"""
import ast
import math
import os
import random
import re
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "..", "..", "sisi-franz.be")
W, H = 52, 16


def convert(line):
    """One Berry line without its comment to Python; strings stay untouched."""
    out = []
    for part in re.split(r'("[^"]*")', line):
        if not part.startswith('"'):
            part = part.replace("&&", " and ").replace("||", " or ")
            part = re.sub(r"!(?!=)", " not ", part)
            for a, b in (("true", "True"), ("false", "False"), ("nil", "None"), ("real", "float")):
                part = re.sub(rf"\b{a}\b", b, part)
        out.append(part)
    return "".join(out).strip()


def translate(src):
    out, stack, depth = [], [], 0
    for no, raw in enumerate(src.splitlines(), 1):
        line = "".join(p if p.startswith('"') else p.split("#")[0]
                       for p in re.split(r'("[^"]*")', raw)) if '"' in raw and not raw.lstrip().startswith("#") else raw.split("#")[0]
        line = line.strip()
        ind = "  " * len(stack)
        if not line:
            continue
        if depth:                       # continuation of a list or map
            out[-1] += " " + convert(line)
        elif line == "end":
            if out[-1].endswith(":"):
                out.append(ind + "pass")
            stack.pop()
            continue
        elif line.startswith("class "):
            out.append(ind + line + ":")
            stack.append("class")
        elif line.startswith("def "):
            m = re.match(r"def (\w+)\((.*)\)$", line)
            args = ", ".join(["self"] + ([m[2]] if m[2] else []))
            name = "__init__" if m[1] == "init" else m[1]
            out.append(f"{ind}def {name}({args}):")
            stack.append("def")
        elif re.match(r"(if|while)\b", line):
            kw, cond = line.split(" ", 1) if " " in line else (line, "")
            out.append(f"{ind}{kw} {convert(cond)}:")
            stack.append(kw)
        elif line.startswith("elif "):
            out.append(f"{ind[2:]}elif {convert(line[5:])}:")
        elif line == "else":
            out.append(ind[2:] + "else:")
        elif line == "try":
            out.append(ind + "try:")
            stack.append("try")
        elif line == "except ..":
            out.append(ind[2:] + "except Exception:")
        elif line.startswith("for "):
            m = re.match(r"for (\w+): (.+?) \.\. (.+)$", line)
            out.append(f"{ind}for {m[1]} in range({convert(m[2])}, ({convert(m[3])}) + 1):")
            stack.append("for")
        elif line.startswith("import ") or line == "return SisiFranz()":
            continue
        elif line.startswith("var ") and stack[-1:] == ["class"]:
            out.append(ind + "pass")
        else:
            out.append(ind + convert(re.sub(r"^var ", "", line)))
        plain = re.sub(r'"[^"]*"', "", line)
        if not re.match(r"(def|if|while|for|elif)\b", line):
            depth += plain.count("[") + plain.count("{") + plain.count("(")
            depth -= plain.count("]") + plain.count("}") + plain.count(")")
    assert not stack, f"unclosed block: {stack}"
    return "\n".join(out)


class Ops(ast.NodeTransformer):
    """Berry: int / int truncates, % keeps the sign of the dividend."""
    NAMES = {ast.Div: "_div", ast.Mod: "_mod"}

    def visit_List(self, node):
        self.generic_visit(node)
        return ast.Call(ast.Name("BerryList", ast.Load()), [node], [])

    def visit_BinOp(self, node):
        self.generic_visit(node)
        fn = self.NAMES.get(type(node.op))
        if fn:
            return ast.Call(ast.Name(fn, ast.Load()), [node.left, node.right], [])
        return node


def _div(a, b):
    if isinstance(a, int) and isinstance(b, int):
        q = abs(a) // abs(b)
        return q if (a >= 0) == (b >= 0) else -q
    return a / b


def _mod(a, b):
    if isinstance(a, int) and isinstance(b, int):
        return a - b * _div(a, b)
    return math.fmod(a, b)


class BerryList(list):
    def push(self, v):
        self.append(v)

    def remove(self, i):
        del self[i]


class Clock:
    ms = 0


class Rotation:
    calls = 0

    @classmethod
    def next(cls):
        cls.calls += 1


class Store:
    values = {}

    @classmethod
    def get(cls, k):
        return cls.values.get(k)


BUF = [[0] * W for _ in range(H)]


def pixel(x, y, c):
    assert isinstance(x, int) and isinstance(y, int) and isinstance(c, int), (x, y, c)
    assert 0 <= c <= 0xFFFFFF, hex(c)
    if 0 <= x < W and 0 <= y < H:
        BUF[y][x] = c


def rect_fill(x, y, w, h, c):
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            pixel(xx, yy, c)


def circle_fill(cx, cy, r, c):
    for y in range(-r, r + 1):
        for x in range(-r, r + 1):
            if x * x + y * y <= r * r + r * 0.8:
                pixel(cx + x, cy + y, c)


class BMath:
    sin, cos, sqrt, floor, pi = math.sin, math.cos, math.sqrt, math.floor, math.pi

    @staticmethod
    def rand():
        return random.randrange(1 << 30)


def load():
    tree = Ops().visit(ast.parse(translate(open(SRC, encoding="utf-8").read())))
    ast.fix_missing_locations(tree)
    env = dict(math=BMath, size=len, str=str, int=int, float=float, now_ms=lambda: Clock.ms,
               store=Store, rotation=Rotation, pixel=pixel, rect_fill=rect_fill, circle_fill=circle_fill,
               BerryList=BerryList, _div=_div, _mod=_mod)
    exec(compile(tree, "sisi-franz.be", "exec"), env)
    return env["SisiFranz"]()


def frame(d, s, t):
    for row in BUF:
        row[:] = [0] * W
    d.render(s, t)
    return [row[:] for row in BUF]


def image(buf, scale=8):
    img = Image.new("RGB", (W * scale, H * scale), (8, 8, 8))
    px = img.load()
    for y in range(H):
        for x in range(W):
            c = buf[y][x]
            rgb = tuple(max((c >> s) & 255, 14) for s in (16, 8, 0))
            for yy in range(scale - 1):
                for xx in range(scale - 1):
                    px[x * scale + xx, y * scale + yy] = rgb
    return img


def main():
    d = load()
    cmd = sys.argv[1]
    if cmd == "test":
        for s, name in enumerate(d.NAMES):
            for t in range(0, d.LEN[s], 25):
                frame(d, s, t)
            print("ok", name)
        # runtime: always fits, no scene cut off, reasonable pace
        for sec in range(10, 121):
            Store.values["runtime"] = sec
            for _ in range(20):
                d.start()
                assert sec * 700 <= d.total <= sec * 1000, (sec, d.total)
                for sc, slot in zip(d.plan, d.slot):
                    assert 0.7 < d.LEN[sc] / slot < 1.45, (sec, d.plan)
        # one scene per round: each comes exactly once
        Store.values["runtime"] = 12
        d.bag = BerryList()
        seen = []
        for _ in d.NAMES:
            dur = d.duration()
            d.on_show()
            seen += d.plan
            Clock.ms += dur - 1
            calls = Rotation.calls
            d.draw()
            assert Rotation.calls == calls
            Clock.ms += 1
            for _ in range(5):          # move on exactly once at the end
                d.draw()
            assert Rotation.calls == calls + 1
            d.on_hide()
        assert sorted(seen) == list(range(len(d.NAMES))), seen
        assert d.on_button("select") and not d.on_button("left")
        Store.values["scene"] = "ball"
        d.start()
        assert d.plan == [5]
        print("ok flow")
        return
    if cmd == "cover":
        clips = [("walk", 1900, 3500), ("poop", 4500, 5900), ("run", 2400, 3500), ("sleep", 8000, 9000),
                 ("date", 4900, 6700), ("sunset", 4700, 6900)]
        fr = [image(frame(d, d.NAMES.index(n), t), 6) for n, a, b in clips for t in range(a, b, 50)]
        # one shared palette keeps the colours steady and the file small
        strip = Image.new("RGB", (fr[0].width, fr[0].height * len(fr[::6])))
        for i, im in enumerate(fr[::6]):
            strip.paste(im, (0, i * im.height))
        pal = strip.quantize(255)
        fr = [im.quantize(palette=pal, dither=Image.Dither.NONE) for im in fr]
        fr[0].save(f"{HERE}/../cover.gif", save_all=True, append_images=fr[1:], duration=50, loop=0)
        return
    if cmd == "overview":
        at = dict(walk=5200, poop=6900, pee=5000, sniff=9000, run=3000, ball=7600, sleep=8500,
                  butterfly=5000, puddle=3300, date=6000, sunset=6500)
        sh = Image.new("RGB", (2 * 312 + 10, 6 * 106 - 10), (60, 60, 60))
        for i, (n, t) in enumerate(at.items()):
            x = 161 if i == 10 else (i % 2) * 322
            sh.paste(image(frame(d, d.NAMES.index(n), t), 6), (x, i // 2 * 106))
        sh.save(f"{HERE}/../overview.png")
        return
    which = range(len(d.NAMES)) if sys.argv[2] == "all" else [d.NAMES.index(sys.argv[2])]
    for s in which:
        name = d.NAMES[s]
        if cmd == "gif":
            fr = [image(frame(d, s, t)) for t in range(0, d.LEN[s], 50)]
            fr[0].save(f"{HERE}/{name}.gif", save_all=True, append_images=fr[1:], duration=50, loop=0)
        else:
            n = int(sys.argv[3]) if len(sys.argv) > 3 else 12
            a, b = (int(sys.argv[4]), int(sys.argv[5])) if len(sys.argv) > 5 else (0, d.LEN[s] - 1)
            ims = [image(frame(d, s, a + (b - a) * i // (n - 1))) for i in range(n)]
            w, h = ims[0].size
            sh = Image.new("RGB", (w * 3 + 20, (h + 10) * ((n + 2) // 3)), (90, 90, 90))
            for i, im in enumerate(ims):
                sh.paste(im, ((i % 3) * (w + 10), (i // 3) * (h + 10)))
            sh.save(f"{HERE}/{name}.png")


if __name__ == "__main__":
    main()
