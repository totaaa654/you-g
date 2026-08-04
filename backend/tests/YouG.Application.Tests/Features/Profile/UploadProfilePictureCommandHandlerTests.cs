using YouG.Application.Common.Exceptions;
using YouG.Application.Features.Profile.Commands.UploadProfilePicture;
using YouG.Application.Tests.Fakes;
using YouG.Domain.Entities;

namespace YouG.Application.Tests.Features.Profile;

public class UploadProfilePictureCommandHandlerTests
{
    private static User ExistingUser() => new()
    {
        Email = "maya@example.com",
        Username = "mayag",
        FriendCode = "YG-ABC123",
        DisplayName = "Maya",
        TimeZoneId = "Australia/Sydney"
    };

    [Fact]
    public async Task Handle_SavesFileAndSetsRelativeProfilePictureUrl()
    {
        var user = ExistingUser();
        var users = new FakeUserRepository();
        users.Users.Add(user);
        var fileStorage = new FakeFileStorage();

        var handler = new UploadProfilePictureCommandHandler(
            users, fileStorage, new FakeUnitOfWork(), new FakeCurrentUserService(user.Id),
            new FakeDateTimeProvider(DateTimeOffset.UtcNow));

        var content = new byte[] { 1, 2, 3 };
        var result = await handler.Handle(new UploadProfilePictureCommand(content, "image/png"), CancellationToken.None);

        var saved = Assert.Single(fileStorage.Saved);
        Assert.Equal(user.Id, saved.UserId);
        Assert.Equal(".png", saved.FileExtension);
        Assert.Equal(content, saved.Content);

        // Deliberately relative — the server can't know which base URL a given client reaches it
        // through (localhost, 10.0.2.2, a LAN IP, a deployed domain), so it doesn't guess one.
        Assert.StartsWith("/uploads/profile-pictures/" + user.Id.ToString("N"), result.ProfilePictureUrl);
        Assert.Equal(result.ProfilePictureUrl, user.ProfilePictureUrl);
        Assert.Empty(fileStorage.Deleted); // nothing to clean up — this was the user's first photo
    }

    [Fact]
    public async Task Handle_UnknownUser_ThrowsNotFoundException()
    {
        var handler = new UploadProfilePictureCommandHandler(
            new FakeUserRepository(), new FakeFileStorage(), new FakeUnitOfWork(),
            new FakeCurrentUserService(Guid.CreateVersion7()), new FakeDateTimeProvider(DateTimeOffset.UtcNow));

        await Assert.ThrowsAsync<NotFoundException>(
            () => handler.Handle(new UploadProfilePictureCommand([1, 2, 3], "image/jpeg"), CancellationToken.None));
    }

    [Fact]
    public async Task Handle_ReplacingAnUploadedPhoto_DeletesThePreviousFile()
    {
        var user = ExistingUser();
        user.ProfilePictureUrl = "/uploads/profile-pictures/old-photo.png";
        var users = new FakeUserRepository();
        users.Users.Add(user);
        var fileStorage = new FakeFileStorage();

        var handler = new UploadProfilePictureCommandHandler(
            users, fileStorage, new FakeUnitOfWork(), new FakeCurrentUserService(user.Id),
            new FakeDateTimeProvider(DateTimeOffset.UtcNow));

        var result = await handler.Handle(new UploadProfilePictureCommand([1, 2, 3], "image/png"), CancellationToken.None);

        Assert.Equal(["/uploads/profile-pictures/old-photo.png"], fileStorage.Deleted);
        Assert.NotEqual("/uploads/profile-pictures/old-photo.png", result.ProfilePictureUrl);
    }

    [Theory]
    [InlineData("builtin:Avatar_3")]
    [InlineData("https://lh3.googleusercontent.com/a/some-google-avatar")]
    public async Task Handle_ReplacingANonUploadedPicture_DoesNotAttemptToDeleteIt(string previousUrl)
    {
        var user = ExistingUser();
        user.ProfilePictureUrl = previousUrl;
        var users = new FakeUserRepository();
        users.Users.Add(user);
        var fileStorage = new FakeFileStorage();

        var handler = new UploadProfilePictureCommandHandler(
            users, fileStorage, new FakeUnitOfWork(), new FakeCurrentUserService(user.Id),
            new FakeDateTimeProvider(DateTimeOffset.UtcNow));

        await handler.Handle(new UploadProfilePictureCommand([1, 2, 3], "image/png"), CancellationToken.None);

        // A "builtin:" sentinel or an external URL was never something IFileStorage saved — trying
        // to delete it wouldn't be meaningful (and LocalFileStorage would just ignore it anyway),
        // so the handler shouldn't even attempt the call.
        Assert.Empty(fileStorage.Deleted);
    }
}
