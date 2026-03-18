using SampleApi.Services;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddSingleton<MonitoringService>();
builder.Services.AddSingleton<DataParsingService>();
builder.Services.AddSingleton<PublishService>();

var app = builder.Build();

app.MapGet("/", () => "Sample Performance Pipeline API - PoC");

app.MapGet("/health", () => Results.Ok(new { Status = "Healthy", Timestamp = DateTime.UtcNow }));

app.Run();
