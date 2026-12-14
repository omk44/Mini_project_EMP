using Microsoft.AspNetCore.Diagnostics;
using Microsoft.AspNetCore.Mvc;
using StaffSync.Exceptions;

namespace StaffSync.Middleware;

public sealed class ExceptionMiddleware(
    ILogger<ExceptionMiddleware> logger
) : IExceptionHandler
{
    public async ValueTask<bool> TryHandleAsync(
        HttpContext httpContext,
        Exception exception,
        CancellationToken cancellationToken
    )
    {
        var (statusCode, title) = exception switch
        {
            NotFoundException => (StatusCodes.Status404NotFound, "Not Found"),
            ConflictException => (StatusCodes.Status409Conflict, "Conflict"),
            ArgumentException => (StatusCodes.Status400BadRequest, "Bad Request"),
            _ => (0, string.Empty),
        };

        if (statusCode == 0)
        {
            logger.LogError(
                exception,
                "Unhandled API exception for {Path}",
                httpContext.Request.Path
            );
            return false;
        }

        logger.LogWarning(
            exception,
            "Handled API exception {Title} for {Path}",
            title,
            httpContext.Request.Path
        );
        httpContext.Response.StatusCode = statusCode;
        await httpContext.Response.WriteAsJsonAsync(
            new ProblemDetails
            {
                Status = statusCode,
                Title = title,
                Detail = exception.Message,
                Instance = httpContext.Request.Path,
            },
            cancellationToken
        );
        return true;
    }
}
