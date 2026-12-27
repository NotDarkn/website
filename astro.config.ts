import { publishRepo } from "./repo/scripts/publish.mjs";
import { defineConfig } from "astro/config";
import cloudflare from "@astrojs/cloudflare";
import vercel from '@astrojs/vercel';
import partytown from '@astrojs/partytown';
import sitemap from "@astrojs/sitemap";

// https://astro.build/config
export default defineConfig({
  site: "https://darkn.bio",
  output: "server",
  adapter: process.env.CF_PAGES === '1' ? cloudflare({ routes: { extend: { exclude: [{ pattern: "/repo/*" }] } } }) : vercel({
    webAnalytics: {
      enabled: true,
    }
  }),
  integrations: [partytown(), sitemap(), { name: "sileo-repo", hooks: { "astro:build:done": publishRepo } }]
 });