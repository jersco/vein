# `toolbox`: one table of tools

A program describes its tools once — a name, what it does, and what each argument takes (`text`, `number`,
`whole`, `choice`, `flag`, `words`, `steps`; needed or not; a default; without a name or by `--name`; whether
it only reads and whether it destroys) — and reads that one table three ways:

- **the command line**: `parse_words(table, name, words)` gives a `Call`, or a refusal that says what is missing.
- **the help**: `help_word` and `help`.
- **MCP**: `serve(config, table, doing)` speaks the Model Context Protocol on standard input and output, through
  Blood's own `mcp` package, with the table turned into the catalog, its schemas and its annotations.

The command line and MCP give the same `Call` to the program's one doing function:
a tool, each argument's values in the table's order, what was given by name, what the server accepts on every
call beside a tool's own arguments (`app`, `on`), and the steps of a `run`. An answer carries words, pictures
(PNG bytes), sounds (WAV or OGG bytes), a JSON object (`structuredContent`), and whether it failed.

A doing that takes long may say how far it has got with `call.progress(...)`, where the client asked for
progress; and it can look at `call.cancelled`. Both are the caller's to use: on the command line there is no
token and nothing was cancelled.

`serve` only needs standard input and output, so the loop lives here although the package uses no system
power itself: `toolbox` depends only on `mcp`, because a `caps: []` package may not hand the `.Stdio`
capability on to a dependency, which using `mcp.stdio` from here would take. The loop is short because
`mcp.Session` is sans-I/O: feed a line, flush what it queued, run what it asked, flush again.

Setting up an agent's client is the same for every program: `install_mcp(client, dry, root, cfg)` with the
program's name, command and arguments. `vein mcp --install claude` and a future `sinew mcp --install claude`
go through it, and the file it writes keeps every other byte as it was.
