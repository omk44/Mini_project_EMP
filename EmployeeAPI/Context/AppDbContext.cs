using Microsoft.EntityFrameworkCore;
using StaffSync.Models;

namespace StaffSync.Context;

public sealed class AppDbContext(DbContextOptions<AppDbContext> options)
    : DbContext(options)
{
    public DbSet<HR> HRs => Set<HR>();

    public DbSet<Employee> Employees => Set<Employee>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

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

        employee.HasData(
            new Employee
            {
                Id = Guid.Parse("00000000-0000-4000-8000-000000000001"),
                FullName = "Rahul",
                Email = "rahul@example.test",
                MobileNumber = "0000000001",
                Department = "Human Resources",
                Designation = "HR Associate",
                JoiningDate = new DateOnly(2024, 1, 15),
                IsActive = true,
            },
            new Employee
            {
                Id = Guid.Parse("00000000-0000-4000-8000-000000000002"),
                FullName = "Amit",
                Email = "amit@example.test",
                MobileNumber = "0000000002",
                Department = "Engineering",
                Designation = "Software Engineer",
                JoiningDate = new DateOnly(2024, 2, 1),
                IsActive = true,
            },
            new Employee
            {
                Id = Guid.Parse("00000000-0000-4000-8000-000000000003"),
                FullName = "Jay",
                Email = "jay@example.test",
                MobileNumber = "0000000003",
                Department = "Operations",
                Designation = "Operations Associate",
                JoiningDate = new DateOnly(2024, 3, 1),
                IsActive = true,
            }
        );
    }
}
