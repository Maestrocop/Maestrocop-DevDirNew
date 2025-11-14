#!/usr/bin/env bash
# generate-project.sh
# Usage: run in an empty directory. Creates project files, initializes git, and makes initial commit.
# After running:
#   - copy .env.example -> .env and set values
#   - npm install
#   - npx prisma migrate dev --name init
#   - npm run prisma:seed
#   - npm run dev

set -euo pipefail

echo "Creating project structure..."

# directories
mkdir -p prisma src/{pages,components,lib,styles} src/pages/api/{vendors,admin,reviews,stripe} src/pages/dashboard src/pages/checkout src/pages/vendors src/pages/api/admin/claims src/pages/api/auth

# package.json
cat > package.json <<'EOF'
{
  "name": "event-directory-starter",
  "version": "0.1.0",
  "private": true,
  "scripts": {
    "dev": "next dev -p 3000",
    "build": "next build",
    "start": "next start -p 3000",
    "lint": "next lint",
    "prisma:migrate": "prisma migrate dev --name init",
    "prisma:generate": "prisma generate",
    "prisma:seed": "ts-node --transpile-only prisma/seed.ts"
  },
  "dependencies": {
    "@prisma/client": "^5.0.0",
    "@supabase/supabase-js": "^2.0.0",
    "axios": "^1.4.0",
    "next": "14.3.0",
    "next-auth": "^4.22.1",
    "react": "18.2.0",
    "react-dom": "18.2.0",
    "stripe": "^12.11.0"
  },
  "devDependencies": {
    "@types/node": "20.6.2",
    "@types/react": "18.2.39",
    "autoprefixer": "^10.4.14",
    "postcss": "^8.4.32",
    "prisma": "^5.0.0",
    "tailwindcss": "^3.5.0",
    "ts-node": "^10.9.1",
    "typescript": "5.9.6",
    "formidable": "^3.6.0"
  }
}
EOF

# .env.example
cat > .env.example <<'EOF'
# Database
DATABASE_URL="postgresql://USER:PASSWORD@HOST:PORT/DATABASE?schema=public"

# NextAuth
NEXTAUTH_URL="http://localhost:3000"
NEXTAUTH_SECRET="change_this_to_a_long_random_value"

# Email (SMTP) for NextAuth Email Provider
SMTP_HOST=smtp.example.com
SMTP_PORT=587
SMTP_USER=you@example.com
SMTP_PASS=yourpassword
EMAIL_FROM=no-reply@example.com

# Google OAuth
GOOGLE_CLIENT_ID=your-google-client-id
GOOGLE_CLIENT_SECRET=your-google-client-secret

# Supabase (optional - used for file storage)
SUPABASE_URL=https://your-supabase-url.supabase.co
SUPABASE_ANON_KEY=your-supabase-anon-key
SUPABASE_SERVICE_ROLE_KEY=your-supabase-service-role-key

# Stripe
STRIPE_SECRET_KEY=sk_test_...
STRIPE_WEBHOOK_SECRET=whsec_...
STRIPE_PRICE_PREMIUM_ID=price_...
STRIPE_PRICE_ONETIME_ID=price_...

# Site
SITE_URL=http://localhost:3000

# Seed
SEED_ADMIN_EMAIL=admin@localhost
EOF

# next.config.js
cat > next.config.js <<'EOF'
/** @type {import('next').NextConfig} */
const nextConfig = {
  reactStrictMode: true,
  images: {
    domains: ["placehold.co", "images.unsplash.com", "your-supabase-url.supabase.co"],
  },
};

module.exports = nextConfig;
EOF

# tsconfig.json
cat > tsconfig.json <<'EOF'
{
  "compilerOptions": {
    "target": "ES2022",
    "lib": ["DOM", "ES2022"],
    "allowJs": true,
    "skipLibCheck": true,
    "esModuleInterop": true,
    "module": "ESNext",
    "moduleResolution": "Node",
    "resolveJsonModule": true,
    "isolatedModules": true,
    "noEmit": true,
    "jsx": "react-jsx",
    "incremental": true,
    "baseUrl": ".",
    "paths": {
      "@/*": ["src/*"]
    }
  },
  "include": ["next-env.d.ts", "**/*.ts", "**/*.tsx", "prisma/**/*.ts"],
  "exclude": ["node_modules"]
}
EOF

# tailwind.config.js
cat > tailwind.config.js <<'EOF'
module.exports = {
  content: [
    "./src/pages/**/*.{js,ts,jsx,tsx}",
    "./src/components/**/*.{js,ts,jsx,tsx}",
  ],
  theme: {
    extend: {
      colors: {
        brand: {
          DEFAULT: "#0ea5a4"
        }
      }
    },
  },
  plugins: [],
};
EOF

# postcss.config.js
cat > postcss.config.js <<'EOF'
module.exports = {
  plugins: {
    tailwindcss: {},
    autoprefixer: {},
  },
};
EOF

# prisma/schema.prisma
cat > prisma/schema.prisma <<'EOF'
generator client {
  provider = "prisma-client-js"
}

datasource db {
  provider = "postgresql"
  url      = env("DATABASE_URL")
}

enum UserRole {
  ADMIN
  VENDOR
  USER
}

enum VenueSetting {
  INDOOR
  OUTDOOR
  BOTH
}

enum ClaimStatus {
  PENDING
  APPROVED
  REJECTED
}

model User {
  id         String    @id @default(uuid())
  email      String    @unique
  name       String?
  role       UserRole  @default(USER)
  vendors    Vendor[]  @relation("OwnerVendors")
  reviews    Review[]
  favorites  Favorite[]
  claims     Claim[]   @relation("UserClaims")
  createdAt  DateTime  @default(now())
  updatedAt  DateTime  @updatedAt
}

model Vendor {
  id               String       @id @default(uuid())
  ownerId          String?
  owner            User?        @relation("OwnerVendors", fields: [ownerId], references: [id])
  name             String
  slug             String       @unique
  description      String?
  categories       Category[]   @relation("VendorCategories")
  eventTypes       EventType[]  @relation("VendorEventTypes")
  address          String?
  city             String?
  region           String?
  country          String?
  latitude         Float?
  longitude        Float?
  capacityMin      Int?
  capacityMax      Int?
  priceMinCents    Int?
  priceMaxCents    Int?
  priceCurrency    String?      @default("USD")
  venueSetting     VenueSetting @default(BOTH)
  travelRadiusKm   Int?
  tags             Tag[]        @relation("VendorTags")
  photos           Photo[]
  reviews          Review[]
  favorites        Favorite[]
  isFeatured       Boolean      @default(false)
  isPremium        Boolean      @default(false)
  published        Boolean      @default(false)
  stripeProductId  String?
  stripePriceId    String?
  claims           Claim[]      @relation("VendorClaims")
  createdAt        DateTime     @default(now())
  updatedAt        DateTime     @default(now())

  @@index([slug])
}

model Category {
  id         String     @id @default(uuid())
  name       String
  slug       String     @unique
  parentId   String?
  parent     Category?  @relation("CategoryChildren", fields: [parentId], references: [id])
  children   Category[] @relation("CategoryChildren")
  vendors    Vendor[]   @relation("VendorCategories")
  createdAt  DateTime   @default(now())
  updatedAt  DateTime   @default(now())

  @@unique([name, parentId])
}

model EventType {
  id         String     @id @default(uuid())
  name       String     @unique
  slug       String     @unique
  vendors    Vendor[]   @relation("VendorEventTypes")
  createdAt  DateTime   @default(now())
  updatedAt  DateTime   @default(now())
}

model Tag {
  id        String   @id @default(uuid())
  name      String   @unique
  vendors   Vendor[] @relation("VendorTags")
  createdAt DateTime @default(now())
}

model Photo {
  id        String   @id @default(uuid())
  vendor    Vendor   @relation(fields: [vendorId], references: [id])
  vendorId  String
  url       String
  alt       String?
  order     Int?     @default(0)
  createdAt DateTime @default(now())
}

model Review {
  id        String   @id @default(uuid())
  vendor    Vendor   @relation(fields: [vendorId], references: [id])
  vendorId  String
  author    User     @relation(fields: [authorId], references: [id])
  authorId  String
  rating    Int
  title     String?
  body      String?
  approved  Boolean  @default(false)
  createdAt DateTime @default(now())
}

model Favorite {
  id        String   @id @default(uuid())
  user      User     @relation(fields: [userId], references: [id])
  userId    String
  vendor    Vendor   @relation(fields: [vendorId], references: [id])
  vendorId  String
  createdAt DateTime @default(now())

  @@unique([userId, vendorId])
}

model Claim {
  id        String     @id @default(uuid())
  vendor    Vendor     @relation("VendorClaims", fields: [vendorId], references: [id])
  vendorId  String
  user      User?      @relation("UserClaims", fields: [userId], references: [id])
  userId    String?
  email     String
  message   String?
  status    ClaimStatus @default(PENDING)
  createdAt DateTime   @default(now())

  @@index([vendorId])
}
EOF

# prisma/seed.ts
cat > prisma/seed.ts <<'EOF'
import { PrismaClient } from "@prisma/client";
const prisma = new PrismaClient();

async function main() {
  // Admin user (change email/password in env if you want)
  const adminEmail = process.env.SEED_ADMIN_EMAIL || "admin@localhost";
  await prisma.user.upsert({
    where: { email: adminEmail },
    update: {},
    create: {
      email: adminEmail,
      name: "Site Admin",
      role: "ADMIN",
    },
  });

  // Event types
  const eventTypes = [
    "Wedding",
    "Conference",
    "Party",
    "Corporate Event",
    "Birthday",
    "Anniversary",
    "Reception",
    "Engagement",
    "Graduation",
    "Baby Shower",
    "Other",
  ];

  for (const et of eventTypes) {
    await prisma.eventType.upsert({
      where: { slug: et.toLowerCase().replace(/\s+/g, "-") },
      update: {},
      create: {
        name: et,
        slug: et.toLowerCase().replace(/\s+/g, "-"),
      },
    });
  }

  // Categories
  const categories: { name: string; slug: string; parent?: string }[] = [
    { name: "Venues", slug: "venues" },
    { name: "Banquet Halls", slug: "banquet-halls", parent: "Venues" },
    { name: "Hotels & Ballrooms", slug: "hotels-ballrooms", parent: "Venues" },
    { name: "Gardens & Outdoor Venues", slug: "gardens-outdoor", parent: "Venues" },
    { name: "Restaurants & Cafés", slug: "restaurants-cafes", parent: "Venues" },
    { name: "Private Villas & Mansions", slug: "private-villas", parent: "Venues" },
    { name: "Beach Venues", slug: "beach-venues", parent: "Venues" },
    { name: "Rooftop Venues", slug: "rooftop-venues", parent: "Venues" },
    { name: "Community Centers", slug: "community-centers", parent: "Venues" },
    { name: "Event Spaces / Studios", slug: "event-spaces-studios", parent: "Venues" },
    { name: "Country Clubs", slug: "country-clubs", parent: "Venues" },
    { name: "Historic / Heritage Venues", slug: "historic-heritage", parent: "Venues" },
    { name: "Conference Halls", slug: "conference-halls", parent: "Venues" },

    { name: "Catering & Food", slug: "catering-food" },
    { name: "Full-Service Caterers", slug: "full-service-caterers", parent: "Catering & Food" },
    { name: "Buffets & Banquets", slug: "buffets-banquets", parent: "Catering & Food" },
    { name: "Specialty Cuisine", slug: "specialty-cuisine", parent: "Catering & Food" },
    { name: "Dessert & Sweets Tables", slug: "dessert-sweets", parent: "Catering & Food" },
    { name: "Wedding Cakes", slug: "wedding-cakes", parent: "Catering & Food" },
    { name: "Food Trucks", slug: "food-trucks", parent: "Catering & Food" },

    { name: "Decoration & Styling", slug: "decoration-styling" },
    { name: "Event Decorators", slug: "event-decorators", parent: "Decoration & Styling" },
    { name: "Floral Design", slug: "floral-design", parent: "Decoration & Styling" },

    { name: "Photography & Videography", slug: "photography-videography" },
    { name: "Photographers", slug: "photographers", parent: "Photography & Videography" },
    { name: "Videographers", slug: "videographers", parent: "Photography & Videography" },

    { name: "Entertainment", slug: "entertainment" },
    { name: "DJs", slug: "djs", parent: "Entertainment" },
    { name: "Live Bands", slug: "live-bands", parent: "Entertainment" },

    { name: "Beauty & Styling", slug: "beauty-styling" },
    { name: "Makeup Artists", slug: "makeup-artists", parent: "Beauty & Styling" },

    { name: "Attire & Accessories", slug: "attire-accessories", parent: "Beauty & Styling" },
    { name: "Event Planning & Coordination", slug: "event-planning" },
    { name: "Transport & Logistics", slug: "transport-logistics" },
    { name: "Gifts & Favors", slug: "gifts-favors" },
    { name: "Equipment & Rentals", slug: "equipment-rentals" },
    { name: "Other Services", slug: "other-services" },
  ];

  // create parents first
  const created: Record<string, any> = {};
  for (const cat of categories.filter((c) => !c.parent)) {
    const c = await prisma.category.upsert({
      where: { slug: cat.slug },
      update: {},
      create: { name: cat.name, slug: cat.slug },
    });
    created[cat.name] = c;
  }

  // children
  for (const cat of categories.filter((c) => c.parent)) {
    const parent = created[cat.parent!];
    if (!parent) continue;
    const c = await prisma.category.upsert({
      where: { slug: cat.slug },
      update: {},
      create: { name: cat.name, slug: cat.slug, parentId: parent.id },
    });
    created[cat.name] = c;
  }

  // tags
  const tags = ["Sea View", "Pet Friendly", "Outdoor Stage", "Wheelchair Accessible", "Parking", "In-house Catering", "Pool", "Child Friendly"];
  for (const t of tags) {
    await prisma.tag.upsert({
      where: { name: t },
      update: {},
      create: { name: t },
    });
  }

  // sample vendor
  const venueCategory = created["Banquet Halls"];
  const weddingEventType = await prisma.eventType.findUnique({ where: { slug: "wedding" } });

  await prisma.vendor.upsert({
    where: { slug: "grand-hall-sample" },
    update: {},
    create: {
      name: "Grand Hall Sample Venue",
      slug: "grand-hall-sample",
      description: "Elegant banquet hall suitable for weddings, receptions and corporate events.",
      address: "123 Celebration Ave",
      city: "Sample City",
      region: "Sample Region",
      country: "Sampleland",
      capacityMin: 50,
      capacityMax: 400,
      priceMinCents: 50000,
      priceMaxCents: 1500000,
      priceCurrency: "USD",
      venueSetting: "BOTH",
      travelRadiusKm: 100,
      published: true,
      isFeatured: true,
      categories: { connect: [{ id: venueCategory.id }] },
      eventTypes: weddingEventType ? { connect: [{ id: weddingEventType.id }] } : undefined,
      photos: {
        create: [
          { url: "https://placehold.co/800x600?text=Grand+Hall+1", alt: "Grand Hall - Main" },
          { url: "https://placehold.co/800x600?text=Grand+Hall+2", alt: "Grand Hall - Reception" },
        ],
      },
    },
  });

  console.log("Seed complete.");
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
EOF

# src/lib/prisma.ts
cat > src/lib/prisma.ts <<'EOF'
import { PrismaClient } from "@prisma/client";

declare global {
  // allow global prisma during hot reloads in development
  // eslint-disable-next-line no-var
  var prisma: PrismaClient | undefined;
}

export const prisma =
  global.prisma ||
  new PrismaClient({
    log: process.env.NODE_ENV === "development" ? ["query", "error", "info"] : ["error"],
  });

if (process.env.NODE_ENV === "development") global.prisma = prisma;
EOF

# src/lib/supabaseClient.ts
cat > src/lib/supabaseClient.ts <<'EOF'
import { createClient } from "@supabase/supabase-js";

const url = process.env.SUPABASE_URL || "";
const anonKey = process.env.SUPABASE_ANON_KEY || "";

export const supabase = createClient(url, anonKey);
EOF

# src/lib/stripe.ts
cat > src/lib/stripe.ts <<'EOF'
import Stripe from "stripe";

const stripeSecret = process.env.STRIPE_SECRET_KEY || "";
export const stripe = new Stripe(stripeSecret, {
  apiVersion: "2024-11-11",
});
EOF

# src/pages/_app.tsx
cat > src/pages/_app.tsx <<'EOF'
import "../styles/globals.css";
import type { AppProps } from "next/app";
import { SessionProvider } from "next-auth/react";

export default function App({ Component, pageProps: { session, ...pageProps } }: AppProps) {
  return (
    <SessionProvider session={session}>
      <div className="min-h-screen bg-gray-50 text-gray-900">
        <Component {...pageProps} />
      </div>
    </SessionProvider>
  );
}
EOF

# styles
cat > src/styles/globals.css <<'EOF'
@tailwind base;
@tailwind components;
@tailwind utilities;

/* simple container */
.container {
  @apply mx-auto px-4;
}
EOF

# pages index
cat > src/pages/index.tsx <<'EOF'
import type { NextPage } from "next";
import Link from "next/link";
import { prisma } from "@/lib/prisma";
import { InferGetStaticPropsType } from "next";

export const getStaticProps = async () => {
  const vendors = await prisma.vendor.findMany({
    where: { published: true, isFeatured: true },
    take: 6,
    include: { photos: true },
    orderBy: { createdAt: "desc" },
  });

  return { props: { vendors }, revalidate: 60 };
};

const Home: NextPage<InferGetStaticPropsType<typeof getStaticProps>> = ({ vendors }) => {
  return (
    <main>
      <header className="bg-white shadow">
        <div className="container py-6 flex items-center justify-between">
          <h1 className="text-2xl font-semibold">Event Directory</h1>
          <nav className="space-x-4">
            <Link href="/vendors">Browse Vendors</Link>
            <Link href="/dashboard">Dashboard</Link>
          </nav>
        </div>
      </header>

      <section className="container py-12">
        <h2 className="text-xl font-semibold mb-4">Featured Vendors</h2>
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-6">
          {vendors.map((v: any) => (
            <Link key={v.id} href={`/vendors/${v.slug}`} className="block bg-white rounded shadow overflow-hidden">
              <img src={v.photos?.[0]?.url ?? "https://placehold.co/600x400"} alt={v.name} className="w-full h-48 object-cover" />
              <div className="p-4">
                <h3 className="font-semibold">{v.name}</h3>
                <p className="text-sm text-gray-600">{v.city}</p>
              </div>
            </Link>
          ))}
        </div>
      </section>
    </main>
  );
};

export default Home;
EOF

# vendors index page
cat > src/pages/vendors/index.tsx <<'EOF'
import type { NextPage } from "next";
import Link from "next/link";
import { prisma } from "@/lib/prisma";

export const getServerSideProps = async () => {
  const vendors = await prisma.vendor.findMany({
    where: { published: true },
    include: { photos: true, categories: true },
    take: 20,
    orderBy: { createdAt: "desc" },
  });

  const categories = await prisma.category.findMany({ where: { parentId: null } });

  return { props: { vendors, categories } };
};

const VendorsPage: NextPage<any> = ({ vendors, categories }) => {
  return (
    <main className="container py-8">
      <div className="flex items-center justify-between mb-6">
        <h1 className="text-2xl font-semibold">Vendors</h1>
        <Link href="/dashboard" className="text-sm text-brand">My Dashboard</Link>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-4 gap-6">
        <aside className="bg-white p-4 rounded shadow">
          <h3 className="font-medium mb-2">Categories</h3>
          <ul className="text-sm space-y-1">
            {categories.map((c: any) => (
              <li key={c.id}><Link href={`#`}>{c.name}</Link></li>
            ))}
          </ul>
        </aside>

        <section className="lg:col-span-3 space-y-4">
          {vendors.map((v: any) => (
            <Link key={v.id} href={`/vendors/${v.slug}`} className="block bg-white shadow rounded overflow-hidden flex">
              <img src={v.photos?.[0]?.url ?? "https://placehold.co/300x200"} alt={v.name} className="w-40 h-32 object-cover" />
              <div className="p-4">
                <h3 className="font-semibold">{v.name}</h3>
                <p className="text-sm text-gray-600">{v.city} • {v.categories?.[0]?.name}</p>
              </div>
            </Link>
          ))}
        </section>
      </div>
    </main>
  );
};

export default VendorsPage;
EOF

# vendor detail
cat > src/pages/vendors/[slug].tsx <<'EOF'
import { prisma } from "@/lib/prisma";
import { GetServerSideProps, NextPage } from "next";
import Link from "next/link";

export const getServerSideProps: GetServerSideProps = async ({ params }) => {
  const slug = String(params?.slug);
  const vendor = await prisma.vendor.findUnique({
    where: { slug },
    include: { photos: true, categories: true, eventTypes: true },
  });

  if (!vendor || !vendor.published) {
    return { notFound: true };
  }

  return { props: { vendor } };
};

const VendorDetail: NextPage<any> = ({ vendor }) => {
  return (
    <main className="container py-8">
      <div className="mb-6">
        <Link href="/vendors" className="text-sm text-gray-500">← Back to vendors</Link>
      </div>

      <div className="bg-white shadow rounded p-6">
        <h1 className="text-2xl font-semibold mb-2">{vendor.name}</h1>
        <p className="text-sm text-gray-600 mb-4">{vendor.city} — {vendor.address}</p>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-4 mb-6">
          <div className="md:col-span-2">
            <p className="mb-4">{vendor.description}</p>
            <div className="space-y-2">
              <div><strong>Capacity:</strong> {vendor.capacityMin} — {vendor.capacityMax}</div>
              <div><strong>Price from:</strong> {(vendor.priceMinCents / 100).toLocaleString(undefined, { style: "currency", currency: vendor.priceCurrency })}</div>
              <div><strong>Event types:</strong> {vendor.eventTypes?.map((et: any) => et.name).join(", ")}</div>
              <div><strong>Categories:</strong> {vendor.categories?.map((c: any) => c.name).join(", ")}</div>
            </div>
          </div>

          <aside>
            <div className="mb-4">
              <img src={vendor.photos?.[0]?.url ?? "https://placehold.co/600x400"} className="w-full h-40 object-cover rounded" alt={vendor.name} />
            </div>

            <button className="w-full bg-brand text-white py-2 rounded">Contact Vendor</button>
            <button className="w-full mt-2 border border-gray-200 py-2 rounded">Save</button>
          </aside>
        </div>

        <div>
          <h3 className="font-semibold mb-2">Gallery</h3>
          <div className="grid grid-cols-2 md:grid-cols-4 gap-3">
            {vendor.photos?.map((p: any) => (
              <img key={p.id} src={p.url} alt={p.alt ?? vendor.name} className="w-full h-28 object-cover rounded" />
            ))}
          </div>
        </div>
      </div>
    </main>
  );
};

export default VendorDetail;
EOF

# dashboard index
cat > src/pages/dashboard/index.tsx <<'EOF'
import { getSession } from "next-auth/react";
import { prisma } from "@/lib/prisma";
import Link from "next/link";

export const getServerSideProps = async (ctx: any) => {
  const session = await getSession(ctx);
  if (!session?.user?.email) {
    return { props: { vendors: [] } };
  }
  const user = await prisma.user.findUnique({ where: { email: String(session.user.email) } });
  const vendors = await prisma.vendor.findMany({ where: { ownerId: user?.id } });
  return { props: { vendors } };
};

export default function Dashboard({ vendors }: any) {
  return (
    <main className="container py-8">
      <div className="flex items-center justify-between mb-6">
        <h1 className="text-2xl font-semibold">Vendor Dashboard</h1>
        <Link href="/vendors/create" className="text-brand">Create Listing</Link>
      </div>

      <div className="space-y-4">
        {vendors.length === 0 && <div className="bg-white p-6 rounded shadow">You don't have any vendor listings yet.</div>}
        {vendors.map((v: any) => (
          <div key={v.id} className="bg-white rounded shadow p-4">
            <div className="flex items-center justify-between">
              <div>
                <h3 className="font-semibold">{v.name}</h3>
                <div className="text-sm text-gray-600">{v.city} • {v.published ? "Published" : "Draft"}</div>
              </div>
              <div className="space-x-2">
                <Link href={`/dashboard/edit/${v.id}`} className="text-sm text-brand">Edit</Link>
                <Link href={`/vendors/${v.slug}`} className="text-sm">View</Link>
              </div>
            </div>
          </div>
        ))}
      </div>
    </main>
  );
}
EOF

# vendors create page (simple wrapper)
cat > src/pages/vendors/create.tsx <<'EOF'
import { GetServerSideProps } from "next";
import { getSession, useSession } from "next-auth/react";
import Head from "next/head";
import VendorWizard from "@/components/VendorWizard";

export const getServerSideProps: GetServerSideProps = async (ctx) => {
  const session = await getSession(ctx);
  if (!session) {
    return {
      redirect: {
        destination: `/api/auth/signin?callbackUrl=/vendors/create`,
        permanent: false,
      },
    };
  }

  return { props: {} };
};

export default function CreateVendorPage() {
  const { data: session } = useSession();

  return (
    <>
      <Head>
        <title>Create a Vendor Listing — Event Directory</title>
      </Head>

      <main className="container py-8">
        <div className="bg-white rounded shadow p-6">
          <h1 className="text-2xl font-semibold mb-4">Create Your Vendor Listing</h1>
          <p className="text-sm text-gray-600 mb-6">
            Follow the steps to create your listing. You can choose a free listing (admin approval required) or pay for a premium listing to be featured.
          </p>

          <VendorWizard currentUserEmail={session?.user?.email as string | undefined} />
        </div>
      </main>
    </>
  );
}
EOF

# components VendorWizard (enhanced with autosave)
cat > src/components/VendorWizard.tsx <<'EOF'
import React, { useEffect, useRef, useState } from "react";
import { useSession } from "next-auth/react";
import { useRouter } from "next/router";

type Step = 1 | 2 | 3 | 4 | 5;
const AUTOSAVE_DELAY = 2500; // ms

export default function VendorWizard({ currentUserEmail }: { currentUserEmail?: string }) {
  const router = useRouter();
  const { data: session } = useSession();

  const [step, setStep] = useState<Step>(1);
  const [loading, setLoading] = useState(false);
  const [saving, setSaving] = useState(false);
  const [saveMessage, setSaveMessage] = useState<string | null>(null);
  const [categories, setCategories] = useState<any[]>([]);
  const [eventTypes, setEventTypes] = useState<any[]>([]);

  const [form, setForm] = useState<any>(() => {
    try {
      const raw = typeof window !== "undefined" ? localStorage.getItem("vendor_wizard_draft") : null;
      return raw ? JSON.parse(raw) : {
        name: "",
        slug: "",
        description: "",
        address: "",
        city: "",
        region: "",
        country: "",
        capacityMin: "",
        capacityMax: "",
        priceMinCents: "",
        priceMaxCents: "",
        priceCurrency: "USD",
        categoryIds: [] as string[],
        eventTypeIds: [] as string[],
        tags: [] as string[],
        photos: [] as { url: string; alt?: string }[],
        isPremium: false,
        draftId: null as string | null,
      };
    } catch {
      return {
        name: "",
        slug: "",
        description: "",
        address: "",
        city: "",
        region: "",
        country: "",
        capacityMin: "",
        capacityMax: "",
        priceMinCents: "",
        priceMaxCents: "",
        priceCurrency: "USD",
        categoryIds: [] as string[],
        eventTypeIds: [] as string[],
        tags: [] as string[],
        photos: [] as { url: string; alt?: string }[],
        isPremium: false,
        draftId: null as string | null,
      };
    }
  });

  const autosaveTimer = useRef<NodeJS.Timeout | null>(null);
  const isMounted = useRef(false);

  useEffect(() => {
    async function load() {
      try {
        const [catsRes, etRes] = await Promise.all([
          fetch("/api/categories").then((r) => r.json()).catch(() => ({ data: [] })),
          fetch("/api/event-types").then((r) => r.json()).catch(() => ({ data: [] })),
        ]);
        setCategories(catsRes.data ?? []);
        setEventTypes(etRes.data ?? []);
      } catch (err) {}
    }
    load();
    isMounted.current = true;
  }, []);

  const validateStep = (s: Step) => {
    if (s === 1) return !!form.name && form.name.trim().length > 1;
    if (s === 2) return form.categoryIds.length > 0 && form.eventTypeIds.length > 0;
    return true;
  };

  const update = (patch: Partial<typeof form>) => {
    setForm((f: any) => {
      const next = { ...f, ...patch };
      try {
        localStorage.setItem("vendor_wizard_draft", JSON.stringify(next));
      } catch {}
      scheduleAutosave(next);
      return next;
    });
  };

  async function scheduleAutosave(nextForm: any) {
    if (autosaveTimer.current) clearTimeout(autosaveTimer.current);
    autosaveTimer.current = setTimeout(() => autosave(nextForm), AUTOSAVE_DELAY);
    setSaveMessage("Changes pending...");
  }

  async function autosave(nextForm: any) {
    setSaving(true);
    try {
      if (nextForm.draftId) {
        await fetch("/api/vendors/autosave", {
          method: "PATCH",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            id: nextForm.draftId,
            name: nextForm.name,
            slug: nextForm.slug,
            description: nextForm.description,
            address: nextForm.address,
            city: nextForm.city,
            region: nextForm.region,
            country: nextForm.country,
            capacityMin: nextForm.capacityMin ? Number(nextForm.capacityMin) : null,
            capacityMax: nextForm.capacityMax ? Number(nextForm.capacityMax) : null,
            priceMinCents: nextForm.priceMinCents ? Number(nextForm.priceMinCents) : null,
            priceMaxCents: nextForm.priceMaxCents ? Number(nextForm.priceMaxCents) : null,
            priceCurrency: nextForm.priceCurrency,
          }),
        });
      } else {
        const res = await fetch("/api/vendors/autosave", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            name: nextForm.name || "Draft",
            slug: nextForm.slug || undefined,
            description: nextForm.description || undefined,
            address: nextForm.address || undefined,
            city: nextForm.city || undefined,
            region: nextForm.region || undefined,
            country: nextForm.country || undefined,
            capacityMin: nextForm.capacityMin ? Number(nextForm.capacityMin) : null,
            capacityMax: nextForm.capacityMax ? Number(nextForm.capacityMax) : null,
            priceMinCents: nextForm.priceMinCents ? Number(nextForm.priceMinCents) : null,
            priceMaxCents: nextForm.priceMaxCents ? Number(nextForm.priceMaxCents) : null,
            priceCurrency: nextForm.priceCurrency,
          }),
        });
        const json = await res.json();
        if (json?.data?.id) {
          setForm((f: any) => {
            const updated = { ...f, draftId: json.data.id };
            try {
              localStorage.setItem("vendor_wizard_draft", JSON.stringify(updated));
            } catch {}
            return updated;
          });
        }
      }
      setSaveMessage(\`Autosaved \${new Date().toLocaleTimeString()}\`);
    } catch (err) {
      console.error("Autosave failed", err);
      setSaveMessage("Autosave failed");
    } finally {
      setSaving(false);
      setTimeout(() => setSaveMessage(null), 3500);
    }
  }

  useEffect(() => {
    return () => {
      if (autosaveTimer.current) {
        clearTimeout(autosaveTimer.current);
        autosave(form);
      }
    };
  // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const uploadPhoto = async (file: File) => {
    const fd = new FormData();
    fd.append("file", file);
    const res = await fetch("/api/upload", { method: "POST", body: fd });
    const json = await res.json();
    if (json.url) {
      update({ photos: [...form.photos, { url: json.url, alt: file.name }] });
    }
  };

  const submit = async () => {
    if (!validateStep(1)) {
      alert("Please provide a valid name.");
      setStep(1);
      return;
    }
    if (!validateStep(2)) {
      alert("Please select at least one category and one event type.");
      setStep(2);
      return;
    }

    setLoading(true);
    try {
      const payload: any = {
        name: form.name,
        slug: form.slug || form.name.toLowerCase().replace(/\s+/g, "-"),
        description: form.description,
        address: form.address,
        city: form.city,
        region: form.region,
        country: form.country,
        capacityMin: form.capacityMin ? Number(form.capacityMin) : null,
        capacityMax: form.capacityMax ? Number(form.capacityMax) : null,
        priceMinCents: form.priceMinCents ? Number(form.priceMinCents) : null,
        priceMaxCents: form.priceMaxCents ? Number(form.priceMaxCents) : null,
        priceCurrency: form.priceCurrency,
        categoryIds: form.categoryIds,
        eventTypeIds: form.eventTypeIds,
        ownerId: (session as any)?.user?.id || null,
        photos: form.photos,
        published: false,
      };

      let vendorId = form.draftId;
      if (vendorId) {
        await fetch(`/api/vendors/${vendorId}`, {
          method: "PATCH",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify(payload),
        });
      } else {
        const res = await fetch("/api/vendors", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify(payload),
        });
        const json = await res.json();
        vendorId = json?.data?.id;
      }

      if (!vendorId) throw new Error("Failed to create vendor.");

      await fetch(`/api/vendors/${vendorId}`, {
        method: "PATCH",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          categoryIds: form.categoryIds,
          eventTypeIds: form.eventTypeIds,
          photos: form.photos,
          published: false,
        }),
      });

      if (form.isPremium) {
        const priceId = process.env.NEXT_PUBLIC_STRIPE_PRICE_PREMIUM_ID;
        const body = {
          priceId: priceId,
          successUrl: `${location.origin}/dashboard?checkout=success`,
          cancelUrl: `${location.origin}/dashboard?checkout=cancel`,
          metadata: { vendorId },
        };

        const checkoutRes = await fetch("/api/stripe/create-checkout-session", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify(body),
        });
        const checkoutJson = await checkoutRes.json();
        if (checkoutJson?.url) {
          window.location.href = checkoutJson.url;
          return;
        }
      }

      localStorage.removeItem("vendor_wizard_draft");
      router.push("/dashboard");
    } catch (err) {
      console.error(err);
      alert("Failed to create listing.");
    } finally {
      setLoading(false);
    }
  };

  const next = () => {
    if (!validateStep(step)) {
      alert("Please complete required fields before continuing.");
      return;
    }
    setStep((s) => (s < 5 ? (s + 1) as Step : s));
  };
  const prev = () => setStep((s) => (s > 1 ? (s - 1) as Step : s));

  return (
    <div>
      <div className="mb-6 flex items-center justify-between">
        <div className="flex items-center space-x-2 text-sm text-gray-500">
          <div className={`px-3 py-1 rounded ${step >= 1 ? "bg-brand text-white" : "bg-gray-100"}`}>1</div>
          <div>Create</div>
          <div className={`px-3 py-1 rounded ${step >= 2 ? "bg-brand text-white" : "bg-gray-100"}`}>2</div>
          <div>Details</div>
          <div className={`px-3 py-1 rounded ${step >= 3 ? "bg-brand text-white" : "bg-gray-100"}`}>3</div>
          <div>Photos</div>
          <div className={`px-3 py-1 rounded ${step >= 4 ? "bg-brand text-white" : "bg-gray-100"}`}>4</div>
          <div>Pricing</div>
          <div className={`px-3 py-1 rounded ${step >= 5 ? "bg-brand text-white" : "bg-gray-100"}`}>5</div>
          <div>Review</div>
        </div>

        <div className="text-xs text-gray-500">
          {saving ? <span>Saving...</span> : saveMessage ? <span>{saveMessage}</span> : <span>All changes saved</span>}
        </div>
      </div>

      {step === 1 && (
        <section className="space-y-4">
          <label className="block">
            <span className="text-sm font-medium">Business / Vendor Name</span>
            <input className="mt-1 block w-full border rounded p-2" value={form.name} onChange={(e) => update({ name: e.target.value })} />
          </label>

          <label className="block">
            <span className="text-sm font-medium">Slug (optional)</span>
            <input className="mt-1 block w-full border rounded p-2" value={form.slug} onChange={(e) => update({ slug: e.target.value })} />
            <p className="text-xs text-gray-500 mt-1">Used in public URL (e.g. my-venue).</p>
          </label>

          <label className="block">
            <span className="text-sm font-medium">Short description</span>
            <textarea className="mt-1 block w-full border rounded p-2" rows={4} value={form.description} onChange={(e) => update({ description: e.target.value })} />
          </label>

          <div className="flex justify-between">
            <button onClick={next} className="bg-brand text-white px-4 py-2 rounded">Next</button>
          </div>
        </section>
      )}

      {step === 2 && (
        <section className="space-y-4">
          <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
            <label>
              <span className="text-sm font-medium">Address</span>
              <input className="mt-1 block w-full border rounded p-2" value={form.address} onChange={(e) => update({ address: e.target.value })} />
            </label>
            <label>
              <span className="text-sm font-medium">City</span>
              <input className="mt-1 block w-full border rounded p-2" value={form.city} onChange={(e) => update({ city: e.target.value })} />
            </label>
            <label>
              <span className="text-sm font-medium">Region</span>
              <input className="mt-1 block w-full border rounded p-2" value={form.region} onChange={(e) => update({ region: e.target.value })} />
            </label>
            <label>
              <span className="text-sm font-medium">Country</span>
              <input className="mt-1 block w-full border rounded p-2" value={form.country} onChange={(e) => update({ country: e.target.value })} />
            </label>
          </div>

          <div>
            <span className="text-sm font-medium">Categories</span>
            <div className="grid grid-cols-2 md:grid-cols-4 gap-2 mt-2">
              {categories.map((c) => (
                <label key={c.id} className={`p-2 border rounded cursor-pointer ${form.categoryIds.includes(c.id) ? "bg-brand text-white" : "bg-white"}`}>
                  <input
                    type="checkbox"
                    className="mr-2"
                    checked={form.categoryIds.includes(c.id)}
                    onChange={(e) =>
                      update({
                        categoryIds: e.target.checked ? [...form.categoryIds, c.id] : form.categoryIds.filter((id: string) => id !== c.id),
                      })
                    }
                  />
                  {c.name}
                </label>
              ))}
            </div>
          </div>

          <div>
            <span className="text-sm font-medium">Event Types</span>
            <div className="grid grid-cols-2 md:grid-cols-4 gap-2 mt-2">
              {eventTypes.map((et) => (
                <label key={et.id} className={`p-2 border rounded ${form.eventTypeIds.includes(et.id) ? "bg-brand text-white" : "bg-white"}`}>
                  <input
                    type="checkbox"
                    className="mr-2"
                    checked={form.eventTypeIds.includes(et.id)}
                    onChange={(e) =>
                      update({
                        eventTypeIds: e.target.checked ? [...form.eventTypeIds, et.id] : form.eventTypeIds.filter((id: string) => id !== et.id),
                      })
                    }
                  />
                  {et.name}
                </label>
              ))}
            </div>
          </div>

          <div className="flex justify-between">
            <button onClick={prev} className="px-4 py-2 rounded border">Back</button>
            <button onClick={next} className="bg-brand text-white px-4 py-2 rounded">Next</button>
          </div>
        </section>
      )}

      {step === 3 && (
        <section className="space-y-4">
          <div>
            <span className="text-sm font-medium">Upload photos</span>
            <div className="mt-2">
              <input
                type="file"
                accept="image/*"
                onChange={async (e) => {
                  const file = e.target.files?.[0];
                  if (file) await uploadPhoto(file);
                }}
              />
            </div>
            <div className="grid grid-cols-3 gap-3 mt-4">
              {form.photos.map((p: any, idx: number) => (
                <div key={idx} className="border rounded overflow-hidden">
                  <img src={p.url} alt={p.alt} className="w-full h-24 object-cover" />
                </div>
              ))}
            </div>
          </div>

          <div className="flex justify-between">
            <button onClick={prev} className="px-4 py-2 rounded border">Back</button>
            <button onClick={next} className="bg-brand text-white px-4 py-2 rounded">Next</button>
          </div>
        </section>
      )}

      {step === 4 && (
        <section className="space-y-4">
          <div className="grid grid-cols-1 md:grid-cols-4 gap-3">
            <label>
              <span className="text-sm font-medium">Min Capacity</span>
              <input className="mt-1 block w-full border rounded p-2" value={form.capacityMin} onChange={(e) => update({ capacityMin: e.target.value })} />
            </label>
            <label>
              <span className="text-sm font-medium">Max Capacity</span>
              <input className="mt-1 block w-full border rounded p-2" value={form.capacityMax} onChange={(e) => update({ capacityMax: e.target.value })} />
            </label>
            <label>
              <span className="text-sm font-medium">Price min (USD)</span>
              <input className="mt-1 block w-full border rounded p-2" value={form.priceMinCents ? String(Number(form.priceMinCents) / 100) : ""} onChange={(e) => update({ priceMinCents: e.target.value ? String(Math.round(Number(e.target.value) * 100)) : "" })} />
            </label>
            <label>
              <span className="text-sm font-medium">Price max (USD)</span>
              <input className="mt-1 block w-full border rounded p-2" value={form.priceMaxCents ? String(Number(form.priceMaxCents) / 100) : ""} onChange={(e) => update({ priceMaxCents: e.target.value ? String(Math.round(Number(e.target.value) * 100)) : "" })} />
            </label>
          </div>

          <label className="flex items-center space-x-3">
            <input type="checkbox" checked={form.isPremium} onChange={(e) => update({ isPremium: e.target.checked })} />
            <span className="text-sm">Purchase Premium Listing (featured)</span>
          </label>

          <div className="flex justify-between">
            <button onClick={prev} className="px-4 py-2 rounded border">Back</button>
            <button onClick={next} className="bg-brand text-white px-4 py-2 rounded">Next</button>
          </div>
        </section>
      )}

      {step === 5 && (
        <section className="space-y-4">
          <h3 className="font-medium">Review your listing</h3>
          <div className="p-4 border rounded bg-gray-50">
            <h4 className="font-semibold">{form.name}</h4>
            <p className="text-sm text-gray-700">{form.description}</p>
            <div className="text-sm text-gray-600 mt-2">
              <div>{form.city} • {form.country}</div>
              <div>Categories: {form.categoryIds.length}</div>
              <div>Event types: {form.eventTypeIds.length}</div>
              <div>Photos: {form.photos.length}</div>
              <div>Premium: {form.isPremium ? "Yes" : "No"}</div>
              <div>Draft ID: {form.draftId ?? "not saved yet"}</div>
            </div>
          </div>

          <div className="flex justify-between">
            <button onClick={prev} className="px-4 py-2 rounded border">Back</button>
            <button onClick={submit} disabled={loading} className="bg-brand text-white px-4 py-2 rounded">
              {loading ? "Saving..." : "Create Listing"}
            </button>
          </div>
        </section>
      )}
    </div>
  );
}
EOF

# components VendorCard
cat > src/components/VendorCard.tsx <<'EOF'
import Link from "next/link";

export default function VendorCard({ vendor }: any) {
  return (
    <Link href={`/vendors/${vendor.slug}`} className="block bg-white rounded shadow overflow-hidden">
      <img src={vendor.photos?.[0]?.url ?? "https://placehold.co/600x400"} alt={vendor.name} className="w-full h-40 object-cover" />
      <div className="p-3">
        <h3 className="font-medium">{vendor.name}</h3>
        <p className="text-sm text-gray-500">{vendor.city}</p>
      </div>
    </Link>
  );
}
EOF

# API: vendors index
cat > src/pages/api/vendors/index.ts <<'EOF'
import type { NextApiRequest, NextApiResponse } from "next";
import { prisma } from "@/lib/prisma";

export default async function handler(req: NextApiRequest, res: NextApiResponse) {
  try {
    if (req.method === "GET") {
      const { q, category, eventType, city, page = "1", perPage = "12" } = req.query;
      const pageNum = parseInt(page as string, 10) || 1;
      const per = parseInt(perPage as string, 10) || 12;

      const where: any = { published: true };

      if (q) {
        where.OR = [
          { name: { contains: String(q), mode: "insensitive" } },
          { description: { contains: String(q), mode: "insensitive" } },
        ];
      }

      if (city) where.city = { equals: String(city), mode: "insensitive" };
      if (category) where.categories = { some: { slug: String(category) } };
      if (eventType) where.eventTypes = { some: { slug: String(eventType) } };

      const data = await prisma.vendor.findMany({
        where,
        include: { photos: true, categories: true },
        skip: (pageNum - 1) * per,
        take: per,
      });

      const total = await prisma.vendor.count({ where });

      res.status(200).json({ data, meta: { total, page: pageNum, per } });
      return;
    }

    if (req.method === "POST") {
      const payload = req.body;
      const vendor = await prisma.vendor.create({
        data: {
          name: payload.name,
          slug: payload.slug,
          description: payload.description,
          address: payload.address,
          city: payload.city,
          country: payload.country,
          capacityMin: payload.capacityMin,
          capacityMax: payload.capacityMax,
          priceMinCents: payload.priceMinCents,
          priceMaxCents: payload.priceMaxCents,
          published: false,
          categories: payload.categoryIds ? { connect: payload.categoryIds.map((id: string) => ({ id })) } : undefined,
          eventTypes: payload.eventTypeIds ? { connect: payload.eventTypeIds.map((id: string) => ({ id })) } : undefined,
          ownerId: payload.ownerId || null,
        },
      });
      res.status(201).json({ data: vendor });
      return;
    }

    res.setHeader("Allow", ["GET", "POST"]);
    res.status(405).end(`Method ${req.method} Not Allowed`);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: "Server error" });
  }
}
EOF

# API: vendors [id]
cat > src/pages/api/vendors/[id].ts <<'EOF'
import type { NextApiRequest, NextApiResponse } from "next";
import { prisma } from "@/lib/prisma";

export default async function handler(req: NextApiRequest, res: NextApiResponse) {
  const vendorId = req.query.id as string;

  if (!vendorId) return res.status(400).json({ error: "Missing id" });

  try {
    if (req.method === "GET") {
      const vendor = await prisma.vendor.findUnique({
        where: { id: vendorId },
        include: { photos: true, categories: true, eventTypes: true },
      });
      if (!vendor) return res.status(404).json({ error: "Not found" });
      return res.status(200).json({ data: vendor });
    }

    if (req.method === "PATCH") {
      const payload = req.body;
      const updated = await prisma.vendor.update({
        where: { id: vendorId },
        data: payload,
      });
      return res.status(200).json({ data: updated });
    }

    if (req.method === "DELETE") {
      await prisma.vendor.delete({ where: { id: vendorId } });
      return res.status(204).end();
    }

    res.setHeader("Allow", ["GET", "PATCH", "DELETE"]);
    res.status(405).end(`Method ${req.method} Not Allowed`);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: "Server error" });
  }
}
EOF

# API: autosave
cat > src/pages/api/vendors/autosave.ts <<'EOF'
import type { NextApiRequest, NextApiResponse } from "next";
import { getSession } from "next-auth/react";
import { prisma } from "@/lib/prisma";

export default async function handler(req: NextApiRequest, res: NextApiResponse) {
  const session = await getSession({ req });
  if (!session?.user?.email) {
    return res.status(401).json({ error: "Authentication required" });
  }

  try {
    if (req.method === "POST") {
      const payload = req.body;
      const vendor = await prisma.vendor.create({
        data: {
          name: payload.name || "Draft",
          slug: payload.slug || `draft-${Date.now()}`,
          description: payload.description || "",
          address: payload.address || null,
          city: payload.city || null,
          region: payload.region || null,
          country: payload.country || null,
          capacityMin: payload.capacityMin ?? null,
          capacityMax: payload.capacityMax ?? null,
          priceMinCents: payload.priceMinCents ?? null,
          priceMaxCents: payload.priceMaxCents ?? null,
          priceCurrency: payload.priceCurrency || "USD",
          published: false,
          ownerId: (session.user as any).id || undefined,
        },
      });
      return res.status(201).json({ data: vendor });
    }

    if (req.method === "PATCH") {
      const payload = req.body;
      if (!payload.id) return res.status(400).json({ error: "Missing id" });

      const existing = await prisma.vendor.findUnique({ where: { id: payload.id } });
      if (!existing) return res.status(404).json({ error: "Draft not found" });

      const userRole = (session.user as any).role;
      const userId = (session.user as any).id;
      if (existing.ownerId && existing.ownerId !== userId && userRole !== "ADMIN") {
        return res.status(403).json({ error: "Forbidden" });
      }

      const updated = await prisma.vendor.update({
        where: { id: payload.id },
        data: {
          name: payload.name ?? existing.name,
          slug: payload.slug ?? existing.slug,
          description: payload.description ?? existing.description,
          address: payload.address ?? existing.address,
          city: payload.city ?? existing.city,
          region: payload.region ?? existing.region,
          country: payload.country ?? existing.country,
          capacityMin: payload.capacityMin ?? existing.capacityMin,
          capacityMax: payload.capacityMax ?? existing.capacityMax,
          priceMinCents: payload.priceMinCents ?? existing.priceMinCents,
          priceMaxCents: payload.priceMaxCents ?? existing.priceMaxCents,
        },
      });

      return res.status(200).json({ data: updated });
    }

    res.setHeader("Allow", ["POST", "PATCH"]);
    res.status(405).end(`Method ${req.method} Not Allowed`);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: "Server error" });
  }
}
EOF

# API: claim creation
cat > src/pages/api/vendors/claim.ts <<'EOF'
import type { NextApiRequest, NextApiResponse } from "next";
import { getSession } from "next-auth/react";
import { prisma } from "@/lib/prisma";

export default async function handler(req: NextApiRequest, res: NextApiResponse) {
  if (req.method !== "POST") return res.status(405).end("Method not allowed");

  const session = await getSession({ req });
  const { slug, message } = req.body;
  if (!slug) return res.status(400).json({ error: "Missing slug" });

  try {
    const vendor = await prisma.vendor.findUnique({ where: { slug } });
    if (!vendor) return res.status(404).json({ error: "Vendor not found" });

    const claim = await prisma.claim.create({
      data: {
        vendorId: vendor.id,
        userId: session?.user?.id as string | undefined || undefined,
        email: (session?.user?.email as string) || (req.body.email ?? "unknown"),
        message: message ?? undefined,
        status: "PENDING",
      },
    });

    return res.status(201).json({ data: claim });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: "Server error" });
  }
}
EOF

# API: admin claims handler
cat > src/pages/api/admin/claims/[id].ts <<'EOF'
import type { NextApiRequest, NextApiResponse } from "next";
import { getSession } from "next-auth/react";
import { prisma } from "@/lib/prisma";

export default async function handler(req: NextApiRequest, res: NextApiResponse) {
  const session = await getSession({ req });
  if (!session || (session as any).user?.role !== "ADMIN") {
    return res.status(403).json({ error: "Forbidden" });
  }

  const id = req.query.id as string;
  if (!id) return res.status(400).json({ error: "Missing id" });

  try {
    const claim = await prisma.claim.findUnique({ where: { id } });
    if (!claim) return res.status(404).json({ error: "Claim not found" });

    if (req.method === "PATCH") {
      const updatedClaim = await prisma.claim.update({ where: { id }, data: { status: "APPROVED" } });
      if (claim.userId) {
        await prisma.vendor.update({ where: { id: claim.vendorId }, data: { ownerId: claim.userId } });
      }
      return res.status(200).json({ data: updatedClaim });
    }

    if (req.method === "DELETE") {
      const updatedClaim = await prisma.claim.update({ where: { id }, data: { status: "REJECTED" } });
      return res.status(200).json({ data: updatedClaim });
    }

    res.setHeader("Allow", ["PATCH", "DELETE"]);
    res.status(405).end(`Method ${req.method} Not Allowed`);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: "Server error" });
  }
}
EOF

# API: admin reviews endpoint
cat > src/pages/api/admin/reviews/[id].ts <<'EOF'
import type { NextApiRequest, NextApiResponse } from "next";
import { prisma } from "@/lib/prisma";
import { getSession } from "next-auth/react";

export default async function handler(req: NextApiRequest, res: NextApiResponse) {
  const reviewId = req.query.id as string;
  if (!reviewId) return res.status(400).json({ error: "Missing id" });

  const session = await getSession({ req });
  if (!session || (session as any).user?.role !== "ADMIN") {
    return res.status(403).json({ error: "Forbidden" });
  }

  try {
    if (req.method === "PATCH") {
      const updated = await prisma.review.update({ where: { id: reviewId }, data: { approved: true } });
      return res.status(200).json({ data: updated });
    }

    if (req.method === "DELETE") {
      await prisma.review.delete({ where: { id: reviewId } });
      return res.status(204).end();
    }
    res.setHeader("Allow", ["PATCH", "DELETE"]);
    res.status(405).end(`Method ${req.method} Not Allowed`);
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: "Server error" });
  }
}
EOF

# API: categories
cat > src/pages/api/categories.ts <<'EOF'
import type { NextApiRequest, NextApiResponse } from "next";
import { prisma } from "@/lib/prisma";

export default async function handler(req: NextApiRequest, res: NextApiResponse) {
  if (req.method !== "GET") return res.status(405).end("Method not allowed");
  try {
    const categories = await prisma.category.findMany({ where: { parentId: null }, include: { children: true } });
    res.status(200).json({ data: categories });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: "Server error" });
  }
}
EOF

# API: event-types
cat > src/pages/api/event-types.ts <<'EOF'
import type { NextApiRequest, NextApiResponse } from "next";
import { prisma } from "@/lib/prisma";

export default async function handler(req: NextApiRequest, res: NextApiResponse) {
  if (req.method !== "GET") return res.status(405).end("Method not allowed");
  try {
    const eventTypes = await prisma.eventType.findMany({ orderBy: { name: "asc" } });
    res.status(200).json({ data: eventTypes });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: "Server error" });
  }
}
EOF

# API: Stripe create-checkout-session
cat > src/pages/api/stripe/create-checkout-session.ts <<'EOF'
import type { NextApiRequest, NextApiResponse } from "next";
import { stripe } from "@/lib/stripe";

export default async function handler(req: NextApiRequest, res: NextApiResponse) {
  if (req.method !== "POST") return res.status(405).end("Method not allowed");

  try {
    const { priceId, successUrl, cancelUrl, metadata = {} } = req.body;

    const session = await stripe.checkout.sessions.create({
      mode: "subscription", // or "payment" for one-time
      payment_method_types: ["card"],
      line_items: [{ price: priceId, quantity: 1 }],
      success_url: successUrl || `${process.env.SITE_URL}/?checkout=success`,
      cancel_url: cancelUrl || `${process.env.SITE_URL}/?checkout=cancel`,
      metadata,
    });

    res.status(200).json({ url: session.url });
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: "Stripe error" });
  }
}
EOF

# API: Stripe webhook (with auto-publish logic)
cat > src/pages/api/stripe/webhook.ts <<'EOF'
import type { NextApiRequest, NextApiResponse } from "next";
import { stripe } from "@/lib/stripe";
import { buffer } from "micro";
import { prisma } from "@/lib/prisma";

export const config = {
  api: {
    bodyParser: false,
  },
};

export default async function handler(req: NextApiRequest, res: NextApiResponse) {
  const sig = req.headers["stripe-signature"] as string | undefined;
  const webhookSecret = process.env.STRIPE_WEBHOOK_SECRET || "";

  if (!sig || !webhookSecret) return res.status(400).send("Missing signature or webhook secret");

  const buf = await buffer(req);

  let event;
  try {
    event = stripe.webhooks.constructEvent(buf.toString(), sig, webhookSecret);
  } catch (err: any) {
    console.error("Webhook signature verification failed.", err.message);
    return res.status(400).send(\`Webhook Error: \${err.message}\`);
  }

  try {
    switch (event.type) {
      case "checkout.session.completed": {
        const session = event.data.object as any;

        const vendorId = session.metadata?.vendorId;
        if (vendorId) {
          const full = await stripe.checkout.sessions.retrieve(session.id, {
            expand: ["line_items.data.price.product", "line_items.data.price"],
          });

          const price = (full as any).line_items?.data?.[0]?.price;
          const priceId = price?.id ?? null;
          const product = price?.product ?? null;
          const productId = typeof product === "string" ? product : product?.id ?? null;

          await prisma.vendor.updateMany({
            where: { id: vendorId },
            data: {
              isPremium: true,
              published: true,
              stripePriceId: priceId ?? undefined,
              stripeProductId: productId ?? undefined,
            },
          });

          console.log(\`Marked vendor \${vendorId} premium & published via Stripe checkout.\`);
        }

        break;
      }
      case "invoice.payment_succeeded": {
        break;
      }
      default:
        console.log(\`Unhandled event type \${event.type}\`);
    }
  } catch (err) {
    console.error("Webhook handler error", err);
    return res.status(500).send("Webhook processing failed");
  }

  res.status(200).json({ received: true });
}
EOF

# API: upload (file upload to Supabase)
cat > src/pages/api/upload.ts <<'EOF'
import type { NextApiRequest, NextApiResponse } from "next";
import { supabase } from "@/lib/supabaseClient";
import formidable from "formidable";
import fs from "fs";
import { v4 as uuidv4 } from "uuid";

export const config = {
  api: {
    bodyParser: false,
  },
};

export default async function handler(req: NextApiRequest, res: NextApiResponse) {
  if (req.method !== "POST") return res.status(405).end("Method not allowed");

  const form = new formidable.IncomingForm();
  form.parse(req, async (err, fields: any, files: any) => {
    if (err) return res.status(500).json({ error: "Error parsing form" });

    try {
      const file = files.file;
      const buffer = fs.readFileSync(file.filepath);
      const key = `uploads/${uuidv4()}_${file.originalFilename}`;
      const bucket = "public"; // ensure this bucket exists in Supabase

      const { data, error } = await supabase.storage.from(bucket).upload(key, buffer, {
        contentType: file.mimetype,
        upsert: false,
      });

      if (error) {
        console.error(error);
        return res.status(500).json({ error: error.message });
      }

      const publicUrl = supabase.storage.from(bucket).getPublicUrl(data.path).data.publicUrl;
      return res.status(200).json({ url: publicUrl });
    } catch (uploadErr) {
      console.error(uploadErr);
      return res.status(500).json({ error: "Upload failed" });
    }
  });
}
EOF

# NextAuth config
cat > src/pages/api/auth/[...nextauth].ts <<'EOF'
import NextAuth from "next-auth";
import GoogleProvider from "next-auth/providers/google";
import EmailProvider from "next-auth/providers/email";
import { PrismaAdapter } from "@next-auth/prisma-adapter";
import { prisma } from "@/lib/prisma";
import nodemailer from "nodemailer";

export default NextAuth({
  adapter: PrismaAdapter(prisma),
  providers: [
    EmailProvider({
      server: {
        host: process.env.SMTP_HOST,
        port: Number(process.env.SMTP_PORT || 587),
        auth: {
          user: process.env.SMTP_USER,
          pass: process.env.SMTP_PASS,
        },
      },
      from: process.env.EMAIL_FROM,
      sendVerificationRequest: async ({ identifier, url, provider }) => {
        const transporter = nodemailer.createTransport({
          host: provider.server?.host,
          port: provider.server?.port,
          auth: provider.server?.auth,
        });
        await transporter.sendMail({
          to: identifier,
          from: provider.from,
          subject: "Sign in to Event Directory",
          text: `Click the link to sign in: ${url}`,
          html: `<p>Click <a href="${url}">here</a> to sign in.</p>`,
        });
      },
    }),
    GoogleProvider({
      clientId: process.env.GOOGLE_CLIENT_ID || "",
      clientSecret: process.env.GOOGLE_CLIENT_SECRET || "",
    }),
  ],
  secret: process.env.NEXTAUTH_SECRET,
  session: { strategy: "database" },
  callbacks: {
    async session({ session, user }) {
      if (session?.user) {
        session.user.id = user.id;
        session.user.role = user.role;
      }
      return session;
    },
  },
});
EOF

# vendors claim page
cat > src/pages/vendors/claim.tsx <<'EOF'
import { useState } from "react";
import { useSession } from "next-auth/react";
import Head from "next/head";
import { useRouter } from "next/router";

export default function ClaimPage() {
  const { data: session } = useSession();
  const router = useRouter();

  const [slug, setSlug] = useState("");
  const [message, setMessage] = useState("");
  const [submitting, setSubmitting] = useState(false);

  async function submit() {
    setSubmitting(true);
    try {
      const res = await fetch("/api/vendors/claim", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ slug, message }),
      });
      if (!res.ok) {
        const json = await res.json();
        throw new Error(json?.error || "Failed to create claim");
      }
      alert("Claim submitted. Admin will review and respond.");
      router.push("/dashboard");
    } catch (err: any) {
      console.error(err);
      alert(err.message || "Claim failed");
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <>
      <Head>
        <title>Claim a Listing — Event Directory</title>
      </Head>
      <main className="container py-8">
        <div className="bg-white rounded shadow p-6 max-w-lg">
          <h1 className="text-2xl font-semibold mb-4">Claim a Listing</h1>
          <p className="text-sm text-gray-600 mb-4">Enter the listing slug (e.g. my-venue) or paste a link to the listing you want to claim.</p>

          <label className="block mb-3">
            <span className="text-sm">Listing slug</span>
            <input className="mt-1 block w-full border rounded p-2" value={slug} onChange={(e) => setSlug(e.target.value)} />
          </label>

          <label className="block mb-4">
            <span className="text-sm">Message (optional)</span>
            <textarea className="mt-1 block w-full border rounded p-2" rows={4} value={message} onChange={(e) => setMessage(e.target.value)} />
          </label>

          <div className="flex justify-between">
            <button onClick={() => router.back()} className="px-4 py-2 rounded border">Back</button>
            <button onClick={submit} disabled={submitting} className="bg-brand text-white px-4 py-2 rounded">
              {submitting ? "Submitting..." : "Submit Claim"}
            </button>
          </div>
        </div>
      </main>
    </>
  );
}
EOF

# admin dashboard (extended)
cat > src/pages/dashboard/admin.tsx <<'EOF'
import { GetServerSideProps } from "next";
import { getSession } from "next-auth/react";
import { prisma } from "@/lib/prisma";
import Link from "next/link";
import { useState } from "react";

export const getServerSideProps: GetServerSideProps = async (ctx) => {
  const session = await getSession(ctx);
  if (!session || (session as any)?.user?.role !== "ADMIN") {
    return {
      redirect: {
        destination: "/api/auth/signin?callbackUrl=/dashboard/admin",
        permanent: false,
      },
    };
  }

  const pendingVendors = await prisma.vendor.findMany({
    where: { published: false },
    include: { photos: true, owner: true, categories: true, eventTypes: true },
    orderBy: { createdAt: "desc" },
  });

  const pendingReviews = await prisma.review.findMany({
    where: { approved: false },
    include: { vendor: true, author: true },
    orderBy: { createdAt: "desc" },
    take: 50,
  });

  const pendingClaims = await prisma.claim.findMany({
    where: { status: "PENDING" },
    include: { vendor: true, user: true },
    orderBy: { createdAt: "desc" },
  });

  return {
    props: {
      pendingVendors: JSON.parse(JSON.stringify(pendingVendors)),
      pendingReviews: JSON.parse(JSON.stringify(pendingReviews)),
      pendingClaims: JSON.parse(JSON.stringify(pendingClaims)),
    },
  };
};

export default function AdminPanel({ pendingVendors, pendingReviews, pendingClaims }: any) {
  const [vendors, setVendors] = useState<any[]>(pendingVendors);
  const [reviews, setReviews] = useState<any[]>(pendingReviews);
  const [claims, setClaims] = useState<any[]>(pendingClaims);

  async function approveVendor(id: string) {
    try {
      const res = await fetch(`/api/vendors/${id}`, {
        method: "PATCH",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ published: true }),
      });
      if (!res.ok) throw new Error("Failed");
      setVendors((v) => v.filter((item) => item.id !== id));
    } catch (err) {
      alert("Approve failed");
    }
  }

  async function rejectVendor(id: string) {
    try {
      const res = await fetch(`/api/vendors/${id}`, { method: "DELETE" });
      if (!res.ok) throw new Error("Failed");
      setVendors((v) => v.filter((item) => item.id !== id));
    } catch (err) {
      alert("Reject failed");
    }
  }

  async function approveReview(id: string) {
    try {
      const res = await fetch(`/api/admin/reviews/${id}`, {
        method: "PATCH",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ approved: true }),
      });
      if (!res.ok) throw new Error("Failed");
      setReviews((r) => r.filter((item) => item.id !== id));
    } catch (err) {
      alert("Approve review failed");
    }
  }

  async function approveClaim(id: string) {
    try {
      const res = await fetch(`/api/admin/claims/${id}`, {
        method: "PATCH",
      });
      if (!res.ok) throw new Error("Failed");
      setClaims((c) => c.filter((item) => item.id !== id));
    } catch (err) {
      alert("Approve claim failed");
    }
  }

  async function rejectClaim(id: string) {
    try {
      const res = await fetch(`/api/admin/claims/${id}`, {
        method: "DELETE",
      });
      if (!res.ok) throw new Error("Failed");
      setClaims((c) => c.filter((item) => item.id !== id));
    } catch (err) {
      alert("Reject claim failed");
    }
  }

  return (
    <main className="container py-8">
      <div className="flex items-center justify-between mb-6">
        <h1 className="text-2xl font-semibold">Admin Moderation</h1>
        <Link href="/" className="text-brand">View Site</Link>
      </div>

      <section className="mb-8">
        <h2 className="font-semibold mb-3">Pending Vendor Listings ({vendors.length})</h2>
        {vendors.length === 0 && <div className="bg-white p-4 rounded shadow">No pending vendors.</div>}
        <div className="space-y-4">
          {vendors.map((v) => (
            <div key={v.id} className="bg-white p-4 rounded shadow flex">
              <div className="w-32 h-24 mr-4">
                <img src={v.photos?.[0]?.url ?? "https://placehold.co/400x300"} className="w-full h-full object-cover rounded" />
              </div>
              <div className="flex-1">
                <h3 className="font-semibold">{v.name}</h3>
                <div className="text-sm text-gray-600">{v.city} • {v.country}</div>
                <div className="text-sm text-gray-700 mt-2">{v.description?.slice(0, 200)}</div>

                <div className="mt-3 space-x-2">
                  <button onClick={() => approveVendor(v.id)} className="px-3 py-1 rounded bg-green-600 text-white text-sm">Approve</button>
                  <button onClick={() => rejectVendor(v.id)} className="px-3 py-1 rounded bg-red-600 text-white text-sm">Reject</button>
                  <Link href={`/vendors/${v.slug}`} className="px-3 py-1 rounded border text-sm">View</Link>
                </div>
              </div>
            </div>
          ))}
        </div>
      </section>

      <section className="mb-8">
        <h2 className="font-semibold mb-3">Pending Claims ({claims.length})</h2>
        {claims.length === 0 && <div className="bg-white p-4 rounded shadow">No pending claims.</div>}
        <div className="space-y-4">
          {claims.map((c) => (
            <div key={c.id} className="bg-white p-4 rounded shadow flex">
              <div className="flex-1">
                <h3 className="font-semibold">{c.vendor?.name} (slug: {c.vendor?.slug})</h3>
                <div className="text-sm text-gray-600">Claim by: {c.user?.email ?? c.email}</div>
                <div className="text-sm text-gray-700 mt-2">{c.message}</div>

                <div className="mt-3 space-x-2">
                  <button onClick={() => approveClaim(c.id)} className="px-3 py-1 rounded bg-green-600 text-white text-sm">Approve</button>
                  <button onClick={() => rejectClaim(c.id)} className="px-3 py-1 rounded bg-red-600 text-white text-sm">Reject</button>
                </div>
              </div>
            </div>
          ))}
        </div>
      </section>

      <section>
        <h2 className="font-semibold mb-3">Pending Reviews ({reviews.length})</h2>
        {reviews.length === 0 && <div className="bg-white p-4 rounded shadow">No pending reviews.</div>}
        <div className="space-y-3">
          {reviews.map((r) => (
            <div key={r.id} className="bg-white p-3 rounded shadow">
              <div className="flex items-center justify-between">
                <div>
                  <div className="font-semibold">{r.title ?? "Review"}</div>
                  <div className="text-sm text-gray-600">Vendor: {r.vendor?.name} • Author: {r.author?.email}</div>
                </div>
                <div className="space-x-2">
                  <button onClick={() => approveReview(r.id)} className="px-3 py-1 rounded bg-green-600 text-white text-sm">Approve</button>
                </div>
              </div>
              <div className="mt-2 text-sm">{r.body}</div>
            </div>
          ))}
        </div>
      </section>
    </main>
  );
}
EOF

# README.md
cat > README.md <<'EOF'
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
EOF

# initialize git
if [ ! -d .git ]; then
  git init
  git add .
  git commit -m "Initial scaffold: event directory"
  echo "Initialized git repository and committed initial scaffold."
else
  echo "Git already initialized."
fi

echo "Done. Next steps:"
echo " 1) Copy .env.example -> .env and set DATABASE_URL, NEXTAUTH_SECRET, SMTP, SUPABASE, STRIPE keys."
echo " 2) npm install"
echo " 3) npx prisma migrate dev --name init"
echo " 4) npx prisma generate"
echo " 5) npm run prisma:seed"
echo " 6) npm run dev"