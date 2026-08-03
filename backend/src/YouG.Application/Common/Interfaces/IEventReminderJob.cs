namespace YouG.Application.Common.Interfaces;

public interface IEventReminderJob
{
    /// <summary>Scans for confirmed events starting within the reminder window that haven't been
    /// reminded yet, and dispatches an EventReminder notification to every group member.</summary>
    Task RunAsync(CancellationToken cancellationToken);
}
