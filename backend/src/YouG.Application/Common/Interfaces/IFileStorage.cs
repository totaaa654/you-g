namespace YouG.Application.Common.Interfaces;

public interface IFileStorage
{
    /// <summary>Returns a URL path relative to the API's own host (e.g. "/uploads/profile-pictures/xyz.jpg") —
    /// the caller is responsible for turning that into an absolute URL clients can load.</summary>
    Task<string> SaveProfilePictureAsync(
        Guid userId, byte[] content, string fileExtension, CancellationToken cancellationToken);
}
