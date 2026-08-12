using System.Net;
using YouG.Application.Features.Friends.Dtos;

namespace YouG.API.IntegrationTests;

public class BlocksControllerTests(IntegrationTestWebApplicationFactory factory) : IntegrationTestBase(factory)
{
    [Fact]
    public async Task Block_WithoutAuthentication_Returns401()
    {
        var response = await PostJsonAsync("/api/v1/blocks", new { BlockedUserId = Guid.NewGuid() });

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task Block_ExistingFriend_RemovesTheFriendshipForBothUsers()
    {
        var target = await RegisterUserAsync();
        var blocker = await RegisterAndAuthenticateAsync();
        var sendResponse = await PostJsonAsync("/api/v1/friends/requests", new { AddresseeId = target.User.Id });
        var request = await ReadAsAsync<FriendRequestDto>(sendResponse);

        AuthenticateAs(target);
        await PutJsonAsync($"/api/v1/friends/requests/{request.Id}", new { Status = "Accepted" });

        AuthenticateAs(blocker);
        var blockResponse = await PostJsonAsync("/api/v1/blocks", new { BlockedUserId = target.User.Id });
        Assert.Equal(HttpStatusCode.NoContent, blockResponse.StatusCode);

        var blockerFriends = await ReadAsAsync<List<FriendDto>>(await Client.GetAsync("/api/v1/friends"));
        Assert.DoesNotContain(blockerFriends, f => f.Profile.Id == target.User.Id);

        AuthenticateAs(target);
        var targetFriends = await ReadAsAsync<List<FriendDto>>(await Client.GetAsync("/api/v1/friends"));
        Assert.DoesNotContain(targetFriends, f => f.Profile.Id == blocker.User.Id);
    }

    [Fact]
    public async Task Block_ThenBlockedUserTriesToSendAFriendRequest_Returns403()
    {
        // Blocking is directional in storage but symmetric in effect - the person who got blocked
        // can't work around it by being the one who sends the request.
        var blocked = await RegisterAndAuthenticateAsync();
        var blockedId = blocked.User.Id;

        var blocker = await RegisterAndAuthenticateAsync();
        await PostJsonAsync("/api/v1/blocks", new { BlockedUserId = blockedId });

        AuthenticateAs(blocked);
        var response = await PostJsonAsync("/api/v1/friends/requests", new { AddresseeId = blocker.User.Id });

        Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
    }

    [Fact]
    public async Task Block_Self_Returns409()
    {
        var caller = await RegisterAndAuthenticateAsync();

        var response = await PostJsonAsync("/api/v1/blocks", new { BlockedUserId = caller.User.Id });

        Assert.Equal(HttpStatusCode.Conflict, response.StatusCode);
    }

    [Fact]
    public async Task Block_AlreadyBlockedUser_IsIdempotentAndReturns204()
    {
        var target = await RegisterUserAsync();
        await RegisterAndAuthenticateAsync();
        await PostJsonAsync("/api/v1/blocks", new { BlockedUserId = target.User.Id });

        var response = await PostJsonAsync("/api/v1/blocks", new { BlockedUserId = target.User.Id });

        Assert.Equal(HttpStatusCode.NoContent, response.StatusCode);
    }

    [Fact]
    public async Task Unblock_ExistingBlock_Returns204()
    {
        var target = await RegisterUserAsync();
        await RegisterAndAuthenticateAsync();
        await PostJsonAsync("/api/v1/blocks", new { BlockedUserId = target.User.Id });

        var response = await Client.DeleteAsync($"/api/v1/blocks/{target.User.Id}");

        Assert.Equal(HttpStatusCode.NoContent, response.StatusCode);
    }

    [Fact]
    public async Task Unblock_NoExistingBlock_Returns404()
    {
        await RegisterAndAuthenticateAsync();

        var response = await Client.DeleteAsync($"/api/v1/blocks/{Guid.NewGuid()}");

        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
    }
}
