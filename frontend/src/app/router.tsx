import { createBrowserRouter, Navigate } from "react-router-dom"
import { AuthGuard } from "../features/auth/components/AuthGuard"
import { ActivitiesPage } from "../pages/ActivitiesPage"
import { GameCreatePage } from "../pages/GameCreatePage"
import { GameDetailPage } from "../pages/GameDetailPage"
import { GameEditPage } from "../pages/GameEditPage"
import { GamesPage } from "../pages/GamesPage"
import { HomePage } from "../pages/HomePage"
import { ProfilePage } from "../pages/ProfilePage"
import { TrophiesPage } from "../pages/TrophiesPage"
import { AppLayout } from "./layouts/AppLayout"

// アプリ全体のURLと画面コンポーネントの対応表を定義するルーター
export const appRouter = createBrowserRouter([
  {
    path: "/",
    element: <HomePage />,
  },
  {
    path: "/profile",
    element: (
      <AuthGuard allowBlankName>
        <ProfilePage />
      </AuthGuard>
    ),
  },
  {
    element: (
      <AuthGuard>
        <AppLayout />
      </AuthGuard>
    ),
    children: [
      { path: "/games", element: <GamesPage /> },
      { path: "/games/new", element: <GameCreatePage /> },
      { path: "/games/:id", element: <GameDetailPage /> },
      { path: "/games/:id/edit", element: <GameEditPage /> },
      { path: "/trophies", element: <TrophiesPage /> },
      { path: "/activities", element: <ActivitiesPage /> },
    ],
  },
  {
    path: "*",
    element: <Navigate to="/" replace />,
  },
])
