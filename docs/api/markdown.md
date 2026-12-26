# The Markdown parser

<!-- Written by scripts/check/api.mjs from the comments in the code. Change those, not this page. -->

What `markdown` offers without anything to draw. [Components](../components.md) shows `vein.markdown`, which draws it.

### Options

What is read besides CommonMark. `Options {}` is all of GitHub's additions; `Options.commonmark()` is none.

```blood
pub struct Options {
    pub tables: bool = true
    pub tasks: bool = true
    pub strike: bool = true
    /// `www.example.com`, `https://…` and mail addresses are links without `<` and `>`.
    pub autolinks: bool = true
    pub footnotes: bool = true
    pub alerts: bool = true
}
```

### markdown.Options.commonmark

```blood
pub fn Options.commonmark() -> Options
```

### Align

```blood
pub enum Align { Plain, Left, Center, Right }
```

### Alert

The kind of a `> [!NOTE]` quote.

```blood
pub enum Alert { Note, Tip, Important, Warning, Caution }
```

### Kind

```blood
pub enum Kind {
    Root
    Paragraph
    /// `# one` to `###### six`, or a line underlined with `=` or `-` (`setext`).
    Heading { level: u64, setext: bool }
    /// `info` is what follows the opening fence: a language. The words are in `Block.text`.
    Code { info: str, fenced: bool }
    /// Kept as it is written, and shown as words: nothing here runs HTML.
    Html
    Quote
    Alert { sort: Alert }
    /// `mark` is `-`, `+`, `*`, or `.` or `)` after a number. A `tight` list has no room between its items.
    List { ordered: bool, start: u64, tight: bool, mark: u8 }
    /// A `task` item has a box; `mark_at` is where its space or `x` stands in the text.
    Item { task: Option<bool>, mark_at: u64 }
    Break
    Table { aligns: Vec<Align> }
    Row { header: bool }
    Cell
    /// What `[^label]` points at.
    Footnote { label: str }
}
```

### Span

Words of one line, or the part of them drawn one way. `from` and `to` are the bytes of the text it was read from,
marks included: the marks are what lies between a span's ends and its first and last child.

```blood
pub struct Span {
    pub kind: Inline
    pub from: u64
    pub to: u64
    pub kids: Vec<Span> = []
}
```

### Inline

```blood
pub enum Inline {
    Text(str)
    Code(str)
    Emphasis
    Strong
    Strike
    /// Where to, as written: `safe_link` says whether it may be opened.
    Link { to: str, title: str }
    /// Its `kids` are the words that stand for it.
    Image { to: str, title: str }
    /// Raw HTML, shown as words.
    Html(str)
    /// A new line that reads as a space.
    Soft
    /// A new line that stays one.
    Hard
    FootnoteRef(str)
}
```

### Segment

Where in the text a stretch of a block's own words begins: from `at` in `Block.text` on, the text's byte is `source`
plus how far.

```blood
pub struct Segment { pub at: u64, pub source: u64 }
```

### Block

```blood
pub struct Block {
    pub kind: Kind
    /// The bytes of the text it was read from, from the start of its first line to the end of its last.
    pub from: u64
    pub to: u64
    /// The lines it begins and ends on, from 0.
    pub line: u64
    pub last_line: u64
    /// The words as they stand, without the marks before each line: of a paragraph, heading or cell before its spans
    /// are read, of code and HTML for good.
    pub text: str = ""
    pub spans: Vec<Span> = []
    pub kids: Vec<Block> = []
    pub segments: Vec<Segment> = []
    /// It grows when its spans are read again because a reference was defined or dropped further down.
    pub revision: u64 = 0
}
```

### Reference

Where a `[label]` points.

```blood
pub struct Reference {
    pub label: str
    pub to: str
    pub title: str
    /// Where its definition begins in the text.
    pub at: u64
}
```

### Document

A text read as Markdown. `append` and `set` read only what changed.

```blood
pub struct Document {
    pub text: str
    pub options: Options
    /// The blocks that stand on their own, in the order of the text.
    pub blocks: Vec<Block> = []
    pub references: Vec<Reference> = []
    /// The labels of the footnotes defined.
    pub footnotes: Vec<Reference> = []
    /// The page's rows, top to bottom: see `rows.blood`.
    pub rows: Vec<PageRow> = []
    /// The rows built together, from one to before the other: those of a quote, or one alone.
    pub groups: Vec<(u64, u64)> = []
    /// The footnotes' labels in the order they are first named.
    pub notes: Vec<str> = []
    /// Where in the text each block that is several rows begins.
    pub long: Vec<u64> = []
    /// Where each block's rows begin, and then where the last one's end; and the footnotes each block names.
    starts: Vec<u64> = []
    named: Vec<Vec<str>> = []
}
```

### markdown.parse

Reads a text as CommonMark with GitHub's additions. It never fails: what is not a mark is words. `options` switches
additions off.

```blood
pub fn parse(text: str, options: Options = Options {}) -> Document
```

### markdown.Document.append

Adds to the end of the text, as a reply that streams in does.

```blood
pub fn Document.append(mut d: Document, more: str)
```

### markdown.Document.set

Makes `text` the document's text. When it only grew at its end, that is `append`.

```blood
pub fn Document.set(mut d: Document, text: str)
```

### markdown.words_of

The words of spans without their marks, as a screen reader says them or a copy takes them.

```blood
pub fn words_of(spans: Vec<Span>) -> str
```

### markdown.healed

The spans of `b`, a block at the end of `d`, with what is half written closed or left out. `.None` when the block
reads the same as it is.

```blood
pub fn healed(d: Document, b: Block) -> Option<Vec<Span>>
```

### markdown.tick

`text` with the box at `at`, as a task's `mark_at` says, ticked or not.

```blood
pub fn tick(text: str, at: u64, done: bool) -> str from
```

### Token

```blood
pub enum Token { Plain, Keyword, String, Comment, Number, Type, Call, Tag, Added, Removed }
```

### Lexeme

A stretch of a line, in bytes, that is one kind of token. What no token covers is plain.

```blood
pub struct Lexeme { pub from: u64, pub to: u64, pub kind: Token }
```

### Carried

What a line starts inside of: nothing, a `/* */` or `<!-- -->` comment, or a string that may hold line ends.

```blood
pub enum Carried { Nothing, Comment, Triple(u8), Backtick }
```

### Language

The languages the colorer knows apart. `Words` is anything else: strings and numbers only.

```blood
pub enum Language { Script, Blood, Rust, Go, Swift, Kotlin, Java, C, Python, Shell, Json, Yaml, Sql, Markup, Style, Diff, Words }
```

### markdown.language

The language an info string names: `ts`, `bash`, `c++`.

```blood
pub fn language(info: str) -> Language
```

### markdown.highlight

The lexemes of one line that begins inside `state`, and what the next line begins inside. With `words_too` off it looks
for strings and comments alone, which are all that carry on: enough to pass over lines that are not shown.

```blood
pub fn highlight(line: str, l: Language, state: Carried, words_too: bool = true) -> (Vec<Lexeme>, Carried)
```

### markdown.to_html

The document as HTML. Raw HTML in the text is passed on as it is, so it is not for a web view as it stands.

```blood
pub fn to_html(d: Document) -> str
```

### markdown.safe_link

Whether a link may be opened: the web, mail, or one of the app's own `schemes`. Anything else stays words.

```blood
pub fn safe_link(to: str, schemes: [str]) -> bool
```

### Shows

What a row draws.

```blood
pub enum Shows { Text, Code, Table, Rule, Picture, Html, Title, Empty }
```

### Space

The room above a row, from none to what a new part of the text gets.

```blood
pub enum Space { None, Tight, Item, Group, Part }
```

### Mark

What stands before a row. A task's `at` is where its space or `x` is in the text.

```blood
pub enum Mark { None, Dot, Number(u64), Task { done: bool, at: u64 }, Note(u64) }
```

### PageRow

```blood
pub struct PageRow {
    /// The block it draws: its place in `Document.blocks`, then among its kids.
    pub path: Vec<u64>
    pub shows: Shows
    /// The lines of code or rows of a table it holds, when a long block is several rows.
    pub from: u64 = 0
    pub to: u64 = 0
    /// How many steps of lists it stands in.
    pub deep: u64 = 0
    /// One for each quote it is in: 0, or 1 to 5 for a note, a tip, an important one, a warning and a caution.
    pub bars: Vec<u64> = []
    pub mark: Mark = .None
    pub space: Space = .None
    /// The same for rows of one quote, and 0 outside one.
    pub quote: u64 = 0
    /// The same while the text before it stays.
    pub key: u64 = 0
}
```

### markdown.Document.block

The block a row draws.

```blood
pub fn Document.block(d: Document, path: Vec<u64>) -> view Block from
```

### markdown.Block.picture

The picture a paragraph is, when it is nothing else: its address and its words.

```blood
pub fn Block.picture(b: Block) -> Option<(str, str)>
```

### markdown.Block.shown_lines

The lines of a code block that show. While the text is coming in, `coming` is its length, and a last line that is
the closing fence half written does not show. Else it is 0.

```blood
pub fn Block.shown_lines(b: Block, coming: u64) -> u64
```
