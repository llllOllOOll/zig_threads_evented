# Threading em Zig: Thread.Pool (0.15) vs Io (0.16)

## Resumo das Mudanças

O Zig 0.16 removeu `std.Thread.Pool` e introduziu `std.Io` como abstração unificada para I/O e concorrência.

---

## Zig 0.15: Thread.Pool

### API

```zig
const std = @import("std");

fn work(id: usize) void {
    std.debug.print("Worker {d} executando\n", .{id});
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

### Características

| Aspecto | Descrição |
|---------|-----------|
| **Modelo** | Blocking (1:1) |
| **Threading** | Cada task = 1 thread OS |
| **Espera** | `cond.wait()` bloqueia a thread |
| **Simplicidade** | Alto |

### Implementação (Pool.zig)

- **Fila**: `std.SinglyLinkedList`
- **Sincronização**: `Mutex` + `Condition`
- **Worker**: Loop infinito com `wait()` quando vazio

---

## Zig 0.16: Io + Group

### API

```zig
const std = @import("std");

fn work(id: usize) void {
    std.debug.print("Worker {d} executando\n", .{id});
}

pub fn main(init: std.process.Init) !void {
    const io = init.io;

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

### Tipos de Io

| Implementação | Modelo | Uso |
|---------------|--------|-----|
| `Io.Threaded` | Blocking (1:1) | Threads tradicionais |
| `Io.Evented` | Async (N:1 ou N:M) | io_uring, kqueue, GCD |
| `Io.IoUring` | Async real | Linux async I/O |
| `Io.Kqueue` | Async real | BSD/macOS |

---

## Comparação

| Aspecto | Thread.Pool (0.15) | Io (0.16) |
|---------|-------------------|------------|
| **Abstração** | Threads explícitas | Interface polymorphic |
| **Flexibilidade** | Apenas blocking | Blocking ou async |
| **I/O real** | Não suporta | io_uring, kqueue |
| **Código legado** | Incompatível | Compatível com adaptação |

### Exemplo de código "colorblind"

Uma função escrita com Io funciona com qualquer implementação:

```zig
fn saveData(io: Io, data: []const u8) !void {
    // Funciona com Threaded, Evented, IoUring...
    const file = try Io.Dir.cwd().createFile(io, "data.txt", .{});
    defer file.close(io);
    try file.writeAll(io, data);
}
```

---

## Conceitos Importantes

### Async vs Concorrência

- **Async**: Operações que podem acontecer fora de ordem
- **Concorrência**: Execução simultânea real

> "Asynchrony is not concurrency" - Loris Cro

### Modelos de Threading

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

## Quando Usar Cada Um

### Thread.Pool (0.15) / Threaded (0.16)
- CPU-bound tasks simples
- Quando você precisa de paralelismo real
- Código que não faz I/O

### Io.Evented / IoUring
- I/O intensivo (network, arquivos)
- Muitos arquivos/sockets abertos
- Quando você quer maximizar throughput com poucos threads

---

## Leituras Recomendadas

1. [Zig Devlog 2026](https://ziglang.org/devlog/2026/) - Announcements oficiais
2. [Ziggit Discussion](https://ziggit.dev/t/discussion-about-io-and-zig/14033) - Discussão da comunidade
3. [Loris Cro Blog](https://kristoff.it/blog/zig-new-async-io/) - Explicação detalhada do novo modelo

---

## Nota sobre Benchmarks

Benchmarks comparando blocking vs async I/O requerem:
- Operações de I/O reais (arquivos, sockets)
- Carga alta (muitas operações simultâneas)
- O benchmark atual precisa de ajustes para funcionar corretamente

Para CPU-bound tasks, ambos os modelos são similares pois usam threads.
