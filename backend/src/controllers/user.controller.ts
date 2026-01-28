import { Request, Response, NextFunction } from 'express';
import { PrismaClient, Role } from '@prisma/client';
import { AuthRequest } from '../middleware/auth.middleware';
import { AppError } from '../middleware/errorHandler';
import { getSupabaseClient, uploadFile } from '../utils/supabase.util';

const prisma = new PrismaClient();

// Roles that can only have one user in the entire system (subset of Role enum)
const SINGLETON_ROLES: Role[] = [Role.IC, Role.VC, Role.DirectorAccounts];

const validateRoleUniqueness = async (
  role: Role,
  departmentId: number,
  excludeUserId?: number,
): Promise<void> => {
  // Check HOD uniqueness per department
  if (role === Role.HOD) {
    const existingHOD = await prisma.user.findFirst({
      where: {
        role: Role.HOD,
        departmentId,
        status: 'Active',
        ...(excludeUserId && { id: { not: excludeUserId } }),
      },
    });
    if (existingHOD) {
      throw new AppError(`A HOD already exists for this department (User ID: ${existingHOD.id})`, 400);
    }
  }

  // Check singleton roles (IC, VC, DirectorAccounts) - only one in the system
  if (SINGLETON_ROLES.includes(role)) {
    const existingUser = await prisma.user.findFirst({
      where: {
        role,
        status: 'Active',
        ...(excludeUserId && { id: { not: excludeUserId } }),
      },
    });
    if (existingUser) {
      throw new AppError(`A ${role} already exists in the system (User ID: ${existingUser.id})`, 400);
    }
  }
};

// Self-service: Get own profile
export const getMe = async (
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) => {
  try {
    const user = await prisma.user.findUnique({
      where: { id: req.user!.id },
      include: {
        department: true,
        designation: true,
        designationHistory: true,
      },
    });

    if (!user) {
      return next(new AppError('User not found', 404));
    }

    res.json(user);
  } catch (error) {
    next(error);
  }
};

// Unified update function: handles both /me (self-service) and /:id (admin)
export const update = async (
  req: AuthRequest,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { id } = req.params;
    // If id is undefined, it means the route was /me (self-service)
    // If id exists, it means the route was /:id (admin operation)
    const isSelfUpdate = id === undefined;
    const targetUserId = isSelfUpdate 
      ? req.user!.id 
      : parseInt(Array.isArray(id) ? id[0] : id);
    const updateData = req.body;
    const file = (req as any).file; // File from multer

    // For self-update, users can only update limited fields
    // For admin update, all fields can be updated
    const isAdminUpdate = !isSelfUpdate;

    const user = await prisma.user.findUnique({
      where: { id: targetUserId },
      include: { designation: true },
    });

    if (!user) {
      return next(new AppError(`User with ID ${targetUserId} not found`, 404));
    }

    // For self-update, ensure user can only update their own profile
    if (isSelfUpdate && req.user!.id !== targetUserId) {
      return next(new AppError('You can only update your own profile', 403));
    }

    // Handle profile image upload
    let profileImagePath: string | undefined;
    if (file) {
      const bucket = process.env.SUPABASE_BUCKET_PROFILES || 'profiles';
      const extension = file.originalname.split('.').pop();
      const filename = `${Date.now()}.${extension}`;
      const path = `profiles/${targetUserId}/${filename}`;

      const { publicUrl, error: uploadError } = await uploadFile(bucket, path, file);

      if (uploadError) {
        return next(new AppError(`Profile image upload failed: ${uploadError.message}`, 400));
      }

      profileImagePath = publicUrl;
    }

    // Validate role uniqueness constraints for admin updates
    if (isAdminUpdate && (updateData.role || updateData.departmentId)) {
      const newRole = (updateData.role || user.role) as Role;
      const newDepartmentId = updateData.departmentId 
        ? parseInt(updateData.departmentId) 
        : user.departmentId;
      await validateRoleUniqueness(newRole, newDepartmentId, targetUserId);
    }

    await prisma.$transaction(async (tx: PrismaClient) => {
      const data: any = {};

      // Profile image
      if (profileImagePath) {
        data.profileImagePath = profileImagePath;
      }

      // Fields allowed for self-update
      if (updateData.name) data.name = updateData.name;
      if (updateData.fatherName) data.fatherName = updateData.fatherName;
      if (updateData.mobileNumber) data.mobileNumber = updateData.mobileNumber;
      if (updateData.address) data.address = updateData.address;
      if (updateData.email) data.email = updateData.email;

      // Admin-only fields
      if (isAdminUpdate) {
        if (updateData.gender) data.gender = updateData.gender;
        if (updateData.domicile) data.domicile = updateData.domicile;
        if (updateData.cnic) data.cnic = updateData.cnic;
        if (updateData.dateOfBirth) data.dateOfBirth = new Date(updateData.dateOfBirth);
        if (updateData.dateOfJoining) data.dateOfJoining = new Date(updateData.dateOfJoining);
        if (updateData.dateOfLeaving) data.dateOfLeaving = new Date(updateData.dateOfLeaving);
        if (updateData.retirementDate) data.retirementDate = new Date(updateData.retirementDate);
        if (updateData.qualification) data.qualification = updateData.qualification;
        if (updateData.researchPaper) data.researchPaper = updateData.researchPaper;
        if (updateData.experience) data.experience = updateData.experience;
        if (updateData.employeeStatus) data.employeeStatus = updateData.employeeStatus;
        if (updateData.status) data.status = updateData.status;
        if (updateData.role) data.role = updateData.role;

        if (updateData.departmentId) {
          const department = await tx.department.findUnique({
            where: { id: parseInt(updateData.departmentId) },
          });
          if (!department) {
            throw new AppError('Department not found', 404);
          }
          data.departmentId = parseInt(updateData.departmentId);
        }

        if (updateData.designationId) {
          const newDesignation = await tx.designation.findUnique({
            where: { id: parseInt(updateData.designationId) },
          });
          if (!newDesignation) {
            throw new AppError('Designation not found', 404);
          }

          await tx.designationHistory.updateMany({
            where: {
              userId: targetUserId,
              isCurrent: true,
            },
            data: {
              isCurrent: false,
            },
          });

          await tx.designationHistory.create({
            data: {
              userId: targetUserId,
              designationId: parseInt(updateData.designationId),
              scale: newDesignation.scale,
              promotionDate: new Date(),
              isCurrent: true,
            },
          });

          data.designationId = parseInt(updateData.designationId);
        }
      }

      await tx.user.update({
        where: { id: targetUserId },
        data,
      });
    });

    const updatedUser = await prisma.user.findUnique({
      where: { id: targetUserId },
      include: {
        department: true,
        designation: true,
        designationHistory: true,
      },
    });

    res.json(updatedUser);
  } catch (error) {
    next(error);
  }
};

// Admin operations: Get all users (with pagination and filters)
export const getAll = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const limit = req.query.limit ? parseInt(req.query.limit as string) : undefined; // No default limit
    const offset = parseInt(req.query.offset as string) || 0;
    const q = req.query.q as string;
    const departmentId = req.query.departmentId as string;
    const designationId = req.query.designationId as string;

    const where: any = {};

    if (q) {
      where.OR = [
        { name: { contains: q, mode: 'insensitive' } },
        { cnic: { contains: q, mode: 'insensitive' } },
      ];
      // If q is a number, also search by id
      const qNum = parseInt(q);
      if (!isNaN(qNum)) {
        where.OR.push({ id: qNum });
      }
    }

    if (departmentId) {
      where.departmentId = parseInt(departmentId);
    }

    if (designationId) {
      where.designationId = parseInt(designationId);
    }

    console.log('Getting users with filters:', where);
    console.log('Pagination:', { limit: limit || 'ALL', offset });

    const queryOptions: any = {
      where,
      include: {
        department: true,
        designation: true,
      },
      orderBy: { id: 'desc' }, // Newest first
    };

    // Only add pagination if limit is specified
    if (limit) {
      queryOptions.take = limit;
      queryOptions.skip = offset;
    }

    const [users, total] = await Promise.all([
      prisma.user.findMany(queryOptions),
      prisma.user.count({ where }),
    ]);

    console.log(`Found ${users.length} users out of ${total} total`);

    res.json({
      data: users,
      total,
      limit: limit || total, // Return total as limit if no limit specified
      offset,
    });
  } catch (error) {
    console.error('Error in getAll users:', error);
    next(error);
  }
};

// Admin operations: Get user by ID
export const getOne = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { id } = req.params;
    const idStr = Array.isArray(id) ? id[0] : id;

    const user = await prisma.user.findUnique({
      where: { id: parseInt(idStr) },
      include: {
        department: true,
        designation: true,
        designationHistory: {
          include: {
            designation: true,
          },
          orderBy: { promotionDate: 'desc' },
        },
      },
    });

    if (!user) {
      return next(new AppError(`User with ID ${idStr} not found`, 404));
    }

    res.json(user);
  } catch (error) {
    next(error);
  }
};

// Admin operations: Create user
export const create = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const file = (req as any).file; // File from multer
    const {
      name,
      fatherName,
      gender,
      designationId,
      departmentId,
      domicile,
      cnic,
      dateOfBirth,
      dateOfJoining,
      dateOfLeaving,
      retirementDate,
      qualification,
      researchPaper,
      experience,
      mobileNumber,
      address,
      employeeStatus,
      status,
      role,
      email,
      password,
    } = req.body;

    const [department, designation] = await Promise.all([
      prisma.department.findUnique({
        where: { id: parseInt(departmentId) },
      }),
      prisma.designation.findUnique({
        where: { id: parseInt(designationId) },
      }),
    ]);

    if (!department) {
      return next(new AppError('Department not found', 404));
    }

    if (!designation) {
      return next(new AppError('Designation not found', 404));
    }

    if (!email || !password) {
      return next(new AppError('Email and password are required', 400));
    }

    // Validate role uniqueness constraints
    await validateRoleUniqueness(role as Role, parseInt(departmentId));

    // Create user in Supabase Auth first
    const supabase = getSupabaseClient();
    const { data: authData, error: authError } = await supabase.auth.admin.createUser({
      email,
      password,
      email_confirm: true, // Auto-confirm email
      user_metadata: {
        role,
        name,
      },
    });

    if (authError || !authData.user) {
      return next(new AppError(`Failed to create user in Supabase: ${authError?.message || 'Unknown error'}`, 400));
    }

    // Handle profile image upload if provided
    let profileImagePath: string | undefined;
    if (file) {
      const bucket = process.env.SUPABASE_BUCKET_PROFILES || 'profiles';
      const extension = file.originalname.split('.').pop();
      const filename = `${Date.now()}.${extension}`;
      // We'll use a temporary path first, then update it after user creation
      const tempPath = `temp/${authData.user.id}/${filename}`;

      const { publicUrl, error: uploadError } = await uploadFile(bucket, tempPath, file);

      if (uploadError) {
        console.error('Profile image upload failed:', uploadError);
        // Don't fail user creation if image upload fails, just log it
        console.warn('Continuing user creation without profile image due to upload failure');
      } else {
        profileImagePath = publicUrl;
      }
    }

    const result = await prisma.$transaction(async (tx: PrismaClient) => {
      console.log('Creating user with data:', {
        email,
        role,
        status: status || 'Active',
        designationId: parseInt(designationId),
        departmentId: parseInt(departmentId),
        name,
      });

      const user = await tx.user.create({
        data: {
          email,
          supabaseUserId: authData.user.id,
          role,
          status: status || 'Active',
          designationId: parseInt(designationId),
          departmentId: parseInt(departmentId),
          name,
          fatherName,
          gender,
          domicile,
          cnic,
          dateOfBirth: dateOfBirth ? new Date(dateOfBirth) : null,
          dateOfJoining: dateOfJoining ? new Date(dateOfJoining) : null,
          dateOfLeaving: dateOfLeaving ? new Date(dateOfLeaving) : null,
          retirementDate: retirementDate ? new Date(retirementDate) : null,
          qualification,
          researchPaper,
          experience,
          mobileNumber,
          address,
          employeeStatus,
          profileImagePath,
        },
      });

      console.log('User created with ID:', user.id);

      await tx.designationHistory.create({
        data: {
          userId: user.id,
          designationId: parseInt(designationId),
          scale: designation.scale,
          promotionDate: user.dateOfJoining || new Date(),
          isCurrent: true,
        },
      });

      console.log('Designation history created for user:', user.id);
      return user;
    });

    const user = await prisma.user.findUnique({
      where: { id: result.id },
      include: {
        department: true,
        designation: true,
        designationHistory: true,
      },
    });

    console.log('User creation completed successfully:', user?.id);
    res.status(201).json(user);
  } catch (error) {
    console.error('Error creating user:', error);
    next(error);
  }
};


// Admin operations: Delete user
export const remove = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const { id } = req.params;
    const idStr = Array.isArray(id) ? id[0] : id;

    const userId = parseInt(idStr);
    
    const user = await prisma.user.findUnique({
      where: { id: userId },
    });

    if (!user) {
      return next(new AppError(`User with ID ${idStr} not found`, 404));
    }

    // Delete from Supabase Auth if supabaseUserId exists
    if (user.supabaseUserId) {
      const supabase = getSupabaseClient();
      await supabase.auth.admin.deleteUser(user.supabaseUserId);
    }

    // Delete related records first to avoid foreign key constraint violations
    await prisma.$transaction([
      prisma.notification.deleteMany({ where: { userId } }),
      prisma.designationHistory.deleteMany({ where: { userId } }),
      prisma.leaveRequest.deleteMany({ where: { userId } }),
      prisma.salarySlip.deleteMany({ where: { userId } }),
      prisma.salaryStructure.deleteMany({ where: { userId } }),
      prisma.user.delete({ where: { id: userId } }),
    ]);

    res.json({ message: 'User deleted successfully' });
  } catch (error) {
    next(error);
  }
};
