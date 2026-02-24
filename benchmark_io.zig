const std = @import("std");

fn cpuWork(id: usize) void {
    var sum: u64 = 0;
    for (0..100000) |_| {
        sum += 1;
    }
    std.debug.print("[{d}] CPU work done\n", .{id});
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.arena.allocator();

    std.debug.print("\n=== Benchmark Threaded (Thread Pool) ===\n", .{});
    {
        var threaded = std.Io.Threaded.init(allocator, .{
            .async_limit = std.Io.Limit.limited(4),
        });
        const io_t = threaded.io();
        defer threaded.deinit();

        var group = std.Io.Group.init;
        const start = std.Io.Clock.now(.real, io_t);

        for (0..100) |i| {
            group.async(io_t, cpuWork, .{i});
        }
        try group.await(io_t);
        const elapsed = start.durationTo(std.Io.Clock.now(.real, io_t));

        std.debug.print("Threaded time: {} ms\n", .{elapsed.toMilliseconds()});
    }

    std.debug.print("\n=== Benchmark Evented (io_uring) ===\n", .{});
    {
        var evented: std.Io.Evented = undefined;
        try evented.init(allocator, .{
            .thread_limit = 4,
        });
        const io_e = evented.io();
        defer evented.deinit();

        var group = std.Io.Group.init;
        const start = std.Io.Clock.now(.real, io_e);

        for (0..100) |i| {
            group.async(io_e, cpuWork, .{i});
        }
        try group.await(io_e);
        const elapsed = start.durationTo(std.Io.Clock.now(.real, io_e));

        std.debug.print("Evented time: {} ms\n", .{elapsed.toMilliseconds()});
    }

    std.debug.print("\nNote: For CPU-bound tasks, both use threads.\n", .{});
    std.debug.print("Difference appears with real I/O (network, files).\n", .{});
}
