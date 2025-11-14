import React, { useEffect, useRef, useState } from "react";
import { useSession } from "next-auth/react";
import { useRouter } from "next/router";

type Step = 1 | 2 | 3 | 4 | 5;
const AUTOSAVE_DELAY = 2500; // ms

export default function VendorWizard({ currentUserEmail }: { currentUserEmail?: string }) {
  const router = useRouter();
  const { data: session } = useSession();

  const [step, setStep] = useState<Step>(1);
  const [loading, setLoading] = useState(false);
  const [saving, setSaving] = useState(false);
  const [saveMessage, setSaveMessage] = useState<string | null>(null);
  const [categories, setCategories] = useState<any[]>([]);
  const [eventTypes, setEventTypes] = useState<any[]>([]);

  const [form, setForm] = useState<any>(() => {
    try {
      const raw = typeof window !== "undefined" ? localStorage.getItem("vendor_wizard_draft") : null;
      return raw ? JSON.parse(raw) : {
        name: "",
        slug: "",
        description: "",
        address: "",
        city: "",
        region: "",
        country: "",
        capacityMin: "",
        capacityMax: "",
        priceMinCents: "",
        priceMaxCents: "",
        priceCurrency: "USD",
        categoryIds: [] as string[],
        eventTypeIds: [] as string[],
        tags: [] as string[],
        photos: [] as { url: string; alt?: string }[],
        isPremium: false,
        draftId: null as string | null,
      };
    } catch {
      return {
        name: "",
        slug: "",
        description: "",
        address: "",
        city: "",
        region: "",
        country: "",
        capacityMin: "",
        capacityMax: "",
        priceMinCents: "",
        priceMaxCents: "",
        priceCurrency: "USD",
        categoryIds: [] as string[],
        eventTypeIds: [] as string[],
        tags: [] as string[],
        photos: [] as { url: string; alt?: string }[],
        isPremium: false,
        draftId: null as string | null,
      };
    }
  });

  const autosaveTimer = useRef<NodeJS.Timeout | null>(null);
  const isMounted = useRef(false);

  useEffect(() => {
    async function load() {
      try {
        const [catsRes, etRes] = await Promise.all([
          fetch("/api/categories").then((r) => r.json()).catch(() => ({ data: [] })),
          fetch("/api/event-types").then((r) => r.json()).catch(() => ({ data: [] })),
        ]);
        setCategories(catsRes.data ?? []);
        setEventTypes(etRes.data ?? []);
      } catch (err) {}
    }
    load();
    isMounted.current = true;
  }, []);

  const validateStep = (s: Step) => {
    if (s === 1) return !!form.name && form.name.trim().length > 1;
    if (s === 2) return form.categoryIds.length > 0 && form.eventTypeIds.length > 0;
    return true;
  };

  const update = (patch: Partial<typeof form>) => {
    setForm((f: any) => {
      const next = { ...f, ...patch };
      try {
        localStorage.setItem("vendor_wizard_draft", JSON.stringify(next));
      } catch {}
      scheduleAutosave(next);
      return next;
    });
  };

  async function scheduleAutosave(nextForm: any) {
    if (autosaveTimer.current) clearTimeout(autosaveTimer.current);
    autosaveTimer.current = setTimeout(() => autosave(nextForm), AUTOSAVE_DELAY);
    setSaveMessage("Changes pending...");
  }

  async function autosave(nextForm: any) {
    setSaving(true);
    try {
      if (nextForm.draftId) {
        await fetch("/api/vendors/autosave", {
          method: "PATCH",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            id: nextForm.draftId,
            name: nextForm.name,
            slug: nextForm.slug,
            description: nextForm.description,
            address: nextForm.address,
            city: nextForm.city,
            region: nextForm.region,
            country: nextForm.country,
            capacityMin: nextForm.capacityMin ? Number(nextForm.capacityMin) : null,
            capacityMax: nextForm.capacityMax ? Number(nextForm.capacityMax) : null,
            priceMinCents: nextForm.priceMinCents ? Number(nextForm.priceMinCents) : null,
            priceMaxCents: nextForm.priceMaxCents ? Number(nextForm.priceMaxCents) : null,
            priceCurrency: nextForm.priceCurrency,
          }),
        });
      } else {
        const res = await fetch("/api/vendors/autosave", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            name: nextForm.name || "Draft",
            slug: nextForm.slug || undefined,
            description: nextForm.description || undefined,
            address: nextForm.address || undefined,
            city: nextForm.city || undefined,
            region: nextForm.region || undefined,
            country: nextForm.country || undefined,
            capacityMin: nextForm.capacityMin ? Number(nextForm.capacityMin) : null,
            capacityMax: nextForm.capacityMax ? Number(nextForm.capacityMax) : null,
            priceMinCents: nextForm.priceMinCents ? Number(nextForm.priceMinCents) : null,
            priceMaxCents: nextForm.priceMaxCents ? Number(nextForm.priceMaxCents) : null,
            priceCurrency: nextForm.priceCurrency,
          }),
        });
        const json = await res.json();
        if (json?.data?.id) {
          setForm((f: any) => {
            const updated = { ...f, draftId: json.data.id };
            try {
              localStorage.setItem("vendor_wizard_draft", JSON.stringify(updated));
            } catch {}
            return updated;
          });
        }
      }
      setSaveMessage(\`Autosaved \${new Date().toLocaleTimeString()}\`);
    } catch (err) {
      console.error("Autosave failed", err);
      setSaveMessage("Autosave failed");
    } finally {
      setSaving(false);
      setTimeout(() => setSaveMessage(null), 3500);
    }
  }

  useEffect(() => {
    return () => {
      if (autosaveTimer.current) {
        clearTimeout(autosaveTimer.current);
        autosave(form);
      }
    };
  // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const uploadPhoto = async (file: File) => {
    const fd = new FormData();
    fd.append("file", file);
    const res = await fetch("/api/upload", { method: "POST", body: fd });
    const json = await res.json();
    if (json.url) {
      update({ photos: [...form.photos, { url: json.url, alt: file.name }] });
    }
  };

  const submit = async () => {
    if (!validateStep(1)) {
      alert("Please provide a valid name.");
      setStep(1);
      return;
    }
    if (!validateStep(2)) {
      alert("Please select at least one category and one event type.");
      setStep(2);
      return;
    }

    setLoading(true);
    try {
      const payload: any = {
        name: form.name,
        slug: form.slug || form.name.toLowerCase().replace(/\s+/g, "-"),
        description: form.description,
        address: form.address,
        city: form.city,
        region: form.region,
        country: form.country,
        capacityMin: form.capacityMin ? Number(form.capacityMin) : null,
        capacityMax: form.capacityMax ? Number(form.capacityMax) : null,
        priceMinCents: form.priceMinCents ? Number(form.priceMinCents) : null,
        priceMaxCents: form.priceMaxCents ? Number(form.priceMaxCents) : null,
        priceCurrency: form.priceCurrency,
        categoryIds: form.categoryIds,
        eventTypeIds: form.eventTypeIds,
        ownerId: (session as any)?.user?.id || null,
        photos: form.photos,
        published: false,
      };

      let vendorId = form.draftId;
      if (vendorId) {
        await fetch(`/api/vendors/${vendorId}`, {
          method: "PATCH",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify(payload),
        });
      } else {
        const res = await fetch("/api/vendors", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify(payload),
        });
        const json = await res.json();
        vendorId = json?.data?.id;
      }

      if (!vendorId) throw new Error("Failed to create vendor.");

      await fetch(`/api/vendors/${vendorId}`, {
        method: "PATCH",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          categoryIds: form.categoryIds,
          eventTypeIds: form.eventTypeIds,
          photos: form.photos,
          published: false,
        }),
      });

      if (form.isPremium) {
        const priceId = process.env.NEXT_PUBLIC_STRIPE_PRICE_PREMIUM_ID;
        const body = {
          priceId: priceId,
          successUrl: `${location.origin}/dashboard?checkout=success`,
          cancelUrl: `${location.origin}/dashboard?checkout=cancel`,
          metadata: { vendorId },
        };

        const checkoutRes = await fetch("/api/stripe/create-checkout-session", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify(body),
        });
        const checkoutJson = await checkoutRes.json();
        if (checkoutJson?.url) {
          window.location.href = checkoutJson.url;
          return;
        }
      }

      localStorage.removeItem("vendor_wizard_draft");
      router.push("/dashboard");
    } catch (err) {
      console.error(err);
      alert("Failed to create listing.");
    } finally {
      setLoading(false);
    }
  };

  const next = () => {
    if (!validateStep(step)) {
      alert("Please complete required fields before continuing.");
      return;
    }
    setStep((s) => (s < 5 ? (s + 1) as Step : s));
  };
  const prev = () => setStep((s) => (s > 1 ? (s - 1) as Step : s));

  return (
    <div>
      <div className="mb-6 flex items-center justify-between">
        <div className="flex items-center space-x-2 text-sm text-gray-500">
          <div className={`px-3 py-1 rounded ${step >= 1 ? "bg-brand text-white" : "bg-gray-100"}`}>1</div>
          <div>Create</div>
          <div className={`px-3 py-1 rounded ${step >= 2 ? "bg-brand text-white" : "bg-gray-100"}`}>2</div>
          <div>Details</div>
          <div className={`px-3 py-1 rounded ${step >= 3 ? "bg-brand text-white" : "bg-gray-100"}`}>3</div>
          <div>Photos</div>
          <div className={`px-3 py-1 rounded ${step >= 4 ? "bg-brand text-white" : "bg-gray-100"}`}>4</div>
          <div>Pricing</div>
          <div className={`px-3 py-1 rounded ${step >= 5 ? "bg-brand text-white" : "bg-gray-100"}`}>5</div>
          <div>Review</div>
        </div>

        <div className="text-xs text-gray-500">
          {saving ? <span>Saving...</span> : saveMessage ? <span>{saveMessage}</span> : <span>All changes saved</span>}
        </div>
      </div>

      {step === 1 && (
        <section className="space-y-4">
          <label className="block">
            <span className="text-sm font-medium">Business / Vendor Name</span>
            <input className="mt-1 block w-full border rounded p-2" value={form.name} onChange={(e) => update({ name: e.target.value })} />
          </label>

          <label className="block">
            <span className="text-sm font-medium">Slug (optional)</span>
            <input className="mt-1 block w-full border rounded p-2" value={form.slug} onChange={(e) => update({ slug: e.target.value })} />
            <p className="text-xs text-gray-500 mt-1">Used in public URL (e.g. my-venue).</p>
          </label>

          <label className="block">
            <span className="text-sm font-medium">Short description</span>
            <textarea className="mt-1 block w-full border rounded p-2" rows={4} value={form.description} onChange={(e) => update({ description: e.target.value })} />
          </label>

          <div className="flex justify-between">
            <button onClick={next} className="bg-brand text-white px-4 py-2 rounded">Next</button>
          </div>
        </section>
      )}

      {step === 2 && (
        <section className="space-y-4">
          <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
            <label>
              <span className="text-sm font-medium">Address</span>
              <input className="mt-1 block w-full border rounded p-2" value={form.address} onChange={(e) => update({ address: e.target.value })} />
            </label>
            <label>
              <span className="text-sm font-medium">City</span>
              <input className="mt-1 block w-full border rounded p-2" value={form.city} onChange={(e) => update({ city: e.target.value })} />
            </label>
            <label>
              <span className="text-sm font-medium">Region</span>
              <input className="mt-1 block w-full border rounded p-2" value={form.region} onChange={(e) => update({ region: e.target.value })} />
            </label>
            <label>
              <span className="text-sm font-medium">Country</span>
              <input className="mt-1 block w-full border rounded p-2" value={form.country} onChange={(e) => update({ country: e.target.value })} />
            </label>
          </div>

          <div>
            <span className="text-sm font-medium">Categories</span>
            <div className="grid grid-cols-2 md:grid-cols-4 gap-2 mt-2">
              {categories.map((c) => (
                <label key={c.id} className={`p-2 border rounded cursor-pointer ${form.categoryIds.includes(c.id) ? "bg-brand text-white" : "bg-white"}`}>
                  <input
                    type="checkbox"
                    className="mr-2"
                    checked={form.categoryIds.includes(c.id)}
                    onChange={(e) =>
                      update({
                        categoryIds: e.target.checked ? [...form.categoryIds, c.id] : form.categoryIds.filter((id: string) => id !== c.id),
                      })
                    }
                  />
                  {c.name}
                </label>
              ))}
            </div>
          </div>

          <div>
            <span className="text-sm font-medium">Event Types</span>
            <div className="grid grid-cols-2 md:grid-cols-4 gap-2 mt-2">
              {eventTypes.map((et) => (
                <label key={et.id} className={`p-2 border rounded ${form.eventTypeIds.includes(et.id) ? "bg-brand text-white" : "bg-white"}`}>
                  <input
                    type="checkbox"
                    className="mr-2"
                    checked={form.eventTypeIds.includes(et.id)}
                    onChange={(e) =>
                      update({
                        eventTypeIds: e.target.checked ? [...form.eventTypeIds, et.id] : form.eventTypeIds.filter((id: string) => id !== et.id),
                      })
                    }
                  />
                  {et.name}
                </label>
              ))}
            </div>
          </div>

          <div className="flex justify-between">
            <button onClick={prev} className="px-4 py-2 rounded border">Back</button>
            <button onClick={next} className="bg-brand text-white px-4 py-2 rounded">Next</button>
          </div>
        </section>
      )}

      {step === 3 && (
        <section className="space-y-4">
          <div>
            <span className="text-sm font-medium">Upload photos</span>
            <div className="mt-2">
              <input
                type="file"
                accept="image/*"
                onChange={async (e) => {
                  const file = e.target.files?.[0];
                  if (file) await uploadPhoto(file);
                }}
              />
            </div>
            <div className="grid grid-cols-3 gap-3 mt-4">
              {form.photos.map((p: any, idx: number) => (
                <div key={idx} className="border rounded overflow-hidden">
                  <img src={p.url} alt={p.alt} className="w-full h-24 object-cover" />
                </div>
              ))}
            </div>
          </div>

          <div className="flex justify-between">
            <button onClick={prev} className="px-4 py-2 rounded border">Back</button>
            <button onClick={next} className="bg-brand text-white px-4 py-2 rounded">Next</button>
          </div>
        </section>
      )}

      {step === 4 && (
        <section className="space-y-4">
          <div className="grid grid-cols-1 md:grid-cols-4 gap-3">
            <label>
              <span className="text-sm font-medium">Min Capacity</span>
              <input className="mt-1 block w-full border rounded p-2" value={form.capacityMin} onChange={(e) => update({ capacityMin: e.target.value })} />
            </label>
            <label>
              <span className="text-sm font-medium">Max Capacity</span>
              <input className="mt-1 block w-full border rounded p-2" value={form.capacityMax} onChange={(e) => update({ capacityMax: e.target.value })} />
            </label>
            <label>
              <span className="text-sm font-medium">Price min (USD)</span>
              <input className="mt-1 block w-full border rounded p-2" value={form.priceMinCents ? String(Number(form.priceMinCents) / 100) : ""} onChange={(e) => update({ priceMinCents: e.target.value ? String(Math.round(Number(e.target.value) * 100)) : "" })} />
            </label>
            <label>
              <span className="text-sm font-medium">Price max (USD)</span>
              <input className="mt-1 block w-full border rounded p-2" value={form.priceMaxCents ? String(Number(form.priceMaxCents) / 100) : ""} onChange={(e) => update({ priceMaxCents: e.target.value ? String(Math.round(Number(e.target.value) * 100)) : "" })} />
            </label>
          </div>

          <label className="flex items-center space-x-3">
            <input type="checkbox" checked={form.isPremium} onChange={(e) => update({ isPremium: e.target.checked })} />
            <span className="text-sm">Purchase Premium Listing (featured)</span>
          </label>

          <div className="flex justify-between">
            <button onClick={prev} className="px-4 py-2 rounded border">Back</button>
            <button onClick={next} className="bg-brand text-white px-4 py-2 rounded">Next</button>
          </div>
        </section>
      )}

      {step === 5 && (
        <section className="space-y-4">
          <h3 className="font-medium">Review your listing</h3>
          <div className="p-4 border rounded bg-gray-50">
            <h4 className="font-semibold">{form.name}</h4>
            <p className="text-sm text-gray-700">{form.description}</p>
            <div className="text-sm text-gray-600 mt-2">
              <div>{form.city} • {form.country}</div>
              <div>Categories: {form.categoryIds.length}</div>
              <div>Event types: {form.eventTypeIds.length}</div>
              <div>Photos: {form.photos.length}</div>
              <div>Premium: {form.isPremium ? "Yes" : "No"}</div>
              <div>Draft ID: {form.draftId ?? "not saved yet"}</div>
            </div>
          </div>

          <div className="flex justify-between">
            <button onClick={prev} className="px-4 py-2 rounded border">Back</button>
            <button onClick={submit} disabled={loading} className="bg-brand text-white px-4 py-2 rounded">
              {loading ? "Saving..." : "Create Listing"}
            </button>
          </div>
        </section>
      )}
    </div>
  );
}
