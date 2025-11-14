import type { NextApiRequest, NextApiResponse } from "next";
import { supabase } from "@/lib/supabaseClient";
import formidable from "formidable";
import fs from "fs";
import { v4 as uuidv4 } from "uuid";

export const config = {
  api: {
    bodyParser: false,
  },
};

export default async function handler(req: NextApiRequest, res: NextApiResponse) {
  if (req.method !== "POST") return res.status(405).end("Method not allowed");

  const form = new formidable.IncomingForm();
  form.parse(req, async (err, fields: any, files: any) => {
    if (err) return res.status(500).json({ error: "Error parsing form" });

    try {
      const file = files.file;
      const buffer = fs.readFileSync(file.filepath);
      const key = `uploads/${uuidv4()}_${file.originalFilename}`;
      const bucket = "public"; // ensure this bucket exists in Supabase

      const { data, error } = await supabase.storage.from(bucket).upload(key, buffer, {
        contentType: file.mimetype,
        upsert: false,
      });

      if (error) {
        console.error(error);
        return res.status(500).json({ error: error.message });
      }

      const publicUrl = supabase.storage.from(bucket).getPublicUrl(data.path).data.publicUrl;
      return res.status(200).json({ url: publicUrl });
    } catch (uploadErr) {
      console.error(uploadErr);
      return res.status(500).json({ error: "Upload failed" });
    }
  });
}
