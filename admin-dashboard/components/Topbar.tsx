"use client";

import Link from "next/link";
import { useEffect, useRef, useState } from "react";
import { useRouter } from "next/navigation";

const BASE_URL = "http://localhost:3000"; // même valeur que dans DriversPage

const getImage = (path?: string) => {
  if (!path) return null;
  if (path.startsWith("http")) return path;
  return `${BASE_URL}${path}`;
};

type AdminUser = {
  first_name?: string;
  last_name?: string;
  email?: string;
  photo?: string;
};

export default function Topbar() {
  const [user, setUser] = useState<AdminUser | null>(null);
  const [menuOpen, setMenuOpen] = useState(false);
  const menuRef = useRef<HTMLDivElement>(null);
  const router = useRouter();

  useEffect(() => {
    try {
      const stored = localStorage.getItem("user");
      if (stored) setUser(JSON.parse(stored));
    } catch (err) {
      console.log(err);
    }
  }, []);

  useEffect(() => {
    const handleClickOutside = (e: MouseEvent) => {
      if (menuRef.current && !menuRef.current.contains(e.target as Node)) {
        setMenuOpen(false);
      }
    };
    document.addEventListener("mousedown", handleClickOutside);
    return () => document.removeEventListener("mousedown", handleClickOutside);
  }, []);

  const logout = () => {
    localStorage.removeItem("user");
    localStorage.removeItem("token");
    router.push("/");
  };

  const initials = `${user?.first_name?.[0] ?? ""}${user?.last_name?.[0] ?? ""}`.toUpperCase();
  const photoUrl = getImage(user?.photo);

  return (
    <div
      style={{
        height: 64,
        background: "white",
        borderBottom: "1px solid #e5e7eb",
        display: "flex",
        alignItems: "center",
        justifyContent: "flex-end",
        padding: "0 24px",
      }}
    >
      <div ref={menuRef} style={{ position: "relative" }}>
        <button
          onClick={() => setMenuOpen((prev) => !prev)}
          style={{
            display: "flex",
            alignItems: "center",
            gap: 8,
            background: "transparent",
            border: "none",
            cursor: "pointer",
            padding: 4,
            borderRadius: "50%",
          }}
        >
          {photoUrl ? (
            <img
              src={photoUrl}
              alt="profile"
              style={{
                width: 36,
                height: 36,
                borderRadius: "50%",
                objectFit: "cover",
              }}
            />
          ) : (
            <div
              style={{
                width: 36,
                height: 36,
                borderRadius: "50%",
                background: "#111827",
                color: "white",
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                fontSize: 14,
                fontWeight: 600,
              }}
            >
              {initials || "A"}
            </div>
          )}
        </button>

        {menuOpen && (
          <div
            style={{
              position: "absolute",
              top: 48,
              right: 0,
              width: 220,
              background: "white",
              borderRadius: 10,
              overflow: "hidden",
              boxShadow: "0 8px 24px rgba(0,0,0,0.15)",
              border: "1px solid #e5e7eb",
              zIndex: 50,
            }}
          >
            <div
              style={{
                padding: "12px 14px",
                borderBottom: "1px solid #f0f0f0",
              }}
            >
              <div style={{ fontSize: 14, fontWeight: 600, color: "#111827" }}>
                {user?.first_name || user?.last_name
                  ? `${user?.first_name ?? ""} ${user?.last_name ?? ""}`
                  : "Admin"}
              </div>
              <div style={{ fontSize: 12, color: "#6b7280" }}>
                {user?.email ?? ""}
              </div>
            </div>

            <Link
              href="/admin/settings"
              onClick={() => setMenuOpen(false)}
              style={{
                display: "block",
                padding: "10px 14px",
                fontSize: 14,
                color: "#111827",
                borderBottom: "1px solid #f0f0f0",
              }}
            >
              ⚙️ Settings
            </Link>

            <button
              onClick={logout}
              style={{
                display: "block",
                width: "100%",
                textAlign: "left",
                padding: "10px 14px",
                background: "transparent",
                border: "none",
                color: "#dc2626",
                fontSize: 14,
                cursor: "pointer",
              }}
            >
              🚪 Logout
            </button>
          </div>
        )}
      </div>
    </div>
  );
}