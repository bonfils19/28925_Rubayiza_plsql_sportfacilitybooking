import react, { reactCompilerPreset } from "@vitejs/plugin-react";
import babel from "@rolldown/plugin-babel";
import { defineConfig } from "vite";
import tailwindcss from "@tailwindcss/vite";

export default defineConfig({
  plugins: [
    react(),
    tailwindcss(),
    babel({ presets: [reactCompilerPreset()] }),
  ],
  // The browser calls /api on this server, which passes it to the API on this PC.
  // A phone on the same network then needs only this one address.
  server: {
    proxy: { "/api": "http://127.0.0.1:3000" },
  },
});
