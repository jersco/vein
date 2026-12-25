# Words in other languages

Your app is written in English, in the code. Another language is one file, `words/de.json`, next to `app.json`.
An app with no second language needs no file and nothing else.

## Say it

Write each sentence out where it is used, inside `e.say`:

```blood
vein.button(mut v, e, "save", e.say("Save"), .Save)
```

`words/de.json` has the sentence as the code has it, and what it is in German:

```json
{
  "Save": "Speichern"
}
```

Until a sentence is translated, it is shown in English.

| In the code | For | In the file |
|---|---|---|
| `e.say("Save")` | a sentence | `"Save": "Speichern"` |
| `e.fill("Hello, {name}", [("name", s.name.clone())])` | a sentence with gaps, filled by name, in any order | `"Hello, {name}": "Hallo, {name}"` |
| `e.count("{n} set", "{n} sets", s.sets)` | a sentence that counts | `"{n} sets": {"one": "{n} Satz", "other": "{n} Sätze"}` |
| `e.say("Book\|verb")` | one English word with two meanings; `Book` is shown | `"Book\|verb": "Buchen"` |

`e.count` writes `{n}` as the phone's owner writes numbers. Its other gaps go in a fourth argument, as for `fill`.
In the file it is found by the second sentence, the one for many. A language has the forms it needs among `zero`,
`one`, `two`, `few`, `many` and `other`; which number takes which is known to the framework.

Outside `draw`, as in `on` when a notification is made, it is `s.system.say("…")` and `s.system.fill(…)`.

The sentence has to be written out in the call, so that it can be found. `e.say(title)` is refused by `vein check`.
Say each one where the choice is made:

```blood
fn status(e: vein.Env, sent: bool) -> str {
    if sent { e.say("Sent") } else { e.say("Waiting") }
}
```

Put names, titles and numbers in with a gap, never by joining pieces: another language orders them differently.

## Keep the files up to date

```sh
vein words              # what each file lacks, and what in it no code asks for
vein words --fill       # writes the missing sentences in, empty, to be translated
```

`vein check` warns when a file lacks something. To start a language, make `words/fr.json` with `{}` in it and run
`vein words --fill`.

A saved file shows on the screen at once under `vein dev`. A new language takes a build.

## Which language is shown

The first of the languages the phone's owner asks for that your app has a file for, else English. A build tells
iOS, the Mac and Android which languages those are, so they also offer them in Settings for your app alone.
Months and days are named in the same language. How numbers, dates and times are written stays the owner's habit,
whatever the language (see [numbers and dates](components.md#numbers-and-dates)).

One part of the screen can be shown in another of your languages:

```blood
let shown = if s.german { e.in_language("de") } else { e }
```

The Gallery does this: the globe on its first page.

## Words the framework says

"Cancel", "Back", the names screen readers are given and the other words the components say are in German already,
and follow your app: they show in German once your app has a `words/de.json`. To say one differently, put it in your
own file, which wins:

```json
{
  "Cancel": "Zurück"
}
```

A package of components and a plugin can bring words the same way, in `words/<lang>.json` of their own folder. They
are used for the languages the app has.

## Test it

```blood
let p: testing.Phone<Msg> = testing.phone()
p.language("de")
```

A test phone has the words of the app under test from the start. In a project where more than one app has words, a test
says whose, once: `p.words_of("notes")`. Which command runs beside it, and for which app, makes no difference.

`testing.LONG` is a made-up language that needs no file: every sentence that goes through `say` is about 40% longer,
has accents and stands in brackets, as in `[Šåvé ~]`. Words without brackets on such a screen were forgotten, and
`p.problems(mut app)` lists those that do not fit (see [testing](testing.md#accessibility)).

```blood
p.language(testing.LONG)
p.show(mut app)
assert p.accessible(mut app)
```

## Not yet

- The app's name and the texts that ask for a permission stay as `app.json` has them.
- Languages written right to left.
- Widgets show their words as written.
