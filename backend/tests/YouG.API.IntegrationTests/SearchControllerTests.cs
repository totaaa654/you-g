using System.Net;
using YouG.Application.Features.Events.Dtos;
using YouG.Application.Features.Groups.Dtos;
using YouG.Application.Features.Search;
using YouG.Application.Features.Search.Dtos;

namespace YouG.API.IntegrationTests;

public class SearchControllerTests(IntegrationTestWebApplicationFactory factory) : IntegrationTestBase(factory)
{
    [Fact]
    public async Task Search_WithoutAuthentication_Returns401()
    {
        var response = await Client.GetAsync($"/api/v1/search?q=x&type={SearchScope.Friends}");

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task Search_FriendsScope_OnlyMatchesTheCallersOwnAcceptedFriends()
    {
        var addressee = await RegisterUserAsync("Zebra Friend");
        var requester = await RegisterAndAuthenticateAsync();
        var sendResponse = await PostJsonAsync("/api/v1/friends/requests", new { AddresseeId = addressee.User.Id });
        var request = await ReadAsAsync<Application.Features.Friends.Dtos.FriendRequestDto>(sendResponse);

        AuthenticateAs(addressee);
        await PutJsonAsync($"/api/v1/friends/requests/{request.Id}", new { Status = "Accepted" });

        // A third user shares the same display name substring but was never friended by the caller.
        await RegisterAndAuthenticateAsync("Zebra Stranger");

        AuthenticateAs(requester);
        var response = await Client.GetAsync($"/api/v1/search?q=Zebra&type={SearchScope.Friends}");

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        var result = await ReadAsAsync<SearchResultDto>(response);
        var match = Assert.Single(result.Friends);
        Assert.Equal(addressee.User.Id, match.Id);
        Assert.Empty(result.Groups);
        Assert.Empty(result.Events);
    }

    [Fact]
    public async Task Search_GroupsScope_OnlyMatchesGroupsTheCallerIsAMemberOf()
    {
        await RegisterAndAuthenticateAsync();
        await PostJsonAsync("/api/v1/groups", new { Name = "Searchable Squad", Description = (string?)null });

        // A different user's same-named group must never leak into this caller's results.
        await RegisterAndAuthenticateAsync();
        await PostJsonAsync("/api/v1/groups", new { Name = "Searchable Squad", Description = (string?)null });

        var response = await Client.GetAsync($"/api/v1/search?q=Searchable&type={SearchScope.Groups}");

        var result = await ReadAsAsync<SearchResultDto>(response);
        var match = Assert.Single(result.Groups);
        Assert.Equal("Searchable Squad", match.Name);
    }

    [Fact]
    public async Task Search_EventsScope_OnlyMatchesEventsWithinTheCallersOwnGroups()
    {
        await RegisterAndAuthenticateAsync();
        var groupResponse = await PostJsonAsync("/api/v1/groups", new { Name = "Event Group", Description = (string?)null });
        var group = await ReadAsAsync<GroupDto>(groupResponse);
        await PostJsonAsync($"/api/v1/groups/{group.Id}/events", new { Title = "Searchable Hangout", Description = (string?)null });

        var response = await Client.GetAsync($"/api/v1/search?q=Searchable&type={SearchScope.Events}");

        var result = await ReadAsAsync<SearchResultDto>(response);
        var match = Assert.Single(result.Events);
        Assert.Equal("Searchable Hangout", match.Title);
    }
}
