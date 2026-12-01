const std = @import("std");
const Io = std.Io;

const day1 = @import("Day1/solution.zig");

pub fn main(init: std.process.Init) !void {
    try day1.solve(init.io, init.gpa);
}
