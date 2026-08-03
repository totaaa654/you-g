using MediatR;
using YouG.Application.Features.Auth.Dtos;

namespace YouG.Application.Features.Auth.Commands.GoogleSignIn;

public record GoogleSignInCommand(string IdToken) : IRequest<AuthResultDto>;
