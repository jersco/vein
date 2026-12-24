# Building blocks

The aim: large parts composed of small public ones. A block is worth making when at least two parts of ours get shorter
with it, none loses a key, a spoken word or a pixel, and the sum of the code does not grow.

| Block | Where it stands |
| --- | --- |
| `sui.unfold` | Made. `disclosure_group`, `accordion` and `folding` are composed of it. |
| `v.spoken_action` | Made. Swipe rows, lists, toasts, trees and boards use it. |
| `item` | No: menu, palette, tree and sidebar rows differ in height, padding, ground and where the button lies; one block would need a setting for each. |
| `place_by`, `anchored` | Proposed no: each placement rule is written once, and `sui.popover` is the panel beside a rectangle. |
| `xy_pad`, `track` | Proposed no: only `color_panel` would use them; the slider's track is another thing, painted and stepped. |
| `day_grid` | Proposed no: `date_picker` and `week_strip` already share the day; what is left is a loop of seven. |
| `carry` | Proposed no: five parts share holding and following, about ten lines each, and `edge_speed` already; each has its own places and drawing. |
| `Picks`, `arrows` | Proposed no: only the table selects a range; `v.arrow_keys` already moves the keyboard. |
