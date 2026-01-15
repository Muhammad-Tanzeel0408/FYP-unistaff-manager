#!/bin/bash

# Test script for OTP-based password reset flow
# Usage: ./test-password-reset.sh user@example.com

EMAIL=${1:-"test@example.com"}
BASE_URL=${2:-"http://localhost:3000"}

echo "🔐 Testing OTP-Based Password Reset Flow"
echo "=========================================="
echo ""

# Step 1: Request password reset OTP
echo "📧 Step 1: Requesting password reset OTP for $EMAIL"
RESPONSE=$(curl -s -X POST "$BASE_URL/api/auth/forgot" \
  -H "Content-Type: application/json" \
  -d "{\"email\":\"$EMAIL\"}")

echo "Response: $RESPONSE"
echo ""

echo "✅ OTP should be sent to email!"
echo ""
echo "📝 Next steps:"
echo "1. Check the email inbox for $EMAIL"
echo "2. Copy the 6-digit OTP from the email"
echo ""

# Step 2: Verify OTP (interactive)
read -p "Enter the OTP you received: " OTP

if [ -z "$OTP" ]; then
  echo "❌ No OTP entered. Exiting."
  exit 1
fi

echo ""
echo "🔍 Step 2: Verifying OTP..."
VERIFY_RESPONSE=$(curl -s -X POST "$BASE_URL/api/auth/verify-otp" \
  -H "Content-Type: application/json" \
  -d "{\"email\":\"$EMAIL\",\"otp\":\"$OTP\"}")

echo "Response: $VERIFY_RESPONSE"
echo ""

# Extract reset token from response
RESET_TOKEN=$(echo $VERIFY_RESPONSE | grep -o '"resetToken":"[^"]*"' | cut -d'"' -f4)

if [ -z "$RESET_TOKEN" ]; then
  echo "❌ Failed to get reset token. OTP may be invalid or expired."
  exit 1
fi

echo "✅ OTP verified! Reset token obtained."
echo ""

# Step 3: Reset password (interactive)
read -p "Enter new password: " NEW_PASSWORD

if [ -z "$NEW_PASSWORD" ]; then
  echo "❌ No password entered. Exiting."
  exit 1
fi

echo ""
echo "🔑 Step 3: Resetting password..."
RESET_RESPONSE=$(curl -s -X POST "$BASE_URL/api/auth/reset" \
  -H "Content-Type: application/json" \
  -d "{\"resetToken\":\"$RESET_TOKEN\",\"email\":\"$EMAIL\",\"newPassword\":\"$NEW_PASSWORD\"}")

echo "Response: $RESET_RESPONSE"
echo ""

if echo "$RESET_RESPONSE" | grep -q "successfully"; then
  echo "✅ Password reset successfully!"
  echo ""
  echo "🎉 You can now login with:"
  echo "   Email: $EMAIL"
  echo "   Password: $NEW_PASSWORD"
  echo ""
  echo "💡 Test login:"
  echo "   curl -X POST $BASE_URL/api/auth/login \\"
  echo "     -H 'Content-Type: application/json' \\"
  echo "     -d '{\"email\":\"$EMAIL\",\"password\":\"$NEW_PASSWORD\"}'"
else
  echo "❌ Password reset failed. Check the error message above."
fi
