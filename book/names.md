<!-- prose only -->
# Names

By the end of this chapter, a value can have a name, and a transcript remembers it from one line to the next. A name made with `let` never changes; a name made with `var` can. A name can say what type it holds, and a line can end in a comment.

Three decisions shape this chapter. We drafted them while planning the book, and they wait for Matt's read-through.

## <a id="decision.let-var"></a>Decision: let for names that stay, var for names that change

**Status:** proposed, 2026-12-02.

**Context.** A name either always means the same value, or is a place whose value can change. Readers need to know which, at a glance.

**Forces.** Most names in a program never change, and knowing that is half of understanding a line. Swift's `let` and `var` make the difference one word. Rust's `let` and `let mut` make changing names the marked case, at the cost of a longer spelling. One keyword for both, as in Python, hides the difference entirely.

**Options.** `let` and `var`; `let` and `let mut`; one keyword for both.

**Choice.** `let` and `var`.

**Consequences.** Giving a `let` name a new value is an error. Changing a `var` changes only that name; a later chapter shows that no other name can see the change.

## <a id="decision.definition-answers"></a>Decision: a definition answers with its name, type and value

**Status:** proposed, 2026-12-02.

**Context.** Every typed line gets one answer, and a line that defines a name produces no value of its own.

**Forces.** Answering with the value alone hides the type the checker worked out. Answering with nothing breaks the rule that every typed line has an answer. OCaml's interactive shell answers with the name, the type and the value, which shows what inference decided.

**Options.** Name, type and value; the value alone; nothing.

**Choice.** Name, type and value, written the way a definition with a type is written: `x: Int = 5`.

**Consequences.** Readers see the inferred type of every name they define, and the answer reads as a definition they could type back.

## <a id="decision.comments"></a>Decision: comments start with #

**Status:** proposed, 2026-12-02.

**Context.** Code needs notes for the reader that Rubric ignores.

**Forces.** Rubric uses indentation for blocks, like Python, and `#` is Python's comment, and the shell's. `//` is familiar from C, Java and Zig, but is two characters, and Rubric already spends `/` on division.

**Options.** `#`; `//`; `--`.

**Choice.** `#`, to the end of the line.

**Consequences.** `#` can't be used for anything else.

## <a id="names.let"></a>Defining a name

`let`, a name, `=` and a value define the name. The answer shows the name, the type the checker worked out, and the value:

```rubric example
> let answer = 6 * 7
answer: Int = 42
> answer + 1
43
> answer == 42
true
```

A transcript remembers every name defined in it, until the transcript ends. Defining a name again replaces it, and the new value may have a different type:

```rubric example
> let x = 1
x: Int = 1
> let x = x > 0
x: Bool = true
```

A name must be defined before it is used, as Chapter 4 showed:

```rubric error
> let y = z + 1
error N001: 'z' is not defined (column 9)
```

## <a id="names.var"></a>Names that change

A name defined with `var` can be given a new value with `=`. The answer shows the name's new value:

```rubric example
> var count = 0
count: Int = 0
> count = count + 1
count: Int = 1
> count = count * 10
count: Int = 10
```

A name defined with `let` can't change:

```rubric error
> let limit = 3
limit: Int = 3
> limit = 4
error N002: 'limit' can't change, because it was made with let (column 1)
```

A name keeps its type for as long as it exists. A new value must have the same type:

```rubric error
> var ready = false
ready: Bool = false
> ready = 1
error T005: 'ready' has type Bool, but the value has type Int (column 9)
```

`=` gives a name a value, and only at the start of a line. Anywhere else it is a mistake, most often a comparison missing its second `=`:

```rubric error
> 1 + 1 = 2
error P008: '=' gives a name a value; to compare, write '==' (column 7)
```

## <a id="names.annotations"></a>Saying the type

A definition may say the type of its name, after a colon. The checker still works the type out, and the two must agree:

```rubric example
> let total: Int = 10 + 5
total: Int = 15
> let done: Bool = total > 10
done: Bool = true
```

```rubric error
> let flag: Bool = 1
error T005: 'flag' has type Bool, but the value has type Int (column 18)
```

A type is written with a capital letter. A capitalized word that names no type is a mistake:

```rubric error
> let size: Number = 4
error N004: 'Number' is not a type (column 11)
```

## <a id="names.rules"></a>What a name looks like

A name is a word: a letter or underscore, then letters, digits and underscores. Names of values start with a lowercase letter, and join words with underscores. Capitals are for types.

```rubric example
> let words_per_line = 12
words_per_line: Int = 12
```

```rubric error
> let Total = 5
error N003: 'Total' starts with a capital letter; names of values are lowercase (column 5)
```

A keyword can't be a name:

```rubric error
> let and = 1
error P006: expected a name after 'let' (column 5)
```

## <a id="lexer.comments"></a>Comments

`#` starts a comment, which runs to the end of the line. Rubric ignores it:

```rubric example
> 6 * 7  # the answer
42
> let width = 80  # characters
width: Int = 80
```

## What this chapter leaves for later

Names last for a whole transcript, and every name is visible everywhere. The next chapter brings blocks, which give names a smaller home, and typed input that runs over several lines.
