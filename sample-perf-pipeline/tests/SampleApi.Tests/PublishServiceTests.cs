using FluentAssertions;
using SampleApi.Services;

namespace SampleApi.Tests;

public class PublishServiceTests
{
    private readonly PublishService _service = new();

    private readonly AlertMessage _testMessage = new()
    {
        AlertId = "ALERT-001",
        DeviceId = "DEV-042",
        Priority = "High",
        Message = "Temperature exceeded",
        Timestamp = new DateTime(2024, 6, 15, 12, 0, 0, DateTimeKind.Utc),
        Tags = new() { ["zone"] = "A1" }
    };

    [Fact]
    public void SerializeMessage_FastAndSlow_ReturnSameBytes()
    {
        var fast = _service.SerializeMessageFast(_testMessage);
        var slow = _service.SerializeMessageSlow(_testMessage);

        fast.Should().Equal(slow, "Fast와 Slow 직렬화 결과가 동일해야 합니다");
    }

    [Fact]
    public void BatchSerialize_FastAndSlow_ReturnSameResults()
    {
        var messages = Enumerable.Range(0, 10).Select(i => new AlertMessage
        {
            AlertId = $"ALERT-{i:D3}",
            DeviceId = $"DEV-{i:D3}",
            Priority = i % 2 == 0 ? "High" : "Normal",
            Message = $"Message {i}",
            Timestamp = DateTime.UtcNow,
        }).ToList();

        var fast = _service.BatchSerializeFast(messages);
        var slow = _service.BatchSerializeSlow(messages);

        fast.Should().HaveCount(slow.Count);
        for (int i = 0; i < fast.Count; i++)
        {
            fast[i].Should().Equal(slow[i], $"배치 항목[{i}] 직렬화 결과 불일치");
        }
    }

    [Fact]
    public void FilterByPriority_FastAndSlow_ReturnSameResults()
    {
        var messages = new List<AlertMessage>
        {
            new() { AlertId = "1", Priority = "Critical" },
            new() { AlertId = "2", Priority = "High" },
            new() { AlertId = "3", Priority = "Normal" },
            new() { AlertId = "4", Priority = "Low" },
            new() { AlertId = "5", Priority = "Critical" },
        };

        var allowedSet = new HashSet<string> { "Critical", "High" };
        var allowedArray = new[] { "Critical", "High" };

        var fast = _service.FilterByPriorityFast(messages, allowedSet);
        var slow = _service.FilterByPrioritySlow(messages, allowedArray);

        fast.Should().HaveCount(3);
        fast.Select(m => m.AlertId).Should().Equal(slow.Select(m => m.AlertId),
            "Fast와 Slow 필터링 결과가 동일해야 합니다");
    }

    [Fact]
    public void FilterByPriority_NoMatch_ReturnEmpty()
    {
        var messages = new List<AlertMessage>
        {
            new() { AlertId = "1", Priority = "Low" },
        };

        var fast = _service.FilterByPriorityFast(messages, new HashSet<string> { "Critical" });
        var slow = _service.FilterByPrioritySlow(messages, new[] { "Critical" });

        fast.Should().BeEmpty();
        slow.Should().BeEmpty();
    }
}
