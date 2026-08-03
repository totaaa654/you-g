using Microsoft.Extensions.Hosting;
using YouG.Application.Common.Interfaces;

namespace YouG.Infrastructure.Files;

/// <summary>Saves to the API's own wwwroot, served back out via app.UseStaticFiles(). Fine for this
/// project's current single-instance local/Railway deployment; a multi-instance deployment would
/// need this swapped for real object storage (S3-compatible) since local disk isn't shared or
/// persistent across instances/redeploys.</summary>
public class LocalFileStorage(IHostEnvironment environment) : IFileStorage
{
    public async Task<string> SaveProfilePictureAsync(
        Guid userId, byte[] content, string fileExtension, CancellationToken cancellationToken)
    {
        var uploadsDir = Path.Combine(environment.ContentRootPath, "wwwroot", "uploads", "profile-pictures");
        Directory.CreateDirectory(uploadsDir);

        var fileName = $"{userId:N}-{Guid.NewGuid():N}{fileExtension}";
        var filePath = Path.Combine(uploadsDir, fileName);
        await File.WriteAllBytesAsync(filePath, content, cancellationToken);

        return $"/uploads/profile-pictures/{fileName}";
    }
}
