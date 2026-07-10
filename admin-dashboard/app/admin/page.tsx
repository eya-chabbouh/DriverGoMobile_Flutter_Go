"use client";

import { useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import api from "@/services/api";

type UserRecord = {
  id: number;
  status: string;
  role?: string;
  is_available?: boolean; 

};

export default function AdminPage() {
  const router = useRouter();
  const [loading, setLoading] = useState(true);
  const [stats, setStats] = useState({
    totalUsers: 0,
    totalDrivers: 0,
    pending: 0,
    accepted: 0,
    rejected: 0,
    totalClients: 0,
    totalAdmins: 0,
    online: 0,   
    offline: 0, 
  });

  useEffect(() => {
    const user = localStorage.getItem("user");

    if (!user) {
      router.push("/");
      return;
    }

    const parsed = JSON.parse(user);

    if (parsed.role !== "admin") {
      router.push("/");
      return;
    }

    loadStats();
  }, []);

  const extractArray = (data: any): UserRecord[] =>
    Array.isArray(data) ? data : data?.data ?? [];

  const loadStats = async () => {
    try {
      const [driversRes, clientsRes, adminsRes] = await Promise.all([
        api.get("/admin/users", { params: { role: "chauffeur" } }),
        api.get("/admin/users", { params: { role: "client" } }),
        api.get("/admin/users", { params: { role: "admin" } }),
      ]);

      const allDrivers = extractArray(driversRes.data);
      const allClients = extractArray(clientsRes.data);
      const allAdmins = extractArray(adminsRes.data);

      const pending = allDrivers.filter(
        (d) => String(d.status).toLowerCase() === "pending"
      ).length;

      const accepted = allDrivers.filter(
        (d) => String(d.status).toLowerCase() === "accepter"
      ).length;

      const rejected = allDrivers.filter(
        (d) => String(d.status).toLowerCase() === "refuser"
      ).length;
      
          // 🟢 Uniquement parmi les chauffeurs acceptés
    const online = allDrivers.filter((d) => d.is_available === true).length;
    const offline = allDrivers.filter((d) => d.is_available !== true).length;


      setStats({
        totalUsers: allDrivers.length + allClients.length + allAdmins.length,
        totalDrivers: allDrivers.length,
        pending,
        accepted,
        rejected,
        totalClients: allClients.length,
        totalAdmins: allAdmins.length,
        online,
        offline,
      });
    } catch (err) {
      console.log(err);
    } finally {
      setLoading(false);
    }
  };

  const cards = [
    {
      label: "Total utilisateurs",
      value: stats.totalUsers,
      color: "#111827",
      bg: "#f3f4f6",
    },
    {
      label: "Clients",
      value: stats.totalClients,
      color: "#1d4ed8",
      bg: "#dbeafe",
    },
    {
      label: "Total chauffeurs",
      value: stats.totalDrivers,
      color: "#6d28d9",
      bg: "#ede9fe",
    },
     {
    label: "🟢 Chauffeurs en ligne",
    value: stats.online,
    color: "#047857",
    bg: "#d1fae5",
  },
  {
    label: "⚪ Chauffeurs hors ligne",
    value: stats.offline,
    color: "#6b7280",
    bg: "#f3f4f6",
  },
    {
      label: "En attente",
      value: stats.pending,
      color: "#b45309",
      bg: "#fef3c7",
    },
    {
      label: "Acceptés",
      value: stats.accepted,
      color: "#047857",
      bg: "#d1fae5",
    },
    {
      label: "Refusés",
      value: stats.rejected,
      color: "#b91c1c",
      bg: "#fee2e2",
    },
    {
      label: "Admins",
      value: stats.totalAdmins,
      color: "#374151",
      bg: "#f3f4f6",
    },
  ];

  return (
    <div style={{ padding: 24 }}>
      <h1 style={{ fontSize: 22, fontWeight: 600, color: "#111827" }}>
        🚕 Dashboard Admin Taxi Go
      </h1>
      <p style={{ marginTop: 4, marginBottom: 24, color: "#6b7280" }}>
        Bienvenue dans votre espace admin
      </p>

      {loading ? (
        <div
          style={{
            display: "grid",
            gridTemplateColumns: "repeat(auto-fit, minmax(200px, 1fr))",
            gap: 16,
          }}
        >
          {[1, 2, 3, 4, 5, 6, 7, 8, 9].map((i) => (
            <div
              key={i}
              style={{
                height: 100,
                borderRadius: 12,
                background: "#e5e7eb",
              }}
            />
          ))}
        </div>
      ) : (
        <div
          style={{
            display: "grid",
            gridTemplateColumns: "repeat(auto-fit, minmax(200px, 1fr))",
            gap: 16,
          }}
        >
          {cards.map((card) => (
            <div
              key={card.label}
              style={{
                background: "white",
                border: "1px solid #e5e7eb",
                borderRadius: 12,
                padding: 20,
              }}
            >
              <div
                style={{
                  fontSize: 13,
                  fontWeight: 500,
                  color: "#6b7280",
                  marginBottom: 8,
                }}
              >
                {card.label}
              </div>
              <div
                style={{
                  display: "inline-flex",
                  alignItems: "center",
                  justifyContent: "center",
                  minWidth: 48,
                  padding: "4px 12px",
                  borderRadius: 8,
                  background: card.bg,
                  color: card.color,
                  fontSize: 24,
                  fontWeight: 700,
                }}
              >
                {card.value}
              </div>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}