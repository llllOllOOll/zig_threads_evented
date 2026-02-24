# Zig 0.16 - Threaded vs Evented Benchmarks

This directory contains benchmarks comparing `std.Io.Threaded` and `std.Io.Evented` for different types of workloads.

## Files

| File | Description |
|------|-------------|
| `timestamp_example.zig` | Clock/Timestamp basics |
| `sleep_example.zig` | Sleep/delay operations |
| `file_io_example.zig` | File operations |
| `async_io_example.zig` | Async computation |
| `benchmark_io.zig` | Threaded vs Evented (CPU-bound) |
| `io_benchmark.zig` | Simulated I/O |
| `size_benchmark.zig` | File size impact |
| `particle_benchmark.zig` | 1M particles (CPU-bound) |
| `network_benchmark.zig` | Network I/O requests |

## Quick Start

```bash
# Compile and run a benchmark
zig run benchmark_io.zig
zig run particle_benchmark.zig  
zig run network_benchmark.zig
```

## Results Summary

### CPU-Bound (particle_benchmark.zig)
1M particles, 10 iterations:

| Type | Time |
|------|-------|
| Single-threaded | ~43 ms |
| **Threaded (4 threads)** | **~30 ms** (1.4x faster) |
| Evented | ~104 ms (slower!) |

**Conclusion**: For CPU-bound, use **Threaded**.

### I/O-Bound (network_benchmark.zig)
100 simulated requests (5ms each):

| Type | Time |
|------|-------|
| Sequential | 503 ms |
| Threaded | 512 ms |
| Evented | 547 ms |
| **Concurrent (Group)** | **261 ms** |

**Conclusion**: For I/O-bound, use **Evented** with Group for parallelism.

## When to Use Each

| Scenario | Recommended |
|----------|------------|
| Calculations, simulations | **Threaded** |
| Particle processing | **Threaded** |
| Networks (HTTP, WebSockets) | **Evented** |
| Files (read/write) | **Evented** |
| Database queries | **Evented** |
| Thousands of small ops | **Evented** |

## API

### Threaded (for CPU-bound)
```zig
var threaded = std.Io.Threaded.init(allocator, .{
    .async_limit = std.Io.Limit.limited(4), // max threads
});
const io_t = threaded.io();
defer threaded.deinit();

var group: std.Io.Group = .init;
group.async(io_t, myFunction, .{args});
group.await(io_t) catch {};
```

### Evented (for I/O-bound)
```zig
var evented: std.Io.Evented = undefined;
try evented.init(allocator, .{ .thread_limit = 4 });
const io_e = evented.io();
defer evented.deinit();

var group: std.Io.Group = .init;
group.async(io_e, myFunction, .{args});
group.await(io_e) catch {};
```

## Notes

- Evented uses **io_uring** on Linux for async I/O
- Threaded uses thread pool for CPU-bound tasks
- For real I/O (not simulated), the difference is more significant
- Memory: both use the same buffer (shared)

## Reference

See also: `zig-mcp` patterns
- `zig_patterns pattern="threads"` - Threading API
- `zig_patterns pattern="time"` - Timing API  
- `zig_patterns pattern="file_io"` - File I/O API
