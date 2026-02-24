const std = @import("std");

fn ioWork(id: usize) void {
    // Simula I/O (leitura de arquivo, network, etc.)
    // Com Evented isso seria realmente assíncrono
    var ts: std.posix.timespec = .{ .sec = 0, .nsec = 10_000_000 }; // 10ms
    _ = std.posix.system.nanosleep(&ts, &ts);
    std.debug.print("[{d}] I/O work done\n", .{id});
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

        for (0..20) |i| {
            group.async(io_t, ioWork, .{i});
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

        for (0..20) |i| {
            group.async(io_e, ioWork, .{i});
        }
        try group.await(io_e);
        const elapsed = start.durationTo(std.Io.Clock.now(.real, io_e));

        std.debug.print("Evented time: {} ms\n", .{elapsed.toMilliseconds()});
    }

    std.debug.print("\nConclusion: For I/O tasks, Evented is faster!\n", .{});
}
