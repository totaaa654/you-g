using System.Net;
using YouG.Application.Features.Events.Dtos;
using YouG.Application.Features.Groups.Dtos;
using YouG.Domain.Enums;

namespace YouG.API.IntegrationTests;

public class EventsControllerTests(IntegrationTestWebApplicationFactory factory) : IntegrationTestBase(factory)
{
    private async Task<GroupDto> CreateGroupAsync(string name = "Event Test Group")
    {
        var response = await PostJsonAsync("/api/v1/groups", new { Name = name, Description = (string?)null });
        return await ReadAsAsync<GroupDto>(response);
    }

    private async Task<EventDto> CreateEventAsync(Guid groupId, string title = "Board Games")
    {
        var response = await PostJsonAsync($"/api/v1/groups/{groupId}/events", new
        {
            Title = title,
            Description = (string?)null,
            MaxAttendees = (int?)null,
            InitialStartUtc = (DateTimeOffset?)null,
            InitialEndUtc = (DateTimeOffset?)null,
            InitialLocationName = (string?)null,
            InitialLocationAddress = (string?)null,
            InitialLocationLatitude = (double?)null,
            InitialLocationLongitude = (double?)null,
        });
        return await ReadAsAsync<EventDto>(response);
    }

    [Fact]
    public async Task CreateEvent_Returns201WithProposedStatus()
    {
        await RegisterAndAuthenticateAsync();
        var group = await CreateGroupAsync();

        var response = await PostJsonAsync($"/api/v1/groups/{group.Id}/events", new { Title = "Board Games", Description = (string?)null });

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        var @event = await ReadAsAsync<EventDto>(response);
        Assert.Equal("Board Games", @event.Title);
        Assert.Equal(EventStatus.Proposed, @event.Status);
        Assert.Null(@event.ConfirmedTimeOptionId);
    }

    [Fact]
    public async Task CreateEvent_WithEmptyTitle_Returns400()
    {
        await RegisterAndAuthenticateAsync();
        var group = await CreateGroupAsync();

        var response = await PostJsonAsync($"/api/v1/groups/{group.Id}/events", new { Title = "", Description = (string?)null });

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task CreateEvent_WithOnlyStartTimeNoEndTime_Returns400()
    {
        await RegisterAndAuthenticateAsync();
        var group = await CreateGroupAsync();

        var response = await PostJsonAsync($"/api/v1/groups/{group.Id}/events", new
        {
            Title = "Board Games",
            InitialStartUtc = DateTimeOffset.UtcNow.AddDays(1),
        });

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task ProposeTimeOption_Returns201AndAppearsInEventDetail()
    {
        await RegisterAndAuthenticateAsync();
        var group = await CreateGroupAsync();
        var @event = await CreateEventAsync(group.Id);

        var start = DateTimeOffset.UtcNow.AddDays(1);
        var response = await PostJsonAsync(
            $"/api/v1/events/{@event.Id}/time-options", new { StartUtc = start, EndUtc = start.AddHours(2) });

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        var option = await ReadAsAsync<EventTimeOptionDto>(response);
        Assert.Equal(0, option.VoteCount);
        Assert.False(option.HasCurrentUserVoted);

        var detail = await ReadAsAsync<EventDetailDto>(await Client.GetAsync($"/api/v1/events/{@event.Id}"));
        Assert.Contains(detail.TimeOptions, t => t.Id == option.Id);
    }

    [Fact]
    public async Task ProposeTimeOption_WithEndBeforeStart_Returns400()
    {
        await RegisterAndAuthenticateAsync();
        var group = await CreateGroupAsync();
        var @event = await CreateEventAsync(group.Id);

        var start = DateTimeOffset.UtcNow.AddDays(1);
        var response = await PostJsonAsync(
            $"/api/v1/events/{@event.Id}/time-options", new { StartUtc = start, EndUtc = start.AddHours(-1) });

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task VoteTimeOption_ThenRetract_UpdatesVoteCountAndHasVotedFlag()
    {
        await RegisterAndAuthenticateAsync();
        var group = await CreateGroupAsync();
        var @event = await CreateEventAsync(group.Id);
        var start = DateTimeOffset.UtcNow.AddDays(1);
        var proposeResponse = await PostJsonAsync(
            $"/api/v1/events/{@event.Id}/time-options", new { StartUtc = start, EndUtc = start.AddHours(2) });
        var option = await ReadAsAsync<EventTimeOptionDto>(proposeResponse);

        var voteResponse = await Client.PutAsync($"/api/v1/events/{@event.Id}/time-options/{option.Id}/vote", null);
        Assert.Equal(HttpStatusCode.NoContent, voteResponse.StatusCode);

        var afterVote = await ReadAsAsync<EventDetailDto>(await Client.GetAsync($"/api/v1/events/{@event.Id}"));
        var votedOption = afterVote.TimeOptions.Single(t => t.Id == option.Id);
        Assert.Equal(1, votedOption.VoteCount);
        Assert.True(votedOption.HasCurrentUserVoted);

        var retractResponse = await Client.DeleteAsync($"/api/v1/events/{@event.Id}/time-options/{option.Id}/vote");
        Assert.Equal(HttpStatusCode.NoContent, retractResponse.StatusCode);

        var afterRetract = await ReadAsAsync<EventDetailDto>(await Client.GetAsync($"/api/v1/events/{@event.Id}"));
        var retractedOption = afterRetract.TimeOptions.Single(t => t.Id == option.Id);
        Assert.Equal(0, retractedOption.VoteCount);
        Assert.False(retractedOption.HasCurrentUserVoted);
    }

    [Fact]
    public async Task ProposeLocationOption_WithOutOfRangeLatitude_Returns400()
    {
        await RegisterAndAuthenticateAsync();
        var group = await CreateGroupAsync();
        var @event = await CreateEventAsync(group.Id);

        var response = await PostJsonAsync(
            $"/api/v1/events/{@event.Id}/location-options", new { Name = "Cafe", Latitude = 999.0, Longitude = 0.0 });

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task ConfirmEvent_ByOrganizer_SetsStatusConfirmedWithChosenOptions()
    {
        await RegisterAndAuthenticateAsync();
        var group = await CreateGroupAsync();
        var @event = await CreateEventAsync(group.Id);
        var start = DateTimeOffset.UtcNow.AddDays(1);
        var timeOption = await ReadAsAsync<EventTimeOptionDto>(
            await PostJsonAsync($"/api/v1/events/{@event.Id}/time-options", new { StartUtc = start, EndUtc = start.AddHours(2) }));
        var locationOption = await ReadAsAsync<EventLocationOptionDto>(
            await PostJsonAsync($"/api/v1/events/{@event.Id}/location-options", new { Name = "Cafe", Latitude = 14.6, Longitude = 121.0 }));

        var response = await PostJsonAsync(
            $"/api/v1/events/{@event.Id}/confirm",
            new { TimeOptionId = timeOption.Id, LocationOptionId = locationOption.Id });

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        var confirmed = await ReadAsAsync<EventDto>(response);
        Assert.Equal(EventStatus.Confirmed, confirmed.Status);
        Assert.Equal(timeOption.Id, confirmed.ConfirmedTimeOptionId);
        Assert.Equal(locationOption.Id, confirmed.ConfirmedLocationOptionId);
    }

    [Fact]
    public async Task ConfirmEvent_ByNonOrganizerGroupMember_Returns403()
    {
        await RegisterAndAuthenticateAsync();
        var group = await CreateGroupAsync();
        var @event = await CreateEventAsync(group.Id);
        var start = DateTimeOffset.UtcNow.AddDays(1);
        var timeOption = await ReadAsAsync<EventTimeOptionDto>(
            await PostJsonAsync($"/api/v1/events/{@event.Id}/time-options", new { StartUtc = start, EndUtc = start.AddHours(2) }));
        var locationOption = await ReadAsAsync<EventLocationOptionDto>(
            await PostJsonAsync($"/api/v1/events/{@event.Id}/location-options", new { Name = "Cafe", Latitude = 14.6, Longitude = 121.0 }));

        var inviteResponse = await Client.PostAsync($"/api/v1/groups/{group.Id}/invite-links", null);
        var invite = await ReadAsAsync<InviteLinkDto>(inviteResponse);
        await RegisterAndAuthenticateAsync();
        await Client.PostAsync($"/api/v1/groups/join/{invite.Code}", null);

        var response = await PostJsonAsync(
            $"/api/v1/events/{@event.Id}/confirm",
            new { TimeOptionId = timeOption.Id, LocationOptionId = locationOption.Id });

        Assert.Equal(HttpStatusCode.Forbidden, response.StatusCode);
    }

    [Fact]
    public async Task SetAttendance_Going_AppearsInEventDetailAttendanceList()
    {
        await RegisterAndAuthenticateAsync();
        var group = await CreateGroupAsync();
        var @event = await CreateEventAsync(group.Id);

        var response = await PutJsonAsync($"/api/v1/events/{@event.Id}/attendance", new { Status = "Going" });

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        var attendance = await ReadAsAsync<EventAttendanceDto>(response);
        Assert.Equal(EventAttendanceStatus.Going, attendance.Status);

        var detail = await ReadAsAsync<EventDetailDto>(await Client.GetAsync($"/api/v1/events/{@event.Id}"));
        Assert.Contains(detail.Attendance, a => a.UserId == attendance.UserId && a.Status == EventAttendanceStatus.Going);
    }

    [Fact]
    public async Task CancelEvent_SetsStatusCancelled()
    {
        await RegisterAndAuthenticateAsync();
        var group = await CreateGroupAsync();
        var @event = await CreateEventAsync(group.Id);

        var cancelResponse = await Client.DeleteAsync($"/api/v1/events/{@event.Id}");
        Assert.Equal(HttpStatusCode.NoContent, cancelResponse.StatusCode);

        var detail = await ReadAsAsync<EventDetailDto>(await Client.GetAsync($"/api/v1/events/{@event.Id}"));
        Assert.Equal(EventStatus.Cancelled, detail.Event.Status);
    }

    [Fact]
    public async Task GetEventById_ByNonGroupMember_Returns404()
    {
        await RegisterAndAuthenticateAsync();
        var group = await CreateGroupAsync();
        var @event = await CreateEventAsync(group.Id);

        await RegisterAndAuthenticateAsync(); // a second, unrelated user
        var response = await Client.GetAsync($"/api/v1/events/{@event.Id}");

        Assert.Equal(HttpStatusCode.NotFound, response.StatusCode);
    }
}
