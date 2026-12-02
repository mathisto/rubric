# Rubric's design direction

This is the shape Rubric is growing toward, written down before the chapters that build it, so that the finished language holds no surprises. The book remains the authority: each choice here becomes a decision section in the chapter that needs it, and may change when writing that chapter shows a better way. When it changes, this page changes with it.

Every choice is marked:

- **Matt's decision**: chosen by Matt. The chapter records it as accepted.
- **Drafted**: chosen by us while planning. The chapter records it as proposed, and Matt's read-through accepts or changes it.

## Already in the book

| Choice | Where | Status |
| --- | --- | --- |
| General-purpose; it will one day run Campo and Glowdeep | Chapter 2 | Matt's decision |
| Static types, mostly inferred | Chapter 2 | Matt's decision |
| A tree-walking interpreter first, a compiler later | Chapter 2 | Matt's decision |
| Examples are transcripts | Chapter 3 | Matt's decision |
| 64-bit Int that refuses to overflow | Chapter 3 | Matt's decision |
| Division rounds down | Chapter 3 | Matt's decision |
| Errors are coded, one line each | Chapter 3 | Matt's decision |
| Bool is the second type | Chapter 4 | Matt's decision |
| `and`, `or`, `not` | Chapter 4 | Matt's decision |
| Comparisons don't chain | Chapter 4 | Matt's decision |

## Decided on 2026-12-02

| Choice | Status |
| --- | --- |
| The first edition ends when all eight reference programs run as tested examples | Matt's decision |
| Blocks are marked by indentation | Matt's decision |
| Failure is a value: `Result`, `Option` and `try`; no exceptions, no null | Matt's decision |
| Memory: immutable values, counted automatically, reused in place when unique; opt-in move-only resource types; a C boundary for manual memory | Matt's decision |

### Memory, in more detail

Matt chose a three-layer model on 2026-12-02.

1. **The default.** Values are immutable and freed by reference counting the moment nothing uses them. When the compiler can see that a value has a single owner, an update reuses its memory in place, so code that reads as immutable runs like mutation in the common case. Koka calls this Perceus ([the PLDI 2021 paper](https://www.microsoft.com/en-us/research/publication/perceus-garbage-free-reference-counting-with-reuse/)); Roc and Lean 4 do the same. Immutable values can't form cycles, the classic weakness of reference counting.
2. **Resource types.** A type can be declared move-only, for file handles, sockets and hot paths. It is never counted or copied, and the type checker makes sure it is used once and closed. Swift's noncopyable types are the model ([SE-0390](https://github.com/swiftlang/swift-evolution/blob/main/proposals/0390-noncopyable-structs-and-enums.md)).
3. **The C boundary.** Functions written in C can be declared in a module set apart for them, for anything that needs manual memory.

The interpreter counts references and enforces resource types. In-place reuse and the C boundary need the compiler, so they land in Part Two. The book specifies all three in the first edition, and says which parts run where.

## Drafted while planning

These fill the gaps the decisions leave. Each becomes a proposed decision in its chapter.

### Syntax

- **Comments** start with `#` and run to the end of the line.
- **Names** are lowercase words joined by underscores: `word_count`. Types are capitalized: `Point`, `List(Int)`.
- **Bindings**: `let` names a value that never changes; `var` names one that can. Values themselves are never shared and changed at once: changing a `var` changes only that variable, as in Swift. This is called mutable value semantics, and it fits the memory model, because a `var` is usually a value's only owner.
- **Blocks** open with a colon at the end of a line, and contain the lines indented under it. Tabs are an error; indentation is spaces.
- **Everything is an expression.** `if` and `match` give values, and a block's value is its last line.
- **Transcripts** gain continuation lines starting with `... `, for typed input that spans several lines, as in Python. Names defined in a transcript last until the end of its block.

A sketch of the language as the first edition will have it:

```text
# The Calculator reference program, in outline.
variant Expr:
    Number(value: Int)
    Add(left: Expr, right: Expr)
    Multiply(left: Expr, right: Expr)

fn evaluate(expr: Expr) -> Int:
    match expr:
        Number(value) => value
        Add(left, right) => evaluate(left) + evaluate(right)
        Multiply(left, right) => evaluate(left) * evaluate(right)

fn main(args: List(Text)) -> Result((), Text):
    let line = try args.first().or_error("give me a sum to work out")
    let expr = try parse(line)
    print("{line} = {evaluate(expr)}")
    Ok(())
```

### Types

- **Int** and **Bool**, as built. **Float** for 64-bit decimal numbers, never mixed with Int without an explicit conversion. **Text** for UTF-8 text, with interpolation: `"{name} has {count} items"`.
- **Records** group named fields; **variants** offer a choice of cases, each with its own fields. `match` must cover every case, and the type checker says which ones are missing.
- **List(a)** and **Map(k, v)** are the built-in collections. Reading an element that might not exist gives an `Option`: `items.get(3)` is `Some(x)` or `None`.
- **Option(a)** and **Result(a, e)** are ordinary variants from the standard library.
- **Generic types** are written with lowercase type variables, as in Gleam and ML: `fn first(items: List(a)) -> Option(a)`.
- **Function signatures** are written in full; types inside a function are inferred. Functions are values, written `fn(x) => x * 2`.
- **Methods** are ordinary functions called with a dot: `items.len()` means `len(items)`, as in Nim. This gives method-style reading without classes.
- **No classes, no inheritance, and no user-defined interfaces** in the first edition. Equality, ordering and hashing are built in for every type that can support them. Interfaces get a decision in Part Two.

### Errors

Error codes start with a letter for the stage that found them: L lexer, P parser, N names, T types, R running. A word that isn't a keyword is always a name, so an unknown word is N001, "not defined", from Chapter 4 on.

A function that can fail returns `Result(value, error)`. `try` unwraps a success or returns the failure to the caller at once. A program that ends with a failure prints it and exits with a nonzero code. An `Option` converts to a `Result` with `or_error`.

### Concurrency

Drafted: **structured tasks**. `spawn` starts a task inside a scope, and the scope doesn't end until every task in it has. Tasks share nothing that can change, because values are immutable; they communicate by return values and by **channels**. The interpreter runs tasks on Zig 0.17's `std.Io`, so waiting on the network doesn't block other tasks. Trio's nurseries and Swift's task groups are the model.

### Modules and programs

- One file is one module. `import text` brings in a module; `pub` marks what a module offers.
- A program is a module with `fn main(args: List(Text)) -> Result((), e)`.
- Source files outside the book end in `.rubric`.
- A standard library ships with the interpreter, written in Zig at first: text, lists, maps, files, the network and time.

### Longer examples

Transcripts suit one-line facts. Whole programs appear as a block labeled `rubric program`, followed by a block labeled `text output` holding exactly what the program prints. Settings on the program block give it arguments and standard input. The runner checks the output like a transcript answer.

The network examples use only the local machine. The Workers reference program fetches its pages from the Server reference program, started by the same example, so the gate never depends on the internet.

## Part Two, after the first edition

Planned, not written in this run:

- **A compiler**, most likely to C, which must pass every example in the book. It brings in-place reuse and the C boundary.
- **Self-hosting**: Rubric's implementation rewritten in Rubric, chapter by chapter, until Zig is no longer needed.
- **Our own publisher**, replacing mdBook, which knows the book's blocks, rules and forks, and colors Rubric and Zig.
- **The fork explorer**: forks compiled to WebAssembly, side by side in the browser.
- **Interfaces**, and the other decisions deferred from the first edition.
- **Campo and Glowdeep** in Rubric.
