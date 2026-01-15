# Password Reset Flow with OTP

## Overview
This application uses an OTP-based password reset flow designed specifically for mobile (Flutter) applications. Users receive a 6-digit OTP via email, verify it, and then set a new password.

## Flow Diagram

```
User (Flutter App)
    ↓
1. POST /api/auth/forgot { email }
    ↓
System generates 6-digit OTP
    ↓
Email sent with OTP (expires in 10 minutes)
    ↓
2. User enters OTP in Flutter app
    ↓
3. POST /api/auth/verify-otp { email, otp }
    ↓
System validates OTP and returns reset token
    ↓
4. User enters new password in Flutter app
    ↓
5. POST /api/auth/reset { resetToken, email, newPassword }
    ↓
6. Password updated in Supabase
    ↓
Success! User can login with new password
```

## API Endpoints

### 1. Request Password Reset
**Endpoint:** `POST /api/auth/forgot`

**Request:**
```json
{
  "email": "user@example.com"
}
```

**Response:**
```json
{
  "message": "If the email exists, an OTP has been sent"
}
```

**What happens:**
- System generates a random 6-digit OTP
- OTP is stored in database with 10-minute expiration
- Email is sent to user with the OTP
- Response doesn't reveal if email exists (security)

### 2. Verify OTP
**Endpoint:** `POST /api/auth/verify-otp`

**Request:**
```json
{
  "email": "user@example.com",
  "otp": "123456"
}
```

**Response (Success):**
```json
{
  "message": "OTP verified successfully",
  "resetToken": "a1b2c3d4e5f6...",
  "email": "user@example.com"
}
```

**Response (Error):**
```json
{
  "message": "Invalid or expired OTP"
}
```

**What happens:**
- System validates OTP against database
- Checks if OTP is not expired and not used
- Marks OTP as used
- Generates a reset token (valid for 15 minutes)
- Returns reset token to Flutter app

### 3. Reset Password
**Endpoint:** `POST /api/auth/reset`

**Request:**
```json
{
  "resetToken": "a1b2c3d4e5f6...",
  "email": "user@example.com",
  "newPassword": "newpassword123"
}
```

**Response (Success):**
```json
{
  "message": "Password reset successfully"
}
```

**Response (Error):**
```json
{
  "message": "Invalid or expired reset token"
}
```

**What happens:**
- System validates reset token
- Checks if token is not expired and not used
- Marks token as used
- Updates password in Supabase using admin API
- Sets `isFirstLogin` to false in local database

## Configuration

### Environment Variables
Add to your `.env` file:

```env
# Server
PORT=3000
BACKEND_URL=http://localhost:3000

# Supabase
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_SERVICE_KEY=your-service-key

# SMTP for sending OTP emails
SMTP_HOST=smtp.gmail.com
SMTP_PORT=465
SMTP_USER=your-email@gmail.com
SMTP_PASS=your-app-password
```

### Email Template
The OTP email is sent using the `sendOtpEmail` function in `src/utils/email.util.ts`. You can customize the template there.

## Testing

### Test the complete flow:

1. **Request OTP:**
```bash
curl -X POST http://localhost:3000/api/auth/forgot \
  -H "Content-Type: application/json" \
  -d '{"email":"user@example.com"}'
```

2. **Check email for OTP** (6-digit code)

3. **Verify OTP:**
```bash
curl -X POST http://localhost:3000/api/auth/verify-otp \
  -H "Content-Type: application/json" \
  -d '{"email":"user@example.com","otp":"123456"}'
```

4. **Copy the resetToken from response**

5. **Reset password:**
```bash
curl -X POST http://localhost:3000/api/auth/reset \
  -H "Content-Type: application/json" \
  -d '{"resetToken":"your-token","email":"user@example.com","newPassword":"newpass123"}'
```

6. **Login with new password:**
```bash
curl -X POST http://localhost:3000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"user@example.com","password":"newpass123"}'
```

## Flutter Integration

### Implementation Example

```dart
class PasswordResetService {
  final String baseUrl = 'http://your-backend-url.com/api/auth';
  
  // Step 1: Request OTP
  Future<void> requestPasswordReset(String email) async {
    final response = await http.post(
      Uri.parse('$baseUrl/forgot'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email}),
    );
    
    if (response.statusCode == 200) {
      // Show success message
      print('OTP sent to email');
    } else {
      throw Exception('Failed to send OTP');
    }
  }
  
  // Step 2: Verify OTP
  Future<String> verifyOtp(String email, String otp) async {
    final response = await http.post(
      Uri.parse('$baseUrl/verify-otp'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'otp': otp}),
    );
    
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['resetToken']; // Save this for step 3
    } else {
      throw Exception('Invalid or expired OTP');
    }
  }
  
  // Step 3: Reset Password
  Future<void> resetPassword(String resetToken, String email, String newPassword) async {
    final response = await http.post(
      Uri.parse('$baseUrl/reset'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'resetToken': resetToken,
        'email': email,
        'newPassword': newPassword,
      }),
    );
    
    if (response.statusCode == 200) {
      print('Password reset successfully');
    } else {
      throw Exception('Failed to reset password');
    }
  }
}
```

### UI Flow in Flutter

1. **Forgot Password Screen**
   - User enters email
   - Call `requestPasswordReset(email)`
   - Navigate to OTP verification screen

2. **OTP Verification Screen**
   - User enters 6-digit OTP
   - Call `verifyOtp(email, otp)`
   - Store the returned `resetToken`
   - Navigate to new password screen

3. **New Password Screen**
   - User enters new password and confirmation
   - Validate passwords match
   - Call `resetPassword(resetToken, email, newPassword)`
   - Navigate to login screen

### Example UI Screens

```dart
// 1. Forgot Password Screen
class ForgotPasswordScreen extends StatelessWidget {
  final TextEditingController emailController = TextEditingController();
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Forgot Password')),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: emailController,
              decoration: InputDecoration(labelText: 'Email'),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                await PasswordResetService().requestPasswordReset(
                  emailController.text,
                );
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => OtpVerificationScreen(
                      email: emailController.text,
                    ),
                  ),
                );
              },
              child: Text('Send OTP'),
            ),
          ],
        ),
      ),
    );
  }
}

// 2. OTP Verification Screen
class OtpVerificationScreen extends StatelessWidget {
  final String email;
  final TextEditingController otpController = TextEditingController();
  
  OtpVerificationScreen({required this.email});
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Enter OTP')),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Text('Enter the 6-digit OTP sent to $email'),
            SizedBox(height: 20),
            TextField(
              controller: otpController,
              decoration: InputDecoration(labelText: 'OTP'),
              keyboardType: TextInputType.number,
              maxLength: 6,
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                final resetToken = await PasswordResetService().verifyOtp(
                  email,
                  otpController.text,
                );
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => NewPasswordScreen(
                      email: email,
                      resetToken: resetToken,
                    ),
                  ),
                );
              },
              child: Text('Verify OTP'),
            ),
          ],
        ),
      ),
    );
  }
}

// 3. New Password Screen
class NewPasswordScreen extends StatelessWidget {
  final String email;
  final String resetToken;
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmController = TextEditingController();
  
  NewPasswordScreen({required this.email, required this.resetToken});
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('New Password')),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: passwordController,
              decoration: InputDecoration(labelText: 'New Password'),
              obscureText: true,
            ),
            SizedBox(height: 20),
            TextField(
              controller: confirmController,
              decoration: InputDecoration(labelText: 'Confirm Password'),
              obscureText: true,
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                if (passwordController.text != confirmController.text) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Passwords do not match')),
                  );
                  return;
                }
                
                await PasswordResetService().resetPassword(
                  resetToken,
                  email,
                  passwordController.text,
                );
                
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/login',
                  (route) => false,
                );
              },
              child: Text('Reset Password'),
            ),
          ],
        ),
      ),
    );
  }
}
```

## Security Notes

1. **OTP Expiration:** OTPs expire after 10 minutes
2. **Reset Token Expiration:** Reset tokens expire after 15 minutes
3. **One-time Use:** Both OTPs and reset tokens can only be used once
4. **Email Enumeration Prevention:** API doesn't reveal if an email exists
5. **Password Requirements:** Minimum 6 characters (configurable)
6. **Rate Limiting:** Consider adding rate limiting to prevent abuse
7. **HTTPS Required:** Always use HTTPS in production

## Troubleshooting

### Email not received
- Check SMTP configuration in `.env`
- Verify email credentials are correct
- Check spam/junk folder
- Ensure user exists in database
- Check server logs for email sending errors

### Invalid or expired OTP
- OTP expires after 10 minutes
- Each OTP can only be used once
- Request a new OTP if expired

### Invalid or expired reset token
- Reset token expires after 15 minutes
- Each token can only be used once
- Start the flow again from step 1

### Password update fails
- Ensure user has `supabaseUserId` in database
- Check Supabase service key is correct
- Verify password meets minimum requirements (6 characters)
- Check server logs for Supabase errors

## Database Schema

The `OtpCode` table stores both OTPs and reset tokens:

```prisma
model OtpCode {
  id        Int      @id @default(autoincrement())
  email     String
  otp       String   // Stores OTP or reset token
  expiresAt DateTime
  used      Boolean  @default(false)
  createdAt DateTime @default(now())
}
```

**Flow:**
1. OTP is created with 10-minute expiration
2. After verification, same record is updated with reset token (15-minute expiration)
3. After password reset, record is marked as used
