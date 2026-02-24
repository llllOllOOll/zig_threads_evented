const std = @import("std");

fn work(id: usize) void {
    std.debug.print("Worker {d} executando\n", .{id});
}

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    const allocator = gpa.allocator();

    const options: std.Thread.Pool.Options = .{
        .allocator = allocator,
        .n_jobs = 4,
    };

    var pool: std.Thread.Pool = undefined;
    try pool.init(options);
    defer pool.deinit();

    try pool.spawn(work, .{1});
    try pool.spawn(work, .{2});
    try pool.spawn(work, .{3});
}
