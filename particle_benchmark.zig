const std = @import("std");

const Particle = struct {
    x: f64,
    y: f64,
    vx: f64,
    vy: f64,
    mass: f64,
};

fn computeAllParticles(particles: []Particle, dt: f64) void {
    for (particles) |*p| {
        p.x += p.vx * dt;
        p.y += p.vy * dt;
        p.vx *= 0.999;
        p.vy *= 0.999;
    }
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.arena.allocator();

    const num_particles = 1_000_000;
    const iterations = 10;
    const dt: f64 = 0.016;

    std.debug.print("=== Particle Simulation Benchmark ===\n\n", .{});
    const particle_size = @sizeOf(Particle);
    const total_bytes = particle_size * num_particles;
    std.debug.print("Particles: {} ({} bytes each, ~{} MB)\n", .{ num_particles, particle_size, total_bytes / (1024 * 1024) });
    std.debug.print("Iterations: {}\n\n", .{iterations});

    const particles = try allocator.alloc(Particle, num_particles);
    defer allocator.free(particles);

    var rng = std.Random.DefaultPrng.init(1234);
    const random = rng.random();
    for (particles) |*p| {
        p.* = .{
            .x = random.float(f64) * 1000,
            .y = random.float(f64) * 1000,
            .vx = (random.float(f64) - 0.5) * 100,
            .vy = (random.float(f64) - 0.5) * 100,
            .mass = random.float(f64) * 10 + 1,
        };
    }

    std.debug.print("--- Single-threaded ---\n", .{});
    {
        const start = std.Io.Clock.now(.real, init.io);
        for (0..iterations) |_| {
            computeAllParticles(particles, dt);
        }
        const elapsed = start.durationTo(std.Io.Clock.now(.real, init.io));
        std.debug.print("Time: {} ms\n", .{elapsed.toMilliseconds()});
    }

    std.debug.print("\n--- Threaded (4 threads) ---\n", .{});
    {
        var threaded = std.Io.Threaded.init(allocator, .{
            .async_limit = std.Io.Limit.limited(4),
        });
        const io_t = threaded.io();
        defer threaded.deinit();

        const particles_per_thread = num_particles / 4;
        const start = std.Io.Clock.now(.real, io_t);

        for (0..iterations) |_| {
            var group: std.Io.Group = .init;
            group.async(io_t, computeAllParticles, .{ particles[0..particles_per_thread], dt });
            group.async(io_t, computeAllParticles, .{ particles[particles_per_thread .. particles_per_thread * 2], dt });
            group.async(io_t, computeAllParticles, .{ particles[particles_per_thread * 2 .. particles_per_thread * 3], dt });
            group.async(io_t, computeAllParticles, .{ particles[particles_per_thread * 3 ..], dt });
            group.await(io_t) catch {};
        }

        const elapsed = start.durationTo(std.Io.Clock.now(.real, io_t));
        std.debug.print("Time: {} ms\n", .{elapsed.toMilliseconds()});
    }

    std.debug.print("\n--- Evented (4 threads) ---\n", .{});
    {
        var evented: std.Io.Evented = undefined;
        try evented.init(allocator, .{ .thread_limit = 4 });
        const io_e = evented.io();
        defer evented.deinit();

        const particles_per_thread = num_particles / 4;
        const start = std.Io.Clock.now(.real, io_e);

        for (0..iterations) |_| {
            var group: std.Io.Group = .init;
            group.async(io_e, computeAllParticles, .{ particles[0..particles_per_thread], dt });
            group.async(io_e, computeAllParticles, .{ particles[particles_per_thread .. particles_per_thread * 2], dt });
            group.async(io_e, computeAllParticles, .{ particles[particles_per_thread * 2 .. particles_per_thread * 3], dt });
            group.async(io_e, computeAllParticles, .{ particles[particles_per_thread * 3 ..], dt });
            group.await(io_e) catch {};
        }

        const elapsed = start.durationTo(std.Io.Clock.now(.real, io_e));
        std.debug.print("Time: {} ms\n", .{elapsed.toMilliseconds()});
    }

    const mem_bytes = @sizeOf(Particle) * num_particles;
    std.debug.print("Particle struct: {} bytes\n", .{@sizeOf(Particle)});
    std.debug.print("Total particles: {} bytes (~{} MB)\n", .{ mem_bytes, mem_bytes / (1024 * 1024) });
    std.debug.print("\nThreaded uses same memory as single-threaded (shares buffer)\n", .{});
    std.debug.print("Evented also uses same memory (shares buffer)\n", .{});
    std.debug.print("\nDifference: Thread overhead only\n", .{});
}
