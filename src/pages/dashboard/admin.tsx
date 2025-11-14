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
