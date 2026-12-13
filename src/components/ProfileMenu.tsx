"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useRef } from "react";
import { logout } from "@/app/actions";

export type MenuLink = { href: string; label: string };

/**
 * The account menu at the right end of the nav pill (Tivio's .nav-profile + #account-menu). An HTML
 * popover, so opening, closing with Esc or an outside click and returning the focus work without script;
 * the effect adds the rest of Tivio's account-menu.js: aria-expanded follows the panel, opening focuses
 * the first entry, the arrow keys (and Home/End) move between the entries.
 */
export function ProfileMenu({ email, links }: { email: string; links: MenuLink[] }) {
  const path = usePathname() ?? "";
  const button = useRef<HTMLButtonElement>(null);
  const panel = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const p = panel.current;
    const b = button.current;
    if (!p || !b) return;
    const items = () => [...p.querySelectorAll<HTMLElement>("a[href], button:not([disabled])")];
    const before = (e: Event) => b.setAttribute("aria-expanded", (e as ToggleEvent).newState === "open" ? "true" : "false");
    const toggle = (e: Event) => {
      if ((e as ToggleEvent).newState !== "open") return;
      (p.querySelector<HTMLElement>('[aria-current="page"]') ?? items()[0])?.focus();
    };
    const keys = (e: KeyboardEvent) => {
      if (!["ArrowDown", "ArrowUp", "Home", "End"].includes(e.key)) return;
      const list = items();
      if (!list.length) return;
      const at = list.indexOf(document.activeElement as HTMLElement);
      const next =
        e.key === "Home" ? 0
        : e.key === "End" ? list.length - 1
        : e.key === "ArrowDown" ? (at < 0 ? 0 : (at + 1) % list.length)
        : at <= 0 ? list.length - 1 : at - 1;
      e.preventDefault();
      list[next].focus();
    };
    p.addEventListener("beforetoggle", before);
    p.addEventListener("toggle", toggle);
    p.addEventListener("keydown", keys);
    return () => {
      p.removeEventListener("beforetoggle", before);
      p.removeEventListener("toggle", toggle);
      p.removeEventListener("keydown", keys);
    };
  }, []);

  const close = () => {
    if (panel.current?.matches(":popover-open")) panel.current.hidePopover();
  };
  const initial = email.trim().charAt(0) || "?";

  return (
    <>
      <button ref={button} type="button" className="nav-profile" popoverTarget="account-menu" aria-controls="account-menu" aria-expanded="false" aria-label="Account menu" title={email}>
        <span className="avatar-initial avatar-xs" aria-hidden="true">{initial}</span>
        <span className="nav-profile-name">{email}</span>
        <svg className="nav-profile-chevron" viewBox="0 0 20 20" fill="none" stroke="currentColor" strokeWidth="1.75" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
          <path d="m5 7.5 5 5 5-5" />
        </svg>
      </button>
      <div ref={panel} id="account-menu" className="account-menu" popover="auto" aria-labelledby="account-menu-title">
        <div className="account-menu-head">
          <span className="avatar-initial avatar" aria-hidden="true">{initial}</span>
          <div>
            <p id="account-menu-title" className="account-menu-name" title={email}>{email}</p>
            <p className="account-menu-sub">Signed in</p>
          </div>
        </div>
        {links.length > 0 && (
          <>
            <div className="account-menu-rule" role="separator" />
            <ul>
              {links.map((l) => (
                <li key={l.href}>
                  <Link href={l.href} className="account-menu-item" onClick={close} aria-current={path === l.href ? "page" : undefined}>
                    <span className="account-menu-item-title">{l.label}</span>
                  </Link>
                </li>
              ))}
            </ul>
          </>
        )}
        <div className="account-menu-rule" role="separator" />
        <form action={logout}>
          <button type="submit" className="account-menu-item">
            <span className="account-menu-icon" aria-hidden="true">
              <svg viewBox="0 0 20 20" fill="none" stroke="currentColor" strokeWidth="1.6" strokeLinecap="round" strokeLinejoin="round">
                <path d="M8 16.25H4.75a1 1 0 0 1-1-1V4.75a1 1 0 0 1 1-1H8M12.5 13.5 16 10l-3.5-3.5M16 10H8" />
              </svg>
            </span>
            <span className="account-menu-item-title">Sign out</span>
          </button>
        </form>
      </div>
    </>
  );
}
