const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;

const ColorError = error { 
    InvalidColor
};

const color_count = 6;

pub fn solve(io: Io, gpa: Allocator) !void {
    const input = try std.Io.Dir.cwd().readFileAlloc(io, "src/Day2/input.txt", gpa, Io.Limit.unlimited);
    defer gpa.free(input);
    std.debug.print("part 1: {d}\n", .{ try totalDistance(input) });
    std.debug.print("part 2: {d}\n", .{ try greedyDistance(input) });
}

fn totalDistance(program: []const u8) !u64 {
    var current: u8 = 0;
    var total: u64 = 0;
    const trimmed = std.mem.trim(u8, program, "\r\n"); // input may have newline at end
    for (trimmed) |char| {
        const target = try colorIndex(char);
        total += distance(current, target);
        current = target;
    }
    return total;
}

fn colorIndex(color: u8) !u8 {
    return switch (color) {
        'r' => 0, // red
        'o' => 1, // orange
        'y' => 2, // yellow
        'g' => 3, // green
        'b' => 4, // blue 
        'v' => 5, // violet
        else => ColorError.InvalidColor,
    };
}

fn distance(from: u8, to: u8) u8 {
    const dist = (to + color_count - from) % color_count;
    if (dist == 0) { // special case, we have to travel at least 1
        return color_count;
    }
    return dist;
}

fn countColors(program:[]const u8) ![color_count]u32 {
    const trimmed = std.mem.trim(u8, program, "\r\n");
    var counts: [color_count]u32 = @splat(0);
    for (trimmed) |char| {
        const i = try colorIndex(char);
        counts[i] += 1;
    }
    return counts;
}

fn greedyDistance(program: []const u8) !u64 {
    const trimmed = std.mem.trim(u8, program, "\r\n");
    var counts = try countColors(trimmed);
    var current: u8 = 0;
    var total: u64 = 0;
    while (true) {
        var best: ?u8 = null;
        var best_distance: u8 = 0;
        for (counts, 0..) |count, color| {
            const color_index: u8 = @intCast(color);
            if (count == 0) {
                continue;
            }
            const dist = distance(current, color_index);
            if (dist > best_distance) {
                best_distance = dist;
                best = color_index;
            }
        }
        const chosen = best orelse break;
        counts[chosen] -= 1;
        total += best_distance;
        current = chosen;
    }
    
    return total;
}

test "Distance example obbvb" {
    const program = "obbvb";
    try std.testing.expectEqual(16, try totalDistance(program));
}
test "Distance example roygbv" {
    const program = "roygbv";
    try std.testing.expectEqual(11, try totalDistance(program));
}
test "Distance example vbgyor" {
    const program = "vbgyor";
    try std.testing.expectEqual(30, try totalDistance(program));
}
test "Distance example vvvvvv" {
    const program = "vvvvvv";
    try std.testing.expectEqual(35, try totalDistance(program));
}

test "colorIndex of r is 0" {
    try std.testing.expectEqual(0, try colorIndex('r'));
}

test "colorIndex of v is 5" {
    try std.testing.expectEqual(5, try colorIndex('v'));
}

test "invalid color char return correct error" {
    try std.testing.expectError(ColorError.InvalidColor, colorIndex('x'));
}

test "simple step forward" {
    const val = distance(try colorIndex('r'), try colorIndex('o'));
    try std.testing.expectEqual(1, val);
}
test "from example" {
    const val = distance(try colorIndex('o'), try colorIndex('b'));
    try std.testing.expectEqual(3, val);
}
test "backwards, underflow trap" {
    const val = distance(try colorIndex('b'), try colorIndex('o'));
    try std.testing.expectEqual(3, val);
}
test "wrap from start" {
    const val = distance(try colorIndex('v'), try colorIndex('r'));
    try std.testing.expectEqual(1, val);
}
test "same color, special case" {
    const val = distance(try colorIndex('r'), try colorIndex('r'));
    try std.testing.expectEqual(6, val);
}

test "newlines at ends don't error" {
    const program = "obbvb\n";
    try std.testing.expectEqual(16, try totalDistance(program));
}
test "newline in middle of input error" {
    const program = "ob\nbvb";
    try std.testing.expectError(ColorError.InvalidColor,totalDistance(program));
}

test "count colors rybryb" {
    const counts = try countColors("rybryb");
    try std.testing.expectEqual([color_count]u32 { 2, 0, 2, 0, 2, 0}, counts);
}

test "max rybryb" {
    try std.testing.expectEqual(32, greedyDistance("rybryb"));
}

test "max vrvbvg" {
    try std.testing.expectEqual(33, greedyDistance("vrvbvg"));
}

test "max groovyyoyo" {
    try std.testing.expectEqual(55, greedyDistance("groovyyoyo"));
}

test "empty program" {
    try std.testing.expectEqual(0, greedyDistance(""));
}