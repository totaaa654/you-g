using YouG.Application.Common.Exceptions;
using YouG.Application.Common.Interfaces;
using YouG.Application.Features.Auth.Commands.GoogleSignIn;
using YouG.Application.Tests.Fakes;
using YouG.Domain.Entities;

namespace YouG.Application.Tests.Features.Auth;

public class GoogleSignInCommandHandlerTests
{
    private static GoogleSignInCommandHandler CreateHandler(
        FakeUserRepository userRepository, FakeGoogleTokenVerifier googleTokenVerifier, DateTimeOffset now) =>
        new(
            userRepository,
            new FakeRefreshTokenRepository(),
            googleTokenVerifier,
            new FakeUnitOfWork(),
            new FakeTokenService(),
            new FakeDateTimeProvider(now));

    [Fact]
    public async Task Handle_NewGoogleUser_CreatesAccountAndReturnsTokens()
    {
        var now = DateTimeOffset.UtcNow;
        var userRepository = new FakeUserRepository();
        var googleTokenVerifier = new FakeGoogleTokenVerifier();
        googleTokenVerifier.ValidTokens["valid-token"] =
            new GoogleUserInfo("google-123", "maya@example.com", "Maya", "https://example.com/pic.jpg");

        var handler = CreateHandler(userRepository, googleTokenVerifier, now);

        var result = await handler.Handle(new GoogleSignInCommand("valid-token"), CancellationToken.None);

        Assert.NotEmpty(result.AccessToken);
        var created = Assert.Single(userRepository.Users);
        Assert.Equal("google-123", created.GoogleId);
        Assert.Equal("maya@example.com", created.Email);
        Assert.Equal("Maya", created.DisplayName);
        Assert.Null(created.PasswordHash);
    }

    [Fact]
    public async Task Handle_ExistingGoogleUser_ReturnsTokensWithoutCreatingAnother()
    {
        var now = DateTimeOffset.UtcNow;
        var existing = new User
        {
            Email = "maya@example.com",
            GoogleId = "google-123",
            Username = "maya22",
            FriendCode = "YG-000000",
            DisplayName = "Maya",
            TimeZoneId = "UTC"
        };
        var userRepository = new FakeUserRepository();
        userRepository.Users.Add(existing);

        var googleTokenVerifier = new FakeGoogleTokenVerifier();
        googleTokenVerifier.ValidTokens["valid-token"] =
            new GoogleUserInfo("google-123", "maya@example.com", "Maya", null);

        var handler = CreateHandler(userRepository, googleTokenVerifier, now);

        var result = await handler.Handle(new GoogleSignInCommand("valid-token"), CancellationToken.None);

        Assert.Equal("maya22", result.User.Username);
        Assert.Single(userRepository.Users);
    }

    [Fact]
    public async Task Handle_ExistingEmailPasswordAccount_LinksGoogleIdInstance()
    {
        var now = DateTimeOffset.UtcNow;
        var existing = new User
        {
            Email = "maya@example.com",
            PasswordHash = "hashed:some-password",
            Username = "maya22",
            FriendCode = "YG-000000",
            DisplayName = "Maya",
            TimeZoneId = "UTC"
        };
        var userRepository = new FakeUserRepository();
        userRepository.Users.Add(existing);

        var googleTokenVerifier = new FakeGoogleTokenVerifier();
        googleTokenVerifier.ValidTokens["valid-token"] =
            new GoogleUserInfo("google-123", "maya@example.com", "Maya", null);

        var handler = CreateHandler(userRepository, googleTokenVerifier, now);

        await handler.Handle(new GoogleSignInCommand("valid-token"), CancellationToken.None);

        Assert.Equal("google-123", existing.GoogleId);
        Assert.Equal("hashed:some-password", existing.PasswordHash); // password sign-in still works after linking
        Assert.Single(userRepository.Users);
    }

    [Fact]
    public async Task Handle_InvalidToken_ThrowsAuthenticationFailedException()
    {
        var handler = CreateHandler(new FakeUserRepository(), new FakeGoogleTokenVerifier(), DateTimeOffset.UtcNow);

        await Assert.ThrowsAsync<AuthenticationFailedException>(
            () => handler.Handle(new GoogleSignInCommand("garbage-token"), CancellationToken.None));
    }

    [Fact]
    public async Task Handle_SoftDeletedExistingEmail_ThrowsAuthenticationFailedException()
    {
        var now = DateTimeOffset.UtcNow;
        var existing = new User
        {
            Email = "maya@example.com",
            PasswordHash = "hashed:some-password",
            Username = "maya22",
            FriendCode = "YG-000000",
            DisplayName = "Maya",
            TimeZoneId = "UTC",
            IsDeleted = true
        };
        var userRepository = new FakeUserRepository();
        userRepository.Users.Add(existing);

        var googleTokenVerifier = new FakeGoogleTokenVerifier();
        googleTokenVerifier.ValidTokens["valid-token"] =
            new GoogleUserInfo("google-123", "maya@example.com", "Maya", null);

        var handler = CreateHandler(userRepository, googleTokenVerifier, now);

        await Assert.ThrowsAsync<AuthenticationFailedException>(
            () => handler.Handle(new GoogleSignInCommand("valid-token"), CancellationToken.None));
    }

    [Fact]
    public async Task Handle_UsernameCollision_GeneratesADifferentUsername()
    {
        var now = DateTimeOffset.UtcNow;
        var userRepository = new FakeUserRepository();
        userRepository.Users.Add(new User
        {
            Email = "someoneelse@example.com",
            Username = "maya",
            FriendCode = "YG-111111",
            DisplayName = "Someone Else",
            TimeZoneId = "UTC"
        });

        var googleTokenVerifier = new FakeGoogleTokenVerifier();
        googleTokenVerifier.ValidTokens["valid-token"] =
            new GoogleUserInfo("google-123", "maya@example.com", "Maya", null);

        var handler = CreateHandler(userRepository, googleTokenVerifier, now);

        var result = await handler.Handle(new GoogleSignInCommand("valid-token"), CancellationToken.None);

        Assert.NotEqual("maya", result.User.Username);
        Assert.StartsWith("maya", result.User.Username);
    }
}
