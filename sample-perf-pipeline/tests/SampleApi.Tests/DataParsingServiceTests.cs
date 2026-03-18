using System.Text.Json;
using FluentAssertions;
using SampleApi.Services;

namespace SampleApi.Tests;

public class DataParsingServiceTests
{
    private readonly DataParsingService _service = new();

    private readonly List<SensorReading> _sampleReadings = new()
    {
        new() { SensorId = "S-001", Value = 23.5, Timestamp = new DateTime(2024, 1, 1, 10, 0, 0, DateTimeKind.Utc) },
        new() { SensorId = "S-002", Value = 67.8, Timestamp = new DateTime(2024, 1, 1, 10, 1, 0, DateTimeKind.Utc) },
        new() { SensorId = "S-003", Value = 99.1, Timestamp = new DateTime(2024, 1, 1, 10, 2, 0, DateTimeKind.Utc) },
    };

    private string SampleJson => JsonSerializer.Serialize(_sampleReadings);

    [Fact]
    public void ParseSensorData_FastAndSlow_ReturnSameResult()
    {
        var fast = _service.ParseSensorDataFast(SampleJson);
        var slow = _service.ParseSensorDataSlow(SampleJson);

        fast.Should().HaveCount(slow.Count);

        for (int i = 0; i < fast.Count; i++)
        {
            fast[i].SensorId.Should().Be(slow[i].SensorId, $"SensorId[{i}] 불일치");
            fast[i].Value.Should().Be(slow[i].Value, $"Value[{i}] 불일치");
            fast[i].Timestamp.Should().Be(slow[i].Timestamp, $"Timestamp[{i}] 불일치");
        }
    }

    [Fact]
    public void ParseSensorData_CorrectValues()
    {
        var result = _service.ParseSensorDataFast(SampleJson);

        result.Should().HaveCount(3);
        result[0].SensorId.Should().Be("S-001");
        result[0].Value.Should().Be(23.5);
        result[2].Value.Should().Be(99.1);
    }

    [Fact]
    public void ConvertToCsv_FastAndSlow_ReturnSameContent()
    {
        var fast = _service.ConvertToCsvFast(_sampleReadings);
        var slow = _service.ConvertToCsvSlow(_sampleReadings);

        // 줄 단위로 비교 (줄바꿈 차이 무시)
        var fastLines = fast.Split('\n', StringSplitOptions.RemoveEmptyEntries).Select(l => l.TrimEnd('\r')).ToArray();
        var slowLines = slow.Split('\n', StringSplitOptions.RemoveEmptyEntries).Select(l => l.TrimEnd('\r')).ToArray();

        fastLines.Should().HaveCount(slowLines.Length);
        for (int i = 0; i < fastLines.Length; i++)
        {
            fastLines[i].Should().Be(slowLines[i], $"CSV 라인[{i}] 불일치");
        }
    }

    [Fact]
    public void ConvertToCsv_HasCorrectHeader()
    {
        var csv = _service.ConvertToCsvFast(_sampleReadings);
        csv.Should().StartWith("SensorId,Value,Timestamp");
    }
}
