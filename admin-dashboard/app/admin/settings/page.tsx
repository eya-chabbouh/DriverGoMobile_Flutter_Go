"use client";

import { useEffect, useState } from "react";
import api from "@/services/api";

const API_URL = "http://localhost:3000";

export default function SettingsPage() {
  const [user, setUser] = useState<any>(null);
  const [file, setFile] = useState<File | null>(null);

  const [oldPassword, setOldPassword] = useState("");
  const [newPassword, setNewPassword] = useState("");

  const [loading, setLoading] = useState(false);

  useEffect(() => {
    const data = localStorage.getItem("user");
    if (data) setUser(JSON.parse(data));
  }, []);

  // =====================
  // SYNC USER (AUTO REFRESH)
  // =====================
  const refreshUser = (updatedUser: any) => {
    setUser(updatedUser);
    localStorage.setItem("user", JSON.stringify(updatedUser));
  };

  // =====================
  // UPDATE PROFILE
  // =====================
  const updateProfile = async () => {
    if (!user?.id) return;

    setLoading(true);

    try {
      const res = await api.patch(`/admin/profile/${user.id}`, {
        first_name: user.first_name,
        last_name: user.last_name,
        phone: user.phone,
      });

      refreshUser(res.data);

      alert("Profile updated ✅");
    } catch (err) {
      console.log(err);
      alert("Error updating profile ❌");
    } finally {
      setLoading(false);
    }
  };

  // =====================
  // UPLOAD PHOTO
  // =====================
  const uploadPhoto = async () => {
  if (!file || !user?.id) return;

  const formData = new FormData();
  formData.append("photo", file);

  try {
    const res = await api.post(
      `/admin/profile/${user.id}/photo`,
      formData
    );

    // update UI
    setUser(res.data);
    localStorage.setItem("user", JSON.stringify(res.data));

    setFile(null);

    alert("Photo updated ✅");
  } catch (err) {
    console.log("UPLOAD ERROR:", err);
    alert("Upload failed ❌");
  }
};

  // =====================
  // CHANGE PASSWORD
  // =====================
  const changePassword = async () => {
    if (!user?.id) return;

    try {
      await api.post(`/admin/profile/${user.id}/password`, {
        old_password: oldPassword,
        new_password: newPassword,
      });

      setOldPassword("");
      setNewPassword("");

      alert("Password changed ✅");

      // refresh user after password change
      const res = await api.get(`/admin/profile/${user.id}`);
      refreshUser(res.data);
    } catch (err) {
      console.log(err);
      alert("Error password ❌");
    }
  };

  // =====================
  // SAFE IMAGE URL
  // =====================
  const getImageUrl = (path?: string) => {
  if (!path) return "/default-avatar.png";

  if (path.startsWith("http")) return path;

  return `http://localhost:3000${path}`;
};

  if (!user) return <p>Loading...</p>;

  return (
    <div style={{ padding: 20 }}>
      <h2>⚙️ Settings</h2>

      {/* PROFILE */}
      <h3>Profile</h3>

      <input
        placeholder="First name"
        value={user.first_name || ""}
        onChange={(e) =>
          setUser({ ...user, first_name: e.target.value })
        }
        style={inputStyle}
      />

      <input
        placeholder="Last name"
        value={user.last_name || ""}
        onChange={(e) =>
          setUser({ ...user, last_name: e.target.value })
        }
        style={inputStyle}
      />

      <input
        placeholder="Phone"
        value={user.phone || ""}
        onChange={(e) =>
          setUser({ ...user, phone: e.target.value })
        }
        style={inputStyle}
      />

      <button onClick={updateProfile} style={btnStyle}>
        {loading ? "Saving..." : "Save profile"}
      </button>

      {/* PHOTO */}
      <h3 style={{ marginTop: 30 }}>Photo</h3>

      <img
        key={user.photo}
        src={`${getImageUrl(user.photo)}?v=${Date.now()}`}
        alt="profile"
        style={{
          width: 80,
          height: 80,
          borderRadius: "50%",
          marginBottom: 10,
          objectFit: "cover",
        }}
      />

      <input
        type="file"
        onChange={(e) => setFile(e.target.files?.[0] || null)}
      />

      <button onClick={uploadPhoto} style={btnStyle}>
        Upload photo
      </button>

      {/* PASSWORD */}
      <h3 style={{ marginTop: 30 }}>Password</h3>

      <input
        type="password"
        placeholder="Old password"
        value={oldPassword}
        onChange={(e) => setOldPassword(e.target.value)}
        style={inputStyle}
      />

      <input
        type="password"
        placeholder="New password"
        value={newPassword}
        onChange={(e) => setNewPassword(e.target.value)}
        style={inputStyle}
      />

      <button onClick={changePassword} style={btnStyle}>
        Change password
      </button>
    </div>
  );
}

// ================= STYLES =================
const inputStyle = {
  display: "block",
  marginBottom: 10,
  padding: 8,
  width: 300,
  borderRadius: 6,
  border: "1px solid #ccc",
};

const btnStyle = {
  padding: "8px 12px",
  background: "black",
  color: "white",
  border: "none",
  borderRadius: 6,
  cursor: "pointer",
  marginTop: 5,
};