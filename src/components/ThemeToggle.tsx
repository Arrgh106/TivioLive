/**
 * Light/dark switch in the nav pill. The inline theme script (lib/theme-script.ts) handles clicks on
 * every [data-theme-toggle] and stores the choice; CSS shows the moon in the light theme and the sun in
 * the dark one (as Tivio), so no state here.
 */
export function ThemeToggle() {
  return (
    <button type="button" className="nav-icon" data-theme-toggle aria-label="Switch theme" title="Switch theme">
      <svg data-icon="moon" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
        <path d="M20.5 14.1A8.5 8.5 0 0 1 9.9 3.5a8.5 8.5 0 1 0 10.6 10.6Z" />
      </svg>
      <svg data-icon="sun" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" aria-hidden="true">
        <circle cx="12" cy="12" r="4" />
        <path d="M12 2.5v2M12 19.5v2M2.5 12h2M19.5 12h2M5.3 5.3l1.4 1.4M17.3 17.3l1.4 1.4M5.3 18.7l1.4-1.4M17.3 6.7l1.4-1.4" />
      </svg>
    </button>
  );
}
