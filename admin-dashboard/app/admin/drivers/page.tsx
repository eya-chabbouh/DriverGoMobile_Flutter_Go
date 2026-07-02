"use client";

import { useEffect, useState } from "react";
import api from "@/services/api";

const BASE_URL = "http://localhost:3000";

const getImage = (path?: string) => {
  if (!path) return null;
  return `${BASE_URL}${path}`;
};
type DriverApplication = {
  region?: string;
  gouvernorat?: string;
  delegation?: string;
  marque_vehicule?: string;
  modele_vehicule?: string;
  annee_vehicule?: string | number;
  immatriculation?: string;
  photo_permis_recto?: string;
  photo_permis_verso?: string;
  carte_grise_recto?: string;
  carte_grise_verso?: string;
  photo_avant_vehicule?: string;
  photo_cote_vehicule?: string;
};

type Driver = {
  id: number;
  first_name: string;
  last_name: string;
  email: string;
  phone: string;
  sexe: string;
  status: string;
  photo?: string;

  edges?: {
    driver_application?: DriverApplication;
  };
};

const DOCUMENT_FIELDS: { key: keyof DriverApplication; label: string }[] =[
  { key: "photo_permis_recto", label: "Permis (recto)" },
  { key: "photo_permis_verso", label: "Permis (verso)" },
  { key: "carte_grise_recto", label: "Carte grise (recto)" },
  { key: "carte_grise_verso", label: "Carte grise (verso)" },
  { key: "photo_avant_vehicule", label: "Véhicule (avant)" },
  { key: "photo_cote_vehicule", label: "Véhicule (côté)" },
];

const PAGE_SIZE = 2;

export default function DriversPage() {
  const [drivers, setDrivers] = useState<Driver[]>([]);
  const [loading, setLoading] = useState(true);
  const [actioningId, setActioningId] = useState<number | null>(null);
  const [preview, setPreview] = useState<{ src: string; label: string } | null>(null);
  const [page, setPage] = useState(1);

  useEffect(() => {
    load();
  }, []);

  const load = async () => {
    setLoading(true);
    try {
      const res = await api.get("/admin/drivers/pending");
          console.log(res.data);

      setDrivers(res.data);
      setPage(1); // reset to first page whenever the list is reloaded
    } finally {
      setLoading(false);
    }
  };

  const totalPages = Math.max(1, Math.ceil(drivers.length / PAGE_SIZE));
  const paginatedDrivers = drivers.slice((page - 1) * PAGE_SIZE, page * PAGE_SIZE);

  // keep the current page valid if the list shrinks (e.g. after accept/reject)
  useEffect(() => {
    if (page > totalPages) setPage(totalPages);
  }, [totalPages, page]);

  const accept = async (id: number) => {
    setActioningId(id);
    try {
      await api.post(`/admin/drivers/${id}/accept`);
      await load();
    } finally {
      setActioningId(null);
    }
  };

  const reject = async (id: number) => {
    setActioningId(id);
    try {
      await api.post(`/admin/drivers/${id}/reject`);
      await load();
    } finally {
      setActioningId(null);
    }
  };

  return (
    <div className="min-h-screen bg-slate-50">
      {/* Header */}
      <div className="sticky top-0 z-10 border-b border-slate-200 bg-white/90 backdrop-blur">
        <div className="mx-auto max-w-6xl px-6 py-5">
          <h1 className="text-xl font-semibold tracking-tight text-slate-900">
            Chauffeurs en attente
          </h1>
          <p className="mt-1 text-sm text-slate-500">
            {loading
              ? "Chargement des dossiers…"
              : `${drivers.length} dossier${drivers.length > 1 ? "s" : ""} à examiner`}
          </p>
        </div>
      </div>

      <div className="mx-auto max-w-6xl px-6 py-8">
        {/* Loading state */}
        {loading && (
          <div className="grid gap-5">
            {[1, 2].map((i) => (
              <div key={i} className="h-64 animate-pulse rounded-2xl border border-slate-200 bg-white" />
            ))}
          </div>
        )}

        {/* Empty state */}
        {!loading && drivers.length === 0 && (
          <div className="flex flex-col items-center justify-center rounded-2xl border border-dashed border-slate-300 bg-white py-20 text-center">
            <div className="mb-3 flex h-12 w-12 items-center justify-center rounded-full bg-emerald-50 text-emerald-600">
              ✓
            </div>
            <p className="text-sm font-medium text-slate-700">Aucun dossier en attente</p>
            <p className="mt-1 text-sm text-slate-400">Les nouvelles candidatures apparaîtront ici.</p>
          </div>
        )}

        {/* Drivers list */}
        <div className="grid gap-5">
          {paginatedDrivers.map((d) => {
const app = d.edges?.driver_application;
            const isBusy = actioningId === d.id;

            return (
              <div
                key={d.id}
                className="overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-sm transition-shadow hover:shadow-md"
              >
                <div className="flex flex-col gap-6 p-6 sm:flex-row">
                  {/* Identity */}
                  <div className="flex gap-4 sm:w-72 sm:shrink-0">
                    {getImage(d.photo) ? (
                      <img
                        src={getImage(d.photo)!}
                        alt={`${d.first_name} ${d.last_name}`}
                        className="h-16 w-16 shrink-0 rounded-full border border-slate-200 object-cover"
                      />
                    ) : (
                      <div className="flex h-16 w-16 shrink-0 items-center justify-center rounded-full bg-slate-100 text-lg font-medium text-slate-500">
                        {d.first_name?.[0]}
                        {d.last_name?.[0]}
                      </div>
                    )}

                    <div className="min-w-0">
                      <h2 className="truncate text-base font-semibold text-slate-900">
                        {d.first_name} {d.last_name}
                      </h2>
                      <StatusBadge status={d.status} />

                      <dl className="mt-3 space-y-1 text-sm text-slate-500">
                        <div className="truncate">{d.email}</div>
                        <div>{d.phone}</div>
                        <div className="capitalize">{d.sexe}</div>
                      </dl>
                    </div>
                  </div>

                  {/* Details */}
                  <div className="flex-1 border-slate-100 sm:border-l sm:pl-6">
                    <div className="grid grid-cols-2 gap-x-6 gap-y-3 sm:grid-cols-3">
                      <Field label="Région" value={app?.region} />
                      <Field label="Gouvernorat" value={app?.gouvernorat} />
                      <Field label="Délégation" value={app?.delegation} />
                      <Field label="Marque" value={app?.marque_vehicule} />
                      <Field label="Modèle" value={app?.modele_vehicule} />
                      <Field label="Année" value={app?.annee_vehicule} />
                    </div>

                    {/* Documents */}
                    <div className="mt-5">
                      <p className="mb-2 text-xs font-medium uppercase tracking-wide text-slate-400">
                        Documents
                      </p>
                      <div className="grid grid-cols-3 gap-2 sm:grid-cols-6">
                        {DOCUMENT_FIELDS.map(({ key, label }) => {
                          const src = getImage(app?.[key] as string | undefined);
                          if (!src) return null;
                          return (
                            <button
                              key={key}
                              type="button"
                              onClick={() => setPreview({ src, label })}
                              className="group relative aspect-square overflow-hidden rounded-lg border border-slate-200 bg-slate-50"
                            >
                              <img
                                src={src}
                                alt={label}
                                className="h-full w-full object-cover transition-transform group-hover:scale-105"
                              />
                              <span className="absolute inset-x-0 bottom-0 truncate bg-black/50 px-1.5 py-1 text-[10px] leading-tight text-white opacity-0 transition-opacity group-hover:opacity-100">
                                {label}
                              </span>
                            </button>
                          );
                        })}
                      </div>
                    </div>
                  </div>
                </div>

                {/* Actions */}
                <div className="flex justify-end gap-2 border-t border-slate-100 bg-slate-50/60 px-6 py-3">
                  <button
                    onClick={() => reject(d.id)}
                    disabled={isBusy}
                    className="rounded-lg border border-slate-200 bg-white px-4 py-2 text-sm font-medium text-red-600 transition-colors hover:bg-red-50 disabled:cursor-not-allowed disabled:opacity-50"
                  >
                    Refuser
                  </button>
                  <button
                    onClick={() => accept(d.id)}
                    disabled={isBusy}
                    className="rounded-lg bg-emerald-600 px-4 py-2 text-sm font-medium text-white transition-colors hover:bg-emerald-700 disabled:cursor-not-allowed disabled:opacity-50"
                  >
                    {isBusy ? "Traitement…" : "Accepter"}
                  </button>
                </div>
              </div>
            );
          })}
        </div>

        {/* Pagination */}
        {!loading && drivers.length > PAGE_SIZE && (
          <div className="mt-6 flex items-center justify-between">
            <p className="text-sm text-slate-500">
              Page {page} sur {totalPages} · {drivers.length} dossiers au total
            </p>
            <div className="flex gap-2">
              <button
                onClick={() => setPage((p) => Math.max(1, p - 1))}
                disabled={page === 1}
                className="rounded-lg border border-slate-200 bg-white px-3 py-1.5 text-sm font-medium text-slate-600 transition-colors hover:bg-slate-50 disabled:cursor-not-allowed disabled:opacity-40"
              >
                ← Précédent
              </button>

              {Array.from({ length: totalPages }, (_, i) => i + 1)
                .filter(
                  (n) => n === 1 || n === totalPages || Math.abs(n - page) <= 1
                )
                .reduce<number[]>((acc, n) => {
                  if (acc.length && n - acc[acc.length - 1] > 1) acc.push(-1); // gap marker
                  acc.push(n);
                  return acc;
                }, [])
                .map((n, i) =>
                  n === -1 ? (
                    <span key={`gap-${i}`} className="px-1 text-sm text-slate-300">
                      …
                    </span>
                  ) : (
                    <button
                      key={n}
                      onClick={() => setPage(n)}
                      className={`h-8 w-8 rounded-lg text-sm font-medium transition-colors ${
                        n === page
                          ? "bg-emerald-600 text-white"
                          : "border border-slate-200 bg-white text-slate-600 hover:bg-slate-50"
                      }`}
                    >
                      {n}
                    </button>
                  )
                )}

              <button
                onClick={() => setPage((p) => Math.min(totalPages, p + 1))}
                disabled={page === totalPages}
                className="rounded-lg border border-slate-200 bg-white px-3 py-1.5 text-sm font-medium text-slate-600 transition-colors hover:bg-slate-50 disabled:cursor-not-allowed disabled:opacity-40"
              >
                Suivant →
              </button>
            </div>
          </div>
        )}
      </div>

      {/* Image preview modal */}
      {preview && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/70 p-6"
          onClick={() => setPreview(null)}
        >
          <div className="max-h-full max-w-2xl">
            <img
              src={preview.src}
              alt={preview.label}
              className="max-h-[80vh] w-full rounded-lg object-contain"
              onClick={(e) => e.stopPropagation()}
            />
            <p className="mt-2 text-center text-sm text-white">{preview.label}</p>
          </div>
        </div>
      )}
    </div>
  );
}

function Field({ label, value }: { label: string; value?: string | number }) {
  return (
    <div>
      <dt className="text-xs text-slate-400">{label}</dt>
      <dd className="text-sm font-medium text-slate-700">{value || "—"}</dd>
    </div>
  );
}

function StatusBadge({ status }: { status: string }) {
  const styles: Record<string, string> = {
    pending: "bg-amber-50 text-amber-700 border-amber-200",
    en_attente: "bg-amber-50 text-amber-700 border-amber-200",
    accepted: "bg-emerald-50 text-emerald-700 border-emerald-200",
    rejected: "bg-red-50 text-red-700 border-red-200",
  };

  return (
    <span
      className={`mt-1 inline-block rounded-full border px-2 py-0.5 text-xs font-medium ${
        styles[status] || "bg-slate-100 text-slate-600 border-slate-200"
      }`}
    >
      {status}
    </span>
  );
}