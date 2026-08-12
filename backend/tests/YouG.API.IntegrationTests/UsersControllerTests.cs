using System.Net;
using System.Net.Http.Json;
using YouG.Application.Features.Profile.Dtos;
using YouG.Application.Features.Settings.Dtos;
using YouG.Domain.Enums;

namespace YouG.API.IntegrationTests;

public class UsersControllerTests(IntegrationTestWebApplicationFactory factory) : IntegrationTestBase(factory)
{
    [Fact]
    public async Task GetMe_WithoutAuthentication_Returns401()
    {
        var response = await Client.GetAsync("/api/v1/users/me");

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task UpdateMe_Valid_Returns200WithUpdatedFields()
    {
        await RegisterAndAuthenticateAsync();

        var response = await Client.PatchAsJsonAsync("/api/v1/users/me", new
        {
            DisplayName = "New Display Name",
            Bio = "Updated bio",
            TimeZoneId = "Asia/Manila",
            ProfilePictureUrl = (string?)null,
        }, JsonOptions);

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        var profile = await ReadAsAsync<ProfileDto>(response);
        Assert.Equal("New Display Name", profile.DisplayName);
        Assert.Equal("Asia/Manila", profile.TimeZoneId);
    }

    [Fact]
    public async Task UpdateMe_WithInvalidTimeZoneId_Returns400()
    {
        await RegisterAndAuthenticateAsync();

        var response = await Client.PatchAsJsonAsync("/api/v1/users/me", new
        {
            DisplayName = "Someone",
            Bio = (string?)null,
            TimeZoneId = "Not/A_Real_Zone",
            ProfilePictureUrl = (string?)null,
        }, JsonOptions);

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task UpdateMe_WithEmptyDisplayName_Returns400()
    {
        await RegisterAndAuthenticateAsync();

        var response = await Client.PatchAsJsonAsync("/api/v1/users/me", new
        {
            DisplayName = "",
            Bio = (string?)null,
            TimeZoneId = "UTC",
            ProfilePictureUrl = (string?)null,
        }, JsonOptions);

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task GetById_ExistingUser_ReturnsPublicProfileWithoutEmail()
    {
        var target = await RegisterUserAsync();
        await RegisterAndAuthenticateAsync();

        var response = await Client.GetAsync($"/api/v1/users/{target.User.Id}");

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        var profile = await ReadAsAsync<PublicProfileDto>(response);
        Assert.Equal(target.User.Id, profile.Id);
        Assert.Equal(target.User.Username, profile.Username);
    }

    [Fact]
    public async Task GetById_NonExistentUser_Returns404()
    {
        await RegisterAndAuthenticateAsync();

        var response = await Client.GetAsync($"/api/v1/users/{Guid.NewGuid()}");

        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
    }

    [Fact]
    public async Task Search_MatchingUsername_ReturnsUser()
    {
        var target = await RegisterUserAsync();
        await RegisterAndAuthenticateAsync();

        var response = await Client.GetAsync($"/api/v1/users/search?q={target.User.Username}");

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        var result = await ReadAsAsync<SearchUsersResultDto>(response);
        Assert.Contains(result.Users, u => u.Id == target.User.Id);
    }

    [Fact]
    public async Task Search_ExcludesUsersWhoOptedOutOfSearchability()
    {
        var target = await RegisterAndAuthenticateAsync();
        await Client.PatchAsJsonAsync("/api/v1/users/me/settings", new
        {
            ThemePreference = ThemeMode.System,
            IsSearchable = false,
            NotifyOnFriendRequest = true,
            NotifyOnGroupInvite = true,
            NotifyOnEventReminder = true,
            NotifyOnScheduleUpdate = true,
        }, JsonOptions);

        await RegisterAndAuthenticateAsync();
        var response = await Client.GetAsync($"/api/v1/users/search?q={target.User.Username}");

        var result = await ReadAsAsync<SearchUsersResultDto>(response);
        Assert.DoesNotContain(result.Users, u => u.Id == target.User.Id);
    }

    [Fact]
    public async Task Search_WithEmptyQuery_Returns400()
    {
        await RegisterAndAuthenticateAsync();

        var response = await Client.GetAsync("/api/v1/users/search?q=");

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task UpdateSettings_Valid_Returns200AndPersists()
    {
        await RegisterAndAuthenticateAsync();

        var response = await Client.PatchAsJsonAsync("/api/v1/users/me/settings", new
        {
            ThemePreference = ThemeMode.Dark,
            IsSearchable = false,
            NotifyOnFriendRequest = false,
            NotifyOnGroupInvite = true,
            NotifyOnEventReminder = false,
            NotifyOnScheduleUpdate = true,
        }, JsonOptions);

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        var settings = await ReadAsAsync<SettingsDto>(response);
        Assert.Equal(ThemeMode.Dark, settings.ThemePreference);
        Assert.False(settings.IsSearchable);
        Assert.False(settings.NotifyOnFriendRequest);

        var meResponse = await Client.GetAsync("/api/v1/users/me");
        var profile = await ReadAsAsync<ProfileDto>(meResponse);
        Assert.Equal(ThemeMode.Dark, profile.Settings.ThemePreference);
    }

    [Fact]
    public async Task DeleteMe_SoftDeletesAndScrubsPii()
    {
        // A soft-delete tombstone, not a hard delete or a token revocation - the access token
        // itself is a stateless JWT that stays valid until it expires (only refresh tokens get
        // revoked), and GetByIdAsync doesn't filter IsDeleted, so the very next GET /users/me on
        // the same token still succeeds - it just now sees the scrubbed placeholder fields
        // DeleteMyAccountCommandHandler wrote over the real PII.
        await RegisterAndAuthenticateAsync();

        var deleteResponse = await Client.DeleteAsync("/api/v1/users/me");
        Assert.Equal(HttpStatusCode.NoContent, deleteResponse.StatusCode);

        var meResponse = await Client.GetAsync("/api/v1/users/me");
        Assert.Equal(HttpStatusCode.OK, meResponse.StatusCode);
        var profile = await ReadAsAsync<ProfileDto>(meResponse);
        Assert.Equal("Deleted User", profile.DisplayName);
        Assert.StartsWith("deleted-", profile.Email);
    }
}
