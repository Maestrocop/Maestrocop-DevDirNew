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
