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