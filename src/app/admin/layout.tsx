import { requireAdmin } from "@/lib/auth";
import { db } from "@/lib/db";
import { NavPill } from "@/components/NavPill";
import { Sidebar } from "@/components/Sidebar";
import { BRAND_NAME } from "@/lib/brand";
import { LoaderCircle } from "lucide-react";
import { guideStatus } from "@/lib/epg/refresh";

export default async function AdminLayout({ children }: { children: React.ReactNode }) {
  const session = await requireAdmin();
  const alertCount = await db.alert.count({ where: { resolvedAt: null } });
  const refreshing = guideStatus().running;
  const email = session.user.email ?? session.user.name ?? "";

  return (
    <>
      <NavPill home="/admin" tag="Admin" menu={{ email, links: [{ href: "/", label: "Exit admin" }] }} />
      <div className="workspace">
        <Sidebar
          title={BRAND_NAME}
          email={email}
          links={[
            { href: "/admin", label: "Home", exact: true },
            { href: "/admin/users", label: "People" },
            { href: "/admin/sources", label: "Playlists" },
            {
              href: "/admin/guides",
              title: refreshing ? "Guide refresh running" : undefined,
              label: <>EPG{refreshing && <LoaderCircle size={14} className="spin nav-busy" aria-label="refreshing" />}</>,
            },
            {
              href: "/admin/alerts",
              title: alertCount ? `${alertCount} open alert${alertCount === 1 ? "" : "s"}` : undefined,
              label: <>Alerts{alertCount > 0 && <span className="alert-dot" aria-label={`${alertCount} open`} />}</>,
            },
            { href: "/admin/help", label: "How to" },
            { href: "/admin/settings", label: "Settings" },
          ]}
        />
        <main id="main" className="content">
          <div className="content-inner">{children}</div>
        </main>
      </div>
    </>
  );
}
