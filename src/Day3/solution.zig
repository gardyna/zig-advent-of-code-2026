const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;

const GridError = error{
    NotRectangular,
};

const Grid = struct {
    cells: []const u8,
    width: usize,
    height: usize,
    stride: usize,

    fn init(text: []const u8) GridError!Grid {
        const trimmed = std.mem.trim(u8, text, "\r\n");
        const width = std.mem.indexOfScalar(u8, trimmed, '\n') orelse trimmed.len;
        const stride = width + 1;
        const height = (trimmed.len + 1) / stride;

        if ((trimmed.len + 1) % stride != 0) {
            return GridError.NotRectangular;
        }
        return .{ .cells = trimmed, .width = width, .height = height, .stride = stride };
    }

    fn isTree(self: Grid, row: usize, col: usize) bool {
        std.debug.assert(row < self.height and col < self.width);
        return self.cells[row * self.stride + col] == '#';
    }
};

pub fn solve(io: Io, gpa: Allocator) !void {
    const input = try std.Io.Dir.cwd().readFileAlloc(io, "src/Day3/input.txt", gpa, Io.Limit.unlimited);
    defer gpa.free(input);

    std.debug.print("part 1: {d}\n", .{try countSquares(input)});
    std.debug.print("part 2: {d}\n", .{try countRotatedSquares(input)});
}

fn countSquares(map: []const u8) !u64 {
    return count(map, false);
}

fn countRotatedSquares(map: []const u8) !u64 {
    return count(map, true);
}

fn count(map: []const u8, is_rotation_allowed: bool) !u64 {
    const grid = try Grid.init(map);
    var counter: u64 = 0;
    for (0..grid.height) |row| {
        for (0..grid.width) |col| {
            var size: usize = 1;
            while (row + size < grid.height and col + size < grid.width) : (size += 1) {
                const offset_count = if (is_rotation_allowed) size else 1;
                for (0..offset_count) |k| {
                    const isSquare = grid.isTree(row, col + k) // top
                        and grid.isTree(row + k, col + size) // right
                        and grid.isTree(row + size, col + size - k) // bottom
                        and grid.isTree(row + size - k, col); // left
                    counter += if (isSquare) 1 else 0;
                }
            }
        }
    }
    return counter;
}

test "big 5 X 5" {
    const map =
        \\#...#
        \\.....
        \\.....
        \\.....
        \\#...#
    ;
    try expectSquares(1, map);
}
test "medium 5 X 5" {
    const map =
        \\.#..#
        \\.....
        \\.....
        \\.#..#
        \\.....
    ;
    try expectSquares(1, map);
}
test "min 5 X 5" {
    const map =
        \\.....
        \\.....
        \\.##..
        \\.##..
        \\.....
    ;
    try expectSquares(1, map);
}
test "cluttered 5 X 5" {
    const map =
        \\#.###
        \\.##.#
        \\##.##
        \\.#.#.
        \\.##.#
    ;
    try expectSquares(1, map);
}
test "simple 2" {
    const map =
        \\#..#
        \\.##.
        \\.##.
        \\#..#
    ;
    try expectSquares(2, map);
}
test "shared pieces 2" {
    const map =
        \\#...#
        \\.....
        \\..#.#
        \\.....
        \\#.#.#
    ;
    try expectSquares(2, map);
}
test "ovelap" {
    const map =
        \\#...#..
        \\.......
        \\..#...#
        \\.......
        \\#...#..
        \\.......
        \\..#...#
    ;
    try expectSquares(2, map);
}
test "two minimal" {
    const map =
        \\.##..
        \\.##.#
        \\.....
        \\#.##.
        \\..##.
    ;
    try expectSquares(2, map);
}
test "4 small, one large" {
    const map =
        \\#.#.#
        \\.....
        \\#.#.#
        \\.....
        \\#.#.#
    ;
    try expectSquares(5, map);
}
test "cluster for 30" {
    const map =
        \\#####
        \\#####
        \\#####
        \\#####
        \\#####
    ;
    try expectSquares(30, map);
}

fn expectSquares(expected: u64, map: []const u8) !void {
    return std.testing.expectEqual(expected, try countSquares(map));
}

fn expectRotatedSquares(expected: u64, map: []const u8) !void {
    return std.testing.expectEqual(expected, try countRotatedSquares(map));
}

test "Grid.init" {
    const grid = try Grid.init(
        \\#..#
        \\.##.
        \\.##.
        \\#..#
    );
    try std.testing.expectEqual(4, grid.height);
    try std.testing.expectEqual(4, grid.width);
    try std.testing.expectEqual(true, grid.isTree(0, 0));
    try std.testing.expectEqual(false, grid.isTree(0, 1));
    try std.testing.expectEqual(true, grid.isTree(3, 3));
    try std.testing.expectEqual(true, grid.isTree(1, 1));
}
test "Grid ending in newline is OK" {
    const grid = try Grid.init(
        \\#..#
        \\.##.
        \\.##.
        \\#..#
        \\
    );
    try std.testing.expectEqual(4, grid.height);
    try std.testing.expectEqual(4, grid.width);
}
test "non rect returns error" {
    const grid = Grid.init(
        \\##
        \\#
    );
    try std.testing.expectError(GridError.NotRectangular, grid);
}

test "rotated: one square, axis-aligned corners" {
    try expectRotatedSquares(1,
        \\#...#
        \\.....
        \\.....
        \\.....
        \\#...#
    );
}
test "rotated: one square, tilted s=4 k=1" {
    try expectRotatedSquares(1,
        \\.#...
        \\....#
        \\.....
        \\#....
        \\...#.
    );
}
test "rotated: one square, diamond" {
    try expectRotatedSquares(1,
        \\..#..
        \\.....
        \\#...#
        \\.....
        \\..#..
    );
}
test "rotated: one square, tilted 7x7" {
    try expectRotatedSquares(1,
        \\....#..
        \\.......
        \\#......
        \\.......
        \\......#
        \\.......
        \\..#....
    );
}
test "rotated: six squares, aligned 3x3 lattice" {
    try expectRotatedSquares(6,
        \\#..#..#
        \\.......
        \\.......
        \\#..#..#
        \\.......
        \\.......
        \\#..#..#
    );
}
test "rotated: six squares, tilted lattice" {
    try expectRotatedSquares(6,
        \\..#....
        \\....#..
        \\.#....#
        \\...#...
        \\#....#.
        \\..#....
        \\....#..
    );
}
test "rotated: cluttered 5x5 has 5" {
    try expectRotatedSquares(5,
        \\#.###
        \\.##.#
        \\##.##
        \\.#.#.
        \\.##.#
    );
}
test "rotated: full 7x7 has 196" {
    try expectRotatedSquares(196,
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
        \\#######
    );
}
