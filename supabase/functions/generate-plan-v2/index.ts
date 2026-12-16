// Supabase Edge Function: generate-plan-v2
// Input:  { class_level: "B4", subject: "Science", indicator_code: "B4.1.1.1.1" }
// Output: { indicator: {...}, plan: {...} }
// Secrets needed (Supabase dashboard > Edge Functions > Secrets): GEMINI_API_KEY
// Optional: GEMINI_MODEL (default below). SUPABASE_URL / SUPABASE_ANON_KEY are provided automatically.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.45.4";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

const normaliseCode = (s: string) =>
  s.toUpperCase().replace(/\s+/g, "").replace(/[.:]+$/, "");

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  try {
    const { class_level, subject, indicator_code } = await req.json();
    if (!class_level || !subject || !indicator_code) {
      return json({ error: "Please choose a class and subject and enter an indicator code." }, 400);
    }
    const code = normaliseCode(String(indicator_code));
    if (!/^(B[1-6]|K[12])\.\d+\.\d+\.\d+\.\d+$/.test(code)) {
      return json({ error: "That does not look like an indicator code. Example: B4.1.1.1.1 (Kindergarten: K1.1.1.1.1)" }, 400);
    }
    if (!code.startsWith(String(class_level).toUpperCase() + ".")) {
      return json({ error: `The code ${code} does not belong to ${class_level}. Check the class or the code.` }, 400);
    }

    // Look up the indicator as the signed-in teacher (row-level security applies).
    const supabase = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_ANON_KEY")!,
      { global: { headers: { Authorization: req.headers.get("Authorization") ?? "" } } },
    );
    const { data: rows, error: dbErr } = await supabase
      .from("curriculum_indicators")
      .select("*")
      .eq("class_level", String(class_level).toUpperCase())
      .eq("subject", subject)
      .eq("indicator_code", code);
    if (dbErr) return json({ error: "Could not read the curriculum. Please sign in again and retry." }, 401);
    if (!rows || rows.length === 0) {
      return json({ error: `Indicator ${code} was not found for ${subject} ${class_level}. Check the code, or that subject may not be loaded yet.` }, 404);
    }
    const ind = rows[0];

    const prompt = `You are an experienced Ghanaian basic-school teacher preparing a lesson plan.
Use ONLY the curriculum information below as the source of truth. Do not invent curriculum requirements.
Class: ${class_level}  Subject: ${subject}
Strand: ${ind.strand ?? ""}  Sub-strand: ${ind.substrand ?? ""}
Content standard (${ind.standard_code ?? ""}): ${ind.standard ?? ""}
Indicator (${ind.indicator_code}): ${ind.indicator ?? ""}
Curriculum exemplars: ${ind.exemplars ?? ""}
Core competencies and practices: ${ind.competencies ?? ""}

Write a clear, practical lesson plan for this one indicator, suitable for ${class_level} learners in Ghana.
Keep teacher activities and learner activities separate. Use simple language and locally available materials.
Return JSON only with exactly these keys:
objectives (array of strings), core_competencies (array), keywords (array), resources (array),
previous_knowledge (string), introduction (string), teacher_activities (array), learner_activities (array),
lesson_development (array of strings, step by step), assessment (array of questions or tasks),
exercises (array), reflection (string).`;

    const model = Deno.env.get("GEMINI_MODEL") ?? "gemini-2.5-flash";
    const res = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json", "x-goog-api-key": Deno.env.get("GEMINI_API_KEY") ?? "" },
        body: JSON.stringify({
          contents: [{ parts: [{ text: prompt }] }],
          generationConfig: { responseMimeType: "application/json", temperature: 0.4 },
        }),
      },
    );
    if (!res.ok) return json({ error: "The AI service is busy or unavailable. Please try again in a moment." }, 502);
    const g = await res.json();
    const text = g?.candidates?.[0]?.content?.parts?.[0]?.text ?? "";
    let plan;
    try { plan = JSON.parse(text); } catch { return json({ error: "The AI returned an unreadable plan. Please tap Generate again." }, 502); }

    return json({
      indicator: {
        code: ind.indicator_code, indicator: ind.indicator, standard: ind.standard,
        strand: ind.strand, substrand: ind.substrand,
      },
      plan,
    });
  } catch (_e) {
    return json({ error: "Something went wrong. Please try again." }, 500);
  }
});
