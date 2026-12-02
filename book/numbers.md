# Whole numbers

By the end of this chapter, Rubric runs its first programs. They are small: whole numbers, and arithmetic on them. But every example below runs on every commit, and from here on the book checks what it says about the language, not only about itself.

Four decisions shape this chapter. They were made on 2026-11-22, and each one shows up in every chapter after it.

## <a id="decision.transcripts"></a>Decision: examples are transcripts

**Status:** accepted, 2026-11-22.

**Context.** An example has to show the reader what Rubric does, and give the gate something exact to check.

**Forces.** A transcript, like a session at a terminal, shows each result next to the line that produced it, and needs no printing or comment syntax. Assertions such as `1 + 2 == 3` are compact, but need true and false before anything else, and show no results. A program followed by its output suits long programs and is heavy for one-line facts.

**Options.** Transcripts; assertions; a program and its output.

**Choice.** Transcripts. Python's doctest and Elixir's interactive shell work the same way.

**Consequences.** Examples read the same on GitHub and on the website. Error examples look like the rest. Longer programs, such as the reference programs, will need the program-and-output form as well, decided when they arrive.

## <a id="decision.integers"></a>Decision: 64-bit integers that refuse to overflow

**Status:** accepted, 2026-11-22.

**Context.** A whole number needs a size, and arithmetic can produce a result too big for it.

**Forces.** Sixty-four bits is the size the machine does fastest and the size real programs need. Integers that grow without limit, as in Python, never overflow but make every operation slower. Wrapping around, as in C and Java, is fast and is the classic silent bug. Refusing, as Swift does, is safe and costs a check.

**Options.** 64-bit, overflow is an error; unlimited size; 64-bit, wrapping.

**Choice.** 64-bit signed integers, and a result that doesn't fit is an error.

**Consequences.** Rubric never quietly gives a wrong number. A program that needs larger numbers will need a separate type, decided if one ever does.

## <a id="decision.division"></a>Decision: division rounds down

**Status:** accepted, 2026-11-22.

**Context.** When one integer doesn't divide another evenly, `-7 / 2` has two reasonable answers: `-3`, rounding toward zero, or `-4`, rounding down.

**Forces.** Rounding toward zero is what C, Java, Rust, Go and Swift do, so most programmers expect it. Rounding down keeps arithmetic regular: `a == (a / b) * b + a % b` always holds, and the remainder has the sign of the divisor, so `x % 2` is always `0` or `1`. Python, Ruby and Haskell round down.

**Options.** Round down; round toward zero; no `/` on integers, with division spelled out by name.

**Choice.** Round down. `%` gives the matching remainder.

**Consequences.** A reader who expects C's answer will meet a different one on negative numbers. The examples below show it plainly, and the remainder is never negative when the divisor is positive.

## <a id="decision.errors"></a>Decision: errors are coded, one line each

**Status:** accepted, 2026-11-22.

**Context.** Every mistake Rubric can report is part of the language, and appears in this book with its exact wording.

**Forces.** A code makes an error easy to search for and gives it a home in the book. A bare sentence is friendlier at first glance and harder to look up. Messages that draw the line of code with a caret under the problem, as Elm and Rust do, are the clearest for real programs and long for one-line examples.

**Options.** A code and one line; a plain sentence; several lines with the code drawn.

**Choice.** A code and one line, as the section on errors below describes. The drawn form may come later, for whole programs.

**Consequences.** Every error has a code that never changes meaning. The first letter says which stage found it.

## <a id="examples.transcript"></a>How an example reads

An example is a transcript. A line that starts with `>` and a space is typed in; the line after it is Rubric's answer.

```rubric example
> 1 + 2
3
> 6 * 7
42
```

Each typed line gets one answer, and the answer must match exactly, character for character. A typed line can't continue onto the next line yet.

A block labeled `rubric example` must not contain an error. A block labeled `rubric error` is the opposite: its last answer must be an error. Lines before the last may set the scene, and must answer without errors.

```rubric error
> 10 - 3
7
> 10 / 0
error R002: division by zero
```

The gate runs every example and every error in the book on every commit. An example that doesn't run, or answers differently, fails the commit.

There is one exception, for the order the book is written in. A chapter's prose is committed before its code, and until the code lands, its examples can't pass. Such a chapter starts with the line `<!-- prose only -->`, which GitHub and the website both hide. The runner counts its examples as waiting, reports how many, and doesn't run them. The commit that adds the chapter's code removes the line.

The runner is part of the `rubric` command, described at the end of this chapter. Each transcript is one session: it starts fresh, and later chapters let a line remember what an earlier line in the same transcript said. The runner reads a typed line, leaves a slot where a later chapter lets typed input run over several lines, then compares Rubric's answer with the line under it.

```zig file=src/rubric.zig
const std = @import("std");
const extract = @import("extract.zig");
const lang = @import("lang.zig");
const Allocator = std.mem.Allocator;

/// A place where an example and Rubric disagree.
const Mismatch = struct {
    line: usize,
    message: []const u8,
};

/// Plays one transcript, and returns the first place it goes wrong.
fn play(gpa: Allocator, b: extract.Block) Allocator.Error!?Mismatch {
    const error_block = b.hasWord("error");
    if (b.lines.len == 0) return .{ .line = b.line, .message = "an example with no lines" };
    var session = lang.Session.init(gpa);
    var i: usize = 0;
    while (i < b.lines.len) {
        const typed_at = b.line + i;
        if (!std.mem.startsWith(u8, b.lines[i], "> "))
            return .{ .line = typed_at, .message = "a typed line must start with '> '" };
        var input: std.ArrayList(u8) = .empty;
        try input.appendSlice(gpa, b.lines[i][2..]);
        i += 1;
        // slot: play.continuation
        if (i == b.lines.len or std.mem.startsWith(u8, b.lines[i], "> "))
            return .{ .line = typed_at, .message = "this typed line has no answer under it" };
        const expected = b.lines[i];
        const answer_at = b.line + i;
        i += 1;
        const reply = try session.answer(input.items);
        if (!std.mem.eql(u8, reply, expected)) {
            const message = try std.fmt.allocPrint(gpa, "the book says '{s}', Rubric answers '{s}'", .{ expected, reply });
            return .{ .line = answer_at, .message = message };
        }
        const last = i == b.lines.len;
        const is_error = std.mem.startsWith(u8, reply, "error ");
        if (is_error and !error_block)
            return .{ .line = answer_at, .message = "an example may not answer with an error; label the block rubric error" };
        if (is_error and !last)
            return .{ .line = answer_at, .message = "only the last answer in an error block may be an error" };
        if (error_block and last and !is_error)
            return .{ .line = answer_at, .message = "the last answer in an error block must be an error" };
    }
    return null;
}
```

## <a id="errors.format"></a>How an error reads

An error is one line: the word `error`, a code, a colon, and a sentence that says what went wrong.

```rubric error
> 2 $ 3
error L001: unexpected character '$' (column 3)
```

The code is a letter and three digits. The letter names the stage of Rubric that found the mistake:

| Letter | Stage | Found |
| --- | --- | --- |
| L | Lexer | Before reading the structure: a character or number that can't be read |
| P | Parser | In the structure: a missing value, an unclosed parenthesis |
| N | Names | A name that means nothing |
| T | Types | A value of the wrong type |
| R | Running | While computing: a result too big, a division by zero |

Names and types arrive in later chapters. When the mistake is in what was typed, the message ends with the column where it starts, counting from 1 at the first character after `> `. Typed input that runs over several lines, which a later chapter allows, gives the line as well: `(line 2, column 5)`.

Every stage reports a mistake the same way: it records a code, a sentence and perhaps a position, and stops. The language's code starts here.

```zig file=src/lang.zig
const std = @import("std");
const Allocator = std.mem.Allocator;

/// Where something sits in typed input, counting from 1.
pub const Pos = struct {
    line: usize,
    column: usize,
};

/// A mistake Rubric found: its code, what went wrong, and, for mistakes in
/// what was typed, where it starts.
pub const Failure = struct {
    code: []const u8,
    message: []const u8,
    at: ?Pos = null,
};

pub const Error = error{ Failed, OutOfMemory };

/// Records a mistake and stops.
fn fail(
    gpa: Allocator,
    out: *Failure,
    code: []const u8,
    at: ?Pos,
    comptime fmt: []const u8,
    args: anytype,
) Error {
    const message = std.fmt.allocPrint(gpa, fmt, args) catch return error.OutOfMemory;
    out.* = .{ .code = code, .message = message, .at = at };
    return error.Failed;
}

/// The one line every error takes.
pub fn describe(gpa: Allocator, failure: Failure) Allocator.Error![]const u8 {
    const at = failure.at orelse
        return std.fmt.allocPrint(gpa, "error {s}: {s}", .{ failure.code, failure.message });
    if (at.line == 1)
        return std.fmt.allocPrint(gpa, "error {s}: {s} (column {d})", .{ failure.code, failure.message, at.column });
    return std.fmt.allocPrint(gpa, "error {s}: {s} (line {d}, column {d})", .{ failure.code, failure.message, at.line, at.column });
}
```

## <a id="lexer.integers"></a>Integer literals

A whole number is written as decimal digits. An underscore may sit between two digits, to group them for the reader, and changes nothing.

```rubric example
> 42
42
> 1_000_000
1000000
```

An underscore that doesn't sit between two digits is a mistake:

```rubric error
> 1__000
error L003: an underscore must sit between two digits (column 2)
```

```rubric error
> 1000_
error L003: an underscore must sit between two digits (column 5)
```

A number may not start with `0`, unless it is `0` itself. In C, `010` means eight, so a leading zero would surprise someone either way.

```rubric example
> 0
0
```

```rubric error
> 007
error L002: a number may not start with 0 (column 1)
```

A literal must fit in an Int. The largest is 9,223,372,036,854,775,807:

```rubric example
> 9_223_372_036_854_775_807
9223372036854775807
```

```rubric error
> 9_223_372_036_854_775_808
error L004: 9223372036854775808 does not fit in an Int (column 1)
```

The smallest Int, -9,223,372,036,854,775,808, can't be written as a literal, because its digits alone are too big before the minus sign applies. Rust has the same wrinkle and works around it. For now we don't: write it as `-9_223_372_036_854_775_807 - 1`.

The lexer reads a number digit by digit, checking each underscore as it meets it, so the error can point at the right column. It collects the digits without the underscores, and only then asks whether they fit. It is handed a `Cursor`, the lexer's place in the input, described in the next section.

```zig file=src/lang.zig
fn isDigit(c: u8) bool {
    return c >= '0' and c <= '9';
}

/// Reads the number under the cursor and adds its token.
fn lexNumber(gpa: Allocator, out: *Failure, cur: *Cursor, tokens: *std.ArrayList(Token)) Error!void {
    const start = cur.i;
    const at = cur.pos();
    var digits: std.ArrayList(u8) = .empty;
    while (cur.i < cur.text.len) : (cur.i += 1) {
        const c = cur.text[cur.i];
        if (c == '_') {
            const i = cur.i;
            const between = i > start and isDigit(cur.text[i - 1]) and i + 1 < cur.text.len and isDigit(cur.text[i + 1]);
            if (!between) return fail(gpa, out, "L003", cur.pos(), "an underscore must sit between two digits", .{});
        } else if (isDigit(c)) {
            try digits.append(gpa, c);
        } else break;
    }
    if (digits.items.len > 1 and digits.items[0] == '0')
        return fail(gpa, out, "L002", at, "a number may not start with 0", .{});
    const value = std.fmt.parseInt(i64, digits.items, 10) catch
        return fail(gpa, out, "L004", at, "{s} does not fit in an Int", .{digits.items});
    try tokens.append(gpa, .{ .kind = .number, .at = at, .text = cur.text[start..cur.i], .value = value });
}
```

## <a id="lexer.tokens"></a>Operators and spaces

Arithmetic uses `+`, `-`, `*`, `/` and `%`, and parentheses to group. Spaces between them are optional and change nothing.

```rubric example
> 1+2
3
> 1 +    2
3
```

Any other character is an error, and the message names it:

```rubric error
> 3 ; 4
error L001: unexpected character ';' (column 3)
```

The lexer turns typed input into a list of tokens, the pieces the parser works with. Every token remembers its text and where it starts, and the list always ends with an `end` token, so the parser never runs off the end.

Symbols live in a table, and the lexer takes the longest one that matches, so that a later chapter can add `<=` beside `<` without changing anything here. The lexer leaves a slot for kinds of token that aren't numbers or symbols, such as words, and another for a better message about a character it can't read. It already counts lines, which only matter once input can span several.

```zig file=src/lang.zig
/// One piece of typed input.
pub const Token = struct {
    kind: Kind,
    at: Pos,
    text: []const u8,
    value: i64 = 0,

    pub const Kind = enum {
        number,
        plus,
        minus,
        star,
        slash,
        percent,
        open,
        close,
        end,
        // slot: token.kinds
    };
};

const Symbol = struct {
    text: []const u8,
    kind: Token.Kind,
};

const symbols = [_]Symbol{
    .{ .text = "+", .kind = .plus },
    .{ .text = "-", .kind = .minus },
    .{ .text = "*", .kind = .star },
    .{ .text = "/", .kind = .slash },
    .{ .text = "%", .kind = .percent },
    .{ .text = "(", .kind = .open },
    .{ .text = ")", .kind = .close },
    // slot: lex.symbols
};

/// The lexer's place in the input.
const Cursor = struct {
    text: []const u8,
    i: usize = 0,
    line: usize = 1,
    line_start: usize = 0,

    fn pos(cur: Cursor) Pos {
        return .{ .line = cur.line, .column = cur.i - cur.line_start + 1 };
    }
};

/// Breaks typed input into tokens.
pub fn lex(gpa: Allocator, out: *Failure, text: []const u8) Error![]const Token {
    var tokens: std.ArrayList(Token) = .empty;
    var cur: Cursor = .{ .text = text };
    while (cur.i < text.len) {
        const c = text[cur.i];
        if (c == ' ') {
            cur.i += 1;
            continue;
        }
        if (isDigit(c)) {
            try lexNumber(gpa, out, &cur, &tokens);
            continue;
        }
        // slot: lex.other
        if (c == '\n') {
            cur.i += 1;
            cur.line += 1;
            cur.line_start = cur.i;
            continue;
        }
        var best: ?Symbol = null;
        for (symbols) |symbol| {
            if (!std.mem.startsWith(u8, text[cur.i..], symbol.text)) continue;
            if (best == null or symbol.text.len > best.?.text.len) best = symbol;
        }
        const symbol = best orelse {
            // slot: lex.unknown
            return fail(gpa, out, "L001", cur.pos(), "unexpected character '{c}'", .{c});
        };
        try tokens.append(gpa, .{ .kind = symbol.kind, .at = cur.pos(), .text = symbol.text });
        cur.i += symbol.text.len;
    }
    try tokens.append(gpa, .{ .kind = .end, .at = cur.pos(), .text = "" });
    return tokens.items;
}
```

## <a id="parser.arithmetic"></a>Order of operations

Multiplication, division and remainder come before addition and subtraction. Operators at the same level work from left to right. Parentheses come first.

```rubric example
> 1 + 2 * 3
7
> (1 + 2) * 3
9
> 10 - 4 - 3
3
> 100 / 10 / 5
2
```

A minus sign before a number or a parenthesis negates it, and comes before everything else:

```rubric example
> -5
-5
> 2 * -3
-6
> -(2 + 3)
-5
> - -4
4
```

Four mistakes in structure are errors:

```rubric error
> 1 +
error P001: expected a value after '+' (column 4)
```

```rubric error
> (1 + 2
error P002: this '(' is never closed (column 1)
```

```rubric error
> 1 2
error P003: expected an operator before 2 (column 3)
```

```rubric error
> 1 + 2)
error P004: this ')' has no '(' to close (column 6)
```

The parser builds a tree from the tokens. Each operator has a power: how tightly it holds its operands. Addition and subtraction have 50, multiplication, division and remainder 60, and negation 70. The parser reads one operand, then keeps taking operators whose power is at least the level it was asked for, and parses each right side at one level higher. That one rule gives both the order of operations and left-to-right work within a level. The technique is Vaughan Pratt's, from 1973, and it lets later chapters add an operator by adding a row to a table.

```zig file=src/lang.zig
/// An expression, as the parser builds it.
pub const Expr = union(enum) {
    number: i64,
    unary: Unary,
    binary: Binary,
    // slot: expr.kinds
};

pub const Unary = struct {
    op: Op,
    operand: *const Expr,
    at: Pos,
};

pub const Binary = struct {
    op: Op,
    left: *const Expr,
    right: *const Expr,
    at: Pos,
};

pub const Op = enum {
    add,
    subtract,
    multiply,
    divide,
    remainder,
    negate,
    // slot: op.kinds
};

/// An operator written between two operands.
const Infix = struct {
    kind: Token.Kind,
    op: Op,
    power: u8,
    // slot: parse.infix-fields
};

const infixes = [_]Infix{
    .{ .kind = .plus, .op = .add, .power = 50 },
    .{ .kind = .minus, .op = .subtract, .power = 50 },
    .{ .kind = .star, .op = .multiply, .power = 60 },
    .{ .kind = .slash, .op = .divide, .power = 60 },
    .{ .kind = .percent, .op = .remainder, .power = 60 },
    // slot: parse.infixes
};

/// An operator written before its operand.
const Prefix = struct {
    kind: Token.Kind,
    op: Op,
    power: u8,
};

const prefixes = [_]Prefix{
    .{ .kind = .minus, .op = .negate, .power = 70 },
    // slot: parse.prefixes
};

fn infixFor(kind: Token.Kind) ?Infix {
    for (infixes) |row| if (row.kind == kind) return row;
    return null;
}

fn prefixFor(kind: Token.Kind) ?Prefix {
    for (prefixes) |row| if (row.kind == kind) return row;
    return null;
}

const Parser = struct {
    gpa: Allocator,
    out: *Failure,
    tokens: []const Token,
    pos: usize = 0,

    fn peek(p: *Parser) Token {
        return p.tokens[p.pos];
    }

    fn node(p: *Parser, expr: Expr) Error!*const Expr {
        const made = try p.gpa.create(Expr);
        made.* = expr;
        return made;
    }

    /// An expression whose operators all have at least `min` power.
    fn expression(p: *Parser, min: u8) Error!*const Expr {
        var left = try p.operand();
        while (infixFor(p.peek().kind)) |row| {
            if (row.power < min) break;
            const token = p.peek();
            p.pos += 1;
            const right = try p.expression(row.power + 1);
            left = try p.node(.{ .binary = .{ .op = row.op, .left = left, .right = right, .at = token.at } });
            // slot: parse.after-infix
        }
        return left;
    }

    /// A value, perhaps behind prefix operators.
    fn operand(p: *Parser) Error!*const Expr {
        const token = p.peek();
        if (prefixFor(token.kind)) |row| {
            p.pos += 1;
            const inner = try p.expression(row.power);
            return p.node(.{ .unary = .{ .op = row.op, .operand = inner, .at = token.at } });
        }
        return p.primary();
    }

    /// A number, a parenthesized expression, or what later chapters add.
    fn primary(p: *Parser) Error!*const Expr {
        const token = p.peek();
        switch (token.kind) {
            .number => {
                p.pos += 1;
                return p.node(.{ .number = token.value });
            },
            .open => {
                p.pos += 1;
                const inner = try p.expression(0);
                switch (p.peek().kind) {
                    .close => p.pos += 1,
                    .end => return fail(p.gpa, p.out, "P002", token.at, "this '(' is never closed", .{}),
                    else => return p.missingOperator(),
                }
                return inner;
            },
            // slot: parse.primary
            else => return p.missingValue(),
        }
    }

    fn missingValue(p: *Parser) Error {
        const token = p.peek();
        if (p.pos == 0) return fail(p.gpa, p.out, "P001", token.at, "expected a value", .{});
        const before = p.tokens[p.pos - 1].text;
        return fail(p.gpa, p.out, "P001", token.at, "expected a value after '{s}'", .{before});
    }

    /// Something follows a finished expression without an operator to join it.
    fn missingOperator(p: *Parser) Error {
        const token = p.peek();
        return switch (token.kind) {
            .number => fail(p.gpa, p.out, "P003", token.at, "expected an operator before {s}", .{token.text}),
            .close => fail(p.gpa, p.out, "P004", token.at, "this ')' has no '(' to close", .{}),
            else => fail(p.gpa, p.out, "P003", token.at, "expected an operator before '{s}'", .{token.text}),
        };
    }
};

/// Parses tokens into one expression.
pub fn parse(gpa: Allocator, out: *Failure, tokens: []const Token) Error!*const Expr {
    var p: Parser = .{ .gpa = gpa, .out = out, .tokens = tokens };
    const expr = try p.expression(0);
    if (p.peek().kind != .end) return p.missingOperator();
    return expr;
}
```

The parser reports the operator that is missing its value by its text, so the message reads `after '+'`. A number that turns up where an operator should be keeps the text it was written with, underscores and all.

## <a id="eval.arithmetic"></a>Adding, subtracting and multiplying

Addition, subtraction and multiplication give the exact answer whenever it fits in an Int:

```rubric example
> 12 + 30
42
> 3 - 10
-7
> -6 * -7
42
```

When it doesn't fit, the answer is an error, never a number that wrapped around. The message shows the numbers involved:

```rubric error
> 9_223_372_036_854_775_807 + 1
error R001: 9223372036854775807 + 1 does not fit in an Int
```

```rubric error
> -9_223_372_036_854_775_807 - 2
error R001: -9223372036854775807 - 2 does not fit in an Int
```

```rubric error
> 3_037_000_500 * 3_037_000_500
error R001: 3037000500 * 3037000500 does not fit in an Int
```

Evaluating produces a value. There is one kind of value so far, an Int, and a slot for the kinds later chapters add.

```zig file=src/lang.zig
/// A value Rubric computed.
pub const Value = union(enum) {
    int: i64,
    // slot: value.kinds
};

/// How a value is written in an answer.
pub fn show(gpa: Allocator, value: Value) Allocator.Error![]const u8 {
    switch (value) {
        .int => |n| return std.fmt.allocPrint(gpa, "{d}", .{n}),
        // slot: show.kinds
    }
}

/// How an operator is written, for messages.
fn spelling(op: Op) []const u8 {
    return switch (op) {
        .add => "+",
        .subtract, .negate => "-",
        .multiply => "*",
        .divide => "/",
        .remainder => "%",
        // slot: op.spelling
    };
}
```

The evaluator walks the tree from the bottom up. Zig's overflow-checking builtins report whether a result fit, so an Int that would wrap becomes error R001 instead. Each kind of operator is one arm of a switch, and the slots after them are where division, and the operators of later chapters, go. The evaluator is given the session the line runs in, which later chapters use to look up names.

```zig file=src/lang.zig
/// Computes an expression's value.
pub fn evaluate(s: *Session, out: *Failure, expr: *const Expr) Error!Value {
    switch (expr.*) {
        .number => |n| return .{ .int = n },
        .unary => |u| {
            const value = try evaluate(s, out, u.operand);
            return applyUnary(s.gpa, out, u.op, value);
        },
        .binary => |b| {
            // slot: eval.binary
            const left = try evaluate(s, out, b.left);
            const right = try evaluate(s, out, b.right);
            return applyBinary(s.gpa, out, b.op, left, right);
        },
        // slot: eval.kinds
    }
}

fn applyUnary(gpa: Allocator, out: *Failure, op: Op, value: Value) Error!Value {
    switch (op) {
        .negate => {
            const n = value.int;
            const result = @subWithOverflow(@as(i64, 0), n);
            if (result[1] != 0) return fail(gpa, out, "R001", null, "-({d}) does not fit in an Int", .{n});
            return .{ .int = result[0] };
        },
        // slot: eval.unary
        else => unreachable,
    }
}

fn tooBig(gpa: Allocator, out: *Failure, op: Op, left: i64, right: i64) Error {
    return fail(gpa, out, "R001", null, "{d} {s} {d} does not fit in an Int", .{ left, spelling(op), right });
}

fn applyBinary(gpa: Allocator, out: *Failure, op: Op, left: Value, right: Value) Error!Value {
    switch (op) {
        .add, .subtract, .multiply => {
            const a = left.int;
            const b = right.int;
            const result = switch (op) {
                .add => @addWithOverflow(a, b),
                .subtract => @subWithOverflow(a, b),
                .multiply => @mulWithOverflow(a, b),
                else => unreachable,
            };
            if (result[1] != 0) return tooBig(gpa, out, op, a, b);
            return .{ .int = result[0] };
        },
        // slot: eval.binary-ops
        else => unreachable,
    }
}
```

## <a id="eval.division"></a>Dividing

Division rounds down, and `%` gives the remainder that goes with it:

```rubric example
> 7 / 2
3
> 7 % 2
1
> -7 / 2
-4
> -7 % 2
1
> 7 / -2
-4
> 7 % -2
-1
> -7 / -2
3
> -7 % -2
-1
```

In every case, the quotient times the divisor, plus the remainder, gives back the number we started with. For `-7 / 2`, that is `-4 * 2 + 1`.

Dividing by zero is an error, for `/` and `%` alike:

```rubric error
> 5 / 0
error R002: division by zero
```

```rubric error
> 5 % 0
error R002: division by zero
```

One division overflows: the smallest Int divided by `-1`, whose answer is one more than the largest Int.

```rubric error
> (-9_223_372_036_854_775_807 - 1) / -1
error R001: -9223372036854775808 / -1 does not fit in an Int
```

Division fills the evaluator's slot. Zig's `@divFloor` rounds down, as Rubric does. Its `@rem` gives the remainder with the sign of the number being divided, so the code moves it to the divisor's side when the two differ. The smallest Int divided by `-1` is checked before either runs.

```zig slot=eval.binary-ops
.divide, .remainder => return .{ .int = try divide(gpa, out, op, left.int, right.int) },
```

```zig file=src/lang.zig
/// Division that rounds down, and the remainder that goes with it.
fn divide(gpa: Allocator, out: *Failure, op: Op, left: i64, right: i64) Error!i64 {
    if (right == 0) return fail(gpa, out, "R002", null, "division by zero", .{});
    if (left == std.math.minInt(i64) and right == -1) {
        if (op == .remainder) return 0;
        return tooBig(gpa, out, op, left, right);
    }
    if (op == .divide) return @divFloor(left, right);
    const rem = @rem(left, right);
    if (rem != 0 and (rem < 0) != (right < 0)) return rem + right;
    return rem;
}
```

## Running Rubric

A session holds what Rubric remembers between typed lines; so far, nothing but where to allocate. Its stages run one after another: the lexer, the parser, and the evaluator. Slots between them let later chapters add a stage, or answer some lines another way. If any stage finds a mistake, the answer is the error instead of a value.

```zig file=src/lang.zig
/// One run of Rubric: a transcript, or a single line from the command.
pub const Session = struct {
    gpa: Allocator,
    // slot: session.fields

    pub fn init(gpa: Allocator) Session {
        return .{ .gpa = gpa };
    }

    /// Rubric's answer to typed input: its value, or the error it found.
    pub fn answer(s: *Session, input: []const u8) Allocator.Error![]const u8 {
        var failure: Failure = undefined;
        return s.run(&failure, input) catch |err| switch (err) {
            error.OutOfMemory => return error.OutOfMemory,
            error.Failed => return describe(s.gpa, failure),
        };
    }

    fn run(s: *Session, out: *Failure, input: []const u8) Error![]const u8 {
        const tokens = try lex(s.gpa, out, input);
        // slot: run.tokens
        const expr = try parse(s.gpa, out, tokens);
        // slot: run.check
        const value = try evaluate(s, out, expr);
        return show(s.gpa, value);
    }
};
```

The `rubric` command does two things. Given a line, it prints Rubric's answer:

```sh
$ rubric "-7 / 2"
-4
```

Given `--book`, it plays every transcript in the book and reports each one that disagrees, by chapter and line. The gate runs it on every commit. With `--through`, it stops after a chapter, and the gate runs it that way against the program as it stood at the end of each chapter.

```zig file=src/rubric.zig
const usage =
    \\usage: rubric LINE
    \\       rubric --book ROOT [--through CHAPTER]
    \\
;

pub fn main(init: std.process.Init) !void {
    const gpa = init.arena.allocator();
    const io = init.io;
    const args = try init.minimal.args.toSlice(gpa);
    if (args.len == 2 and !std.mem.startsWith(u8, args[1], "--")) {
        var session = lang.Session.init(gpa);
        const reply = try session.answer(args[1]);
        try std.Io.File.stdout().writeStreamingAll(io, reply);
        try std.Io.File.stdout().writeStreamingAll(io, "\n");
        if (std.mem.startsWith(u8, reply, "error ")) std.process.exit(1);
        return;
    }
    if ((args.len == 3 or args.len == 5) and std.mem.eql(u8, args[1], "--book")) {
        var through: ?[]const u8 = null;
        if (args.len == 5) {
            if (!std.mem.eql(u8, args[3], "--through")) stop(usage);
            through = args[4];
        }
        return playBook(gpa, io, args[2], through);
    }
    // slot: main.commands
    stop(usage);
}

/// Plays every transcript in the book, in reading order, and reports each
/// one that disagrees with Rubric.
fn playBook(gpa: Allocator, io: std.Io, root: []const u8, through: ?[]const u8) !void {
    const dir = std.Io.Dir.cwd().openDir(io, root, .{}) catch stop("cannot open the book's root folder\n");
    const summary = dir.readFileAlloc(io, "book/SUMMARY.md", gpa, .unlimited) catch stop("cannot read book/SUMMARY.md\n");
    var played: usize = 0;
    var wrong: usize = 0;
    var waiting: usize = 0;
    for (try extract.readingOrder(gpa, summary)) |path| {
        const text = dir.readFileAlloc(io, path, gpa, .unlimited) catch stop("cannot read a chapter the summary lists\n");
        var diag: extract.Diagnostic = .{};
        const parsed = extract.parse(gpa, &diag, .{ .path = path, .text = text }) catch {
            std.debug.print("{s}:{d}: {s}\n", .{ diag.path, diag.line, diag.message });
            std.process.exit(1);
        };
        const prose_only = std.mem.startsWith(u8, text, "<!-- prose only -->\n");
        for (parsed.blocks) |b| {
            if (!std.mem.eql(u8, b.language, "rubric")) continue;
            if (!b.hasWord("example") and !b.hasWord("error")) continue;
            if (prose_only) {
                waiting += 1;
                continue;
            }
            played += 1;
            if (try play(gpa, b)) |mismatch| {
                wrong += 1;
                std.debug.print("{s}:{d}: {s}\n", .{ path, mismatch.line, mismatch.message });
            }
        }
        // slot: book.chapter
        if (through) |name| {
            if (std.mem.eql(u8, path, name) or std.mem.eql(u8, std.fs.path.basename(path), name)) break;
        }
    }
    // slot: book.end
    if (wrong > 0) {
        std.debug.print("{d} of {d} examples disagree with Rubric\n", .{ wrong, played });
        std.process.exit(1);
    }
    std.debug.print("{d} examples, each answered as the book says\n", .{played});
    if (waiting > 0) std.debug.print("{d} more wait for their chapter's code\n", .{waiting});
}

fn stop(message: []const u8) noreturn {
    std.debug.print("{s}", .{message});
    std.process.exit(2);
}
```

The build file gains the `rubric` command, in the slot the first chapter left for programs:

```zig slot=build.programs
const rubric = b.addExecutable(.{
    .name = "rubric",
    .root_module = b.createModule(.{
        .root_source_file = b.path("src/rubric.zig"),
        .target = target,
        .optimize = optimize,
    }),
});
b.installArtifact(rubric);
```

## What this chapter leaves for later

Rubric has one type so far, and no names. The next chapters add a second type, and with it the type checker, then names for values. A typed line still has to fit on one line, and errors are still one line each; whole programs will need both to grow.
