# Threading in Zig: Thread.Pool (0.15) vs Io (0.16)

## Summary of Changes

Zig 0.16 removed `std.Thread.Pool` and introduced `std.Io` as a unified abstraction for I/O and concurrency.

---

## Zig 0.15: Thread.Pool

### API

```zig
const std = @import("std");

fn work(id: usize) void {
    std.debug.print("Worker {d} running\n", .{id});
}

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    const allocator = gpa.allocator();

    var pool: std.Thread.Pool = undefined;
    try pool.init(.{
        .allocator = allocator,
        .n_jobs = 4,
    });
    defer pool.deinit();

    try pool.spawn(work, .{1});
    try pool.spawn(work, .{2});
    try pool.spawn(work, .{3});
}
```

### Characteristics

| Aspect | Description |
|--------|-------------|
| **Model** | Blocking (1:1) |
| **Threading** | Each task = 1 OS thread |
| **Waiting** | `cond.wait()` blocks the thread |
| **Simplicity** | High |

### Implementation (Pool.zig)

- **Queue**: `std.SinglyLinkedList`
- **Sync**: `Mutex` + `Condition`
- **Worker**: Infinite loop with `wait()` when empty

---

## Zig 0.16: Io + Group

### API

```zig
const std = @import("std");

fn work(id: usize) void {
    std.debug.print("Worker {d} running\n", .{id});
}

pub fn main(init: std.process.Init) !void {
    const allocator = init.arena.allocator();

    // Threaded (blocking)
    var threaded = std.Io.Threaded.init(allocator, .{
        .async_limit = std.Io.Limit.limited(4),
    });
    defer threaded.deinit();
    const io_t = threaded.io();

    var group = std.Io.Group.init;
    group.async(io_t, work, .{1});
    group.async(io_t, work, .{2});
    group.async(io_t, work, .{3});
    try group.await(io_t);
}
```

### Io Types

| Implementation | Model | Use Case |
|---------------|-------|----------|
| `Io.Threaded` | Blocking (1:1) | Traditional threads |
| `Io.Evented` | Async (N:1 or N:M) | io_uring, kqueue, GCD |
| `Io.IoUring` | Real Async | Linux async I/O |
| `Io.Kqueue` | Real Async | BSD/macOS |

---

## Comparison

| Aspect | Thread.Pool (0.15) | Io (0.16) |
|--------|---------------------|------------|
| **Abstraction** | Explicit threads | Polymorphic interface |
| **Flexibility** | Blocking only | Blocking or async |
| **Real I/O** | Not supported | io_uring, kqueue |
| **Legacy code** | Incompatible | Compatible with adaptation |

### "Colorblind" Code Example

A function written with Io works with any implementation:

```zig
fn saveData(io: Io, data: []const u8) !void {
    // Works with Threaded, Evented, IoUring...
    const file = try Io.Dir.cwd().createFile(io, "data.txt", .{});
    defer file.close(io);
    try file.writeAll(io, data);
}
```

---

## Important Concepts

### Async vs Concurrency

- **Async**: Operations that can happen out of order
- **Concurrency**: Real simultaneous execution

> "Asynchrony is not concurrency" - Loris Cro

### Threading Models

```
Blocking:    Task1 ──► thread1 ──► core1
             Task2 ──► thread2 ──► core2
             Task3 ──► thread3 ──► core3

Thread Pool: Tasks ──► pool threads ──► cores (N:M)

Async:       Task1 ──►
             Task2 ──► ──► 1 thread + event loop ──► cores
             Task3 ──►
```

---

## When to Use Each

### Thread.Pool (0.15) / Threaded (0.16)
- Simple CPU-bound tasks
- When you need real parallelism
- Code that doesn't do I/O

### Io.Evented / IoUring
- I/O intensive (network, files)
- Many open files/sockets
- When you want to maximize throughput with few threads

---

## Recommended Reading

1. [Zig Devlog 2026](https://ziglang.org/devlog/2026/) - Official announcements
2. [Ziggit Discussion](https://ziggit.dev/t/discussion-about-io-and-zig/14033) - Community discussion
3. [Loris Cro Blog](https://kristoff.it/blog/zig-new-async-io/) - Detailed explanation of the new model

---

## Note about Benchmarks

Benchmarks comparing blocking vs async I/O require:
- Real I/O operations (files, sockets)
- High load (many simultaneous operations)
- The current benchmark needs adjustments to work correctly

For CPU-bound tasks, both models are similar because they use threads.
