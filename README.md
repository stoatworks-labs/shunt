# Shunt

> **AI-assisted project.** This codebase was created with [Claude](https://claude.com/claude-code)
> (Anthropic), directed and reviewed by a human author. Both plugins load and run in
> **Resolume Arena 7.27.1**: the v0.2.0 Windows build went through a real Arena on 2026-09-23,
> before release, on software rendering. As of v0.2.1 both have had their **preset menus checked
> in Arena 7.29 on macOS**, which sets values and reads them back rather than looking at the
> picture. v0.2.1 on Windows: both plugins load, register and draw in Arena 7.27.1, checked with this release's build on a virtual machine with no graphics card, and all 20 presets are listed and recall exactly. Everything else is measured by an offline harness that
> drives the real plugin code without a host and checks, in pixels, where the shapes land, how
> far apart they stand, how long they stand still and which one's on top. Nothing here has been
> used in a show yet, so check it in your own rig before you trust it in one. The full rundown is
> under [Status](#status).

Shapes slide in from an edge, bank up a set distance apart, stand for a moment and then get
drawn off again, a bit like wagons in a siding. It's a pair of FFGL plugins for
[Resolume](https://resolume.com) Arena and Avenue, for animated masks and for chroma
animations driving a pixel map.

The [project page](https://stoatworks-labs.com/software/shunt/) has the downloads, the [user guide](https://stoatworks-labs.com/software/shunt/guide/) and the video.

![Twelve shaded discs banked up against the head of the queue, hue spread along the train](docs/hero.png)

<sub>Twelve discs in from the left, overlapping by a third of their own thickness, with the
hue spread along the train: one arriving on its own, three closing up and eight standing.
Rendered by `shtest`, the offline harness.</sub>

**[Try it in your browser](https://shunt-demo.stoatworks-labs.com/)**: both plugins' own
shaders in WebGL2 over a port of the queue, with every control and all seven presets, and
nothing to install.

[![Shunt — shapes that queue up and bank up, for Resolume](docs/video-thumb.png)](https://www.youtube.com/watch?v=m0wPwxjA5ls)

*[Watch it](https://www.youtube.com/watch?v=m0wPwxjA5ls) (50 seconds): the caterpillar
forming with the newest on top, Dwell swept from one end of the dial to the other, a ladder
whose 72-pixel gap was measured off the take at 72.00, the mask cutting the train into a clip,
and the close from the other edge. It's all the plugin's own output. An FFGL plugin doesn't
have a window to film, so the footage comes from this repo's own harness (`shtest --pipe`,
driven by a cue sheet) rather than a screen recording. The clip is one of Resolume's own
bundled demos.*

<!-- downloads:start -->

## Download

**[v0.2.0](https://github.com/stoatworks-labs/shunt/releases/tag/v0.2.0)** — prebuilt for macOS and Windows. Pick your platform:

<details>
<summary><b>macOS</b> — Universal (Apple Silicon + Intel)</summary>

| Build | Download | Size |
| --- | --- | --- |
| Universal (Apple Silicon + Intel) · .dmg disk image | [`shunt-0.2.0-macos-universal.dmg`](https://github.com/stoatworks-labs/shunt/releases/download/v0.2.0/shunt-0.2.0-macos-universal.dmg) | 766 KB |
| Universal (Apple Silicon + Intel) · .zip archive | [`shunt-macos-universal.zip`](https://github.com/stoatworks-labs/shunt/releases/latest/download/shunt-macos-universal.zip) | 686 KB |

</details>

<details>
<summary><b>Windows</b> — x64</summary>

| Build | Download | Size |
| --- | --- | --- |
| x64 · .exe installer | [`shunt-0.2.0-windows-x86_64-setup.exe`](https://github.com/stoatworks-labs/shunt/releases/download/v0.2.0/shunt-0.2.0-windows-x86_64-setup.exe) | 296 KB |
| x64 · .zip archive | [`shunt-windows-x86_64.zip`](https://github.com/stoatworks-labs/shunt/releases/latest/download/shunt-windows-x86_64.zip) | 363 KB |

</details>

All builds, checksums and release notes: [github.com/stoatworks-labs/shunt/releases](https://github.com/stoatworks-labs/shunt/releases).

macOS builds are signed and notarised and open normally. The Windows builds are unsigned, so SmartScreen warns once.

<!-- downloads:end -->

## Where it came from

I didn't come up with this one. A Resolume operator described it: pick a shape, pick an edge,
and it slides in that far and stops for a moment. The next one comes in behind it and stops a
set distance back. They bank up, overlapping, until the first one's wait is over and it carries
on off the far side, then the next, and the next. *Like a caterpillar made of shapes*, in their
words.

Everything below grows out of that description, including the two things it left open: which
of two overlapping shapes is on top, and what happens when the queue's emptying from the front
while it's still filling from the back.

## What 0.2.0 added, from the first night in a real rig

The operator who asked for it had it running within hours of 0.1.0 and sent back six notes.
All six made it into 0.2.0:

| They said | What it is now |
| --- | --- |
| *"Mask Mode in Output doesn't seem to do anything"* | It didn't — in the **source**. 0.1.0 declared Mask Mode and Mix on both plugins and ignored both in `SW Shunt`. Now the source's Mask Mode is **Over / Matte / Inverse Matte**, and Mix fades its whole output. [Output](#output) |
| *"invert colours so I can use the moving shapes as masks"* | **Matte** is white shapes on opaque black, **Inverse Matte** black on white — for another layer to key against. |
| *"change the Y value for each set of objects so that the next set doesn't overlap the previous"* | **Lanes**: Step moves each new set a set distance across, rolling over from one edge to the other; Random puts it on a random lane never closer than one shape to the last. [Lanes](#lanes) |
| *"Drop shadows ;o)"* | **Shadow**, **Shadow Distance**, **Shadow Blur**, falling away from the Light. [Shadows](#shadows) |
| *"load an image … a folder of images … a sprite sheet"* | **Image**, with **Image From** Single / Folder / Sprite Sheet and **Pick** Same / Random / In Order. [Pictures on the shapes](#pictures-on-the-shapes) |
| *"Ring with 0.9 outline and 0.56 roundness makes a weird thing that I like"* | That look is now the **Bullseye** preset. |

Nothing old has moved. Every control 0.1.0 had keeps its id, the new ones are declared after
them, and each new one defaults to off, so a 0.1.0 composition opens looking the way it did.
One thing does look different: **the shading's light is now fixed on the screen**. In 0.1.0 it
turned with each shape, so a train coming in from the top was lit from the side, and with a
drop shadow cast from the same Light control that would've been obvious straight away.

## Two plugins

| | |
|---|---|
| **SW Shunt** | A generator. The train over its own background. |
| **SW Shunt Mask** | An effect. The same train over — or cut into — the incoming clip. |

FFGL resolves one `plugMain` per binary, so a source and an effect have to be two bundles
rather than one bundle with two entries. They ship together.

## Dwell is one dial, not two modes

The bit that needed deciding was what happens when the queue's emptying from the front while
it's still filling from the back. It would've been easy to ship that as two modes, *stack up,
then release* and *keep moving*, but that would have been wrong, because they're the same
mechanism at either end of one slider:

| Dwell | What you see |
|---|---|
| **Low** | Shapes cross slowly. The head is still leaving as the fourth one arrives; the train never stands complete. |
| **High** | Shapes cross fast. The whole train is standing before the head moves at all, then it peels off one at a time. |

You can get anywhere in between, and nothing in the code branches on it. The harness measures
both ends: at Dwell 10% there's no phase where the whole train is standing, and there's always
one shape leaving while another arrives. At 90% it's the other way round.

## The gap, in both units

You can set the spacing between standing shapes two ways, because neither one can do the
other's job:

- **Thickness**: a multiple of the shape's own extent *along the direction of travel*. At
  exactly 1 they stand edge to edge. Below that, each one's leading edge overlaps the trailing
  edge of the one in front, which is what turns a row into a caterpillar. Change Size and the
  train still looks right.
- **Pixels**: an absolute count, measured along the direction of travel. This is the one for a
  pixel map. A 64-pixel gap measures 64.00 px at 1080p and 64.00 px at 720p, so it lands on a
  fixture pitch rather than somewhere near it.

## Newest on top

The shape that arrived most recently is drawn over the ones in front of it, so a shape sliding
in passes *over* the standing queue. The draw order rotates as the phase moves on, because
which slot is newest turns over once per release. A fixed order would look right for one frame
in eight and wrong for the rest.

`Blend` **Max** is the exception, on purpose. A channel-wise maximum is commutative, so under
it there's no "on top" at all. That's the right trade for a mask, where two overlapping white
shapes should stay white, and the wrong one for a caterpillar, which is why **Over** is the
default.

## Why the procession never drifts

A shape's place is a pure function of (slot, phase). There's no queue object that shapes get
pushed onto and popped off, and no "has the one in front left yet?" test. It doesn't even look
at the previous frame. Nothing's integrated, so no error builds up and nothing slows down when
the show gets heavy, which matters when the output's driving a lighting rig rather than a
screen.

That all hangs on one choice: the slide speed is worked out from the other settings rather
than set. Making it `(1 + 2·margin) / (1 − Dwell)` makes every shape's run one cycle long
*whatever slot it stands at*, because a shape that stands near the back has a short run in and
a long run out to match. So `Count` shapes released one per `1/Count` of a cycle tile the cycle
with nothing left over: there are always that many in play, there's never a hole in the
procession, and two shapes never want the same slot.

It's also why beat sync comes free. Phase is just a number, so `Sync` swaps the host clock for
the host's bar position and the whole train locks to the track with no separate code path. Set
it to `Manual` and the Phase parameter is the only thing driving it, so you can hand it to
Resolume's own BPM-synced animation, a keyframe or a MIDI fader.

## Shapes

![The eight primitives](docs/shapes.png)

Circle, Square, Triangle, Hexagon, Star, Cross, Ring and Bar, each with **Stretch**,
**Angle**, **Roundness**, **Outline**, **Softness** and **Shade**. **Bar** is the "line" from
the original request: stretch it, turn it a quarter turn and it's a rung across the train.

**Angle** is measured from the direction of travel, not from the frame. A Bar at 0° is a dash
pointing the way it's going and at 90° it's a rung, and changing which edge the train comes in
from doesn't make you dial it in again.

`Softness` at zero gives a hard edge, which is what you want for pixel mapping. With a
feathered edge, a fixture sitting on the boundary reads a half-brightness colour that was
never in the design.

The gap in **Thickness** units is measured on the shape as it's actually drawn, so the same
setting gives a tight train of bars and a wide one of discs. That's the sheet above.

## Sides

![The four entry sides](docs/sides.png)

**Left**, **Right**, **Top** and **Bottom**. `Travel` and a pixel `Gap` are both measured
along the direction of travel, so the numbers mean the same thing whichever you pick. `Across`
puts the run wherever you want it on the other axis, and reaches past both edges so you can
layer two instances.

## Output

### In `SW Shunt Mask`: four mask modes

`SW Shunt Mask` has four ways of combining the train with the clip:

| Mode | Result |
|---|---|
| **Over** | Shapes drawn on top, in their own colours. |
| **Reveal** | The clip shows **only** where the shapes are. |
| **Hide** | The clip shows **everywhere except** the shapes. |
| **Colourise** | The clip, tinted by the shape colour, inside the shapes. |

Colourise needs a **Colour Mode** other than White to do anything you can see. Against a white
shape colour it's arithmetically identical to Reveal.

**Mix** fades the effect against the untouched clip.

### In `SW Shunt`: a matte

The source hasn't got a clip to mask, so the same **Mask Mode** control draws a matte for
another layer to key against:

| Mode | Result |
| --- | --- |
| **Over** | The train in its own colours, over the Background. |
| **Matte** | White shapes on opaque black — whatever the colour, shading, Blend or shadow say. |
| **Inverse Matte** | Black shapes on opaque white. |

Coverage, opacity, Softness and a picture's alpha all still apply, so a soft edge is a soft
edge in the matte too. **Mix** fades the source's whole output to transparent as one picture,
through the blend's constant factor, so overlapping shapes fade by just as much as the
background behind them.

The element values line up with the effect's (Reveal is Matte, Hide is Inverse Matte), so a
composition moved from one plugin to the other lands on the matching mode.

## Lanes

A **set** is one cycle's worth of shapes, `Count` of them. With **Lanes** off, every set runs
along `Across`, and at settings where the next set arrives while the last one's still
standing, the two run straight through each other.

| Lanes | Each new set |
| --- | --- |
| **Off** | on `Across`, as in 0.1.0 |
| **Step** | `Lane Step` further across than the last — −50% to +50% of the frame — rolling over from one edge to the other |
| **Random** | on a random lane, never closer to the last set than one shape's own width |

Both wrap inside the band where a whole shape stays on the frame, so rolling over puts the
shape fully back on rather than half off the far edge.

There's still no state. A shape's set is `floor( phase − slot / Count )`, and its lane is a
function of that number, Random included. Each set moves half the band plus a jitter of at
most `½ − s` either way, where `s` is the shape's width as a share of the band, so two sets in
a row are always between `s` and `1 − s` apart round the wrap. A random walk would have been a
running sum, which is state. A set only changes lane at the instant its shape is released from
off-stage, where nobody can see it.

## Shadows

![Shaded discs in a hue spread, each casting a soft shadow down onto the grey background and onto the disc it has slid over](docs/shadows.png)

**Shadow** is the opacity, **Shadow Distance** the offset in multiples of the shape's radius
and **Shadow Blur** the feather. They fall away from the **Light** control in the Shading
group, which is the same light the shading uses, so the highlight and the shadow agree.

Each shadow is drawn in the same instanced draw as its shape, just before it (two instances
per shape), so a shadow falls on the older shapes the new one has slid over and never on its
own shape. Drawing all the shadows first would put every shadow under every shape, and the
overlap this whole plugin is about would go flat.

There are no shadows in **Hide**, whose blend would punch them out of the clip as a second,
offset set of holes, and none in a **matte**.

## Pictures on the shapes

![Rounded squares each carrying a random cell of a four-cell sprite sheet, two sets on two Random lanes, with drop shadows](docs/image.png)

**Image** is a file. **Image From** says what to do with it:

| Image From | |
| --- | --- |
| **Single** | the whole picture on every shape |
| **Folder** | every image in the chosen file's folder — sorted by name, up to 36 — one per shape |
| **Sprite Sheet** | the picture cut into **Columns** × **Rows** |

**Pick** says which one each shape gets: **Same** (the one **Sprite** names, wrapping past the
end), **Random** (its own, chosen when it's released) or **In Order** (the next one along from
the shape before, starting at Sprite). A shape keeps its picture for its whole run. **Image
Mix** blends the picture against the shape's own colour. The colour tints the picture, so
White leaves it as it is.

Each picture is cropped to its largest centred square, because a shape is drawn over a square:
a 16:9 photo on a circle comes out as a circle cut from the middle of the photo, not an
ellipse of the whole thing. The picture turns with **Angle** and not with the entry side, so
it stays upright whichever edge the train comes in from.

Columns, Rows and Sprite are integer controls you can type a number into. A sprite sheet is
somebody else's grid, and a slider that keeps landing either side of 5 is no way to read one.

## Presets in Resolume's preset menu

**Resolume's own preset menu** (the dropdown at the top of the source's or the effect's panel)
has ten from v0.2.1, in both SW Shunt and SW Shunt Mask. Seven are Shunt's own Preset rows,
**Caterpillar**, **Conveyor**, **Stacking Up**, **Ladder Fall**, **Ticker**, **Shingle** and
**Bullseye**, which also set the Preset control so the two agree; like the Preset control,
they leave Light, Lanes and the shadow controls as you set them. Three the control doesn't
have set the sliders with Preset on Custom. **Rain** is thin pale-blue bars falling from the
top in random lanes; **Shadowed Tiles** is shaded, rounded squares in a spread of colours,
casting soft shadows on a dark grey background (on the Mask, onto the clip); **Staircase** is
hue-cycling squares stepping up the frame lane by lane.

There's nothing to install: the first time Arena or Avenue loads each plugin, it writes its own
into `Documents/Resolume Arena/Presets/Sources/SW Shunt/` or
`Documents/Resolume Arena/Presets/Video Effects/SW Shunt Mask/` (Avenue's own folder in Avenue)
before Resolume reads that folder. Loaded anywhere but Resolume, it writes nothing. They leave
Sync, Phase, Across, Gap Units, Mask Mode, Mix and the Image controls alone, and on the Mask
Arena's Opacity too. Shunt only replaces a preset it wrote and you haven't changed: edit one
and yours stays, delete one and it stays gone. Delete a plugin's folder to get all of its back,
or set `STOATWORKS_ARENA_PRESETS=off` to stop it writing anything.

## Build

```bash
git clone --recursive https://github.com/stoatworks-labs/shunt
cd shunt
cmake -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build
cmake --install build      # straight into Resolume's plugin folder
```

Needs CMake 3.15+ and a C++17 compiler. The Resolume FFGL SDK comes in as a
submodule; on Windows, GLEW comes from vcpkg.

Both plugins are in every download. Drop them into
`~/Documents/Resolume Arena/Extra Effects` (or the Avenue equivalent) and
restart Resolume.

## Status

**v0.2.1, and still early days.** v0.2.1 adds the
[preset menu](#presets-in-resolumes-preset-menu) and fixes four things a host sees:

- **See-through backgrounds keep their colour.** Resolume reads a source's pixels as straight
  colour, and v0.2.0's SW Shunt handed it premultiplied ones, so with Background Alpha or Mix
  below 1 a white background at 50% came out mid-grey and every soft edge over transparency
  had a dark fringe. When anything is see-through, SW Shunt now hands Resolume straight colour
  through one extra full-frame pass, under half a millisecond at 4K. Opaque pictures draw
  exactly as before. SW Shunt Mask, an effect, stays premultiplied, as Resolume expects.
- **Motion stays smooth however long the machine's been up.** The phase was a single-precision
  number, and Resolume's clock counts from start-up: after a day, shapes jumped about 4 px at
  1080p (Beat and Bar up to 19 px), and after ten days thousands. It's double precision all
  the way now.
- **SW Shunt Mask's Opacity is now Shape Opacity.** It had the same name as Resolume's own
  Opacity on every effect, so one of the two couldn't be reached from the panel, the REST API
  or Companion. A composition saved with the old name keeps its value. SW Shunt keeps its
  Opacity: a source has no Opacity of Resolume's to clash with.
- **Resolume's drawing state is handed back, and the log appears.** v0.2.0 forced the drawing
  state to fixed values at the end of each frame and left a different blend function behind,
  and a host that left face culling on lost every shape. Shunt now saves Resolume's state,
  draws with depth, scissor and culling off, and puts back exactly what it found. The log
  folder was made through a shell, which broke on a home folder with an apostrophe in it; it's
  made directly now.

Everything in the first table is measured by
`tools/verify.sh` on an Apple M4 Max running macOS 26.4.1: a fresh universal Release build,
then actual frames rendered and measured:

| Check | What it proves |
| --- | --- |
| `shtest --tile` | every shape's run is exactly one cycle long, and the runs tile the cycle: **92 slot runs across 9 configurations**, including a queue of 40 that overruns the frame and a gap of zero |
| `shtest --place` | **27 shapes** landed within **1.5 px** of an independent prediction, across 4 entry sides and 5 aspect ratios. Shapes that overlap or straddle an edge are skipped and counted, because a centroid cannot answer for them — `--gap` and `--order` cover those |
| `shtest --gap` | five bars set to a gap of one thickness render as **one run 48.9 px long against 5 × 9.72 predicted**; a 64 px gap measures **64.00 px at both 1080p and 720p, worst error 0.00 px**; a half-thickness gap merges into one run of 24.3 px against 24.3 predicted |
| `shtest --travel` | the head of the queue stops **1536.1 px** into a 1920 px frame where Travel 80% predicts 1536.0 — 8 configurations, all within 0.2 px |
| `shtest --dwell` | a standing shape stands for **23, 119 and 215 frames of 240** where Dwell 10%, 50% and 90% predict 24, 120 and 216. At 10% the train never stands complete and something is always leaving while something arrives; at 90% it is the other way round |
| `shtest --order` | the newer of two overlapping shapes is the one you see, measured by colour in the overlap at **13 overlaps across 5 phases** — after the draw order has rotated as well as before |
| `shtest --round` | circles stay round to **0.00%** and correctly sized to 0.01%, at 1:1, 16:9, portrait and 2.39:1 |
| `shtest --mask` | each of the 4 mask modes does what it says, measured inside a shape and outside it, against a clip captured rather than predicted |
| `shtest --matte` | the source's Over, Matte and Inverse Matte on the picture, with the shape red, shaded, shadowed and Added and the background half-transparent grey — a matte throws all of it away. Mix 0.5 halves the whole composite, shape and background alike |
| `shtest --lanes` | every shape of a set on one lane at every phase, in both modes and on both axes; Step exactly one step per set for 440 sets, wrapping inside the frame; Random never closer than one shape between consecutive sets over **5,500 sets** at four sizes, using the whole band; lanes change nothing along the track; **20 shapes** on Random lanes rendered within 1.5 px of the solver |
| `shtest --shadow` | the shadow falls away from the light at three angles and lies under its own shape; Shadow 0 is **pixel-identical** to the picture before shadows existed; Hide draws none |
| `shtest --image` | a quadrant image upright from the left, top and right, and a quarter turn at Angle 0.25; each cell of a 4×1 sheet clean to its edge (no bleed from the next cell), and Sprite wrapping; Random and In Order across **48 shapes and 12 sets** using every cell, each shape keeping its own; a folder of three images and a text file read as three, by name; no file, a text file and a missing path all draw the plain shape |
| `shtest --clock` | the host's time unit is settled by measurement against a real clock, on three synthetic hosts — Resolume sends milliseconds, the harness sends seconds |
| `shtest --speed` | moving Speed ten minutes in does not teleport the train, and it runs at the new rate afterwards |
| `shtest --presets` | all 7 factory presets survive all 3 host behaviours, including a host that ignores value events |
| `shtest --alpha` | the source hands Resolume straight colour: a white background at 50% reads 255 255 255 at alpha 128, a soft white edge over nothing has no dark pixel, and opaque frames (Custom and all 7 presets) are the same bytes either way; the effect stays premultiplied in Over, Reveal and Hide. Six of these fail on v0.2.0's code |
| `shtest --late` | at 88,113 s and 864,000 s of host uptime (a day, ten days) the shapes land within 0.0001 px of the same picture at 1 s, and Beat and Bar step within 0.0002 px of Speed's step each frame |
| `shtest --names` | each plugin's 50 controls each get their own address in Arena: no control is called Opacity on the Mask |
| `shtest --glstate` | 7 cases across both plugins, the see-through pass included: the host's state is put back, and a dirty context draws the same picture as a clean one |
| `shtest --diag` | the constructors take under 0.1 ms and touch no disk; the log folder is made in InitGL under a path with a quote in it, and written |
| Repeat draws | 48 frames drawn three times at the same host time, as Resolume does, are the frames drawn once, byte for byte: the source in Free, Beat and Bar, and the effect in Reveal |
| Arena presets | `tools/arena_presets_table.py --check` holds `presets/arena.json` to `source/Presets.h`, and the preset kit's `build . --check` holds the compiled-in XML to `presets/arena.json` |
| `tools/sweep.py` | all **48** parameters change the picture — Mix and Mask Mode on **both** plugins, every Image control against an image the sweep writes itself. No dead controls |
| `oxbow` | both bundles load in a real FFGL host, register with the right name, id and type, and render 120 frames with `gl error 0x0` |
| Universal binary | `lipo` reports `x86_64 arm64` on both, `plugMain` exported, ad-hoc signs |
| Render cost | **0.2–0.4 ms/frame at 720p and 1080p, 0.3–0.5 at 4K** — the same as 0.1.0 within run-to-run noise. From v0.2.1 a see-through SW Shunt adds one full-frame pass (`shtest --cost` prints it on its own line): 0.84 ms at 1080p and 1.06 ms at 4K against 0.46 and 0.59 opaque, on a busy machine |

And in Resolume itself. **v0.2.1** on macOS: both plugins loaded in Arena 7.29, and all 20
presets (10 per plugin) are listed and recall exactly the values `presets/arena.json` asks
for, checked through Arena's REST API (`arena_presets.py check`, from
stoatworks-backend/resolume-presets). That check sets values and reads them back; the presets
were drawn there as stills, not watched moving. **v0.2.1** on Windows: both plugins load, register and draw in Arena 7.27.1, checked with this release's build on a virtual machine with no graphics card, and all 20 presets are listed and recall exactly.

**v0.2.0**, 2026-09-23: the Windows build from this release's own
workflow (the DLLs, not a local build) went through the same Arena gate on win-lab before the
tag was cut. 17 passed, 0 failed, 0 skipped. Both DLLs load and register; all 50 controls on
each plugin match the declarations, including the twelve new ones (Columns, Rows and Sprite
as true integer ranges); the Image control loaded a sprite sheet from a Windows path on both
plugins; both render; and the log stayed clean, with one Arena process throughout. 24 of the
source's controls and 21 of the mask's were shown to move the picture in Arena, 11 of them
each under a precondition, and the rest were inconclusive against the animation's own motion.
None were dead.

**v0.1.0**, 2026-09-22 (the record as that release shipped it). The shipped v0.1.0 Windows
build (the DLLs from the release page, not a local build) was loaded into Resolume Arena
7.27.1 (build 15990) on win-lab, an x64 Windows 11 VM, by the fleet's Arena release gate. 15
checks, all passed:

| Check | Result |
| --- | --- |
| Load and register | both DLLs load; `SW Shunt` registers as a **source**, `SH01`, and `SW Shunt Mask` as an **effect**, `SH02` |
| Control surface | all **38** controls on each plugin match what the plugin declares — name, order, type, 0..1 range and default. Resolume hoists the mask's `Opacity` to the top of its list — Orrery Mask shows the same (it was a clash with Resolume's own Opacity, renamed Shape Opacity in v0.2.1) |
| Name truncation | four names sit at exactly the 16-character FFGL limit — `Background_Green`, `Background Alpha`, `Source on GitHub`, `Support the work` — and all four arrive complete |
| Render | both plugins produce a frame with content |
| Controls | none dead. **13** of the source's controls and **10** of the mask's were shown to move the picture in Arena; the rest were *inconclusive*, not dead — the train never stops moving at the default Speed, and a subtle control's effect cannot be separated from that motion at the gate's 320×240. `tools/sweep.py` shows all 33 live offline |
| Clean | no shader or error lines in Arena's log for the run, and Arena survived it on one process |

What that **doesn't** cover, which is the more important half:

- **0.2.0's new controls have been through the gate, but not through a person.**
  The gate proves they're there, typed and ranged as declared, and that Image loads an
  actual file on Windows. It can't tell you how Resolume's file picker or the integer
  spinners feel in the inspector.

- **The Arena run was on software rendering.** win-lab hasn't got a GPU (Arena runs on Mesa
  llvmpipe there), so it says nothing about an NVIDIA or AMD driver, or about speed.
- **It hasn't been used in a show, and on macOS Arena has only checked the preset menus.**
  Nobody has looked at how the seven parameter groups read in the inspector yet, and finding
  out whether `Bar` sync locks to a real transport still needs a real transport. The
  see-through, uptime, Opacity and drawing-state fixes are checked in the harness, not in
  Resolume.
- **No OpenFX build.** The effect would port (the queue is plain C++ and the per-pixel work is
  eight distance functions), but I haven't done it, so there's nothing here for Resolve, Nuke
  or Vegas.
- The measured numbers come from one Mac and one GPU.

## Diagnostics

From the outside, a shader that won't compile looks just like a plugin that does nothing, and
so does an Image that wouldn't load. If that happens, the log tells you which file and why:

    ~/Library/Logs/shunt/shunt.YYYY-MM-DD.log

Before v0.2.1 that folder was made through a shell command, which failed on a home folder with
an apostrophe in its name, so nothing was ever logged there. It's made directly now.

<!-- attributions:start -->
This project is built on other people's work — see [ATTRIBUTIONS.md](ATTRIBUTIONS.md).
<!-- attributions:end -->

## Licence

MIT — see [LICENSE](LICENSE).

The distance functions are the standard analytic forms derived and published by
[Inigo Quilez](https://iquilezles.org/articles/distfunctions2d/); the shape
primitives, their normalisation and the shading come from this fleet's
[orrery](https://github.com/stoatworks-labs/orrery), and everything else here
is mine.
