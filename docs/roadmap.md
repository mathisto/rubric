# Roadmap

The first edition of the book is done when all eight reference programs from Chapter 2 run as tested examples, every chapter has its code, and the gate passes in CI. Matt then reads the book from the start, as a tutorial; that read-through is the QA. Part Two comes after.

The design behind these chapters is in [design.md](design.md), and the way each one is written is in [process.md](process.md). Each row is one chapter: its prose lands in one commit, its code in the next.

**Status** is one of: done, prose (code waiting), next, planned.

## Part One: the language

| # | Chapter | File | Delivers | Reference programs | Status |
| --- | --- | --- | --- | --- | --- |
| 0 | Incipit | `README.md` | What Rubric is and how the book is made | | done |
| 1 | The book reads itself | `book/code.md` | The extractor, the gate, `gen` | | done |
| 2 | What Rubric is for | `book/goals.md` | Purpose, types, execution; goals; reference programs | | done (goals proposed) |
| 3 | Whole numbers | `book/numbers.md` | Int, arithmetic, transcripts, coded errors, the runner | | done |
| 4 | True and false | `book/truth.md` | Bool, comparison, logic, the type checker | | prose |
| 5 | Names | `book/names.md` | `let`, `var`, comments, continuation lines, names that last a transcript | | planned |
| 6 | Blocks and choices | `book/blocks.md` | Indentation, `if` as an expression, the decision on blocks | | planned |
| 7 | Functions | `book/functions.md` | `fn`, signatures, `return`, recursion, inference inside a body | | planned |
| 8 | Repeating | `book/loops.md` | `while`, `for` over ranges, `break`, `continue` | | planned |
| 9 | Text | `book/text.md` | Text, escapes, interpolation, length, joining | | planned |
| 10 | Whole programs | `book/programs.md` | `main`, arguments, `print`, exit codes, `rubric program` examples, `.rubric` files | Greeting | planned |
| 11 | Lists | `book/lists.md` | List literals, indexing to `Option`, `for` over lists, growing a `var` list | | planned |
| 12 | Functions as values | `book/closures.md` | `fn(x) => ...`, generic functions, `map`, `filter`, `fold`, sorting by a key | | planned |
| 13 | Records | `book/records.md` | Records, fields, updating a copy | | planned |
| 14 | Variants and match | `book/variants.md` | Variants, exhaustive `match`, `Option` | Calculator | planned |
| 15 | Failure | `book/failure.md` | `Result`, `try`, `or_error`, failing programs | Ledger | planned |
| 16 | Maps and files | `book/maps.md` | `Map`, reading files, the first standard library chapter | Word count | planned |
| 17 | Modules | `book/modules.md` | Files as modules, `import`, `pub`, reading standard input | Rooms | planned |
| 18 | Memory | `book/memory.md` | Counting, mutable value semantics, resource types, the C boundary as a plan | Queens | planned |
| 19 | Tasks | `book/tasks.md` | `spawn`, scopes, channels, the interpreter on `std.Io` | | planned |
| 20 | The network | `book/network.md` | Sockets and HTTP in the standard library, local-only examples | Server, Workers | planned |
| A | Decisions | `book/decisions.md` | Every decision, rejected ideas, non-goals, in one index | | planned |
| B | Colophon | `book/colophon.md` | How the book is made, and its voice | | done |

The order may shift when a chapter turns out to need something a later one teaches; the reference program column is the fixed point. The Queens program also sets a speed bar: eight queens must run within a few seconds on the interpreter, or the chapter says honestly why not and what Part Two does about it.

## Small debts to pay along the way

- The site shows Zig without color; mdBook's highlighter has no Zig grammar. A small grammar of our own, loaded through mdBook's `additional-js`, would fix it, and Rubric needs one anyway.
- Chapter 2's goals, non-goals and reference programs are still proposed; Matt's read-through settles them.
- The reference programs need a home outside the book once they exist: `corpus/`, each with its expected output, run by the gate.

## Finish line for this run

All of these hold:

1. Chapters 4 to 20 and appendix A are written, with code, and none still starts with `<!-- prose only -->`.
2. All eight reference programs run as `rubric program` examples with their exact output, and also live in `corpus/`.
3. The gate passes on hopper and in CI, and the site at <https://rubric.mattkelly.io> shows every chapter.
4. The Incipit's status, this roadmap and [design.md](design.md) match what the book says.
5. A QA guide, `docs/qa.md`, tells Matt how to read the book as a tutorial: what to type, what to look for, and the proposed decisions waiting for a yes or no.

## Part Two, after the first edition

Not part of this run. In rough order: the compiler and in-place reuse; the C boundary; and our own publisher, with Rubric and Zig highlighting. Then the first fork, braces against indentation, judged on the eight programs. Then interfaces, self-hosting, Campo and Glowdeep in Rubric, and the fork explorer.
