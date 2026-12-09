const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;

const day1 = @import("Day1/solution.zig");
const day2 = @import("Day2/solution.zig");
const day3 = @import("Day3/solution.zig");
const day4 = @import("Day4/solution.zig");
const day5 = @import("Day5/solution.zig");
const day6 = @import("Day6/solution.zig");
const day7 = @import("Day7/solution.zig");

pub fn main(init: std.process.Init) !void {
    var args = try init.minimal.args.iterateAllocator(init.gpa);
    defer args.deinit();
    _ = args.skip(); // jump over path

    if (args.next()) |arg| {
        const day = try std.fmt.parseInt(usize, arg, 10);
        try runDay(day, init.io, init.gpa);
    } else {
        for (1..8) |day| {
            std.debug.print("Day {d} ===================\n", .{day});
            try runDay(day, init.io, init.gpa);
        }
    }
}

fn runDay(day: usize, io: Io, gpa: Allocator) !void {
    switch (day) {
        1 => try day1.solve(io, gpa),
        2 => try day2.solve(io, gpa),
        3 => try day3.solve(io, gpa),
        4 => try day4.solve(io, gpa),
        5 => try day5.solve(io, gpa),
        6 => try day6.solve(io,gpa),
        7 => try day7.solve(io, gpa),
        else => return error.UnknownDay,
    }
}
