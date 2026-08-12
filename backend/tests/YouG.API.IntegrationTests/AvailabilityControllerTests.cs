using System.Net;
using System.Net.Http.Json;
using YouG.Application.Features.Availability.Dtos;
using YouG.Domain.Enums;

namespace YouG.API.IntegrationTests;

public class AvailabilityControllerTests(IntegrationTestWebApplicationFactory factory) : IntegrationTestBase(factory)
{
    // RecurrenceMaterializationJob only ever materializes forward from "today" through a rolling
    // 56-day horizon (see RecurrenceMaterializationJob.HorizonDays) - a rule whose window is
    // entirely in the past never produces instances, so tests that assert on materialized rows
    // need a date that's guaranteed to fall inside that live window, not a fixed calendar date.
    private static DateOnly NextOccurrenceOf(DayOfWeek dayOfWeek)
    {
        var date = DateOnly.FromDateTime(DateTime.UtcNow);
        while (date.DayOfWeek != dayOfWeek)
        {
            date = date.AddDays(1);
        }

        return date;
    }

    [Fact]
    public async Task GetMyRules_WithoutAuthentication_Returns401()
    {
        var response = await Client.GetAsync("/api/v1/availability/me/rules");

        Assert.Equal(HttpStatusCode.Unauthorized, response.StatusCode);
    }

    [Fact]
    public async Task CreateRule_Valid_Returns201AndImmediatelyMaterializesInstances()
    {
        // CreateAvailabilityRuleCommandHandler runs the recurrence materialization job synchronously
        // on creation - instances should already exist for the rule's window without a separate sweep.
        await RegisterAndAuthenticateAsync();
        var today = DateOnly.FromDateTime(DateTime.UtcNow);
        var nextMonday = NextOccurrenceOf(DayOfWeek.Monday);

        var response = await PostJsonAsync("/api/v1/availability/me/rules", new
        {
            DayOfWeek = DayOfWeek.Monday,
            StartTime = new TimeOnly(9, 0),
            Status = AvailabilityStatus.Available,
            EffectiveFrom = today,
            EffectiveUntil = today.AddDays(56),
        });

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        var rule = await ReadAsAsync<AvailabilityRuleDto>(response);
        Assert.Equal(DayOfWeek.Monday, rule.DayOfWeek);
        Assert.Equal(AvailabilityStatus.Available, rule.Status);

        var instancesResponse = await Client.GetAsync($"/api/v1/availability/me/instances?from={today:yyyy-MM-dd}&to={today.AddDays(56):yyyy-MM-dd}");
        var instances = await ReadAsAsync<List<AvailabilityInstanceDto>>(instancesResponse);
        Assert.Contains(instances, i => i.Date == nextMonday && i.Status == AvailabilityStatus.Available);
    }

    [Fact]
    public async Task CreateRule_EffectiveUntilBeforeEffectiveFrom_Returns400()
    {
        await RegisterAndAuthenticateAsync();

        var response = await PostJsonAsync("/api/v1/availability/me/rules", new
        {
            DayOfWeek = DayOfWeek.Monday,
            StartTime = new TimeOnly(9, 0),
            Status = AvailabilityStatus.Available,
            EffectiveFrom = new DateOnly(2026, 1, 31),
            EffectiveUntil = new DateOnly(2026, 1, 1),
        });

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task CreateRule_StartTimeNotOnHalfHourBoundary_Returns400()
    {
        await RegisterAndAuthenticateAsync();

        var response = await PostJsonAsync("/api/v1/availability/me/rules", new
        {
            DayOfWeek = DayOfWeek.Monday,
            StartTime = new TimeOnly(9, 15),
            Status = AvailabilityStatus.Available,
            EffectiveFrom = new DateOnly(2026, 1, 1),
            EffectiveUntil = (DateOnly?)null,
        });

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task CreateRule_WithUnknownStatus_Returns400()
    {
        // Unknown is a valid AvailabilityStatus enum member but not a settable one - a rule
        // can only ever say Available/Busy/Maybe, never "no data" (that's the absence of a rule).
        await RegisterAndAuthenticateAsync();

        var response = await PostJsonAsync("/api/v1/availability/me/rules", new
        {
            DayOfWeek = DayOfWeek.Monday,
            StartTime = new TimeOnly(9, 0),
            Status = AvailabilityStatus.Unknown,
            EffectiveFrom = new DateOnly(2026, 1, 1),
            EffectiveUntil = (DateOnly?)null,
        });

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    [Fact]
    public async Task DeleteRule_BelongingToAnotherUser_Returns404()
    {
        // Not-yours and not-found are indistinguishable by design - never leak rule ownership.
        await RegisterAndAuthenticateAsync();
        var createResponse = await PostJsonAsync("/api/v1/availability/me/rules", new
        {
            DayOfWeek = DayOfWeek.Tuesday,
            StartTime = new TimeOnly(10, 0),
            Status = AvailabilityStatus.Busy,
            EffectiveFrom = new DateOnly(2026, 1, 1),
            EffectiveUntil = (DateOnly?)null,
        });
        var rule = await ReadAsAsync<AvailabilityRuleDto>(createResponse);

        await RegisterAndAuthenticateAsync();
        var deleteResponse = await Client.DeleteAsync($"/api/v1/availability/me/rules/{rule.Id}");

        Assert.Equal(HttpStatusCode.NotFound, deleteResponse.StatusCode);
    }

    [Fact]
    public async Task UpsertInstances_ManualOverride_IsNotOverwrittenByRecreatingTheSameRule()
    {
        // UpsertAvailabilityInstancesCommandHandler always clears SourceRuleId, marking the instance
        // as a manual edit the recurrence sweep must never touch again - the one behavior that
        // actually matters to a user editing "just this Monday" without affecting their weekly rule.
        await RegisterAndAuthenticateAsync();
        var today = DateOnly.FromDateTime(DateTime.UtcNow);
        var nextMonday = NextOccurrenceOf(DayOfWeek.Monday);
        await PostJsonAsync("/api/v1/availability/me/rules", new
        {
            DayOfWeek = DayOfWeek.Monday,
            StartTime = new TimeOnly(9, 0),
            Status = AvailabilityStatus.Available,
            EffectiveFrom = today,
            EffectiveUntil = today.AddDays(56),
        });

        var patchResponse = await Client.SendAsync(new HttpRequestMessage(HttpMethod.Patch, "/api/v1/availability/me/instances")
        {
            Content = JsonContent.Create(new[]
            {
                new { Date = nextMonday, StartTime = new TimeOnly(9, 0), Status = AvailabilityStatus.Busy },
            }, options: JsonOptions),
        });
        Assert.Equal(HttpStatusCode.NoContent, patchResponse.StatusCode);

        var instancesResponse = await Client.GetAsync($"/api/v1/availability/me/instances?from={today:yyyy-MM-dd}&to={today.AddDays(56):yyyy-MM-dd}");
        var instances = await ReadAsAsync<List<AvailabilityInstanceDto>>(instancesResponse);
        Assert.Contains(instances, i => i.Date == nextMonday && i.Status == AvailabilityStatus.Busy);
    }

    [Fact]
    public async Task UpsertInstances_EmptyList_Returns400()
    {
        await RegisterAndAuthenticateAsync();

        var response = await Client.SendAsync(new HttpRequestMessage(HttpMethod.Patch, "/api/v1/availability/me/instances")
        {
            Content = JsonContent.Create(Array.Empty<object>(), options: JsonOptions),
        });

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }
}
