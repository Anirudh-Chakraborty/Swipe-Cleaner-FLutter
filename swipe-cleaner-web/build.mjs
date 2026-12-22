import { cpSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
const env = process.env;
const host = env.VERCEL_PROJECT_PRODUCTION_URL || env.VERCEL_URL;
const origin = new URL(
  env.SITE_URL || (host ? "https://" + host : "http://localhost:8000"),
).origin;
mkdirSync("dist", { recursive: true });
for (const dir of ["assets", "css", "js"])
  cpSync(dir, "dist/" + dir, { recursive: true });
const urls = [];
for (const page of ["index.html", "privacy.html"]) {
  const url = origin + "/" + (page === "index.html" ? "" : page);
  urls.push(url);
  const html = readFileSync(page, "utf8")
    .replace("/assets/share.jpg", origin + "/assets/share.jpg")
    .replace(
      "</head>",
      `<link rel="canonical" href="${url}"><meta property="og:url" content="${url}"></head>`,
    );
  writeFileSync("dist/" + page, html);
}
writeFileSync(
  "dist/sitemap.xml",
  `<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
${urls.map((url) => "<url><loc>" + url + "</loc></url>").join("\n")}
</urlset>`,
);
writeFileSync(
  "dist/robots.txt",
  readFileSync("robots.txt", "utf8") +
    "\nSitemap: " +
    origin +
    "/sitemap.xml\n",
);
