const std = @import("std");

pub fn main(init: std.process.Init) !void {
    const io = init.io;
    const allocator = init.arena.allocator();

    std.debug.print("=== File I/O Operations ===\n\n", .{});

    const filename = "test_file.txt";
    const test_content = "Hello, Zig!\nLine 2\nLine 3";

    // ========================================
    // 1. CREATE FILE - write content
    // ========================================
    std.debug.print("1. Creating file: {s}\n", .{filename});
    const file = try std.Io.Dir.cwd().createFile(io, filename, .{});
    defer file.close(io);
    try file.writeStreamingAll(io, test_content);
    std.debug.print("   Created and wrote: {d} bytes\n\n", .{test_content.len});

    // ========================================
    // 2. READ FILE - entire file
    // ========================================
    std.debug.print("2. Reading entire file\n", .{});
    const contents = try std.Io.Dir.cwd().readFileAlloc(io, filename, allocator, .limited(1024 * 1024));
    defer allocator.free(contents);
    std.debug.print("   Content: {s}\n\n", .{contents});

    // ========================================
    // 3. OPEN FILE - read with Reader
    // ========================================
    std.debug.print("3. Reading with Reader (line by line)\n", .{});
    const read_file = try std.Io.Dir.cwd().openFile(io, filename, .{ .mode = .read_only });
    defer read_file.close(io);

    var buffer: [100]u8 = undefined;
    var file_reader = read_file.reader(io, &buffer);
    const reader = &file_reader.interface;

    var line_num: u32 = 1;
    while (reader.takeDelimiterInclusive('\n')) |line| {
        std.debug.print("   Line {d}: {s}", .{ line_num, line });
        line_num += 1;
    } else |err| {
        if (err == error.EndOfStream) {
            std.debug.print("\n", .{});
        }
    }

    // ========================================
    // 4. FILE INFO - stat
    // ========================================
    std.debug.print("4. Getting file info\n", .{});
    const stat = try file.stat(io);
    std.debug.print("   Size: {d} bytes\n", .{stat.size});
    std.debug.print("   Accessed: {d}\n", .{stat.atime.?.nanoseconds});
    std.debug.print("   Modified: {d}\n", .{stat.mtime.nanoseconds});
    std.debug.print("   Changed: {d}\n\n", .{stat.ctime.nanoseconds});

    // ========================================
    // 5. DELETE FILE
    // ========================================
    std.debug.print("5. Deleting file\n", .{});
    try std.Io.Dir.cwd().deleteFile(io, filename);
    std.debug.print("   Deleted: {s}\n\n", .{filename});

    std.debug.print("=== All operations completed! ===\n", .{});
}
