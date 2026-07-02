"use client";

import { useEffect, useState } from "react";
import api from "@/services/api";

export default function NotificationsPage() {
  const [notifications, setNotifications] = useState([]);

  useEffect(() => {
    load();
  }, []);

  const load = async () => {
    const res = await api.get("/admin/notifications");
    setNotifications(res.data);
  };

  const markAsRead = async (id: number) => {
    await api.post(`/admin/notifications/${id}/read`);
    load();
  };

  return (
    <div style={{ padding: 20 }}>
      <h1>🔔 Notifications Admin</h1>

      <div style={{ marginTop: 20 }}>
        {notifications.map((n: any) => (
          <div
            key={n.id}
            style={{
              background: n.is_read ? "#f3f4f6" : "white",
              border: "1px solid #ddd",
              padding: 15,
              marginBottom: 10,
              borderRadius: 10,
            }}
          >
            <h3>{n.title}</h3>
            <p>{n.message}</p>

            {!n.is_read && (
              <button
                onClick={() => markAsRead(n.id)}
                style={{
                  marginTop: 10,
                  padding: "5px 10px",
                  background: "black",
                  color: "white",
                }}
              >
                Marquer comme lu
              </button>
            )}
          </div>
        ))}
      </div>
    </div>
  );
}