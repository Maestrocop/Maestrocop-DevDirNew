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
