#!/bin/bash

echo "Setting up database with new allowances structure..."

# Generate Prisma client
echo "Generating Prisma client..."
npx prisma generate

# Run migrations
echo "Running database migrations..."
npx prisma migrate deploy

# Seed the database
echo "Seeding database..."
npx prisma db seed

echo "Database setup complete!"
echo ""
echo "Sample accounts:"
echo "HR: shayanahmed393@gmail.com / password123"
echo "Director: director@example.com / password123"
echo "Teacher: tom@app.com / password123"
echo "HOD: ahmed@app.com / password123"
echo "IC: ali@app.com / password123"
echo "VC: sam@app.com / password123"