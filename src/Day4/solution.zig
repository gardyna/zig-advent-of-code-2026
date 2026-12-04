const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;

pub fn solve(io: Io, gpa: Allocator) !void {
    const input = try std.Io.Dir.cwd().readFileAlloc(io, "src/Day4/input.txt", gpa, Io.Limit.unlimited);
    defer gpa.free(input);
    std.debug.print("part 1: {d}\n", .{totalInstructions(input)});
    const joined = try joinLines(gpa, input);
    defer gpa.free(joined);
    std.debug.print("part 2: {d}\n", .{minInstructions(joined)});
}

fn minInstructions(barcode: []const u8) usize {
    for (1..(barcode.len + 1)) |period| {
        if (isValidPeriod(barcode, period)) {
            return period;
        }
    }
    unreachable;
}

fn totalInstructions(list: []const u8) usize {
    var barcodes = std.mem.tokenizeScalar(u8, list, '\n');
    var sum: usize = 0;
    while (barcodes.next()) |code| {
        sum += minInstructions(code);
    }
    return sum;
}

fn isValidPeriod(barcode: []const u8, period: usize) bool {
    std.debug.assert(period > 0);
    for (0..(period)) |start| {
        var first_known: ?u8 = null;
        var i = start;
        while (i < barcode.len) : (i += period) {
            const char = barcode[i];
            if (char == '?') {
                continue;
            }
            if (first_known) |known| {
                if (char != known) {
                    return false;
                }
            } else {
                first_known = char;
            }
        }
    }
    return true;
}

/// caller owns returned slice
fn joinLines(gpa: Allocator, text: []const u8) ![]u8 {
    var list: std.ArrayList(u8) = .empty;
    errdefer list.deinit(gpa); // in case we run out of memory for list (it is dynamic in size)
    var tokens = std.mem.tokenizeScalar(u8, text, '\n');
    while (tokens.next()) |line| {
        try list.appendSlice(gpa, line);
    }
    return list.toOwnedSlice(gpa);
}

test "clean repetition, truncated at the end" {
    try std.testing.expectEqual(3, minInstructions("rgbrgbrgbr"));
}
test "a ? filled in from the same group" {
    try std.testing.expectEqual(2, minInstructions("?rv"));
}
test "period longer than half the length" {
    try std.testing.expectEqual(5, minInstructions("o??v???y"));
}
test "Starting and ending with ?" {
    try std.testing.expectEqual(4, minInstructions("??bg?v??"));
}
test "one known color, so period 1" {
    try std.testing.expectEqual(1, minInstructions("??b?????"));
}
test "all unknown, so period 1" {
    try std.testing.expectEqual(1, minInstructions("???"));
}
test "trap" {
    try std.testing.expectEqual(3, minInstructions("r???v"));
}

test "totalInstructions" {
    try std.testing.expectEqual(16, totalInstructions(
        \\rgbrgbrgbr
        \\?rv
        \\o??v???y
        \\??bg?v??
        \\??b?????
        \\???
    ));
}

test "the trap: group {0,2,4} is r?v" {
    try std.testing.expectEqual(false, isValidPeriod("r???v", 2));
}
test "The trap: corrected" {
    try std.testing.expectEqual(true, isValidPeriod("r???v", 3));
}
test "group {3, 7} is vy failing" {
    try std.testing.expectEqual(false, isValidPeriod("o??v???y", 4));
}
test "group {3, 7} is vy passing" {
    try std.testing.expectEqual(true, isValidPeriod("o??v???y", 5));
}
test "all unknown" {
    try std.testing.expectEqual(true, isValidPeriod("???", 1));
}
test "memory allocation" {
    const joined = try joinLines(std.testing.allocator,
        \\rgbrgbrgbr
        \\?rv
        \\o??v???y
        \\??bg?v??
        \\??b?????
        \\???
    );
    defer std.testing.allocator.free(joined);
    try std.testing.expectEqual(29, minInstructions(joined));
}
