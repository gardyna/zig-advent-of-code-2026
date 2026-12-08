const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;
const ArrayList = std.ArrayList;

const screen_cap = 9999;

pub fn solve(io: Io, gpa: Allocator) !void {
    const input = try std.Io.Dir.cwd().readFileAlloc(io, "src/Day5/input.txt", gpa, Io.Limit.unlimited);
    defer gpa.free(input);
    const buttons = try parseButtons(gpa, input);
    defer gpa.free(buttons);
    std.debug.print("part 1: {d}\n", .{try sumReachable(gpa, buttons, 3)});
    std.debug.print("part 2: {d}\n", .{try sumAllReachable(gpa, buttons)});
}

const Button = union(enum) {
    append: u64,
    mult: u64,
    div: u64,
    replace: struct { from: u8, to: u8 },
    oct,
    bksp,

    fn press(self: Button, value: u64) u64 {
        return switch (self) {
            .mult => |a| value * a,
            .div => |a| value / a,
            .bksp => value / 10,
            .append => |a| blk: {
                var m: u64 = 10;
                while (m <= a) : (m *= 10) {}
                break :blk value * m + a;
            },
            .oct => blk: {
                var buf: [22]u8 = undefined;
                const digits = std.fmt.bufPrint(&buf, "{o}", .{value}) catch unreachable;
                break :blk std.fmt.parseInt(u64, digits, 10) catch unreachable;
            },
            .replace => |r| blk: {
                var buf: [20]u8 = undefined;
                const digits = std.fmt.bufPrint(&buf, "{d}", .{value}) catch unreachable;
                for (digits) |*c| {
                    if (c.* == r.from) {
                        c.* = r.to;
                    }
                }
                break :blk std.fmt.parseInt(u64, digits, 10) catch unreachable;
            },
        };
    }
    fn pressCapped(self: Button, value: u64) u64 {
        const result = press(self, value);
        if (result > screen_cap) {
            return value;
        }
        return result;
    }
};

fn sumAllReachable(gpa: Allocator, buttons: []const Button) !u64 {
    var seen: [screen_cap + 1]bool = @splat(false);
    seen[0] = true;
    var stack: ArrayList(u64) = .empty;
    defer stack.deinit(gpa);
    try stack.append(gpa, 0);
    while (stack.pop()) |value| {
        for (buttons) |b| {
            const next = b.pressCapped(value);
            if (!seen[next]) {
                seen[next] = true;
                try stack.append(gpa, next);
            }
        }
    }
    var sum: u64 = 0;
    for (seen, 0..) |s, i| {
        if (s) {
            sum += i;
        }
    }
    return sum;
}

fn parseButton(token: []const u8) !Button {
    const inner = std.mem.trim(u8, token, "[]");
    if (std.mem.eql(u8, inner, "")) {
        return error.EmptyButton;
    }
    if (std.mem.eql(u8, inner, "oct")) {
        return .oct;
    }
    if (std.mem.eql(u8, inner, "bksp")) {
        return .bksp;
    }
    switch (inner[0]) {
        '*' => return .{ .mult = try std.fmt.parseInt(u64, inner[1..], 10) },
        '/' => return .{ .div = try std.fmt.parseInt(u64, inner[1..], 10) },
        else => {},
    }
    if (std.mem.indexOf(u8, inner, "->")) |arrow| {
        const from = inner[0];
        const to = inner[arrow + 2];
        return .{ .replace = .{ .from = from, .to = to } };
    }
    return .{ .append = try std.fmt.parseInt(u64, inner, 10) };
}

fn parseButtons(gpa: Allocator, line: []const u8) ![]Button {
    const trimmed = std.mem.trim(u8, line, "\r\n");
    var tokens = std.mem.tokenizeScalar(u8, trimmed, ' ');
    var buttons: ArrayList(Button) = .empty;
    errdefer buttons.deinit(gpa);
    while (tokens.next()) |token| {
        try buttons.append(gpa, try parseButton(token));
    }
    return buttons.toOwnedSlice(gpa);
}

fn sumReachable(gpa: Allocator, buttons: []const Button, max_presses: usize) !u64 {
    var seen: std.AutoHashMapUnmanaged(u64, void) = .empty;
    defer seen.deinit(gpa);
    try explore(buttons, 0, max_presses, &seen, gpa);
    var it = seen.keyIterator();
    var sum: u64 = 0;
    while (it.next()) |key| {
        sum += key.*;
    }
    return sum;
}
fn explore(buttons: []const Button, value: u64, presses_left: usize, seen: *std.AutoHashMapUnmanaged(u64, void), gpa: Allocator) !void {
    try seen.put(gpa, value, {});
    if (presses_left == 0) {
        return;
    }
    for (buttons) |b| {
        try explore(buttons, b.press(value), presses_left - 1, seen, gpa);
    }
}

test "parse oct btn" {
    try std.testing.expectEqual(.oct, try parseButton("[oct]"));
}

test "parse bksp btn" {
    try std.testing.expectEqual(.bksp, try parseButton("[bksp]"));
}

test "parse mult button" {
    try std.testing.expectEqual(Button{ .mult = 11 }, try parseButton("[*11]"));
}
test "parse div button" {
    try std.testing.expectEqual(Button{ .div = 11 }, try parseButton("[/11]"));
}
test "parse replace button" {
    try std.testing.expectEqual(Button{ .replace = .{ .from = '1', .to = '9' } }, try parseButton("[1->9]"));
}

test "parse append button" {
    try std.testing.expectEqual(Button{ .append = 8 }, try parseButton("[8]"));
}

test "expect error" {
    try std.testing.expectError(error.InvalidCharacter, parseButton("[asdf]"));
}

fn expectPress(expected: u64, button: []const u8, start: u64) !void {
    const parsed = try parseButton(button);
    try std.testing.expectEqual(expected, parsed.press(start));
}

test "multiply" {
    try expectPress(80, "[*10]", 8);
    try expectPress(1353, "[*11]", 123);
    try expectPress(0, "[*11]", 0);
}
test "divide" {
    try expectPress(8, "[/8]", 64);
    try expectPress(16, "[/7]", 118);
    try expectPress(2, "[/7]", 16);
}
test "backspace" {
    try expectPress(8, "[bksp]", 83);
    try expectPress(2, "[bksp]", 26);
    try expectPress(0, "[bksp]", 2);
    try expectPress(0, "[bksp]", 0);
}
test "append" {
    try expectPress(89, "[9]", 8);
    try expectPress(3, "[3]", 0);
    try expectPress(33, "[3]", 3);
    try expectPress(512, "[12]", 5);
}
test "octal" {
    try expectPress(173, "[oct]", 123);
    try expectPress(255, "[oct]", 173);
    try expectPress(0, "[oct]", 0);
}
test "replace" {
    try expectPress(123, "[7->2]", 173);
    try expectPress(808, "[1->8]", 101);
    try expectPress(8, "[0->8]", 0);
    try expectPress(0, "[1->0]", 10);
}

test "parseButtons: example line" {
    const buttons = try parseButtons(std.testing.allocator, "[9] [*9] [/2] [1->9] [oct] [bksp]");
    defer std.testing.allocator.free(buttons);
    try std.testing.expectEqual(6, buttons.len);
    try std.testing.expectEqual(Button{ .append = 9 }, buttons[0]);
    try std.testing.expectEqual(Button{ .mult = 9 }, buttons[1]);
    try std.testing.expectEqual(Button{ .div = 2 }, buttons[2]);
    try std.testing.expectEqual(Button{ .replace = .{ .from = '1', .to = '9' } }, buttons[3]);
    try std.testing.expectEqual(Button.oct, buttons[4]);
    try std.testing.expectEqual(Button.bksp, buttons[5]);
}
test "parseButtons: trailing newline" {
    const buttons = try parseButtons(std.testing.allocator, "[9] [oct]\n");
    defer std.testing.allocator.free(buttons);
    try std.testing.expectEqual(2, buttons.len);
    try std.testing.expectEqual(Button.oct, buttons[1]);
}
test "parseButtons: bad button frees memory" {
    // testing.allocator fails the test if errdefer forgets to clean up
    try std.testing.expectError(error.InvalidCharacter, parseButtons(std.testing.allocator, "[9] [oct] [foo]"));
}

fn expectReachable(expected: u64, line: []const u8, max_presses: usize) !void {
    const buttons = try parseButtons(std.testing.allocator, line);
    defer std.testing.allocator.free(buttons);
    try std.testing.expectEqual(expected, try sumReachable(std.testing.allocator, buttons, max_presses));
}

test "sumReachable: puzzle example" {
    try expectReachable(4268, "[9] [*9] [/2] [1->9] [oct] [bksp]", 3);
}
test "sumReachable: zero presses is just the starting 0" {
    try expectReachable(0, "[9] [*9] [/2] [1->9] [oct] [bksp]", 0);
}
test "sumReachable: one press" {
    // 0 -> {9, 0, 0, 0, 0, 0}; distinct {0, 9}
    try expectReachable(9, "[9] [*9] [/2] [1->9] [oct] [bksp]", 1);
}
test "sumReachable: two presses" {
    // from 9: 99, 81, 4, 9, 11, 0 -> distinct {0, 4, 9, 11, 81, 99}
    try expectReachable(204, "[9] [*9] [/2] [1->9] [oct] [bksp]", 2);
}
test "sumReachable: duplicates counted once" {
    // [1] [1] [1] behaves like a single [1]: {0, 1, 11}
    try expectReachable(12, "[1] [1] [1]", 2);
}
