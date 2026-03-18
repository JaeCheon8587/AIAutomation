using BenchmarkDotNet.Attributes;
using SampleApi.Services;

namespace SampleApi.Benchmarks;

/// <summary>
/// MonitoringService 벤치마크
/// Dictionary O(1) vs List O(n) 조회 성능 비교
/// </summary>
[MemoryDiagnoser]
public class MonitoringBenchmark
{
    private MonitoringService _service = null!;
    private Dictionary<string, string> _dictDevices = null!;
    private List<KeyValuePair<string, string>> _listDevices = null!;
    private string _targetDeviceId = null!;
    private string[] _statuses = null!;

    [Params(100, 1000)]
    public int DeviceCount { get; set; }

    [GlobalSetup]
    public void Setup()
    {
        _service = new MonitoringService();

        var statusValues = new[] { "Online", "Offline", "Warning", "Error" };
        var rng = new Random(42);

        _dictDevices = new Dictionary<string, string>(DeviceCount);
        _listDevices = new List<KeyValuePair<string, string>>(DeviceCount);
        _statuses = new string[DeviceCount];

        for (int i = 0; i < DeviceCount; i++)
        {
            var id = $"DEV-{i:D5}";
            var status = statusValues[rng.Next(statusValues.Length)];
            _dictDevices[id] = status;
            _listDevices.Add(new KeyValuePair<string, string>(id, status));
            _statuses[i] = status;
        }

        // 마지막 장비를 조회 대상으로 → 느린 버전의 worst case
        _targetDeviceId = $"DEV-{DeviceCount - 1:D5}";
    }

    [Benchmark(Baseline = true)]
    public string GetStatus_Fast() => _service.GetDeviceStatusFast(_dictDevices, _targetDeviceId);

    [Benchmark]
    public string GetStatus_Slow() => _service.GetDeviceStatusSlow(_listDevices, _targetDeviceId);

    [Benchmark]
    public Dictionary<string, int> AggregateStatus_Fast() => _service.AggregateStatusFast(_statuses);

    [Benchmark]
    public Dictionary<string, int> AggregateStatus_Slow() => _service.AggregateStatusSlow(_statuses);
}
