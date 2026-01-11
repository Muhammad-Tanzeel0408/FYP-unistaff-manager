import { PrismaClient } from '@prisma/client';
import { initializeSupabase, getSupabaseClient } from '../src/utils/supabase.util';

const prisma = new PrismaClient();

async function main() {
  console.log('Seeding database...');

  // Initialize Supabase
  try {
    await initializeSupabase();
  } catch (error) {
    console.error('Failed to initialize Supabase. Make sure SUPABASE_URL and SUPABASE_SERVICE_KEY are set.');
    throw error;
  }

  const supabase = getSupabaseClient();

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

  // Create Salary Structures
  const existingSalary1 = await prisma.salaryStructure.findFirst({
    where: { grade: 'BPS-21', isActive: true },
  });
  if (!existingSalary1) {
    await prisma.salaryStructure.create({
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

  const existingSalary2 = await prisma.salaryStructure.findFirst({
    where: { grade: 'BPS-18', isActive: true },
  });
  if (!existingSalary2) {
    await prisma.salaryStructure.create({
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

  console.log('Created salary structures');

  const defaultPassword = 'password123';

  // Create HR User in Supabase Auth and Prisma
  const hrEmail = 'hr@example.com';
  let hrSupabaseUser;
  
  // Check if user exists in Supabase
  const { data: existingUsers } = await supabase.auth.admin.listUsers();
  hrSupabaseUser = existingUsers?.users.find(u => u.email === hrEmail);

  if (!hrSupabaseUser) {
    const { data: authData, error } = await supabase.auth.admin.createUser({
      email: hrEmail,
      password: defaultPassword,
      email_confirm: true,
      user_metadata: { role: 'HR' },
    });
    if (error) {
      console.error('Error creating HR user in Supabase:', error);
    } else {
      hrSupabaseUser = authData.user;
    }
  }

  const hrUser = await prisma.user.upsert({
    where: { email: hrEmail },
    update: {
      supabaseUserId: hrSupabaseUser?.id,
    },
    create: {
      email: hrEmail,
      password: null,
      supabaseUserId: hrSupabaseUser?.id,
      role: 'HR',
      status: 'Active',
      isFirstLogin: false,
      designationId: desig3.id,
      departmentId: dept2.id,
      name: 'HR Manager',
      fatherName: 'HR Father',
      gender: 'Male',
      domicile: 'Karachi',
      cnic: '12345-1234567-2',
      mobileNumber: '03001234568',
      address: 'HR Department',
      employeeStatus: 'Active',
    },
  });

  // Create Director Accounts User
  const directorEmail = 'director@example.com';
  let directorSupabaseUser;
  
  const directorExisting = existingUsers?.users.find(u => u.email === directorEmail);
  if (!directorExisting) {
    const { data: authData, error } = await supabase.auth.admin.createUser({
      email: directorEmail,
      password: defaultPassword,
      email_confirm: true,
      user_metadata: { role: 'DIRECTOR_ACCOUNTS' },
    });
    if (error) {
      console.error('Error creating Director user in Supabase:', error);
    } else {
      directorSupabaseUser = authData.user;
    }
  } else {
    directorSupabaseUser = directorExisting;
  }

  const directorUser = await prisma.user.upsert({
    where: { email: directorEmail },
    update: {
      supabaseUserId: directorSupabaseUser?.id,
    },
    create: {
      email: directorEmail,
      password: null,
      supabaseUserId: directorSupabaseUser?.id,
      role: 'DIRECTOR_ACCOUNTS',
      status: 'Active',
      isFirstLogin: false,
      designationId: desig4.id,
      departmentId: dept3.id,
      name: 'Director Accounts',
      fatherName: 'Director Father',
      gender: 'Male',
      domicile: 'Karachi',
      cnic: '12345-1234567-3',
      mobileNumber: '03001234569',
      address: 'Accounts Department',
      employeeStatus: 'Active',
    },
  });

  // Create User for Employee
  const userEmail = 'user@example.com';
  let userSupabaseUser;
  
  const userExisting = existingUsers?.users.find(u => u.email === userEmail);
  if (!userExisting) {
    const { data: authData, error } = await supabase.auth.admin.createUser({
      email: userEmail,
      password: defaultPassword,
      email_confirm: true,
      user_metadata: { role: 'USER' },
    });
    if (error) {
      console.error('Error creating User in Supabase:', error);
    } else {
      userSupabaseUser = authData.user;
    }
  } else {
    userSupabaseUser = userExisting;
  }

  const userEmployee = await prisma.user.upsert({
    where: { email: userEmail },
    update: {
      supabaseUserId: userSupabaseUser?.id,
    },
    create: {
      email: userEmail,
      password: null,
      supabaseUserId: userSupabaseUser?.id,
      role: 'USER',
      status: 'Active',
      isFirstLogin: false,
      designationId: desig2.id,
      departmentId: dept1.id,
      name: 'John Doe',
      fatherName: 'Jane Doe',
      gender: 'Male',
      domicile: 'Karachi',
      cnic: '12345-1234567-1',
      dateOfBirth: new Date('1990-01-15'),
      dateOfJoining: new Date('2020-01-01'),
      mobileNumber: '03001234567',
      address: '123 Main Street, Karachi',
      employeeStatus: 'Active',
    },
  });

  // Create Designation History for User Employee
  const existingHistory = await prisma.designationHistory.findFirst({
    where: { userId: userEmployee.id, isCurrent: true },
  });
  if (!existingHistory) {
    await prisma.designationHistory.create({
      data: {
        userId: userEmployee.id,
        designationId: desig2.id,
        scale: desig2.scale,
        promotionDate: userEmployee.dateOfJoining || new Date(),
        isCurrent: true,
      },
    });
  }

  console.log('Created users');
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
