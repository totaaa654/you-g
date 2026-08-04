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

    public Task DeleteProfilePictureAsync(string relativeUrl, CancellationToken cancellationToken)
    {
        // Only ever delete within the profile-pictures upload folder, and only a bare filename
        // (no path separators after stripping the expected prefix) — defends against a malformed
        // or unexpected `relativeUrl` value (e.g. a "builtin:" sentinel or an external URL that
        // slipped through) being used to reach outside the intended directory.
        const string prefix = "/uploads/profile-pictures/";
        if (!relativeUrl.StartsWith(prefix, StringComparison.Ordinal))
        {
            return Task.CompletedTask;
        }

        var fileName = relativeUrl[prefix.Length..];
        if (fileName.Contains('/') || fileName.Contains('\\'))
        {
            return Task.CompletedTask;
        }

        var uploadsDir = Path.Combine(environment.ContentRootPath, "wwwroot", "uploads", "profile-pictures");
        var filePath = Path.Combine(uploadsDir, fileName);

        try
        {
            File.Delete(filePath);
        }
        catch (IOException)
        {
            // Best-effort — a file already gone (or briefly locked) isn't worth failing the
            // surrounding request over.
        }

        return Task.CompletedTask;
    }
}
