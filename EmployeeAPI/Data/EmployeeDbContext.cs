using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Identity.EntityFrameworkCore;
using EmployeeAPI.Models;
using Microsoft.EntityFrameworkCore;

namespace EmployeeAPI.Data;

public sealed class EmployeeDbContext
    : IdentityDbContext<ApplicationUser, IdentityRole<Guid>, Guid>
{
    public EmployeeDbContext(DbContextOptions<EmployeeDbContext> options)
        : base(options)
    {
    }

    public DbSet<Employee> Employees => Set<Employee>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

        var employee = modelBuilder.Entity<Employee>();

        employee.HasKey(item => item.Id);
        employee.HasIndex(item => item.Email).IsUnique();
        employee.Property(item => item.FullName).HasMaxLength(120).IsRequired();
        employee
            .Property(item => item.Email)
            .HasMaxLength(254)
            .UseCollation("NOCASE")
            .IsRequired();
        employee
            .Property(item => item.MobileNumber)
            .HasMaxLength(30)
            .IsRequired();
        employee.Property(item => item.Department).HasMaxLength(100).IsRequired();
        employee.Property(item => item.Designation).HasMaxLength(100).IsRequired();
        employee.Property(item => item.JoiningDate).IsRequired();

        var user = modelBuilder.Entity<ApplicationUser>();
        user.HasOne<Employee>()
            .WithMany()
            .HasForeignKey(item => item.EmployeeId)
            .OnDelete(DeleteBehavior.SetNull);
        user.HasIndex(item => item.EmployeeId).IsUnique();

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
