using Microsoft.EntityFrameworkCore;
using YouG.Application.Common.Interfaces;
using YouG.Domain.Entities;
using YouG.Domain.Enums;

namespace YouG.Infrastructure.Persistence.Repositories;

public class EventRepository(YouGDbContext dbContext) : IEventRepository
{
    public Task<Event?> GetByIdAsync(Guid id, CancellationToken cancellationToken) =>
        dbContext.Events.FirstOrDefaultAsync(e => e.Id == id, cancellationToken);

    public Task<List<Event>> GetByGroupIdAsync(Guid groupId, CancellationToken cancellationToken) =>
        dbContext.Events.Where(e => e.GroupId == groupId).ToListAsync(cancellationToken);

    public Task<List<Event>> GetByGroupIdsAsync(IReadOnlyCollection<Guid> groupIds, CancellationToken cancellationToken) =>
        dbContext.Events.Where(e => groupIds.Contains(e.GroupId)).ToListAsync(cancellationToken);

    public void Add(Event @event) => dbContext.Events.Add(@event);

    public Task<List<Event>> GetConfirmedStartingBetweenAsync(DateTimeOffset windowStart, DateTimeOffset windowEnd, CancellationToken cancellationToken) =>
        dbContext.Events
            .Join(dbContext.EventTimeOptions, e => e.ConfirmedTimeOptionId, t => t.Id, (e, t) => new { Event = e, t.StartUtc })
            .Where(x => x.Event.Status == EventStatus.Confirmed && !x.Event.ReminderSent
                && x.StartUtc >= windowStart && x.StartUtc < windowEnd)
            .Select(x => x.Event)
            .ToListAsync(cancellationToken);
}
