import { BRAND_NAME } from "@/lib/brand";
import { NavPill } from "./NavPill";
import { Sidebar } from "./Sidebar";

/** The signed-in frame for non-admin pages: nav pill with the account menu, sidebar, and the page in <main>. */
export function TopBar({ isAdmin, email, children }: { isAdmin: boolean; email: string; children: React.ReactNode }) {
  return (
    <>
      <NavPill home="/" menu={{ email, links: isAdmin ? [{ href: "/admin", label: "Admin" }] : [] }} />
      <div className="workspace">
        <Sidebar
          title={BRAND_NAME}
          email={email}
          links={[
            { href: "/", label: "Home", exact: true },
            { href: "/account", label: "Players" },
          ]}
        />
        <main id="main" className="content">
          <div className="content-inner">{children}</div>
        </main>
      </div>
    </>
  );
}
