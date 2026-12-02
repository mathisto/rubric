<!-- prose only -->
# Blocks and choices

By the end of this chapter, Rubric can choose. `if` picks one of two values, typed input can run over several lines, and a block of lines can hold names of its own that vanish when the block ends. Blocks are marked by indentation.

## <a id="decision.blocks"></a>Decision: blocks by indentation

**Status:** accepted, 2026-12-02.

**Context.** Every language picks how a block of code begins and ends. The choice shows in every program written in it.

**Forces.** Indentation shows the structure without extra symbols, and programmers indent anyway, so the indentation and the structure can never disagree. It reads closest to prose, which is Rubric's first goal. But pasted code can lose its indentation. Braces, as in Zig, Rust and Go, survive any paste and any reformat, and cost a line and two symbols per block. Keywords such as `do` and `end`, as in Ruby and Lua, are paste-safe and wordy.

**Options.** Indentation; braces; keywords that close blocks.

**Choice.** Indentation. A line ending in `:` opens a block, and the lines indented under it are inside it.

**Consequences.** Indentation is spaces only. A block's end is where its indentation ends. Braces are the first fork the book will explore, judged on the eight reference programs.

## <a id="decision.if-value"></a>Decision: if gives a value

**Status:** proposed, 2026-12-02.

**Context.** A choice can do something or produce something. Many languages keep a statement `if` and a separate expression form, such as C's `?:`.

**Forces.** One `if` that gives a value, as in Rust and Kotlin, covers both uses and keeps the language small. Without an `else`, there is no value for the false case.

**Options.** `if` gives a value; `if` is a statement, with a separate expression form.

**Choice.** `if` gives a value. Without `else`, its value is `()`, the empty value, whose type is also written `()`.

**Consequences.** `let sign = if n < 0: -1 else: 1` needs no other construct. Both branches of an `if` with `else` must have the same type.

## <a id="decision.continuation"></a>Decision: typed input continues on lines starting with ...

**Status:** proposed, 2026-12-02.

**Context.** A block needs several lines, but a transcript has one typed line per answer.

**Forces.** Python's interactive shell marks continued lines with `...`, and readers who know Python recognize it at once.

**Options.** `...` lines; a blank line to end the input; a different marker.

**Choice.** A line starting with `... ` continues the typed input above it. The answer comes after the last continued line.

**Consequences.** The column in an error counts from the first character after `... `, and the line counts from the first typed line.

## <a id="examples.continuation"></a>Typed input over several lines

A typed line can continue onto the lines after it, each starting with `... `:

```rubric example
> if 2 > 1:
...     10
... else:
...     20
10
```

## <a id="blocks.indentation"></a>Indentation

A line ending in `:` opens a block. The lines under it, indented further, are inside it, and the block ends where the indentation returns to where it was. Any number of spaces opens a block, as long as every line in the block uses the same number.

A block must follow the `:`:

```rubric error
> if true:
... 5
error P010: expected an indented block after ':' (line 2, column 1)
```

Indentation is spaces. A tab is a mistake, because a tab's width depends on the editor:

```rubric error
> if true:
... 	1
error L006: indent with spaces, not tabs (line 2, column 1)
```

A line that steps back out must land exactly on the indentation of a block above it:

```rubric error
> if true:
...         1
...     2
error L007: this line's indentation matches no block above it (line 3, column 5)
```

Blank lines, and lines that hold only a comment, don't count. Inside parentheses, a new line is only a space, so a long value can be split across lines:

```rubric example
> (1 + 2 +
...     3)
6
```

## <a id="choice.if"></a>Choosing with if

`if`, a condition, `:` and a value; then `else`, `:` and another value. The answer is the first value when the condition is true, and the second when it is false. A short choice fits on one line:

```rubric example
> if 1 > 2: 10 else: 20
20
> let sign = if -5 < 0: -1 else: 1
sign: Int = -1
```

`else if` chains choices, and the first true condition wins:

```rubric example
> let n = 0
n: Int = 0
> if n > 0:
...     1
... else if n < 0:
...     -1
... else:
...     0
0
```

Without `else`, there is no value for the false case, and the `if` gives `()`, the empty value:

```rubric example
> if false: 1
()
```

## <a id="blocks.value"></a>A block's value

A block's lines run in order, and the block's value is the value of its last line. A line in a block can define a name, as at the top of a transcript:

```rubric example
> let size = 7
size: Int = 7
> if size > 5:
...     let extra = size - 5
...     extra * 2
... else:
...     0
4
```

When the last line defines or assigns a name, the block's value is `()`.

## <a id="blocks.scope"></a>Names inside blocks

A name defined in a block belongs to that block, and disappears when the block ends:

```rubric error
> let n = 5
n: Int = 5
> if n > 3:
...     let half = n / 2
...     half + 1
... else:
...     0
3
> half
error N001: 'half' is not defined (column 1)
```

A name defined in a block may reuse a name from outside it. Inside the block, the inner one wins; after it, the outer one is back:

```rubric example
> let x = 1
x: Int = 1
> if true:
...     let x = 2
...     x * 10
... else:
...     0
20
> x
1
```

A block can give a new value to a `var` from outside it, and the change outlasts the block:

```rubric example
> var total = 0
total: Int = 0
> if true:
...     total = total + 10
...     total
... else:
...     0
10
> total
10
```

## <a id="types.if"></a>Choices need a Bool and matching branches

The condition of an `if` must be a Bool:

```rubric error
> if 1: 2 else: 3
error T007: 'if' needs a Bool, not Int (column 1)
```

With `else`, both branches give the value of the `if`, so they must have the same type:

```rubric error
> if true: 1 else: false
error T006: the branches of 'if' have different types: Int and Bool (column 1)
```

## What this chapter leaves for later

Rubric can choose, but not repeat, and a block can't yet be given a name and used again. Functions come next, then loops.
