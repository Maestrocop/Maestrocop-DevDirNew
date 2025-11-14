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
