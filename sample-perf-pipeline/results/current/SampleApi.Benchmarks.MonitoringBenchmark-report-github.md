```

BenchmarkDotNet v0.13.12, Windows 11 (10.0.26200.8037)
AMD Ryzen 5 5600, 1 CPU, 12 logical and 6 physical cores
.NET SDK 9.0.308
  [Host]     : .NET 6.0.36 (6.0.3624.51421), X64 RyuJIT AVX2
  DefaultJob : .NET 6.0.36 (6.0.3624.51421), X64 RyuJIT AVX2


```
| Method               | DeviceCount | Mean         | Error      | StdDev     | Ratio    | RatioSD | Gen0   | Gen1   | Allocated | Alloc Ratio |
|--------------------- |------------ |-------------:|-----------:|-----------:|---------:|--------:|-------:|-------:|----------:|------------:|
| **GetStatus_Fast**       | **100**         |     **11.67 ns** |   **0.161 ns** |   **0.150 ns** |     **1.00** |    **0.00** |      **-** |      **-** |         **-** |          **NA** |
| GetStatus_Slow       | 100         |    325.37 ns |   1.815 ns |   1.515 ns |    27.83 |    0.41 |      - |      - |         - |          NA |
| AggregateStatus_Fast | 100         |  1,918.11 ns |  19.361 ns |  18.111 ns |   164.42 |    2.20 | 0.0191 |      - |     328 B |          NA |
| AggregateStatus_Slow | 100         |  2,545.51 ns |  22.175 ns |  20.743 ns |   218.21 |    3.33 | 0.2251 |      - |    3784 B |          NA |
|                      |             |              |            |            |          |         |        |        |           |             |
| **GetStatus_Fast**       | **1000**        |     **11.71 ns** |   **0.058 ns** |   **0.049 ns** |     **1.00** |    **0.00** |      **-** |      **-** |         **-** |          **NA** |
| GetStatus_Slow       | 1000        |  3,099.49 ns |  33.356 ns |  31.201 ns |   264.26 |    3.22 |      - |      - |         - |          NA |
| AggregateStatus_Fast | 1000        | 20,128.76 ns | 249.528 ns | 233.408 ns | 1,717.72 |   23.46 |      - |      - |     328 B |          NA |
| AggregateStatus_Slow | 1000        | 22,669.12 ns | 433.892 ns | 464.260 ns | 1,939.08 |   44.85 | 1.3123 | 0.0610 |   22272 B |          NA |
