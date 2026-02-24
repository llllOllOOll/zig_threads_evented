# Zig 0.16 - Threaded vs Evented Benchmarks

Este diretório contém benchmarks comparando `std.Io.Threaded` e `std.Io.Evented` para diferentes tipos de cargas de trabalho.

## Arquivos

| Arquivo | Descrição |
|---------|------------|
| `timestamp_example.zig` | Clock/Timestamp básico |
| `sleep_example.zig` | Sleep/delay operations |
| `file_io_example.zig` | File operations |
| `async_io_example.zig` | Async computation |
| `benchmark_io.zig` | Threaded vs Evented (CPU-bound) |
| `io_benchmark.zig` | I/O simulado |
| `size_benchmark.zig` | Impacto do tamanho de arquivo |
| `particle_benchmark.zig` | 1M partículas (CPU-bound) |
| `network_benchmark.zig` | Network I/O requests |

## Quick Start

```bash
# Compilar e rodar um benchmark
zig run benchmark_io.zig
zig run particle_benchmark.zig  
zig run network_benchmark.zig
```

## Results Summary

### CPU-Bound (particle_benchmark.zig)
1M partículas, 10 iterações:

| Tipo | Tempo |
|------|-------|
| Single-threaded | ~43 ms |
| **Threaded (4 threads)** | **~30 ms** (1.4x faster) |
| Evented | ~104 ms (slower!) |

**Conclusão**: Para CPU-bound, use **Threaded**.

### I/O-Bound (network_benchmark.zig)
100 requests simulados (5ms cada):

| Tipo | Tempo |
|------|-------|
| Sequential | 503 ms |
| Threaded | 512 ms |
| Evented | 547 ms |
| **Concurrent (Group)** | **261 ms** |

**Conclusão**: Para I/O-bound, use **Evented** com Group para paralelismo.

## Quando usar cada um

| Cenário | Recomendado |
|---------|-------------|
| Cálculos, simulações | **Threaded** |
| Processamento de partículas | **Threaded** |
| Redes (HTTP, WebSockets) | **Evented** |
| Arquivos (leitura/escrita) | **Evented** |
| Database queries | **Evented** |
| Milhares de ops pequenas | **Evented** |

## API

### Threaded (para CPU-bound)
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

### Evented (para I/O-bound)
```zig
var evented: std.Io.Evented = undefined;
try evented.init(allocator, .{ .thread_limit = 4 });
const io_e = evented.io();
defer evented.deinit();

var group: std.Io.Group = .init;
group.async(io_e, myFunction, .{args});
group.await(io_e) catch {};
```

## Notas

- Evented usa **io_uring** no Linux para I/O assíncrono
- Threaded usa thread pool para CPU-bound tasks
- Para I/O real (não simulado), a diferença é mais significativa
- Memória: ambos usam o mesmo buffer (compartilhado)

## Referência

Ver também: `zig-mcp` patterns
- `zig_patterns pattern="threads"` - Threading API
- `zig_patterns pattern="time"` - Timing API  
- `zig_patterns pattern="file_io"` - File I/O API
