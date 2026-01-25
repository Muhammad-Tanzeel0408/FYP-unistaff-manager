import { PrismaClient, LeaveStatus, DeductionType } from '@prisma/client';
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

  const desig5 = await prisma.designation.upsert({
    where: { name: 'In-Charge' },
    update: {},
    create: {
      name: 'In-Charge',
      scale: 'BPS-19',
      status: 'Active',
    },
  });

  const desig6 = await prisma.designation.upsert({
    where: { name: 'Vice Chancellor' },
    update: {},
    create: {
      name: 'Vice Chancellor',
      scale: 'BPS-22',
      status: 'Active',
    },
  });

  console.log('Created designations');

  // Create Grades
  const gradeBPS18 = await prisma.grades.upsert({
    where: { name: 'BPS-18' },
    update: {},
    create: { name: 'BPS-18' },
  });

  const gradeBPS19 = await prisma.grades.upsert({
    where: { name: 'BPS-19' },
    update: {},
    create: { name: 'BPS-19' },
  });

  const gradeBPS21 = await prisma.grades.upsert({
    where: { name: 'BPS-21' },
    update: {},
    create: { name: 'BPS-21' },
  });

  const gradeBPS22 = await prisma.grades.upsert({
    where: { name: 'BPS-22' },
    update: {},
    create: { name: 'BPS-22' },
  });

  console.log('Created grades');

  // Create Salary Structures with Allowances (grade-based templates, userId is null)
  const existingSalary1 = await prisma.salaryStructure.findFirst({
    where: { gradeId: gradeBPS21.id, userId: null, isActive: true },
  });
  let salary1: any;
  if (!existingSalary1) {
    salary1 = await prisma.salaryStructure.create({
      data: {
        gradeId: gradeBPS21.id,
        basic: 150000,
        effectiveAt: new Date('2024-01-01'),
        isActive: true,
      },
    });

    // Create allowances for BPS-21
    await prisma.allowance.createMany({
      data: [
        {
          salaryStructureId: salary1.id,
          name: 'House Rent Allowance',
          amount: 30000,
          isPercentage: false,
        },
        {
          salaryStructureId: salary1.id,
          name: 'Medical Allowance',
          amount: 15000,
          isPercentage: false,
        },
        {
          salaryStructureId: salary1.id,
          name: 'Transport Allowance',
          amount: 5000,
          isPercentage: false,
        },
      ],
    });

    // Create deductions for BPS-21
    await prisma.salaryDeduction.createMany({
      data: [
        {
          salaryStructureId: salary1.id,
          type: DeductionType.Tax,
          name: 'Income Tax',
          amount: 10,
          isPercentage: true,
        },
        {
          salaryStructureId: salary1.id,
          type: DeductionType.ProvidentFund,
          name: 'General Provident Fund (GPF)',
          amount: 5,
          isPercentage: true,
        },
        {
          salaryStructureId: salary1.id,
          type: DeductionType.ProvidentFund,
          name: 'Benevolent Fund',
          amount: 2,
          isPercentage: true,
        },
        {
          salaryStructureId: salary1.id,
          type: DeductionType.Other,
          name: 'Group Insurance',
          amount: 500,
          isPercentage: false,
        },
        {
          salaryStructureId: salary1.id,
          type: DeductionType.Other,
          name: 'Professional Tax',
          amount: 200,
          isPercentage: false,
        },
      ],
    });
  } else {
    salary1 = existingSalary1;
  }

  const existingSalary2 = await prisma.salaryStructure.findFirst({
    where: { gradeId: gradeBPS18.id, userId: null, isActive: true },
  });
  let salary2: any;
  if (!existingSalary2) {
    salary2 = await prisma.salaryStructure.create({
      data: {
        gradeId: gradeBPS18.id,
        basic: 100000,
        effectiveAt: new Date('2024-01-01'),
        isActive: true,
      },
    });

    // Create allowances for BPS-18
    await prisma.allowance.createMany({
      data: [
        {
          salaryStructureId: salary2.id,
          name: 'House Rent Allowance',
          amount: 20000,
          isPercentage: false,
        },
        {
          salaryStructureId: salary2.id,
          name: 'Medical Allowance',
          amount: 8000,
          isPercentage: false,
        },
        {
          salaryStructureId: salary2.id,
          name: 'Transport Allowance',
          amount: 2000,
          isPercentage: false,
        },
      ],
    });

    // Create deductions for BPS-18
    await prisma.salaryDeduction.createMany({
      data: [
        {
          salaryStructureId: salary2.id,
          type: DeductionType.Tax,
          name: 'Income Tax',
          amount: 10,
          isPercentage: true,
        },
        {
          salaryStructureId: salary2.id,
          type: DeductionType.ProvidentFund,
          name: 'General Provident Fund (GPF)',
          amount: 5,
          isPercentage: true,
        },
        {
          salaryStructureId: salary2.id,
          type: DeductionType.ProvidentFund,
          name: 'Benevolent Fund',
          amount: 2,
          isPercentage: true,
        },
        {
          salaryStructureId: salary2.id,
          type: DeductionType.Other,
          name: 'Group Insurance',
          amount: 500,
          isPercentage: false,
        },
        {
          salaryStructureId: salary2.id,
          type: DeductionType.Other,
          name: 'Professional Tax',
          amount: 200,
          isPercentage: false,
        },
      ],
    });
  } else {
    salary2 = existingSalary2;
  }

  const existingSalary3 = await prisma.salaryStructure.findFirst({
    where: { gradeId: gradeBPS19.id, userId: null, isActive: true },
  });
  let salary3: any;
  if (!existingSalary3) {
    salary3 = await prisma.salaryStructure.create({
      data: {
        gradeId: gradeBPS19.id,
        basic: 120000,
        effectiveAt: new Date('2024-01-01'),
        isActive: true,
      },
    });

    // Create allowances for BPS-19
    await prisma.allowance.createMany({
      data: [
        {
          salaryStructureId: salary3.id,
          name: 'House Rent Allowance',
          amount: 25000,
          isPercentage: false,
        },
        {
          salaryStructureId: salary3.id,
          name: 'Medical Allowance',
          amount: 8000,
          isPercentage: false,
        },
        {
          salaryStructureId: salary3.id,
          name: 'Transport Allowance',
          amount: 2000,
          isPercentage: false,
        },
      ],
    });

    // Create deductions for BPS-19
    await prisma.salaryDeduction.createMany({
      data: [
        {
          salaryStructureId: salary3.id,
          type: DeductionType.Tax,
          name: 'Income Tax',
          amount: 10,
          isPercentage: true,
        },
        {
          salaryStructureId: salary3.id,
          type: DeductionType.ProvidentFund,
          name: 'General Provident Fund (GPF)',
          amount: 5,
          isPercentage: true,
        },
        {
          salaryStructureId: salary3.id,
          type: DeductionType.ProvidentFund,
          name: 'Benevolent Fund',
          amount: 2,
          isPercentage: true,
        },
        {
          salaryStructureId: salary3.id,
          type: DeductionType.Other,
          name: 'Group Insurance',
          amount: 500,
          isPercentage: false,
        },
        {
          salaryStructureId: salary3.id,
          type: DeductionType.Other,
          name: 'Professional Tax',
          amount: 200,
          isPercentage: false,
        },
      ],
    });
  } else {
    salary3 = existingSalary3;
  }

  const existingSalary4 = await prisma.salaryStructure.findFirst({
    where: { gradeId: gradeBPS22.id, userId: null, isActive: true },
  });
  let salary4: any;
  if (!existingSalary4) {
    salary4 = await prisma.salaryStructure.create({
      data: {
        gradeId: gradeBPS22.id,
        basic: 200000,
        effectiveAt: new Date('2024-01-01'),
        isActive: true,
      },
    });

    // Create allowances for BPS-22
    await prisma.allowance.createMany({
      data: [
        {
          salaryStructureId: salary4.id,
          name: 'House Rent Allowance',
          amount: 40000,
          isPercentage: false,
        },
        {
          salaryStructureId: salary4.id,
          name: 'Medical Allowance',
          amount: 20000,
          isPercentage: false,
        },
        {
          salaryStructureId: salary4.id,
          name: 'Transport Allowance',
          amount: 10000,
          isPercentage: false,
        },
      ],
    });

    // Create deductions for BPS-22
    await prisma.salaryDeduction.createMany({
      data: [
        {
          salaryStructureId: salary4.id,
          type: DeductionType.Tax,
          name: 'Income Tax',
          amount: 10,
          isPercentage: true,
        },
        {
          salaryStructureId: salary4.id,
          type: DeductionType.ProvidentFund,
          name: 'General Provident Fund (GPF)',
          amount: 5,
          isPercentage: true,
        },
        {
          salaryStructureId: salary4.id,
          type: DeductionType.ProvidentFund,
          name: 'Benevolent Fund',
          amount: 2,
          isPercentage: true,
        },
        {
          salaryStructureId: salary4.id,
          type: DeductionType.Other,
          name: 'Group Insurance',
          amount: 500,
          isPercentage: false,
        },
        {
          salaryStructureId: salary4.id,
          type: DeductionType.Other,
          name: 'Professional Tax',
          amount: 200,
          isPercentage: false,
        },
      ],
    });
  } else {
    salary4 = existingSalary4;
  }

  console.log('Created salary structures with allowances and deductions');

  // Create Leave Types
  const earnedLeave = await prisma.leaveType.upsert({
    where: { name: 'Earned Leave' },
    update: {},
    create: {
      name: 'Earned Leave',
    },
  });

  const casualLeave = await prisma.leaveType.upsert({
    where: { name: 'Casual Leave' },
    update: {},
    create: {
      name: 'Casual Leave',
    },
  });

  const sickLeave = await prisma.leaveType.upsert({
    where: { name: 'Sick Leave' },
    update: {},
    create: {
      name: 'Sick Leave',
    },
  });

  const studyLeave = await prisma.leaveType.upsert({
    where: { name: 'Study Leave' },
    update: {},
    create: {
      name: 'Study Leave',
    },
  });

  const maternityLeave = await prisma.leaveType.upsert({
    where: { name: 'Maternity Leave' },
    update: {},
    create: {
      name: 'Maternity Leave',
    },
  });

  const dutyLeave = await prisma.leaveType.upsert({
    where: { name: 'Duty Leave' },
    update: {},
    create: {
      name: 'Duty Leave',
    },
  });

  const disabilityLeave = await prisma.leaveType.upsert({
    where: { name: 'Disability Leave' },
    update: {},
    create: {
      name: 'Disability Leave',
    },
  });

  const extraordinaryLeave = await prisma.leaveType.upsert({
    where: { name: 'Extraordinary Leave' },
    update: {},
    create: {
      name: 'Extraordinary Leave',
    },
  });

  const specialLeave = await prisma.leaveType.upsert({
    where: { name: 'Special Leave' },
    update: {},
    create: {
      name: 'Special Leave',
    },
  });

  const foreignServiceLeave = await prisma.leaveType.upsert({
    where: { name: 'Foreign Service Leave' },
    update: {},
    create: {
      name: 'Foreign Service Leave',
    },
  });

  const sabbaticalLeave = await prisma.leaveType.upsert({
    where: { name: 'Sabbatical Leave' },
    update: {},
    create: {
      name: 'Sabbatical Leave',
    },
  });

  const summerLeave = await prisma.leaveType.upsert({
    where: { name: 'Summer Leave' },
    update: {},
    create: {
      name: 'Summer Leave',
    },
  });

  console.log('Created leave types');

  // Create Leave Policies based on the provided table
  const leavePolicies = [
    // Earned Leave
    { leaveType: earnedLeave, roleId: 'Teacher', noOfDays: 3, eligibility: 'Faculty', departmentType: 'Academic' },
    { leaveType: earnedLeave, roleId: 'HR', noOfDays: 4, eligibility: 'Non-Faculty', departmentType: 'Administrative' },
    
    // Casual Leave
    { leaveType: casualLeave, roleId: 'Teacher', noOfDays: 20, eligibility: 'For All Employees', departmentType: 'For All Department Types' },
    { leaveType: casualLeave, roleId: 'HR', noOfDays: 20, eligibility: 'For All Employees', departmentType: 'For All Department Types' },
    { leaveType: casualLeave, roleId: 'Registrar', noOfDays: 20, eligibility: 'For All Employees', departmentType: 'For All Department Types' },
    
    // Sick Leave
    { leaveType: sickLeave, roleId: 'Teacher', noOfDays: 365, eligibility: 'For All Employees', departmentType: 'For All Department Types' },
    { leaveType: sickLeave, roleId: 'HR', noOfDays: 365, eligibility: 'For All Employees', departmentType: 'For All Department Types' },
    { leaveType: sickLeave, roleId: 'Registrar', noOfDays: 365, eligibility: 'For All Employees', departmentType: 'For All Department Types' },
    
    // Study Leave
    { leaveType: studyLeave, roleId: 'Teacher', noOfDays: 1460, eligibility: 'Faculty', departmentType: 'Academic' },
    
    // Maternity Leave
    { leaveType: maternityLeave, roleId: 'Teacher', noOfDays: 92, eligibility: 'For All Employees', departmentType: 'For All Department Types' },
    { leaveType: maternityLeave, roleId: 'HR', noOfDays: 92, eligibility: 'For All Employees', departmentType: 'For All Department Types' },
    { leaveType: maternityLeave, roleId: 'Registrar', noOfDays: 92, eligibility: 'For All Employees', departmentType: 'For All Department Types' },
    
    // Duty Leave (no specific days mentioned in table)
    { leaveType: dutyLeave, roleId: 'Teacher', noOfDays: 30, eligibility: 'For All Employees', departmentType: 'For All Department Types' },
    { leaveType: dutyLeave, roleId: 'HR', noOfDays: 30, eligibility: 'For All Employees', departmentType: 'For All Department Types' },
    { leaveType: dutyLeave, roleId: 'Registrar', noOfDays: 30, eligibility: 'For All Employees', departmentType: 'For All Department Types' },
    
    // Disability Leave
    { leaveType: disabilityLeave, roleId: 'Teacher', noOfDays: 182, eligibility: 'For All Employees', departmentType: 'For All Department Types' },
    { leaveType: disabilityLeave, roleId: 'HR', noOfDays: 182, eligibility: 'For All Employees', departmentType: 'For All Department Types' },
    { leaveType: disabilityLeave, roleId: 'Registrar', noOfDays: 182, eligibility: 'For All Employees', departmentType: 'For All Department Types' },
    
    // Extraordinary Leave
    { leaveType: extraordinaryLeave, roleId: 'Teacher', noOfDays: 2190, eligibility: 'For All Employees', departmentType: 'For All Department Types' },
    { leaveType: extraordinaryLeave, roleId: 'HR', noOfDays: 2190, eligibility: 'For All Employees', departmentType: 'For All Department Types' },
    { leaveType: extraordinaryLeave, roleId: 'Registrar', noOfDays: 2190, eligibility: 'For All Employees', departmentType: 'For All Department Types' },
    
    // Special Leave
    { leaveType: specialLeave, roleId: 'Teacher', noOfDays: 62, eligibility: 'For All Employees', departmentType: 'For All Department Types' },
    { leaveType: specialLeave, roleId: 'HR', noOfDays: 62, eligibility: 'For All Employees', departmentType: 'For All Department Types' },
    { leaveType: specialLeave, roleId: 'Registrar', noOfDays: 62, eligibility: 'For All Employees', departmentType: 'For All Department Types' },
    
    // Foreign Service Leave
    { leaveType: foreignServiceLeave, roleId: 'Teacher', noOfDays: 2190, eligibility: 'Faculty', departmentType: 'Academic' },
    { leaveType: foreignServiceLeave, roleId: 'HR', noOfDays: 2190, eligibility: 'Non-Faculty', departmentType: 'Administrative' },
    
    // Sabbatical Leave
    { leaveType: sabbaticalLeave, roleId: 'Teacher', noOfDays: 273, eligibility: 'Faculty', departmentType: 'Academic' },
    
    // Summer Leave
    { leaveType: summerLeave, roleId: 'Teacher', noOfDays: 92, eligibility: 'Faculty', departmentType: 'Academic' },
    { leaveType: summerLeave, roleId: 'HR', noOfDays: 92, eligibility: 'For All Employees', departmentType: 'Management' },
    { leaveType: summerLeave, roleId: 'Registrar', noOfDays: 92, eligibility: 'For All Employees', departmentType: 'Management' },
  ];

  for (const policy of leavePolicies) {
    const existingPolicy = await prisma.leavePolicy.findFirst({
      where: { 
        leaveTypeId: policy.leaveType.id, 
      },
    });
    
    if (!existingPolicy) {
      await prisma.leavePolicy.create({
        data: {
          leaveTypeId: policy.leaveType.id,
          noOfDays: policy.noOfDays,
          eligibility: policy.eligibility,
          departmentType: 'Administrative',
          isForMale: policy.leaveType.name === 'Maternity Leave' ? false : true,
          isForFemale: true,
          canBeShortLeave: true,
          canBeFullLeave: true,
          isFullPaid: policy.leaveType.name === 'Extraordinary Leave' ? false : true,
          isHalfPaid: policy.leaveType.name === 'Extraordinary Leave' ? true : false,
        },
      });
    }
  }

  console.log('Created leave policies');

  const defaultPassword = 'password123';

  // Create HR User in Supabase Auth and Prisma
  const hrEmail = 'shayanahmed393@gmail.com';
  let hrSupabaseUser: any;
  
  // Check if user exists in Supabase
  const { data: existingUsers } = await supabase.auth.admin.listUsers();
  hrSupabaseUser = existingUsers?.users.find((u: any) => u.email === hrEmail);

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
      supabaseUserId: hrSupabaseUser?.id,
      role: 'DirectorAccounts',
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
  let directorSupabaseUser: any;
  
  const directorExisting = existingUsers?.users.find((u: any) => u.email === directorEmail);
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
      supabaseUserId: directorSupabaseUser?.id,
      role: 'Registrar',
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
  const userEmail = 'tom@app.com';
  let userSupabaseUser: any;
  
  const userExisting = existingUsers?.users.find((u: any) => u.email === userEmail);
  if (!userExisting) {
    const { data: authData, error } = await supabase.auth.admin.createUser({
      email: userEmail,
      password: defaultPassword,
      email_confirm: true,
      user_metadata: { role: 'Teacher' },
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
      supabaseUserId: userSupabaseUser?.id,
      role: 'Teacher',
      status: 'Active',
      isFirstLogin: false,
      designationId: desig2.id,
      departmentId: dept1.id,
      name: 'Tom Doe',
      fatherName: 'John Doe',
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

  // Create User for HOD
  const hodEmail = 'ahmed@app.com';
  let hodSupabaseUser: any;
  
  const hodExisting = existingUsers?.users.find((u: any) => u.email === hodEmail);
  if (!hodExisting) {
    const { data: authData, error } = await supabase.auth.admin.createUser({
      email: hodEmail,
      password: defaultPassword,
      email_confirm: true,
      user_metadata: { role: 'HOD' },
    });
    if (error) {
      console.error('Error creating User in Supabase:', error);
    } else {
      hodSupabaseUser = authData.user;
    }
  } else {
    hodSupabaseUser = hodExisting;
  }

  const hodEmployee = await prisma.user.upsert({
    where: { email: hodEmail },
    update: {
      supabaseUserId: hodSupabaseUser?.id,
    },
    create: {
      email: hodEmail,
      supabaseUserId: hodSupabaseUser?.id,
      role: 'HOD',
      status: 'Active',
      isFirstLogin: false,
      designationId: desig2.id,
      departmentId: dept1.id,
      name: 'Ahmed Khan',
      fatherName: 'Khan Father',
      gender: 'Male',
      domicile: 'Karachi',
      cnic: '12345-1234567-4',
      dateOfBirth: new Date('1985-03-20'),
      dateOfJoining: new Date('2018-01-01'),
      mobileNumber: '03001234570',
      address: '456 University Road, Karachi',
      employeeStatus: 'Active',
    },
  });

  // Create User for IC (In-Charge)
  const icEmail = 'ali@app.com';
  let icSupabaseUser: any;
  
  const icExisting = existingUsers?.users.find((u: any) => u.email === icEmail);
  if (!icExisting) {
    const { data: authData, error } = await supabase.auth.admin.createUser({
      email: icEmail,
      password: defaultPassword,
      email_confirm: true,
      user_metadata: { role: 'IC' },
    });
    if (error) {
      console.error('Error creating IC user in Supabase:', error);
    } else {
      icSupabaseUser = authData.user;
    }
  } else {
    icSupabaseUser = icExisting;
  }

  const icEmployee = await prisma.user.upsert({
    where: { email: icEmail },
    update: {
      supabaseUserId: icSupabaseUser?.id,
    },
    create: {
      email: icEmail,
      supabaseUserId: icSupabaseUser?.id,
      role: 'IC',
      status: 'Active',
      isFirstLogin: false,
      designationId: desig5.id,
      departmentId: dept1.id,
      name: 'Ali Hassan',
      fatherName: 'Hassan Father',
      gender: 'Male',
      domicile: 'Lahore',
      cnic: '12345-1234567-5',
      dateOfBirth: new Date('1982-07-10'),
      dateOfJoining: new Date('2015-01-01'),
      mobileNumber: '03001234571',
      address: '789 Main Boulevard, Lahore',
      employeeStatus: 'Active',
    },
  });

  // Create User for VC (Vice Chancellor)
  const vcEmail = 'sam@app.com';
  let vcSupabaseUser: any;
  
  const vcExisting = existingUsers?.users.find((u: any) => u.email === vcEmail);
  if (!vcExisting) {
    const { data: authData, error } = await supabase.auth.admin.createUser({
      email: vcEmail,
      password: defaultPassword,
      email_confirm: true,
      user_metadata: { role: 'VC' },
    });
    if (error) {
      console.error('Error creating VC user in Supabase:', error);
    } else {
      vcSupabaseUser = authData.user;
    }
  } else {
    vcSupabaseUser = vcExisting;
  }

  const vcEmployee = await prisma.user.upsert({
    where: { email: vcEmail },
    update: {
      supabaseUserId: vcSupabaseUser?.id,
    },
    create: {
      email: vcEmail,
      supabaseUserId: vcSupabaseUser?.id,
      role: 'VC',
      status: 'Active',
      isFirstLogin: false,
      designationId: desig6.id,
      departmentId: dept1.id,
      name: 'Sam Wilson',
      fatherName: 'Wilson Father',
      gender: 'Male',
      domicile: 'Islamabad',
      cnic: '12345-1234567-6',
      dateOfBirth: new Date('1975-12-05'),
      dateOfJoining: new Date('2010-01-01'),
      mobileNumber: '03001234572',
      address: '321 Executive Avenue, Islamabad',
      employeeStatus: 'Active',
    },
  });

  // Create Designation History for all employees
  const employeeDesignations = [
    { employee: userEmployee, designation: desig2 },
    { employee: hrUser, designation: desig3 },
    { employee: directorUser, designation: desig4 },
    { employee: hodEmployee, designation: desig2 },
    { employee: icEmployee, designation: desig5 },
    { employee: vcEmployee, designation: desig6 }
  ];
  
  for (const { employee, designation } of employeeDesignations) {
    const existingHistory = await prisma.designationHistory.findFirst({
      where: { userId: employee.id, isCurrent: true },
    });
    if (!existingHistory) {
      await prisma.designationHistory.create({
        data: {
          userId: employee.id,
          designationId: designation.id,
          scale: designation.scale,
          promotionDate: employee.dateOfJoining || new Date(),
          isCurrent: true,
        },
      });
    }
  }

  console.log('Created users');

  // Create some sample leave requests
  const sampleLeaveRequests = [
    {
      userId: userEmployee.id,
      leaveTypeId: casualLeave.id,
      fromDate: new Date('2024-02-15'),
      toDate: new Date('2024-02-17'),
      reason: 'Personal work',
      status: LeaveStatus.Pending,
      currentApprover: 'HOD',
    },
    {
      userId: hodEmployee.id,
      leaveTypeId: earnedLeave.id,
      fromDate: new Date('2024-03-01'),
      toDate: new Date('2024-03-03'),
      reason: 'Family function',
      status: LeaveStatus.Approved,
      currentApprover: null,
    },
    {
      userId: userEmployee.id,
      leaveTypeId: sickLeave.id,
      fromDate: new Date('2024-01-20'),
      toDate: new Date('2024-01-22'),
      reason: 'Medical treatment',
      status: LeaveStatus.Approved,
      currentApprover: null,
    },
  ];

  for (const leaveRequest of sampleLeaveRequests) {
    const existingLeave = await prisma.leaveRequest.findFirst({
      where: {
        userId: leaveRequest.userId,
        fromDate: leaveRequest.fromDate,
        toDate: leaveRequest.toDate,
      },
    });

    if (!existingLeave) {
      await prisma.leaveRequest.create({
        data: leaveRequest,
      });
    }
  }

  console.log('Created sample leave requests');

  // Create some sample notifications
  const sampleNotifications = [
    {
      userId: hrUser.id,
      title: 'Sample Notification on seed',
      body: `${userEmployee.name} has applied for Casual Leave from 2024-02-15 to 2024-02-17`,
      isRead: false,
    },
    {
      userId: userEmployee.id,
      title: 'Sample Notification on seed',
      body: 'Your Sick Leave request from 2024-01-20 to 2024-01-22 has been approved',
      isRead: true,
    },
    {
      userId: hodEmployee.id,
      title: 'Sample Notification on seed',
      body: 'Your Earned Leave request from 2024-03-01 to 2024-03-03 has been approved',
      isRead: false,
    },
  ];

  for (const notification of sampleNotifications) {
    await prisma.notification.create({
      data: notification,
    });
  }

  console.log('Created sample notifications');

  // Create a sample salary slip with allowances
  const existingSalarySlip = await prisma.salarySlip.findFirst({
    where: {
      userId: userEmployee.id,
      month: 1,
      year: 2024,
    },
  });

  if (!existingSalarySlip) {
    // Get the salary structure for the user (check user-specific first, then grade-based template)
    let userSalaryStructure = await prisma.salaryStructure.findFirst({
      where: {
        userId: userEmployee.id,
        isActive: true,
      },
      include: {
        allowances: true,
        deductions: true,
        grade: true,
      },
    });

    // If no user-specific structure, fall back to grade-based template
    if (!userSalaryStructure) {
      userSalaryStructure = await prisma.salaryStructure.findFirst({
        where: {
          grade: { name: 'BPS-18' },
          userId: null,
          isActive: true,
        },
        include: {
          allowances: true,
          deductions: true,
          grade: true,
        },
      });
    }

    if (userSalaryStructure) {
      // Calculate total allowances
      let totalAllowances = 0;
      const allowanceDetails: Array<{ allowanceId: number; amount: number }> = [];

      for (const allowance of userSalaryStructure.allowances) {
        let amount = allowance.amount.toNumber();
        
        // If it's a percentage, calculate based on basic salary
        if (allowance.isPercentage) {
          amount = (userSalaryStructure.basic.toNumber() * amount) / 100;
        }
        
        totalAllowances += amount;
        allowanceDetails.push({
          allowanceId: allowance.id,
          amount,
        });
      }

      const basic = userSalaryStructure.basic.toNumber();
      
      // Calculate deductions from the salary structure's deductions
      let totalDeductions = 0;
      for (const deduction of userSalaryStructure.deductions) {
        if (deduction.isPercentage) {
          totalDeductions += (basic * deduction.amount.toNumber()) / 100;
        } else {
          totalDeductions += deduction.amount.toNumber();
        }
      }

      const netPay = basic + totalAllowances - totalDeductions;

      // Create salary slip
      const salarySlip = await prisma.salarySlip.create({
        data: {
          userId: userEmployee.id,
          salaryMasterId: userSalaryStructure.id,
          month: 1,
          year: 2024,
          basic,
          totalAllowances,
          deductions: totalDeductions,
          netPay,
        },
      });

      // Create allowance details for this slip
      if (allowanceDetails.length > 0) {
        await prisma.salarySlipAllowance.createMany({
          data: allowanceDetails.map(detail => ({
            salarySlipId: salarySlip.id,
            allowanceId: detail.allowanceId,
            amount: detail.amount,
          })),
        });
      }

      console.log('Created sample salary slip with allowances');
    }
  }
  console.log('Seeding completed!');
  console.log('\nSample accounts:');
  console.log('DirectorAccounts: shayanahmed393@gmail.com / password123');
  console.log('Director: director@example.com / password123');
  console.log('Teacher: tom@app.com / password123');
  console.log('HOD: ahmed@app.com / password123');
  console.log('IC: ali@app.com / password123');
  console.log('VC: sam@app.com / password123');
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
