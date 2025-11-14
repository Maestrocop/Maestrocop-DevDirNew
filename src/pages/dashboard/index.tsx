import { getSession } from "next-auth/react";
import { prisma } from "@/lib/prisma";
import Link from "next/link";

export const getServerSideProps = async (ctx: any) => {
  const session = await getSession(ctx);
  if (!session?.user?.email) {
    return { props: { vendors: [] } };
  }
  const user = await prisma.user.findUnique({ where: { email: String(session.user.email) } });
  const vendors = await prisma.vendor.findMany({ where: { ownerId: user?.id } });
  return { props: { vendors } };
};

export default function Dashboard({ vendors }: any) {
  return (
    <main className="container py-8">
      <div className="flex items-center justify-between mb-6">
        <h1 className="text-2xl font-semibold">Vendor Dashboard</h1>
        <Link href="/vendors/create" className="text-brand">Create Listing</Link>
      </div>

      <div className="space-y-4">
        {vendors.length === 0 && <div className="bg-white p-6 rounded shadow">You don't have any vendor listings yet.</div>}
        {vendors.map((v: any) => (
          <div key={v.id} className="bg-white rounded shadow p-4">
            <div className="flex items-center justify-between">
              <div>
                <h3 className="font-semibold">{v.name}</h3>
                <div className="text-sm text-gray-600">{v.city} • {v.published ? "Published" : "Draft"}</div>
              </div>
              <div className="space-x-2">
                <Link href={`/dashboard/edit/${v.id}`} className="text-sm text-brand">Edit</Link>
                <Link href={`/vendors/${v.slug}`} className="text-sm">View</Link>
              </div>
            </div>
          </div>
        ))}
      </div>
    </main>
  );
}
