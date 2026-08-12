using System.Net;
using YouG.Application.Features.Notifications.Dtos;
using YouG.Domain.Enums;

namespace YouG.API.IntegrationTests;

public class NotificationsControllerTests(IntegrationTestWebApplicationFactory factory) : IntegrationTestBase(factory)
{
    [Fact]
    public async Task GetMyNotifications_WithoutAuthentication_Returns401()
    {
        var response = await Client.GetAsync("/api/v1/notifications");

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task SendingAFriendRequest_CreatesADurableNotificationForTheAddressee()
    {
        // No dedicated "create a notification" endpoint exists - NotificationDispatcher persists a
        // real row as a side effect of other actions (friend requests here), independent of whether
        // the push provider itself succeeds, so this is the simplest real path to a Notification row.
        var addressee = await RegisterAndAuthenticateAsync();
        var addresseeId = addressee.User.Id;

        await RegisterAndAuthenticateAsync();
        await PostJsonAsync("/api/v1/friends/requests", new { AddresseeId = addresseeId });

        AuthenticateAs(addressee);
        var response = await Client.GetAsync("/api/v1/notifications");

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        var notifications = await ReadAsAsync<List<NotificationDto>>(response);
        var notification = Assert.Single(notifications, n => n.Type == NotificationType.FriendRequest);
        Assert.False(notification.IsRead);
        Assert.Contains("friendRequestId", notification.Payload);
    }

    [Fact]
    public async Task MarkRead_OwnNotification_SetsIsReadTrue()
    {
        var addressee = await RegisterAndAuthenticateAsync();
        var addresseeId = addressee.User.Id;
        await RegisterAndAuthenticateAsync();
        await PostJsonAsync("/api/v1/friends/requests", new { AddresseeId = addresseeId });

        AuthenticateAs(addressee);
        var listResponse = await Client.GetAsync("/api/v1/notifications");
        var notification = (await ReadAsAsync<List<NotificationDto>>(listResponse)).Single();

        var markResponse = await Client.PostAsync($"/api/v1/notifications/{notification.Id}/read", null);
        Assert.Equal(HttpStatusCode.NoContent, markResponse.StatusCode);

        var afterResponse = await Client.GetAsync("/api/v1/notifications");
        var after = (await ReadAsAsync<List<NotificationDto>>(afterResponse)).Single();
        Assert.True(after.IsRead);
    }

    [Fact]
    public async Task MarkRead_NotificationBelongingToAnotherUser_Returns404()
    {
        // Not-yours and not-found are indistinguishable by design, same convention as every other
        // owned-resource endpoint in this API.
        var addressee = await RegisterAndAuthenticateAsync();
        var addresseeId = addressee.User.Id;
        var requester = await RegisterAndAuthenticateAsync();
        await PostJsonAsync("/api/v1/friends/requests", new { AddresseeId = addresseeId });

        AuthenticateAs(addressee);
        var listResponse = await Client.GetAsync("/api/v1/notifications");
        var notification = (await ReadAsAsync<List<NotificationDto>>(listResponse)).Single();

        AuthenticateAs(requester);
        var markResponse = await Client.PostAsync($"/api/v1/notifications/{notification.Id}/read", null);

        Assert.Equal(HttpStatusCode.NotFound, markResponse.StatusCode);
    }

    [Fact]
    public async Task MarkAllRead_MarksEveryNotificationForTheCallerAsRead()
    {
        var addressee = await RegisterAndAuthenticateAsync();
        var addresseeId = addressee.User.Id;
        await RegisterAndAuthenticateAsync();
        await PostJsonAsync("/api/v1/friends/requests", new { AddresseeId = addresseeId });

        AuthenticateAs(addressee);
        var markAllResponse = await Client.PostAsync("/api/v1/notifications/read-all", null);
        Assert.Equal(HttpStatusCode.NoContent, markAllResponse.StatusCode);

        var listResponse = await Client.GetAsync("/api/v1/notifications");
        var notifications = await ReadAsAsync<List<NotificationDto>>(listResponse);
        Assert.All(notifications, n => Assert.True(n.IsRead));
    }

    [Fact]
    public async Task RegisterDeviceToken_Valid_Returns204()
    {
        await RegisterAndAuthenticateAsync();

        var response = await PostJsonAsync("/api/v1/notifications/device-tokens", new
        {
            Token = "test-fcm-token",
            Platform = DevicePlatform.Android,
        });

        Assert.Equal(HttpStatusCode.NoContent, response.StatusCode);
    }

    [Fact]
    public async Task RegisterDeviceToken_WithEmptyToken_Returns400()
    {
        await RegisterAndAuthenticateAsync();

        var response = await PostJsonAsync("/api/v1/notifications/device-tokens", new
        {
            Token = "",
            Platform = DevicePlatform.Ios,
        });

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task UnregisterDeviceToken_AfterRegistering_Returns204()
    {
        await RegisterAndAuthenticateAsync();
        await PostJsonAsync("/api/v1/notifications/device-tokens", new { Token = "to-be-removed", Platform = DevicePlatform.Web });

        var response = await Client.DeleteAsync("/api/v1/notifications/device-tokens?token=to-be-removed");

        Assert.Equal(HttpStatusCode.NoContent, response.StatusCode);
    }
}
