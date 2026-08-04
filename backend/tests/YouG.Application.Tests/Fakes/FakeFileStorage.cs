using YouG.Application.Common.Interfaces;

namespace YouG.Application.Tests.Fakes;

public class FakeFileStorage : IFileStorage
{
    public record SavedFile(Guid UserId, byte[] Content, string FileExtension);

    public List<SavedFile> Saved { get; } = [];
    public List<string> Deleted { get; } = [];

    private int _saveCount;

    public Task<string> SaveProfilePictureAsync(
        Guid userId, byte[] content, string fileExtension, CancellationToken cancellationToken)
    {
        Saved.Add(new SavedFile(userId, content, fileExtension));
        // A counter suffix, not a fixed name — mirrors LocalFileStorage always generating a unique
        // filename per save, so re-uploading the same user twice in a test doesn't collide the way
        // a fixed "{userId}{extension}" name would (which would mask old-vs-new file assertions).
        return Task.FromResult($"/uploads/profile-pictures/{userId:N}-{++_saveCount}{fileExtension}");
    }

    public Task DeleteProfilePictureAsync(string relativeUrl, CancellationToken cancellationToken)
    {
        Deleted.Add(relativeUrl);
        return Task.CompletedTask;
    }
}
