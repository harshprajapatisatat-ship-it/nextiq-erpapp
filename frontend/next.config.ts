import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // Emit a fully static site into out/ — Frappe Cloud has no Node runtime.
  output: "export",

  // Hashed JS/CSS live in the Frappe app's public/ folder, which nginx serves
  // at /assets/<app>/. Frappe's StaticPage renderer refuses to serve js/css
  // out of www/, so they cannot live alongside index.html.
  assetPrefix: "/assets/nextiq/frontend",

  // next/image's optimizer is a server feature and is unavailable under export.
  images: { unoptimized: true },
};

export default nextConfig;
