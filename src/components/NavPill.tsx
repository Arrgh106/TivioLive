import Link from "next/link";
import { Brand } from "./Brand";
import { ProfileMenu, type MenuLink } from "./ProfileMenu";
import { ThemeToggle } from "./ThemeToggle";

/**
 * The floating dark navigation pill at the top of every page (Tivio's .nav-header / .nav-pill):
 * wordmark linking home, an optional tag ("Admin"), the theme toggle and, signed in, the account menu.
 */
export function NavPill({ home, tag, menu }: { home: string; tag?: string; menu?: { email: string; links: MenuLink[] } }) {
  return (
    <header className="nav-header">
      <nav aria-label="Main" className="nav-pill">
        <Link href={home} className="nav-wordmark">
          <Brand height={28} />
          {tag && <span className="nav-tag">{tag}</span>}
        </Link>
        <ThemeToggle />
        {menu && <ProfileMenu email={menu.email} links={menu.links} />}
      </nav>
    </header>
  );
}
