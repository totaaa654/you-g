using System.Net;
using System.Net.Http.Json;
using YouG.Application.Features.Friends;
using YouG.Application.Features.Friends.Dtos;
using YouG.Domain.Enums;

namespace YouG.API.IntegrationTests;

public class FriendsControllerTests(IntegrationTestWebApplicationFactory factory) : IntegrationTestBase(factory)
{
    private Task<HttpResponseMessage> PatchJsonAsync(string url, object? body)
    {
        var request = new HttpRequestMessage(HttpMethod.Patch, url) { Content = JsonContent.Create(body, options: JsonOptions) };
        return Client.SendAsync(request);
    }

    [Fact]
    public async Task GetMyFriends_WithoutAuthentication_Returns401()
    {
        var response = await Client.GetAsync("/api/v1/friends");

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task SendFriendRequest_ByAddresseeId_Returns201PendingRequest()
    {
        var addressee = await RegisterUserAsync();
        await RegisterAndAuthenticateAsync();

        var response = await PostJsonAsync("/api/v1/friends/requests", new { AddresseeId = addressee.User.Id });

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        var request = await ReadAsAsync<FriendRequestDto>(response);
        Assert.Equal(FriendRequestStatus.Pending, request.Status);
        Assert.Equal(addressee.User.Id, request.Profile.Id);
    }

    [Fact]
    public async Task SendFriendRequest_ByFriendCode_Returns201PendingRequest()
    {
        var addressee = await RegisterUserAsync();
        await RegisterAndAuthenticateAsync();

        var response = await PostJsonAsync("/api/v1/friends/requests", new { FriendCode = addressee.User.FriendCode });

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        var request = await ReadAsAsync<FriendRequestDto>(response);
        Assert.Equal(addressee.User.Id, request.Profile.Id);
    }

    [Fact]
    public async Task SendFriendRequest_WithoutAddresseeIdOrFriendCode_Returns400()
    {
        await RegisterAndAuthenticateAsync();

        var response = await PostJsonAsync("/api/v1/friends/requests", new { AddresseeId = (Guid?)null, FriendCode = (string?)null });

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task RespondToFriendRequest_Accept_MakesBothUsersAppearInEachOthersFriendsList()
    {
        var addressee = await RegisterUserAsync();
        var requester = await RegisterAndAuthenticateAsync();
        var sendResponse = await PostJsonAsync("/api/v1/friends/requests", new { AddresseeId = addressee.User.Id });
        var request = await ReadAsAsync<FriendRequestDto>(sendResponse);

        AuthenticateAs(addressee);
        var respondResponse = await PutJsonAsync($"/api/v1/friends/requests/{request.Id}", new { Status = "Accepted" });
        Assert.Equal(HttpStatusCode.OK, respondResponse.StatusCode);

        var addresseeFriends = await ReadAsAsync<List<FriendDto>>(await Client.GetAsync("/api/v1/friends"));
        Assert.Contains(addresseeFriends, f => f.Profile.Id == requester.User.Id);

        AuthenticateAs(requester);
        var requesterFriends = await ReadAsAsync<List<FriendDto>>(await Client.GetAsync("/api/v1/friends"));
        Assert.Contains(requesterFriends, f => f.Profile.Id == addressee.User.Id);
    }

    [Fact]
    public async Task RespondToFriendRequest_Decline_DoesNotAddEitherUserAsAFriend()
    {
        var addressee = await RegisterUserAsync();
        var requester = await RegisterAndAuthenticateAsync();
        var sendResponse = await PostJsonAsync("/api/v1/friends/requests", new { AddresseeId = addressee.User.Id });
        var request = await ReadAsAsync<FriendRequestDto>(sendResponse);

        AuthenticateAs(addressee);
        var respondResponse = await PutJsonAsync($"/api/v1/friends/requests/{request.Id}", new { Status = "Declined" });
        Assert.Equal(HttpStatusCode.OK, respondResponse.StatusCode);

        var addresseeFriends = await ReadAsAsync<List<FriendDto>>(await Client.GetAsync("/api/v1/friends"));
        Assert.DoesNotContain(addresseeFriends, f => f.Profile.Id == requester.User.Id);
    }

    [Fact]
    public async Task RespondToFriendRequest_WithPendingStatus_Returns400()
    {
        var addressee = await RegisterUserAsync();
        await RegisterAndAuthenticateAsync();
        var sendResponse = await PostJsonAsync("/api/v1/friends/requests", new { AddresseeId = addressee.User.Id });
        var request = await ReadAsAsync<FriendRequestDto>(sendResponse);

        AuthenticateAs(addressee);
        var respondResponse = await PutJsonAsync($"/api/v1/friends/requests/{request.Id}", new { Status = "Pending" });

        Assert.Equal(HttpStatusCode.BadRequest, respondResponse.StatusCode);
    }

    [Fact]
    public async Task GetFriendRequests_Incoming_ReturnsRequestsAddressedToCaller()
    {
        var addressee = await RegisterUserAsync();
        await RegisterAndAuthenticateAsync();
        await PostJsonAsync("/api/v1/friends/requests", new { AddresseeId = addressee.User.Id });

        AuthenticateAs(addressee);
        var response = await Client.GetAsync($"/api/v1/friends/requests?direction={FriendRequestDirection.Incoming}");

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        var requests = await ReadAsAsync<List<FriendRequestDto>>(response);
        Assert.Single(requests);
    }

    [Fact]
    public async Task RemoveFriend_RemovesFromBothUsersFriendsLists()
    {
        // Regression coverage for the real bug fixed earlier: removeFriend existed end-to-end on
        // the backend well before any UI ever called it.
        var addressee = await RegisterUserAsync();
        var requester = await RegisterAndAuthenticateAsync();
        var sendResponse = await PostJsonAsync("/api/v1/friends/requests", new { AddresseeId = addressee.User.Id });
        var request = await ReadAsAsync<FriendRequestDto>(sendResponse);

        AuthenticateAs(addressee);
        await PutJsonAsync($"/api/v1/friends/requests/{request.Id}", new { Status = "Accepted" });

        var removeResponse = await Client.DeleteAsync($"/api/v1/friends/{requester.User.Id}");
        Assert.Equal(HttpStatusCode.NoContent, removeResponse.StatusCode);

        var addresseeFriends = await ReadAsAsync<List<FriendDto>>(await Client.GetAsync("/api/v1/friends"));
        Assert.DoesNotContain(addresseeFriends, f => f.Profile.Id == requester.User.Id);

        AuthenticateAs(requester);
        var requesterFriends = await ReadAsAsync<List<FriendDto>>(await Client.GetAsync("/api/v1/friends"));
        Assert.DoesNotContain(requesterFriends, f => f.Profile.Id == addressee.User.Id);
    }

    [Fact]
    public async Task SetFavorite_UpdatesIsFavoriteFlagForCallerOnly()
    {
        var addressee = await RegisterUserAsync();
        var requester = await RegisterAndAuthenticateAsync();
        var sendResponse = await PostJsonAsync("/api/v1/friends/requests", new { AddresseeId = addressee.User.Id });
        var request = await ReadAsAsync<FriendRequestDto>(sendResponse);

        AuthenticateAs(addressee);
        await PutJsonAsync($"/api/v1/friends/requests/{request.Id}", new { Status = "Accepted" });

        var favoriteResponse = await PatchJsonAsync($"/api/v1/friends/{requester.User.Id}", new { IsFavorite = true });
        Assert.Equal(HttpStatusCode.NoContent, favoriteResponse.StatusCode);

        var addresseeFriends = await ReadAsAsync<List<FriendDto>>(await Client.GetAsync("/api/v1/friends"));
        Assert.True(addresseeFriends.Single(f => f.Profile.Id == requester.User.Id).IsFavorite);

        // The other side's own view of the same friendship is unaffected - favoriting is
        // one-directional, per-caller.
        AuthenticateAs(requester);
        var requesterFriends = await ReadAsAsync<List<FriendDto>>(await Client.GetAsync("/api/v1/friends"));
        Assert.False(requesterFriends.Single(f => f.Profile.Id == addressee.User.Id).IsFavorite);
    }
}
