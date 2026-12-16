using Microsoft.EntityFrameworkCore;
using StaffSync.Models;

namespace StaffSync.Context;

public sealed class AppDbContext(DbContextOptions<AppDbContext> options)
    : DbContext(options)
{
    public DbSet<HR> HRs => Set<HR>();

    public DbSet<Employee> Employees => Set<Employee>();
    public DbSet<RefreshSession> RefreshSessions => Set<RefreshSession>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

        var session = modelBuilder.Entity<RefreshSession>();
        session.HasIndex(item => item.TokenHash).IsUnique();
        session.Property(item => item.TokenHash).IsConcurrencyToken();
        session.HasIndex(item => item.ExpiresUtc);

        var hr = modelBuilder.Entity<HR>();
        hr.HasKey(item => item.Id);
        hr.HasIndex(item => item.Email).IsUnique();
        hr.Property(item => item.FullName).HasMaxLength(120).IsRequired();
        hr.Property(item => item.Email).HasMaxLength(254).UseCollation("NOCASE").IsRequired();
        hr.Property(item => item.MobileNumber).HasMaxLength(30).IsRequired();
        hr.Property(item => item.PasswordHash).IsRequired();

        var employee = modelBuilder.Entity<Employee>();
        employee.HasKey(item => item.Id);
        employee.HasIndex(item => item.Email).IsUnique();
        employee.Property(item => item.FullName).HasMaxLength(120).IsRequired();
        employee
            .Property(item => item.Email)
            .HasMaxLength(254)
            .UseCollation("NOCASE")
            .IsRequired();
        employee.Property(item => item.MobileNumber).HasMaxLength(30).IsRequired();
        employee.Property(item => item.Department).HasMaxLength(100).IsRequired();
        employee.Property(item => item.Designation).HasMaxLength(100).IsRequired();
        employee.Property(item => item.JoiningDate).IsRequired();
        employee.Property(item => item.PasswordHash);
        employee.HasIndex(item => item.CreatedByHRId);
    }
}
