const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;

const ResolveError = error{UnknownName};

pub fn solve(io: Io, gpa: Allocator) !void {
    const input = try std.Io.Dir.cwd().readFileAlloc(io, "src/Day7/input.txt", gpa, Io.Limit.unlimited);
    defer gpa.free(input);
    var rules = try parseRules(gpa, input);
    defer rules.deinit(gpa);
    const shovel = try resolve(&rules, "SHOVEL");
    std.debug.print("part 1: {d},{d}\n", .{ shovel.x, shovel.y });
    std.debug.print("part 2: {d}\n", .{ 0 });
}

fn resolve(rules: *const RuleMap, name: []const u8) ResolveError!Point {
    const current: Rule = rules.get(name) orelse return ResolveError.UnknownName;
    return switch (current) {
        .at => |p| p,
        .offset => |o| blk: {
            const from = try resolve(rules, o.from);
            break :blk from.add(o.delta);
        },
        .between => |b| blk: {
            const lhs = try resolve(rules, b.a);
            const rhs = try resolve(rules, b.b);
            break :blk lhs.midpoint(rhs);
        }
    };
}

const RuleMap = std.StringHashMapUnmanaged(Rule);

const Point = struct {
    x: i32,
    y: i32,

    fn add(a: Point, b: Point) Point {
        return .{ .x = a.x + b.x, .y = a.y + b.y };
    }
    fn sub(a: Point, b: Point) Point {
        return .{ .x = a.x - b.x, .y = a.y - b.y };
    }
    fn eql(a: Point, b: Point) bool {
        return a.x == b.x and a.y == b.y;
    }
    fn midpoint(a: Point, b: Point) Point {
        return .{ .x = @divExact(a.x + b.x, 2), .y = @divExact(a.y + b.y, 2) };
    }
};

const Rule = union(enum) {
    at: Point,
    offset: struct { delta: Point, from: []const u8 },
    between: struct { a: []const u8, b: []const u8 },
};

fn parseRule(rest: []const u8) !Rule {
    if (!std.mem.startsWith(u8, rest, "is ")) {
        return error.UnknownRule;  // all rules start with is, verify base
    }
    // order of checks does not matter, they can't overlap
    const at_prefix = "is at ";
    if (std.mem.startsWith(u8, rest, at_prefix)) {
        const coords = rest[at_prefix.len..];
        const point = try parsePoint(coords);
        return .{ .at = point };
        
    }
    const from_marker = " from ";
    if (std.mem.indexOfPos(u8, rest, "is ".len,from_marker)) |at| {
        const offset_text = rest["is ".len..at];
        const name = rest[(at+from_marker.len)..];
        if (name.len == 0) {
            return error.EmptyName;
        }
        const point = try parsePoint(offset_text);
        return .{ .offset = .{ .delta = point, .from = name } };
    }
    const between_prefix = "is between ";
    if (std.mem.startsWith(u8, rest, between_prefix)) {
        const and_index = std.mem.indexOfPos(u8, rest, between_prefix.len, " and ") orelse return error.UnknownRule;
        
        const first = rest[between_prefix.len..and_index];
        if (first.len == 0) {
            return error.EmptyName;
        }
        const second = rest[(and_index+" and ".len)..];
        if (second.len == 0) {
            return error.EmptyName;
        }
        return .{ .between = .{ .a = first, .b = second} };
    }
    return error.UnknownRule;
}

fn parsePoint(text: []const u8) !Point {
    const comma = std.mem.indexOf(u8, text, ",") orelse return error.MissingComma;
    const x = try std.fmt.parseInt(i32, text[0..comma], 10);
    const y = try std.fmt.parseInt(i32, text[(comma+1)..], 10);
    return .{ .x = x, .y = y };
}

// caller owns result
fn parseRules(gpa: Allocator, input: []const u8) !RuleMap {
    var rules: RuleMap = .empty;
    errdefer rules.deinit(gpa);
    var line_iterator = std.mem.tokenizeScalar(u8, input, '\n');
    while (line_iterator.next()) |line| {
        const trimmed_line = std.mem.trim(u8, line, "\r\n");
        const first_space = std.mem.indexOf(u8, trimmed_line, " ") orelse return error.MissingName;
        const name = trimmed_line[0..first_space];
        const rule = try parseRule(trimmed_line[(first_space+1)..]);
        try rules.put(gpa, name, rule); // rules are internally consistent, we don't mind overwriting
    }
    return rules;
}

const example_rule = \\A is at 10606,13707
\\B is +17,-161 from A
\\C is -91,+60 from D
\\E is at 10379,13888
\\G is +0,-0 from H
\\SHOVEL is between F and C
\\F is at 9960,13817
\\D is between E and B
;

test "parsePoint(\"10606,13707\") gives .{ .x = 10606, .y = 13707 }" {
    const point = try parsePoint("10606,13707");
    try std.testing.expectEqual( Point{ .x = 10606, .y = 13707 } , point);
}

test "parsePoint(\"-91,+60\") gives .{ .x = -91, .y = 60 }" {
    const point = try parsePoint("-91,+60");
    try std.testing.expectEqual( Point{ .x = -91, .y = 60 } , point);
}

test "parsePoint(\"12\") returns error.MissingComma" {
    try std.testing.expectError(error.MissingComma, parsePoint("12"));
}

test "parseRule(\"is at 9960,13817\") gives Rule{ .at = .{ .x = 9960, .y = 13817 } }" {
    const rule = try parseRule("is at 9960,13817");
    try std.testing.expectEqual(Rule{ .at = .{ .x = 9960, .y = 13817}}, rule);
}

test "parseRule(\"is nowhere\") returns error.UnknownRule" {
    try std.testing.expectError(error.UnknownRule, parseRule("is nowhere"));
}

test "\"is +17,-161 from A\" gives an offset of +17,-161 from \"A\"" {
    const rule = try parseRule("is +17,-161 from A");
    try std.testing.expectEqual(Point{ .x = 17, .y = -161 }, rule.offset.delta);
    try std.testing.expectEqualStrings("A", rule.offset.from);
}

test "\"is +0,-0 from H\" gives an offset of 0,0 from \"H\". -0 parses as 0" {
    const rule = try parseRule("is +0,-0 from H");
    try std.testing.expectEqual(Point{ .x = 0, .y = 0 }, rule.offset.delta);
    try std.testing.expectEqualStrings("H", rule.offset.from);
}

test "\"is -91,+60 from DVR\": a multi-letter name" {
    const rule = try parseRule("is -91,+60 from DVR");
    try std.testing.expectEqual(Point{ .x = -91, .y = 60 }, rule.offset.delta);
    try std.testing.expectEqualStrings("DVR", rule.offset.from);
}

test "\"is from A\" returns error" {
    try std.testing.expectError(error.UnknownRule, parseRule("is from A"));
}
test "between: single-letter names" {
    const rule = try parseRule("is between F and C");
    try std.testing.expectEqualStrings("F", rule.between.a);
    try std.testing.expectEqualStrings("C", rule.between.b);
}
test "between: multi-letter names" {
    const rule = try parseRule("is between QJD and GTD");
    try std.testing.expectEqualStrings("QJD", rule.between.a);
    try std.testing.expectEqualStrings("GTD", rule.between.b);
}
test "between: missing and" {
    try std.testing.expectError(error.UnknownRule, parseRule("is between F"));
}
test "between: empty first name" {
    try std.testing.expectError(error.EmptyName, parseRule("is between  and C"));
}
test "between: empty second name" {
    try std.testing.expectError(error.EmptyName, parseRule("is between F and "));
}
test "from: empty name" {
    try std.testing.expectError(error.EmptyName, parseRule("is +1,2 from "));
}
test "missing is prefix" {
    try std.testing.expectError(error.UnknownRule, parseRule("xx +1,2 from A"));
}
test "every example line parses" {
    var lines = std.mem.tokenizeScalar(u8, example_rule, '\n');
    while (lines.next()) |line| {
        const space = std.mem.indexOfScalar(u8, line, ' ').?;
        _ = try parseRule(line[space + 1 ..]);
    }
}

test "parseRules: example has 8 rules" {
    var rules = try parseRules(std.testing.allocator, example_rule);
    defer rules.deinit(std.testing.allocator);
    try std.testing.expectEqual(8, rules.count());
}
test "parseRules: lookups by name" {
    var rules = try parseRules(std.testing.allocator, example_rule);
    defer rules.deinit(std.testing.allocator);
    try std.testing.expectEqualStrings("F", rules.get("SHOVEL").?.between.a);
    try std.testing.expectEqualStrings("C", rules.get("SHOVEL").?.between.b);
    try std.testing.expectEqual(10606, rules.get("A").?.at.x);
    try std.testing.expectEqualStrings("A", rules.get("B").?.offset.from);
}
test "parseRules: unknown name is null" {
    var rules = try parseRules(std.testing.allocator, example_rule);
    defer rules.deinit(std.testing.allocator);
    try std.testing.expectEqual(null, rules.get("ZZZ"));
}
test "parseRules: duplicate name is stored once" {
    var rules = try parseRules(std.testing.allocator, "A is at 1,2\nA is at 3,4");
    defer rules.deinit(std.testing.allocator);
    try std.testing.expectEqual(1, rules.count());
    // first definition kept (option A) gives 1, overwrite (option B) gives 3
    const x = rules.get("A").?.at.x;
    try std.testing.expect(x == 1 or x == 3);
}
test "parseRules: trailing newline and CRLF" {
    var rules = try parseRules(std.testing.allocator, "A is at 1,2\r\nB is +1,+1 from A\r\n");
    defer rules.deinit(std.testing.allocator);
    try std.testing.expectEqual(2, rules.count());
    try std.testing.expectEqualStrings("A", rules.get("B").?.offset.from);
}
test "parseRules: line without a space" {
    try std.testing.expectError(error.MissingName, parseRules(std.testing.allocator, "nospace"));
}
test "parseRules: bad line frees what was already parsed" {
    // testing.allocator reports a leak if errdefer is missing
    try std.testing.expectError(error.UnknownRule, parseRules(std.testing.allocator, "A is at 1,2\nB is nowhere"));
}

fn expectResolved(expected: Point, name: []const u8) !void {
    var rules = try parseRules(std.testing.allocator, example_rule);
    defer rules.deinit(std.testing.allocator);
    try std.testing.expectEqual(expected, try resolve(&rules, name));
}

test "midpoint: example E and B give D" {
    const e = Point{ .x = 10379, .y = 13888 };
    const b = Point{ .x = 10623, .y = 13546 };
    try std.testing.expectEqual(Point{ .x = 10501, .y = 13717 }, e.midpoint(b));
}
test "midpoint: negative coordinates" {
    const a = Point{ .x = -4, .y = 0 };
    const b = Point{ .x = 2, .y = 0 };
    try std.testing.expectEqual(Point{ .x = -1, .y = 0 }, a.midpoint(b));
}
test "resolve: base case" {
    try expectResolved(.{ .x = 10606, .y = 13707 }, "A");
}
test "resolve: offset" {
    try expectResolved(.{ .x = 10623, .y = 13546 }, "B");
}
test "resolve: between" {
    try expectResolved(.{ .x = 10501, .y = 13717 }, "D");
}
test "resolve: offset from a between" {
    try expectResolved(.{ .x = 10410, .y = 13777 }, "C");
}
test "resolve: SHOVEL" {
    try expectResolved(.{ .x = 10185, .y = 13797 }, "SHOVEL");
}
test "resolve: G depends on undefined H" {
    var rules = try parseRules(std.testing.allocator, example_rule);
    defer rules.deinit(std.testing.allocator);
    try std.testing.expectError(error.UnknownName, resolve(&rules, "G"));
}
test "resolve: name not in the rules" {
    var rules = try parseRules(std.testing.allocator, example_rule);
    defer rules.deinit(std.testing.allocator);
    try std.testing.expectError(error.UnknownName, resolve(&rules, "ZZZ"));
}
