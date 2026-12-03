#!/usr/bin/env node
// Checks that a translation has every key the English source has, no extra
// keys, and the same {{placeholders}} and $t(...) references in each string.
//
// Usage (from web/):
//   node scripts/check-i18n.mjs                 # web locales, language mn
//   node scripts/check-i18n.mjs --lang mn --dir public/locales/i18n --layout ns/lang
//   node scripts/check-i18n.mjs --dir ../backend/services/libs/shared/src/i18n --layout lang/ns
//   node scripts/check-i18n.mjs --only creditPages,dashboard
//
// Layouts: "ns/lang" = <dir>/<namespace>/<lang>.json (web)
//          "lang/ns" = <dir>/<lang>/<namespace>.json (backend, nestjs-i18n)
// Exits 1 on any problem.
import fs from "node:fs";
import path from "node:path";

const args = process.argv.slice(2);
const opt = (name, dflt) => {
  const i = args.indexOf(`--${name}`);
  return i >= 0 ? args[i + 1] : dflt;
};
const lang = opt("lang", "mn");
const dir = opt("dir", "public/locales/i18n");
const layout = opt("layout", dir.includes("backend") ? "lang/ns" : "ns/lang");
const only = opt("only", "")
  .split(",")
  .map((s) => s.trim())
  .filter(Boolean);

const namespaces =
  layout === "ns/lang"
    ? fs.readdirSync(dir).filter((d) => fs.existsSync(path.join(dir, d, "en.json")))
    : fs.readdirSync(path.join(dir, "en")).filter((f) => f.endsWith(".json")).map((f) => f.slice(0, -5));

const fileFor = (ns, lng) =>
  layout === "ns/lang" ? path.join(dir, ns, `${lng}.json`) : path.join(dir, lng, `${ns}.json`);

const flatten = (obj, prefix = "", out = {}) => {
  for (const [k, v] of Object.entries(obj)) {
    const key = prefix ? `${prefix}.${k}` : k;
    if (v !== null && typeof v === "object" && !Array.isArray(v)) flatten(v, key, out);
    else out[key] = v;
  }
  return out;
};
// Placeholders that must survive translation: {{name}} (i18next), $t(...)
// nesting, {name} (nestjs-i18n), positional {} (HelperService.formatReqMessagesString
// and some web pages split on "{}") and %s.
const tokens = (s) =>
  typeof s === "string"
    ? [...s.matchAll(/\{\{\s*[^}]+?\s*\}\}|\$t\([^)]*\)|\{[A-Za-z_][A-Za-z0-9_]*\}|\{\}|%s/g)]
        .map((m) => m[0].replace(/\s+/g, ""))
        .sort()
    : [];

let problems = 0;
let checked = 0;
let keys = 0;
const report = (ns, msg) => {
  problems++;
  console.log(`${ns}: ${msg}`);
};

for (const ns of namespaces.sort()) {
  if (only.length && !only.includes(ns)) continue;
  checked++;
  const enFile = fileFor(ns, "en");
  const trFile = fileFor(ns, lang);
  if (!fs.existsSync(trFile)) {
    report(ns, `missing ${trFile}`);
    continue;
  }
  let en, tr;
  try {
    en = flatten(JSON.parse(fs.readFileSync(enFile, "utf8")));
  } catch (e) {
    report(ns, `cannot parse ${enFile}: ${e.message}`);
    continue;
  }
  try {
    tr = flatten(JSON.parse(fs.readFileSync(trFile, "utf8")));
  } catch (e) {
    report(ns, `cannot parse ${trFile}: ${e.message}`);
    continue;
  }
  for (const k of Object.keys(en)) {
    keys++;
    if (!(k in tr)) {
      report(ns, `missing key "${k}"`);
      continue;
    }
    if (typeof en[k] !== typeof tr[k]) {
      report(ns, `type differs at "${k}"`);
      continue;
    }
    const a = tokens(en[k]).join(" ");
    const b = tokens(tr[k]).join(" ");
    if (a !== b) report(ns, `placeholders differ at "${k}": en [${a}] vs ${lang} [${b}]`);
    if (typeof en[k] === "string" && en[k].trim() && typeof tr[k] === "string" && !tr[k].trim())
      report(ns, `empty translation at "${k}"`);
  }
  for (const k of Object.keys(tr)) if (!(k in en)) report(ns, `extra key "${k}" not in en`);
}

console.log(
  `${problems === 0 ? "OK" : "FAIL"}: ${checked} namespace(s), ${keys} key(s), ${problems} problem(s) [${lang}, ${dir}]`
);
process.exit(problems === 0 ? 0 : 1);
