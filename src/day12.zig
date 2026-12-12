const std = @import("std");

const Direction = enum {
    left,
    top,
    right,
    bottom,
};

const Room = struct {
    id: u8,
    recursionlayout: [][]u8, // Ids of rooms.
    mundanelayout: [][]u8,
    recursiondist: std.ArrayList([4][4]?u64),
};

fn printRoomData(room: Room) void {
    std.debug.print("Room: {u}\n", .{room.id});
    for (room.recursiondist.items, 0..) |level, i| {
        std.debug.print("Level: {d}\n", .{i});
        for (level) |dist| {
            std.debug.print("{any}\n", .{dist});
        }
        std.debug.print("\n", .{});
    }
}

fn freeGrid(allocator: std.mem.Allocator, grid: [][]u8) void {
    for (grid) |row| allocator.free(row);
    allocator.free(grid);
}

fn readGrid(allocator: std.mem.Allocator, lines: []const []const u8, idx: *usize) ![][]u8 {
    var rows: std.ArrayList([]u8) = .empty;
    errdefer {
        for (rows.items) |row| allocator.free(row);
        rows.deinit(allocator);
    }

    const room_len = lines[idx.*].len;
    // std.debug.print("Room len: {}\n", .{room_len});
    var room_idx: usize = 0;
    while (room_idx < room_len) : (idx.* += 1) {
        const line = lines[idx.*];
        const row = try allocator.dupe(u8, line);
        errdefer allocator.free(row);
        try rows.append(allocator, row);
        room_idx += 1;
    }
    return rows.toOwnedSlice(allocator);
}

fn parseRooms(allocator: std.mem.Allocator, input: []const u8) ![]Room {
    var lines: std.ArrayList([]const u8) = .empty;
    defer lines.deinit(allocator);
    var it = std.mem.splitScalar(u8, input, '\n');
    while (it.next()) |raw| {
        try lines.append(allocator, raw);
    }

    var rooms: std.ArrayList(Room) = .empty;
    errdefer {
        for (rooms.items) |room| {
            freeGrid(allocator, room.recursionlayout);
            freeGrid(allocator, room.mundanelayout);
        }
        rooms.deinit(allocator);
    }

    var idx: usize = 0;
    while (idx < lines.items.len) {
        var line = lines.items[idx];
        const id = line[line.len - 3];
        idx += 2;

        line = lines.items[idx];
        const recursion = try readGrid(allocator, lines.items, &idx);
        errdefer freeGrid(allocator, recursion);
        idx += 1;

        line = lines.items[idx];
        const mundane = try readGrid(allocator, lines.items, &idx);
        errdefer freeGrid(allocator, mundane);
        idx += 2;

        try rooms.append(allocator, .{
            .id = id,
            .recursionlayout = recursion,
            .mundanelayout = mundane,
            .recursiondist = .empty,
        });
    }

    return rooms.toOwnedSlice(allocator);
}

fn bfsMundane(allocator: std.mem.Allocator, layout: [][]u8, start: Direction, end: Direction) !?u64 {
    const size = layout.len;
    const dist = try allocator.alloc(u64, size * size);
    defer allocator.free(dist);
    @memset(dist, std.math.maxInt(u64));
    var queue: std.ArrayList(usize) = .empty;
    defer queue.deinit(allocator);

    const flat = switch (start) {
        .left => (size / 2) * size, // Middle Left
        .top => size / 2, // Middle Top
        .right => size / 2 * size + size - 1, // Middle Right
        .bottom => (size - 1) * size + size / 2, // Middle Bottom
    };
    dist[flat] = 0;
    try queue.append(allocator, flat);

    var head: usize = 0;
    while (head < queue.items.len) : (head += 1) {
        const cur = queue.items[head];
        const r = cur / size;
        const c = cur % size;
        const nd = dist[cur] +% 1;

        const dirs = [_][2]isize{ .{ -1, 0 }, .{ 1, 0 }, .{ 0, -1 }, .{ 0, 1 } };
        for (dirs) |d| {
            const nr = @as(isize, @intCast(r)) + d[0];
            const nc = @as(isize, @intCast(c)) + d[1];
            if (nr < 0 or nc < 0) continue;
            const ur: usize = @intCast(nr);
            const uc: usize = @intCast(nc);
            if (ur >= size or uc >= size) continue;
            if (layout[ur][uc] == '#') continue;
            const nflat = ur * size + uc;
            if (dist[nflat] != std.math.maxInt(u64)) continue;
            dist[nflat] = nd;
            try queue.append(allocator, nflat);
        }
    }

    var path_dist: ?u64 = switch (end) {
        .left => dist[(size / 2) * size],
        .top => dist[size / 2],
        .right => dist[(size / 2) * size + size - 1],
        .bottom => dist[(size - 1) * size + size / 2],
    };
    if (path_dist == std.math.maxInt(u64)) path_dist = null;
    return path_dist;
}

fn mundaneDist(allocator: std.mem.Allocator, layout: [][]u8) ![4][4]?u64 {
    const lr = try bfsMundane(allocator, layout, .left, .right); // Left  -> Right
    const tb = try bfsMundane(allocator, layout, .top, .bottom); // Top   -> Bottom
    const rt = try bfsMundane(allocator, layout, .right, .top); // Right -> Top
    const br = try bfsMundane(allocator, layout, .bottom, .right); // Bottom-> Right
    const lt = try bfsMundane(allocator, layout, .left, .top); // Left  -> Top
    const bl = try bfsMundane(allocator, layout, .bottom, .left); // Bottom-> Left
    return [4][4]?u64{
        .{ 0, lt, lr, bl }, // Left -> Left, Top, Right, Bottom
        .{ lt, 0, rt, tb },
        .{ lr, rt, 0, br },
        .{ bl, tb, br, 0 },
    };
}

const Node = struct { col: usize, row: usize, door: Direction };

fn recursionDijkstra(allocator: std.mem.Allocator, rooms: []Room, room: Room, nodes: []Node, recur_level: u8, size: usize, start: usize, end: usize) !?u64 {
    const dist = try allocator.alloc(?u64, nodes.len);
    defer allocator.free(dist);
    const visited = try allocator.alloc(bool, nodes.len);
    defer allocator.free(visited);
    @memset(visited, false);
    @memset(dist, null);
    dist[start] = 0;

    for (0..nodes.len) |_| {
        var unvis: ?usize = null;
        var best: u64 = std.math.maxInt(u64);
        for (0..nodes.len) |i| {
            if (!visited[i]) {
                if (dist[i] != null and dist[i].? < best) {
                    best = dist[i] orelse 0;
                    unvis = i;
                }
            }
        }

        const curr = unvis orelse break; // Nothing reachable left
        visited[curr] = true;
        if (curr == end) return dist[end];
        const curr_dist = dist[curr].?;

        const room_across: ?Node = switch (nodes[curr].door) {
            .left => if (nodes[curr].col <= 0) null else Node{
                .col = nodes[curr].col - 1,
                .row = nodes[curr].row,
                .door = .right,
            },
            .right => if (nodes[curr].col + 1 >= size) null else Node{
                .col = nodes[curr].col + 1,
                .row = nodes[curr].row,
                .door = .left,
            },
            .top => if (nodes[curr].row <= 0) null else Node{
                .col = nodes[curr].col,
                .row = nodes[curr].row - 1,
                .door = .bottom,
            },
            .bottom => if (nodes[curr].row + 1 >= size) null else Node{
                .col = nodes[curr].col,
                .row = nodes[curr].row + 1,
                .door = .top,
            },
        };

        if (room_across) |across_node| {
            const across_door: usize = @backingInt(across_node.door);
            const across = (across_node.row * size + across_node.col) * 4 + across_door;

            if (dist[across] == null or curr_dist + 1 < dist[across].?) {
                dist[across] = curr_dist + 1;
            }
        }

        const subroom_id = room.recursionlayout[nodes[curr].row][nodes[curr].col];
        const weights = blk: {
            for (rooms) |subroom| {
                if (subroom.id == subroom_id) {
                    break :blk subroom.recursiondist.items[recur_level - 1];
                }
            }
            unreachable;
        };
        const current_door: usize = @backingInt(nodes[curr].door);
        for (0..4) |other_door| {
            if (other_door == current_door) continue;
            const next = (nodes[curr].row * size + nodes[curr].col) * 4 + other_door;
            const weight = weights[current_door][other_door] orelse continue;
            if (dist[next] == null or dist[next].? > curr_dist + weight) {
                dist[next] = curr_dist + weight;
            }
        }
    }
    return dist[end];
}

fn recursionDist(allocator: std.mem.Allocator, rooms: []Room, room: Room, recur_level: u8) ![4][4]?u64 {
    // We use each room's recur_level - 1 data as "weights"
    // for finding this recursion level data of the room
    const size = room.recursionlayout.len;
    const nodes = try allocator.alloc(Node, size * size * 4);
    defer allocator.free(nodes);
    for (0..size) |row| {
        for (0..size) |col| {
            const node_left = Node{ .col = col, .row = row, .door = .left };
            const node_top = Node{ .col = col, .row = row, .door = .top };
            const node_right = Node{ .col = col, .row = row, .door = .right };
            const node_bottom = Node{ .col = col, .row = row, .door = .bottom };
            nodes[(row * size + col) * 4 + 0] = node_left;
            nodes[(row * size + col) * 4 + 1] = node_top;
            nodes[(row * size + col) * 4 + 2] = node_right;
            nodes[(row * size + col) * 4 + 3] = node_bottom;
        }
    }
    const lr = try recursionDijkstra(allocator, rooms, room, nodes, recur_level, size, ((size / 2) * size) * 4 + 0, ((size / 2) * size + size - 1) * 4 + 2);
    const tb = try recursionDijkstra(allocator, rooms, room, nodes, recur_level, size, (size / 2) * 4 + 1, ((size - 1) * size + size / 2) * 4 + 3);
    const rt = try recursionDijkstra(allocator, rooms, room, nodes, recur_level, size, ((size / 2) * size + size - 1) * 4 + 2, (size / 2) * 4 + 1);
    const br = try recursionDijkstra(allocator, rooms, room, nodes, recur_level, size, ((size - 1) * size + size / 2) * 4 + 3, ((size / 2) * size + size - 1) * 4 + 2);
    const lt = try recursionDijkstra(allocator, rooms, room, nodes, recur_level, size, ((size / 2) * size) * 4 + 0, (size / 2) * 4 + 1);
    const bl = try recursionDijkstra(allocator, rooms, room, nodes, recur_level, size, ((size - 1) * size + size / 2) * 4 + 3, ((size / 2) * size) * 4 + 0);
    return [4][4]?u64{
        .{ 0, lt, lr, bl }, // Left -> Left, Top, Right, Bottom
        .{ lt, 0, rt, tb },
        .{ lr, rt, 0, br },
        .{ bl, tb, br, 0 },
    };
}

pub fn part1(allocator: std.mem.Allocator, input: []const u8) !u64 {
    const rooms = try parseRooms(allocator, input);
    defer {
        for (rooms) |*room| {
            freeGrid(allocator, room.recursionlayout);
            freeGrid(allocator, room.mundanelayout);
            room.recursiondist.deinit(allocator);
        }
        allocator.free(rooms);
    }
    // for (rooms) |room| {
    //     std.debug.print("Room {c}:\n{any}\n{any}\n", .{ room.id, room.recursionlayout, room.mundanelayout });
    // }
    for (rooms) |*room| {
        try room.recursiondist.append(allocator, try mundaneDist(allocator, room.*.mundanelayout));
    }
    const depth = 9;
    for (1..depth + 1) |recur_level| {
        for (rooms) |*room| {
            try room.recursiondist.append(allocator, try recursionDist(allocator, rooms, room.*, @intCast(recur_level)));
        }
    }
    for (rooms) |room| {
        printRoomData(room);
    }
    for (rooms) |room| {
        if (room.id == 'T') {
            return room.recursiondist.items[depth][0][2].?;
        }
    }
    unreachable;
}

pub fn part2(allocator: std.mem.Allocator, input: []const u8) !u32 {
    _ = allocator;
    std.debug.print("Part 1: Input is {s}\n", .{input});
    return 0;
}

test "Part 1" {
    const allocator = std.testing.allocator;
    const input =
        \\Room "T":
        \\
        \\92tt9
        \\2929t
        \\TTt2T
        \\ttt29
        \\99t9t
        \\
        \\##.##
        \\##..#
        \\..#..
        \\#...#
        \\##.##
        \\
        \\
        \\Room "t":
        \\
        \\t9tt9
        \\9t2tt
        \\t9t9t
        \\tt22t
        \\9tt29
        \\
        \\##.##
        \\##..#
        \\..#..
        \\#..##
        \\##.##
        \\
        \\
        \\Room "9":
        \\
        \\92229
        \\ttt9t
        \\t2ttt
        \\t9t29
        \\9tt9t
        \\
        \\##.##
        \\###.#
        \\..#..
        \\#.###
        \\##.##
        \\
        \\
        \\Room "2":
        \\
        \\92299
        \\222t2
        \\222t2
        \\9t222
        \\29229
        \\
        \\##.##
        \\#..##
        \\..#..
        \\##..#
        \\##.##
    ;
    try std.testing.expectEqual(@as(u64, 19472200), try part1(allocator, input));
}

test "Part 2" {
    const allocator = std.testing.allocator;
    try std.testing.expectEqual(@as(u32, 0), try part2(allocator, ""));
}
