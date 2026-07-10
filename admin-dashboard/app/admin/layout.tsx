"use client";

import Sidebar from "@/components/Sidebar";
import Topbar from "@/components/Topbar";   
import { Toaster } from "@/components/ui/sonner";

export default function AdminLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <div style={{ display: "flex", height: "100vh" }}>
      <Sidebar />
       <div style={{ flex: 1, display: "flex", flexDirection: "column", overflow: "hidden" }}>
        <Topbar />
        <Toaster />

      <div style={{ flex: 1, background: "#f5f6fa" }}>
        {children}
      </div>
      </div>
    </div>
  );
}