using StaffSync.Models;

namespace StaffSync.Interfaces;

public interface IHRRepository
{
    Task<HR?> GetByIdAsync(Guid id, CancellationToken cancellationToken);

    Task<HR?> GetByEmailAsync(string email, CancellationToken cancellationToken);

    Task<bool> EmailExistsAsync(
        string email,
        Guid? excludedId,
        CancellationToken cancellationToken
    );

    Task AddAsync(HR hr, CancellationToken cancellationToken);

    Task SaveChangesAsync(CancellationToken cancellationToken);
}
