import { DrawerAutoClose } from "./DrawerAutoClose";
import { SideLink } from "./SideLink";

export type SidebarLink = { href: string; label: React.ReactNode; exact?: boolean; title?: string };

/**
 * Signed-in section navigation (Tivio's #sidebar): in the flow from 1280px, below that a drawer from the
 * left behind the floating menu button. Both are an HTML popover, so Esc and an outside click close the
 * drawer without script; SideLink closes it after a click, DrawerAutoClose when the window grows past 1280px.
 */
export function Sidebar({ title, email, links }: { title: string; email?: string; links: SidebarLink[] }) {
  return (
    <>
      <aside id="sidebar" className="sidebar" popover="auto" aria-label="Sections">
        <div className="sidebar-inner">
          <div className="sidebar-head">
            <div>
              <p className="sidebar-kicker">{title}</p>
              {email && <p className="sidebar-email" title={email}>{email}</p>}
            </div>
            <button type="button" className="sidebar-close" popoverTarget="sidebar" popoverTargetAction="hide" aria-label="Close menu">
              <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" aria-hidden="true">
                <path d="M6 6l12 12M18 6L6 18" />
              </svg>
            </button>
          </div>
          <div className="sidebar-rule" />
          <div className="sidebar-scroll">
            <ul>
              {links.map((l) => (
                <li key={l.href}>
                  <SideLink href={l.href} exact={l.exact} title={l.title}>{l.label}</SideLink>
                </li>
              ))}
            </ul>
          </div>
        </div>
      </aside>
      <button type="button" className="menu-fab" popoverTarget="sidebar" aria-label="Open menu">
        <svg viewBox="0 0 20 20" fill="none" stroke="currentColor" strokeWidth="1.6" strokeLinecap="round" aria-hidden="true">
          <path d="M3.5 5.5h13M3.5 10h13M3.5 14.5h13" />
        </svg>
      </button>
      <DrawerAutoClose />
    </>
  );
}
