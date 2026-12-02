# True and false

By the end of this chapter, Rubric has a second type, Bool, with its two values `true` and `false`. Comparisons produce them, and `and`, `or` and `not` combine them. With two types comes the type checker: from here on, Rubric checks every line before it runs a single step of it.

Three decisions shape this chapter. They were made on 2026-11-22.

## <a id="decision.bool"></a>Decision: the second type is Bool

**Status:** accepted, 2026-11-22.

**Context.** A type checker only has work to do once there are two types. The question is which type comes next.

**Forces.** Bool is the smallest type there is, comparisons produce it without new syntax, and every later chapter needs it: choices, loops and tests all turn on true and false. Text is more useful for output, but brings escapes, Unicode and joining rules all at once. Decimal numbers would show the checker refusing to mix them with Ints, but bring rounding and printing rules early.

**Options.** Bool; Text; decimal numbers.

**Choice.** Bool.

**Consequences.** Text and decimal numbers get chapters of their own. Bool arrives without `if`, which waits for the chapter that decides how blocks are written, so that its syntax isn't fixed by accident.

## <a id="decision.logic-words"></a>Decision: logic is spelled in words

**Status:** accepted, 2026-11-22.

**Context.** Combining true and false needs three operations: both, either, and the opposite.

**Forces.** Words, as in Python and Ruby, read like the prose around them, which is Rubric's first goal. Symbols, as in C, Java and Rust, are familiar to most programmers and denser on the page.

**Options.** `and`, `or` and `not`; `&&`, `||` and `!`.

**Choice.** `and`, `or` and `not`.

**Consequences.** Typing a symbol from another language is a mistake, and the error says which word to write instead.

## <a id="decision.no-chaining"></a>Decision: comparisons don't chain

**Status:** accepted, 2026-11-22.

**Context.** On paper, `1 < 2 < 3` means both comparisons hold. In C, it compares the result of `1 < 2` with `3`.

**Forces.** Chaining as on paper, as Python does, reads naturally but is one more rule to learn, and surprises C programmers. C's reading, with static types, is a type error anyway. Refusing to chain, as Rust does, surprises nobody.

**Options.** An error; chaining as on paper; C's left-to-right reading.

**Choice.** An error. Write `1 < 2 and 2 < 3`.

**Consequences.** Every comparison stands alone, and a chain is caught before the program runs, with a message that says what to write.

## <a id="lexer.words"></a>Words

Five words have a meaning so far: `true`, `false`, `and`, `or` and `not`. A word starts with a letter or an underscore, and goes on with letters, digits and underscores.

```rubric example
> true
true
> false
false
```

Any other word is a name. The next chapter gives names their meaning; until then no name means anything, and using one is a mistake:

```rubric error
> yes
error N001: 'yes' is not defined (column 1)
```

A symbol that means logic in another language is a mistake too, and the error says what to write:

```rubric error
> !true
error L001: unexpected character '!'; write 'not' (column 1)
```

```rubric error
> true && false
error L001: unexpected character '&'; write 'and' (column 6)
```

```rubric error
> true || false
error L001: unexpected character '|'; write 'or' (column 6)
```

The lexer reads a word as far as it goes, then looks it up in a table of keywords. A word that isn't a keyword is a name. The keywords table is open, like the symbols table, for later chapters.

```zig slot=token.kinds
kw_true,
kw_false,
kw_and,
kw_or,
kw_not,
name,
```

```zig slot=lex.other
if (isLetter(c)) {
    try lexWord(gpa, &cur, &tokens);
    continue;
}
```

```zig file=src/lang.zig
fn isLetter(c: u8) bool {
    return (c >= 'a' and c <= 'z') or (c >= 'A' and c <= 'Z') or c == '_';
}

const Keyword = struct {
    text: []const u8,
    kind: Token.Kind,
};

const keywords = [_]Keyword{
    .{ .text = "true", .kind = .kw_true },
    .{ .text = "false", .kind = .kw_false },
    .{ .text = "and", .kind = .kw_and },
    .{ .text = "or", .kind = .kw_or },
    .{ .text = "not", .kind = .kw_not },
    // slot: lex.keywords
};

/// Reads the word under the cursor: a keyword, or a name.
fn lexWord(gpa: Allocator, cur: *Cursor, tokens: *std.ArrayList(Token)) Allocator.Error!void {
    const start = cur.i;
    const at = cur.pos();
    while (cur.i < cur.text.len and (isLetter(cur.text[cur.i]) or isDigit(cur.text[cur.i]))) cur.i += 1;
    const word = cur.text[start..cur.i];
    var kind: Token.Kind = .name;
    for (keywords) |keyword| {
        if (std.mem.eql(u8, keyword.text, word)) kind = keyword.kind;
    }
    try tokens.append(gpa, .{ .kind = kind, .at = at, .text = word });
}
```

`true` and `false` are values, and a name is a value looked up by its text. The session gains a table of names, empty for now, and the parser reads all three where it expects a value.

```zig slot=expr.kinds
boolean: bool,
name: Name,
```

```zig file=src/lang.zig
pub const Name = struct {
    text: []const u8,
    at: Pos,
};

/// What a name means: its type and its value.
pub const Binding = struct {
    ty: Type,
    value: Value,
    // slot: binding.fields
};
```

```zig slot=session.fields
names: std.StringHashMapUnmanaged(Binding) = .empty,
```

```zig slot=parse.primary
.kw_true, .kw_false => {
    p.pos += 1;
    return p.node(.{ .boolean = token.kind == .kw_true });
},
.name => {
    p.pos += 1;
    return p.node(.{ .name = .{ .text = token.text, .at = token.at } });
},
```

```zig slot=value.kinds
boolean: bool,
```

```zig slot=show.kinds
.boolean => |b| return if (b) "true" else "false",
```

```zig slot=eval.kinds
.boolean => |b| return .{ .boolean = b },
.name => |n| {
    // slot: eval.name
    return s.names.get(n.text).?.value;
},
```

The hints for symbols from other languages fill the lexer's slot for characters it can't read:

```zig slot=lex.unknown
const hint: ?[]const u8 = switch (c) {
    '!' => "not",
    '&' => "and",
    '|' => "or",
    else => null,
};
if (hint) |word| return fail(gpa, out, "L001", cur.pos(), "unexpected character '{c}'; write '{s}'", .{ c, word });
```

## <a id="eval.comparison"></a>Comparing

Six operators compare two values and answer with a Bool:

| Operator | Means |
| --- | --- |
| `==` | equal |
| `!=` | not equal |
| `<` | less than |
| `<=` | less than or equal |
| `>` | greater than |
| `>=` | greater than or equal |

```rubric example
> 1 == 1
true
> 1 != 2
true
> 2 <= 1
false
> 10 > 9
true
> 3 >= 3
true
```

Arithmetic comes before comparison, so both sides are worked out first:

```rubric example
> 1 + 2 == 3
true
> 2 * 3 < 7
true
```

Bools can be compared for equality too:

```rubric example
> true == true
true
> true != false
true
```

The six comparisons are symbols, operators and parser rows. The lexer takes the longest symbol that matches, so `<=` is never read as `<` followed by something else.

```zig slot=token.kinds
equal_equal,
bang_equal,
less,
less_equal,
greater,
greater_equal,
```

```zig slot=lex.symbols
.{ .text = "==", .kind = .equal_equal },
.{ .text = "!=", .kind = .bang_equal },
.{ .text = "<", .kind = .less },
.{ .text = "<=", .kind = .less_equal },
.{ .text = ">", .kind = .greater },
.{ .text = ">=", .kind = .greater_equal },
```

```zig slot=op.kinds
equal,
not_equal,
less,
less_equal,
greater,
greater_equal,
```

```zig slot=op.spelling
.equal => "==",
.not_equal => "!=",
.less => "<",
.less_equal => "<=",
.greater => ">",
.greater_equal => ">=",
```

Ordering compares two Ints. Equality compares any two values of the same type, through a function that later chapters extend as they add kinds of value.

```zig slot=eval.binary-ops
.less, .less_equal, .greater, .greater_equal => {
    const a = left.int;
    const b = right.int;
    return .{ .boolean = switch (op) {
        .less => a < b,
        .less_equal => a <= b,
        .greater => a > b,
        .greater_equal => a >= b,
        else => unreachable,
    } };
},
.equal => return .{ .boolean = equal(left, right) },
.not_equal => return .{ .boolean = !equal(left, right) },
```

```zig file=src/lang.zig
/// Whether two values of the same type are equal.
pub fn equal(a: Value, b: Value) bool {
    switch (a) {
        .int => |n| return n == b.int,
        .boolean => |x| return x == b.boolean,
        // slot: eval.equal
    }
}
```

## <a id="parser.no-chaining"></a>One comparison at a time

A comparison can't follow another without parentheses. Equality counts as a comparison, so `1 < 2 == true` is a chain as well.

```rubric error
> 1 < 2 < 3
error P005: comparisons can't be chained; use 'and' (column 7)
```

```rubric error
> 1 < 2 == true
error P005: comparisons can't be chained; use 'and' (column 7)
```

Parentheses make the order explicit, and then it is allowed:

```rubric example
> (1 < 2) == true
true
```

All six comparisons have power 30, below arithmetic. Each row says it is a comparison, and after the parser builds one, it refuses to go on to another:

```zig slot=parse.infix-fields
comparison: bool = false,
```

```zig slot=parse.infixes
.{ .kind = .equal_equal, .op = .equal, .power = 30, .comparison = true },
.{ .kind = .bang_equal, .op = .not_equal, .power = 30, .comparison = true },
.{ .kind = .less, .op = .less, .power = 30, .comparison = true },
.{ .kind = .less_equal, .op = .less_equal, .power = 30, .comparison = true },
.{ .kind = .greater, .op = .greater, .power = 30, .comparison = true },
.{ .kind = .greater_equal, .op = .greater_equal, .power = 30, .comparison = true },
```

```zig slot=parse.after-infix
if (row.comparison) {
    if (infixFor(p.peek().kind)) |next| {
        if (next.comparison) return fail(p.gpa, p.out, "P005", p.peek().at, "comparisons can't be chained; use 'and'", .{});
    }
}
```

Parentheses end the chain, because the parser reads a parenthesized expression as one operand, and starts counting again outside it.

## <a id="eval.logic"></a>And, or, not

`and` is true when both sides are. `or` is true when either side is. `not` turns true into false and false into true.

```rubric example
> true and false
false
> true or false
true
> not true
false
```

`not` comes after comparison, so `not 1 > 2` asks whether `1 > 2` is false. `and` comes before `or`, as multiplication comes before addition.

```rubric example
> not 1 > 2
true
> true or false and false
true
> (true or false) and false
false
> not (1 > 2) and 3 >= 3
true
```

`and` and `or` stop as soon as the answer is known. When the left side of `and` is false, or the left side of `or` is true, the right side never runs:

```rubric example
> false and 1 / 0 == 0
false
> true or 1 / 0 == 0
true
```

When the right side does run, its errors are real:

```rubric error
> true and 1 / 0 == 0
error R002: division by zero
```

`and` has power 20 and `or` 10, both below comparison. `not` is a prefix operator with power 25: its operand may contain comparisons, but stops at `and` and `or`.

```zig slot=op.kinds
logical_and,
logical_or,
logical_not,
```

```zig slot=op.spelling
.logical_and => "and",
.logical_or => "or",
.logical_not => "not",
```

```zig slot=parse.infixes
.{ .kind = .kw_and, .op = .logical_and, .power = 20 },
.{ .kind = .kw_or, .op = .logical_or, .power = 10 },
```

```zig slot=parse.prefixes
.{ .kind = .kw_not, .op = .logical_not, .power = 25 },
```

```zig slot=eval.unary
.logical_not => return .{ .boolean = !value.boolean },
```

Stopping early happens before the evaluator works out both sides. For `and` and `or`, it evaluates the left side alone; if that settles the answer, it is the answer.

```zig slot=eval.binary
if (b.op == .logical_and or b.op == .logical_or) {
    const first = try evaluate(s, out, b.left);
    if (first.boolean == (b.op == .logical_or)) return first;
    return evaluate(s, out, b.right);
}
```

## <a id="parser.precedence"></a>The order of everything

From the loosest to the tightest, the levels are:

| Level | Operators | Within the level |
| --- | --- | --- |
| Either | `or` | left to right |
| Both | `and` | left to right |
| Opposite | `not` | applies to what follows |
| Comparison | `==` `!=` `<` `<=` `>` `>=` | one at a time |
| Sum | `+` `-` | left to right |
| Product | `*` `/` `%` | left to right |
| Negation | `-` | applies to what follows |

Parentheses come before all of them.

```rubric example
> 1 + 2 * 3 == 7 and not false
true
```

## <a id="types.check"></a>The type checker

Every value now has a type: Int or Bool. Before Rubric runs a line, the type checker works out the type of every part of it, and refuses the line if any operator is given the wrong type. Nothing runs until the whole line checks.

So a line can fail to check even when running it would have stopped earlier for another reason. Here, the division by zero never happens, because the line is refused before it runs:

```rubric error
> 5 / 0 + true
error T001: '+' needs two Ints, not Int and Bool (column 7)
```

Type errors start with T, and point at the operator that can't accept what it was given.

A type is one of a few kinds, with a slot for the kinds later chapters add, and a name for messages.

```zig file=src/lang.zig
/// The type of a value.
pub const Type = union(enum) {
    int: void,
    boolean: void,
    // slot: type.kinds
};

/// How a type is written, for messages.
pub fn typeName(gpa: Allocator, t: Type) Allocator.Error![]const u8 {
    _ = gpa;
    switch (t) {
        .int => return "Int",
        .boolean => return "Bool",
        // slot: type.names
    }
}

/// Whether two types are the same.
pub fn sameType(a: Type, b: Type) bool {
    if (std.meta.activeTag(a) != std.meta.activeTag(b)) return false;
    switch (a) {
        .int, .boolean => return true,
        // slot: type.same
    }
}
```

The checker walks the tree as the evaluator does, but computes a type instead of a value. A name's type comes from the session's table, and a name that isn't there is error N001. Each operator's rule is one arm of a switch, filled in by the sections that follow.

```zig file=src/lang.zig
/// Works out an expression's type, or finds the mistake that stops it.
pub fn check(s: *Session, out: *Failure, expr: *const Expr) Error!Type {
    switch (expr.*) {
        .number => return .int,
        .boolean => return .boolean,
        .name => |n| {
            // slot: check.name
            if (s.names.get(n.text)) |binding| return binding.ty;
            return fail(s.gpa, out, "N001", n.at, "'{s}' is not defined", .{n.text});
        },
        .unary => |u| {
            const operand = try check(s, out, u.operand);
            return checkUnary(s.gpa, out, u, operand);
        },
        .binary => |b| {
            const left = try check(s, out, b.left);
            const right = try check(s, out, b.right);
            return checkBinary(s.gpa, out, b, left, right);
        },
        // slot: check.kinds
    }
}

fn checkUnary(gpa: Allocator, out: *Failure, u: Unary, t: Type) Error!Type {
    switch (u.op) {
        // slot: check.unary
        else => unreachable,
    }
}

fn checkBinary(gpa: Allocator, out: *Failure, b: Binary, left: Type, right: Type) Error!Type {
    const op = spelling(b.op);
    switch (b.op) {
        // slot: check.binary
        else => unreachable,
    }
}
```

The checker runs in the slot the session left between parsing and evaluating. Nothing is evaluated unless the whole line checks.

```zig slot=run.check
_ = try check(s, out, expr);
```

## <a id="types.arithmetic"></a>Arithmetic needs Ints

`+`, `-`, `*`, `/` and `%` take two Ints. Negation takes one.

```rubric error
> 1 + true
error T001: '+' needs two Ints, not Int and Bool (column 3)
```

```rubric error
> -true
error T001: '-' needs an Int, not Bool (column 1)
```

```zig slot=check.unary
.negate => {
    if (t != .int) return fail(gpa, out, "T001", u.at, "'-' needs an Int, not {s}", .{try typeName(gpa, t)});
    return .int;
},
```

```zig slot=check.binary
.add, .subtract, .multiply, .divide, .remainder => {
    if (left != .int or right != .int)
        return fail(gpa, out, "T001", b.at, "'{s}' needs two Ints, not {s} and {s}", .{ op, try typeName(gpa, left), try typeName(gpa, right) });
    return .int;
},
```

## <a id="types.comparison"></a>Comparison needs matching types

`<`, `<=`, `>` and `>=` take two Ints. Bools have no order.

```rubric error
> true < false
error T002: '<' needs two Ints, not Bool and Bool (column 6)
```

`==` and `!=` take two values of the same type. An Int is never equal to a Bool, and asking is a mistake rather than a `false`.

```rubric error
> 1 == true
error T003: '==' needs two values of the same type, not Int and Bool (column 3)
```

```zig slot=check.binary
.less, .less_equal, .greater, .greater_equal => {
    if (left != .int or right != .int)
        return fail(gpa, out, "T002", b.at, "'{s}' needs two Ints, not {s} and {s}", .{ op, try typeName(gpa, left), try typeName(gpa, right) });
    return .boolean;
},
.equal, .not_equal => {
    if (!sameType(left, right))
        return fail(gpa, out, "T003", b.at, "'{s}' needs two values of the same type, not {s} and {s}", .{ op, try typeName(gpa, left), try typeName(gpa, right) });
    return .boolean;
},
```

## <a id="types.logic"></a>Logic needs Bools

`and`, `or` and `not` take Bools. Rubric never treats a number as true or false.

```rubric error
> 1 and true
error T004: 'and' needs two Bools, not Int and Bool (column 3)
```

```rubric error
> not 5
error T004: 'not' needs a Bool, not Int (column 1)
```

```zig slot=check.unary
.logical_not => {
    if (t != .boolean) return fail(gpa, out, "T004", u.at, "'not' needs a Bool, not {s}", .{try typeName(gpa, t)});
    return .boolean;
},
```

```zig slot=check.binary
.logical_and, .logical_or => {
    if (left != .boolean or right != .boolean)
        return fail(gpa, out, "T004", b.at, "'{s}' needs two Bools, not {s} and {s}", .{ op, try typeName(gpa, left), try typeName(gpa, right) });
    return .boolean;
},
```

## What this chapter leaves for later

Rubric has two types and checks them, but a line still can't remember anything: the table of names is empty. The next chapter fills it. After that come blocks, and with them `if`.
