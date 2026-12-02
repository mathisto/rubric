// book/numbers.md:164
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
// book/numbers.md:259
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
// book/numbers.md:309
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
        // book/truth.md:87
        kw_true,
        kw_false,
        kw_and,
        kw_or,
        kw_not,
        name,
        // book/truth.md:246
        equal_equal,
        bang_equal,
        less,
        less_equal,
        greater,
        greater_equal,
        // book/names.md:81
        kw_let,
        kw_var,
        equal,
        colon,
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
    // book/truth.md:255
    .{ .text = "==", .kind = .equal_equal },
    .{ .text = "!=", .kind = .bang_equal },
    .{ .text = "<", .kind = .less },
    .{ .text = "<=", .kind = .less_equal },
    .{ .text = ">", .kind = .greater },
    .{ .text = ">=", .kind = .greater_equal },
    // book/names.md:93
    .{ .text = "=", .kind = .equal },
    .{ .text = ":", .kind = .colon },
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
        // book/truth.md:96
        if (isLetter(c)) {
            try lexWord(gpa, &cur, &tokens);
            continue;
        }
        // book/names.md:310
        if (c == '#') {
            while (cur.i < text.len and text[cur.i] != '\n') cur.i += 1;
            continue;
        }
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
            // book/truth.md:190
            const hint: ?[]const u8 = switch (c) {
                '!' => "not",
                '&' => "and",
                '|' => "or",
                else => null,
            };
            if (hint) |word| return fail(gpa, out, "L001", cur.pos(), "unexpected character '{c}'; write '{s}'", .{ c, word });
            return fail(gpa, out, "L001", cur.pos(), "unexpected character '{c}'", .{c});
        };
        try tokens.append(gpa, .{ .kind = symbol.kind, .at = cur.pos(), .text = symbol.text });
        cur.i += symbol.text.len;
    }
    try tokens.append(gpa, .{ .kind = .end, .at = cur.pos(), .text = "" });
    return tokens.items;
}
// book/numbers.md:449
/// An expression, as the parser builds it.
pub const Expr = union(enum) {
    number: i64,
    unary: Unary,
    binary: Binary,
    // book/truth.md:138
    boolean: bool,
    name: Name,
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
    // book/truth.md:264
    equal,
    not_equal,
    less,
    less_equal,
    greater,
    greater_equal,
    // book/truth.md:401
    logical_and,
    logical_or,
    logical_not,
};

/// An operator written between two operands.
const Infix = struct {
    kind: Token.Kind,
    op: Op,
    power: u8,
    // book/truth.md:334
    comparison: bool = false,
};

const infixes = [_]Infix{
    .{ .kind = .plus, .op = .add, .power = 50 },
    .{ .kind = .minus, .op = .subtract, .power = 50 },
    .{ .kind = .star, .op = .multiply, .power = 60 },
    .{ .kind = .slash, .op = .divide, .power = 60 },
    .{ .kind = .percent, .op = .remainder, .power = 60 },
    // book/truth.md:338
    .{ .kind = .equal_equal, .op = .equal, .power = 30, .comparison = true },
    .{ .kind = .bang_equal, .op = .not_equal, .power = 30, .comparison = true },
    .{ .kind = .less, .op = .less, .power = 30, .comparison = true },
    .{ .kind = .less_equal, .op = .less_equal, .power = 30, .comparison = true },
    .{ .kind = .greater, .op = .greater, .power = 30, .comparison = true },
    .{ .kind = .greater_equal, .op = .greater_equal, .power = 30, .comparison = true },
    // book/truth.md:413
    .{ .kind = .kw_and, .op = .logical_and, .power = 20 },
    .{ .kind = .kw_or, .op = .logical_or, .power = 10 },
};

/// An operator written before its operand.
const Prefix = struct {
    kind: Token.Kind,
    op: Op,
    power: u8,
};

const prefixes = [_]Prefix{
    .{ .kind = .minus, .op = .negate, .power = 70 },
    // book/truth.md:418
    .{ .kind = .kw_not, .op = .logical_not, .power = 25 },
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
            // book/truth.md:347
            if (row.comparison) {
                if (infixFor(p.peek().kind)) |next| {
                    if (next.comparison) return fail(p.gpa, p.out, "P005", p.peek().at, "comparisons can't be chained; use 'and'", .{});
                }
            }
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
            // book/truth.md:161
            .kw_true, .kw_false => {
                p.pos += 1;
                return p.node(.{ .boolean = token.kind == .kw_true });
            },
            .name => {
                p.pos += 1;
                return p.node(.{ .name = .{ .text = token.text, .at = token.at } });
            },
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
// book/numbers.md:645
/// A value Rubric computed.
pub const Value = union(enum) {
    int: i64,
    // book/truth.md:172
    boolean: bool,
};

/// How a value is written in an answer.
pub fn show(gpa: Allocator, value: Value) Allocator.Error![]const u8 {
    switch (value) {
        .int => |n| return std.fmt.allocPrint(gpa, "{d}", .{n}),
        // book/truth.md:176
        .boolean => |b| return if (b) "true" else "false",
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
        // book/truth.md:273
        .equal => "==",
        .not_equal => "!=",
        .less => "<",
        .less_equal => "<=",
        .greater => ">",
        .greater_equal => ">=",
        // book/truth.md:407
        .logical_and => "and",
        .logical_or => "or",
        .logical_not => "not",
    };
}
// book/numbers.md:675
/// Computes an expression's value.
pub fn evaluate(s: *Session, out: *Failure, expr: *const Expr) Error!Value {
    switch (expr.*) {
        .number => |n| return .{ .int = n },
        .unary => |u| {
            const value = try evaluate(s, out, u.operand);
            return applyUnary(s.gpa, out, u.op, value);
        },
        .binary => |b| {
            // book/truth.md:428
            if (b.op == .logical_and or b.op == .logical_or) {
                const first = try evaluate(s, out, b.left);
                if (first.boolean == (b.op == .logical_or)) return first;
                return evaluate(s, out, b.right);
            }
            const left = try evaluate(s, out, b.left);
            const right = try evaluate(s, out, b.right);
            return applyBinary(s.gpa, out, b.op, left, right);
        },
        // book/truth.md:180
        .boolean => |b| return .{ .boolean = b },
        .name => |n| {
            return s.names.get(n.text).?.value;
        },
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
        // book/truth.md:422
        .logical_not => return .{ .boolean = !value.boolean },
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
        // book/numbers.md:777
        .divide, .remainder => return .{ .int = try divide(gpa, out, op, left.int, right.int) },
        // book/truth.md:284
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
        else => unreachable,
    }
}
// book/numbers.md:781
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
// book/numbers.md:800
/// One run of Rubric: a transcript, or a single line from the command.
pub const Session = struct {
    gpa: Allocator,
    // book/truth.md:157
    names: std.StringHashMapUnmanaged(Binding) = .empty,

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
        // book/names.md:98
        if (try statement(s, out, tokens)) |reply| return reply;
        const expr = try parse(s.gpa, out, tokens);
        // book/truth.md:544
        _ = try check(s, out, expr);
        const value = try evaluate(s, out, expr);
        return show(s.gpa, value);
    }
};
// book/truth.md:103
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
    // book/names.md:88
    .{ .text = "let", .kind = .kw_let },
    .{ .text = "var", .kind = .kw_var },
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
// book/truth.md:143
pub const Name = struct {
    text: []const u8,
    at: Pos,
};

/// What a name means: its type and its value.
pub const Binding = struct {
    ty: Type,
    value: Value,
    // book/names.md:104
    mutable: bool = false,
};
// book/truth.md:300
/// Whether two values of the same type are equal.
pub fn equal(a: Value, b: Value) bool {
    switch (a) {
        .int => |n| return n == b.int,
        .boolean => |x| return x == b.boolean,
    }
}
// book/truth.md:472
/// The type of a value.
pub const Type = union(enum) {
    int: void,
    boolean: void,
};

/// How a type is written, for messages.
pub fn typeName(gpa: Allocator, t: Type) Allocator.Error![]const u8 {
    _ = gpa;
    switch (t) {
        .int => return "Int",
        .boolean => return "Bool",
    }
}

/// Whether two types are the same.
pub fn sameType(a: Type, b: Type) bool {
    if (std.meta.activeTag(a) != std.meta.activeTag(b)) return false;
    switch (a) {
        .int, .boolean => return true,
    }
}
// book/truth.md:502
/// Works out an expression's type, or finds the mistake that stops it.
pub fn check(s: *Session, out: *Failure, expr: *const Expr) Error!Type {
    switch (expr.*) {
        .number => return .int,
        .boolean => return .boolean,
        .name => |n| {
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
    }
}

fn checkUnary(gpa: Allocator, out: *Failure, u: Unary, t: Type) Error!Type {
    switch (u.op) {
        // book/truth.md:562
        .negate => {
            if (t != .int) return fail(gpa, out, "T001", u.at, "'-' needs an Int, not {s}", .{try typeName(gpa, t)});
            return .int;
        },
        // book/truth.md:620
        .logical_not => {
            if (t != .boolean) return fail(gpa, out, "T004", u.at, "'not' needs a Bool, not {s}", .{try typeName(gpa, t)});
            return .boolean;
        },
        else => unreachable,
    }
}

fn checkBinary(gpa: Allocator, out: *Failure, b: Binary, left: Type, right: Type) Error!Type {
    const op = spelling(b.op);
    switch (b.op) {
        // book/truth.md:569
        .add, .subtract, .multiply, .divide, .remainder => {
            if (left != .int or right != .int)
                return fail(gpa, out, "T001", b.at, "'{s}' needs two Ints, not {s} and {s}", .{ op, try typeName(gpa, left), try typeName(gpa, right) });
            return .int;
        },
        // book/truth.md:593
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
        // book/truth.md:627
        .logical_and, .logical_or => {
            if (left != .boolean or right != .boolean)
                return fail(gpa, out, "T004", b.at, "'{s}' needs two Bools, not {s} and {s}", .{ op, try typeName(gpa, left), try typeName(gpa, right) });
            return .boolean;
        },
        else => unreachable,
    }
}
// book/names.md:108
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
// book/names.md:202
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
// book/names.md:243
const TypeName = struct {
    text: []const u8,
    ty: Type,
};

const type_names = [_]TypeName{
    .{ .text = "Int", .ty = .int },
    .{ .text = "Bool", .ty = .boolean },
};

/// Reads a type written after a colon.
fn parseType(p: *Parser) Error!Type {
    const token = p.peek();
    if (token.kind != .name)
        return fail(p.gpa, p.out, "P009", token.at, "expected a type after '{s}'", .{p.tokens[p.pos - 1].text});
    p.pos += 1;
    for (type_names) |row| {
        if (std.mem.eql(u8, row.text, token.text)) return row.ty;
    }
    return fail(p.gpa, p.out, "N004", token.at, "'{s}' is not a type", .{token.text});
}
// book/names.md:290
/// A value's name must start with a lowercase letter or an underscore.
fn checkValueName(gpa: Allocator, out: *Failure, name: Token) Error!void {
    const c = name.text[0];
    if (c >= 'A' and c <= 'Z')
        return fail(gpa, out, "N003", name.at, "'{s}' starts with a capital letter; names of values are lowercase", .{name.text});
}
