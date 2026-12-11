import { defineConfig } from "vite"
import react from "@vitejs/plugin-react"
import tailwindcss from "@tailwindcss/vite"

// Viteビルド・開発サーバー設定
// 開発時は /api と /rails/active_storage をローカルのRailsサーバー(3000番ポート)へ転送する
export default defineConfig({
  plugins: [react(), tailwindcss()],
  server: {
    port: 5173,
    proxy: {
      "/api": {
        target: "http://localhost:3000",
        changeOrigin: true,
      },
      "/rails/active_storage": {
        target: "http://localhost:3000",
        changeOrigin: true,
      },
    },
  },
})
