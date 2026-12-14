using Microsoft.EntityFrameworkCore;
using StaffSync.Context;
using StaffSync.Models;
using StaffSync.Interfaces;

namespace StaffSync.Repositories;

public sealed class HRRepository(AppDbContext dbContext) : IHRRepository
{
    public Task<HR?> GetByIdAsync(Guid id, CancellationToken cancellationToken) =>
        dbContext.HRs.FirstOrDefaultAsync(hr => hr.Id == id, cancellationToken);

    public Task<HR?> GetByEmailAsync(
        string email,
        CancellationToken cancellationToken
    ) =>
        dbContext.HRs.FirstOrDefaultAsync(
            hr => hr.Email == email,
            cancellationToken
        );

    public Task<bool> EmailExistsAsync(
        string email,
        Guid? excludedId,
        CancellationToken cancellationToken
    ) =>
        dbContext.HRs.AnyAsync(
            hr => hr.Email == email && (excludedId == null || hr.Id != excludedId),
            cancellationToken
        );

    public async Task AddAsync(HR hr, CancellationToken cancellationToken) =>
        await dbContext.HRs.AddAsync(hr, cancellationToken);

    public Task SaveChangesAsync(CancellationToken cancellationToken) =>
        dbContext.SaveChangesAsync(cancellationToken);
}
