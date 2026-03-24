```

BenchmarkDotNet v0.13.12, Windows 11 (10.0.26200.8037)
AMD Ryzen 5 5600, 1 CPU, 12 logical and 6 physical cores
.NET SDK 9.0.308
  [Host]     : .NET 6.0.36 (6.0.3624.51421), X64 RyuJIT AVX2
  DefaultJob : .NET 6.0.36 (6.0.3624.51421), X64 RyuJIT AVX2


```
| Method               | DeviceCount | Mean         | Error      | StdDev     | Ratio    | RatioSD | Gen0   | Gen1   | Allocated | Alloc Ratio |
|--------------------- |------------ |-------------:|-----------:|-----------:|---------:|--------:|-------:|-------:|----------:|------------:|
| **GetStatus_Fast**       | **100**         |     **12.05 ns** |   **0.245 ns** |   **0.192 ns** |     **1.00** |    **0.00** |      **-** |      **-** |         **-** |          **NA** |
| GetStatus_Slow       | 100         |    340.86 ns |   6.456 ns |   6.630 ns |    28.34 |    0.82 |      - |      - |         - |          NA |
| AggregateStatus_Fast | 100         |  1,990.87 ns |  38.850 ns |  51.864 ns |   163.37 |    5.28 | 0.0191 |      - |     328 B |          NA |
| AggregateStatus_Slow | 100         |  2,736.03 ns |  54.480 ns |  70.840 ns |   227.86 |    6.33 | 0.2251 |      - |    3784 B |          NA |
|                      |             |              |            |            |          |         |        |        |           |             |
| **GetStatus_Fast**       | **1000**        |     **12.63 ns** |   **0.294 ns** |   **0.350 ns** |     **1.00** |    **0.00** |      **-** |      **-** |         **-** |          **NA** |
| GetStatus_Slow       | 1000        |  3,225.44 ns |  61.993 ns |  80.608 ns |   256.06 |   10.09 |      - |      - |         - |          NA |
| AggregateStatus_Fast | 1000        | 20,274.51 ns | 394.321 ns | 404.939 ns | 1,613.74 |   50.58 |      - |      - |     328 B |          NA |
| AggregateStatus_Slow | 1000        | 23,978.04 ns | 469.034 ns | 438.735 ns | 1,904.68 |   61.16 | 1.3123 | 0.0610 |   22272 B |          NA |
