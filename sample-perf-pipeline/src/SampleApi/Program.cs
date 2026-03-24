using System.Text.Json;
using SampleApi.Services;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddSingleton<MonitoringService>();
builder.Services.AddSingleton<DataParsingService>();
builder.Services.AddSingleton<PublishService>();

var app = builder.Build();

app.MapGet("/", () => "Sample Performance Pipeline API - PoC");

app.MapGet("/health", () => Results.Ok(new { Status = "Healthy", Timestamp = DateTime.UtcNow }));

// ── Monitoring Endpoints ──
app.MapGet("/api/monitoring/status/{deviceId}", (string deviceId, MonitoringService svc) =>
{
    // 테스트용 고정 디바이스 데이터
    var devices = new Dictionary<string, string>
    {
        ["DEV-001"] = "Online",
        ["DEV-002"] = "Offline",
        ["DEV-003"] = "Warning",
        ["DEV-004"] = "Online",
        ["DEV-005"] = "Maintenance"
    };
    var status = svc.GetDeviceStatusFast(devices, deviceId);
    return Results.Ok(new { DeviceId = deviceId, Status = status });
});

app.MapPost("/api/monitoring/aggregate", (string[] statuses, MonitoringService svc) =>
{
    var result = svc.AggregateStatusFast(statuses);
    return Results.Ok(result);
});

// ── Data Parsing Endpoints ──
app.MapPost("/api/data/parse", async (HttpRequest request, DataParsingService svc) =>
{
    using var reader = new StreamReader(request.Body);
    var json = await reader.ReadToEndAsync();
    var result = svc.ParseSensorDataFast(json);
    return Results.Ok(result);
});

app.MapPost("/api/data/csv", (List<SensorReading> readings, DataParsingService svc) =>
{
    var csv = svc.ConvertToCsvFast(readings);
    return Results.Text(csv, "text/csv");
});

// ── Publish Endpoints ──
app.MapPost("/api/publish/serialize", (AlertMessage message, PublishService svc) =>
{
    var bytes = svc.SerializeMessageFast(message);
    return Results.Ok(new { SizeBytes = bytes.Length, Base64 = Convert.ToBase64String(bytes) });
});

app.MapPost("/api/publish/batch", (List<AlertMessage> messages, PublishService svc) =>
{
    var results = svc.BatchSerializeFast(messages);
    return Results.Ok(new { Count = results.Count, TotalBytes = results.Sum(b => b.Length) });
});

app.MapPost("/api/publish/filter", (FilterRequest filterRequest, PublishService svc) =>
{
    var allowedSet = new HashSet<string>(filterRequest.AllowedPriorities);
    var filtered = svc.FilterByPriorityFast(filterRequest.Messages, allowedSet);
    return Results.Ok(new { TotalInput = filterRequest.Messages.Count, FilteredCount = filtered.Count, Messages = filtered });
});

app.Run();

public class FilterRequest
{
    public List<AlertMessage> Messages { get; set; } = new();
    public string[] AllowedPriorities { get; set; } = Array.Empty<string>();
}
