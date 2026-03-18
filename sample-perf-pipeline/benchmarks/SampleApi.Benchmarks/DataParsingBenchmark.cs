using System.Text.Json;
using BenchmarkDotNet.Attributes;
using SampleApi.Services;

namespace SampleApi.Benchmarks;

/// <summary>
/// DataParsingService 벤치마크
/// System.Text.Json vs 수동 string 파싱 성능 비교
/// </summary>
[MemoryDiagnoser]
public class DataParsingBenchmark
{
    private DataParsingService _service = null!;
    private string _sensorJson = null!;
    private List<SensorReading> _readings = null!;

    [Params(50, 500)]
    public int RecordCount { get; set; }

    [GlobalSetup]
    public void Setup()
    {
        _service = new DataParsingService();

        var rng = new Random(42);
        var readings = new List<SensorReading>(RecordCount);
        var baseTime = new DateTime(2024, 1, 1, 0, 0, 0, DateTimeKind.Utc);

        for (int i = 0; i < RecordCount; i++)
        {
            readings.Add(new SensorReading
            {
                SensorId = $"SENSOR-{i:D4}",
                Value = Math.Round(rng.NextDouble() * 100, 2),
                Timestamp = baseTime.AddMinutes(i)
            });
        }

        _sensorJson = JsonSerializer.Serialize(readings);
        _readings = readings;
    }

    [Benchmark(Baseline = true)]
    public List<SensorReading> Parse_Fast() => _service.ParseSensorDataFast(_sensorJson);

    [Benchmark]
    public List<SensorReading> Parse_Slow() => _service.ParseSensorDataSlow(_sensorJson);

    [Benchmark]
    public string ToCsv_Fast() => _service.ConvertToCsvFast(_readings);

    [Benchmark]
    public string ToCsv_Slow() => _service.ConvertToCsvSlow(_readings);
}
