"use client";

import { useEffect, useMemo, useState } from "react";
import api from "@/services/api";
import { Button } from "@/components/ui/button";
import { Badge } from "@/components/ui/badge";
import {
  Card,
  CardContent,
  CardHeader,
  CardTitle,
} from "@/components/ui/card";
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from "@/components/ui/select";
import { Bell, Check, ChevronLeft, ChevronRight } from "lucide-react";

type Notification = {
  id: number;
  title: string;
  message: string;
  is_read: boolean;
  created_at?: string;
};

type ReadFilter = "all" | "unread" | "read";

const PAGE_SIZE = 5;

export default function NotificationsPage() {
  const [notifications, setNotifications] = useState<Notification[]>([]);
  const [filter, setFilter] = useState<ReadFilter>("all");
  const [page, setPage] = useState(1);
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    load();
  }, []);

  const load = async () => {
    setLoading(true);
    try {
      const res = await api.get("/admin/notifications");
      // Supporte soit un tableau brut, soit { data: [...] }
      const list = Array.isArray(res.data) ? res.data : res.data.data ?? [];
      setNotifications(list);
    } finally {
      setLoading(false);
    }
  };

  const markAsRead = async (id: number) => {
    await api.post(`/admin/notifications/${id}/read`);
    // Mise à jour locale immédiate, pas besoin de refaire l'appel complet
    setNotifications((prev) =>
      prev.map((n) => (n.id === id ? { ...n, is_read: true } : n))
    );
  };

  const handleFilterChange = (value: string | null) => {
    if (!value) return;
    setFilter(value as ReadFilter);
    setPage(1);
  };

  // Filtrage côté client
  const filtered = useMemo(() => {
    if (filter === "unread") return notifications.filter((n) => !n.is_read);
    if (filter === "read") return notifications.filter((n) => n.is_read);
    return notifications;
  }, [notifications, filter]);

  // Pagination côté client
  const totalPages = Math.max(1, Math.ceil(filtered.length / PAGE_SIZE));
  const currentPage = Math.min(page, totalPages);
  const paginated = filtered.slice(
    (currentPage - 1) * PAGE_SIZE,
    currentPage * PAGE_SIZE
  );

  return (
    <div className="max-w-3xl mx-auto p-6 space-y-6">
      <div className="flex items-center justify-between">
        <div className="flex items-center gap-2">
          <Bell className="h-6 w-6" />
          <h1 className="text-2xl font-semibold">Notifications</h1>
        </div>

        <Select value={filter} onValueChange={handleFilterChange}>
          <SelectTrigger className="w-[160px]">
            <SelectValue placeholder="Filtrer" />
          </SelectTrigger>
          <SelectContent>
            <SelectItem value="all">Toutes</SelectItem>
            <SelectItem value="unread">Non lues</SelectItem>
            <SelectItem value="read">Lues</SelectItem>
          </SelectContent>
        </Select>
      </div>

      <div className="space-y-3">
        {loading && (
          <p className="text-sm text-muted-foreground">Chargement...</p>
        )}

        {!loading && paginated.length === 0 && (
          <p className="text-sm text-muted-foreground">
            Aucune notification à afficher.
          </p>
        )}

        {paginated.map((n) => (
          <Card
            key={n.id}
            className={n.is_read ? "bg-muted/50" : "bg-background"}
          >
            <CardHeader className="flex flex-row items-center justify-between space-y-0">
              <CardTitle className="text-base font-medium flex items-center gap-2">
                {n.title}
                {!n.is_read && <Badge variant="default">Nouveau</Badge>}
              </CardTitle>

              {!n.is_read && (
                <Button
                  size="sm"
                  variant="outline"
                  onClick={() => markAsRead(n.id)}
                >
                  <Check className="h-4 w-4 mr-1" />
                  Marquer comme lu
                </Button>
              )}
            </CardHeader>
            <CardContent>
              <p className="text-sm text-muted-foreground">{n.message}</p>
            </CardContent>
          </Card>
        ))}
      </div>

      {totalPages > 1 && (
        <div className="flex items-center justify-center gap-1 pt-2">
          <Button
            variant="outline"
            size="icon"
            disabled={currentPage <= 1}
            onClick={() => setPage((p) => Math.max(1, p - 1))}
          >
            <ChevronLeft className="h-4 w-4" />
          </Button>

          {Array.from({ length: totalPages }, (_, i) => i + 1).map((p) => (
            <Button
              key={p}
              variant={p === currentPage ? "default" : "outline"}
              size="icon"
              onClick={() => setPage(p)}
            >
              {p}
            </Button>
          ))}

          <Button
            variant="outline"
            size="icon"
            disabled={currentPage >= totalPages}
            onClick={() => setPage((p) => Math.min(totalPages, p + 1))}
          >
            <ChevronRight className="h-4 w-4" />
          </Button>
        </div>
      )}
    </div>
  );
}