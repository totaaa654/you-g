using Microsoft.EntityFrameworkCore;
using YouG.Application.Common.Interfaces;
using YouG.Domain.Entities;

namespace YouG.Infrastructure.Persistence.Repositories;

public class GroupInviteLinkRepository(YouGDbContext dbContext) : IGroupInviteLinkRepository
{
    // Codes are always generated uppercase (InviteCodeGenerator's alphabet is uppercase-only), but
    // a client typing one by hand (or a platform where TextCapitalization doesn't force it, e.g.
    // Flutter Web with a physical keyboard - that flag only hints mobile virtual keyboards) can
    // easily submit it in a different case. Normalizing here means a lookup never depends on the
    // caller having gotten the case right.
    public Task<GroupInviteLink?> GetByCodeAsync(string code, CancellationToken cancellationToken)
    {
        var normalized = code.Trim().ToUpperInvariant();
        return dbContext.GroupInviteLinks.FirstOrDefaultAsync(l => l.Code == normalized, cancellationToken);
    }

    public Task<bool> ExistsByCodeAsync(string code, CancellationToken cancellationToken)
    {
        var normalized = code.Trim().ToUpperInvariant();
        return dbContext.GroupInviteLinks.AnyAsync(l => l.Code == normalized, cancellationToken);
    }

    public void Add(GroupInviteLink inviteLink) => dbContext.GroupInviteLinks.Add(inviteLink);
}
