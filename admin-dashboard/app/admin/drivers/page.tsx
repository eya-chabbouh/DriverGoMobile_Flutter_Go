"use client";

import { useEffect, useState } from "react";
import api from "@/services/api";

import { Card } from "@/components/ui/card";
import { Button } from "@/components/ui/button";
import { Badge } from "@/components/ui/badge";
import { Skeleton } from "@/components/ui/skeleton";
import { Separator } from "@/components/ui/separator";
import {
  Dialog,
  DialogContent,
  DialogTitle,
} from "@/components/ui/dialog";
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";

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

  // "inscription" = nouveau compte chauffeur en attente
  // "modification" = chauffeur déjà actif qui a modifié son véhicule/profil
  request_type?: "inscription" | "modification";
  // id de la DriverApplication à valider/refuser (utile pour "modification")
  application_id?: number;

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

const PAGE_SIZE = 1;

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

  const accept = async (d: Driver) => {
    setActioningId(d.id);
    try {
      if (d.request_type === "modification" && d.application_id) {
        await api.post(`/admin/vehicules/${d.application_id}/validate`);
      } else {
        await api.post(`/admin/drivers/${d.id}/accept`);
      }
      await load();
    } finally {
      setActioningId(null);
    }
  };

  const reject = async (d: Driver) => {
    setActioningId(d.id);
    try {
      if (d.request_type === "modification" && d.application_id) {
        await api.post(`/admin/vehicules/${d.application_id}/reject`);
      } else {
        await api.post(`/admin/drivers/${d.id}/reject`);
      }
      await load();
    } finally {
      setActioningId(null);
    }
  };

  return (
    <div className="min-h-screen bg-muted/30">
      {/* Header */}
      <div className="sticky top-0 z-10 border-b bg-background/90 backdrop-blur">
        <div className="mx-auto max-w-6xl px-6 py-5">
          <h1 className="text-xl font-semibold tracking-tight">
            Chauffeurs en attente
          </h1>
          <p className="mt-1 text-sm text-muted-foreground">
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
              <Skeleton key={i} className="h-64 w-full rounded-2xl" />
            ))}
          </div>
        )}

        {/* Empty state */}
        {!loading && drivers.length === 0 && (
          <Card className="flex flex-col items-center justify-center rounded-2xl border-dashed py-20 text-center">
            <div className="mb-3 flex h-12 w-12 items-center justify-center rounded-full bg-emerald-50 text-emerald-600">
              ✓
            </div>
            <p className="text-sm font-medium">Aucun dossier en attente</p>
            <p className="mt-1 text-sm text-muted-foreground">Les nouvelles candidatures et modifications apparaîtront ici.</p>
          </Card>
        )}

        {/* Drivers list */}
        <div className="grid gap-5">
          {paginatedDrivers.map((d) => {
            const app = d.edges?.driver_application;
            const isBusy = actioningId === d.id;
            const isModification = d.request_type === "modification";

            return (
              <Card key={`${d.request_type ?? "inscription"}-${d.id}`} className="overflow-hidden rounded-2xl transition-shadow hover:shadow-md">
                <div className="flex flex-col gap-6 p-6 sm:flex-row">
                  {/* Identity */}
                  <div className="flex gap-4 sm:w-72 sm:shrink-0">
                    <Avatar className="h-16 w-16 shrink-0 border">
                      <AvatarImage src={getImage(d.photo) ?? undefined} alt={`${d.first_name} ${d.last_name}`} />
                      <AvatarFallback className="text-base font-medium">
                        {d.first_name?.[0]}
                        {d.last_name?.[0]}
                      </AvatarFallback>
                    </Avatar>

                    <div className="min-w-0">
                      <Badge
                        variant="outline"
                        className={
                          isModification
                            ? "mb-1 bg-blue-50 text-blue-700 border-blue-200"
                            : "mb-1 bg-purple-50 text-purple-700 border-purple-200"
                        }
                      >
                        {isModification ? "Modification profil" : "Nouvelle inscription"}
                      </Badge>

                      <h2 className="truncate text-base font-semibold">
                        {d.first_name} {d.last_name}
                      </h2>
                      <StatusBadge status={d.status} />

                      <dl className="mt-3 space-y-1 text-sm text-muted-foreground">
                        <div className="truncate">{d.email}</div>
                        <div>{d.phone}</div>
                        <div className="capitalize">{d.sexe}</div>
                      </dl>
                    </div>
                  </div>

                  {/* Details */}
                  <div className="flex-1 sm:border-l sm:pl-6">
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
                      <p className="mb-2 text-xs font-medium uppercase tracking-wide text-muted-foreground">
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
                              className="group relative aspect-square overflow-hidden rounded-lg border bg-muted/40"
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

                <Separator />

                {/* Actions */}
                <div className="flex justify-end gap-2 bg-muted/30 px-6 py-3">
                  <Button
                    variant="outline"
                    onClick={() => reject(d)}
                    disabled={isBusy}
                    className="text-red-600 hover:bg-red-50 hover:text-red-600"
                  >
                    Refuser
                  </Button>
                  <Button
                    onClick={() => accept(d)}
                    disabled={isBusy}
                    className="bg-emerald-600 text-white hover:bg-emerald-700"
                  >
                    {isBusy ? "Traitement…" : "Accepter"}
                  </Button>
                </div>
              </Card>
            );
          })}
        </div>

        {/* Pagination */}
        {!loading && drivers.length > PAGE_SIZE && (
          <div className="mt-6 flex items-center justify-between">
            <p className="text-sm text-muted-foreground">
              Page {page} sur {totalPages} · {drivers.length} dossiers au total
            </p>
            <div className="flex gap-2">
              <Button
                variant="outline"
                size="sm"
                onClick={() => setPage((p) => Math.max(1, p - 1))}
                disabled={page === 1}
              >
                ← Précédent
              </Button>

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
                    <span key={`gap-${i}`} className="px-1 text-sm text-muted-foreground/60">
                      …
                    </span>
                  ) : (
                    <Button
                      key={n}
                      size="sm"
                      variant={n === page ? "default" : "outline"}
                      onClick={() => setPage(n)}
                      className={`h-8 w-8 p-0 ${n === page ? "bg-emerald-600 hover:bg-emerald-700" : ""}`}
                    >
                      {n}
                    </Button>
                  )
                )}

              <Button
                variant="outline"
                size="sm"
                onClick={() => setPage((p) => Math.min(totalPages, p + 1))}
                disabled={page === totalPages}
              >
                Suivant →
              </Button>
            </div>
          </div>
        )}
      </div>

      {/* Image preview modal */}
      <Dialog open={!!preview} onOpenChange={(open) => !open && setPreview(null)}>
        <DialogContent className="max-w-2xl bg-transparent border-none shadow-none p-0">
          <DialogTitle className="sr-only">{preview?.label}</DialogTitle>
          {preview && (
            <div className="rounded-lg bg-background p-2">
              <img
                src={preview.src}
                alt={preview.label}
                className="max-h-[80vh] w-full rounded-lg object-contain"
              />
              <p className="mt-2 text-center text-sm text-muted-foreground">{preview.label}</p>
            </div>
          )}
        </DialogContent>
      </Dialog>
    </div>
  );
}

function Field({ label, value }: { label: string; value?: string | number }) {
  return (
    <div>
      <dt className="text-xs text-muted-foreground">{label}</dt>
      <dd className="text-sm font-medium">{value || "—"}</dd>
    </div>
  );
}

function StatusBadge({ status }: { status: string }) {
  const variants: Record<string, string> = {
    pending: "bg-amber-50 text-amber-700 border-amber-200",
    en_attente: "bg-amber-50 text-amber-700 border-amber-200",
    accepted: "bg-emerald-50 text-emerald-700 border-emerald-200",
    rejected: "bg-red-50 text-red-700 border-red-200",
  };

  return (
    <Badge
      variant="outline"
      className={`mt-1 font-medium ${variants[status] || "bg-slate-100 text-slate-600 border-slate-200"}`}
    >
      {status}
    </Badge>
  );
}