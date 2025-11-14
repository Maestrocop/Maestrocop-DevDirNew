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
