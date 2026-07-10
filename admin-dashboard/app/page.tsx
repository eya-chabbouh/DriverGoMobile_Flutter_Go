"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import api from "@/services/api";

export default function LoginPage() {
  const router = useRouter();

  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState("");

  const login = async () => {
    try {
      const res = await api.post("/auth/login", {
        email,
        password,
      });
     console.log("Réponse complète:", res.data); 

      const user = res.data.user;
      const token = res.data.token;
console.log("Token extrait:", token); 

      //  save token
      localStorage.setItem("token", token);
      localStorage.setItem("user", JSON.stringify(user));

      //  check role admin
      if (user.role === "admin") {
        router.push("/admin");
      } else {
        setError("Accès refusé : vous n'êtes pas admin");
      }

    } catch (err: any) {
      setError("Email ou mot de passe incorrect");
    }
  };

  return (
    <div
      style={{
        height: "100vh",
        display: "flex",
        justifyContent: "center",
        alignItems: "center",
        background: "#f5f5f5",
      }}
    >
      <div
        style={{
          padding: 30,
          background: "white",
          borderRadius: 10,
          width: 350,
          boxShadow: "0 0 10px rgba(0,0,0,0.1)",
        }}
      >
        <h1 style={{ textAlign: "center" }}>🚕 Taxi Go Admin</h1>

        <input
          placeholder="Email"
          value={email}
          onChange={(e) => setEmail(e.target.value)}
          style={{ width: "100%", padding: 10, marginTop: 10 }}
        />

        <input
          placeholder="Mot de passe"
          type="password"
          value={password}
          onChange={(e) => setPassword(e.target.value)}
          style={{ width: "100%", padding: 10, marginTop: 10 }}
        />

        <button
          onClick={login}
          style={{
            width: "100%",
            padding: 10,
            marginTop: 15,
            background: "black",
            color: "white",
          }}
        >
          Se connecter
        </button>

        {error && (
          <p style={{ color: "red", marginTop: 10 }}>{error}</p>
        )}
      </div>
    </div>
  );
}