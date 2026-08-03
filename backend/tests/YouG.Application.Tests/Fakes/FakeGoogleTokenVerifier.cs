using YouG.Application.Common.Interfaces;

namespace YouG.Application.Tests.Fakes;

public class FakeGoogleTokenVerifier : IGoogleTokenVerifier
{
    /// <summary>Maps a raw "token" string directly to the user info it should verify to — the fake
    /// doesn't parse/validate anything, it just looks up what the test wired in.</summary>
    public Dictionary<string, GoogleUserInfo> ValidTokens { get; } = [];

    public Task<GoogleUserInfo?> VerifyAsync(string idToken, CancellationToken cancellationToken) =>
        Task.FromResult(ValidTokens.GetValueOrDefault(idToken));
}
