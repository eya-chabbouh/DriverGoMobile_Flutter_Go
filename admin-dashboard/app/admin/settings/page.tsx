"use client";

import { useEffect, useRef, useState } from "react";
import api from "@/services/api";
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card";
import { Input } from "@/components/ui/input";
import { Label } from "@/components/ui/label";
import { Button } from "@/components/ui/button";
import { Avatar, AvatarImage, AvatarFallback } from "@/components/ui/avatar";
import { Separator } from "@/components/ui/separator";
import { Camera, Loader2, User, Lock, Save } from "lucide-react";
import { toast } from "sonner";

const BASE_URL = "http://localhost:3000";
const getImage = (path?: string) => {
  if (!path) return undefined;
  return path.startsWith("http") ? path : `${BASE_URL}${path}`;
};

type Profile = {
  id: number;
  first_name: string;
  last_name: string;
  email: string;
  phone: string;
  photo?: string;
};

export default function ProfileSettingsPage() {
  const fileInputRef = useRef<HTMLInputElement>(null);

  const [userId, setUserId] = useState<number | null>(null);
  const [profile, setProfile] = useState<Profile | null>(null);
  const [loading, setLoading] = useState(true);

  const [form, setForm] = useState({ first_name: "", last_name: "", phone: "" });
  const [savingProfile, setSavingProfile] = useState(false);
  const [uploadingPhoto, setUploadingPhoto] = useState(false);

  const [passwordForm, setPasswordForm] = useState({
    old_password: "",
    new_password: "",
    confirm_password: "",
  });
  const [changingPassword, setChangingPassword] = useState(false);

  useEffect(() => {
    const stored = localStorage.getItem("user");
    if (stored) {
      const parsed = JSON.parse(stored);
      setUserId(parsed.id);
    }
  }, []);

  useEffect(() => {
    if (userId) loadProfile(userId);
  }, [userId]);

  const loadProfile = async (id: number) => {
    setLoading(true);
    try {
      const res = await api.get(`/admin/profile/${id}`);
      setProfile(res.data);
      setForm({
        first_name: res.data.first_name ?? "",
        last_name: res.data.last_name ?? "",
        phone: res.data.phone ?? "",
      });
    } catch (err) {
      console.log(err);
      toast.error("Impossible de charger le profil");
    } finally {
      setLoading(false);
    }
  };

  const handleSaveProfile = async () => {
    if (!userId) return;
    setSavingProfile(true);
    try {
      const res = await api.patch(`/admin/profile/${userId}`, form);
      setProfile(res.data);

      // 🔁 sync localStorage so Topbar/Sidebar reflect the change
      const stored = localStorage.getItem("user");
      if (stored) {
        const parsed = JSON.parse(stored);
        localStorage.setItem(
          "user",
          JSON.stringify({ ...parsed, ...res.data })
        );
      }

      toast.success("Profil mis à jour avec succès");
    } catch (err) {
      console.log(err);
      toast.error("Échec de la mise à jour du profil");
    } finally {
      setSavingProfile(false);
    }
  };

  const handlePhotoClick = () => fileInputRef.current?.click();

  const handlePhotoChange = async (e: React.ChangeEvent<HTMLInputElement>) => {
    if (!userId) return;
    const file = e.target.files?.[0];
    if (!file) return;

    const formData = new FormData();
    formData.append("photo", file);

    setUploadingPhoto(true);
    try {
      const res = await api.post(`/admin/profile/${userId}/photo`, formData, {
        headers: { "Content-Type": "multipart/form-data" },
      });
      setProfile(res.data);

      const stored = localStorage.getItem("user");
      if (stored) {
        const parsed = JSON.parse(stored);
        localStorage.setItem(
          "user",
          JSON.stringify({ ...parsed, photo: res.data.photo })
        );
      }

      toast.success("Photo mise à jour");
    } catch (err) {
      console.log(err);
      toast.error("Échec de l'envoi de la photo");
    } finally {
      setUploadingPhoto(false);
    }
  };

  const handleChangePassword = async () => {
    if (!userId) return;

    if (passwordForm.new_password !== passwordForm.confirm_password) {
      toast.error("Les mots de passe ne correspondent pas");
      return;
    }
    if (passwordForm.new_password.length < 6) {
      toast.error("Le mot de passe doit contenir au moins 6 caractères");
      return;
    }

    setChangingPassword(true);
    try {
      await api.post(`/admin/profile/${userId}/password`, {
        old_password: passwordForm.old_password,
        new_password: passwordForm.new_password,
      });
      toast.success("Mot de passe modifié avec succès");
      setPasswordForm({ old_password: "", new_password: "", confirm_password: "" });
    } catch (err: any) {
      console.log(err);
      toast.error(
        err?.response?.data?.error === "wrong password"
          ? "Ancien mot de passe incorrect"
          : "Échec du changement de mot de passe"
      );
    } finally {
      setChangingPassword(false);
    }
  };

  const initials = `${form.first_name?.[0] ?? ""}${form.last_name?.[0] ?? ""}`.toUpperCase();

  if (loading) {
    return (
      <div className="flex h-[60vh] items-center justify-center">
        <Loader2 className="h-6 w-6 animate-spin text-slate-400" />
      </div>
    );
  }

  return (
    <div className="mx-auto max-w-3xl space-y-6 p-6">
      <div>
        <h1 className="text-2xl font-bold tracking-tight text-slate-900">
          Paramètres du profil
        </h1>
        <p className="mt-1 text-sm text-slate-500">
          Gérez vos informations personnelles et votre sécurité
        </p>
      </div>

      {/* PROFILE CARD */}
      <Card>
        <CardHeader>
          <CardTitle className="flex items-center gap-2 text-base">
            <User className="h-4 w-4" /> Informations personnelles
          </CardTitle>
          <CardDescription>
            Ces informations seront visibles par les autres administrateurs
          </CardDescription>
        </CardHeader>

        <CardContent className="space-y-6">
          {/* AVATAR */}
          <div className="flex items-center gap-5">
            <div className="relative">
              <Avatar className="h-20 w-20 border-2 border-slate-100">
                <AvatarImage src={getImage(profile?.photo)} alt="profile" />
                <AvatarFallback className="text-lg">{initials || "A"}</AvatarFallback>
              </Avatar>
              <button
                onClick={handlePhotoClick}
                disabled={uploadingPhoto}
                className="absolute -bottom-1 -right-1 flex h-7 w-7 items-center justify-center rounded-full border-2 border-white bg-slate-900 text-white shadow-sm hover:bg-slate-700"
              >
                {uploadingPhoto ? (
                  <Loader2 className="h-3.5 w-3.5 animate-spin" />
                ) : (
                  <Camera className="h-3.5 w-3.5" />
                )}
              </button>
              <input
                ref={fileInputRef}
                type="file"
                accept="image/*"
                onChange={handlePhotoChange}
                className="hidden"
              />
            </div>
            <div>
              <p className="text-sm font-medium text-slate-900">
                {form.first_name} {form.last_name}
              </p>
              <p className="text-sm text-slate-500">{profile?.email}</p>
              <p className="mt-1 text-xs text-slate-400">
                JPG ou PNG. Cliquez sur l'icône pour changer.
              </p>
            </div>
          </div>

          <Separator />

          {/* FORM FIELDS */}
          <div className="grid gap-4 sm:grid-cols-2">
            <div className="space-y-1.5">
              <Label htmlFor="first_name">Prénom</Label>
              <Input
                id="first_name"
                value={form.first_name}
                onChange={(e) => setForm({ ...form, first_name: e.target.value })}
              />
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="last_name">Nom</Label>
              <Input
                id="last_name"
                value={form.last_name}
                onChange={(e) => setForm({ ...form, last_name: e.target.value })}
              />
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="email">Email</Label>
              <Input id="email" value={profile?.email ?? ""} disabled />
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="phone">Téléphone</Label>
              <Input
                id="phone"
                value={form.phone}
                onChange={(e) => setForm({ ...form, phone: e.target.value })}
              />
            </div>
          </div>

          <div className="flex justify-end">
            <Button onClick={handleSaveProfile} disabled={savingProfile}>
              {savingProfile ? (
                <Loader2 className="mr-2 h-4 w-4 animate-spin" />
              ) : (
                <Save className="mr-2 h-4 w-4" />
              )}
              Enregistrer
            </Button>
          </div>
        </CardContent>
      </Card>

      {/* PASSWORD CARD */}
      <Card>
        <CardHeader>
          <CardTitle className="flex items-center gap-2 text-base">
            <Lock className="h-4 w-4" /> Sécurité
          </CardTitle>
          <CardDescription>
            Modifiez votre mot de passe pour sécuriser votre compte
          </CardDescription>
        </CardHeader>

        <CardContent className="space-y-4">
          <div className="space-y-1.5">
            <Label htmlFor="old_password">Ancien mot de passe</Label>
            <Input
              id="old_password"
              type="password"
              value={passwordForm.old_password}
              onChange={(e) =>
                setPasswordForm({ ...passwordForm, old_password: e.target.value })
              }
            />
          </div>

          <div className="grid gap-4 sm:grid-cols-2">
            <div className="space-y-1.5">
              <Label htmlFor="new_password">Nouveau mot de passe</Label>
              <Input
                id="new_password"
                type="password"
                value={passwordForm.new_password}
                onChange={(e) =>
                  setPasswordForm({ ...passwordForm, new_password: e.target.value })
                }
              />
            </div>
            <div className="space-y-1.5">
              <Label htmlFor="confirm_password">Confirmer le mot de passe</Label>
              <Input
                id="confirm_password"
                type="password"
                value={passwordForm.confirm_password}
                onChange={(e) =>
                  setPasswordForm({ ...passwordForm, confirm_password: e.target.value })
                }
              />
            </div>
          </div>

          <div className="flex justify-end">
            <Button
              variant="outline"
              onClick={handleChangePassword}
              disabled={changingPassword || !passwordForm.old_password || !passwordForm.new_password}
            >
              {changingPassword && <Loader2 className="mr-2 h-4 w-4 animate-spin" />}
              Changer le mot de passe
            </Button>
          </div>
        </CardContent>
      </Card>
    </div>
  );
}