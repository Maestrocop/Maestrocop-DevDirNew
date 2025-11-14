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
