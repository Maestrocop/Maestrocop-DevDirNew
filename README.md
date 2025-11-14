# Event Directory — Starter Scaffold

This repository is a starter scaffold for a multi-event directory (weddings, conferences, parties, corporate events, birthdays, anniversaries, receptions and more).

Stack:
- Next.js (TypeScript)
- Tailwind CSS
- Prisma + Postgres
- NextAuth.js (Email + Google)
- Stripe (Checkout + Webhooks)
- Supabase Storage (optional)

Quick start:
1. Copy .env.example -> .env and fill values.
2. npm install
3. npx prisma migrate dev --name init
4. npx prisma generate
5. npm run prisma:seed
6. npm run dev
