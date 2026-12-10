const std = @import("std");

const dirs = [_][2]isize{
    .{ 0, 1 },
    .{ 0, -1 },
    .{ 1, 0 },
    .{ -1, 0 },
};

// Use distance of the form where it takes in dimension number of robots.
fn RadixBFS(allocator: std.mem.Allocator, region: [][]u8) !u32 {
    std.debug.print("RadixBSF on Region: \nTrying: ", .{});
    const h = region.len - 2;
    const w = region[0].len - 2;
    // Store Local and Flat Maps for each robot
    var local_maps: std.ArrayList(std.AutoHashMap(usize, usize)) = .empty;
    var flat_maps: std.ArrayList(std.AutoHashMap(usize, usize)) = .empty;
    // Radix base for each robot
    var radix_bases: std.ArrayList(usize) = .empty;
    var robot_starts: std.ArrayList(usize) = .empty;
    defer {
        for (local_maps.items) |*m| m.deinit();
        for (flat_maps.items) |*m| m.deinit();
        local_maps.deinit(allocator);
        flat_maps.deinit(allocator);
        radix_bases.deinit(allocator);
        robot_starts.deinit(allocator);
    }

    // Flood fill each robot
    for (region[1], 0..) |cell, i| {
        if (cell != '@') continue;
        // Create Local and Flat Maps
        const start_flat = i - 1;
        // Local Map: Arbitrary flood index -> Flat Index
        var local_map = std.AutoHashMap(usize, usize).init(allocator);
        // Flat Map: Flat Index -> Flood Index
        var flat_map = std.AutoHashMap(usize, usize).init(allocator);
        var q: std.ArrayList(usize) = .empty;
        defer q.deinit(allocator);

        try local_map.put(0, start_flat);
        try flat_map.put(start_flat, 0);
        try q.append(allocator, start_flat);
        // BFS Flood Fill
        var head: usize = 0;
        while (head < q.items.len) : (head += 1) {
            const flat = q.items[head];
            const row = flat / w;
            const col = flat % w;
            for (dirs) |d| {
                const neigh_row = @as(isize, @intCast(row)) + d[0];
                const neigh_col = @as(isize, @intCast(col)) + d[1];
                if (neigh_row < 0 or neigh_row >= @as(isize, @intCast(h)) or neigh_col < 0 or neigh_col >= @as(isize, @intCast(w)))
                    continue;
                if (region[@intCast(neigh_row + 1)][@intCast(neigh_col + 1)] == '#')
                    continue;
                const neigh_flat = @as(usize, @intCast(neigh_row)) * w + @as(usize, @intCast(neigh_col));
                if (flat_map.contains(neigh_flat)) continue;
                const local_idx = local_map.count();
                try local_map.put(local_idx, neigh_flat);
                try flat_map.put(neigh_flat, local_idx);
                try q.append(allocator, neigh_flat);
            }
        }

        try local_maps.append(allocator, local_map);
        try flat_maps.append(allocator, flat_map);
        try radix_bases.append(allocator, flat_map.count());
        try robot_starts.append(allocator, start_flat);
    }

    // Radix Bases and Weights
    const bases = radix_bases.items;
    const weights = try allocator.alloc(usize, bases.len);
    defer allocator.free(weights);

    // weights[i] = product of radix bases[0..i]; weights[0] == 1
    var m: usize = 1;
    for (bases, 0..) |b, i| {
        weights[i] = m;
        m *= b;
    }

    // Mixed Radix Number -> Distance
    var dist = std.AutoHashMap(usize, usize).init(allocator);
    defer dist.deinit();
    // Queue also stores the mixed radix number
    var que: std.ArrayList(usize) = .empty;
    defer que.deinit(allocator);

    // Construct Start Flat -> Flood -> Radix
    var start: usize = 0;
    for (robot_starts.items, 0..) |robot_flat, rob_idx| {
        start += flat_maps.items[rob_idx].get(robot_flat).? * weights[rob_idx];
    }
    try dist.put(start, 0);
    try que.append(allocator, start);

    // Start BFS
    var head: usize = 0;
    const digits = try allocator.alloc(usize, bases.len); // Radix Digits
    defer allocator.free(digits);
    var prev_dist: usize = 0;
    while (head < que.items.len) : (head += 1) {
        const cur_radix = que.items[head];
        const cur_dist = dist.get(cur_radix).?;
        // Decode Radix -> Local
        var k = cur_radix;
        for (bases, 0..) |b, i| {
            digits[i] = k % b;
            k /= b;
        }
        // Since it's unweighted BFS we check goal in loop.
        var all_home = true;
        for (digits, 0..) |local, rob_idx| {
            const flat = local_maps.items[rob_idx].get(local).?;
            if (region[flat / w + 1][flat % w + 1] != 'S') {
                all_home = false;
                break;
            }
        }
        if (all_home) {
            std.debug.print("All home: cur_dist={}\n", .{cur_dist});
            return @intCast(cur_dist);
        } else {
            if (cur_dist != prev_dist) {
                prev_dist = cur_dist;
                std.debug.print("{}\t", .{cur_dist});
            }
        }

        // Find neighboring possible positions for all robots
        for (dirs) |dir| {
            var nxt_radix = cur_radix;
            for (digits, 0..) |local, rob_idx| {
                const flat = local_maps.items[rob_idx].get(local).?;
                const row = flat / w;
                const col = flat % w;
                const neigh_row = @as(isize, @intCast(row)) + dir[0];
                const neigh_col = @as(isize, @intCast(col)) + dir[1];
                if (neigh_row < 0 or neigh_row >= @as(isize, @intCast(h)) or neigh_col < 0 or neigh_col >= @as(isize, @intCast(w))) continue;
                if (region[@intCast(neigh_row + 1)][@intCast(neigh_col + 1)] == '#') continue;
                // Convert back Row & Col -> Flat -> Local -> Radix
                const neigh_flat: usize = @as(usize, @intCast(neigh_row)) * w + @as(usize, @intCast(neigh_col));
                const neigh_local = flat_maps.items[rob_idx].get(neigh_flat) orelse continue;
                // Replace digit for rob_idx with neigh_local
                nxt_radix -= local * weights[rob_idx];
                nxt_radix += neigh_local * weights[rob_idx];
            }
            // Unweighted BFS
            if (dist.contains(nxt_radix)) continue;
            try dist.put(nxt_radix, cur_dist + 1);
            try que.append(allocator, nxt_radix);
        }
    }
    unreachable;
}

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

    // std.debug.print("Region: \n", .{});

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
        // std.debug.print("Found shelter at ({}, {})\n", .{ h, i });
        const end = (h - 1) * w + i - 1;
        // std.debug.print("Cost: {}\n", .{dist[end]});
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

pub fn part2(allocator: std.mem.Allocator, input: []const u8) !u64 {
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
    // Super Interesting
    // We find all possible positions each robot can go to,
    // that becomes the mixed radix base of that robot.
    // We also create maps from flat (row * width + col) -> local [0..radix_base]
    // Where local is just arbitrary based on all possible positions the robot can go to.
    // Now we can use the mixed radix base to represent all robot's position.
    for (regions) |region| {
        total_cost *= @intCast(try RadixBFS(allocator, region));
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
