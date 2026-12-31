import { defineConfig } from "vite";
import react from "@vitejs/plugin-react";
import path from "path";
export default defineConfig({
    plugins: [react()],
    resolve: {
        alias: {
            "@": path.resolve(__dirname, "./src"),
        },
    },
    build: {
        rollupOptions: {
            input: ["index.html", "api-docs/index.html"],
        },
    },
    server: {
        // The API page reads backend/public/openapi.yaml.
        fs: { allow: [".."] },
        port: 5173,
        open: true,
    },
});
