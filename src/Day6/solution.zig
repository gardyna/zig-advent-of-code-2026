const std = @import("std");
const Io = std.Io;
const Allocator = std.mem.Allocator;
const ArrayList = std.ArrayList;

const max_id = 4096;

const Light = struct {
    neighbours: [4]u16 = @splat(0),
    count: u8 = 0,
    
    fn addNeighbor(self: *Light, id: u16) !void {
        if (self.count == 4) {
            return error.TooManyNeighbors;
        }
        self.neighbours[self.count] = id;
        self.count += 1;
    }
};

const Graph = struct {
    lights: [max_id]Light = @splat(.{}),
    
    fn connect(self: *Graph, a: u16, b:u16) !void {
        if (a >= max_id or b >= max_id) {
            return error.IdTooLarge; 
        }
        try self.lights[a].addNeighbor(b);
        try self.lights[b].addNeighbor(a);
    }
    
    fn parseGraph(input: []const u8) !Graph {
        var graph: Graph = .{};
        var line_iterator = std.mem.tokenizeScalar(u8, input, '\n');
        while (line_iterator.next()) |line| {
            const dash = std.mem.find(u8, line, "-") orelse return error.MissingDash;
            const head = try std.fmt.parseInt(u16, line[0..dash], 10);
            var it = std.mem.tokenizeScalar(u8, line[dash+1..], ',');
            while (it.next()) |light| {
                try graph.connect(head, try std.fmt.parseInt(u16, light, 10));
            }
        }
        return graph;
    }
};

fn findMiddle(graph: *const Graph) !u16 {
    
    var ring: [max_id]u16 = undefined;
    var ring_len: usize = 0;
    for (graph.lights, 0..) |light, id| {
        if (0 < light.count and light.count < 4) {
            ring[ring_len] = @intCast(id);
            ring_len += 1;
        }
    }
    const dist = distances(graph, ring[0..ring_len]);
    var best_distance: usize = 0;
    var best_id: ?u16 = null;
    var is_tied = false;
    for(dist, 0..) |d, id| {
        if (d) |distance| {
            if (distance == best_distance) {
                is_tied = true;
            }
            if (distance > best_distance) {
                best_distance = distance;
                best_id = @intCast(id);
                is_tied = false;
            }
        }
    }
    if (is_tied) {
        return error.NoUniqueMiddle;
    }
    return best_id orelse return error.EmptyGraph;
}

fn distances(graph: *const Graph, sources: []const u16) [max_id]?u16 {
    var queue: [max_id]u16 = undefined;
    var head: usize = 0;
    var tail: usize = 0;
    var dist: [max_id]?u16 = @splat(null);
    for (sources) |id| {
        dist[id] = 0;
        queue[tail] = id;
        tail += 1;
    }
    while (head != tail) {
        const id = queue[head];
        head += 1;
        const light = graph.lights[id];
        for (light.neighbours[0..light.count]) |n| {
            if (dist[n] == null) {
                dist[n] = dist[id].? + 1;
                queue[tail] = n;
                tail += 1;
            }
        }
    }
    return dist;
}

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
};

fn positions(graph: *const Graph) ![max_id]?Point {
    var first_corner: ?u16 = null;
    for (graph.lights, 0..) |light, id| {
        if (light.count == 2) {
            first_corner = @intCast(id);
            break;
        }
    }
    const corner_a = first_corner orelse return error.NoCorner;
    const dist_a = distances(graph, &.{corner_a});

    // the closest other corner is adjacent to A, at distance n-1
    var corner_b: ?u16 = null;
    var side: u16 = std.math.maxInt(u16);
    for (graph.lights, 0..) |light, id| {
        if (light.count == 2 and id != corner_a) {
            if (dist_a[id]) |d| {
                if (d < side) {
                    side = d;
                    corner_b = @intCast(id);
                }
            }
        }
    }
    const dist_b = distances(graph, &.{corner_b orelse return error.NoCorner});

    var result: [max_id]?Point = @splat(null);
    for (dist_a, dist_b, 0..) |maybe_a, maybe_b, id| {
        if (maybe_a) |da| {
            const a: i32 = da;
            const b: i32 = maybe_b orelse return error.Disconnected;
            const s: i32 = side;
            result[id] = .{
                .x = @divExact(a + b - s, 2),
                .y = @divExact(a - b + s, 2),
            };
        }
    }
    return result;
}

fn orient(p: Point, is_swapped: bool, sign_x: i32, sign_y: i32) Point {
    const q: Point = if (is_swapped) .{ .x = p.y, .y = p.x } else p;
    return .{ .x = q.x * sign_x, .y = q.y * sign_y };
}

fn locate(graph: *const Graph, targets: [3]Point, id: u16) !Point {
    const pos = try positions(graph);
    const p1 = pos[1] orelse return error.MissingLight;
    const p2 = pos[2] orelse return error.MissingLight;
    const p3 = pos[3] orelse return error.MissingLight;
    const p_id = pos[id] orelse return error.MissingLight;

    for ([_]bool{ false, true }) |is_swapped| {
        for ([_]i32{ 1, -1 }) |sign_x| {
            for ([_]i32{ 1, -1 }) |sign_y| {
                const offset = targets[0].sub(orient(p1, is_swapped, sign_x, sign_y));
                const is_match = orient(p2, is_swapped, sign_x, sign_y).add(offset).eql(targets[1]) and
                    orient(p3, is_swapped, sign_x, sign_y).add(offset).eql(targets[2]);
                if (is_match) {
                    return orient(p_id, is_swapped, sign_x, sign_y).add(offset);
                }
            }
        }
    }
    return error.NoOrientation;
}

pub fn solve(io: Io, gpa: Allocator) !void {
    const input = try std.Io.Dir.cwd().readFileAlloc(io, "src/Day6/input.txt", gpa, Io.Limit.unlimited);
    defer gpa.free(input);
    const graph = try Graph.parseGraph(input);
    std.debug.print("part 1: {d}\n", .{ try findMiddle(&graph) });
    const targets = [3]Point{
        .{ .x = 47, .y = 30 },
        .{ .x = 29, .y = 59 },
        .{ .x = 56, .y = 35 },
    };
    const p = try locate(&graph, targets, 2026);
    std.debug.print("part 2: {d},{d}\n", .{ p.x, p.y });
}

const example =
    \\7-8
    \\6-9,8
    \\1-4,6
    \\5-7,6,2
    \\9-2,4
    \\3-1
    \\8-3
;

test "addNeighbor: fifth neighbour is an error, not a crash" {
    var light: Light = .{};
    try light.addNeighbor(1);
    try light.addNeighbor(2);
    try light.addNeighbor(3);
    try light.addNeighbor(4);
    try std.testing.expectError(error.TooManyNeighbors, light.addNeighbor(5));
    try std.testing.expectEqual(4, light.count);
}
test "connect: adds both directions" {
    var graph: Graph = .{};
    try graph.connect(1, 2);
    try std.testing.expectEqual(1, graph.lights[1].count);
    try std.testing.expectEqual(1, graph.lights[2].count);
    try std.testing.expectEqual(2, graph.lights[1].neighbours[0]);
    try std.testing.expectEqual(1, graph.lights[2].neighbours[0]);
}
test "parse example: neighbour counts" {
    const graph = try Graph.parseGraph(example);
    try std.testing.expectEqual(4, graph.lights[6].count); // middle
    try std.testing.expectEqual(3, graph.lights[9].count); // edge
    try std.testing.expectEqual(2, graph.lights[4].count); // corner
}
test "parse example: line 3-1 lists one, but 3 has two neighbours" {
    const graph = try Graph.parseGraph(example);
    try std.testing.expectEqual(2, graph.lights[3].count);
}
test "parse example: id not in the input has no neighbours" {
    const graph = try Graph.parseGraph(example);
    try std.testing.expectEqual(0, graph.lights[10].count);
}
test "parse: five neighbours is an error" {
    try std.testing.expectError(error.TooManyNeighbors, Graph.parseGraph("1-2,3,4,5,6"));
}
test "parse: line without a dash is an error" {
    try std.testing.expectError(error.MissingDash, Graph.parseGraph("12"));
}
test "parse: id too large is an error" {
    try std.testing.expectError(error.IdTooLarge, Graph.parseGraph("5000-1"));
}

fn expectMiddle(expected: u16, input: []const u8) !void {
    const graph = try Graph.parseGraph(input);
    try std.testing.expectEqual(expected, try findMiddle(&graph));
}

test "findMiddle: example" {
    try expectMiddle(6, example);
}
test "findMiddle: 5x5, needs two rings peeled" {
    try expectMiddle(13,
        \\1-2,6
        \\2-3,7
        \\3-4,8
        \\4-5,9
        \\5-10
        \\6-7,11
        \\7-8,12
        \\8-9,13
        \\9-10,14
        \\10-15
        \\11-12,16
        \\12-13,17
        \\13-14,18
        \\14-15,19
        \\15-20
        \\16-17,21
        \\17-18,22
        \\18-19,23
        \\19-20,24
        \\20-25
        \\21-22
        \\22-23
        \\23-24
        \\24-25
    );
}
test "findMiddle: 2x2 has no single middle" {
    const graph = try Graph.parseGraph(
        \\1-2,3
        \\4-2,3
    );
    try std.testing.expectError(error.NoUniqueMiddle, findMiddle(&graph));
}

test "positions: connected lights are 1 apart" {
    const graph = try Graph.parseGraph(example);
    const pos = try positions(&graph);
    for (graph.lights, 0..) |light, id| {
        for (light.neighbours[0..light.count]) |n| {
            const d = pos[id].?.sub(pos[n].?);
            try std.testing.expectEqual(1, @abs(d.x) + @abs(d.y));
        }
    }
}
test "positions: middle is at (1, 1)" {
    const graph = try Graph.parseGraph(example);
    const pos = try positions(&graph);
    try std.testing.expectEqual(Point{ .x = 1, .y = 1 }, pos[6].?);
}
test "locate: puzzle example puts 7 at 12,22" {
    const graph = try Graph.parseGraph(example);
    const targets = [3]Point{
        .{ .x = 11, .y = 20 },
        .{ .x = 10, .y = 22 },
        .{ .x = 12, .y = 20 },
    };
    try std.testing.expectEqual(Point{ .x = 12, .y = 22 }, try locate(&graph, targets, 7));
}
test "locate: impossible targets" {
    const graph = try Graph.parseGraph(example);
    const targets = [3]Point{
        .{ .x = 0, .y = 0 },
        .{ .x = 0, .y = 0 },
        .{ .x = 0, .y = 0 },
    };
    try std.testing.expectError(error.NoOrientation, locate(&graph, targets, 7));
}
