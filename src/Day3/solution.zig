const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;

const GridError = error {
    NotRectangular,
};

const Grid = struct {
    cells: []const u8,
    width: usize,
    height: usize,
    stride: usize,
    
    fn init(text: []const u8) GridError!Grid{
        const trimmed = std.mem.trim(u8, text, "\r\n");
        const width = std.mem.indexOfScalar(u8, trimmed, '\n') orelse trimmed.len;
        const stride = width + 1;
        const height = (trimmed.len + 1) / stride;
        
        if ((trimmed.len + 1) % stride != 0) {
            return GridError.NotRectangular;
        }
        return .{ .cells = trimmed, .width = width, .height = height, .stride = stride};
    }
    
    fn isTree(self: Grid, row: usize, col: usize) bool {
        std.debug.assert(row < self.height and col < self.width);
        return self.cells[row * self.stride + col] == '#';
    }
};

pub fn solve(io: Io, gpa: Allocator) !void {
    const input = try std.Io.Dir.cwd().readFileAlloc(io, "src/Day3/input.txt", gpa, Io.Limit.unlimited);
    defer gpa.free(input);

    std.debug.print("part 1: {d}\n", .{ try countSquares(input) });
}

fn countSquares(map: []const u8) !u64 {
    const grid = try Grid.init(map);
    var counter: u64 = 0;
    for (0..grid.height) |row| {
        for (0..grid.width) |col| {
            if (!grid.isTree(row, col)) { continue; }
            // assume we are at a top left corner
            var size: usize = 1;
            while (row + size < grid.height and col + size < grid.width) : (size += 1) {
                const isSquare = grid.isTree(row, col + size) // top right
                    and grid.isTree(row + size, col) // bottom left
                    and grid.isTree(row + size, col + size); // bottom right
                counter += if (isSquare) 1 else 0;
            }
        }
    }
    return counter;
}

test "big 5 X 5" {
    const map = \\#...#
    \\.....
    \\.....
    \\.....
    \\#...#
    ;
    try expectSquares(1, map);
}
test "medium 5 X 5" {
    const map = \\.#..#
    \\.....
    \\.....
    \\.#..#
    \\.....
    ;
    try expectSquares(1, map);
}
test "min 5 X 5" {
    const map = \\.....
    \\.....
    \\.##..
    \\.##..
    \\.....
    ;
    try expectSquares(1, map);
}
test "cluttered 5 X 5" {
    const map = \\#.###
    \\.##.#
    \\##.##
    \\.#.#.
    \\.##.#
    ;
    try expectSquares(1, map);
}
test "simple 2" {
    const map = \\#..#
    \\.##.
    \\.##.
    \\#..#
    ;
    try expectSquares(2, map);
}
test "shared pieces 2" {
    const map = \\#...#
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
    try std.testing.expectEqual(expected, countSquares(map));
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