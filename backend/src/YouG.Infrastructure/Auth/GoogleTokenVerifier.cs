using Google.Apis.Auth;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using YouG.Application.Common.Interfaces;

namespace YouG.Infrastructure.Auth;

public class GoogleTokenVerifier(IOptions<GoogleAuthSettings> settings, ILogger<GoogleTokenVerifier> logger) : IGoogleTokenVerifier
{
    private readonly GoogleAuthSettings _settings = settings.Value;

    public async Task<GoogleUserInfo?> VerifyAsync(string idToken, CancellationToken cancellationToken)
    {
        try
        {
            var payload = await GoogleJsonWebSignature.ValidateAsync(
                idToken, new GoogleJsonWebSignature.ValidationSettings { Audience = [_settings.WebClientId] });

            return new GoogleUserInfo(payload.Subject, payload.Email, payload.Name, payload.Picture);
        }
        catch (InvalidJwtException ex)
        {
            // Expected for a forged/expired/wrong-audience token — not a server-side error.
            logger.LogInformation(ex, "Rejected an invalid Google ID token.");
            return null;
        }
    }
}
