# Where a start goes, on the Android emulator

The bench app's Vein build (arm64, translated) on a shared Linux server's x86_64 emulator, graphics in software
(SwiftShader). Vein from lead/next, December 2026, with time stamps added by [trace.py](trace.py) (measurement only:
run it in a checkout, build, then `git checkout pkg`). [starts.sh](starts.sh) makes ten first and ten later starts,
[steps.py](steps.py) cuts them into steps. [raw.tsv](raw.tsv) has every step of every start:
`python3 steps.py raw.tsv` prints each with its median and range. [shader.txt](shader.txt) has the ten starts of each of
the two builds compared below. starts.sh takes the APK's name and finds it in `~/start-trace/`.

| Milliseconds, median of 10 | First after install | Later |
|---|---|---|
| `am start` until the process exists | 308 | 307 |
| Process until `onCreate` | 68 | 70 |
| Load `libveinhost`, the first arm64 library | 92 | 78 |
| Fonts, views, load `libblood`, open the app | 70 | 63 |
| Wait for the surface | 37 | 44 |
| EGL context, window surface | 153 | 135 |
| Shaders compiled and linked, atlases | 95 | 90 |
| First frame: the app draws | 147 | 151 |
| First frame: the GPU, for 3 rectangles | **1793** | **1855** |
| First frame: swap | 72 | 72 |
| Second frame: the app draws again | 195 | 191 |
| Second frame: GL calls and the GPU (rectangles, pictures, words) | **961** | **986** |
| Until Android says Displayed | 118 | 132 |
| **Total** | **4131** (3957–4571) | **4224** (4031–4979) |

A row that joins several steps adds their medians.

Ten starts of each, in turns, with the rectangle shader's code replaced by one flat colour: 2355 ms (2208–2482) against
4116 ms (3937–4648). In a running app a frame's rectangles then took 3–30 ms, against 170–310 ms with the real shader
(those two at different server loads). Returning early from the real shader changes nothing: the software GPU pays for
all of its code.

Not measured: the same on x86_64 code, and any phone.
