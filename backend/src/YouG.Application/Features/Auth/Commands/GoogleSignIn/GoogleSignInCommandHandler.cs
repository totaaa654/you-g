using System.Security.Cryptography;
using MediatR;
using YouG.Application.Common;
using YouG.Application.Common.Exceptions;
using YouG.Application.Common.Interfaces;
using YouG.Application.Features.Auth.Dtos;
using YouG.Domain.Entities;

namespace YouG.Application.Features.Auth.Commands.GoogleSignIn;

public class GoogleSignInCommandHandler(
    IUserRepository userRepository,
    IRefreshTokenRepository refreshTokenRepository,
    IGoogleTokenVerifier googleTokenVerifier,
    IUnitOfWork unitOfWork,
    ITokenService tokenService,
    IDateTimeProvider dateTimeProvider) : IRequestHandler<GoogleSignInCommand, AuthResultDto>
{
    private const string InvalidSignInMessage = "Invalid Google sign-in.";

    public async Task<AuthResultDto> Handle(GoogleSignInCommand request, CancellationToken cancellationToken)
    {
        var googleUser = await googleTokenVerifier.VerifyAsync(request.IdToken, cancellationToken)
            ?? throw new AuthenticationFailedException(InvalidSignInMessage);

        var now = dateTimeProvider.UtcNow;
        var user = await userRepository.GetByGoogleIdAsync(googleUser.GoogleId, cancellationToken);

        if (user is null)
        {
            var existingByEmail = await userRepository.GetByEmailAsync(googleUser.Email, cancellationToken);

            if (existingByEmail is not null)
            {
                if (existingByEmail.IsDeleted)
                {
                    throw new AuthenticationFailedException(InvalidSignInMessage);
                }

                // Someone who registered with email/password before, now signing in with the same
                // Google account's email — link them rather than creating a duplicate account.
                existingByEmail.GoogleId = googleUser.GoogleId;
                existingByEmail.UpdatedAt = now;
                user = existingByEmail;
            }
            else
            {
                var username = await GenerateUniqueUsernameAsync(googleUser.Email, cancellationToken);
                var friendCode = await GenerateUniqueFriendCodeAsync(cancellationToken);

                user = new User
                {
                    Email = googleUser.Email,
                    GoogleId = googleUser.GoogleId,
                    Username = username,
                    FriendCode = friendCode,
                    DisplayName = string.IsNullOrWhiteSpace(googleUser.Name) ? username : googleUser.Name,
                    ProfilePictureUrl = googleUser.PictureUrl,
                    // Google doesn't tell us the user's time zone — same "safe, unsurprising
                    // default until Settings lets them change it" reasoning the Flutter Register
                    // screen already applies for password sign-ups.
                    TimeZoneId = "UTC",
                    CreatedAt = now,
                    UpdatedAt = now
                };
                userRepository.Add(user);
            }
        }

        if (user.IsDeleted)
        {
            throw new AuthenticationFailedException(InvalidSignInMessage);
        }

        var (accessToken, _) = tokenService.GenerateAccessToken(user);
        var rawRefreshToken = tokenService.GenerateRefreshToken();

        refreshTokenRepository.Add(new RefreshToken
        {
            UserId = user.Id,
            TokenHash = tokenService.HashToken(rawRefreshToken),
            ExpiresAt = now.AddDays(30),
            CreatedAt = now
        });

        await unitOfWork.SaveChangesAsync(cancellationToken);

        return new AuthResultDto(
            accessToken,
            rawRefreshToken,
            new UserSummaryDto(user.Id, user.Username, user.DisplayName, user.FriendCode));
    }

    private async Task<string> GenerateUniqueUsernameAsync(string email, CancellationToken cancellationToken)
    {
        var basis = new string(email.Split('@')[0].Where(char.IsLetterOrDigit).ToArray()).ToLowerInvariant();
        if (basis.Length < 3) basis = $"user{basis}";
        if (basis.Length > 28) basis = basis[..28];

        if (!await userRepository.ExistsByUsernameAsync(basis, cancellationToken))
        {
            return basis;
        }

        for (var attempt = 0; attempt < 20; attempt++)
        {
            var candidate = $"{basis}{RandomNumberGenerator.GetInt32(1000, 9999)}";
            if (!await userRepository.ExistsByUsernameAsync(candidate, cancellationToken))
            {
                return candidate;
            }
        }

        throw new InvalidOperationException("Failed to generate a unique username after 20 attempts.");
    }

    private async Task<string> GenerateUniqueFriendCodeAsync(CancellationToken cancellationToken)
    {
        for (var attempt = 0; attempt < 5; attempt++)
        {
            var candidate = FriendCodeGenerator.Generate();
            if (!await userRepository.ExistsByFriendCodeAsync(candidate, cancellationToken))
            {
                return candidate;
            }
        }

        throw new InvalidOperationException("Failed to generate a unique friend code after 5 attempts.");
    }
}
