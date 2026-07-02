"use client";

import { useEffect, useState } from "react";
import api from "@/services/api";

export default function UsersPage() {
  const [users, setUsers] = useState<any[]>([]);
  const [role, setRole] = useState("");
  const [search, setSearch] = useState("");
  const [loading, setLoading] = useState(false);

  // 📄 PAGINATION
  const [page, setPage] = useState(1);
  const [limit, setLimit] = useState(4);
  const [total, setTotal] = useState(0);
  const totalPages = Math.max(1, Math.ceil(total / limit));

  // 🔄 LOAD USERS
  const loadUsers = async (
    roleFilter = role,
    searchValue = search,
    pageValue = page,
    limitValue = limit
  ) => {
    setLoading(true);
    try {
      const res = await api.get("/admin/users", {
        params: {
          role: roleFilter,
          search: searchValue,
          page: pageValue,
          limit: limitValue,
        },
      });

      const allUsers = Array.isArray(res.data) ? res.data : res.data.data ?? [];

      setTotal(allUsers.length);

      // ✅ Pagination forcée côté client (le backend renvoie tout,
      // donc on découpe nous-mêmes selon la page courante)
      const start = (pageValue - 1) * limitValue;
      const end = start + limitValue;
      setUsers(allUsers.slice(start, end));
    } catch (err) {
      console.log(err);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    loadUsers(role, search, page, limit);
  }, [page, limit]);

  // 🔁 ACTIVATE / DISABLE
  const toggleStatus = async (id: number) => {
    await api.patch(`/admin/users/${id}/status`);
    loadUsers(role, search, page, limit);
  };

  // 🔍 Handlers filtre
  const handleSearchChange = (value: string) => {
    setSearch(value);
    setPage(1);
    loadUsers(role, value, 1, limit);
  };

  const handleRoleChange = (value: string) => {
    setRole(value);
    setPage(1);
    loadUsers(value, search, 1, limit);
  };

  const handleLimitChange = (value: number) => {
    setLimit(value);
    setPage(1);
    loadUsers(role, search, 1, value);
  };

  const goToPage = (p: number) => {
    if (p < 1 || p > totalPages) return;
    setPage(p);
  };

  return (
    <div style={{ padding: 24, background: "#f9fafb", minHeight: "100vh" }}>
      {/* HEADER */}
      <div style={{ marginBottom: 24 }}>
        <h2 style={{ margin: 0, fontSize: 24, fontWeight: 700, color: "#111827" }}>
          👤 Users Management
        </h2>
        <p style={{ margin: "4px 0 0", color: "#6b7280", fontSize: 14 }}>
          {total} utilisateur{total > 1 ? "s" : ""} au total
        </p>
      </div>

      {/* 🔍 FILTER BAR */}
      <div
        style={{
          display: "flex",
          gap: 10,
          marginBottom: 16,
          flexWrap: "wrap",
          alignItems: "center",
        }}
      >
        <input
          placeholder="🔍 Search (name, phone, email)..."
          value={search}
          onChange={(e) => handleSearchChange(e.target.value)}
          style={{
            padding: "10px 12px",
            borderRadius: 8,
            border: "1px solid #d1d5db",
            width: 280,
            fontSize: 14,
            outline: "none",
          }}
        />

        <select
          value={role}
          onChange={(e) => handleRoleChange(e.target.value)}
          style={{
            padding: "10px 12px",
            borderRadius: 8,
            border: "1px solid #d1d5db",
            fontSize: 14,
            background: "white",
            cursor: "pointer",
          }}
        >
          <option value="">All roles</option>
          <option value="client">Client</option>
          <option value="chauffeur">Chauffeur</option>
          <option value="admin">Admin</option>
        </select>

        <select
          value={limit}
          onChange={(e) => handleLimitChange(Number(e.target.value))}
          style={{
            padding: "10px 12px",
            borderRadius: 8,
            border: "1px solid #d1d5db",
            fontSize: 14,
            background: "white",
            cursor: "pointer",
            marginLeft: "auto",
          }}
        >
          <option value={4}>4 / page</option>
          <option value={10}>10 / page</option>
          <option value={20}>20 / page</option>
          <option value={50}>50 / page</option>
        </select>
      </div>

      {/* 📊 TABLE CARD */}
      <div
        style={{
          background: "#fff",
          borderRadius: 12,
          overflow: "hidden",
          boxShadow: "0 1px 3px rgba(0,0,0,0.08)",
          border: "1px solid #eee",
        }}
      >
        <table style={{ width: "100%", borderCollapse: "collapse" }}>
          <thead>
            <tr style={{ background: "#111827" }}>
              <th style={thStyle}>User</th>
              <th style={thStyle}>Phone</th>
              <th style={thStyle}>Role</th>
              <th style={thStyle}>Status</th>
              <th style={{ ...thStyle, textAlign: "right" }}>Action</th>
            </tr>
          </thead>

          <tbody>
            {loading ? (
              <tr>
                <td colSpan={5} style={emptyStyle}>
                  Chargement...
                </td>
              </tr>
            ) : users.length === 0 ? (
              <tr>
                <td colSpan={5} style={emptyStyle}>
                  Aucun utilisateur trouvé
                </td>
              </tr>
            ) : (
              users.map((u, idx) => (
                <tr
                  key={u.id}
                  style={{
                    borderBottom:
                      idx === users.length - 1 ? "none" : "1px solid #f0f0f0",
                    transition: "background 0.15s",
                  }}
                  onMouseEnter={(e) =>
                    (e.currentTarget.style.background = "#fafafa")
                  }
                  onMouseLeave={(e) =>
                    (e.currentTarget.style.background = "transparent")
                  }
                >
                  {/* 👤 USER INFO */}
                  <td style={tdStyle}>
                    <div style={{ display: "flex", alignItems: "center", gap: 12 }}>
                      <img
                        src={
                          u.image
                            ? `http://localhost:3000${u.image}`
                            : "/default-avatar.png"
                        }
                        alt="user"
                        style={{
                          width: 42,
                          height: 42,
                          borderRadius: "50%",
                          objectFit: "cover",
                          border: "2px solid #f0f0f0",
                          flexShrink: 0,
                        }}
                      />
                      <div style={{ minWidth: 0 }}>
                        <div
                          style={{
                            fontWeight: 600,
                            color: "#111827",
                            fontSize: 14,
                            whiteSpace: "nowrap",
                            overflow: "hidden",
                            textOverflow: "ellipsis",
                          }}
                        >
                          {u.first_name} {u.last_name}
                        </div>
                        <div
                          style={{
                            fontSize: 12,
                            color: "#9ca3af",
                            whiteSpace: "nowrap",
                            overflow: "hidden",
                            textOverflow: "ellipsis",
                          }}
                        >
                          {u.email}
                        </div>
                      </div>
                    </div>
                  </td>

                  {/* 📞 PHONE */}
                  <td style={{ ...tdStyle, color: "#4b5563", fontSize: 14 }}>
                    {u.phone}
                  </td>

                  {/* 🏷 ROLE */}
                  <td style={tdStyle}>
                    <span
                      style={{
                        padding: "4px 10px",
                        borderRadius: 20,
                        background:
                          u.role === "admin"
                            ? "#f3e8ff"
                            : u.role === "chauffeur"
                            ? "#fff7ed"
                            : "#f3f4f6",
                        color:
                          u.role === "admin"
                            ? "#7e22ce"
                            : u.role === "chauffeur"
                            ? "#c2410c"
                            : "#374151",
                        fontSize: 12,
                        fontWeight: 600,
                      }}
                    >
                      {u.role}
                    </span>
                  </td>

                  {/* 🔴 STATUS */}
                  <td style={tdStyle}>
                    <span
                      style={{
                        display: "inline-flex",
                        alignItems: "center",
                        gap: 6,
                        fontSize: 13,
                        fontWeight: 500,
                        color: u.is_active ? "#16a34a" : "#dc2626",
                      }}
                    >
                      <span
                        style={{
                          width: 8,
                          height: 8,
                          borderRadius: "50%",
                          background: u.is_active ? "#16a34a" : "#dc2626",
                        }}
                      />
                      {u.is_active ? "Active" : "Disabled"}
                    </span>
                  </td>

                  {/* ⚡ ACTION */}
                  <td style={{ ...tdStyle, textAlign: "right" }}>
                    <button
                      onClick={() => toggleStatus(u.id)}
                      style={{
                        padding: "6px 14px",
                        border: "none",
                        borderRadius: 8,
                        cursor: "pointer",
                        background: u.is_active ? "#fee2e2" : "#dcfce7",
                        color: u.is_active ? "#dc2626" : "#16a34a",
                        fontWeight: 600,
                        fontSize: 13,
                      }}
                    >
                      {u.is_active ? "Disable" : "Enable"}
                    </button>
                  </td>
                </tr>
              ))
            )}
          </tbody>
        </table>
      </div>

      {/* 📄 PAGINATION */}
      <div
        style={{
          display: "flex",
          alignItems: "center",
          justifyContent: "space-between",
          marginTop: 16,
          flexWrap: "wrap",
          gap: 10,
        }}
      >
        <span style={{ fontSize: 13, color: "#6b7280" }}>
          Page {page} / {totalPages} {total ? `— ${total} utilisateurs` : ""}
        </span>

        <div style={{ display: "flex", gap: 6 }}>
          <button onClick={() => goToPage(1)} disabled={page === 1} style={pagBtnStyle(page === 1)}>
            «
          </button>
          <button onClick={() => goToPage(page - 1)} disabled={page === 1} style={pagBtnStyle(page === 1)}>
            ‹ Préc
          </button>

          {Array.from({ length: totalPages }, (_, i) => i + 1)
            .filter((p) => p === 1 || p === totalPages || Math.abs(p - page) <= 1)
            .reduce<(number | "...")[]>((acc, p, idx, arr) => {
              if (idx > 0 && p - (arr[idx - 1] as number) > 1) acc.push("...");
              acc.push(p);
              return acc;
            }, [])
            .map((p, i) =>
              p === "..." ? (
                <span key={`dots-${i}`} style={{ padding: "6px 4px", color: "#9ca3af" }}>
                  …
                </span>
              ) : (
                <button
                  key={p}
                  onClick={() => goToPage(p)}
                  style={{
                    ...pagBtnStyle(false),
                    background: p === page ? "#111827" : "#f3f4f6",
                    color: p === page ? "white" : "#111827",
                    fontWeight: p === page ? 700 : 400,
                  }}
                >
                  {p}
                </button>
              )
            )}

          <button
            onClick={() => goToPage(page + 1)}
            disabled={page === totalPages}
            style={pagBtnStyle(page === totalPages)}
          >
            Suiv ›
          </button>
          <button
            onClick={() => goToPage(totalPages)}
            disabled={page === totalPages}
            style={pagBtnStyle(page === totalPages)}
          >
            »
          </button>
        </div>
      </div>
    </div>
  );
}

// 🎨 Styles réutilisables
const thStyle: React.CSSProperties = {
  padding: "12px 16px",
  color: "white",
  fontSize: 12,
  fontWeight: 600,
  textAlign: "left",
  textTransform: "uppercase",
  letterSpacing: 0.5,
};

const tdStyle: React.CSSProperties = {
  padding: "12px 16px",
  verticalAlign: "middle",
};

const emptyStyle: React.CSSProperties = {
  textAlign: "center",
  padding: 40,
  color: "#9ca3af",
  fontSize: 14,
};

function pagBtnStyle(disabled: boolean): React.CSSProperties {
  return {
    padding: "6px 10px",
    borderRadius: 8,
    border: "1px solid #e5e7eb",
    background: disabled ? "#f9fafb" : "#f3f4f6",
    color: disabled ? "#d1d5db" : "#111827",
    cursor: disabled ? "not-allowed" : "pointer",
    fontSize: 13,
  };
}