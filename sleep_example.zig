const std = @import("std");

pub fn main(init: std.process.Init) !void {
    const io = init.io;

    std.debug.print("=== Testing Sleep and Delay ===\n\n", .{});

    // ========================================
    // 1. Io.sleep() with Duration and clock
    // ========================================
    std.debug.print("1. Io.sleep() - 500ms\n", .{});
    const start1 = std.Io.Clock.now(.real, io);
    try std.Io.sleep(io, std.Io.Duration.fromMilliseconds(500), .real);
    const elapsed1 = start1.durationTo(std.Io.Clock.now(.real, io));
    std.debug.print("   Elapsed: {} ms\n\n", .{elapsed1.toMilliseconds()});

    // ========================================
    // 2. POSIX nanosleep
    // ========================================
    std.debug.print("2. POSIX nanosleep - 200ms\n", .{});
    var timespec: std.posix.timespec = .{ .sec = 0, .nsec = 200_000_000 };
    const start2 = std.Io.Clock.now(.real, io);
    _ = std.posix.system.nanosleep(&timespec, &timespec);
    const elapsed2 = start2.durationTo(std.Io.Clock.now(.real, io));
    std.debug.print("   Elapsed: {} ms\n\n", .{elapsed2.toMilliseconds()});

    // ========================================
    // 3. Sleep with seconds
    // ========================================
    std.debug.print("3. Io.sleep() with 1 second\n", .{});
    const start3 = std.Io.Clock.now(.real, io);
    try std.Io.sleep(io, std.Io.Duration.fromSeconds(1), .real);
    const elapsed3 = start3.durationTo(std.Io.Clock.now(.real, io));
    std.debug.print("   Elapsed: {} ms\n\n", .{elapsed3.toMilliseconds()});

    // ========================================
    // 4. Clock.Timestamp.wait() - wait until specific time
    // ========================================
    std.debug.print("4. Clock.Timestamp.wait() - wait 300ms\n", .{});
    const now = std.Io.Clock.now(.real, io);
    const wait_duration = std.Io.Duration.fromMilliseconds(300);
    const target = now.addDuration(wait_duration);
    const clock_ts = target.withClock(.real);

    const start4 = std.Io.Clock.now(.real, io);
    try clock_ts.wait(io);
    const elapsed4 = start4.durationTo(std.Io.Clock.now(.real, io));
    std.debug.print("   Elapsed: {} ms\n\n", .{elapsed4.toMilliseconds()});

    std.debug.print("=== All tests completed! ===\n", .{});
}
