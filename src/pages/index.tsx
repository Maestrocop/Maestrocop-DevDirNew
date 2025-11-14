import type { NextPage } from "next";
import Link from "next/link";
import { prisma } from "@/lib/prisma";
import { InferGetStaticPropsType } from "next";

export const getStaticProps = async () => {
  const vendors = await prisma.vendor.findMany({
    where: { published: true, isFeatured: true },
    take: 6,
    include: { photos: true },
    orderBy: { createdAt: "desc" },
  });

  return { props: { vendors }, revalidate: 60 };
};

const Home: NextPage<InferGetStaticPropsType<typeof getStaticProps>> = ({ vendors }) => {
  return (
    <main>
      <header className="bg-white shadow">
        <div className="container py-6 flex items-center justify-between">
          <h1 className="text-2xl font-semibold">Event Directory</h1>
          <nav className="space-x-4">
            <Link href="/vendors">Browse Vendors</Link>
            <Link href="/dashboard">Dashboard</Link>
          </nav>
        </div>
      </header>

      <section className="container py-12">
        <h2 className="text-xl font-semibold mb-4">Featured Vendors</h2>
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-6">
          {vendors.map((v: any) => (
            <Link key={v.id} href={`/vendors/${v.slug}`} className="block bg-white rounded shadow overflow-hidden">
              <img src={v.photos?.[0]?.url ?? "https://placehold.co/600x400"} alt={v.name} className="w-full h-48 object-cover" />
              <div className="p-4">
                <h3 className="font-semibold">{v.name}</h3>
                <p className="text-sm text-gray-600">{v.city}</p>
              </div>
            </Link>
          ))}
        </div>
      </section>
    </main>
  );
};

export default Home;
