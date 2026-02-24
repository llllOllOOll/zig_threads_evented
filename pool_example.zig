const std = @import("std");

fn work(id: usize) void {
    std.debug.print("Worker {d} executando\n", .{id});
}

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    const allocator = gpa.allocator();

    var threaded = std.Io.Threaded.init(allocator, .{
        .async_limit = std.Io.Limit.limited(4),
    });
    const io = threaded.io();
    defer threaded.deinit();

    var group = std.Io.Group.init;

    group.async(io, work, .{1});
    group.async(io, work, .{2});
    group.async(io, work, .{3});

    try group.await(io);
}
