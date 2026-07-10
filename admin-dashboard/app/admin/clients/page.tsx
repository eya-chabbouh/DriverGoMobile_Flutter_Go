// app/admin/clients/page.tsx
"use client";

import { useEffect, useState, useCallback, useRef } from "react";

interface Client {
  id: number;
  first_name: string;
  last_name: string;
  email: string;
  phone: string;
  sexe: string;
  is_active: boolean;
  status: string;
  photo: string;
  created_at: string;
}

const REFRESH_INTERVAL = 10000; // 10 secondes

export default function ClientsPage() {
  const [clients, setClients] = useState<Client[]>([]);
  const [search, setSearch] = useState("");
  const [statusFilter, setStatusFilter] = useState("all");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const API_URL = process.env.NEXT_PUBLIC_API_URL || "http://127.0.0.1:3000";

  // useRef pour garder la valeur "search" à jour dans setInterval sans le relancer
  const searchRef = useRef(search);
  useEffect(() => {
    searchRef.current = search;
  }, [search]);

  const fetchClients = useCallback(
    async (showLoading = true) => {
      if (showLoading) setLoading(true);
      setError(null);
      try {
        const token = localStorage.getItem("token");
        const params = new URLSearchParams({ role: "client" });
        if (searchRef.current.trim() !== "")
          params.append("search", searchRef.current.trim());

        const res = await fetch(`${API_URL}/admin/users?${params.toString()}`, {
          headers: {
            Authorization: `Bearer ${token}`,
          },
        });

        if (!res.ok) throw new Error("Erreur lors du chargement des clients");

        const data: Client[] = await res.json();
        setClients(data);
      } catch (err) {
        setError(err instanceof Error ? err.message : "Erreur inconnue");
      } finally {
        if (showLoading) setLoading(false);
      }
    },
    [API_URL]
  );

  // Chargement initial + à chaque changement de recherche (avec debounce)
  useEffect(() => {
    const timeout = setTimeout(() => {
      fetchClients(true);
    }, 400);
    return () => clearTimeout(timeout);
  }, [search, fetchClients]);

  // Auto-refresh en arrière-plan, sans montrer le loader (pour ne pas clignoter l'UI)
  useEffect(() => {
    const interval = setInterval(() => {
      fetchClients(false);
    }, REFRESH_INTERVAL);
    return () => clearInterval(interval);
  }, [fetchClients]);

  const toggleStatus = async (id: number) => {
    try {
      const token = localStorage.getItem("token");
      const res = await fetch(`${API_URL}/admin/users/${id}/status`, {
        method: "PATCH",
        headers: {
          Authorization: `Bearer ${token}`,
        },
      });
      if (!res.ok) throw new Error("Erreur lors de la mise à jour du statut");
      fetchClients(false);
    } catch (err) {
      alert(err instanceof Error ? err.message : "Erreur inconnue");
    }
  };

  const filteredClients =
    statusFilter === "all"
      ? clients
      : clients.filter((c) =>
          statusFilter === "active" ? c.is_active : !c.is_active
        );

  return (
    <div className="p-6">
      <h1 className="text-2xl font-bold mb-6">Clients inscrits</h1>

      {/* Filtres (sans bouton Actualiser) */}
      <div className="flex flex-wrap gap-3 mb-6">
        <input
          type="text"
          placeholder="Rechercher par nom, email, téléphone..."
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          className="border rounded-lg px-4 py-2 w-72"
        />

        <select
          value={statusFilter}
          onChange={(e) => setStatusFilter(e.target.value)}
          className="border rounded-lg px-4 py-2"
        >
          <option value="all">Tous les statuts</option>
          <option value="active">Actifs</option>
          <option value="inactive">Inactifs</option>
        </select>
      </div>

      {loading && <p>Chargement...</p>}
      {error && <p className="text-red-500">{error}</p>}

      {!loading && !error && (
        <div className="overflow-x-auto rounded-xl border">
          <table className="w-full text-sm">
            <thead className="bg-gray-50 text-left">
              <tr>
                <th className="p-3">Nom</th>
                <th className="p-3">Email</th>
                <th className="p-3">Téléphone</th>
                <th className="p-3">Sexe</th>
                <th className="p-3">Statut</th>
                <th className="p-3">Action</th>
              </tr>
            </thead>
            <tbody>
              {filteredClients.length === 0 ? (
                <tr>
                  <td colSpan={6} className="p-6 text-center text-gray-400">
                    Aucun client trouvé
                  </td>
                </tr>
              ) : (
                filteredClients.map((client) => (
                  <tr key={client.id} className="border-t">
                    <td className="p-3 font-medium">
                      {client.first_name} {client.last_name}
                    </td>
                    <td className="p-3">{client.email}</td>
                    <td className="p-3">{client.phone}</td>
                    <td className="p-3">{client.sexe}</td>
                    <td className="p-3">
                      <span
                        className={`px-2 py-1 rounded-full text-xs font-semibold ${
                          client.is_active
                            ? "bg-green-100 text-green-700"
                            : "bg-red-100 text-red-700"
                        }`}
                      >
                        {client.is_active ? "Actif" : "Bloqué"}
                      </span>
                    </td>
                    <td className="p-3">
                      <button
                        onClick={() => toggleStatus(client.id)}
                        className={`px-3 py-1 rounded-lg text-xs font-semibold ${
                          client.is_active
                            ? "bg-red-500 text-white hover:bg-red-600"
                            : "bg-green-500 text-white hover:bg-green-600"
                        }`}
                      >
                        {client.is_active ? "Bloquer" : "Activer"}
                      </button>
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
      )}
    </div>
  );
}