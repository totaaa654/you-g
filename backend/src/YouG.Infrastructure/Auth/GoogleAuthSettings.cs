namespace YouG.Infrastructure.Auth;

public class GoogleAuthSettings
{
    public const string SectionName = "GoogleAuth";

    /// <summary>The Web OAuth client's ID. Every platform (Android/iOS/Web) requests ID tokens with
    /// this as the intended audience (via `serverClientId` on mobile) so the backend only ever has
    /// to trust one audience value, regardless of which platform the user signed in from.</summary>
    public string WebClientId { get; set; } = "";
}
