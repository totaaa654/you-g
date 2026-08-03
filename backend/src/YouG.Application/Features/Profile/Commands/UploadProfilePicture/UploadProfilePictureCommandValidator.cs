using FluentValidation;

namespace YouG.Application.Features.Profile.Commands.UploadProfilePicture;

public class UploadProfilePictureCommandValidator : AbstractValidator<UploadProfilePictureCommand>
{
    // Keeps LocalFileStorage from ever writing something a browser would try to execute/render
    // as anything other than an image, and gives ExtensionFor() a closed set to switch on.
    private static readonly string[] AllowedContentTypes = ["image/jpeg", "image/png", "image/webp"];
    private const int MaxSizeBytes = 5_000_000;

    public UploadProfilePictureCommandValidator()
    {
        RuleFor(x => x.Content).NotEmpty();

        RuleFor(x => x.ContentType)
            .Must(t => AllowedContentTypes.Contains(t))
            .WithMessage("Only JPEG, PNG, or WebP images are allowed.");

        RuleFor(x => x.Content.Length)
            .LessThanOrEqualTo(MaxSizeBytes)
            .WithMessage("Images must be 5MB or smaller.");
    }
}
