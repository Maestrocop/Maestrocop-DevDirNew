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
