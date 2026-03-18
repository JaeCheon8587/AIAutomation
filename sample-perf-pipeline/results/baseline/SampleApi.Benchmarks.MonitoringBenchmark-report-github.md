```

BenchmarkDotNet v0.13.12, Windows 11 (10.0.26200.8037)
AMD Ryzen 5 5600, 1 CPU, 12 logical and 6 physical cores
.NET SDK 9.0.308
  [Host]     : .NET 6.0.36 (6.0.3624.51421), X64 RyuJIT AVX2
  DefaultJob : .NET 6.0.36 (6.0.3624.51421), X64 RyuJIT AVX2


```
| Method               | DeviceCount | Mean         | Error      | StdDev     | Ratio    | RatioSD | Gen0   | Gen1   | Allocated | Alloc Ratio |
|--------------------- |------------ |-------------:|-----------:|-----------:|---------:|--------:|-------:|-------:|----------:|------------:|
| **GetStatus_Fast**       | **100**         |     **11.52 ns** |   **0.218 ns** |   **0.194 ns** |     **1.00** |    **0.00** |      **-** |      **-** |         **-** |          **NA** |
| GetStatus_Slow       | 100         |    322.93 ns |   5.253 ns |   4.387 ns |    28.03 |    0.68 |      - |      - |         - |          NA |
| AggregateStatus_Fast | 100         |  1,889.92 ns |  25.331 ns |  19.777 ns |   164.21 |    3.88 | 0.0191 |      - |     328 B |          NA |
| AggregateStatus_Slow | 100         |  2,503.85 ns |  49.930 ns |  49.038 ns |   217.96 |    6.12 | 0.2251 |      - |    3784 B |          NA |
|                      |             |              |            |            |          |         |        |        |           |             |
| **GetStatus_Fast**       | **1000**        |     **11.58 ns** |   **0.181 ns** |   **0.169 ns** |     **1.00** |    **0.00** |      **-** |      **-** |         **-** |          **NA** |
| GetStatus_Slow       | 1000        |  3,033.21 ns |  41.349 ns |  34.529 ns |   262.05 |    5.62 |      - |      - |         - |          NA |
| AggregateStatus_Fast | 1000        | 19,976.08 ns | 381.301 ns | 391.568 ns | 1,724.24 |   48.58 |      - |      - |     328 B |          NA |
| AggregateStatus_Slow | 1000        | 21,888.57 ns | 318.583 ns | 266.031 ns | 1,890.83 |   31.01 | 1.3123 | 0.0610 |   22272 B |          NA |
