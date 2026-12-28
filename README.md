# Sisi + Franz

**A pixel love story with two very long dachshunds, for the AWTRIX clock.** Franz strolls across
the display, sniffs at everything, dreams of bones and sometimes has urgent business to do. And
then he meets Sisi. No text, no data, no purpose: just eleven little scenes that make you smile.

![Some of the scenes](docs/cover.gif)

[![Support on Ko-fi](https://img.shields.io/badge/Ko--fi-support-FF5E5B?logo=kofi&logoColor=white)](https://ko-fi.com/exradice)

## The scenes

| Scene | What happens |
|---|---|
| `walk` | First comes the head, then the body, more body, even more body. A bird, a mouse and a snail ride along |
| `poop` | Three plops, a proud look, and a pile that blinks back |
| `pee` | A blissful stop at the hydrant. A flower grows where the puddle was |
| `sniff` | A scent trail leads to a mole, and to a new friend |
| `run` | Full gallop with flying ears |
| `ball` | Fetched and proudly carried home |
| `sleep` | A yawn, a nap and a dream of a big bone |
| `butterfly` | It lands right on his nose, until he has to sneeze |
| `puddle` | Yellow raincoat, three big jumps, one rainbow |
| `date` | Franz meets Sisi. Noses touch, a heart beats |
| `sunset` | The two of them by the lake, only their silhouettes against the sinking sun |

![All scenes](docs/overview.png)

## Requirements

- **An AWTRIX NG clock with a 52×16 display** (Ulanzi TC002).
- No internet, no account, no Home Assistant needed.

## Setup

1. Create a script in the clock's web interface (*Scripts* tab), for example `SisiFranz`, and
   paste [`sisi-franz.be`](sisi-franz.be). The install name only allows letters, digits, `_`
   and `-`.
2. Done. Sisi and Franz take their turn in the rotation.

The middle button or a knob press starts a new scene.

## Settings

| Setting | Default | Effect |
|---|---|---|
| Time per round | 12 s | The longest time the dachshunds stay before the next app follows, 10 to 120 s. As many whole scenes as fit are shown (12 s = one, 22 s = two), a little faster or slower so that none is cut off |
| Scene | `random` | `random` shuffles all scenes; each plays once before any repeats. Or pick one to always show it |

At the end of a round the script moves the rotation on by itself. If that is not possible, the
last picture stays until its next turn.

## Preview

`docs/preview/render.py` translates `sisi-franz.be` itself to Python and renders GIFs and contact
sheets, so there is no second copy of the drawing code. It needs Pillow.

## AWTRIX Hub

The texts for the script's page on the [AWTRIX Hub](https://awtrix.de/scripts) are in
[`docs/hub.md`](docs/hub.md).

## License

MIT, see [LICENSE](LICENSE).
