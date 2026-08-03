using YouG.Application.Common.Interfaces;
using YouG.Domain.Entities;
using YouG.Domain.Enums;

namespace YouG.Application.Tests.Fakes;

public class FakeEventRepository : IEventRepository
{
    public List<Event> Events { get; } = [];

    /// <summary>Maps EventTimeOption.Id -> StartUtc, mirroring the real repository's join against
    /// EventTimeOptions — populate this in tests that exercise GetConfirmedStartingBetweenAsync.</summary>
    public Dictionary<Guid, DateTimeOffset> TimeOptionStartTimes { get; } = [];

    public Task<Event?> GetByIdAsync(Guid id, CancellationToken cancellationToken) =>
        Task.FromResult(Events.FirstOrDefault(e => e.Id == id));

    public Task<List<Event>> GetByGroupIdAsync(Guid groupId, CancellationToken cancellationToken) =>
        Task.FromResult(Events.Where(e => e.GroupId == groupId).ToList());

    public Task<List<Event>> GetByGroupIdsAsync(IReadOnlyCollection<Guid> groupIds, CancellationToken cancellationToken) =>
        Task.FromResult(Events.Where(e => groupIds.Contains(e.GroupId)).ToList());

    public void Add(Event @event) => Events.Add(@event);

    public Task<List<Event>> GetConfirmedStartingBetweenAsync(DateTimeOffset windowStart, DateTimeOffset windowEnd, CancellationToken cancellationToken) =>
        Task.FromResult(Events.Where(e =>
            e.Status == EventStatus.Confirmed && !e.ReminderSent && e.ConfirmedTimeOptionId != null
            && TimeOptionStartTimes.TryGetValue(e.ConfirmedTimeOptionId.Value, out var startUtc)
            && startUtc >= windowStart && startUtc < windowEnd).ToList());
}
