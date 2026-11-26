#!/usr/bin/env node
/**
 * Phase 10 — Seed default `itemTypes` (`window` & `facade`) into Firestore.
 * Uses Firebase Auth REST API + Cloud Firestore REST API (matching seed_cloud.mjs)
 * so no Service Account private key download is required.
 *
 * Usage:
 *   node scripts/seed_item_types.mjs
 *   ADMIN_EMAIL=you@example.com ADMIN_PASSWORD=secret node scripts/seed_item_types.mjs
 */

const PROJECT_ID = process.env.FIREBASE_PROJECT_ID || "meqyas-app-2026";
const API_KEY =
  process.env.FIREBASE_API_KEY || "AIzaSyD5GNRTUkPniKX3ZAHouItmh9ae4oBFcdE";
const ADMIN_EMAIL = process.env.ADMIN_EMAIL || "admin@meqyas.com";
const ADMIN_PASSWORD = process.env.ADMIN_PASSWORD || "Admin123";

const AUTH_BASE = "https://identitytoolkit.googleapis.com/v1";
const FIRESTORE_BASE = `https://firestore.googleapis.com/v1/projects/${PROJECT_ID}/databases/(default)/documents`;

function toFirestoreValue(val) {
  if (val === null || val === undefined) return { nullValue: null };
  if (val instanceof Date) return { timestampValue: val.toISOString() };
  if (typeof val === "boolean") return { booleanValue: val };
  if (typeof val === "number") {
    return Number.isInteger(val)
      ? { integerValue: String(val) }
      : { doubleValue: val };
  }
  if (typeof val === "string") return { stringValue: val };
  if (Array.isArray(val)) {
    return { arrayValue: { values: val.map((item) => toFirestoreValue(item)) } };
  }
  if (typeof val === "object") {
    const fields = {};
    for (const [k, v] of Object.entries(val)) {
      if (v !== undefined) fields[k] = toFirestoreValue(v);
    }
    return { mapValue: { fields } };
  }
  return { stringValue: String(val) };
}

async function signInAdmin() {
  const res = await fetch(
    `${AUTH_BASE}/accounts:signInWithPassword?key=${API_KEY}`,
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        email: ADMIN_EMAIL,
        password: ADMIN_PASSWORD,
        returnSecureToken: true,
      }),
    },
  );
  const data = await res.json();
  if (!res.ok) {
    throw new Error(
      `Admin sign-in failed for ${ADMIN_EMAIL}: ${JSON.stringify(data)}`,
    );
  }
  return data.idToken;
}

async function setDoc(docPath, obj, idToken) {
  const fields = {};
  for (const [k, v] of Object.entries(obj)) {
    if (v !== undefined) fields[k] = toFirestoreValue(v);
  }
  const res = await fetch(`${FIRESTORE_BASE}/${docPath}`, {
    method: "PATCH",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${idToken}`,
    },
    body: JSON.stringify({ fields }),
  });
  if (!res.ok) {
    const errText = await res.text();
    throw new Error(`Failed writing ${docPath} (${res.status}): ${errText}`);
  }
}

const defaultItemTypes = [
  {
    id: "window",
    code: "window",
    nameArabic: "شباك",
    icon: "window",
    status: "active",
    sortOrder: 1,
    visibleFields: ["sashCount", "hasScreen", "glazingMode", "sharhOption"],
    allowedProfileSystemIds: [],
  },
  {
    id: "facade",
    code: "facade",
    nameArabic: "واجهة",
    icon: "facade",
    status: "active",
    sortOrder: 2,
    visibleFields: ["sashCount", "hasScreen", "glazingMode", "sharhOption"],
    allowedProfileSystemIds: [],
  },
];

async function run() {
  console.log(`[ItemTypes Seed] Signing in as ${ADMIN_EMAIL} on ${PROJECT_ID}...`);
  const idToken = await signInAdmin();
  const now = new Date();

  for (const item of defaultItemTypes) {
    const { id, ...data } = item;
    await setDoc(`itemTypes/${id}`, { ...data, updatedAt: now }, idToken);
    console.log(`✔ Seeded itemTypes/${id} (${data.nameArabic})`);
  }

  console.log(`Done! Seeded ${defaultItemTypes.length} default itemTypes.`);
}

run().catch((err) => {
  console.error("Failed to seed itemTypes:", err);
  process.exit(1);
});
