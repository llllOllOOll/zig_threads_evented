const std = @import("std");
const thread = std.Io.Thread;

fn processRequest() void {
    std.debug.print("Thread", .{});
    var timespec: std.posix.timespec = .{ .sec = 3, .nsec = 0 };
    _ = std.posix.system.nanosleep(&timespec, &timespec);
}

pub fn main() !void {
    std.debug.print("before Thread", .{});
    const t = try std.Thread.spawn(.{}, processRequest, .{});
    _ = t;
    // t.join(); // Espera a thread terminar
    std.debug.print("after Thread", .{});
}

const HttpRequest = struct {
    method: []const u8,
    url: []const u8,
    body: ?[]const u8,
};

const HttpResponse = struct {
    method: []const u8,
    url: []const u8,
    body: ?[]const u8,
};
