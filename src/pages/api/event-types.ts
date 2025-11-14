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
