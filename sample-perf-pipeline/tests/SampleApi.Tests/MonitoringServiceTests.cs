using FluentAssertions;
using SampleApi.Services;

namespace SampleApi.Tests;

public class MonitoringServiceTests
{
    private readonly MonitoringService _service = new();

    private readonly Dictionary<string, string> _dictDevices = new()
    {
        ["DEV-001"] = "Online",
        ["DEV-002"] = "Offline",
        ["DEV-003"] = "Warning",
    };

    private readonly List<KeyValuePair<string, string>> _listDevices;

    public MonitoringServiceTests()
    {
        _listDevices = _dictDevices.ToList();
    }

    [Theory]
    [InlineData("DEV-001", "Online")]
    [InlineData("DEV-002", "Offline")]
    [InlineData("DEV-003", "Warning")]
    [InlineData("DEV-999", "Unknown")]
    public void GetDeviceStatus_FastAndSlow_ReturnSameResult(string deviceId, string expected)
    {
        var fast = _service.GetDeviceStatusFast(_dictDevices, deviceId);
        var slow = _service.GetDeviceStatusSlow(_listDevices, deviceId);

        fast.Should().Be(expected);
        slow.Should().Be(expected);
        fast.Should().Be(slow, "Fast와 Slow는 동일한 결과를 반환해야 합니다");
    }

    [Fact]
    public void AggregateStatus_FastAndSlow_ReturnSameResult()
    {
        var statuses = new[] { "Online", "Offline", "Online", "Warning", "Online", "Offline" };

        var fast = _service.AggregateStatusFast(statuses);
        var slow = _service.AggregateStatusSlow(statuses);

        fast.Should().BeEquivalentTo(slow, "Fast와 Slow의 집계 결과가 동일해야 합니다");
        fast["Online"].Should().Be(3);
        fast["Offline"].Should().Be(2);
        fast["Warning"].Should().Be(1);
    }

    [Fact]
    public void AggregateStatus_EmptyArray_ReturnEmpty()
    {
        var statuses = Array.Empty<string>();

        var fast = _service.AggregateStatusFast(statuses);
        var slow = _service.AggregateStatusSlow(statuses);

        fast.Should().BeEmpty();
        slow.Should().BeEmpty();
    }
}
