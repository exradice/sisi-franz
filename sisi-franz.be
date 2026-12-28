# @name    Sisi + Franz
# @desc    A pixel love story with two very long dachshunds. Eleven little scenes without any text: Franz goes for a walk that never seems to end, poops, pees, sniffs, runs, plays ball, dreams of a bone, meets a butterfly and jumps in puddles. And then there is Sisi. Set how long a round lasts; the scenes adapt their pace, none is cut off, and the next app follows right away. Every scene plays once before any repeats. Middle button or knob press: new scene.
# @author  exradice
# @version 1.0.0
# @display 52x16
# @config runtime number "Time per round" default=12 min=10 max=120 step=1 unit=s help="The longest time the dachshunds stay before the next app follows. As many whole scenes as fit are shown, a little faster or slower so that none is cut off. 12 s = one scene, 22 s = two."
# @config scene select "Scene" default=random options=random,walk,poop,pee,sniff,run,ball,sleep,butterfly,puddle,date,sunset help="random shuffles all scenes. Pick one to always show that scene."

# Sisi + Franz - https://github.com/exradice/sisi-franz
# Copyright (c) 2026 exradice. MIT License.
#
# dog() draws a dachshund from the fields x, len, yr, yf ... (the pose); each scene s_*()
# only sets the pose for the time t in ms. Row 15 is the ground, the paws stand on row 14.
# The preview (docs/preview) translates this very file to Python. That is why it only uses
# simple language features: one statement per line, no ?: and no lambdas.

import math

class SisiFranz
  var NAMES, LEN
  var SIT, BUBBLE, LADY, BIGHEART, BLOOM
  var HEAD, COL, HEART, HYDRANT, BONE, POOP, CLOUD
  var scene, t0, bag, ready
  var plan, begins, slot, total, done   # Course of one round: scenes, start times, lengths in ms
  var flip, now
  # Pose
  var x, len, yr, yf, jy, arch, bob, ph, moving
  var hdx, hdy, eye, ear, tongue, tail, wag, lift, lying, coat, blush
  var lady, c_hi, c_mid, c_lo, c_far, c_paw   # Sisi and the coat colours

  def init()
    self.NAMES = ["walk", "poop", "pee", "sniff", "run", "ball", "sleep", "butterfly", "puddle", "sunset", "date"]
    self.LEN = [10600, 11000, 10600, 11500, 8500, 10000, 13000, 11000, 12000, 12000, 11800]
    # B coat, L light coat, T snout, N nose
    self.HEAD = [
      "..LLLL.....",
      ".LBBBBL....",
      ".BBBBBB....",
      ".BBBBBBTTNN",
      ".BBBBBTTTTN",
      ".BBBBTTTTT.",
      "..BBTTTT..."
    ]
    self.HEART = [".R.R.", "RRRRR", ".RRR.", "..R.."]
    self.HYDRANT = ["..R..", ".RRR.", ".RWR.", "RRRRR", ".RRR.", ".RRR.", "RRRRR"]
    self.BONE = [".K.....K.", "KKK...KKK", ".KKKKKKK.", "KKK...KKK", ".K.....K."]
    self.POOP = ["..P..", ".PQP.", "PPPPP"]
    self.CLOUD = ["...CCC....", ".CCCCCCC..", "CCCCCCCCCC"]
    self.COL = {
      "L": 0xB05A18, "B": 0x8A3A0A, "T": 0xA06028, "N": 0x000000,
      "R": 0xFF1830, "W": 0xFFFFFF, "K": 0xFFE8B0, "O": 0xC8D8FF, "F": 0x283C88, "C": 0x90B8E8, "P": 0x7A3A08, "Q": 0xA85A18
    }
    self.LADY = {"L": 0xDCA45C, "B": 0xB88246, "T": 0x946034, "N": 0x000000}
    self.BIGHEART = [".RR.RR.", "RWRRRRR", "RRRRRRR", ".RRRRR.", "..RRR..", "...R..."]
    self.BLOOM = [".C.C.", "CCCCC", ".CYC.", "CCCCC", ".C.C."]
    self.BUBBLE = [
      "....OOOOO..OOOOO.....",
      "..OOFFFFFOOFFFFFOOO..",
      ".OFFFFFFFFFFFFFFFFFO.",
      "OFFFFFFFFFFFFFFFFFFFO",
      "OFFFFFFFFFFFFFFFFFFFO",
      "OFFFFFFFFFFFFFFFFFFFO",
      ".OFFFFFFFFFFFFFFFFFO.",
      "..OOFFFFOOFFFFFOOOO..",
      "....OOOO..OOOOO......"
    ]
    self.SIT = [
      "......XXXX....",
      ".....XXXXXX...",
      "....XXXXXXXXX.",
      "....XXXXXXXXXX",
      "...XXXXXXXXX..",
      "...XXX.XX.....",
      "...XXX.XXX....",
      "....X.XXXX....",
      ".....XXXXX....",
      "...XXXXXXX....",
      "..XXXXXXXX....",
      ".XXXXXXX.XX...",
      ".XXXXXXXXXXX.."
    ]
    self.scene = 0
    self.t0 = 0
    self.bag = []
    self.ready = false
    self.plan = []
    self.begins = []
    self.slot = []
    self.total = 0
    self.done = false
    self.flip = false
    self.now = 0
    self.reset()
  end

  # ------------------------------------------------------------ Flow
  # next scene: the fixed one or one from the shuffled bag
  def pick()
    var want = "random"
    try
      want = str(store.get("scene"))
    except ..
    end
    for i: 0 .. size(self.NAMES) - 1
      if self.NAMES[i] == want
        self.scene = i
        return i
      end
    end
    if size(self.bag) == 0
      for i: 0 .. size(self.NAMES) - 1
        self.bag.push(i)
      end
    end
    var k = math.rand() % size(self.bag)
    if self.bag[k] == self.scene && size(self.bag) > 1
      k = (k + 1) % size(self.bag)
    end
    self.scene = self.bag[k]
    self.bag.remove(k)
    return self.scene
  end

  # plan a round: whole scenes, their pace adapted to the running time
  def start()
    var budget = 12000
    try
      budget = int(real(store.get("runtime")) * 1000)
    except ..
    end
    if budget < 10000
      budget = 10000
    end
    if budget > 120000
      budget = 120000
    end
    var n = (budget + 3000) / 11000
    if n < 1
      n = 1
    end
    self.plan = []
    self.begins = []
    self.slot = []
    var sum = 0
    for i: 0 .. n - 1
      var sc = self.pick()
      self.plan.push(sc)
      sum += self.LEN[sc]
    end
    # a lot of time left and even the longest scene (13 s) would fit: one more
    if budget - sum * 5 / 4 > 2000 && (sum + 13000) * 5 <= budget * 7
      var extra = self.pick()
      self.plan.push(extra)
      sum += self.LEN[extra]
      n += 1
    end
    # at most a quarter slower, otherwise rather finish early
    var goal = budget
    if goal > sum * 5 / 4
      goal = sum * 5 / 4
    end
    self.total = 0
    for i: 0 .. n - 1
      var d = int(real(self.LEN[self.plan[i]]) * goal / sum)
      self.begins.push(self.total)
      self.slot.push(d)
      self.total += d
    end
    self.done = false
    self.t0 = now_ms()
  end

  # on_show() and duration() are both called when the app appears; the first one plans
  def prepare()
    if !self.ready
      self.start()
      self.ready = true
    end
  end

  def on_show()
    self.prepare()
    self.t0 = now_ms()
    self.done = false
  end

  def on_hide()
    self.ready = false
  end

  def duration()
    self.prepare()
    return self.total
  end

  def on_button(btn)
    if btn != "select"
      return false
    end
    self.start()
    return true
  end

  def on_knob(ev)
    if ev != "press"
      return false
    end
    self.start()
    return true
  end

  def draw()
    var e = now_ms() - self.t0
    if e >= self.total
      # Round over: move on. If that is not possible, the last picture stays until
      # the app gets its next turn.
      e = self.total - 1
      if !self.done
        self.done = true
        rotation.next()
      end
    end
    var i = size(self.plan) - 1
    while i > 0 && e < self.begins[i]
      i -= 1
    end
    var sc = self.plan[i]
    var t = int(real(e - self.begins[i]) * self.LEN[sc] / self.slot[i])
    if t >= self.LEN[sc]
      t = self.LEN[sc] - 1
    end
    self.render(sc, t)
  end

  def render(s, t)
    self.now = t
    self.flip = false
    self.reset()
    if s == 0
      self.s_walk(t)
    elif s == 1
      self.s_poop(t)
    elif s == 2
      self.s_pee(t)
    elif s == 3
      self.s_sniff(t)
    elif s == 4
      self.s_run(t)
    elif s == 5
      self.s_ball(t)
    elif s == 6
      self.s_sleep(t)
    elif s == 7
      self.s_butterfly(t)
    elif s == 8
      self.s_puddle(t)
    elif s == 9
      self.s_sunset(t)
    else
      self.s_meet(t)
    end
  end

  # ------------------------------------------------------------ Helpers
  def rd(v)
    return int(v + 1000.5) - 1000
  end

  def p(px, py, c)
    var xx = self.rd(px)
    if self.flip
      xx = 51 - xx
    end
    pixel(xx, self.rd(py), c)
  end

  def dim(c, pc)
    var r = ((c >> 16) & 0xFF) * pc / 100
    var g = ((c >> 8) & 0xFF) * pc / 100
    var b = (c & 0xFF) * pc / 100
    return (r << 16) | (g << 8) | b
  end

  # 0..1 between the times a and b, eased
  def ease(t, a, b)
    if t <= a
      return 0.0
    end
    if t >= b
      return 1.0
    end
    var u = real(t - a) / (b - a)
    return u * u * (3 - 2 * u)
  end

  # 0..1 linear
  def lin(t, a, b)
    if t <= a
      return 0.0
    end
    if t >= b
      return 1.0
    end
    return real(t - a) / (b - a)
  end

  def osc(t, period)
    return math.sin(t * 6.2832 / period)
  end

  def spr(img, x, y, pc)
    self.spr_col(img, x, y, pc, self.COL)
  end

  def spr_col(img, x, y, pc, cols)
    for r: 0 .. size(img) - 1
      var row = img[r]
      for c: 0 .. size(row) - 1
        var ch = row[c]
        if ch != "."
          var col = cols[ch]
          if pc < 100
            col = self.dim(col, pc)
          end
          self.p(x + c, y + r, col)
        end
      end
    end
  end

  # ------------------------------------------------------------ Scenery
  # top/bot: sky at the top and bottom, grass: ground colour, sc: scroll distance
  def world(top, bot, grass, sc)
    for y: 0 .. 14
      var r = ((top >> 16) & 0xFF) + (((bot >> 16) & 0xFF) - ((top >> 16) & 0xFF)) * y / 14
      var g = ((top >> 8) & 0xFF) + (((bot >> 8) & 0xFF) - ((top >> 8) & 0xFF)) * y / 14
      var b = (top & 0xFF) + ((bot & 0xFF) - (top & 0xFF)) * y / 14
      rect_fill(0, y, 52, 1, (r << 16) | (g << 8) | b)
    end
    var s = int(sc)
    for x: 0 .. 51
      var k = (x + s) % 13
      var c = grass
      if k % 3 == 0
        c = self.dim(grass, 70)
      end
      pixel(x, 15, c)
      if k == 4 || k == 11 || k == 8
        # blades of grass sway in the wind
        var h = x + self.rd(0.8 * math.sin(self.now / 600.0 + x * 0.5))
        pixel(h, 14, self.dim(grass, 60))
      end
    end
  end

  # row of hills that reaches down to the ground
  def hills(base, amp, freq, sc, c)
    for x: 0 .. 51
      var y = base + self.rd(amp * math.sin((x + sc) * freq))
      rect_fill(x, y, 1, 15 - y, c)
    end
  end

  # distant tree, the crown sways a little
  def tree(x, y, c, trunk)
    var sw = self.rd(0.7 * math.sin(self.now / 900.0 + x))
    rect_fill(int(x), y + 2, 1, 13 - y, trunk)
    circle_fill(int(x) + sw, y, 2, c)
    pixel(int(x) + sw - 1, y - 1, self.dim(c, 140))
    pixel(int(x) + sw, y + 1, self.dim(c, 70))
  end

  # distant bird, flaps its wings
  def gull(x, y, c)
    var up = 0
    if (self.now / 220 + int(x) / 9) % 2 == 0
      up = 1
    end
    self.p(x - 1, y - up, c)
    self.p(x, y, c)
    self.p(x + 1, y - up, c)
  end

  # distant house: smoke, lit window
  def house(x, wall, roof, win)
    rect_fill(x, 9, 7, 6, wall)
    rect_fill(x - 1, 8, 9, 1, roof)
    rect_fill(x, 7, 7, 1, roof)
    rect_fill(x + 1, 6, 5, 1, roof)
    rect_fill(x + 5, 4, 1, 3, wall)
    rect_fill(x + 1, 10, 2, 2, win)
    rect_fill(x + 4, 11, 2, 4, roof)
    for i: 0 .. 2
      var a = ((self.now + i * 800) % 2400) / 2400.0
      self.p(x + 5 + a * 4 + math.sin(a * 7), 3 - a * 4, self.dim(0x8090A0, int(70 - a * 50)))
    end
  end

  def clouds(sc, pc)
    var a = self.now / 450.0 + sc * 0.12
    self.spr(self.CLOUD, 56 - (a + 16) % 66, 1, pc)
    self.spr(self.CLOUD, 56 - (a * 0.6 + 52) % 66, 0, pc * 2 / 3)
  end

  # Day: sky, sun with rays, clouds, two rows of hills, trees, birds.
  # sc: scroll distance, v: variant (other hills and trees for each scene)
  def day(sc, v)
    self.world(0x082858, 0x1C6080, 0x20A028, sc)
    self.sun(47 - v % 3 * 4, 3)
    self.clouds(sc, 45)
    self.hills(10, 1.7, 0.17, v * 9 + sc * 0.15, 0x0C4440)
    for i: 0 .. 2
      var tx = 57 - (sc * 0.4 + v * 11 + i * 23) % 69
      self.tree(tx, 7 + (i + v) % 2, 0x146030, 0x302818)
    end
    self.hills(13, 0.9, 0.23, v * 5 + sc * 0.6, 0x10501C)
    var g = self.now / 160.0 + v * 17
    self.gull(g % 90 - 4, 3 + math.sin(self.now / 700.0), 0x90B0C8)
    self.gull(g % 90 - 9, 5 + math.sin(self.now / 700.0), 0x7090A8)
    self.repaint_ground(0x20A028, sc)
  end

  def repaint_ground(c, sc)
    var s = int(sc)
    for x: 0 .. 51
      if (x + s) % 13 % 3 == 0
        pixel(x, 15, self.dim(c, 70))
      else
        pixel(x, 15, c)
      end
      if (x + s) % 6 == 2
        pixel(x + self.rd(0.8 * math.sin(self.now / 600.0 + x * 0.5)), 14, self.dim(c, 75))
      end
    end
  end

  # twinkling stars
  def stars(n, ymax)
    for i: 0 .. n - 1
      pixel((i * 23 + 5) % 52, (i * 7) % ymax, self.dim(0xA0A8FF, 50 + int(40 * math.sin(self.now / 500.0 + i * 2))))
    end
  end

  # fireflies float and pulse
  def fireflies(n)
    for i: 0 .. n - 1
      var pc = int(90 * math.sin(self.now / 450.0 + i * 1.9))
      if pc > 10
        self.p((i * 19 + 7) % 52 + 2.5 * math.sin(self.now / 900.0 + i), 9 + i % 4 + 1.5 * math.sin(self.now / 700.0 + i * 2), self.dim(0xD8FF40, pc))
      end
    end
  end

  # hot-air balloon
  def balloon(x, y)
    for r: 0 .. 4
      var w = 2
      if r == 0 || r == 4
        w = 1
      end
      for k: -w .. w
        var c = 0xC04040
        if k == 0 || k == 2 || k == -2
          c = 0xC09030
        end
        self.p(x + k, y + r, c)
      end
    end
    self.p(x, y + 6, 0x805020)
  end

  # 5x5 blossom around (x, y), stem down to the ground
  def flower(x, y, c)
    var sw = self.rd(0.7 * math.sin(self.now / 800.0 + x))
    self.p(x + sw, y + 3, 0x20A028)
    for yy: y + 4 .. 14
      self.p(x, yy, 0x20A028)
    end
    self.p(x + 1, 14, 0x20A028)
    for r: 0 .. 4
      for k: 0 .. 4
        var ch = self.BLOOM[r][k]
        if ch == "C"
          self.p(x - 2 + k + sw, y - 2 + r, c)
        elif ch == "Y"
          self.p(x - 2 + k + sw, y - 2 + r, 0xFFD020)
        end
      end
    end
  end

  def sun(x, y)
    # the rays turn slowly
    for i: 0 .. 7
      var a = i * 0.7854 + self.now / 2500.0
      pixel(self.rd(x + 4 * math.cos(a)), self.rd(y + 4 * math.sin(a)), 0x806020)
    end
    circle_fill(x, y, 2, 0xE0A010)
    pixel(x, y, 0xFFE060)
  end

  # rising heart, age 0..1
  def heart(x, y, age)
    if age <= 0 || age >= 1
      return
    end
    self.spr(self.HEART, x + math.sin(age * 9), y - age * 10, 100)
  end

  def butterfly(x, y, t)
    var auf = (t / 110) % 2
    self.p(x, y, 0xFFFFFF)
    self.p(x, y + 1, 0xC0C0C0)
    if auf == 0
      self.p(x - 1, y - 1, 0xFF50D0)
      self.p(x + 1, y - 1, 0xFF50D0)
      self.p(x - 1, y, 0xFF50D0)
      self.p(x + 1, y, 0xFF50D0)
      self.p(x - 1, y + 1, 0x9040FF)
      self.p(x + 1, y + 1, 0x9040FF)
    else
      self.p(x, y - 1, 0xFF50D0)
    end
  end

  # ------------------------------------------------------------ Dachshund
  def reset()
    self.x = 5.0        # rear end
    self.len = 22       # body length without the head
    self.yr = 0.0       # rear lower (+) or higher (-)
    self.yf = 0.0       # chest lower/higher
    self.jy = 0.0       # whole dog in the air (-)
    self.arch = 0.0     # arched back, pixels upwards
    self.bob = 0        # body 1 pixel higher while walking
    self.ph = 0.0       # step phase in turns
    self.moving = false
    self.hdx = 0.0      # head relative to the chest
    self.hdy = 0.0
    self.eye = 0        # 0 open, 1 closed, 2 strained, 3 happy, 4 dizzy
    self.ear = 0        # 0 hanging, 1 bouncing, 2 flying back
    self.tongue = false
    self.tail = 1       # 0 down, 1 slanted up, 2 straight up
    self.wag = 0.0      # swing -1..1
    self.lift = 0.0     # hind leg raised 0..1
    self.lying = false
    self.coat = false
    self.blush = true
    self.lady = false
    self.c_hi = 0xB05A18
    self.c_mid = 0x8A3A0A
    self.c_lo = 0x9C5820
    self.c_far = 0x481C06
    self.c_paw = 0xB07434
  end

  # Sisi: cream coat, bow, eyelashes
  def make_lady()
    self.lady = true
    self.c_hi = 0xDCA45C
    self.c_mid = 0xB88246
    self.c_lo = 0x9C6C38
    self.c_far = 0x603A1C
    self.c_paw = 0xD8AC70
  end

  # walking: steps match the distance, the straight body bobs as a whole
  def step(t)
    self.moving = true
    self.ph = (self.x + 200) / 7.0
    if math.sin(self.ph * 6.2832) > 0.2
      if self.len > 40
        self.hdy = 1.0
      else
        self.bob = 1
      end
    end
    self.ear = 1
    self.wag = self.osc(t, 260)
  end

  # top edge of the body in column i
  def top(i)
    var u = real(i) / (self.len - 1)
    var y = 9 + self.jy + self.yr + (self.yf - self.yr) * u
    y -= self.arch * math.sin(u * 3.1416)
    return self.rd(y) - self.bob
  end

  def leg(i, phase, far)
    var c = self.c_mid
    var paw = self.c_paw
    if far
      c = self.c_far
      paw = 0x70481C
    end
    var dx = 0
    var up = 0
    if self.moving
      var a = (self.ph + phase) * 6.2832
      dx = self.rd(1.4 * math.sin(a))
      if math.cos(a) > 0.35
        up = 1
      end
    end
    var y0 = self.top(i) + 4
    var y1 = self.rd(14 + self.jy) - up
    if y1 > 14
      y1 = 14
    end
    var lx = self.x + i + dx
    var y = y0
    while y < y1
      self.p(self.x + i, y, c)
      self.p(self.x + i + 1, y, c)
      y += 1
    end
    if y1 >= y0
      self.p(lx, y1, paw)
      self.p(lx + 1, y1, paw)
    end
  end

  def dog(t)
    var L = self.len
    var x = self.x
    var n = L - 1
    # tail
    var ty = self.top(1)
    var w = self.wag
    if self.tail == 0
      self.p(x - 1, ty + 2, self.c_mid)
      self.p(x - 2, ty + 3, self.c_mid)
      self.p(x - 3, ty + 3 - self.rd((w + 1) / 2), self.c_hi)
    elif self.tail == 1
      self.p(x, ty, self.c_mid)
      self.p(x - 1, ty - 1, self.c_mid)
      self.p(x - 2 + w * 0.6, ty - 2, self.c_mid)
      self.p(x - 2 + w * 1.4, ty - 3, self.c_hi)
    else
      self.p(x, ty, self.c_mid)
      self.p(x, ty - 1, self.c_mid)
      self.p(x + w * 0.6, ty - 2, self.c_mid)
      self.p(x + w * 1.4, ty - 3, self.c_hi)
    end
    # legs on the far side
    if !self.lying
      self.leg(4, 0.5, true)
      self.leg(n - 2, 0.0, true)
    end
    # body, column by column
    for i: 0 .. n
      var sx = self.rd(x + i)
      if sx >= -1 && sx <= 52
        var y = self.top(i)
        var a = 0
        var b = 3
        if i == 0
          a = 1
          b = 2
        end
        for k: a .. b
          var c = self.c_mid
          if k == 0
            c = self.c_hi
          elif k == 3
            c = self.c_lo
          end
          if self.coat && i > 2 && i < n - 1
            c = 0xFFC800
            if k == 0
              c = 0xFFE050
            elif k == 3
              c = 0xC08000
            end
          end
          self.p(x + i, y + k, c)
        end
      end
    end
    # legs on the near side
    if self.lying
      var ly = self.top(1) + 3
      self.p(x + 2, 14, self.c_paw)
      self.p(x + 3, 14, self.c_paw)
      self.p(x + n - 1, 14, self.c_paw)
      self.p(x + n, 14, self.c_paw)
      self.p(x + n + 1, 14, self.c_paw)
    else
      if self.lift > 0.1
        # hind leg stretched out to the side
        var yy = self.top(1) + 3
        self.p(x + 1, yy, self.c_hi)
        self.p(x, yy - self.lift, self.c_hi)
        self.p(x - 1, yy - self.lift * 1.6, self.c_hi)
        self.p(x - 2, yy - self.lift * 2, self.c_paw)
        self.p(x - 3, yy - self.lift * 2, self.c_paw)
        self.p(x - 1, yy - self.lift * 0.6, self.c_mid)
      else
        self.leg(1, 0.0, false)
      end
      self.leg(n - 4, 0.5, false)
    end
    self.head(t)
  end

  def head(t)
    var n = self.len - 1
    var hx = self.rd(self.x + n - 2 + self.hdx)
    var by = self.top(n)
    var hy = self.rd(by - 6 + self.hdy)
    # neck
    var y = hy + 5
    while y < by + 2
      for k: 0 .. 2
        self.p(hx + 1 + k, y, self.c_mid)
      end
      y += 1
    end
    # collar
    var band = 0xFF1830
    if self.lady
      band = 0xB030FF
    end
    if self.hdy < 3
      for k: 0 .. 3
        self.p(hx + 1 + k, hy + 7, band)
      end
      self.p(hx + 4, hy + 8, 0xFFE040)
    end
    if self.lady
      self.spr_col(self.HEAD, hx, hy, 100, self.LADY)
      # eyelashes
      self.p(hx + 6, hy + 1, 0x000000)
      self.p(hx + 4, hy + 1, 0x000000)
    else
      self.spr(self.HEAD, hx, hy, 100)
    end
    if self.blush
      self.p(hx + 4, hy + 5, 0xFF5858)
    end
    # tongue
    if self.tongue
      self.p(hx + 7, hy + 6, 0xFF4070)
      self.p(hx + 7, hy + 7, 0xFF4070)
    end
    # eye
    var e = self.eye
    if e == 0 && (t % 2700) < 130
      e = 1
    end
    if e == 0
      self.p(hx + 4, hy + 2, 0xFFFFFF)
      self.p(hx + 5, hy + 2, 0x000000)
      self.p(hx + 4, hy + 3, 0x000000)
      self.p(hx + 5, hy + 3, 0x000000)
    elif e == 1
      self.p(hx + 4, hy + 3, 0x000000)
      self.p(hx + 5, hy + 3, 0x000000)
    elif e == 2
      self.p(hx + 4, hy + 1, 0x000000)
      self.p(hx + 5, hy + 2, 0x000000)
      self.p(hx + 4, hy + 3, 0x000000)
    elif e == 3
      self.p(hx + 3, hy + 3, 0x000000)
      self.p(hx + 4, hy + 2, 0x000000)
      self.p(hx + 5, hy + 2, 0x000000)
      self.p(hx + 6, hy + 3, 0x000000)
    else
      if (t / 150) % 2 == 0
        self.p(hx + 4, hy + 2, 0xFFFFFF)
        self.p(hx + 5, hy + 3, 0xFFFFFF)
        self.p(hx + 5, hy + 2, 0x000000)
        self.p(hx + 4, hy + 3, 0x000000)
      else
        self.p(hx + 5, hy + 2, 0xFFFFFF)
        self.p(hx + 4, hy + 3, 0xFFFFFF)
        self.p(hx + 4, hy + 2, 0x000000)
        self.p(hx + 5, hy + 3, 0x000000)
      end
    end
    # ear
    var c1 = 0x3C1604
    var c2 = 0x562408
    if self.lady
      c1 = 0x6C3410
      c2 = 0x884A1C
    end
    if self.ear == 2
      var f = (t / 90) % 2
      for k: 0 .. 4
        self.p(hx + 2 - k, hy + 1 + ((k + f) % 2) * (k / 2), c2)
        self.p(hx + 2 - k, hy + 2 + ((k + f) % 2) * (k / 2), c1)
      end
    else
      var s = 0
      if self.ear == 1 && math.sin(self.ph * 6.2832) > 0
        s = 1
      end
      for k: 0 .. 5
        self.p(hx + 1 - s * (k / 3), hy + 1 + k, c1)
        self.p(hx + 2 - s * (k / 3), hy + 1 + k, c2)
        if k > 1 && k < 5
          self.p(hx - s * (k / 3), hy + 1 + k, c1)
        end
      end
    end
    # bow
    if self.lady
      for k: 0 .. 2
        self.p(hx + 1, hy - 1 + k, 0xFF40A0)
        self.p(hx + 5, hy - 1 + k, 0xFF40A0)
      end
      for k: 2 .. 4
        self.p(hx + k, hy, 0xFF40A0)
      end
      self.p(hx + 3, hy, 0xFFC0E0)
    end
    # rain hat
    if self.coat
      for k: 1 .. 7
        self.p(hx + k, hy, 0xFFC800)
      end
      for k: 2 .. 5
        self.p(hx + k, hy - 1, 0xFFE050)
      end
    end
  end

  # tip of the nose (for things that happen on or in front of it)
  def nose_x()
    return self.rd(self.x + self.len - 3 + self.hdx) + 10
  end

  def nose_y()
    return self.rd(self.top(self.len - 1) - 6 + self.hdy) + 3
  end

  # ------------------------------------------------------------ Scenes
  # 0: endlessly long Franz, with passengers on his back
  def s_walk(t)
    self.day(0, 0)
    self.balloon(4 + t / 700.0, 1 + 0.8 * math.sin(t / 900.0))
    self.flower(8, 10, 0xFF60A0)
    self.flower(39, 10, 0xFFFFFF)
    self.len = 84
    self.x = -96 + t * 0.0142
    self.step(t)
    self.tongue = true
    self.dog(t)
    # a mouse and a snail travel along
    var my = self.top(24) - 1
    self.p(self.x + 23, my, 0xFF90A0)
    for k: 24 .. 26
      self.p(self.x + k, my, 0xA0A0B0)
    end
    self.p(self.x + 25, my - 1, 0xA0A0B0)
    self.p(self.x + 26, my - 1, 0xFFB0C0)
    self.p(self.x + 27, my, 0xFF90A0)
    for k: 61 .. 65
      self.p(self.x + k, my, 0xC0C060)
    end
    self.p(self.x + 65, my - 1, 0xC0C060)
    self.p(self.x + 66, my - 2, 0xC0C060)
    self.p(self.x + 61, my - 1, 0xD050A0)
    self.p(self.x + 62, my - 1, 0xFF80D0)
    self.p(self.x + 63, my - 1, 0xD050A0)
    self.p(self.x + 62, my - 2, 0xD050A0)
    # bird in the middle of the back, hops now and then
    var i = 44
    var bx = self.x + i
    var by = self.top(i) - 1
    var h = t % 1500
    if h < 300
      by -= 2 * math.sin(h * 3.1416 / 300)
    end
    self.p(bx, by, 0x30A0FF)
    self.p(bx + 1, by, 0x30A0FF)
    self.p(bx - 1, by - 1, 0x1060D0)
    self.p(bx, by - 1, 0x30A0FF)
    self.p(bx + 1, by - 1, 0x80D0FF)
    self.p(bx + 1, by - 2, 0x80D0FF)
    self.p(bx + 2, by - 2, 0x000000)
    self.p(bx + 2, by - 1, 0x80D0FF)
    self.p(bx + 3, by - 1, 0xFFB000)
    self.p(bx + 1, by - 3, 0x80D0FF)
    self.p(bx + 2, by - 3, 0x80D0FF)
  end

  # 1: the poop
  def s_poop(t)
    self.day(0, 1)
    self.flower(47, 10, 0xFFFFFF)
    self.len = 20
    self.x = 14.0
    self.tail = 2
    if t < 2600
      self.x = -34 + 48 * self.lin(t, 0, 2600)
      self.step(t)
      self.tail = 1
    elif t < 3300
      # a quick look around
      self.wag = self.osc(t, 300)
      self.hdx = -self.ease(t, 2700, 2900)
    elif t < 6500
      var q = self.ease(t, 3300, 3700) - self.ease(t, 6200, 6500)
      self.yr = 1.6 * q
      self.arch = 2.4 * q
      self.eye = 2
      if t < 6000
        self.x += 0.6 * ((t / 70) % 2)
        self.hdy = 1.0
      else
        self.eye = 3
      end
    elif t < 8100
      # proudly scratching the grass
      self.eye = 3
      self.tail = 1
      self.wag = self.osc(t, 220)
      self.yr = -0.6
      self.moving = false
      for i: 0 .. 6
        var a = ((t + i * 110) % 450) / 450.0
        self.p(self.x - 1 - a * (6 + i % 4), 13 - (7 + i % 3) * a * (1 - a) * 3, 0x30B030)
      end
    else
      self.x = 14 + 52 * self.lin(t, 8100, 11300)
      self.step(t)
      self.tongue = true
      self.eye = 3
    end
    # the pile grows: three plops
    var hx = 9
    var n = 0
    for i: 0 .. 2
      var tp = 4200 + i * 650
      if t >= tp && t < tp + 220
        self.p(12 - self.lin(t, tp, tp + 220), 12 + 2 * self.lin(t, tp, tp + 220), 0xA85A18)
      elif t >= tp + 220
        n += 1
      end
    end
    for r: 0 .. n - 1
      for c: 0 .. 4
        var ch = self.POOP[2 - r][c]
        if ch != "."
          self.p(hx - 2 + c, 14 - r, self.COL[ch])
        end
      end
    end
    if n == 3
      # steam and a face
      if (t % 1900) > 140
        self.p(hx - 1, 14, 0xFFFFFF)
        self.p(hx + 1, 14, 0xFFFFFF)
      end
      for i: 0 .. 1
        var a = ((t + i * 700) % 1400) / 1400.0
        self.p(hx - 1 + i * 2 + math.sin(a * 6), 11 - a * 5, self.dim(0x90B070, int(90 - a * 60)))
      end
    end
    if t >= 6500 && t < 8100
      var kick = (t / 110) % 2
      self.dog(t)
      self.p(self.x - kick, 13, 0xB05A18)
      self.p(self.x - 1 - kick, 14 - kick, 0xB07434)
    else
      self.dog(t)
    end
  end

  # 2: peeing at the hydrant, then a flower grows
  def s_pee(t)
    self.day(0, 3)
    self.house(24, 0x504038, 0x702820, 0xA08030)
    self.repaint_ground(0x20A028, 0)
    self.spr(self.HYDRANT, 3, 8, 100)
    self.len = 22
    self.x = 16.0
    # puddle
    var pud = self.lin(t, 4000, 6800) * 6
    for i: 0 .. 6
      if i < pud
        self.p(8 + i, 15, 0xC8A000)
      end
    end
    if t < 2900
      self.x = -34 + 50 * self.lin(t, 0, 2900)
      self.step(t)
    elif t < 3400
      self.hdx = -self.ease(t, 2900, 3100)
      self.wag = self.osc(t, 300)
    elif t < 7300
      self.lift = self.ease(t, 3400, 3800) - self.ease(t, 7000, 7300)
      self.eye = 3
      self.tail = 2
      self.wag = self.osc(t, 700) * 0.6
      if t > 3900 && t < 6900
        # the jet, an arc to the hydrant
        for i: 0 .. 8
          var a = (i + (t % 160) / 160.0) / 9.0
          var c = 0xFFE020
          if (i + t / 160) % 3 == 0
            c = 0xFFF8A0
          end
          self.p(15 - a * 7, 11 - 6 * a * (1 - a) + a * a * 3, c)
        end
      end
    elif t < 7900
      self.wag = self.osc(t, 200)
      self.eye = 3
    else
      self.x = 16 + 50 * self.lin(t, 7900, 10800)
      self.step(t)
      self.tongue = true
    end
    self.dog(t)
    # flower out of the puddle
    if t > 8400
      var g = self.lin(t, 8400, 9200) * 4
      if g > 0.5
        self.p(11, 14, 0x20B030)
      end
      if g > 1.5
        self.p(11, 13, 0x20B030)
        self.p(12, 13, 0x20B030)
      end
      if g > 2.5
        self.p(11, 12, 0x20B030)
      end
      if g > 3.5
        self.flower(11, 9, 0xFF50A0)
      elif g > 2.8
        self.p(10, 11, 0xFF50A0)
        self.p(11, 11, 0xFF50A0)
        self.p(12, 11, 0xFF50A0)
        self.p(11, 10, 0xFF50A0)
      end
    end
  end

  # 3: sniffing, the trail leads to a mole
  def s_sniff(t)
    self.world(0x101850, 0x503868, 0x207818, 0)
    self.stars(6, 5)
    self.hills(10, 1.6, 0.15, 4, 0x182848)
    for i: 0 .. 4
      self.tree(3 + i * 11, 6 + i % 2, 0x104838, 0x201818)
    end
    self.hills(13, 0.8, 0.3, 0, 0x0C3820)
    self.repaint_ground(0x207818, 0)
    self.fireflies(7)
    self.len = 24
    # scent trail
    for i: 0 .. 8
      var dx = 2 + i * 5
      if dx > self.x_sniff(t) + 32 && dx < 40
        self.p(dx + math.sin(t / 300.0 + i), 13 - (i % 2), self.dim(0xE080FF, 55 + int(35 * math.sin(t / 200.0 + i))))
      end
    end
    # molehill
    for k: 0 .. 6
      self.p(44 + k, 14, 0x6A3A14)
      if k > 0 && k < 6
        self.p(44 + k, 13, 0x7A4418)
      end
    end
    var m = self.ease(t, 6300, 6600)
    if m > 0
      var my = self.rd(13 - m * 5)
      var yy = my
      while yy < 13
        for k: 0 .. 4
          if yy > my || (k > 0 && k < 4)
            self.p(45 + k, yy, 0x8078B0)
          end
        end
        yy += 1
      end
      self.p(46, my + 1, 0x000000)
      self.p(48, my + 1, 0x000000)
      self.p(45, my + 2, 0xFF80A0)
      self.p(44, my + 2, 0xFF80A0)
    end
    self.x = self.x_sniff(t)
    if t < 6200
      var going = self.x_sniff(t + 60) - self.x > 0.1
      if going
        self.step(t)
      end
      self.ear = 0
      self.wag = self.osc(t, 240)
      self.yf = 1.0
      self.hdy = 5.0
      if (t / 130) % 3 == 0
        self.hdy = 4.0
      end
      # little sniffing clouds
      if !going && (t / 130) % 3 == 0
        self.p(self.nose_x() + 1, 13, 0xC0C0D0)
        self.p(self.nose_x() + 2, 12, 0x808090)
      end
    elif t < 7100
      # startled: a hop with flying ears
      var u = self.lin(t, 6450, 6900)
      self.jy = -5 * u * (1 - u) * 2
      self.x -= 3 * u
      self.ear = 2
      self.tail = 2
      self.hdy = 5 * (1 - self.ease(t, 6300, 6500))
    else
      # friendship: nose to nose
      var v = self.ease(t, 7300, 8000)
      self.x += -3 + 8 * v
      self.hdy = 3 * v
      self.wag = self.osc(t, 170)
      self.yr = 0.4 * self.osc(t, 170)
      if t > 8100
        self.eye = 3
      end
    end
    self.dog(t)
    self.heart(39, 4, self.lin(t, 8200, 9900))
    self.heart(43, 4, self.lin(t, 9500, 11200))
  end

  # walks in three stages and sniffs in between
  def x_sniff(t)
    var s = -38 + 18 * self.ease(t, 0, 1500) + 13 * self.ease(t, 2300, 3500)
    return s + 14 * self.ease(t, 4300, 5700)
  end

  # 4: running, the landscape flies by
  def s_run(t)
    var sc = t * 0.055
    self.day(sc, 2)
    # fence far back, only a little brighter than the meadow
    rect_fill(0, 12, 52, 1, 0x28583C)
    for i: 0 .. 4
      rect_fill(60 - (int(sc * 0.6) + i * 14) % 70, 11, 1, 3, 0x346448)
    end
    var g = t / 420.0
    var a = g * 6.2832
    self.x = -40 + 46 * self.ease(t, 0, 1800) + 62 * self.ease(t, 6300, 8400)
    var s = math.sin(a)
    self.len = 23 + self.rd(3 * s)
    self.x -= 1.5 * s
    self.arch = 0.8 - 0.8 * s
    self.jy = -1.3 - 1.3 * s
    self.yr = -0.5 * math.cos(a)
    self.yf = 0.5 * math.cos(a)
    self.ear = 2
    self.tongue = true
    self.tail = 1
    self.wag = math.cos(a)
    self.eye = 3
    # gallop: front and hind legs stretch in opposite directions
    self.gallop(s, t)
    # dust
    for i: 0 .. 6
      var d = ((t + i * 90) % 560) / 560.0
      self.p(self.x - 1 - d * 11, 14 - d * (1 + i % 4), self.dim(0xC0A070, int(80 - d * 70)))
    end
  end

  def gallop(s, t)
    var n = self.len - 1
    var gy = 14 + self.jy * 0.6
    var i = 0
    while i < 4
      var far = i % 2 == 1
      var c = self.c_mid
      var c2 = self.c_paw
      if far
        c = self.c_far
        c2 = 0x70481C
      end
      var bx = 1 + i
      var dir = -s
      if i > 1
        bx = n - 5 + i
        dir = s
      end
      # leg slanted from the hip to the paw
      var y0 = self.top(bx) + 3
      var y = y0
      while y < gy
        var q = dir * 3 * (y - y0) / (gy - y0)
        self.p(self.x + bx + q, y, c)
        self.p(self.x + bx + q + 1, y, c)
        y += 1
      end
      self.p(self.x + bx + dir * 3, gy, c2)
      self.p(self.x + bx + dir * 3 + 1, gy, c2)
      i += 1
    end
    self.lying = false
    self.dog_air(t)
  end

  # body and head without the normal legs
  def dog_air(t)
    self.lift = 0.0
    var n = self.len - 1
    var x = self.x
    var ty = self.top(1)
    self.p(x, ty, self.c_mid)
    self.p(x - 1, ty, self.c_mid)
    self.p(x - 2, ty - 1 + self.wag * 0.6, self.c_mid)
    self.p(x - 3, ty - 1 + self.wag * 1.4, self.c_hi)
    for i: 0 .. n
      var y = self.top(i)
      if i > 0
        self.p(x + i, y, self.c_hi)
        self.p(x + i, y + 3, self.c_lo)
      end
      self.p(x + i, y + 1, self.c_mid)
      self.p(x + i, y + 2, self.c_mid)
    end
    self.head(t)
  end

  def ball(x, y, t)
    self.p(x, y, 0xFF3030)
    self.p(x + 1, y, 0xFF3030)
    self.p(x, y + 1, 0xFF3030)
    self.p(x + 1, y + 1, 0xFF3030)
    if (t / 120) % 2 == 0
      self.p(x, y, 0xFFFFFF)
    else
      self.p(x + 1, y + 1, 0xFFFFFF)
    end
  end

  # 5: fetching the ball and proudly bringing it back
  def s_ball(t)
    self.day(0, 4)
    self.balloon(34 - t / 900.0, 1 + 0.8 * math.sin(t / 900.0))
    self.flower(25, 10, 0xFF9020)
    if t < 4600
      # the ball bounces ahead
      var bx = -6 + t * 0.028
      var h = (t % 700) / 700.0
      self.ball(bx, 13 - 32 * h * (1 - h), t)
      self.x = -62 + t * 0.028
      var s = math.sin(t / 420.0 * 6.2832)
      self.len = 23 + self.rd(2 * s)
      self.arch = 0.8 - 0.8 * s
      self.jy = -1 - s
      self.yr = -0.5 * math.cos(t / 420.0 * 6.2832)
      self.yf = -self.yr
      self.ear = 2
      self.tongue = true
      self.wag = s
      if t > 700
        self.gallop(s, t)
      end
    else
      # way back mirrored, with a short stop for the audience
      self.flip = true
      self.len = 24
      self.x = -37 + 45 * self.lin(t, 4500, 7000) + 54 * self.lin(t, 8000, 10000)
      if t < 7000 || t > 8000
        self.step(t)
        self.hdy -= 1
      else
        self.wag = self.osc(t, 150)
        self.yr = 0.5 * self.osc(t, 150)
        self.hdy = -1
      end
      self.eye = 3
      self.tail = 2
      self.dog(t)
      self.ball(self.nose_x() - 1, self.nose_y() + 1, 0)
      if t >= 7000
        self.heart(39, 5, self.lin(t, 7050, 8300))
      end
    end
  end

  # 6: sleeping and dreaming of a bone
  def s_sleep(t)
    self.world(0x040828, 0x101C50, 0x0C5020, 0)
    self.stars(10, 8)
    # shooting star
    var f = t % 5200
    if f > 3300 && f < 3900
      var a = (f - 3300) / 600.0
      for k: 0 .. 4
        self.p(6 + a * 34 - k * 1.6, a * 6 - k * 0.3, self.dim(0xFFFFFF, 90 - k * 18))
      end
    end
    circle_fill(31, 3, 2, 0xE0D8A0)
    pixel(32, 2, 0xB0A878)
    pixel(30, 4, 0xB0A878)
    self.hills(11, 1.5, 0.16, 3, 0x0C1C40)
    self.house(42, 0x282848, 0x381830, 0xE0A030)
    self.hills(14, 0.6, 0.3, 0, 0x082C18)
    self.repaint_ground(0x0C5020, 0)
    self.fireflies(5)
    self.len = 25
    self.x = 5.0
    if t < 2700
      self.x = -38 + 43 * self.lin(t, 0, 2700)
      self.step(t)
    else
      var d = self.ease(t, 3500, 4300)
      self.yr = 2 * d
      self.yf = 2 * d
      if t < 3500
        # yawn
        self.eye = 1
        self.hdy = -1.0
        self.tongue = true
      else
        self.hdy = 4 * self.ease(t, 4000, 4900)
        self.eye = 1
      end
      if t > 4000
        self.lying = true
        self.tail = 0
        self.wag = -1.0
      end
      if t > 5000
        # breathing, the tail wags in the dream
        self.arch = 0.8 + 0.7 * math.sin((t - 5000) / 520.0)
        if t > 7600 && t < 11800
          self.wag = self.osc(t, 320)
        end
      end
    end
    self.dog(t)
    if t > 5200
      if t < 7300 || t > 11900
        for i: 0 .. 1
          var a = ((t + i * 900) % 1800) / 1800.0
          self.zzz(37 + a * 5, 7 - a * 7, int(100 - a * 70))
        end
      else
        # dream bubble
        var b = self.ease(t, 7300, 7800) - self.ease(t, 11500, 11900)
        self.bubble(b)
      end
    end
  end

  # dream bubble: cloud with a bright edge, two small bubbles lead to the head
  def bubble(b)
    if b > 0.1
      self.p(27, 9, 0xD0DCFF)
    end
    if b > 0.3
      rect_fill(23, 8, 2, 2, 0xD0DCFF)
    end
    if b < 0.5
      return
    end
    self.spr(self.BUBBLE, 1, 0, 100)
    if b > 0.8
      self.spr(self.BONE, 7, 2, 100)
    end
  end

  def zzz(x, y, pc)
    var c = self.dim(0xC0D0FF, pc)
    for k: 0 .. 3
      self.p(x + k, y, c)
      self.p(x + k, y + 3, c)
    end
    self.p(x + 2, y + 1, c)
    self.p(x + 1, y + 2, c)
  end

  # 7: butterfly on the nose, a sneeze, hopping after it
  def s_butterfly(t)
    self.day(0, 5)
    self.flower(4, 10, 0xFFFFFF)
    self.flower(49, 10, 0xFF60A0)
    self.flower(43, 11, 0xFF9020)
    self.len = 24
    self.x = 5.0
    var bx = 0.0
    var by = 0.0
    if t < 2600
      self.x = -36 + 41 * self.lin(t, 0, 2600)
      self.step(t)
    elif t < 6900
      self.wag = self.osc(t, 380)
      if t > 4300 && t < 6200
        # keep very still and squint
        self.eye = 4
        if t < 5200
          self.eye = 0
        end
        self.wag = 0.0
      end
      if t >= 6200 && t < 6500
        self.eye = 1
        self.hdy = -1.0
        self.hdx = -1.0
      elif t >= 6500 && t < 6900
        self.eye = 2
        self.hdy = 2.0
        self.hdx = 1.0
        self.ear = 2
      end
    elif t < 7500
      self.wag = self.osc(t, 200)
      self.tongue = true
    else
      # hopping after it
      self.x = 5 + 56 * self.lin(t, 7500, 10900)
      self.step(t)
      var h = ((t - 7500) % 620) / 620.0
      self.jy = -14 * h * (1 - h)
      self.ear = 2
      self.tongue = true
      self.eye = 3
    end
    self.dog(t)
    # path of the butterfly
    var nx = 36
    var ny = 4
    if t < 4300
      var u = self.ease(t, 900, 4300)
      bx = 56 - 20 * u + 4 * math.sin(t / 330.0) * (1 - u)
      by = 1 + 3 * u + 2.5 * (1 - u) * (1 + math.sin(t / 210.0)) / 2
    elif t < 6500
      bx = 36
      by = 4 + self.hdy
    else
      var u = self.lin(t, 6500, 9300)
      bx = 36 + 32 * u + 3 * math.sin(t / 260.0) * self.lin(t, 6500, 7000)
      by = 4 - 2 * u + 1.6 * math.sin(t / 190.0)
    end
    self.butterfly(bx, by, t)
    # sneeze
    if t >= 6500 && t < 7000
      var a = self.lin(t, 6500, 7000)
      for i: 0 .. 4
        self.p(39 + a * (4 + i * 2), 8 + a * (i * 2 - 3), self.dim(0xA0E0FF, int(100 - a * 80)))
      end
    end
  end

  # 8: yellow raincoat, puddle jumping, rainbow
  def s_puddle(t)
    var clearing = self.ease(t, 7800, 9000)
    self.world(0x142030, 0x2C4458, 0x207830, 0)
    if clearing > 0
      # rainbow
      var cols = [0xFF2020, 0xFF9000, 0xFFF000, 0x20E040, 0x2080FF, 0x9030FF]
      for xx: 0 .. int(51 * clearing)
        var dx = (xx - 25.5) / 26.0
        var yy = 7 - int(7 * math.sqrt(1.01 - dx * dx))
        for k: 0 .. 5
          self.p(xx, yy + k, self.dim(cols[k], 30))
        end
      end
    end
    if clearing < 1
      self.spr(self.CLOUD, 6 - 24 * clearing, 0, 60)
      self.spr(self.CLOUD, 22, 0 - 5 * clearing, 50)
      self.spr(self.CLOUD, 38 + 22 * clearing, 0, 60)
      for i: 0 .. 15
        if i >= clearing * 16
          var ry = (t / 28 + i * 7) % 16
          if ry > 2
            self.p((i * 17 + 3) % 52, ry, 0x5090D8)
          end
        end
      end
    end
    self.hills(11, 1.5, 0.16, 8, 0x103038)
    self.tree(4, 7, 0x14482C, 0x282018)
    self.tree(47, 6, 0x14482C, 0x282018)
    self.house(33, 0x383844, 0x502028, 0xB08830)
    self.hills(14, 0.6, 0.3, 0, 0x104820)
    self.repaint_ground(0x207830, 0)
    # puddle
    for k: 0 .. 25
      var c = 0x2050A0
      if (k + t / 200) % 7 == 0
        c = 0x60A0E0
      end
      self.p(13 + k, 15, c)
    end
    self.coat = true
    self.len = 22
    self.x = 9.0
    var splash = -1.0
    if t < 2600
      self.x = -34 + 43 * self.lin(t, 0, 2600)
      self.step(t)
    elif t < 6500
      # three jumps
      var q = (t - 2600) % 1300
      if q < 300
        self.yr = self.ease(q, 0, 300)
        self.yf = self.yr
      elif q < 850
        var u = self.lin(q, 300, 850)
        self.jy = -12 * u * (1 - u)
        self.ear = 2
        self.eye = 3
        self.tongue = true
      else
        self.eye = 3
        self.yr = 1 - self.ease(q, 850, 1100)
        self.yf = self.yr
        splash = self.lin(q, 850, 1300)
      end
      self.wag = self.osc(t, 200)
    elif t < 7000
      self.wag = self.osc(t, 250)
    elif t < 8300
      # shaking: the whole dog vibrates
      self.eye = 1
      self.x += 0.8 * self.osc(t, 110)
      self.hdx = -self.osc(t, 110)
      self.ear = 2
      for i: 0 .. 13
        var a = ((t + i * 57) % 400) / 400.0
        var sx = self.x + (i * 11) % 30
        self.p(sx + (i % 5 - 2) * 2 * a, 8 - 6 * a + 5 * a * a, self.dim(0x80D0FF, int(100 - a * 70)))
      end
    elif t < 9000
      self.wag = self.osc(t, 220)
      self.eye = 3
    else
      self.x = 9 + 51 * self.lin(t, 9000, 11900)
      self.step(t)
      self.tongue = true
      self.eye = 3
    end
    self.dog(t)
    if splash >= 0 && splash < 1
      for i: 0 .. 11
        var v = i - 5.5
        var sy = 14 - (10 + i % 3 * 5) * splash * (1 - splash) * 1.6
        self.p(25 + v * (1.6 + 3 * splash), sy, 0x70C0FF)
      end
    end
  end

  # 9: the two of them at the lake at sunset, only their silhouettes
  def blend(c1, c2, u)
    var a = (c1 >> 16) & 0xFF
    var b = (c1 >> 8) & 0xFF
    var c = c1 & 0xFF
    a += int((((c2 >> 16) & 0xFF) - a) * u)
    b += int((((c2 >> 8) & 0xFF) - b) * u)
    c += int(((c2 & 0xFF) - c) * u)
    return (a << 16) | (b << 8) | c
  end

  def s_sunset(t)
    var u = self.ease(t, 0, 11000)
    var top = self.blend(0x583080, 0x0C0830, u)
    var low = self.blend(0xF07818, 0x802048, u)
    self.world(top, low, 0x000000, 0)
    if u > 0.45
      for i: 0 .. 7
        var pc = int((u - 0.45) * (90 + 60 * math.sin(t / 400.0 + i * 2)))
        self.p((i * 19 + 3) % 52, (i * 5) % 6, self.dim(0xE0E0FF, pc))
      end
    end
    # drifting streaks of cloud
    for i: 0 .. 2
      var cx = (t / 380.0 + i * 24) % 72 - 14
      for k: 0 .. 9 - i
        self.p(cx + k, 2 + i * 2, self.blend(0xFF9868, 0x602050, u))
      end
    end
    # the sun sinks behind the horizon (row 11)
    var sy = 5.0 + 7.5 * u
    for y: 0 .. 10
      for x: 18 .. 33
        var dx = x - 25.5
        var dy = y - sy
        if dx * dx + dy * dy <= 38
          pixel(x, y, self.blend(0xFFD840, 0xFF4818, u))
        end
      end
    end
    # seagulls
    self.gull(t / 170.0 - 6, 3 + math.sin(t / 600.0), 0x301030)
    self.gull(t / 170.0 - 12, 5 + math.sin(t / 600.0), 0x301030)
    # lake with a glittering reflection
    for y: 11 .. 14
      rect_fill(0, y, 52, 1, self.blend(0x803050, 0x180C38, u))
      var w = 4 + (y - 11)
      for x: 0 .. 51
        var glit = math.sin(x * 1.7 + y * 2.3 + t / 260.0)
        if x > 25 - w && x < 26 + w
          if glit > -0.3
            pixel(x, y, self.blend(0xFFB040, 0xD04028, u))
          end
        elif glit > 0.86
          pixel(x, y, self.blend(0xE07850, 0x603060, u))
        end
      end
    end
    # the shore as a silhouette
    rect_fill(0, 15, 52, 1, 0x0C0410)
    # they move closer until their noses touch
    var near = 2 * self.ease(t, 4200, 5600)
    self.sitting(9 + near, t, false)
    self.flip = true
    self.sitting(9 + near, t + 170, true)
    self.flip = false
    self.heart(24, 5, self.lin(t, 5900, 7900))
    self.heart(24, 5, self.lin(t, 8300, 10300))
  end

  # sitting dachshund as a silhouette
  def sitting(x, t, lady)
    var c = 0x0C0410
    var img = self.SIT
    for r: 0 .. size(img) - 1
      var row = img[r]
      for k: 0 .. size(row) - 1
        if row[k] == "X"
          self.p(x + k, 2 + r, c)
        end
      end
    end
    # the tail wags on the ground
    var w = self.osc(t, 620)
    self.p(x, 14, c)
    self.p(x - 1, 14, c)
    self.p(x - 2, 13.5 - 0.6 * w, c)
    self.p(x - 3, 12.8 - 1.4 * w, c)
    if lady
      # the bow gives Sisi away
      self.p(x + 3, 1, 0x902858)
      self.p(x + 3, 3, 0x902858)
      self.p(x + 4, 2, 0x902858)
      self.p(x + 5, 1, 0x902858)
      self.p(x + 5, 2, 0x902858)
    end
  end

  # 10: Franz meets Sisi
  def s_meet(t)
    self.world(0x201058, 0x803060, 0x188038, 0)
    self.stars(8, 6)
    self.hills(10, 1.6, 0.17, 6, 0x401858)
    self.tree(3, 6, 0x302050, 0x201030)
    self.tree(49, 7, 0x302050, 0x201030)
    self.hills(13, 0.8, 0.25, 2, 0x183830)
    self.repaint_ground(0x188038, 0)
    # petals float down
    for i: 0 .. 6
      var a = ((t + i * 730) % 5100) / 5100.0
      self.p((i * 17 + 4) % 52 + 6 * a + 1.5 * math.sin(a * 12 + i), a * 14, 0xC06088)
    end
    self.flower(26, 10, 0xFF6080)
    # he comes from the left, she from the right (mirrored), their noses meet in the middle
    var near = self.ease(t, 4300, 5000)
    var leave = self.lin(t, 8900, 12400)
    # Sisi
    self.make_lady()
    self.len = 16
    if t < 8600
      self.flip = true
      self.x = -30 + 29 * self.lin(t, 200, 2900) + 3 * near
      if t > 200 && t < 2900
        self.step(t)
      elif t > 4300 && t < 5000
        self.step(t)
      else
        self.wag = self.osc(t, 420)
        # flutters her eyelashes
        if t > 3300 && t < 4300 && (t / 160) % 2 == 0
          self.eye = 1
        end
      end
    else
      # turned around, she leads the way
      self.x = 27 + 62 * leave
      if t > 8900
        self.step(t)
      end
    end
    self.tail = 2
    if t > 5200
      self.eye = 3
    end
    self.dog(t)
    self.flip = false
    # Franz
    self.reset()
    self.len = 16
    self.x = -30 + 29 * self.lin(t, 0, 2700) + 3 * near
    if t < 2700
      self.step(t)
      self.tongue = true
    elif t < 3900
      # jumps for joy
      var u = self.lin(t, 2900, 3400)
      self.jy = -10 * u * (1 - u)
      self.ear = 0
      if u > 0 && u < 1
        self.ear = 2
      end
      self.tail = 2
      self.wag = self.osc(t, 140)
    elif t < 4300 || t > 5000
      self.tail = 2
      self.wag = self.osc(t, 150)
      self.yr = 0.5 * self.osc(t, 150)
    else
      self.step(t)
    end
    if t > 5200
      self.eye = 3
    end
    if t > 8900
      self.x = 2 + 62 * leave
      self.yr = 0.0
      self.step(t)
      self.tongue = true
    end
    self.dog(t)
    # kiss: a big beating heart, then small ones rise
    if t > 5300 && t < 8600
      if t < 5500 || (t % 700) < 220
        self.spr(self.HEART, 24, 0, 100)
      else
        self.spr(self.BIGHEART, 23, 0, 100)
      end
    elif t >= 8900
      for i: 0 .. 2
        self.heart(self.x + 6 - i * 9, 5, self.lin(t, 9100 + i * 700, 10500 + i * 700))
      end
    end
  end
end

return SisiFranz()
