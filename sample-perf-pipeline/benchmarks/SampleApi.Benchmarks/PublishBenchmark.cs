using BenchmarkDotNet.Attributes;
using SampleApi.Services;

namespace SampleApi.Benchmarks;

/// <summary>
/// PublishService 벤치마크
/// 효율적 직렬화 vs 비효율적 직렬화 성능 비교
/// </summary>
[MemoryDiagnoser]
public class PublishBenchmark
{
    private PublishService _service = null!;
    private AlertMessage _singleMessage = null!;
    private List<AlertMessage> _batchMessages = null!;
    private HashSet<string> _allowedPrioritiesSet = null!;
    private string[] _allowedPrioritiesArray = null!;

    [Params(100, 1000)]
    public int BatchSize { get; set; }

    [GlobalSetup]
    public void Setup()
    {
        _service = new PublishService();

        var priorities = new[] { "Critical", "High", "Normal", "Low" };
        var rng = new Random(42);

        _singleMessage = new AlertMessage
        {
            AlertId = "ALERT-00001",
            DeviceId = "DEV-00042",
            Priority = "High",
            Message = "Temperature exceeded threshold: 95.2C",
            Timestamp = DateTime.UtcNow,
            Tags = new() { ["zone"] = "A1", ["type"] = "temperature" }
        };

        _batchMessages = new List<AlertMessage>(BatchSize);
        for (int i = 0; i < BatchSize; i++)
        {
            _batchMessages.Add(new AlertMessage
            {
                AlertId = $"ALERT-{i:D5}",
                DeviceId = $"DEV-{rng.Next(1000):D5}",
                Priority = priorities[rng.Next(priorities.Length)],
                Message = $"Alert message #{i}",
                Timestamp = DateTime.UtcNow,
                Tags = new() { ["zone"] = $"Zone-{rng.Next(10)}" }
            });
        }

        _allowedPrioritiesSet = new HashSet<string> { "Critical", "High" };
        _allowedPrioritiesArray = new[] { "Critical", "High" };
    }

    [Benchmark(Baseline = true)]
    public byte[] Serialize_Fast() => _service.SerializeMessageFast(_singleMessage);

    [Benchmark]
    public byte[] Serialize_Slow() => _service.SerializeMessageSlow(_singleMessage);

    [Benchmark]
    public List<byte[]> BatchSerialize_Fast() => _service.BatchSerializeFast(_batchMessages);

    [Benchmark]
    public List<byte[]> BatchSerializeSlow() => _service.BatchSerializeSlow(_batchMessages);

    [Benchmark]
    public List<AlertMessage> Filter_Fast() => _service.FilterByPriorityFast(_batchMessages, _allowedPrioritiesSet);

    [Benchmark]
    public List<AlertMessage> Filter_Slow() => _service.FilterByPrioritySlow(_batchMessages, _allowedPrioritiesArray);
}
