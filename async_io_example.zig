const std = @import("std");

fn computeSum(iterations: u32) u64 {
    var sum: u64 = 0;
    for (0..iterations) |i| sum += i;
    return sum;
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;

    std.debug.print("=== Async Operations with std.Io ===\n\n", .{});

    // ========================================
    // 1. ASYNC computation with Io.async()
    // ========================================
    std.debug.print("1. Io.async() - concurrent computation\n", .{});

    const start = std.Io.Clock.now(.real, io);

    // Launch multiple async computations
    var future1 = io.async(computeSum, .{100_000});
    var future2 = io.async(computeSum, .{100_000});
    var future3 = io.async(computeSum, .{100_000});

    // Wait for all to complete
    const r1 = future1.await(io);
    const r2 = future2.await(io);
    const r3 = future3.await(io);

    const elapsed = start.durationTo(std.Io.Clock.now(.real, io));
    std.debug.print("   Results: {} + {} + {} = {} in {} ms\n\n", .{ r1, r2, r3, r1 + r2 + r3, elapsed.toMilliseconds() });

    // ========================================
    // 2. SEQUENTIAL vs CONCURRENT comparison
    // ========================================
    std.debug.print("2. Sequential vs Concurrent\n", .{});

    // Sequential
    const start_seq = std.Io.Clock.now(.real, io);
    _ = computeSum(50_000);
    _ = computeSum(50_000);
    _ = computeSum(50_000);
    const seq_elapsed = start_seq.durationTo(std.Io.Clock.now(.real, io));

    // Concurrent
    const start_con = std.Io.Clock.now(.real, io);
    var f1 = io.async(computeSum, .{50_000});
    var f2 = io.async(computeSum, .{50_000});
    var f3 = io.async(computeSum, .{50_000});
    _ = f1.await(io);
    _ = f2.await(io);
    _ = f3.await(io);
    const con_elapsed = start_con.durationTo(std.Io.Clock.now(.real, io));

    std.debug.print("   Sequential: {} ms\n", .{seq_elapsed.toMilliseconds()});
    std.debug.print("   Concurrent: {} ms\n\n", .{con_elapsed.toMilliseconds()});

    // ========================================
    // 3. ASYNC file operations (simulated)
    // ========================================
    std.debug.print("3. Async file operations\n", .{});

    const filename = "async_test.txt";
    const file = try std.Io.Dir.cwd().createFile(io, filename, .{});
    defer file.close(io);
    defer std.Io.Dir.cwd().deleteFile(io, filename) catch {};

    const start3 = std.Io.Clock.now(.real, io);

    // Write synchronously (std.Io file ops are sync by default)
    try file.writeStreamingAll(io, "Line 1\n");
    try file.writeStreamingAll(io, "Line 2\n");
    try file.writeStreamingAll(io, "Line 3\n");

    const elapsed3 = start3.durationTo(std.Io.Clock.now(.real, io));
    std.debug.print("   3 file writes in {} ms\n\n", .{elapsed3.toMilliseconds()});

    // ========================================
    // 4. File read
    // ========================================
    std.debug.print("4. File read\n", .{});

    const content = try std.Io.Dir.cwd().readFileAlloc(io, filename, init.arena.allocator(), .limited(1024));
    defer init.arena.allocator().free(content);

    std.debug.print("   Content: {s}", .{content});

    std.debug.print("\n=== All operations completed! ===\n", .{});
}
