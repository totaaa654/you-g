namespace YouG.Application.Common.Interfaces;

public interface IFileStorage
{
    /// <summary>Returns a URL path relative to the API's own host (e.g. "/uploads/profile-pictures/xyz.jpg") —
    /// the caller is responsible for turning that into an absolute URL clients can load.</summary>
    Task<string> SaveProfilePictureAsync(
        Guid userId, byte[] content, string fileExtension, CancellationToken cancellationToken);

    /// <summary>Best-effort delete of a file previously returned by <see cref="SaveProfilePictureAsync"/>
    /// (identified by that same relative URL path). A no-op, not an error, if the file is already
    /// gone — callers use this for cleanup where a miss shouldn't fail the surrounding request.</summary>
    Task DeleteProfilePictureAsync(string relativeUrl, CancellationToken cancellationToken);
}
