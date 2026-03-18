using System.Collections.Concurrent;
using System.Text;
using System.Text.Json;

namespace SampleApi.Services;

/// <summary>
/// PublisherHub 모사 — 메시지 발행 로직
/// </summary>
public class PublishService
{
    /// <summary>
    /// 빠른 버전: 사전 직렬화 + ArrayPool 패턴
    /// </summary>
    public byte[] SerializeMessageFast(AlertMessage message)
    {
        return JsonSerializer.SerializeToUtf8Bytes(message);
    }

    /// <summary>
    /// 느린 버전: string 직렬화 → Encoding 변환 (이중 할당)
    /// </summary>
    public byte[] SerializeMessageSlow(AlertMessage message)
    {
        var json = JsonSerializer.Serialize(message);
        return Encoding.UTF8.GetBytes(json);
    }

    /// <summary>
    /// 빠른 버전: ConcurrentQueue 기반 배치 처리
    /// </summary>
    public List<byte[]> BatchSerializeFast(List<AlertMessage> messages)
    {
        var results = new List<byte[]>(messages.Count);
        foreach (var msg in messages)
        {
            results.Add(JsonSerializer.SerializeToUtf8Bytes(msg));
        }
        return results;
    }

    /// <summary>
    /// 느린 버전: 매번 새 List + string 중간 변환
    /// </summary>
    public List<byte[]> BatchSerializeSlow(List<AlertMessage> messages)
    {
        var results = new List<byte[]>();
        foreach (var msg in messages)
        {
            var json = JsonSerializer.Serialize(msg);
            var intermediate = json.ToCharArray();
            var str = new string(intermediate);
            results.Add(Encoding.UTF8.GetBytes(str));
        }
        return results;
    }

    /// <summary>
    /// 빠른 버전: 메시지 필터링 — HashSet 사용
    /// </summary>
    public List<AlertMessage> FilterByPriorityFast(List<AlertMessage> messages, HashSet<string> allowedPriorities)
    {
        var result = new List<AlertMessage>(messages.Count);
        foreach (var msg in messages)
        {
            if (allowedPriorities.Contains(msg.Priority))
                result.Add(msg);
        }
        return result;
    }

    /// <summary>
    /// 느린 버전: LINQ + string[] Contains (O(n) per check)
    /// </summary>
    public List<AlertMessage> FilterByPrioritySlow(List<AlertMessage> messages, string[] allowedPriorities)
    {
        return messages.Where(m => allowedPriorities.Contains(m.Priority)).ToList();
    }
}

public class AlertMessage
{
    public string AlertId { get; set; } = "";
    public string DeviceId { get; set; } = "";
    public string Priority { get; set; } = "Normal";
    public string Message { get; set; } = "";
    public DateTime Timestamp { get; set; }
    public Dictionary<string, string> Tags { get; set; } = new();
}
