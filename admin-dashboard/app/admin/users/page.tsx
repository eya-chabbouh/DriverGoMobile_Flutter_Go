"use client";

import { useEffect, useState } from "react";
import api from "@/services/api";

export default function UsersPage() {
  const [users, setUsers] = useState<any[]>([]);
  const [role, setRole] = useState("");
  const [search, setSearch] = useState("");
  const [loading, setLoading] = useState(false);

  // PAGINATION
  const [page, setPage] = useState(1);
  const [limit, setLimit] = useState(4);
  const [total, setTotal] = useState(0);
  const totalPages = Math.max(1, Math.ceil(total / limit));

  // LOAD USERS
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
        if (allUsers[0]) {
          console.log(allUsers[0]);
          console.log("Photo =", allUsers[0].photo);
        }
              setTotal(allUsers.length);

      //  Pagination forcée côté client (le backend renvoie tout,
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

  // ACTIVATE / DISABLE
  const toggleStatus = async (id: number) => {
    await api.patch(`/admin/users/${id}/status`);
    loadUsers(role, search, page, limit);
  };

  //  Handlers filtre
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
    <div className="min-h-screen bg-slate-50 p-6">
      {/* HEADER */}
      <div className="mb-6">
        <h2 className="m-0 text-2xl font-bold tracking-tight text-slate-900">
          Users Management
        </h2>
        <p className="mt-1 text-sm text-slate-500">
          {total} utilisateur{total > 1 ? "s" : ""} au total
        </p>
      </div>

      {/*  FILTER BAR */}
      <div className="mb-4 flex flex-wrap items-center gap-2.5">
        <div className="relative w-full max-w-[280px]">
          <svg
            className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-slate-400"
            fill="none"
            viewBox="0 0 24 24"
            stroke="currentColor"
            strokeWidth={2}
          >
            <path strokeLinecap="round" strokeLinejoin="round" d="M21 21l-4.35-4.35m0 0A7.5 7.5 0 104.35 4.35a7.5 7.5 0 0012.3 12.3z" />
          </svg>
          <input
            placeholder="Search (name, phone, email)..."
            value={search}
            onChange={(e) => handleSearchChange(e.target.value)}
            className="w-full rounded-lg border border-slate-300 bg-white py-2.5 pl-9 pr-3 text-sm text-slate-900 outline-none transition focus:border-slate-400 focus:ring-2 focus:ring-slate-200"
          />
        </div>

        <select
          value={role}
          onChange={(e) => handleRoleChange(e.target.value)}
          className="cursor-pointer rounded-lg border border-slate-300 bg-white px-3 py-2.5 text-sm text-slate-900 outline-none transition focus:border-slate-400 focus:ring-2 focus:ring-slate-200"
        >
          <option value="">All roles</option>
          <option value="client">Client</option>
          <option value="chauffeur">Chauffeur</option>
          <option value="admin">Admin</option>
        </select>

        <select
          value={limit}
          onChange={(e) => handleLimitChange(Number(e.target.value))}
          className="ml-auto cursor-pointer rounded-lg border border-slate-300 bg-white px-3 py-2.5 text-sm text-slate-900 outline-none transition focus:border-slate-400 focus:ring-2 focus:ring-slate-200"
        >
          <option value={4}>4 / page</option>
          <option value={10}>10 / page</option>
          <option value={20}>20 / page</option>
          <option value={50}>50 / page</option>
        </select>
      </div>

      {/*  TABLE CARD */}
      <div className="overflow-hidden rounded-xl border border-slate-200 bg-white shadow-sm">
        <table className="w-full border-collapse">
          <thead>
            <tr className="bg-slate-900">
              <th className="px-4 py-3 text-left text-xs font-semibold uppercase tracking-wide text-white">User</th>
              <th className="px-4 py-3 text-left text-xs font-semibold uppercase tracking-wide text-white">Phone</th>
              <th className="px-4 py-3 text-left text-xs font-semibold uppercase tracking-wide text-white">Role</th>
              <th className="px-4 py-3 text-left text-xs font-semibold uppercase tracking-wide text-white">Status</th>
              <th className="px-4 py-3 text-left text-xs font-semibold uppercase tracking-wide text-white">Disponibilité</th>
              <th className="px-4 py-3 text-right text-xs font-semibold uppercase tracking-wide text-white">Action</th>
            </tr>
          </thead>

          <tbody>
            {loading ? (
              <tr>
                <td colSpan={5} className="p-10 text-center text-sm text-slate-400">
                  <span className="inline-flex items-center gap-2">
                    <svg className="h-4 w-4 animate-spin text-slate-400" fill="none" viewBox="0 0 24 24">
                      <circle className="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" strokeWidth="4" />
                      <path className="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8v4a4 4 0 00-4 4H4z" />
                    </svg>
                    Chargement...
                  </span>
                </td>
              </tr>
            ) : users.length === 0 ? (
              <tr>
                <td colSpan={5} className="p-10 text-center text-sm text-slate-400">
                  Aucun utilisateur trouvé
                </td>
              </tr>
            ) : (
              users.map((u, idx) => (
                <tr
                  key={u.id}
                  className={`transition-colors hover:bg-slate-50 ${
                    idx === users.length - 1 ? "" : "border-b border-slate-100"
                  }`}
                >
                  {/* 👤 USER INFO */}
                  <td className="px-4 py-3 align-middle">
                    <div className="flex items-center gap-3">
                      <img
                        src={
                          u.photo
                            ? u.photo.startsWith("http")
                              ? u.photo
                              : `http://localhost:3000${u.photo}`
                            : "/default-avatar.png"
                        }
                        alt="user"
                        className="h-[42px] w-[42px] flex-shrink-0 rounded-full border-2 border-slate-100 object-cover"
                      />
                      <div className="min-w-0">
                        <div className="truncate text-sm font-semibold text-slate-900">
                          {u.first_name} {u.last_name}
                        </div>
                        <div className="truncate text-xs text-slate-400">
                          {u.email}
                        </div>
                      </div>
                    </div>
                  </td>

                  {/*  PHONE */}
                  <td className="px-4 py-3 align-middle text-sm text-slate-600">
                    {u.phone}
                  </td>

                  {/* 🏷 ROLE */}
                  <td className="px-4 py-3 align-middle">
                    <span
                      className={`rounded-full px-2.5 py-1 text-xs font-semibold ${
                        u.role === "admin"
                          ? "bg-purple-100 text-purple-700"
                          : u.role === "chauffeur"
                          ? "bg-orange-100 text-orange-700"
                          : "bg-slate-100 text-slate-700"
                      }`}
                    >
                      {u.role}
                    </span>
                  </td>

                  {/*  STATUS */}
                  <td className="px-4 py-3 align-middle">
                    <span
                      className={`inline-flex items-center gap-1.5 text-sm font-medium ${
                        u.is_active ? "text-green-600" : "text-red-600"
                      }`}
                    >
                      <span
                        className={`h-2 w-2 rounded-full ${
                          u.is_active ? "bg-green-600" : "bg-red-600"
                        }`}
                      />
                      {u.is_active ? "Active" : "Disabled"}
                    </span>
                  </td>
{/* 🟢 DISPONIBILITÉ (is_available) */}
<td className="px-4 py-3 align-middle">
  {u.role === "chauffeur" ? (
    <span
      className={`inline-flex items-center gap-1.5 text-sm font-medium ${
        u.is_available ? "text-emerald-600" : "text-slate-400"
      }`}
    >
      <span
        className={`h-2 w-2 rounded-full ${
          u.is_available ? "bg-emerald-500 animate-pulse" : "bg-slate-300"
        }`}
      />
      {u.is_available ? "En ligne" : "Hors ligne"}
    </span>
  ) : (
    <span className="inline-flex items-center gap-1.5 text-sm font-medium text-emerald-600">
      <span className="h-2 w-2 rounded-full bg-emerald-500" />
      En ligne
    </span>
  )}
</td>
                  {/* ⚡ ACTION */}
                  <td className="px-4 py-3 text-right align-middle">
                    <button
                      onClick={() => toggleStatus(u.id)}
                      className={`rounded-lg px-3.5 py-1.5 text-sm font-semibold transition hover:opacity-80 ${
                        u.is_active
                          ? "bg-red-100 text-red-600"
                          : "bg-green-100 text-green-600"
                      }`}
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

      {/* PAGINATION */}
      <div className="mt-4 flex flex-wrap items-center justify-between gap-2.5">
        <span className="text-[13px] text-slate-500">
          Page {page} / {totalPages} {total ? `— ${total} utilisateurs` : ""}
        </span>

        <div className="flex gap-1.5">
          <button
            onClick={() => goToPage(1)}
            disabled={page === 1}
            className={pagBtnClass(page === 1)}
          >
            «
          </button>
          <button
            onClick={() => goToPage(page - 1)}
            disabled={page === 1}
            className={pagBtnClass(page === 1)}
          >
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
                <span key={`dots-${i}`} className="px-1 py-1.5 text-slate-400">
                  …
                </span>
              ) : (
                <button
                  key={p}
                  onClick={() => goToPage(p)}
                  className={`rounded-lg border border-slate-200 px-2.5 py-1.5 text-[13px] transition ${
                    p === page
                      ? "bg-slate-900 font-bold text-white"
                      : "bg-slate-100 font-normal text-slate-900 hover:bg-slate-200"
                  }`}
                >
                  {p}
                </button>
              )
            )}

          <button
            onClick={() => goToPage(page + 1)}
            disabled={page === totalPages}
            className={pagBtnClass(page === totalPages)}
          >
            Suiv ›
          </button>
          <button
            onClick={() => goToPage(totalPages)}
            disabled={page === totalPages}
            className={pagBtnClass(page === totalPages)}
          >
            »
          </button>
        </div>
      </div>
    </div>
  );
}

//  Helper de style réutilisable pour les boutons de pagination
function pagBtnClass(disabled: boolean): string {
  return `rounded-lg border border-slate-200 px-2.5 py-1.5 text-[13px] transition ${
    disabled
      ? "cursor-not-allowed bg-slate-50 text-slate-300"
      : "cursor-pointer bg-slate-100 text-slate-900 hover:bg-slate-200"
  }`;
}