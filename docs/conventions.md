# How the documents are written

The language is described by pages with a number. Each number has one page, and each page one subject:

| Number | Folder | A page says |
|---|---|---|
| `R` | [rules](rules/README.md) | what holds in the language |
| `E` | [errors](errors/README.md) | what an error means, and how to repair the program |
| `L` | [reference](reference/README.md) | how a part of the language is used |
| `Z` | [optimizations](optimizations/README.md) | what a release build changes to be faster, and why no program notices it |

Where pages disagree, the rule is right.

## Numbers

1. A number is never used again, and a page never gets another number.
2. A new page gets the next free number of its letter. The order of the numbers means nothing: the list in each folder orders the pages by topic.
3. A page that doesn't hold any more stays, with `Stability: removed` and a line in its history.

## Fields

The lines between the title and the first section, in this order. A field that says nothing is left out.

| Field | Pages | Meaning |
|---|---|---|
| `Topic` | all | the heading that the page has in the list of its folder |
| `Name` | `Z` | a name for command lines, which never changes |
| `Stability` | all | see [below](#stability) |
| `Status` | all | `planned`: the compiler can't do it yet. A page without this field is built |
| `Since` | all | the first version in which it holds. A planned page has none |
| `Errors` | `R` | the errors that report a program that breaks the rule |
| `Lint` | `R` | the lint that reports it |
| `Level` | `Z` | `debug`, `release` or `both`: the builds that do it |
| `Guarantee` | `Z` | `guaranteed`: a program can rely on it; `permitted`: a compiler can leave it out |
| `Targets` | `Z` | `all`, or the targets that have it |
| `Rules` | `E`, `L`, `Z` | the rules behind the page |

## Sections

In this order. A section that says nothing is left out.

| Pages | Sections |
|---|---|
| `R` | **Rule**, Exceptions, Examples, Verification, Notes, Rationale, See also, History |
| `E` | Message, **Description**, Wrong, Corrected, Notes, See also, History |
| `L` | Synopsis, **Description**, Examples, Notes, See also, History |
| `Z` | **Transformation**, Conditions, When it must not apply, Preserved behaviour, Example, Verification, Notes, Measurements, References, History |

Each page has the section in bold.

## What is binding

1. In a rule, these are binding: the title, the field `Errors`, and the sections *Rule* and *Exceptions*. Everything else explains them.
2. When an example and its rule disagree, the rule is right, and the example is corrected.
3. Words such as *must*, *can't* and *is an error* mean what they say in every rule. A rule can also write MUST, MUST NOT and MAY as [BCP 14](https://www.rfc-editor.org/info/bcp14) defines them.

## Examples

The examples are tests: every compiler of Tsootr has to agree with them. The line that begins a block says what happens.

| Block | Meaning |
|---|---|
| `tsootr` | it compiles, runs, and writes what stands behind `// Output:` |
| `tsootr compile_fail E0303` | it is refused with this error |
| `tsootr no_run` | it compiles, and has no end |
| `tsootr fragment` | a part of a program: only its form is checked |

A block with `text` isn't compiled. Where a program needs several files, the line `-- src/main.tsr` begins each of them.

The examples of a page are compiled together, each in a scope of its own. A rule without an example says under *Verification* where its test is, or why there is none.

## Stability

| Word | Meaning |
|---|---|
| `draft` | it can change with every version |
| `stable` | it belongs to the [core](rules/README.md#versions--the-core), and changes only as the rules about versions allow |
| `deprecated` | it still holds, and will be removed |
| `removed` | it doesn't hold any more |

## Changing a page

When what is binding in a rule changes, its *History* gets a line with the version and the reason. `docs changed` compares two versions of the documents, and refuses a rule that changed without one.

To write a new page, copy the template of its folder: [rules](rules/template.md), [errors](errors/template.md), [reference](reference/template.md), [optimizations](optimizations/template.md). Then `docs lists` puts it into the list, and `docs check` looks at its form, its numbers and its links.
