"use client";

import { useEffect } from "react";
import { useRouter } from "next/navigation";

export default function AdminPage() {
  const router = useRouter();

  useEffect(() => {
    const user = localStorage.getItem("user");

    if (!user) {
      router.push("/");
      return;
    }

    const parsed = JSON.parse(user);

    if (parsed.role !== "admin") {
      router.push("/");
    }
  }, []);

  return (
    <div style={{ padding: 20 }}>
      <h1>🚕 Dashboard Admin Taxi Go</h1>

      <p>Bienvenue dans votre espace admin</p>
    </div>
  );
}