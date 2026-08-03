using YouG.Application.Common.Interfaces;

namespace YouG.Application.Tests.Fakes;

public class FakeFileStorage : IFileStorage
{
    public record SavedFile(Guid UserId, byte[] Content, string FileExtension);

    public List<SavedFile> Saved { get; } = [];

    public Task<string> SaveProfilePictureAsync(
        Guid userId, byte[] content, string fileExtension, CancellationToken cancellationToken)
    {
        Saved.Add(new SavedFile(userId, content, fileExtension));
        return Task.FromResult($"/uploads/profile-pictures/{userId:N}{fileExtension}");
    }
}
