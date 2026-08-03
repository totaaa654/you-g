using MediatR;
using YouG.Application.Common.Exceptions;
using YouG.Application.Common.Interfaces;
using YouG.Application.Features.Profile.Dtos;
using YouG.Application.Features.Settings;

namespace YouG.Application.Features.Profile.Commands.UploadProfilePicture;

public class UploadProfilePictureCommandHandler(
    IUserRepository userRepository,
    IFileStorage fileStorage,
    IUnitOfWork unitOfWork,
    ICurrentUserService currentUser,
    IDateTimeProvider dateTimeProvider) : IRequestHandler<UploadProfilePictureCommand, ProfileDto>
{
    public async Task<ProfileDto> Handle(UploadProfilePictureCommand request, CancellationToken cancellationToken)
    {
        var user = await userRepository.GetByIdAsync(currentUser.UserId, cancellationToken)
            ?? throw new NotFoundException("User not found.");

        var extension = ExtensionFor(request.ContentType);

        // Deliberately relative, not an absolute URL built from a server-side "base URL" guess —
        // the server can't tell whether a given client reaches it via localhost, 10.0.2.2 (Android
        // emulator), a LAN IP, or a deployed domain, so it has no way to pick the right one. The
        // client resolves this against whatever base URL it's already using to reach the API (see
        // ApiConfig.resolveUrl in Flutter), which is correct by construction — the same client
        // that just successfully uploaded via that base URL can reach a path on that same base.
        user.ProfilePictureUrl = await fileStorage.SaveProfilePictureAsync(user.Id, request.Content, extension, cancellationToken);
        user.UpdatedAt = dateTimeProvider.UtcNow;

        await unitOfWork.SaveChangesAsync(cancellationToken);

        return new ProfileDto(
            user.Id, user.Email, user.Username, user.DisplayName, user.Bio,
            user.ProfilePictureUrl, user.TimeZoneId, user.FriendCode, user.CreatedAt, user.ToSettingsDto());
    }

    // The validator already restricts ContentType to this exact set, so the default arm is
    // unreachable in practice — it exists only to satisfy the compiler's exhaustiveness check.
    private static string ExtensionFor(string contentType) => contentType switch
    {
        "image/jpeg" => ".jpg",
        "image/png" => ".png",
        "image/webp" => ".webp",
        _ => throw new ArgumentOutOfRangeException(nameof(contentType), contentType, "Unsupported image content type.")
    };
}
