# University Staff Manager Backend - AI Coding Instructions

## Architecture Overview

Express.js + TypeScript backend with Prisma ORM and Supabase (PostgreSQL + Auth + Storage). Designed for a Flutter mobile client managing university staff operations.

**Key Data Flow:**
1. Request → Route (validation via `express-validator`) → Middleware (`authenticate`/`authorize`) → Controller → Prisma → Response
2. Auth tokens from Supabase Auth, not custom JWT generation
3. Files uploaded via Multer → stored in Supabase Storage buckets

## Project Structure Patterns

```
src/
├── controllers/   # Business logic - one file per domain (leave.controller.ts)
├── routes/        # Route definitions with validation rules inline
├── middleware/    # auth.middleware.ts (authenticate/authorize), errorHandler.ts
├── utils/         # supabase.util.ts (singleton client), email.util.ts
```

**Convention:** Each domain has matching `*.controller.ts` and `*.routes.ts` files.

## Critical Patterns

### Authentication Flow
- Use `getSupabaseClient()` from [utils/supabase.util.ts](src/utils/supabase.util.ts) - never create new Supabase clients
- Tokens verified via `supabase.auth.getUser(token)`, not manual JWT decode
- User linked to Supabase via `supabaseUserId` field in User model

### Role-Based Authorization
```typescript
// In routes - use authorize() middleware after authenticate
leaveRoutes.post('/', authenticate, authorize('Teacher', 'DirectorAccounts', 'HOD'), controller.create);
```
Roles enum: `DirectorAccounts`, `HOD`, `Teacher`, `IC`, `VC`, `Registrar`

### Role Uniqueness Constraints
- **HOD**: Only one per department
- **IC, VC, DirectorAccounts**: Only one in the entire system
- Validated in [user.controller.ts](src/controllers/user.controller.ts) via `validateRoleUniqueness()`

### Leave Approval Workflow (Domain-Specific)
Critical business logic in [leave.controller.ts](src/controllers/leave.controller.ts):
- `getApprovalFlow(role)` returns approval chain based on applicant's role
- `currentApprover` field tracks next role in chain
- Teacher flow: HOD → IC → VC → DirectorAccounts

### Error Handling
Always use `AppError` class from [errorHandler.ts](src/middleware/errorHandler.ts):
```typescript
throw new AppError('User not found', 404);
return next(new AppError('Invalid credentials', 401));
```

### Request Validation
Validation rules defined inline in routes using `express-validator`:
```typescript
[
  body('email').isEmail().withMessage('Valid email required'),
  body('fromDate').isISO8601().withMessage('Valid date required'),
],
validateRequest,  // middleware that checks validation result
```

### File Uploads
Use `uploadFile()` from [supabase.util.ts](src/utils/supabase.util.ts) for Supabase Storage:
```typescript
const { path, error } = await uploadFile('profile-images', `${userId}.jpg`, file);
```

## Developer Commands

```bash
npm run dev              # Start with nodemon (hot reload)
npm run prisma:generate  # Regenerate Prisma client after schema changes
npm run prisma:migrate   # Create/apply migrations
npm run prisma:studio    # Visual database browser
npm run seed             # Seed test data
npm test                 # Run Jest tests
```

## Environment Variables Required

```
DATABASE_URL, DIRECT_URL      # Prisma/Supabase PostgreSQL
SUPABASE_URL, SUPABASE_SERVICE_KEY  # Supabase client
SMTP_HOST, SMTP_USER, SMTP_PASS     # Email for OTP
```

## When Adding New Features

1. Create `*.controller.ts` with business logic
2. Create `*.routes.ts` with validation + auth middleware
3. Register route in [src/index.ts](src/index.ts): `app.use('/api/feature', featureRoutes)`
4. Add Prisma model if needed → run `prisma:migrate` → `prisma:generate`

## Testing Approach
Tests in `tests/` use Jest + Supertest against real Prisma client.
