const std = @import("std");
const Io = std.Io;

const day1 = @import("Day1/solution.zig");
const day2 = @import("Day2/solution.zig");
const day3 = @import("Day3/solution.zig");
const day4 = @import("Day4/solution.zig");

pub fn main(init: std.process.Init) !void {
    std.debug.print("Day 1 ===================\n", .{});
    try day1.solve(init.io, init.gpa);
    std.debug.print("Day 2 ===================\n", .{});
    try day2.solve(init.io, init.gpa);
    std.debug.print("Day 3 ===================\n", .{});
    try day3.solve(init.io, init.gpa);
    std.debug.print("Day 4 ===================\n", .{});
    try day4.solve(init.io, init.gpa);
}
