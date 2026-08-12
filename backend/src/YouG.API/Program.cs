using System.Text;
using System.Text.Json.Serialization;
using Asp.Versioning;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using Microsoft.OpenApi.Models;
using YouG.API.Middleware;
using YouG.API.Services;
using YouG.Application;
using YouG.Application.Common.Interfaces;
using YouG.Infrastructure;
using YouG.Infrastructure.Auth;
using YouG.Infrastructure.Persistence;

var builder = WebApplication.CreateBuilder(args);

// Enums as strings on the wire (e.g. "Evening", not 2) — matches every example in
// docs/04-API-DESIGN.md and is far more usable for API consumers than raw integers.
builder.Services.AddControllers()
    .AddJsonOptions(options => options.JsonSerializerOptions.Converters.Add(new JsonStringEnumConverter()));

builder.Services.AddApplication();
builder.Services.AddInfrastructure(builder.Configuration, builder.Environment);

builder.Services.AddHttpContextAccessor();
builder.Services.AddScoped<ICurrentUserService, CurrentUserService>();

var jwtSettings = builder.Configuration.GetSection(JwtSettings.SectionName).Get<JwtSettings>()
    ?? throw new InvalidOperationException($"Missing '{JwtSettings.SectionName}' configuration section.");

builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        // Without this, the handler remaps "sub" to the legacy ClaimTypes.NameIdentifier URI,
        // silently breaking any FindFirst(JwtRegisteredClaimNames.Sub) lookup (e.g. CurrentUserService).
        options.MapInboundClaims = false;

        options.TokenValidationParameters = new TokenValidationParameters
        {
            ValidateIssuer = true,
            ValidIssuer = jwtSettings.Issuer,
            ValidateAudience = true,
            ValidAudience = jwtSettings.Audience,
            ValidateIssuerSigningKey = true,
            IssuerSigningKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(jwtSettings.SigningKey)),
            ValidateLifetime = true,
            ClockSkew = TimeSpan.FromSeconds(30)
        };
    });

builder.Services.AddAuthorization();

builder.Services.AddApiVersioning(options =>
    {
        options.DefaultApiVersion = new ApiVersion(1, 0);
        options.AssumeDefaultVersionWhenUnspecified = true;
        options.ReportApiVersions = true;
    })
    .AddMvc()
    .AddApiExplorer(options =>
    {
        options.GroupNameFormat = "'v'VVV";
        options.SubstituteApiVersionInUrl = true;
    });

builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen(options =>
{
    options.SwaggerDoc("v1", new OpenApiInfo { Title = "You G? API", Version = "v1" });

    var jwtScheme = new OpenApiSecurityScheme
    {
        Scheme = "bearer",
        BearerFormat = "JWT",
        Name = "Authorization",
        In = ParameterLocation.Header,
        Type = SecuritySchemeType.Http,
        Description = "Paste an access token — no need to prefix with 'Bearer '."
    };
    options.AddSecurityDefinition("Bearer", jwtScheme);
    options.AddSecurityRequirement(new OpenApiSecurityRequirement
    {
        [new OpenApiSecurityScheme { Reference = new OpenApiReference { Type = ReferenceType.SecurityScheme, Id = "Bearer" } }] = []
    });
});

builder.Services.AddProblemDetails();
builder.Services.AddExceptionHandler<GlobalExceptionHandler>();

// Local dev only — Flutter web runs on its own localhost port (CORS) and Android/iOS clients
// talk to the plain-HTTP profile directly, so there's no origin allowlist or HTTPS cert to trust yet.
if (builder.Environment.IsDevelopment())
{
    builder.Services.AddCors(options =>
        options.AddDefaultPolicy(policy => policy.AllowAnyOrigin().AllowAnyMethod().AllowAnyHeader()));
}

var app = builder.Build();

app.UseExceptionHandler();

if (app.Environment.IsDevelopment())
{
    app.UseSwagger();
    app.UseSwaggerUI();
    app.UseCors();
}
else
{
    // HTTPS redirection is skipped in Development: the emulator/simulator/web client talk to the
    // plain-HTTP profile directly, and redirecting to HTTPS would hit ASP.NET Core's self-signed
    // dev cert, which mobile HTTP clients don't trust — the redirect fails silently as a connection error.
    app.UseHttpsRedirection();
}

// Profile pictures are meant to be publicly viewable (e.g. on another member's profile) without
// requiring the viewer to be authenticated, so this sits outside UseAuthentication/UseAuthorization.
app.UseStaticFiles();

app.UseAuthentication();
app.UseAuthorization();

app.MapControllers();

// Only runs in the deployed container (ASPNETCORE_ENVIRONMENT=Production, set in backend/Dockerfile) -
// local dev keeps applying migrations manually via `dotnet ef database update`, and integration
// tests already migrate their own Testcontainers Postgres in IntegrationTestWebApplicationFactory.
// A single-instance deployment like this one has no separate migration job to run this as, so the
// app migrates itself on startup instead.
if (app.Environment.IsProduction())
{
    using var scope = app.Services.CreateScope();
    await scope.ServiceProvider.GetRequiredService<YouGDbContext>().Database.MigrateAsync();
}

app.Run();

// Exposed so WebApplicationFactory<Program> can bootstrap the API in-process for integration tests.
public partial class Program;
