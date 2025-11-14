import { GetServerSideProps } from "next";
import { getSession, useSession } from "next-auth/react";
import Head from "next/head";
import VendorWizard from "@/components/VendorWizard";

export const getServerSideProps: GetServerSideProps = async (ctx) => {
  const session = await getSession(ctx);
  if (!session) {
    return {
      redirect: {
        destination: `/api/auth/signin?callbackUrl=/vendors/create`,
        permanent: false,
      },
    };
  }

  return { props: {} };
};

export default function CreateVendorPage() {
  const { data: session } = useSession();

  return (
    <>
      <Head>
        <title>Create a Vendor Listing — Event Directory</title>
      </Head>

      <main className="container py-8">
        <div className="bg-white rounded shadow p-6">
          <h1 className="text-2xl font-semibold mb-4">Create Your Vendor Listing</h1>
          <p className="text-sm text-gray-600 mb-6">
            Follow the steps to create your listing. You can choose a free listing (admin approval required) or pay for a premium listing to be featured.
          </p>

          <VendorWizard currentUserEmail={session?.user?.email as string | undefined} />
        </div>
      </main>
    </>
  );
}
