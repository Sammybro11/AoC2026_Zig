const std = @import("std");

fn mapRegions(allocator: std.mem.Allocator, input: []const u8) ![][][]u8 {
    var lines = std.mem.splitScalar(u8, input, '\n');
    var regions: std.ArrayList([][]u8) = .empty;
    errdefer {
        for (regions.items) |region| {
            for (region) |row| {
                allocator.free(row);
            }
            allocator.free(region);
        }
    }
    var region: std.ArrayList([]u8) = .empty;
    defer region.deinit(allocator);

    while (lines.next()) |line| {
        if (line.len == 0) {
            const owned = try region.toOwnedSlice(allocator);
            errdefer for (owned) |row| allocator.free(row);
            errdefer allocator.free(owned);
            try regions.append(allocator, owned);
        } else {
            const row = try allocator.dupe(u8, line);
            errdefer allocator.free(row);
            try region.append(allocator, row);
        }
    }
    if (region.items.len > 0) {
        const owned = try region.toOwnedSlice(allocator);
        errdefer for (owned) |row| allocator.free(row);
        errdefer allocator.free(owned);
        try regions.append(allocator, owned);
    }
    return regions.toOwnedSlice(allocator);
}

// Find the shortest paths to shelter using BFS in region.
fn BFS(allocator: std.mem.Allocator, region: [][]u8) !u32 {
    const h = region.len - 2;
    const w = region[0].len - 2;
    const n = h * w;

    const dist = try allocator.alloc(usize, n);
    defer allocator.free(dist);
    @memset(dist, std.math.maxInt(usize));

    std.debug.print("Region: \n", .{});

    var que: std.ArrayList(usize) = .empty;
    defer que.deinit(allocator);
    // All robots are in row 1
    for (region[1], 0..) |cell, i| {
        if (cell != '@') continue;
        que.clearRetainingCapacity();
        const start = i - 1;
        dist[start] = 0;
        try que.append(allocator, start);

        var head: usize = 0;
        while (head < que.items.len) : (head += 1) {
            const current = que.items[head];
            const row = current / w;
            const col = current % w;
            const neigh_dist = dist[current] + 1;
            if (region[row + 1][col + 1] == '#') continue;
            const dirs = [_][2]isize{
                .{ 0, 1 },
                .{ 0, -1 },
                .{ 1, 0 },
                .{ -1, 0 },
            };
            for (dirs) |dir| {
                const neigh_row = @as(isize, @intCast(row)) + dir[0];
                const neigh_col = @as(isize, @intCast(col)) + dir[1];
                if (neigh_row < 0 or neigh_row >= @as(isize, @intCast(h)) or neigh_col < 0 or neigh_col >= @as(isize, @intCast(w))) continue;
                if (region[@intCast(neigh_row + 1)][@intCast(neigh_col + 1)] == '#') continue;

                const neigh: usize = @as(usize, @intCast(neigh_row)) * w + @as(usize, @intCast(neigh_col));
                if (dist[neigh] <= neigh_dist) continue;
                dist[neigh] = neigh_dist;
                try que.append(allocator, neigh);
            }
        }
    }

    // All shelters are in row -2
    var cost: u32 = 0;
    for (region[h], 0..) |cell, i| {
        if (cell != 'S') continue;
        std.debug.print("Found shelter at ({}, {})\n", .{ h, i });
        const end = (h - 1) * w + i - 1;
        std.debug.print("Cost: {}\n", .{dist[end]});
        cost += @intCast(dist[end]);
    }
    return cost;
}

pub fn part1(allocator: std.mem.Allocator, input: []const u8) !u64 {
    const regions = try mapRegions(allocator, input);
    defer {
        for (regions) |region| {
            for (region) |row| {
                // std.debug.print("{s}\n", .{row});
                allocator.free(row);
            }
            // std.debug.print("Region: \n", .{});
            allocator.free(region);
        }
        allocator.free(regions);
    }
    var total_cost: u64 = 1;
    for (regions) |region| {
        total_cost *= @intCast(try BFS(allocator, region));
    }
    return total_cost;
}

// Use distance of the form where it takes in dimension number of robots.
fn broadBFS(allocator: std.mem.Allocator, region: [][]u8) !u32 {
    const h = region.len - 2;
    const w = region[0].len - 2;
    const n = h * w;

    const dist = try allocator.alloc(usize, );
    defer allocator.free(dist);
    @memset(dist, std.math.maxInt(usize));

    std.debug.print("Region: \n", .{});

    var que: std.ArrayList(usize) = .empty;
    defer que.deinit(allocator);
    // All robots are in row 1
    for (region[1], 0..) |cell, i| {
        if (cell != '@') continue;
        que.clearRetainingCapacity();
        const start = i - 1;
        dist[start] = 0;
        try que.append(allocator, start);

        var head: usize = 0;
        while (head < que.items.len) : (head += 1) {
            const current = que.items[head];
            const row = current / w;
            const col = current % w;
            const neigh_dist = dist[current] + 1;
            if (region[row + 1][col + 1] == '#') continue;
            const dirs = [_][2]isize{
                .{ 0, 1 },
                .{ 0, -1 },
                .{ 1, 0 },
                .{ -1, 0 },
            };
            for (dirs) |dir| {
                const neigh_row = @as(isize, @intCast(row)) + dir[0];
                const neigh_col = @as(isize, @intCast(col)) + dir[1];
                if (neigh_row < 0 or neigh_row >= @as(isize, @intCast(h)) or neigh_col < 0 or neigh_col >= @as(isize, @intCast(w))) continue;
                if (region[@intCast(neigh_row + 1)][@intCast(neigh_col + 1)] == '#') continue;

                const neigh: usize = @as(usize, @intCast(neigh_row)) * w + @as(usize, @intCast(neigh_col));
                if (dist[neigh] <= neigh_dist) continue;
                dist[neigh] = neigh_dist;
                try que.append(allocator, neigh);
            }
        }
}

pub fn part2(allocator: std.mem.Allocator, input: []const u8) !u32 {
    const regions = try mapRegions(allocator, input);
    defer {
        for (regions) |region| {
            for (region) |row| {
                allocator.free(row);
            }
            allocator.free(region);
        }
        allocator.free(regions);
    }
    var total_cost: u64 = 1;
    for (regions) |region| {
        total_cost *= @intCast(try broadBFS(allocator, region));
    }
    return total_cost;
}

test "Examples" {
    const allocator = std.testing.allocator;
    const input =
        \\###################
        \\#@#...#@....#@....#
        \\#.#.#.#.###.#.#####
        \\#...#.#.#.#.#.#...#
        \\#.#####.#.#.#.#.#.#
        \\#....S#...#S#...#S#
        \\###################
        \\
        \\#########################
        \\#@..#.#@....#@..#.#@....#
        \\#.###.#.#####.#.#.#####.#
        \\#.....#.#...#.#.#.#.#...#
        \\#####.#.#.###.###.#.#.###
        \\#....S#....S#....S#....S#
        \\#########################
        \\
        \\#########################
        \\#@..#...#@....#.#@......#
        \\#.#.#.#.#.#####.#.#.#####
        \\#.#...#.#.#.....#.#.....#
        \\#.#######.#.###.#.#####.#
        \\#...#...#.#...#.#.#...#.#
        \\#.#.#.###.###.#.#.###.#.#
        \\#.#....S#.....#S#...#..S#
        \\#########################
    ;
    try std.testing.expectEqual(@as(u64, 48384), try part1(allocator, input));
    try std.testing.expectEqual(@as(u64, 21 * 16 * 34), try part2(allocator, input));
}
