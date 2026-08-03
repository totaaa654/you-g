using YouG.Application.Features.Events.Jobs;
using YouG.Application.Tests.Fakes;
using YouG.Domain.Entities;
using YouG.Domain.Enums;

namespace YouG.Application.Tests.Features.Events;

public class EventReminderJobTests
{
    private static readonly DateTimeOffset Now = DateTimeOffset.UtcNow;

    private static (Event Event, Guid TimeOptionId, FakeEventRepository Events, FakeGroupRepository Groups,
        FakeGroupMemberRepository Members, FakeNotificationDispatcher Dispatcher)
        Setup(EventStatus status, DateTimeOffset? confirmedStart, bool reminderSent = false)
    {
        var organizerId = Guid.CreateVersion7();
        var timeOptionId = Guid.CreateVersion7();

        var groups = new FakeGroupRepository();
        var group = new Group { Name = "Weekend Crew", CreatedByUserId = organizerId };
        groups.Add(group);

        var @event = new Event
        {
            GroupId = group.Id,
            CreatedByUserId = organizerId,
            Title = "Board Games",
            Status = status,
            ConfirmedTimeOptionId = confirmedStart is null ? null : timeOptionId,
            ReminderSent = reminderSent
        };

        var events = new FakeEventRepository();
        events.Events.Add(@event);
        if (confirmedStart is not null)
        {
            events.TimeOptionStartTimes[timeOptionId] = confirmedStart.Value;
        }

        var members = new FakeGroupMemberRepository(groups);
        members.Add(new GroupMember { GroupId = group.Id, UserId = organizerId, Role = GroupRole.Member });
        members.Add(new GroupMember { GroupId = group.Id, UserId = Guid.CreateVersion7(), Role = GroupRole.Member });

        return (@event, timeOptionId, events, groups, members, new FakeNotificationDispatcher());
    }

    [Fact]
    public async Task RunAsync_ConfirmedEventStartingWithinWindow_NotifiesEveryGroupMember()
    {
        var (@event, _, events, groups, members, dispatcher) = Setup(EventStatus.Confirmed, Now.AddMinutes(20));

        var job = new EventReminderJob(
            events, groups, members, dispatcher, new FakeUnitOfWork(), new FakeDateTimeProvider(Now));

        await job.RunAsync(CancellationToken.None);

        Assert.Equal(2, dispatcher.Dispatched.Count);
        Assert.All(dispatcher.Dispatched, d => Assert.Equal(NotificationType.EventReminder, d.Type));
        Assert.Equal(members.Members.Select(m => m.UserId).ToHashSet(), dispatcher.Dispatched.Select(d => d.UserId).ToHashSet());
        Assert.True(@event.ReminderSent);
    }

    [Fact]
    public async Task RunAsync_EventStartingOutsideWindow_DoesNotNotify()
    {
        var (@event, _, events, groups, members, dispatcher) = Setup(EventStatus.Confirmed, Now.AddHours(2));

        var job = new EventReminderJob(
            events, groups, members, dispatcher, new FakeUnitOfWork(), new FakeDateTimeProvider(Now));

        await job.RunAsync(CancellationToken.None);

        Assert.Empty(dispatcher.Dispatched);
        Assert.False(@event.ReminderSent);
    }

    [Fact]
    public async Task RunAsync_AlreadyReminded_DoesNotNotifyAgain()
    {
        var (@event, _, events, groups, members, dispatcher) =
            Setup(EventStatus.Confirmed, Now.AddMinutes(10), reminderSent: true);

        var job = new EventReminderJob(
            events, groups, members, dispatcher, new FakeUnitOfWork(), new FakeDateTimeProvider(Now));

        await job.RunAsync(CancellationToken.None);

        Assert.Empty(dispatcher.Dispatched);
    }

    [Fact]
    public async Task RunAsync_UnconfirmedEvent_DoesNotNotify()
    {
        var (@event, _, events, groups, members, dispatcher) = Setup(EventStatus.Proposed, null);

        var job = new EventReminderJob(
            events, groups, members, dispatcher, new FakeUnitOfWork(), new FakeDateTimeProvider(Now));

        await job.RunAsync(CancellationToken.None);

        Assert.Empty(dispatcher.Dispatched);
        Assert.False(@event.ReminderSent);
    }

    [Fact]
    public async Task RunAsync_EventThatAlreadyStarted_DoesNotNotify()
    {
        // Lower bound of the scan window is "now" — an event already underway by the time the job
        // first sees it (e.g. after downtime) shouldn't be retroactively told "starting soon".
        var (@event, _, events, groups, members, dispatcher) = Setup(EventStatus.Confirmed, Now.AddMinutes(-5));

        var job = new EventReminderJob(
            events, groups, members, dispatcher, new FakeUnitOfWork(), new FakeDateTimeProvider(Now));

        await job.RunAsync(CancellationToken.None);

        Assert.Empty(dispatcher.Dispatched);
    }

    [Fact]
    public async Task RunAsync_DispatchedNotification_TitleAndBodyMentionEventAndGroup()
    {
        var (@event, _, events, groups, members, dispatcher) = Setup(EventStatus.Confirmed, Now.AddMinutes(15));

        var job = new EventReminderJob(
            events, groups, members, dispatcher, new FakeUnitOfWork(), new FakeDateTimeProvider(Now));

        await job.RunAsync(CancellationToken.None);

        var notification = Assert.Single(dispatcher.Dispatched.DistinctBy(d => new { d.Title, d.Body }));
        Assert.Contains(@event.Title, notification.Title);
        Assert.Contains(@event.Title, notification.Body);
        Assert.Contains("Weekend Crew", notification.Body);
    }
}
