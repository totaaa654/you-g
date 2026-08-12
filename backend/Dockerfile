# syntax=docker/dockerfile:1

FROM mcr.microsoft.com/dotnet/sdk:9.0 AS build
WORKDIR /src

# Copy csproj files first (not the whole src/ tree) so `dotnet restore` gets its own Docker
# layer that only invalidates when a dependency actually changes, not on every code edit.
COPY src/YouG.API/YouG.API.csproj src/YouG.API/
COPY src/YouG.Application/YouG.Application.csproj src/YouG.Application/
COPY src/YouG.Domain/YouG.Domain.csproj src/YouG.Domain/
COPY src/YouG.Infrastructure/YouG.Infrastructure.csproj src/YouG.Infrastructure/
RUN dotnet restore src/YouG.API/YouG.API.csproj

COPY src/ src/
RUN dotnet publish src/YouG.API/YouG.API.csproj -c Release -o /app/publish --no-restore

FROM mcr.microsoft.com/dotnet/aspnet:9.0 AS runtime
WORKDIR /app
COPY --from=build /app/publish .

# ASP.NET Core resolves the static-file provider once, at host startup, based on whether wwwroot
# exists on disk at that moment - if it's missing then, UseStaticFiles() binds to a NullFileProvider
# permanently for that process, even after LocalFileStorage creates the directory later on the first
# upload. A real container only ever gets a fresh filesystem with no prior uploads, so without this
# the very first profile picture (and every one after it, for the life of that container) would
# upload successfully but 404 on every fetch. Local dev never hits this because wwwroot already
# exists on disk from earlier manual testing.
RUN mkdir -p wwwroot/uploads/profile-pictures

ENV ASPNETCORE_ENVIRONMENT=Production
EXPOSE 8080

# Most PaaS targets (Railway included) inject $PORT at runtime rather than honoring EXPOSE;
# defaulting it to 8080 keeps `docker run -p 8080:8080 ...` working with no extra flags locally.
ENTRYPOINT ["sh", "-c", "ASPNETCORE_URLS=http://+:${PORT:-8080} exec dotnet YouG.API.dll"]
