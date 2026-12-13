"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";

/** Sidebar link that marks itself as the current page and closes the drawer (below 1280px) once clicked. */
export function SideLink({ href, exact, title, children }: { href: string; exact?: boolean; title?: string; children: React.ReactNode }) {
  const path = usePathname() ?? "";
  const active = exact ? path === href : path === href || path.startsWith(`${href}/`);
  return (
    <Link
      href={href}
      title={title}
      className={active ? "side-link side-link-active" : "side-link"}
      aria-current={active ? "page" : undefined}
      onClick={() => {
        const drawer = document.getElementById("sidebar");
        if (drawer?.matches(":popover-open")) drawer.hidePopover();
      }}
    >
      {children}
    </Link>
  );
}
