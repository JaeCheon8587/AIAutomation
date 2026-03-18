```

BenchmarkDotNet v0.13.12, Windows 11 (10.0.26200.8037)
AMD Ryzen 5 5600, 1 CPU, 12 logical and 6 physical cores
.NET SDK 9.0.308
  [Host]     : .NET 6.0.36 (6.0.3624.51421), X64 RyuJIT AVX2
  DefaultJob : .NET 6.0.36 (6.0.3624.51421), X64 RyuJIT AVX2


```
| Method               | DeviceCount | Mean         | Error      | StdDev     | Ratio    | RatioSD | Gen0   | Gen1   | Allocated | Alloc Ratio |
|--------------------- |------------ |-------------:|-----------:|-----------:|---------:|--------:|-------:|-------:|----------:|------------:|
| **GetStatus_Fast**       | **100**         |     **11.61 ns** |   **0.262 ns** |   **0.245 ns** |     **1.00** |    **0.00** |      **-** |      **-** |         **-** |          **NA** |
| GetStatus_Slow       | 100         |    320.40 ns |   2.766 ns |   2.452 ns |    27.57 |    0.69 |      - |      - |         - |          NA |
| AggregateStatus_Fast | 100         |  1,929.54 ns |  24.042 ns |  21.312 ns |   165.99 |    3.55 | 0.0191 |      - |     328 B |          NA |
| AggregateStatus_Slow | 100         |  2,567.87 ns |  51.172 ns |  66.538 ns |   221.37 |    9.33 | 0.2251 |      - |    3784 B |          NA |
|                      |             |              |            |            |          |         |        |        |           |             |
| **GetStatus_Fast**       | **1000**        |     **11.73 ns** |   **0.272 ns** |   **0.254 ns** |     **1.00** |    **0.00** |      **-** |      **-** |         **-** |          **NA** |
| GetStatus_Slow       | 1000        |  3,258.43 ns |  64.484 ns |  83.848 ns |   279.30 |    7.83 |      - |      - |         - |          NA |
| AggregateStatus_Fast | 1000        | 20,826.83 ns | 409.293 ns | 502.648 ns | 1,790.93 |   62.01 |      - |      - |     328 B |          NA |
| AggregateStatus_Slow | 1000        | 23,419.86 ns | 453.707 ns | 424.398 ns | 1,998.35 |   64.51 | 1.3123 | 0.0610 |   22272 B |          NA |
