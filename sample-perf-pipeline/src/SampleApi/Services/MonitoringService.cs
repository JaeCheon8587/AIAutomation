namespace SampleApi.Services;

/// <summary>
/// Master/Loader 모사 — 장비 상태 조회 로직
/// </summary>
public class MonitoringService
{
    /// <summary>
    /// 빠른 버전: Dictionary 기반 O(1) 조회
    /// </summary>
    public string GetDeviceStatusFast(Dictionary<string, string> devices, string deviceId)
    {
        return devices.TryGetValue(deviceId, out var status) ? status : "Unknown";
    }

    /// <summary>
    /// 느린 버전: List 순회 O(n) 조회 — 회귀 시뮬레이션용
    /// </summary>
    public string GetDeviceStatusSlow(List<KeyValuePair<string, string>> devices, string deviceId)
    {
        foreach (var kvp in devices)
        {
            if (kvp.Key == deviceId)
                return kvp.Value;
        }
        return "Unknown";
    }

    /// <summary>
    /// 빠른 버전: Span 기반 상태 집계
    /// </summary>
    public Dictionary<string, int> AggregateStatusFast(string[] statuses)
    {
        var counts = new Dictionary<string, int>(4);
        foreach (var status in statuses.AsSpan())
        {
            if (counts.TryGetValue(status, out var count))
                counts[status] = count + 1;
            else
                counts[status] = 1;
        }
        return counts;
    }

    /// <summary>
    /// 느린 버전: LINQ GroupBy + ToDictionary — 할당 많음
    /// </summary>
    public Dictionary<string, int> AggregateStatusSlow(string[] statuses)
    {
        return statuses
            .GroupBy(s => s)
            .ToDictionary(g => g.Key, g => g.Count());
    }
}
