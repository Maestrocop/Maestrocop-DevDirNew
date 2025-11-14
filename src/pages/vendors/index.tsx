import type { NextPage } from "next";
import Link from "next/link";
import { prisma } from "@/lib/prisma";

export const getServerSideProps = async () => {
  const vendors = await prisma.vendor.findMany({
    where: { published: true },
    include: { photos: true, categories: true },
    take: 20,
    orderBy: { createdAt: "desc" },
  });

  const categories = await prisma.category.findMany({ where: { parentId: null } });

  return { props: { vendors, categories } };
};

const VendorsPage: NextPage<any> = ({ vendors, categories }) => {
  return (
    <main className="container py-8">
      <div className="flex items-center justify-between mb-6">
        <h1 className="text-2xl font-semibold">Vendors</h1>
        <Link href="/dashboard" className="text-sm text-brand">My Dashboard</Link>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-4 gap-6">
        <aside className="bg-white p-4 rounded shadow">
          <h3 className="font-medium mb-2">Categories</h3>
          <ul className="text-sm space-y-1">
            {categories.map((c: any) => (
              <li key={c.id}><Link href={`#`}>{c.name}</Link></li>
            ))}
          </ul>
        </aside>

        <section className="lg:col-span-3 space-y-4">
          {vendors.map((v: any) => (
            <Link key={v.id} href={`/vendors/${v.slug}`} className="block bg-white shadow rounded overflow-hidden flex">
              <img src={v.photos?.[0]?.url ?? "https://placehold.co/300x200"} alt={v.name} className="w-40 h-32 object-cover" />
              <div className="p-4">
                <h3 className="font-semibold">{v.name}</h3>
                <p className="text-sm text-gray-600">{v.city} • {v.categories?.[0]?.name}</p>
              </div>
            </Link>
          ))}
        </section>
      </div>
    </main>
  );
};

export default VendorsPage;
