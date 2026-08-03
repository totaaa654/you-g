using YouG.Application.Common.Interfaces;
using YouG.Domain.Enums;

namespace YouG.Application.Features.Events.Jobs;

/// <summary>
/// Fires the "starting soon" EventReminder notification — the one NotificationType that's
/// time-triggered rather than fired from a command handler in response to a user action.
/// Runs on a timer via EventReminderBackgroundService, mirroring the thin-hosted-service-
/// delegates-to-an-Application-job split RecurrenceMaterializationJob already establishes.
/// </summary>
public class EventReminderJob(
    IEventRepository eventRepository,
    IGroupRepository groupRepository,
    IGroupMemberRepository groupMemberRepository,
    INotificationDispatcher notificationDispatcher,
    IUnitOfWork unitOfWork,
    IDateTimeProvider dateTimeProvider) : IEventReminderJob
{
    public static readonly TimeSpan ReminderLeadTime = TimeSpan.FromMinutes(30);

    public async Task RunAsync(CancellationToken cancellationToken)
    {
        var now = dateTimeProvider.UtcNow;

        // Lower bound is `now`, not further in the past — an event that already started by the
        // time this job first sees it (e.g. after downtime) is skipped rather than retroactively
        // told "starting soon" about something that no longer is.
        var events = await eventRepository.GetConfirmedStartingBetweenAsync(now, now.Add(ReminderLeadTime), cancellationToken);

        if (events.Count == 0)
        {
            return;
        }

        foreach (var @event in events)
        {
            var group = await groupRepository.GetByIdAsync(@event.GroupId, cancellationToken);
            if (group is null)
            {
                continue;
            }

            var members = await groupMemberRepository.GetMembersByGroupIdAsync(@event.GroupId, cancellationToken);
            foreach (var member in members)
            {
                await notificationDispatcher.DispatchAsync(
                    member.UserId, NotificationType.EventReminder, $"\"{@event.Title}\" is starting soon",
                    $"\"{@event.Title}\" in {group.Name} starts in about {(int)ReminderLeadTime.TotalMinutes} minutes.",
                    new Dictionary<string, string> { ["eventId"] = @event.Id.ToString(), ["groupId"] = group.Id.ToString() },
                    cancellationToken);
            }

            @event.ReminderSent = true;
        }

        await unitOfWork.SaveChangesAsync(cancellationToken);
    }
}
