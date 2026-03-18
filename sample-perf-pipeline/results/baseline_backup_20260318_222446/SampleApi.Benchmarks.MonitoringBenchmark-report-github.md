```

BenchmarkDotNet v0.13.12, Windows 11 (10.0.26200.8037)
AMD Ryzen 5 5600, 1 CPU, 12 logical and 6 physical cores
.NET SDK 9.0.308
  [Host]     : .NET 6.0.36 (6.0.3624.51421), X64 RyuJIT AVX2
  DefaultJob : .NET 6.0.36 (6.0.3624.51421), X64 RyuJIT AVX2


```
| Method               | DeviceCount | Mean         | Error      | StdDev     | Ratio    | RatioSD | Gen0   | Gen1   | Allocated | Alloc Ratio |
|--------------------- |------------ |-------------:|-----------:|-----------:|---------:|--------:|-------:|-------:|----------:|------------:|
| **GetStatus_Fast**       | **100**         |     **11.78 ns** |   **0.165 ns** |   **0.154 ns** |     **1.00** |    **0.00** |      **-** |      **-** |         **-** |          **NA** |
| GetStatus_Slow       | 100         |    327.99 ns |   2.387 ns |   2.116 ns |    27.88 |    0.44 |      - |      - |         - |          NA |
| AggregateStatus_Fast | 100         |  1,933.22 ns |  13.843 ns |  12.271 ns |   164.33 |    2.36 | 0.0191 |      - |     328 B |          NA |
| AggregateStatus_Slow | 100         |  2,661.86 ns |  24.894 ns |  20.788 ns |   226.02 |    3.00 | 0.2251 |      - |    3784 B |          NA |
|                      |             |              |            |            |          |         |        |        |           |             |
| **GetStatus_Fast**       | **1000**        |     **11.83 ns** |   **0.159 ns** |   **0.149 ns** |     **1.00** |    **0.00** |      **-** |      **-** |         **-** |          **NA** |
| GetStatus_Slow       | 1000        |  3,090.75 ns |  21.927 ns |  20.511 ns |   261.26 |    4.49 |      - |      - |         - |          NA |
| AggregateStatus_Fast | 1000        | 20,603.36 ns | 408.098 ns | 419.087 ns | 1,745.23 |   47.83 |      - |      - |     328 B |          NA |
| AggregateStatus_Slow | 1000        | 22,400.93 ns | 315.006 ns | 294.657 ns | 1,893.31 |   25.29 | 1.3123 | 0.0610 |   22272 B |          NA |
