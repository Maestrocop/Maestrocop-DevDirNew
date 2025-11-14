import Link from "next/link";

export default function VendorCard({ vendor }: any) {
  return (
    <Link href={`/vendors/${vendor.slug}`} className="block bg-white rounded shadow overflow-hidden">
      <img src={vendor.photos?.[0]?.url ?? "https://placehold.co/600x400"} alt={vendor.name} className="w-full h-40 object-cover" />
      <div className="p-3">
        <h3 className="font-medium">{vendor.name}</h3>
        <p className="text-sm text-gray-500">{vendor.city}</p>
      </div>
    </Link>
  );
}
