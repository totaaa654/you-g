using MediatR;
using YouG.Application.Common.Exceptions;
using YouG.Application.Common.Interfaces;
using YouG.Application.Features.Groups.Dtos;
using YouG.Domain.Entities;
using YouG.Domain.Enums;

namespace YouG.Application.Features.Groups.Commands.JoinGroupViaInvite;

public class JoinGroupViaInviteCommandHandler(
    IGroupRepository groupRepository,
    IGroupMemberRepository groupMemberRepository,
    IGroupInviteLinkRepository inviteLinkRepository,
    IGroupJoinRequestRepository joinRequestRepository,
    IUserRepository userRepository,
    IUnitOfWork unitOfWork,
    ICurrentUserService currentUser,
    IDateTimeProvider dateTimeProvider,
    INotificationDispatcher notificationDispatcher) : IRequestHandler<JoinGroupViaInviteCommand, JoinGroupResultDto>
{
    public async Task<JoinGroupResultDto> Handle(JoinGroupViaInviteCommand request, CancellationToken cancellationToken)
    {
        var inviteLink = await inviteLinkRepository.GetByCodeAsync(request.Code, cancellationToken);
        var now = dateTimeProvider.UtcNow;

        if (inviteLink is null || inviteLink.RevokedAt is not null || inviteLink.ExpiresAt <= now)
        {
            throw new NotFoundException("This invite link is invalid or has expired.");
        }

        var group = await groupRepository.GetByIdAsync(inviteLink.GroupId, cancellationToken)
            ?? throw new NotFoundException("This invite link is invalid or has expired.");

        var existingMembership = await groupMemberRepository.GetByGroupAndUserAsync(
            group.Id, currentUser.UserId, cancellationToken);

        // Re-using a still-valid link is a no-op, not an error — matches the "multi-use" invite
        // link design (docs/01-PRD.md Section 8).
        if (existingMembership is not null)
        {
            return await BuildJoinedResultAsync(group, cancellationToken);
        }

        // Only an invite created by a current admin joins instantly. A link created by a regular
        // member (or by someone who has since left/been demoted) routes the joiner through an
        // admin-approved GroupJoinRequest instead — members can share invites, but can't add
        // people to the group unchecked.
        var creatorMembership = await groupMemberRepository.GetByGroupAndUserAsync(
            group.Id, inviteLink.CreatedByUserId, cancellationToken);

        if (creatorMembership is { Role: GroupRole.Admin })
        {
            groupMemberRepository.Add(new GroupMember
            {
                GroupId = group.Id,
                UserId = currentUser.UserId,
                Role = GroupRole.Member,
                JoinedAt = now
            });

            await unitOfWork.SaveChangesAsync(cancellationToken);
            return await BuildJoinedResultAsync(group, cancellationToken);
        }

        var existingRequest = await joinRequestRepository.GetByGroupAndUserAsync(
            group.Id, currentUser.UserId, cancellationToken);

        // Anything other than Pending is safe to reopen here, not just Declined — we already know
        // (from the existingMembership check above) that the caller is NOT currently a member, so
        // an Accepted request at this point can only mean they were approved before and have since
        // left the group. Without reopening it too, that old Accepted row permanently blocks any
        // future rejoin attempt via a non-admin invite: the join call would silently no-op forever
        // (no new request, no notification, no error) since neither branch below would ever run.
        var isNewOrReopenedRequest = existingRequest is null || existingRequest.Status != GroupJoinRequestStatus.Pending;

        if (existingRequest is null)
        {
            joinRequestRepository.Add(new GroupJoinRequest
            {
                GroupId = group.Id,
                UserId = currentUser.UserId,
                Status = GroupJoinRequestStatus.Pending,
                CreatedAt = now
            });
            await unitOfWork.SaveChangesAsync(cancellationToken);
        }
        else if (existingRequest.Status != GroupJoinRequestStatus.Pending)
        {
            // Covers both a prior decline and a prior accept-then-leave — re-opens a fresh request
            // rather than permanently locking the user out, matching the FriendRequest re-open
            // pattern already used for declined friend requests.
            existingRequest.Status = GroupJoinRequestStatus.Pending;
            existingRequest.CreatedAt = now;
            existingRequest.RespondedAt = null;
            await unitOfWork.SaveChangesAsync(cancellationToken);
        }

        var joiner = isNewOrReopenedRequest
            ? await userRepository.GetByIdAsync(currentUser.UserId, cancellationToken)
            : null;

        if (joiner is not null)
        {
            var admins = (await groupMemberRepository.GetMembersByGroupIdAsync(group.Id, cancellationToken))
                .Where(m => m.Role == GroupRole.Admin);

            foreach (var admin in admins)
            {
                await notificationDispatcher.DispatchAsync(
                    admin.UserId, NotificationType.GroupInvite, "New join request",
                    $"{joiner.DisplayName} wants to join {group.Name}.",
                    new Dictionary<string, string> { ["groupId"] = group.Id.ToString() }, cancellationToken);
            }
        }

        return new JoinGroupResultDto(false, null);
    }

    private async Task<JoinGroupResultDto> BuildJoinedResultAsync(Group group, CancellationToken cancellationToken)
    {
        var memberCount = await groupMemberRepository.CountMembersAsync(group.Id, cancellationToken);
        var dto = new GroupDto(group.Id, group.Name, group.Description, group.PictureUrl, group.CreatedByUserId, memberCount, group.CreatedAt);
        return new JoinGroupResultDto(true, dto);
    }
}
