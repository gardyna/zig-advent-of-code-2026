const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;

const max_id = 1000;

pub fn solve(io: Io, gpa: Allocator) !void {
    const input = try std.Io.Dir.cwd().readFileAlloc(io, "src/Day1/input.txt", gpa, Io.Limit.unlimited);
    defer gpa.free(input);
    const counts = try countIds(input);
    std.debug.print("part 1: {d}\n", .{mostCommonProduct(counts)});
    std.debug.print("part 2: {d}\n", .{leastCommonProduct(counts)});
}

fn countIds(input: []const u8) ![max_id]u32 {
    var iterator = std.mem.tokenizeScalar(u8, input, '\n');
    var counts: [max_id]u32 = @splat(0);
    while (iterator.next()) |line| {
        const id = try std.fmt.parseInt(u32, line, 10);
        counts[id] += 1;
    }
    return counts;
}

fn mostCommonProduct(counts: [max_id]u32) u64 {
    var copy = counts;
    var product: u64 = 1;
    for (0..3) |_| {
        var bestId: usize = 0;
        var bestCount: u32 = 0;
        for (copy, 0..) |count, id| {
            if (count > bestCount) {
                bestCount = count;
                bestId = id;
            }
        }
        copy[bestId] = 0;
        product *= bestId;
    }
    return product;
}

fn leastCommonProduct(counts: [max_id]u32) u64 {
    var copy = counts;
    var product: u64 = 1;
    for (0..3) |_| {
        var bestId: usize = 0;
        var bestCount: u32 = std.math.maxInt(u32);
        for (copy, 0..) |count, id| {
            if (count < bestCount and count != 0) {
                bestCount = count;
                bestId = id;
            }
        }
        copy[bestId] = std.math.maxInt(u32); // sentinel picked value
        product *= bestId;
    }
    return product;
}

test "Day 1 part 1" {
    const example =
        \\57
        \\57
        \\55
        \\57
        \\76
        \\78
        \\57
        \\45
        \\43
        \\78
        \\43
        \\76
        \\43
        \\78
        \\57
        \\45
        \\57
        \\76
        \\43
        \\43
        \\76
    ;
    try std.testing.expectEqual(186276, mostCommonProduct(try countIds(example)));
}

test "Day 1 part 2" {
    const example =
        \\57
        \\57
        \\55
        \\57
        \\76
        \\78
        \\57
        \\45
        \\43
        \\78
        \\43
        \\76
        \\43
        \\78
        \\57
        \\45
        \\57
        \\76
        \\43
        \\43
        \\76
    ;
    try std.testing.expectEqual(193050, leastCommonProduct(try countIds(example)));
}
