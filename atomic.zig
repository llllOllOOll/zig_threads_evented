const std = @import("std");

const AtomicBool = std.atomic.Value(bool);

fn worker(done: *AtomicBool) void {
    std.debug.print("Thread trabalhando...\n", .{});

    var ts: std.posix.timespec = .{ .sec = 2, .nsec = 0 };
    _ = std.posix.system.nanosleep(&ts, &ts);

    std.debug.print("Thread terminou!\n", .{});
    done.store(true, .seq_cst);
}

pub fn main() !void {
    var done = AtomicBool.init(false);

    const t = try std.Thread.spawn(.{}, worker, .{&done});
    _ = t; // sem join

    while (!done.load(.seq_cst)) {
        var ts: std.posix.timespec = .{ .sec = 0, .nsec = 100_000_000 };
        _ = std.posix.system.nanosleep(&ts, &ts);
    }

    std.debug.print("Main encerrando.\n", .{});
}
