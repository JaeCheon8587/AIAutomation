using BenchmarkDotNet.Configs;
using BenchmarkDotNet.Exporters.Json;
using BenchmarkDotNet.Exporters.Csv;
using BenchmarkDotNet.Running;

var config = DefaultConfig.Instance
    .AddExporter(JsonExporter.Full)
    .AddExporter(CsvExporter.Default);

BenchmarkSwitcher
    .FromAssembly(typeof(Program).Assembly)
    .Run(args, config);
