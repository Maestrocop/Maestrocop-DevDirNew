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
