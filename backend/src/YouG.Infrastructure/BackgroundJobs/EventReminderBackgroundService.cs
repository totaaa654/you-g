using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using YouG.Application.Common.Interfaces;

namespace YouG.Infrastructure.BackgroundJobs;

/// <summary>
/// Timer-driven trigger for EventReminderJob — same hosted-BackgroundService pattern as
/// RecurrenceMaterializationBackgroundService, swappable for Hangfire later without touching
/// IEventReminderJob or its callers. Runs every 5 minutes, well under EventReminderJob's 30-minute
/// reminder window, so every confirmed event gets scanned at least once before it starts.
/// </summary>
public class EventReminderBackgroundService(
    IServiceScopeFactory scopeFactory,
    ILogger<EventReminderBackgroundService> logger) : BackgroundService
{
    private static readonly TimeSpan Interval = TimeSpan.FromMinutes(5);

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                using var scope = scopeFactory.CreateScope();
                var job = scope.ServiceProvider.GetRequiredService<IEventReminderJob>();
                await job.RunAsync(stoppingToken);
            }
            catch (Exception ex) when (ex is not OperationCanceledException)
            {
                // A failed scan shouldn't crash the whole API — log and retry on the next tick.
                logger.LogError(ex, "Event reminder scan failed");
            }

            try
            {
                await Task.Delay(Interval, stoppingToken);
            }
            catch (OperationCanceledException)
            {
                break;
            }
        }
    }
}
