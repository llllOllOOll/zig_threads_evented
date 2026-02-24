const std = @import("std");

const AtomicBool = std.atomic.Value(bool);

fn cat(done: *AtomicBool) void {
    std.debug.print("🐱 Vigiando a janela...\n", .{});
    done.store(true, .seq_cst);
}

pub fn main() !void {
    var done = AtomicBool.init(false);

    const t = try std.Thread.spawn(.{}, cat, .{&done});
    _ = t;

    while (!done.load(.seq_cst)) {} // espera sinal

    std.debug.print("🧍 Gato terminou!\n", .{});
}
