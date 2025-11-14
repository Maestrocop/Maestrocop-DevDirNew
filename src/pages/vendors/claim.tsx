import { useState } from "react";
import { useSession } from "next-auth/react";
import Head from "next/head";
import { useRouter } from "next/router";

export default function ClaimPage() {
  const { data: session } = useSession();
  const router = useRouter();

  const [slug, setSlug] = useState("");
  const [message, setMessage] = useState("");
  const [submitting, setSubmitting] = useState(false);

  async function submit() {
    setSubmitting(true);
    try {
      const res = await fetch("/api/vendors/claim", {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ slug, message }),
      });
      if (!res.ok) {
        const json = await res.json();
        throw new Error(json?.error || "Failed to create claim");
      }
      alert("Claim submitted. Admin will review and respond.");
      router.push("/dashboard");
    } catch (err: any) {
      console.error(err);
      alert(err.message || "Claim failed");
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <>
      <Head>
        <title>Claim a Listing — Event Directory</title>
      </Head>
      <main className="container py-8">
        <div className="bg-white rounded shadow p-6 max-w-lg">
          <h1 className="text-2xl font-semibold mb-4">Claim a Listing</h1>
          <p className="text-sm text-gray-600 mb-4">Enter the listing slug (e.g. my-venue) or paste a link to the listing you want to claim.</p>

          <label className="block mb-3">
            <span className="text-sm">Listing slug</span>
            <input className="mt-1 block w-full border rounded p-2" value={slug} onChange={(e) => setSlug(e.target.value)} />
          </label>

          <label className="block mb-4">
            <span className="text-sm">Message (optional)</span>
            <textarea className="mt-1 block w-full border rounded p-2" rows={4} value={message} onChange={(e) => setMessage(e.target.value)} />
          </label>

          <div className="flex justify-between">
            <button onClick={() => router.back()} className="px-4 py-2 rounded border">Back</button>
            <button onClick={submit} disabled={submitting} className="bg-brand text-white px-4 py-2 rounded">
              {submitting ? "Submitting..." : "Submit Claim"}
            </button>
          </div>
        </div>
      </main>
    </>
  );
}
