# A conversation

<!-- Written by scripts/check/api.mjs from the comments in the code. Change those, not this page. -->

What `chat` offers, added with `vein add chat`. [Components](../components.md) shows how it is used.

- [A conversation](#a-conversation): `bubble`, `Composing`, `Composer`, `composer`, `heard_line`, `working`, `EntryBox`, `entry_box`, `Mention`, `mentioned`, `MentionField`, `mention_field`

## A conversation

### chat.bubble

One message: a box as wide as what is in it that always leaves room at one side, and in a wide window gets no wider
than `theme.space.reading`. `mine` stands at the end on a wash
of the accent, another's at the start on a quiet ground. `from` is who said it, such as "You" or a name, which a
screen reader says first. `body` draws the words and whatever goes with them.

```blood
chat.bubble(mut v, e, "m3", "Ann", false) { mut v => vein.text(mut v, e, "words", "Lunch at one?", .Body, .Primary) }
```

```blood
pub fn bubble<Msg>(mut v: ui.View<Msg>, e: vein.Env, key: str, from: str, mine: bool, body: |mut ui.View<Msg>| -> ())
```

### Composing

What a `composer` is doing now.

```blood
pub enum Composing<Msg> {
    /// Words are being written, or nothing is yet.
    Writing
    /// The reply is on its way, and `stop` ends it. While there is something to send, the key sends it instead: say
    /// `.Answering` whenever a reply is coming, whatever is in the box.
    Answering { stop: Msg }
    /// Someone is talking. `heard` is how loud it is now, from 0 to 1; `done` takes what was said, `cancel` throws it
    /// away.
    Recording { heard: f32, done: Msg, cancel: Msg }
}
```

### Composer

What a `composer` holds and sends.

```blood
pub struct Composer<Msg> {
    pub words: str
    /// Shown while there are no words.
    pub hint: str = "Message"
    /// Sent by the key that shows when there is something to send.
    pub send: Msg
    /// There is something to send without words, such as a picture.
    pub ready: bool = false
    pub now: Composing<Msg> = .Writing
    /// The key before the field, such as for adding a picture.
    pub plus: Option<Msg> = .None
    /// The microphone at the end of the box. The key to send or stop comes in at its right and moves it over. Held, it
    /// records until it is let go: then `done` of `.Recording` is sent.
    pub talk: Option<Msg> = .None
    /// What a screen reader calls it.
    pub talks: str = "Dictate"
    /// How many lines the field grows to before it scrolls.
    pub lines: u64 = 5
    /// Whom "@" offers to name, in a list at the caret: see `mention_field`.
    pub names: Vec<chat.Mention> = []
}
```

### chat.composer

The box a chat is written in: a key to add, the field, a microphone, and a key that sends or stops, which is there
only when there is something for it to do. `typed` gets the whole new text. What `above` draws, such as `chip`s or the pictures to be sent, stands over the box. Put it at the foot of
the screen: it grows upward.

```blood
chat.composer(mut v, e, "box", chat.Composer { words: s.draft, hint: "Reply", send: .Send, plus: .Some(.Plus), talk: .Some(.Talk) }, { move words => .Draft(move words) }) { mut v =>
    vein.chip(mut v, e, "about", "About Porridge", true, .Unmention)
}
```

```blood
pub fn composer<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: vein.Env, key: str, move what: Composer<Msg>, typed: |move str| -> Msg from {}, above: |mut ui.View<Msg>| -> ())
```

### chat.heard_line

The voice so far while it is recorded: a pulse line that comes in at the right, each stroke as high as it was loud.
Give how loud it is now, from 0 to 1, for as long as someone is talking. It draws itself on meanwhile, and what has
been heard is kept while `key` is on the screen. A `composer` shows one while it records.

```blood
chat.heard_line(mut v, e, "heard", s.loud, v.width() - 32.0, 44.0)
```

```blood
pub fn heard_line<Msg>(mut v: ui.View<Msg>, e: vein.Env, key: str, heard: f32, wide: f32, high: f32)
```

### chat.working

What is being worked on, in a line: while `running` a short pulse line before the words. With `open` the line is a
button, with a chevron that shows whether what it opens is out (`expanded`). `failed` marks work that went wrong.

```blood
chat.working(mut v, e, "tools", "Looking at your week", s.running, .Some(.ShowSteps), s.steps_out)
```

```blood
pub fn working<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, e: vein.Env, key: str, words: str, running: bool, open: Option<Msg> = .None, expanded: bool = false, failed: bool = false)
```

### EntryBox

What an `entry_box` holds.

```blood
pub struct EntryBox {
    pub words: str
    /// Shown while there are no words.
    pub hint: str = ""
    /// How many lines the field grows to before it scrolls.
    pub lines: u64 = 6
    /// Whom "@" offers to name, in a list at the caret: see `mention_field`.
    pub names: Vec<chat.Mention> = []
}
```

### chat.entry_box

A box to write in, with places around the words. `middle`, when it draws something, takes the field's place.

`above` stands over the box. `before` and `after` draw what stands at its two ends, at the foot when it is tall, such
as `icon_button`s and `hold_button`s: the words get the room they leave. `middle` is told how wide that room is.
`typed` gets the whole new text. A `composer` is made of this. A place that holds boxes with boxes of their own, such
as a row of keys, draws them in a function of yours that the block calls: Blood takes no block within a block here.

```blood
chat.entry_box(mut v, e, "note", chat.EntryBox { words: s.note, hint: "Note" }, { move w => .Note(move w) }, { mut _v => }, { mut _v => }, { mut _v, _wide => }, { mut v =>
    vein.hold_button(mut v, e, "save", "Save", .Some(.Save), vein.HoldSpec { sign: "checkmark", loud: true, starts: .None, ends: .None, signs: [] })
})
```

```blood
pub fn entry_box<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: vein.Env, key: str, move what: EntryBox, typed: |move str| -> Msg from {}, above: |mut ui.View<Msg>| -> (), before: |mut ui.View<Msg>| -> (), middle: |mut ui.View<Msg>, f32| -> (), after: |mut ui.View<Msg>| -> ())
```

### Mention

Someone, or something, that can be named in words. `detail` stands under the name in the list, with `picture` or
`symbol` before it.

```blood
pub struct Mention { pub name: str, pub detail: str = "", pub symbol: str = "", pub picture: str = "" }
```

### chat.mentioned

Which of `names` the words name, as places in `names`, each once, in the order the words first name them. A name
counts after `sign` where the sign starts a word, so not in an email address, written as it is in the list, and not
run on into more letters. Where two names fit, the longer one is meant.

```blood
let who = chat.mentioned(s.note, names)
```

```blood
pub fn mentioned(words: str, names: Vec<chat.Mention>, sign: str = "@") -> Vec<u64>
```

### MentionField

What `mention_field` writes and offers.

```blood
pub struct MentionField {
    pub words: str
    pub names: Vec<chat.Mention>
    /// Shown while there are no words.
    pub hint: str = ""
    /// How many lines the field grows to before it scrolls.
    pub lines: u64 = 5
    /// What starts a name, such as "@" or "#".
    pub sign: str = "@"
    /// The tone of what is behind the field, when that is not the screen's own background: as `growing_field` takes it.
    pub behind: Option<vein.Tone> = .None
}
```

### chat.mention_field

A field that grows as `growing_field` does, where typing `sign` and some letters offers the names that fit in a list at
the caret. A tap, Return or Tab writes the chosen one and a space; Up and Down move through them and Escape closes the
list. The words stay plain text: read who they name with `mentioned`. `typed` gets the whole new text.

```blood
chat.mention_field(mut v, e, "note", chat.MentionField { words: s.note.clone(), names: s.names.clone(), hint: "Write a note" }) { move words => .Note(move words) }
```

```blood
pub fn mention_field<Msg: std.Clone + std.Storable>(mut v: ui.View<Msg>, around: vein.Env, key: str, move what: MentionField, typed: |move str| -> Msg from {})
```
