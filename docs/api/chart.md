# Every chart

<!-- Written by scripts/check/api.mjs from the comments in the code. Change those, not this page. -->

What `chart` offers, added with `vein add chart`. [Components](../components.md#charts) shows how it is used.

- [Every chart](#every-chart): `Funnel`, `funnel`, `Gauge`, `gauge`, `Heat`, `heat`, `Part`, `Pie`, `pie`, `Mark`, `LineShape`, `Scale`, `Plot`, `sparkline`, `under_finger`, `plot`, `plot_with`, `Series`, `Radar`, `radar`

## Every chart

### Funnel

```blood
pub struct Funnel {
    /// What it is, for a screen reader.
    pub words: str = ""
    /// The stages from the first down. Their shares are of the first.
    pub parts: Vec<chart.Part> = []
}
```

### chart.funnel

Every stage with its name, its number and what part of the first it is.

```blood
chart.funnel(mut v, e, "signups", chart.Funnel { parts: [chart.Part { words: "Visited", value: 900.0 }, chart.Part { words: "Signed up", value: 120.0 }] })
```

```blood
pub fn funnel<Msg>(mut v: ui.View<Msg>, e: vein.Env, key: str, f: chart.Funnel)
```

### Gauge

```blood
pub struct Gauge {
    /// What it measures, under the reading.
    pub words: str = ""
    /// The reading in the middle, such as "72%".
    pub shown: str = ""
    /// How far the ticks are lit, from 0 to 1.
    pub value: f32 = 0.0
}
```

### chart.gauge

`Gauge` with `.accessoryCircular`: a dial of ticks that light up to `value`. The ticks rise at the value, as along a
pulse line (`theme.pulse`).

```blood
chart.gauge(mut v, e, "water", chart.Gauge { words: "water", shown: "72%", value: 0.72 })
```

```blood
pub fn gauge<Msg>(mut v: ui.View<Msg>, around: vein.Env, key: str, spec: chart.Gauge)
```

### Heat

```blood
pub struct Heat {
    /// What it is, for a screen reader.
    pub words: str = ""
    /// A value for each cell: row by row, or a day after another. Cells with 0 or less are empty.
    pub values: Vec<f32> = []
    pub columns: Vec<str> = []
    pub rows: Vec<str> = []
    /// The day of the first value, counted from 1970: the values are then days, drawn as a calendar with a column a week.
    pub first: Option<i64> = .None
    pub ink: vein.Ink = .Primary
    /// Set to the place among the values of the cell under a finger, or -1 without one: a slide of yours.
    pub tells: Option<ui.Slide> = .None
}
```

### chart.heat

A calendar or a grid of how much.

```blood
chart.heat(mut v, e, "year", chart.Heat { words: "Steps", values: s.steps.clone(), first: .Some(s.first_day) })
```

```blood
pub fn heat<Msg>(mut v: ui.View<Msg>, e: vein.Env, key: str, h: chart.Heat)
```

### Part

One part of a whole.

```blood
pub struct Part {
    pub words: str
    /// What it holds. Nothing below 0 is a part of a whole.
    pub value: f32
    /// Parts of one ink are told apart by their shade.
    pub ink: vein.Ink = .Primary
}
```

### Pie

```blood
pub struct Pie {
    /// What it is, for a screen reader.
    pub words: str = ""
    pub parts: Vec<chart.Part> = []
    /// How wide the hole is, as a share of the whole: 0 is a pie.
    pub hole: f32 = 0.64
    /// How wide and high the round is. It is no wider than there is room for.
    pub size: f32 = 200.0
    /// Written in the hole, such as "73 GB", in place of the parts' sum. A part being read is written over it.
    pub middle: str = ""
    /// A part to read as if a finger were on it.
    pub mark: Option<u64> = .None
}
```

### chart.pie

A donut of parts, or a pie with a `hole` of 0.

```blood
chart.pie(mut v, e, "macros", chart.Pie { parts: [chart.Part { words: "Protein", value: 140.0 }, chart.Part { words: "Fat", value: 70.0 }] })
```

```blood
pub fn pie<Msg>(mut v: ui.View<Msg>, e: vein.Env, key: str, p: chart.Pie)
```

### Mark

What a chart draws, each a value for every step.

```blood
pub enum Mark {
    /// A line through the values. `fill` shades fading ground under it, `end` lights a dot on its last value, `faint` is
    /// thinner and paler, for what the others are held against, and there is a small dot at each step of `dots_at`.
    /// `smooth` averages over about that many steps each side; without it a line of more than 60 steps in view is
    /// averaged over a fiftieth of them, and `.Some(0.0)` draws every value.
    /// One `aside` is read on a scale of its own, written on the left in `Chart.aside`: a second axis. It is paler.
    /// With `shape: .Steps` it is level across each step and goes straight to the next: a price, a plan, a count that
    /// changes at once.
    Line { values: Vec<f32>, ink: vein.Ink = .Primary, fill: bool = false, end: bool = false, faint: bool = false, dots_at: Vec<u64> = [], smooth: Option<f32> = .None, name: str = "", aside: bool = false, shape: chart.LineShape = .Smooth },
    /// The stretch between two values at each step, shaded: a likely range.
    Band { low: Vec<f32>, high: Vec<f32>, ink: vein.Ink = .Primary },
    /// A small dot at each value: what a line was drawn from. A step of 0 has none and leaves the scale alone. Left out
    /// where more than 62 are in view. With `near`, one farther than that beyond the other marks does not stretch the
    /// scale. One past the scale stands at its edge as a ring.
    Dots { values: Vec<f32>, ink: vein.Ink = .Secondary, near: f32 = 0.0 },
    /// A solid bar for each step, standing on 0, under it for a value below. A step of 0 has none. Several marks of
    /// bars stand side by side, or on each other with `Chart.stacked`, told apart by their shade unless given inks.
    Bars { values: Vec<f32>, ink: vein.Ink = .Primary, name: str = "" },
    /// A candle for each step: a line from `low` to `high` and a body from `open` to `close`, hollow where it closed
    /// higher than it opened and solid where lower. Where there are more steps than room, several make one candle.
    Candles { open: Vec<f32>, high: Vec<f32>, low: Vec<f32>, close: Vec<f32>, ink: vein.Ink = .Primary, name: str = "" },
    /// A bar from `low` to `high` at each step, round at both ends: a day's coldest and warmest, a night's sleep. A
    /// `.Line` of their average goes over them, and they are then paler.
    Ranges { low: Vec<f32>, high: Vec<f32>, ink: vein.Ink = .Primary, name: str = "" },
    /// A point at each value, its area following `sizes`, where given: points against `at`, or bubbles. `groups` says
    /// which of `kinds` each is, told apart by shade and named under the chart. `trend` draws the straight line that
    /// fits them best. A finger reads the one nearest it. Past 200 of them every so many are drawn.
    Points { values: Vec<f32>, sizes: Vec<f32> = [], ink: vein.Ink = .Primary, name: str = "", groups: Vec<u64> = [], kinds: Vec<str> = [], trend: bool = false },
    /// A dashed line at a value, written in bold on the scale: an average or a plan. With `words` it is a goal: far off
    /// a line's values it leaves the scale alone and is a chip in the corner that says them, such as "Goal 175 lb".
    /// Over bars the words stand on the line.
    Rule { value: f32, words: str = "" },
}
```

### LineShape

How a line gets from one value to the next.

```blood
pub enum LineShape { Smooth, Steps }
```

### Scale

The numbers beside a chart.

```blood
pub struct Scale {
    /// The bottom and top, in place of the values' own.
    pub range: Option<(f32, f32)> = .None
    /// The least a line's scale spans, so that small steps don't read as cliffs.
    pub least: f32 = 0.0
    /// A line's scale ends just past its values, with the round numbers between, so that it has the whole height to show
    /// how it moves. Without it the scale ends at round numbers, which can leave much of the chart empty.
    pub snug: bool = false
    /// Written after each number.
    pub suffix: str = ""
}
```

### Plot

```blood
pub struct Plot {
    /// What it is, for a screen reader.
    pub words: str = ""
    pub marks: Vec<chart.Mark> = []
    pub height: f32 = 180.0
    /// 0 is all the width there is.
    pub width: f32 = 0.0
    /// Where each step stands, rising, such as its day: a gap of a month is then longer than one of a day.
    pub at: Vec<f32> = []
    /// What each step is called: read out, and written under the chart where `dates` says nothing.
    pub names: Vec<str> = []
    /// Written under the chart, each at a place as `at` counts them.
    pub dates: Vec<(f32, str)> = []
    pub scale: chart.Scale = chart.Scale {}
    /// The scale of the lines that are `aside`. Its numbers stand on the lines of the other's.
    pub aside: chart.Scale = chart.Scale {}
    /// The grid, its numbers and what is written under. Without them it is a sparkline, which hears no finger:
    /// `chart.under_finger` around it reads it.
    pub axes: bool = true
    /// How much of `at` is in view. What is older scrolls back under a finger, and the scale is fitted to what comes to
    /// rest. A press and hold then reads a step. 0 shows everything.
    pub window: f32 = 0.0
    /// Several marks of bars stand on each other: the whole is each step's sum.
    pub stacked: bool = false
    /// Bars lie down, a row for each step with its name and number: for names too long to stand under a bar. The
    /// height is then what the rows take.
    pub lying: bool = false
    /// Each step is a column with its name under it, as the days of a week.
    pub columns: bool = false
    /// The column to shade, whose name is bold.
    pub today: Option<u64> = .None
    /// A step to read as if a finger were on it, such as `chart.under_finger` gives.
    pub mark: Option<u64> = .None
    /// Set to the step under the finger, or -1 without one, for what shows it above the chart: a slide of yours.
    ///
    /// ```blood
    /// let read = v.slide("read", -1.0)
    /// v.text("now", "${if read.x < 0.0 { last } else { s.values[read.x.to_u64()] }}", style)
    /// chart.plot(mut v, e, "c", chart.Plot { marks: [.Line { values: s.values.clone() }], tells: .Some(read) })
    /// ```
    pub tells: Option<ui.Slide> = .None
    /// Set to the first step in view while history rests further back than its newest, and to -1 otherwise, for words
    /// about the stretch on screen: a slide of yours. Another `window` comes back to the newest.
    pub scrolled: Option<ui.Slide> = .None
}
```

### chart.sparkline

A small line with nothing round it, `w` by `h`, for a row or a card.

```blood
chart.plot(mut v, e, "trend", chart.sparkline([181.0, 180.4, 179.8], 60.0, 26.0))
```

```blood
pub fn sparkline(values: [f32], w: f32, h: f32) -> chart.Plot
```

### chart.under_finger

Which of `places`, points from the left edge, a finger sliding sideways over what this is called in is nearest, or a
mouse over it, or what the arrows have come to once Tab reached it, and `.None` with none of them. Call it first in
the column that holds a chart and what is said under it, give it to the chart as its `mark`, and both can show the
value. With `words` a screen reader finds it by them and steps it up and down. It is `vein.bare.read` of a row of
places: for other shapes, and for a marker of your own, call that.

```blood
v.col("week", ui.Box {}) { mut v =>
    let at = chart.under_finger(mut v, [(i.to_f32() + 0.5) * v.width() / 7.0 for i in 0..7u64])
    chart.plot(mut v, e, "chart", chart.Plot { marks: [.Line { values: s.week.clone() }], columns: true, names: days, mark: at })
    if at is .Some(i) { v.text("read", "${days[i]}: ${totals[i]}", style) }
}
```

```blood
pub fn under_finger<Msg>(mut v: ui.View<Msg>, places: [f32], words: str = "") -> Option<u64>
```

### chart.plot

A chart: see `chart.Plot`. `chart.sparkline` makes the small one.

```blood
pub fn plot<Msg>(mut v: ui.View<Msg>, e: vein.Env, key: str, c: chart.Plot)
```

### chart.plot_with

A chart with something over it that hears which step a finger is on, so that one number on the page shows the latest
value and then the one being read.

```blood
chart.plot_with(mut v, e, "steps", chart.Plot { marks: [.Bars { values: s.steps.clone() }], names: s.days.clone() }) { mut v, move at =>
    let i = at ?? s.steps.len() - 1
    vein.reading(mut v, e, "now", "${s.steps[i]}", vein.ReadingSpec { unit: s.days[i].clone() })
}
```

```blood
pub fn plot_with<Msg>(mut v: ui.View<Msg>, e: vein.Env, key: str, c: chart.Plot, head: |mut ui.View<Msg>, move Option<u64>| -> ())
```

### Series

One thing measured on every axis.

```blood
pub struct Series {
    pub name: str = ""
    /// A value for each axis. Nothing is below the middle.
    pub values: Vec<f32> = []
    /// Series of one ink are told apart by their shade.
    pub ink: vein.Ink = .Primary
}
```

### Radar

```blood
pub struct Radar {
    /// What it is, for a screen reader.
    pub words: str = ""
    /// What each axis is called, clockwise from the top. 24 of them at most are drawn.
    pub axes: Vec<str> = []
    pub series: Vec<chart.Series> = []
    /// The value at the outer ring. 0 takes the largest there is.
    pub top: f32 = 0.0
    /// How high the whole may be, names and all.
    pub size: f32 = 260.0
    /// An axis to read as if a finger were on it.
    pub mark: Option<u64> = .None
}
```

### chart.radar

A shape for each series over axes from the middle.

```blood
chart.radar(mut v, e, "skills", chart.Radar { axes: ["Speed", "Range", "Comfort"], series: [chart.Series { name: "Now", values: [7.0, 4.0, 9.0] }] })
```

```blood
pub fn radar<Msg>(mut v: ui.View<Msg>, e: vein.Env, key: str, r: chart.Radar)
```
