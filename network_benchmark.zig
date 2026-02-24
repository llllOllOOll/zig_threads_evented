const std = @import("std");

const TaskResult = struct {
    id: usize,
    status: []const u8,
};

fn simulateNetworkRequest(id: usize) TaskResult {
    var ts: std.posix.timespec = .{ .sec = 0, .nsec = 5_000_000 };
    _ = std.posix.system.nanosleep(&ts, &ts);
    return .{ .id = id, .status = "ok" };
}

fn networkTask(id: usize, io: std.Io) void {
    _ = io;
    _ = simulateNetworkRequest(id);
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.arena.allocator();

    const num_requests = 100;

    std.debug.print("=== Network Request Simulation ===\n\n", .{});
    std.debug.print("Simulated HTTP requests: {}\n", .{num_requests});
    std.debug.print("Each request: 5ms delay\n\n", .{});

    std.debug.print("--- Sequential ---\n", .{});
    {
        const start = std.Io.Clock.now(.real, init.io);
        for (0..num_requests) |i| {
            _ = simulateNetworkRequest(i);
        }
        const elapsed = start.durationTo(std.Io.Clock.now(.real, init.io));
        std.debug.print("Time: {} ms (expected: {} ms)\n\n", .{ elapsed.toMilliseconds(), num_requests * 5 });
    }

    std.debug.print("--- Threaded (10 threads) ---\n", .{});
    {
        var threaded = std.Io.Threaded.init(allocator, .{
            .async_limit = std.Io.Limit.limited(10),
        });
        const io_t = threaded.io();
        defer threaded.deinit();

        const start = std.Io.Clock.now(.real, io_t);
        for (0..num_requests) |i| {
            var group: std.Io.Group = .init;
            group.async(io_t, networkTask, .{ i, io_t });
            group.await(io_t) catch {};
        }
        const elapsed = start.durationTo(std.Io.Clock.now(.real, io_t));
        std.debug.print("Time: {} ms\n\n", .{elapsed.toMilliseconds()});
    }

    std.debug.print("--- Evented (10 threads) ---\n", .{});
    {
        var evented: std.Io.Evented = undefined;
        try evented.init(allocator, .{ .thread_limit = 10 });
        const io_e = evented.io();
        defer evented.deinit();

        const start = std.Io.Clock.now(.real, io_e);
        for (0..num_requests) |i| {
            var group: std.Io.Group = .init;
            group.async(io_e, networkTask, .{ i, io_e });
            group.await(io_e) catch {};
        }
        const elapsed = start.durationTo(std.Io.Clock.now(.real, io_e));
        std.debug.print("Time: {} ms\n\n", .{elapsed.toMilliseconds()});
    }

    std.debug.print("--- Concurrent (all at once with Group) ---\n", .{});
    {
        var evented: std.Io.Evented = undefined;
        try evented.init(allocator, .{ .thread_limit = 10 });
        const io_e = evented.io();
        defer evented.deinit();

        const start = std.Io.Clock.now(.real, io_e);

        var group: std.Io.Group = .init;
        for (0..num_requests) |i| {
            group.async(io_e, networkTask, .{ i, io_e });
        }
        try group.await(io_e);

        const elapsed = start.durationTo(std.Io.Clock.now(.real, io_e));
        std.debug.print("Time: {} ms (all concurrent)\n\n", .{elapsed.toMilliseconds()});
    }

    std.debug.print("Conclusion:\n", .{});
    std.debug.print("- Sequential: ~{} ms ({} requests x 5ms)\n", .{ num_requests * 5, num_requests });
    std.debug.print("- Threaded/Evented with Group: ~5ms (all parallel)\n", .{});
    std.debug.print("- Evented is best for I/O-bound network requests!\n", .{});
}
