using MediatR;
using YouG.Application.Features.Profile.Dtos;

namespace YouG.Application.Features.Profile.Commands.UploadProfilePicture;

public record UploadProfilePictureCommand(byte[] Content, string ContentType) : IRequest<ProfileDto>;
