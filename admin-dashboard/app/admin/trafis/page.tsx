"use client";

import { useEffect, useState, useCallback, useMemo } from "react";

// ============ TYPES ============
interface Tarif {
  id: number;
  vehicle_category: string;
  base_price: number;
  price_km: number;
  price_min: number;
  minimum_price?: number;
  updated_at: string;
}

interface DriverWithTarif {
  driver_id: number;
  user: { first_name: string; last_name: string; phone: string } | null;
  vehicle_category: string;
  tarif: Tarif | null;
}

interface TarifPeriod {
  id: number;
  name: string;
  period_type: "hourly" | "weekend";
  start_hour: number;
  end_hour: number;
  multiplier: number;
  is_active: boolean;
  updated_at: string;
}

const CATEGORIES = ["F1", "F2", "F3", "F4"];
const API_URL = process.env.NEXT_PUBLIC_API_URL || "http://127.0.0.1:3000";
const PAGE_SIZE = 4;

// Options de nom disponibles selon le type de période (aligné avec le backend)
const NAME_OPTIONS: Record<"hourly" | "weekend", string[]> = {
  hourly: ["Jour", "Nuit", "Heures de pointe"],
  weekend: ["Weekend"],
};

// Cible de suppression (générique tarif/période) pour la modal de confirmation
type DeleteTarget = { type: "tarif" | "period"; id: number; label: string } | null;

export default function TrafisPage() {
  const [activeTab, setActiveTab] = useState<"tarifs" | "periods">("tarifs");

  // ============ STATE TARIFS ============
  const [tarifs, setTarifs] = useState<Tarif[]>([]);
  const [driversWithTarifs, setDriversWithTarifs] = useState<DriverWithTarif[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [showTarifForm, setShowTarifForm] = useState(false);
  const [editingTarifId, setEditingTarifId] = useState<number | null>(null);
  const [tarifForm, setTarifForm] = useState({
    vehicle_category: "F1",
    base_price: "",
    price_km: "",
    price_min: "",
    minimum_price: "",
  });

  const [searchName, setSearchName] = useState("");
  const [categoryFilter, setCategoryFilter] = useState("all");
  const [currentPage, setCurrentPage] = useState(1);

  // ============ STATE PERIODS ============
  const [periods, setPeriods] = useState<TarifPeriod[]>([]);
  const [showPeriodForm, setShowPeriodForm] = useState(false);
  const [editingPeriodId, setEditingPeriodId] = useState<number | null>(null);
  const [periodForm, setPeriodForm] = useState({
    name: "",
    period_type: "hourly" as "hourly" | "weekend",
    start_hour: "",
    end_hour: "",
    multiplier: "",
  });

  // Filtrage + pagination des périodes
  const [periodSearchName, setPeriodSearchName] = useState("");
  const [periodTypeFilter, setPeriodTypeFilter] = useState<"all" | "hourly" | "weekend">("all");
  const [periodCurrentPage, setPeriodCurrentPage] = useState(1);

  // ============ STATE CONFIRMATION SUPPRESSION ============
  const [deleteTarget, setDeleteTarget] = useState<DeleteTarget>(null);

  const authHeaders = () => {
    const token = localStorage.getItem("token");
    return {
      "Content-Type": "application/json",
      Authorization: `Bearer ${token}`,
    };
  };

  // ============ FETCH TARIFS ============
  const fetchTarifs = useCallback(async () => {
    try {
      const res = await fetch(`${API_URL}/admin/tarifs`, { headers: authHeaders() });
      if (!res.ok) throw new Error("Erreur lors du chargement des tarifs");
      const data: Tarif[] = await res.json();
      setTarifs(data);
    } catch (err) {
      setError(err instanceof Error ? err.message : "Erreur inconnue");
    }
  }, []);

  const fetchDriversWithTarifs = useCallback(async () => {
    try {
      const res = await fetch(`${API_URL}/admin/tarifs/drivers`, { headers: authHeaders() });
      if (!res.ok) throw new Error("Erreur lors du chargement des chauffeurs");
      const data: DriverWithTarif[] = await res.json();
      setDriversWithTarifs(data);
    } catch (err) {
      console.error(err);
    }
  }, []);

  // ============ FETCH PERIODS ============
  const fetchPeriods = useCallback(async () => {
    try {
      const res = await fetch(`${API_URL}/admin/tarif-periods`, { headers: authHeaders() });
      if (!res.ok) throw new Error("Erreur lors du chargement des périodes");
      const data: TarifPeriod[] = await res.json();
      setPeriods(data);
    } catch (err) {
      console.error(err);
    }
  }, []);

  const fetchAll = useCallback(
    async (showLoading = true) => {
      if (showLoading) setLoading(true);
      setError(null);
      await Promise.all([fetchTarifs(), fetchDriversWithTarifs(), fetchPeriods()]);
      if (showLoading) setLoading(false);
    },
    [fetchTarifs, fetchDriversWithTarifs, fetchPeriods]
  );

  // Auto-refresh toutes les 10 secondes
  useEffect(() => {
    fetchAll(true);
    const interval = setInterval(() => fetchAll(false), 10000);
    return () => clearInterval(interval);
  }, [fetchAll]);

  // ============ HANDLERS TARIFS ============
  const resetTarifForm = () => {
    setTarifForm({ vehicle_category: "F1", base_price: "", price_km: "", price_min: "", minimum_price: "" });
    setEditingTarifId(null);
    setShowTarifForm(false);
  };

  const openCreateTarifForm = () => {
    resetTarifForm();
    setShowTarifForm(true);
  };

  const openEditTarifForm = (t: Tarif) => {
    setTarifForm({
      vehicle_category: t.vehicle_category,
      base_price: String(t.base_price),
      price_km: String(t.price_km),
      price_min: String(t.price_min),
      minimum_price: String(t.minimum_price ?? 0),
    });
    setEditingTarifId(t.id);
    setShowTarifForm(true);
  };

  const handleTarifSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    try {
      const payload = {
        vehicle_category: tarifForm.vehicle_category,
        base_price: parseFloat(tarifForm.base_price),
        price_km: parseFloat(tarifForm.price_km),
        price_min: parseFloat(tarifForm.price_min),
        minimum_price: parseFloat(tarifForm.minimum_price || "0"),
      };

      const url = editingTarifId ? `${API_URL}/admin/tarifs/${editingTarifId}` : `${API_URL}/admin/tarifs`;
      const method = editingTarifId ? "PATCH" : "POST";

      const res = await fetch(url, { method, headers: authHeaders(), body: JSON.stringify(payload) });

      if (!res.ok) {
        const data = await res.json();
        throw new Error(data.error || "Erreur lors de l'enregistrement");
      }

      resetTarifForm();
      fetchAll(false);
    } catch (err) {
      alert(err instanceof Error ? err.message : "Erreur inconnue");
    }
  };

  const performTarifDelete = async (id: number) => {
    try {
      const res = await fetch(`${API_URL}/admin/tarifs/${id}`, { method: "DELETE", headers: authHeaders() });
      if (!res.ok) throw new Error("Erreur lors de la suppression");
      fetchAll(false);
    } catch (err) {
      alert(err instanceof Error ? err.message : "Erreur inconnue");
    }
  };

  // ============ HANDLERS PERIODS ============
  const resetPeriodForm = () => {
    setPeriodForm({ name: "", period_type: "hourly", start_hour: "", end_hour: "", multiplier: "" });
    setEditingPeriodId(null);
    setShowPeriodForm(false);
  };

  const openCreatePeriodForm = () => {
    resetPeriodForm();
    setShowPeriodForm(true);
  };

  const openEditPeriodForm = (p: TarifPeriod) => {
    setPeriodForm({
      name: p.name,
      period_type: p.period_type,
      start_hour: String(p.start_hour ?? ""),
      end_hour: String(p.end_hour ?? ""),
      multiplier: String(p.multiplier),
    });
    setEditingPeriodId(p.id);
    setShowPeriodForm(true);
  };

  // Changement du type de période -> on réinitialise le nom car les options changent
  const handlePeriodTypeChange = (value: string) => {
    const newType = value as "hourly" | "weekend";
    setPeriodForm({
      ...periodForm,
      period_type: newType,
      name: "",
    });
  };

  const handlePeriodSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    try {
      const payload = {
        name: periodForm.name,
        period_type: periodForm.period_type,
        start_hour: periodForm.period_type === "hourly" ? parseInt(periodForm.start_hour) : 0,
        end_hour: periodForm.period_type === "hourly" ? parseInt(periodForm.end_hour) : 0,
        multiplier: parseFloat(periodForm.multiplier),
        is_active: true,
      };

      const url = editingPeriodId
        ? `${API_URL}/admin/tarif-periods/${editingPeriodId}`
        : `${API_URL}/admin/tarif-periods`;
      const method = editingPeriodId ? "PATCH" : "POST";

      const res = await fetch(url, { method, headers: authHeaders(), body: JSON.stringify(payload) });

      if (!res.ok) {
        const data = await res.json();
        throw new Error(data.error || "Erreur lors de l'enregistrement");
      }

      resetPeriodForm();
      fetchAll(false);
    } catch (err) {
      alert(err instanceof Error ? err.message : "Erreur inconnue");
    }
  };

  const performPeriodDelete = async (id: number) => {
    try {
      const res = await fetch(`${API_URL}/admin/tarif-periods/${id}`, { method: "DELETE", headers: authHeaders() });
      if (!res.ok) throw new Error("Erreur lors de la suppression");
      fetchAll(false);
    } catch (err) {
      alert(err instanceof Error ? err.message : "Erreur inconnue");
    }
  };

  // ============ CONFIRMATION SUPPRESSION (générique tarif/période) ============
  const askDeleteTarif = (t: Tarif) => {
    setDeleteTarget({ type: "tarif", id: t.id, label: `le tarif "${t.vehicle_category}"` });
  };

  const askDeletePeriod = (p: TarifPeriod) => {
    setDeleteTarget({ type: "period", id: p.id, label: `la période "${p.name}"` });
  };

  const confirmDelete = async () => {
    if (!deleteTarget) return;
    if (deleteTarget.type === "tarif") {
      await performTarifDelete(deleteTarget.id);
    } else {
      await performPeriodDelete(deleteTarget.id);
    }
    setDeleteTarget(null);
  };

  const cancelDelete = () => setDeleteTarget(null);

  // ============ FILTRAGE + PAGINATION CHAUFFEURS ============
  const usedCategories = tarifs.map((t) => t.vehicle_category);
  const availableCategories = CATEGORIES.filter((c) => !usedCategories.includes(c));

  const filteredDrivers = useMemo(() => {
    return driversWithTarifs.filter((d) => {
      const matchesCategory = categoryFilter === "all" || d.vehicle_category === categoryFilter;
      const fullName = d.user ? `${d.user.first_name} ${d.user.last_name}`.toLowerCase() : "";
      const matchesName = fullName.includes(searchName.trim().toLowerCase());
      return matchesCategory && matchesName;
    });
  }, [driversWithTarifs, categoryFilter, searchName]);

  const totalPages = Math.max(1, Math.ceil(filteredDrivers.length / PAGE_SIZE));

  useEffect(() => {
    if (currentPage > totalPages) setCurrentPage(1);
  }, [totalPages, currentPage]);

  const paginatedDrivers = filteredDrivers.slice((currentPage - 1) * PAGE_SIZE, currentPage * PAGE_SIZE);

  // ============ FILTRAGE + PAGINATION PÉRIODES ============
  const filteredPeriods = useMemo(() => {
    return periods.filter((p) => {
      const matchesType = periodTypeFilter === "all" || p.period_type === periodTypeFilter;
      const matchesName = p.name.toLowerCase().includes(periodSearchName.trim().toLowerCase());
      return matchesType && matchesName;
    });
  }, [periods, periodTypeFilter, periodSearchName]);

  const totalPeriodPages = Math.max(1, Math.ceil(filteredPeriods.length / PAGE_SIZE));

  useEffect(() => {
    if (periodCurrentPage > totalPeriodPages) setPeriodCurrentPage(1);
  }, [totalPeriodPages, periodCurrentPage]);

  const paginatedPeriods = filteredPeriods.slice(
    (periodCurrentPage - 1) * PAGE_SIZE,
    periodCurrentPage * PAGE_SIZE
  );

  return (
    <div className="p-6">
      <h1 className="text-2xl font-bold mb-6">Gestion des tarifs</h1>

      {/* ===== ONGLETS ===== */}
      <div className="flex gap-2 mb-6 border-b">
        <button
          onClick={() => setActiveTab("tarifs")}
          className={`px-4 py-2 font-medium text-sm border-b-2 ${
            activeTab === "tarifs"
              ? "border-green-600 text-green-600"
              : "border-transparent text-gray-500 hover:text-gray-700"
          }`}
        >
          Tarifs par catégorie
        </button>
        <button
          onClick={() => setActiveTab("periods")}
          className={`px-4 py-2 font-medium text-sm border-b-2 ${
            activeTab === "periods"
              ? "border-green-600 text-green-600"
              : "border-transparent text-gray-500 hover:text-gray-700"
          }`}
        >
          Périodes de majoration
        </button>
      </div>

      {error && <p className="text-red-500 mb-4">{error}</p>}
      {loading && <p>Chargement...</p>}

      {!loading && (
        <>
          {/* ===================== ONGLET TARIFS ===================== */}
          {activeTab === "tarifs" && (
            <div>
              <div className="flex items-center justify-between mb-4">
                <h2 className="text-lg font-semibold">Tarifs par catégorie de véhicule</h2>
                <button
                  onClick={openCreateTarifForm}
                  disabled={availableCategories.length === 0}
                  className="bg-green-600 hover:bg-green-700 disabled:bg-gray-300 text-white px-4 py-2 rounded-lg"
                >
                  + Ajouter un tarif
                </button>
              </div>

              <div className="overflow-x-auto rounded-xl border mb-10">
                <table className="w-full text-sm">
                  <thead className="bg-gray-50 text-left">
                    <tr>
                      <th className="p-3">Catégorie</th>
                      <th className="p-3">Prix de base</th>
                      <th className="p-3">Prix / km</th>
                      <th className="p-3">Prix / min</th>
                  
                      <th className="p-3">Actions</th>
                    </tr>
                  </thead>
                  <tbody>
                    {tarifs.length === 0 ? (
                      <tr>
                        <td colSpan={7} className="p-6 text-center text-gray-400">
                          Aucun tarif configuré
                        </td>
                      </tr>
                    ) : (
                      tarifs.map((t) => (
                        <tr key={t.id} className="border-t">
                          <td className="p-3 font-semibold">{t.vehicle_category}</td>
                          <td className="p-3">{t.base_price.toFixed(2)} DT</td>
                          <td className="p-3">{t.price_km.toFixed(2)} DT</td>
                          <td className="p-3">{t.price_min.toFixed(2)} DT</td>
                          <td className="p-3 flex gap-2">
                            <button
                              onClick={() => openEditTarifForm(t)}
                              className="bg-blue-500 hover:bg-blue-600 text-white px-3 py-1 rounded-lg text-xs"
                            >
                              Modifier
                            </button>
                            <button
                              onClick={() => askDeleteTarif(t)}
                              className="bg-red-500 hover:bg-red-600 text-white px-3 py-1 rounded-lg text-xs"
                            >
                              Supprimer
                            </button>
                          </td>
                        </tr>
                      ))
                    )}
                  </tbody>
                </table>
              </div>

              {/* ===== CHAUFFEURS + TARIF APPLIQUÉ ===== */}
              <div className="flex items-center justify-between mb-4 flex-wrap gap-3">
                <h2 className="text-lg font-semibold">Chauffeurs et leur tarif appliqué</h2>
                <div className="flex gap-3 flex-wrap">
                  <input
                    type="text"
                    placeholder="Rechercher par nom..."
                    value={searchName}
                    onChange={(e) => {
                      setSearchName(e.target.value);
                      setCurrentPage(1);
                    }}
                    className="border rounded-lg px-3 py-2 text-sm w-56"
                  />
                  <select
                    value={categoryFilter}
                    onChange={(e) => {
                      setCategoryFilter(e.target.value);
                      setCurrentPage(1);
                    }}
                    className="border rounded-lg px-3 py-2 text-sm"
                  >
                    <option value="all">Toutes catégories</option>
                    {CATEGORIES.map((c) => (
                      <option key={c} value={c}>
                        {c}
                      </option>
                    ))}
                  </select>
                </div>
              </div>

              <div className="overflow-x-auto rounded-xl border">
                <table className="w-full text-sm">
                  <thead className="bg-gray-50 text-left">
                    <tr>
                      <th className="p-3">Chauffeur</th>
                      <th className="p-3">Téléphone</th>
                      <th className="p-3">Catégorie</th>
                      <th className="p-3">Prix base</th>
                      <th className="p-3">Prix/km</th>
                      <th className="p-3">Prix/min</th>
                    </tr>
                  </thead>
                  <tbody>
                    {paginatedDrivers.length === 0 ? (
                      <tr>
                        <td colSpan={6} className="p-6 text-center text-gray-400">
                          Aucun chauffeur trouvé
                        </td>
                      </tr>
                    ) : (
                      paginatedDrivers.map((d) => (
                        <tr key={d.driver_id} className="border-t">
                          <td className="p-3 font-medium">
                            {d.user ? `${d.user.first_name} ${d.user.last_name}` : "—"}
                          </td>
                          <td className="p-3">{d.user?.phone || "—"}</td>
                          <td className="p-3 font-semibold">{d.vehicle_category}</td>
                          {d.tarif ? (
                            <>
                              <td className="p-3">{d.tarif.base_price.toFixed(2)} DT</td>
                              <td className="p-3">{d.tarif.price_km.toFixed(2)} DT</td>
                              <td className="p-3">{d.tarif.price_min.toFixed(2)} DT</td>
                            </>
                          ) : (
                            <td colSpan={3} className="p-3 text-orange-500">
                              Aucun tarif configuré pour cette catégorie
                            </td>
                          )}
                        </tr>
                      ))
                    )}
                  </tbody>
                </table>
              </div>

              {filteredDrivers.length > PAGE_SIZE && (
                <div className="flex items-center justify-between mt-4">
                  <p className="text-sm text-gray-500">
                    {filteredDrivers.length} chauffeur(s) — page {currentPage} / {totalPages}
                  </p>
                  <div className="flex gap-2">
                    <button
                      onClick={() => setCurrentPage((p) => Math.max(1, p - 1))}
                      disabled={currentPage === 1}
                      className="px-3 py-1 rounded-lg border disabled:opacity-40 disabled:cursor-not-allowed"
                    >
                      Précédent
                    </button>
                    <button
                      onClick={() => setCurrentPage((p) => Math.min(totalPages, p + 1))}
                      disabled={currentPage === totalPages}
                      className="px-3 py-1 rounded-lg border disabled:opacity-40 disabled:cursor-not-allowed"
                    >
                      Suivant
                    </button>
                  </div>
                </div>
              )}
            </div>
          )}

          {/* ===================== ONGLET PÉRIODES ===================== */}
          {activeTab === "periods" && (
            <div>
              <div className="flex items-center justify-between mb-4 flex-wrap gap-3">
                <h2 className="text-lg font-semibold">Périodes de majoration </h2>
                <button
                  onClick={openCreatePeriodForm}
                  className="bg-green-600 hover:bg-green-700 text-white px-4 py-2 rounded-lg"
                >
                  + Ajouter une période
                </button>
              </div>

              {/* ===== FILTRES PÉRIODES ===== */}
              <div className="flex gap-3 flex-wrap mb-4">
                <input
                  type="text"
                  placeholder="Rechercher par nom..."
                  value={periodSearchName}
                  onChange={(e) => {
                    setPeriodSearchName(e.target.value);
                    setPeriodCurrentPage(1);
                  }}
                  className="border rounded-lg px-3 py-2 text-sm w-56"
                />
                <select
                  value={periodTypeFilter}
                  onChange={(e) => {
                    setPeriodTypeFilter(e.target.value as "all" | "hourly" | "weekend");
                    setPeriodCurrentPage(1);
                  }}
                  className="border rounded-lg px-3 py-2 text-sm"
                >
                  <option value="all">Tous les types</option>
                  <option value="hourly">Horaire</option>
                  <option value="weekend">Weekend</option>
                </select>
              </div>

              <div className="overflow-x-auto rounded-xl border">
                <table className="w-full text-sm">
                  <thead className="bg-gray-50 text-left">
                    <tr>
                      <th className="p-3">Nom</th>
                      <th className="p-3">Type</th>
                      <th className="p-3">Horaire</th>
                      <th className="p-3">Majoration</th>
                      {/* <th className="p-3">Statut</th> */}
                      <th className="p-3">Actions</th>
                    </tr>
                  </thead>
                  <tbody>
                    {paginatedPeriods.length === 0 ? (
                      <tr>
                        <td colSpan={6} className="p-6 text-center text-gray-400">
                          Aucune période trouvée
                        </td>
                      </tr>
                    ) : (
                      paginatedPeriods.map((p) => (
                        <tr key={p.id} className="border-t">
                          <td className="p-3 font-medium">{p.name}</td>
                          <td className="p-3">{p.period_type === "weekend" ? "Weekend" : "Horaire"}</td>
                          <td className="p-3">
                            {p.period_type === "hourly"
                              ? `${p.start_hour}h - ${p.end_hour}h`
                              : "Ven 20h → Dim 23h59"}
                          </td>
                          <td className="p-3">×{p.multiplier.toFixed(2)}</td>
                          {/* <td className="p-3">
                            <span
                              className={`px-2 py-1 rounded-full text-xs font-semibold ${
                                p.is_active ? "bg-green-100 text-green-700" : "bg-gray-100 text-gray-500"
                              }`}
                            >
                              {p.is_active ? "Actif" : "Inactif"}
                            </span>
                          </td> */}
                          <td className="p-3 flex gap-2">
                            <button
                              onClick={() => openEditPeriodForm(p)}
                              className="bg-blue-500 hover:bg-blue-600 text-white px-3 py-1 rounded-lg text-xs"
                            >
                              Modifier
                            </button>
                            <button
                              onClick={() => askDeletePeriod(p)}
                              className="bg-red-500 hover:bg-red-600 text-white px-3 py-1 rounded-lg text-xs"
                            >
                              Supprimer
                            </button>
                          </td>
                        </tr>
                      ))
                    )}
                  </tbody>
                </table>
              </div>

              {filteredPeriods.length > PAGE_SIZE && (
                <div className="flex items-center justify-between mt-4">
                  <p className="text-sm text-gray-500">
                    {filteredPeriods.length} période(s) — page {periodCurrentPage} / {totalPeriodPages}
                  </p>
                  <div className="flex gap-2">
                    <button
                      onClick={() => setPeriodCurrentPage((p) => Math.max(1, p - 1))}
                      disabled={periodCurrentPage === 1}
                      className="px-3 py-1 rounded-lg border disabled:opacity-40 disabled:cursor-not-allowed"
                    >
                      Précédent
                    </button>
                    <button
                      onClick={() => setPeriodCurrentPage((p) => Math.min(totalPeriodPages, p + 1))}
                      disabled={periodCurrentPage === totalPeriodPages}
                      className="px-3 py-1 rounded-lg border disabled:opacity-40 disabled:cursor-not-allowed"
                    >
                      Suivant
                    </button>
                  </div>
                </div>
              )}
            </div>
          )}
        </>
      )}

      {/* ===== MODAL FORMULAIRE TARIF ===== */}
      {showTarifForm && (
        <div className="fixed inset-0 bg-black/40 flex items-center justify-center z-50">
          <div className="bg-white rounded-xl p-6 w-full max-w-md">
            <h2 className="text-lg font-bold mb-4">{editingTarifId ? "Modifier le tarif" : "Nouveau tarif"}</h2>
            <form onSubmit={handleTarifSubmit} className="space-y-4">
              <div>
                <label className="block text-sm mb-1">Catégorie</label>
                <select
                  value={tarifForm.vehicle_category}
                  onChange={(e) => setTarifForm({ ...tarifForm, vehicle_category: e.target.value })}
                  disabled={!!editingTarifId}
                  className="border rounded-lg px-3 py-2 w-full"
                >
                  {(editingTarifId ? CATEGORIES : availableCategories).map((c) => (
                    <option key={c} value={c}>
                      {c}
                    </option>
                  ))}
                </select>
              </div>

              <div>
                <label className="block text-sm mb-1">Prix de base (DT)</label>
                <input
                  type="number"
                  step="0.01"
                  required
                  value={tarifForm.base_price}
                  onChange={(e) => setTarifForm({ ...tarifForm, base_price: e.target.value })}
                  className="border rounded-lg px-3 py-2 w-full"
                />
              </div>

              <div>
                <label className="block text-sm mb-1">Prix / km (DT)</label>
                <input
                  type="number"
                  step="0.01"
                  required
                  value={tarifForm.price_km}
                  onChange={(e) => setTarifForm({ ...tarifForm, price_km: e.target.value })}
                  className="border rounded-lg px-3 py-2 w-full"
                />
              </div>

              <div>
                <label className="block text-sm mb-1">Prix / min (DT)</label>
                <input
                  type="number"
                  step="0.01"
                  required
                  value={tarifForm.price_min}
                  onChange={(e) => setTarifForm({ ...tarifForm, price_min: e.target.value })}
                  className="border rounded-lg px-3 py-2 w-full"
                />
              </div>

         

              <div className="flex justify-end gap-3 pt-2">
                <button type="button" onClick={resetTarifForm} className="px-4 py-2 rounded-lg border">
                  Annuler
                </button>
                <button type="submit" className="px-4 py-2 rounded-lg bg-green-600 text-white hover:bg-green-700">
                  Enregistrer
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* ===== MODAL FORMULAIRE PÉRIODE ===== */}
      {showPeriodForm && (
        <div className="fixed inset-0 bg-black/40 flex items-center justify-center z-50">
          <div className="bg-white rounded-xl p-6 w-full max-w-md">
            <h2 className="text-lg font-bold mb-4">
              {editingPeriodId ? "Modifier la période" : "Nouvelle période"}
            </h2>
            <form onSubmit={handlePeriodSubmit} className="space-y-4">
              <div>
                <label className="block text-sm mb-1">Type de période</label>
                <select
                  value={periodForm.period_type}
                  onChange={(e) => handlePeriodTypeChange(e.target.value)}
                  disabled={!!editingPeriodId}
                  className="border rounded-lg px-3 py-2 w-full"
                >
                  <option value="hourly">Basée sur horaire </option>
                  <option value="weekend">Weekend </option>
                </select>
              </div>

              <div>
                <label className="block text-sm mb-1">Nom</label>
                <select
                  required
                  value={periodForm.name}
                  onChange={(e) => setPeriodForm({ ...periodForm, name: e.target.value })}
                  className="border rounded-lg px-3 py-2 w-full"
                >
                  <option value="">-- Choisir --</option>
                  {NAME_OPTIONS[periodForm.period_type].map((n) => (
                    <option key={n} value={n}>
                      {n}
                    </option>
                  ))}
                </select>
              </div>

              {periodForm.period_type === "hourly" && (
                <div className="flex gap-3">
                  <div className="flex-1">
                    <label className="block text-sm mb-1">Heure début</label>
                    <input
                      type="number"
                      min={0}
                      max={23}
                      required
                      value={periodForm.start_hour}
                      onChange={(e) => setPeriodForm({ ...periodForm, start_hour: e.target.value })}
                      className="border rounded-lg px-3 py-2 w-full"
                    />
                  </div>
                  <div className="flex-1">
                    <label className="block text-sm mb-1">Heure fin</label>
                    <input
                      type="number"
                      min={0}
                      max={23}
                      required
                      value={periodForm.end_hour}
                      onChange={(e) => setPeriodForm({ ...periodForm, end_hour: e.target.value })}
                      className="border rounded-lg px-3 py-2 w-full"
                    />
                  </div>
                </div>
              )}

              <div>
                <label className="block text-sm mb-1">Multiplicateur </label>
                <input
                  type="number"
                  step="0.01"
                  required
                  value={periodForm.multiplier}
                  onChange={(e) => setPeriodForm({ ...periodForm, multiplier: e.target.value })}
                  className="border rounded-lg px-3 py-2 w-full"
                />
              </div>

              <div className="flex justify-end gap-3 pt-2">
                <button type="button" onClick={resetPeriodForm} className="px-4 py-2 rounded-lg border">
                  Annuler
                </button>
                <button type="submit" className="px-4 py-2 rounded-lg bg-green-600 text-white hover:bg-green-700">
                  Enregistrer
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* ===== MODAL CONFIRMATION SUPPRESSION ===== */}
      {deleteTarget && (
        <div className="fixed inset-0 bg-black/40 flex items-center justify-center z-50">
          <div className="bg-white rounded-xl p-6 w-full max-w-sm">
            <h2 className="text-lg font-bold mb-2">Confirmer la suppression</h2>
            <p className="text-sm text-gray-600 mb-6">
              Voulez-vous vraiment supprimer {deleteTarget.label} ? Cette action est irréversible.
            </p>
            <div className="flex justify-end gap-3">
              <button onClick={cancelDelete} className="px-4 py-2 rounded-lg border">
                Annuler
              </button>
              <button
                onClick={confirmDelete}
                className="px-4 py-2 rounded-lg bg-red-600 text-white hover:bg-red-700"
              >
                Oui, supprimer
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}