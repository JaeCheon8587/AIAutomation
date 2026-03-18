using System.Text;
using System.Text.Json;

namespace SampleApi.Services;

/// <summary>
/// Loader 모사 — 수집 데이터 파싱/처리 로직
/// </summary>
public class DataParsingService
{
    /// <summary>
    /// 빠른 버전: System.Text.Json + Utf8JsonReader (zero-copy 파싱)
    /// </summary>
    public List<SensorReading> ParseSensorDataFast(string json)
    {
        return JsonSerializer.Deserialize<List<SensorReading>>(json) ?? new();
    }

    /// <summary>
    /// 느린 버전: 수동 문자열 파싱 + 과도한 할당
    /// </summary>
    public List<SensorReading> ParseSensorDataSlow(string json)
    {
        // 의도적으로 비효율적인 파싱: Substring + Split 반복
        var results = new List<SensorReading>();
        var content = json.TrimStart('[').TrimEnd(']');
        var items = SplitJsonObjects(content);

        foreach (var item in items)
        {
            var clean = item.Trim().TrimStart('{').TrimEnd('}');
            var sensorId = ExtractValue(clean, "SensorId");
            var valueStr = ExtractValue(clean, "Value");
            var timestamp = ExtractValue(clean, "Timestamp");

            results.Add(new SensorReading
            {
                SensorId = sensorId,
                Value = double.Parse(valueStr),
                Timestamp = DateTime.Parse(timestamp, null, System.Globalization.DateTimeStyles.RoundtripKind)
            });
        }
        return results;
    }

    /// <summary>
    /// 빠른 버전: StringBuilder 기반 CSV 변환
    /// </summary>
    public string ConvertToCsvFast(List<SensorReading> readings)
    {
        var sb = new StringBuilder(readings.Count * 64);
        sb.AppendLine("SensorId,Value,Timestamp");
        foreach (var r in readings)
        {
            sb.Append(r.SensorId).Append(',')
              .Append(r.Value).Append(',')
              .AppendLine(r.Timestamp.ToString("O"));
        }
        return sb.ToString();
    }

    /// <summary>
    /// 느린 버전: string concatenation — 매번 새 문자열 할당
    /// </summary>
    public string ConvertToCsvSlow(List<SensorReading> readings)
    {
        var result = "SensorId,Value,Timestamp\n";
        foreach (var r in readings)
        {
            result += r.SensorId + "," + r.Value + "," + r.Timestamp.ToString("O") + "\n";
        }
        return result;
    }

    private static List<string> SplitJsonObjects(string content)
    {
        var objects = new List<string>();
        int depth = 0;
        int start = 0;
        for (int i = 0; i < content.Length; i++)
        {
            if (content[i] == '{') depth++;
            else if (content[i] == '}')
            {
                depth--;
                if (depth == 0)
                {
                    objects.Add(content.Substring(start, i - start + 1));
                    start = i + 1;
                }
            }
        }
        return objects;
    }

    private static string ExtractValue(string obj, string key)
    {
        var searchKey = $"\"{key}\"";
        var idx = obj.IndexOf(searchKey);
        if (idx < 0) return "";
        var colonIdx = obj.IndexOf(':', idx + searchKey.Length);
        var endIdx = obj.IndexOf(',', colonIdx);
        if (endIdx < 0) endIdx = obj.Length;
        return obj.Substring(colonIdx + 1, endIdx - colonIdx - 1).Trim().Trim('"');
    }
}

public class SensorReading
{
    public string SensorId { get; set; } = "";
    public double Value { get; set; }
    public DateTime Timestamp { get; set; }
}
