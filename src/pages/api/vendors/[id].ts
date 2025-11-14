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
