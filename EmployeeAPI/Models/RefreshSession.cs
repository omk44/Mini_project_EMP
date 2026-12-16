namespace StaffSync.Models;

// One row per sign-in. Rotation replaces the hash, never the session deadline.
public sealed class RefreshSession
{
    public Guid Id { get; set; }
    public Guid UserId { get; set; }
    public required string AccountType { get; set; }
    public required string TokenHash { get; set; }
    public DateTime ExpiresUtc { get; set; }
}
