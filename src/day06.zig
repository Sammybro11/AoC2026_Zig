const std = @import("std");

const Node = struct {
    edges: usize = 0,
    neighbours: [4]usize = .{ 0, 0, 0, 0},
    visited: bool = false,
    x: ?u32 = null,
    y: ?u32 = null,
};

fn addEdge(a: usize, b: usize, nodes: []Node) !void {
    if (nodes[a].edges == 4 or nodes[b].edges == 4) {
        std.debug.print("Error on nodes {}, {}\n", .{a, b});
        return error.EdgeOverflow;
    }
    nodes[a].neighbours[nodes[a].edges] = b;
    nodes[b].neighbours[nodes[b].edges] = a;
    nodes[a].edges += 1;
    nodes[b].edges += 1;
}

fn parseNodes(input: []const u8) ![2027]Node {
    var nodes: [2027]Node = @splat(Node{}); // 2026 node in input.

    var lines = std.mem.tokenizeAny(u8, input, "\n");
    while (lines.next()) |line| {
        // std.debug.print("{s}", .{line});
        const sep = std.mem.indexOf(u8, line, "-") orelse continue;
        const from = try std.fmt.parseInt(usize, line[0..sep], 10);
        var edges = std.mem.tokenizeAny(u8, line[sep+1..], ",");
        while (edges.next()) |val| {
            const to = try std.fmt.parseInt(usize, val, 10);
            // std.debug.print("Edge {} {}\n", .{from, to});
            try addEdge(to, from, &nodes);
        }
    }
    return nodes;
}

pub fn part1(allocator: std.mem.Allocator, input: []const u8) !u32 {
    var nodes = try parseNodes(input);
    // Main idea is now I have this whole arroy and I can build the grid just from this.
    // or even just find the middle by just iteratively marking the neighbours from each corner.
    var nxt: std.ArrayList(usize) = .empty;
    defer nxt.deinit(allocator);
    var cur: std.ArrayList(usize) = .empty;
    defer cur.deinit(allocator);
    for (nodes[1..], 1..) |node, idx| {
        if (node.edges == 2) {
            nodes[idx].visited = true;
            try cur.append(allocator, idx);
        }
    }
    while (true) {
        nxt.clearRetainingCapacity();
        // std.debug.print("{any}\n", .{cur.items});
        for (cur.items) |idx| {
            for (nodes[idx].neighbours[0..nodes[idx].edges]) |n_idx| {
                if (!nodes[n_idx].visited) {
                    nodes[n_idx].visited = true;
                    try nxt.append(allocator, n_idx);
                }
            }
        }
        if (nxt.items.len == 0) return error.NoMiddle;
        if (nxt.items.len == 1) return @intCast(nxt.items[0]);
        std.mem.swap(std.ArrayList(usize), &cur, &nxt);
    }
    unreachable;
}

fn buildAxis(
    allocator: std.mem.Allocator,
    nodes: []const Node,
    origin: usize,
    first: usize,
    axis: *std.ArrayList(usize),
) !void {
    try axis.append(allocator, origin);

    var prev = origin;
    var current = first;

    while (true) {
        try axis.append(allocator, current);

        // The next degree-2 node is the corner at the end of this side.
        if (nodes[current].edges == 2) break;

        var next: ?usize = null;
        for (nodes[current].neighbours[0..nodes[current].edges]) |n| {
            if (n == prev) continue;
            // Skip the interior neighbour (degree 4) and stay on the border.
            if (nodes[n].edges == 3 or nodes[n].edges == 2) {
                next = n;
                break;
            }
        }

        const n = next orelse break;
        prev = current;
        current = n;
    }
}

fn fillCoordinate(
    allocator: std.mem.Allocator,
    nodes: []Node,
    axis: []const usize,
    set_y: bool,
) !void {
    var queue: std.ArrayList(usize) = .empty;
    defer queue.deinit(allocator);

    for (0..nodes.len) |i| {
        nodes[i].visited = false;
    }

    for (axis) |idx| {
        nodes[idx].visited = true;
        if (set_y) {
            nodes[idx].y = 0;
        } else {
            nodes[idx].x = 0;
        }
        try queue.append(allocator, idx);
    }

    var head: usize = 0;
    while (head < queue.items.len) : (head += 1) {
        const idx = queue.items[head];
        const dist = if (set_y) nodes[idx].y.? else nodes[idx].x.?;

        for (nodes[idx].neighbours[0..nodes[idx].edges]) |n_idx| {
            if (nodes[n_idx].visited) continue;

            nodes[n_idx].visited = true;
            if (set_y) {
                nodes[n_idx].y = dist + 1;
            } else {
                nodes[n_idx].x = dist + 1;
            }
            try queue.append(allocator, n_idx);
        }
    }
}

pub fn part2(allocator: std.mem.Allocator, input: []const u8) ![2]i32 {
    var nodes = try parseNodes(input);

    var origin: ?usize = null;
    for (1..nodes.len) |i| {
        if (nodes[i].edges == 2) {
            origin = i;
            break;
        }
    }
    const start = origin orelse return error.NoCorner;

    var axis_x: std.ArrayList(usize) = .empty;
    defer axis_x.deinit(allocator);
    var axis_y: std.ArrayList(usize) = .empty;
    defer axis_y.deinit(allocator);

    try buildAxis(allocator, &nodes, start, nodes[start].neighbours[0], &axis_x);
    try buildAxis(allocator, &nodes, start, nodes[start].neighbours[1], &axis_y);

    try fillCoordinate(allocator, &nodes, axis_x.items, true);
    try fillCoordinate(allocator, &nodes, axis_y.items, false);

    for (1..4) |i| {
        std.debug.print("{}: {},{}\n", .{i, nodes[i].x.?, nodes[i].y.?});
    }
    std.debug.print("{}: {},{}\n", .{2026, nodes[2026].x.?, nodes[2026].y.?});
    
    // Hardcoded 90 degrees. I WAS MAKING AN AFFINE TRANSFORM SOLVER BTW.
    const g1x: i32 = @intCast(nodes[1].x.?);
    const g1y: i32 = @intCast(nodes[1].y.?);
    const gx: i32 = @intCast(nodes[2026].x.?);
    const gy: i32 = @intCast(nodes[2026].y.?);

    return .{
        47 - (gy - g1y),
        30 + (gx - g1x),
    };
}


test "Part 1 sample" {
    const input =
        \\7-8
        \\6-9,8
        \\1-4,6
        \\5-7,6,2
        \\9-2,4
        \\3-1
        \\8-3
    ;
    try std.testing.expectEqual(@as(u32, 6), try part1(std.testing.allocator, input));
}
