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

A line that starts with `let` or `var`, or with a name followed by `=`, is a definition or an assignment rather than a value. The session tries those first, in the slot it left after the lexer. Definitions get their own small parser: the keyword, the name, perhaps a type, `=`, and then an ordinary expression.

```zig slot=token.kinds
kw_let,
kw_var,
equal,
colon,
```

```zig slot=lex.keywords
.{ .text = "let", .kind = .kw_let },
.{ .text = "var", .kind = .kw_var },
```

```zig slot=lex.symbols
.{ .text = "=", .kind = .equal },
.{ .text = ":", .kind = .colon },
```

```zig slot=run.tokens
if (try statement(s, out, tokens)) |reply| return reply;
```

A binding now records whether it can change:

```zig slot=binding.fields
mutable: bool = false,
```

```zig file=src/lang.zig
/// Answers a line that defines or assigns a name, or returns null when the
/// line is an ordinary value.
fn statement(s: *Session, out: *Failure, tokens: []const Token) Error!?[]const u8 {
    const first = tokens[0];
    if (first.kind == .kw_let or first.kind == .kw_var) return try define(s, out, tokens);
    if (first.kind == .name and tokens[1].kind == .equal) return try assign(s, out, tokens);
    for (tokens) |token| {
        if (token.kind == .equal)
            return fail(s.gpa, out, "P008", token.at, "'=' gives a name a value; to compare, write '=='", .{});
    }
    return null;
}

/// The answer to a definition or an assignment: name, type and value.
fn describeBinding(gpa: Allocator, name: []const u8, binding: Binding) Allocator.Error![]const u8 {
    return std.fmt.allocPrint(gpa, "{s}: {s} = {s}", .{ name, try typeName(gpa, binding.ty), try show(gpa, binding.value) });
}

/// Parses and checks the value after '=', which runs to the end of the line.
fn valueAfterEqual(s: *Session, p: *Parser) Error!struct { expr: *const Expr, ty: Type, at: Pos } {
    const at = p.peek().at;
    const expr = try p.expression(0);
    if (p.peek().kind != .end) return p.missingOperator();
    return .{ .expr = expr, .ty = try check(s, p.out, expr), .at = at };
}

fn define(s: *Session, out: *Failure, tokens: []const Token) Error![]const u8 {
    var p: Parser = .{ .gpa = s.gpa, .out = out, .tokens = tokens, .pos = 1 };
    const keyword = tokens[0];
    const name = p.peek();
    if (name.kind != .name)
        return fail(s.gpa, out, "P006", name.at, "expected a name after '{s}'", .{keyword.text});
    try checkValueName(s.gpa, out, name);
    p.pos += 1;
    var declared: ?Type = null;
    if (p.peek().kind == .colon) {
        p.pos += 1;
        declared = try parseType(&p);
    }
    if (p.peek().kind != .equal)
        return fail(s.gpa, out, "P007", p.peek().at, "expected '=' after '{s}'", .{p.tokens[p.pos - 1].text});
    p.pos += 1;
    const value = try valueAfterEqual(s, &p);
    if (declared) |ty| {
        if (!sameType(ty, value.ty))
            return fail(s.gpa, out, "T005", value.at, "'{s}' has type {s}, but the value has type {s}", .{ name.text, try typeName(s.gpa, ty), try typeName(s.gpa, value.ty) });
    }
    const binding: Binding = .{ .ty = value.ty, .value = try evaluate(s, out, value.expr), .mutable = keyword.kind == .kw_var };
    try s.names.put(s.gpa, name.text, binding);
    return describeBinding(s.gpa, name.text, binding);
}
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

An assignment finds the name, checks that it was made with `var` and that the new value has its type, then replaces its value:

```zig file=src/lang.zig
fn assign(s: *Session, out: *Failure, tokens: []const Token) Error![]const u8 {
    const name = tokens[0];
    const binding = s.names.getPtr(name.text) orelse
        return fail(s.gpa, out, "N001", name.at, "'{s}' is not defined", .{name.text});
    if (!binding.mutable)
        return fail(s.gpa, out, "N002", name.at, "'{s}' can't change, because it was made with let", .{name.text});
    var p: Parser = .{ .gpa = s.gpa, .out = out, .tokens = tokens, .pos = 2 };
    const value = try valueAfterEqual(s, &p);
    if (!sameType(binding.ty, value.ty))
        return fail(s.gpa, out, "T005", value.at, "'{s}' has type {s}, but the value has type {s}", .{ name.text, try typeName(s.gpa, binding.ty), try typeName(s.gpa, value.ty) });
    binding.value = try evaluate(s, out, value.expr);
    return describeBinding(s.gpa, name.text, binding.*);
}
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

Types are parsed from a table of type names, open for later chapters. A type that needs more than its name, such as a list of something, will add its own way in.

```zig file=src/lang.zig
const TypeName = struct {
    text: []const u8,
    ty: Type,
};

const type_names = [_]TypeName{
    .{ .text = "Int", .ty = .int },
    .{ .text = "Bool", .ty = .boolean },
    // slot: types.names
};

/// Reads a type written after a colon.
fn parseType(p: *Parser) Error!Type {
    const token = p.peek();
    if (token.kind != .name)
        return fail(p.gpa, p.out, "P009", token.at, "expected a type after '{s}'", .{p.tokens[p.pos - 1].text});
    p.pos += 1;
    // slot: types.parse
    for (type_names) |row| {
        if (std.mem.eql(u8, row.text, token.text)) return row.ty;
    }
    return fail(p.gpa, p.out, "N004", token.at, "'{s}' is not a type", .{token.text});
}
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

```zig file=src/lang.zig
/// A value's name must start with a lowercase letter or an underscore.
fn checkValueName(gpa: Allocator, out: *Failure, name: Token) Error!void {
    const c = name.text[0];
    if (c >= 'A' and c <= 'Z')
        return fail(gpa, out, "N003", name.at, "'{s}' starts with a capital letter; names of values are lowercase", .{name.text});
}
```

## <a id="lexer.comments"></a>Comments

`#` starts a comment, which runs to the end of the line. Rubric ignores it:

```rubric example
> 6 * 7  # the answer
42
> let width = 80  # characters
width: Int = 80
```

```zig slot=lex.other
if (c == '#') {
    while (cur.i < text.len and text[cur.i] != '\n') cur.i += 1;
    continue;
}
```

## What this chapter leaves for later

Names last for a whole transcript, and every name is visible everywhere. The next chapter brings blocks, which give names a smaller home, and typed input that runs over several lines.
