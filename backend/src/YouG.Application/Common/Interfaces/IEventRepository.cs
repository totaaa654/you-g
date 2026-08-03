using YouG.Domain.Entities;

namespace YouG.Application.Common.Interfaces;

public interface IEventRepository
{
    Task<Event?> GetByIdAsync(Guid id, CancellationToken cancellationToken);
    Task<List<Event>> GetByGroupIdAsync(Guid groupId, CancellationToken cancellationToken);
    Task<List<Event>> GetByGroupIdsAsync(IReadOnlyCollection<Guid> groupIds, CancellationToken cancellationToken);
    void Add(Event @event);

    /// <summary>Confirmed events whose confirmed start time falls within [from, to) and that
    /// haven't had their "starting soon" reminder dispatched yet — used by the reminder job's
    /// periodic scan.</summary>
    Task<List<Event>> GetConfirmedStartingBetweenAsync(DateTimeOffset windowStart, DateTimeOffset windowEnd, CancellationToken cancellationToken);
}
