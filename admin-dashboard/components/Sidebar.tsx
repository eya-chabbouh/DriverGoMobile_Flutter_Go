"use client";

import Link from "next/link";
import { useEffect, useState } from "react";
import api from "@/services/api";
import { useRouter } from "next/navigation";

export default function Sidebar() {
  const [count, setCount] = useState(0);
  const [pendingDrivers, setPendingDrivers] = useState(0);
  const router = useRouter();

  useEffect(() => {
    load();
    loadPendingDrivers();
  }, []);

  const load = async () => {
    try {
      const res = await api.get("/admin/notifications");
      const allNotifications = Array.isArray(res.data)
        ? res.data
        : res.data?.data ?? [];

      const unread = allNotifications.filter((n: any) => !n.is_read);
      setCount(unread.length);
    } catch (err) {
      console.log(err);
    }
  };

  //  CHARGER LES CHAUFFEURS EN ATTENTE (pending)
  const loadPendingDrivers = async () => {
    try {
      const res = await api.get("/admin/drivers/pending");

      const allDrivers = Array.isArray(res.data)
        ? res.data
        : res.data?.data ?? [];

      setPendingDrivers(allDrivers.length);
    } catch (err) {
      console.log(err);
    }
  };

  //  LOGOUT FUNCTION
  const logout = () => {
    localStorage.removeItem("user");  
    localStorage.removeItem("token");  

    router.push("/"); 
  };

  return (
    <div
      style={{
        width: 250,
        background: "#111827",
        color: "white",
        padding: 20,
        height: "100vh",
      }}
    >
      <h2 style={{ marginBottom: 30 }}>🚕 Taxi Go Admin</h2>

      <nav style={{ display: "flex", flexDirection: "column", gap: 15 }}>
        <Link href="/admin">Dashboard</Link>

        <Link
          href="/admin/drivers"
          style={{ display: "flex", justifyContent: "space-between" }}
        >
          <span>Chauffeurs</span>

          {pendingDrivers > 0 && (
            <span
              style={{
                background: "red",
                borderRadius: 20,
                padding: "2px 8px",
                fontSize: 12,
              }}
            >
              {pendingDrivers}
            </span>
          )}
        </Link>

        <Link href="/admin/users">Utlisateurs</Link>
        <Link href="/admin/clients">Clients</Link>
        <Link href="/admin/trafis">Trafis</Link>

        <Link
          href="/admin/notifications"
          style={{ display: "flex", justifyContent: "space-between" }}
        >
          <span>Notifications</span>

          {count > 0 && (
            <span
              style={{
                background: "red",
                borderRadius: 20,
                padding: "2px 8px",
                fontSize: 12,
              }}
            >
              {count}
            </span>
          )}
        </Link>

        <Link href="/admin/settings">Settings</Link>

        {/*  LOGOUT BUTTON */}
        <button
          onClick={logout}
          style={{
            background: "red",
            color: "white",
            border: "none",
            padding: "8px",
            cursor: "pointer",
            borderRadius: 6,
            textAlign: "left",
          }}
        >
          Logout
        </button>
      </nav>
    </div>
  );
}