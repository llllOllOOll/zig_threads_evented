const std = @import("std");

pub fn main(init: std.process.Init) !void {
    const allocator = init.arena.allocator();

    const filename = "bench_file.txt";

    std.debug.print("=== File Size Benchmark ===\n\n", .{});

    const sizes = [_]usize{ 1024, 1024 * 100, 1024 * 1024, 10 * 1024 * 1024 };

    for (sizes) |size| {
        std.debug.print("--- File size: {} bytes ---\n", .{size});

        const data = try allocator.alloc(u8, size);
        defer allocator.free(data);
        @memset(data, 'x');

        // THREADED
        var threaded = std.Io.Threaded.init(allocator, .{
            .async_limit = std.Io.Limit.limited(4),
        });
        const io_t = threaded.io();
        defer threaded.deinit();

        const file_t = try std.Io.Dir.cwd().createFile(io_t, filename, .{});
        defer {
            file_t.close(io_t);
            std.Io.Dir.cwd().deleteFile(io_t, filename) catch {};
        }

        const start_t = std.Io.Clock.now(.real, io_t);
        for (0..10) |_| {
            try file_t.writeStreamingAll(io_t, data);
        }
        const elapsed_t = start_t.durationTo(std.Io.Clock.now(.real, io_t));
        std.debug.print("  Threaded: {} ms\n", .{elapsed_t.toMilliseconds()});

        // EVENTED
        var evented: std.Io.Evented = undefined;
        try evented.init(allocator, .{ .thread_limit = 4 });
        const io_e = evented.io();
        defer evented.deinit();

        const file_e = try std.Io.Dir.cwd().createFile(io_e, filename, .{});
        defer {
            file_e.close(io_e);
            std.Io.Dir.cwd().deleteFile(io_e, filename) catch {};
        }

        const start_e = std.Io.Clock.now(.real, io_e);
        for (0..10) |_| {
            try file_e.writeStreamingAll(io_e, data);
        }
        const elapsed_e = start_e.durationTo(std.Io.Clock.now(.real, io_e));
        std.debug.print("  Evented:  {} ms\n\n", .{elapsed_e.toMilliseconds()});
    }
}
