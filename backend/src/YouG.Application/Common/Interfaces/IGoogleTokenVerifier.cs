namespace YouG.Application.Common.Interfaces;

public record GoogleUserInfo(string GoogleId, string Email, string Name, string? PictureUrl);

public interface IGoogleTokenVerifier
{
    /// <summary>Null if the token is invalid, expired, or its audience doesn't match our OAuth client —
    /// verification failures are handled by the caller, not thrown, since an untrusted client-supplied
    /// token failing to verify is an expected outcome, not an exceptional one.</summary>
    Task<GoogleUserInfo?> VerifyAsync(string idToken, CancellationToken cancellationToken);
}
