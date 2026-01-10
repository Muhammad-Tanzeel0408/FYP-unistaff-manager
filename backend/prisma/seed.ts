import { PrismaClient } from '@prisma/client';
import * as bcrypt from 'bcrypt';

const prisma = new PrismaClient();

async function main() {
  console.log('Seeding database...');

  // Create Departments
  const dept1 = await prisma.department.upsert({
    where: { name: 'Computer Science' },
    update: {},
    create: {
      name: 'Computer Science',
      type: 'Academic',
      status: 'Active',
    },
  });

  const dept2 = await prisma.department.upsert({
    where: { name: 'Human Resources' },
    update: {},
    create: {
      name: 'Human Resources',
      type: 'Administrative',
      status: 'Active',
    },
  });

  const dept3 = await prisma.department.upsert({
    where: { name: 'Accounts' },
    update: {},
    create: {
      name: 'Accounts',
      type: 'Administrative',
      status: 'Active',
    },
  });

  console.log('Created departments');

  // Create Designations
  const desig1 = await prisma.designation.upsert({
    where: { name: 'Professor' },
    update: {},
    create: {
      name: 'Professor',
      scale: 'BPS-21',
      status: 'Active',
    },
  });

  const desig2 = await prisma.designation.upsert({
    where: { name: 'Assistant Professor' },
    update: {},
    create: {
      name: 'Assistant Professor',
      scale: 'BPS-18',
      status: 'Active',
    },
  });

  const desig3 = await prisma.designation.upsert({
    where: { name: 'HR Manager' },
    update: {},
    create: {
      name: 'HR Manager',
      scale: 'BPS-18',
      status: 'Active',
    },
  });

  const desig4 = await prisma.designation.upsert({
    where: { name: 'Accounts Manager' },
    update: {},
    create: {
      name: 'Accounts Manager',
      scale: 'BPS-18',
      status: 'Active',
    },
  });

  console.log('Created designations');

  // Create Salary Masters
  const existingSalary1 = await prisma.salaryMaster.findFirst({
    where: { grade: 'BPS-21', isActive: true },
  });
  if (!existingSalary1) {
    await prisma.salaryMaster.create({
      data: {
        grade: 'BPS-21',
        basic: 150000,
        allowances: 50000,
        deductions: 10000,
        effectiveAt: new Date('2024-01-01'),
        isActive: true,
      },
    });
  }

  const existingSalary2 = await prisma.salaryMaster.findFirst({
    where: { grade: 'BPS-18', isActive: true },
  });
  if (!existingSalary2) {
    await prisma.salaryMaster.create({
      data: {
        grade: 'BPS-18',
        basic: 100000,
        allowances: 30000,
        deductions: 7000,
        effectiveAt: new Date('2024-01-01'),
        isActive: true,
      },
    });
  }

  console.log('Created salary masters');

  // Hash passwords
  const defaultPassword = await bcrypt.hash('password123', 10);

  // Create HR User
  await prisma.user.upsert({
    where: { email: 'hr@example.com' },
    update: {},
    create: {
      email: 'hr@example.com',
      password: defaultPassword,
      role: 'HR',
      status: 'Active',
      isFirstLogin: false,
    },
  });

  // Create Director Accounts User
  await prisma.user.upsert({
    where: { email: 'director@example.com' },
    update: {},
    create: {
      email: 'director@example.com',
      password: defaultPassword,
      role: 'DIRECTOR_ACCOUNTS',
      status: 'Active',
      isFirstLogin: false,
    },
  });

  // Create User for Employee first
  const userEmployee = await prisma.user.upsert({
    where: { email: 'user@example.com' },
    update: {},
    create: {
      email: 'user@example.com',
      password: defaultPassword,
      role: 'USER',
      status: 'Active',
      isFirstLogin: false,
    },
  });

  // Create Employee with User (check if employee already exists for this user)
  let employee = await prisma.employee.findFirst({
    where: { userId: userEmployee.id },
  });

  if (!employee) {
    employee = await prisma.employee.create({
      data: {
        name: 'John Doe',
        fatherName: 'Jane Doe',
        gender: 'Male',
        designationId: desig2.id,
        departmentId: dept1.id,
        userId: userEmployee.id,
        domicile: 'Karachi',
        cnic: '12345-1234567-1',
        dateOfBirth: new Date('1990-01-15'),
        dateOfJoining: new Date('2020-01-01'),
        mobileNumber: '03001234567',
        address: '123 Main Street, Karachi',
        employeeStatus: 'Active',
        status: 'Active',
        role: 'USER',
      },
    });
  }

  // Create Designation History for Employee
  const existingHistory = await prisma.designationHistory.findFirst({
    where: { employeeId: employee.id, isCurrent: true },
  });
  if (!existingHistory) {
    await prisma.designationHistory.create({
      data: {
        employeeId: employee.id,
        designationId: employee.designationId,
        scale: desig2.scale,
        promotionDate: employee.dateOfJoining || new Date(),
        isCurrent: true,
      },
    });
  }

  console.log('Created users and employees');
  console.log('Seeding completed!');
  console.log('\nSample accounts:');
  console.log('HR: hr@example.com / password123');
  console.log('Director: director@example.com / password123');
  console.log('User: user@example.com / password123');
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
