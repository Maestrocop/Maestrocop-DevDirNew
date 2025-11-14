import { prisma } from "@/lib/prisma";
import { GetServerSideProps, NextPage } from "next";
import Link from "next/link";

export const getServerSideProps: GetServerSideProps = async ({ params }) => {
  const slug = String(params?.slug);
  const vendor = await prisma.vendor.findUnique({
    where: { slug },
    include: { photos: true, categories: true, eventTypes: true },
  });

  if (!vendor || !vendor.published) {
    return { notFound: true };
  }

  return { props: { vendor } };
};

const VendorDetail: NextPage<any> = ({ vendor }) => {
  return (
    <main className="container py-8">
      <div className="mb-6">
        <Link href="/vendors" className="text-sm text-gray-500">← Back to vendors</Link>
      </div>

      <div className="bg-white shadow rounded p-6">
        <h1 className="text-2xl font-semibold mb-2">{vendor.name}</h1>
        <p className="text-sm text-gray-600 mb-4">{vendor.city} — {vendor.address}</p>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-4 mb-6">
          <div className="md:col-span-2">
            <p className="mb-4">{vendor.description}</p>
            <div className="space-y-2">
              <div><strong>Capacity:</strong> {vendor.capacityMin} — {vendor.capacityMax}</div>
              <div><strong>Price from:</strong> {(vendor.priceMinCents / 100).toLocaleString(undefined, { style: "currency", currency: vendor.priceCurrency })}</div>
              <div><strong>Event types:</strong> {vendor.eventTypes?.map((et: any) => et.name).join(", ")}</div>
              <div><strong>Categories:</strong> {vendor.categories?.map((c: any) => c.name).join(", ")}</div>
            </div>
          </div>

          <aside>
            <div className="mb-4">
              <img src={vendor.photos?.[0]?.url ?? "https://placehold.co/600x400"} className="w-full h-40 object-cover rounded" alt={vendor.name} />
            </div>

            <button className="w-full bg-brand text-white py-2 rounded">Contact Vendor</button>
            <button className="w-full mt-2 border border-gray-200 py-2 rounded">Save</button>
          </aside>
        </div>

        <div>
          <h3 className="font-semibold mb-2">Gallery</h3>
          <div className="grid grid-cols-2 md:grid-cols-4 gap-3">
            {vendor.photos?.map((p: any) => (
              <img key={p.id} src={p.url} alt={p.alt ?? vendor.name} className="w-full h-28 object-cover rounded" />
            ))}
          </div>
        </div>
      </div>
    </main>
  );
};

export default VendorDetail;
