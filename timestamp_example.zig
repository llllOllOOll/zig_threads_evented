const std = @import("std");

pub fn main(init: std.process.Init) !void {
    const clock = std.Io.Clock;

    const inicio = clock.now(.real, init.io);

    // Simula trabalho
    var sum: u64 = 0;
    for (0..1_000_000) |i| {
        sum += i;
    }

    const fim = clock.now(.real, init.io);

    const duracao = inicio.durationTo(fim);

    std.debug.print("Soma: {}\n", .{sum});
    std.debug.print("Tempo de execucao: {} ms\n", .{duracao.toMilliseconds()});
    std.debug.print("Tempo de execucao: {} ns\n", .{duracao.toNanoseconds()});
}
