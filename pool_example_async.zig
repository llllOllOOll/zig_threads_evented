const std = @import("std");

fn work(id: usize) void {
    std.debug.print("Worker {d} executando\n", .{id});
}

pub fn main(init: std.process.Init) !void {
    // var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    // const allocator = gpa.allocator();
    // _ = init;

    var evented: std.Io.Evented = undefined;
    try evented.init(init.gpa, .{
        .thread_limit = 4,
    });
    defer evented.deinit();
    const io = evented.io();

    var group = std.Io.Group.init;

    group.async(io, work, .{1});
    group.async(io, work, .{2});
    group.async(io, work, .{3});

    try group.await(io);
}
