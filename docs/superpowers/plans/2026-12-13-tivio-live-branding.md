# Tivio Live Branding Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rebrand the TV Tender fork as "Tivio Live" with Tivio's complete visual language and navigation pattern.

**Architecture:** Rewrite `src/app/globals.css` with Tivio's tokens (light + dark, `data-theme` override), self-host Inter, replace the brand mark, and replace the top bar with Tivio's fixed nav pill + sidebar/drawer built on the native Popover API. Name strings go through one module (`src/lib/brand.ts`). Tests are the repo's Playwright e2e suite (`e2e/checks.mjs`), extended with theme/viewport options for screenshots.

**Tech Stack:** Next.js 15 (App Router, React 19), plain CSS, lucide-react, Playwright e2e (`e2e/`).

**Spec:** `docs/superpowers/specs/2026-12-13-tivio-live-branding-design.md` (read it first). Reference product: `C:/Users/Eckhardt/Documents/Tivio/services/tivio` (`tailwind.css`, `templates/base.html`, `src/web/layout.rs`, `assets/`).

## Global Constraints

- Product name `Tivio Live`; slug `tivio-live`; wordmark lowercase "tivio live".
- UI language stays English.
- Do NOT rename: DB name/role `tvtender`, `TVTENDER_*` env vars, `install/`, compose project, `/usr/local/lib/tvtender-aio`, image `ghcr.io/arrgh106/tiviotvtender-aio`, `package.json` name, Unraid container `<Name>tvtender</Name>`.
- Attribution kept: About shows "Based on TV Tender (AGPL-3.0)" → https://github.com/tvtender/tvtender and "Source" → https://github.com/Arrgh106/TivioTvTender.
- Tivio tokens verbatim from `Tivio/services/tivio/tailwind.css` lines 33-125 (light `@theme`, dark blocks); accent `#8b7cff`; nav pill `rgb(25 25 25 / .94)`, text `#f6f7f9`, border `rgb(255 255 255 / .12)`, blur 18px; radii field/card 0.75rem, tile 0.625rem, pill 9999px.
- Theme: `data-theme="light|dark"` on `<html>` wins, else `prefers-color-scheme`; localStorage key `tivio-theme` (same as Tivio, so a choice can be shared later on one host).
- Font: Inter variable (`InterVariable.woff2` + `Inter-OFL.txt` copied from Tivio), features `"cv11", "ss03"`; root font size 14px.
- No old Fluent values left in `globals.css`: `#479ef5`, `#115ea3`, `#0f6cbd`, `#0c3b5e`, `#62abf5`, `Segoe UI`.
- Nothing TV apps receive changes except XMLTV `generator-info-name="tivio-live"`.

## Review Focus

- A long admin email or person name in the pill/profile menu on a 390px phone: must truncate, no sideways scroll (the e2e phone `overflow()` check covers each `shot`). → Task 4 step "phone overflow".
- Theme flash: a stored "dark" choice must apply before first paint (attribute present at `domcontentloaded`). → Task 3 test `theme stored choice applies before paint`.
- Fixed pill covering content: first heading of each page and `Menu`/`RowDisclosure` popovers must not sit under the pill. → Task 4 test `content starts below the pill`.
- Light theme contrast of message bars, badges, status dots, switches, disabled buttons. → Task 5 screenshots in both themes, reviewed against Tivio.
- Signing out and leaving admin must stay reachable on every width (they move into the profile menu). → Task 4 test `sign out via profile menu` (desktop and phone runs).

---

### Task 1: Brand module, wordmark, icons, font files

**Files:**
- Create: `src/lib/brand.ts`, `src/app/fonts/InterVariable.woff2`, `src/app/fonts/Inter-OFL.txt`, `src/app/apple-icon.png`, `brand/tivio-live-icon.svg`, `brand/tivio-live-icon.png`, `brand/tivio-live-wordmark.svg`, `brand/tivio-live-logo-dark.svg`, `brand/tivio-live-logo-light.svg`
- Modify: `src/components/Brand.tsx`, `src/app/icon.svg`, `src/app/layout.tsx`
- Test: `e2e/checks.mjs`

**Interfaces:**
- Produces: `export const BRAND_NAME = "Tivio Live"`, `export const BRAND_SLUG = "tivio-live"`, `export const UPSTREAM_URL = "https://github.com/tvtender/tvtender"`, `export const SOURCE_URL = "https://github.com/Arrgh106/TivioTvTender"` in `src/lib/brand.ts`.
- Produces: `<Brand height?: number />` (default 22) rendering the inline "tivio live" wordmark, `aria-label="Tivio Live"`, colour `currentColor`, violet dot `#8B7CFF` on tivio's second i only, "live" at reduced opacity (start 0.55, raise if faint on light bg).
- Produces: `inter` font object from `next/font/local` (`src/app/fonts/InterVariable.woff2`, weight "100 900", `variable: "--font-inter"`) applied on `<html className>` in `src/app/layout.tsx`.

- [ ] **Step 1: Write the failing e2e checks** in the first steps after setup/sign-in: `document.title` contains `"Tivio Live"`; the header brand element has `aria-label="Tivio Live"`; `getComputedStyle(document.body).fontFamily` contains `Inter` (next/font may hash the family name: assert the `--font-inter` family is used, e.g. match `/Inter/`).
- [ ] **Step 2: Run** `cd e2e && npm test` → the new steps FAIL (title "TV Tender", Segoe font).
- [ ] **Step 3: Implement.** Copy icon and font files from `Tivio/services/tivio/assets/` (`tivio-icon.svg` → `src/app/icon.svg` and `brand/tivio-live-icon.svg`; `tivio-icon.png` → `src/app/apple-icon.png` and `brand/tivio-live-icon.png`). Draw "live" in the wordmark's stroke grammar (stroke-width 4, round caps/joins, x-height 11→24, ascender from y≈4 like "t"/"i"; "l" as a straight stem, "i" with a filled dot r 2.25, "v" like tivio's v, "e" as a round stroked bowl with a crossbar), one word space after "tivio"; widen the viewBox. Save the combined wordmark to `brand/tivio-live-wordmark.svg` and logo variants (dark: strokes `#f6f7f9`; light: `#090a0e`). `layout.tsx`: `title: { default: BRAND_NAME, template: "%s · " + BRAND_NAME }`, description "IPTV subscriptions for the household's TVs, part of Tivio".
- [ ] **Step 4: Run** `npm run typecheck` and `cd e2e && npm test` → PASS.
- [ ] **Step 5: Commit** `feat(brand): Tivio Live name module, wordmark, icon and Inter`.

### Task 2: Name changes, identifiers, About attribution

**Files:**
- Modify: `src/app/setup/page.tsx`, `src/app/admin/page.tsx`, `src/app/admin/settings/page.tsx`, `src/app/admin/settings/network/page.tsx`, `src/components/NetworkSwitch.tsx`, `src/lib/network.ts`, `src/lib/streams.ts`, `src/lib/updates.ts`, `src/lib/version.ts`, `src/app/xmltv.php/route.ts`, `src/lib/epg/serve.ts`, `src/lib/epg/xmltv.ts`, `src/lib/iptv-org.ts`
- Test: `e2e/checks.mjs` (lines ~1093-1114 and the xmltv step)

**Interfaces:**
- Consumes: `BRAND_NAME`, `BRAND_SLUG`, `UPSTREAM_URL`, `SOURCE_URL` from Task 1.

- [ ] **Step 1: Update/add failing e2e assertions:** version row matches `/Tivio Live \d+\.\d+\.\d+ \(development build\)/`; About contains a link with text "TV Tender" and href `UPSTREAM_URL` and a "Source" link with href `SOURCE_URL`; the update notice for the fake 9.9.0 release contains `"TV Tender 9.9.0"` and `"Tivio Live"` (replace the two `"TV Tender 9.9.0 is available"` checks); the xmltv response contains `generator-info-name="tivio-live"`; setup page heading contains "Welcome to Tivio Live".
- [ ] **Step 2: Run** e2e → these FAIL.
- [ ] **Step 3: Implement.** Replace user-visible "TV Tender" with `BRAND_NAME` in the listed files. Update notice copy: "TV Tender {v} is out. Tivio Live picks it up with the next update of this server." (admin home banner + settings status). UA strings: `Tivio-Live/<version>` (`updates.ts`), `Mozilla/5.0 (compatible; tivio-live)` (`epg/xmltv.ts`, `iptv-org.ts`). XMLTV `generator-info-name={BRAND_SLUG}`. The update check keeps querying upstream releases (`UPSTREAM_URL` API) — behaviour unchanged.
- [ ] **Step 4: Grep check** `grep -rn "TV Tender" src --include=*.tsx --include=*.ts | grep -v "^\s*//"` → only the About attribution and update-notice strings remain. Run typecheck + e2e → PASS.
- [ ] **Step 5: Commit** `feat(brand): Tivio Live in UI texts, identifiers and About`.

### Task 3: globals.css in Tivio's design, light/dark, theme script

**Files:**
- Modify: `src/app/globals.css` (rewrite), `src/app/layout.tsx` (theme script, `<meta name="color-scheme" content="light dark">`, `suppressHydrationWarning` on `<html>`)
- Create: `src/lib/theme-script.ts` (exports `THEME_SCRIPT: string`, port of Tivio's `THEME_SCRIPT` from `src/web/layout.rs:371-386` incl. the `[data-theme-toggle]` click handler)
- Test: `e2e/checks.mjs`, `e2e/run.mjs` (or wherever the browser context is created) for `E2E_THEME`

**Interfaces:**
- Produces: CSS custom properties `--bg --fg --panel --raised --line --line-soft --muted --quiet --soft --card --surface --hover --field --field-border --nav --nav-fg --nav-border --accent --danger --danger-bg --error-fg --error-bg --warning --warning-bg --ok --ok-bg --ok-fg --ok-dot --radius-field --radius-tile --radius-card --radius-pill --shadow-nav --shadow-action` (values per Global Constraints / Tivio). Any element with `data-theme-toggle` toggles the theme.
- Produces: e2e env `E2E_THEME=light|dark` → before each navigation `localStorage.setItem("tivio-theme", value)` (via `context.addInitScript`).

- [ ] **Step 1: Write failing e2e steps:** `theme follows data-theme`: set `data-theme="light"` → `getComputedStyle(body).backgroundColor === "rgb(251, 251, 253)"`; `"dark"` → `"rgb(18, 18, 18)"`. `theme stored choice applies before paint`: `localStorage tivio-theme=dark`, reload, at `domcontentloaded` `document.documentElement.dataset.theme === "dark"`. `primary button is monochrome`: a primary `button` on /admin/users has background equal to the `--fg` value of the current theme.
- [ ] **Step 2: Run** e2e → FAIL.
- [ ] **Step 3: Rewrite `globals.css`** keeping every existing selector/class name working (list in the current file), mapping each to Tivio: base (Inter, 14px, `-webkit-font-smoothing`), headings, links (fg, underline on hover, no blue), `.card` (borderless, `--surface`, `--radius-card`, padding 1.25rem), `.stat`/tiles (`--card`, `--radius-tile`), fields (min-height 44px, `--radius-field`, focus ring `color-mix(in srgb, var(--fg) 8%, transparent)` 3px), `button` primary (fg bg / bg text, radius 0.5rem, min-height 36px, 12px semibold → use 13px if 12px looks tiny at 14px root; judge on screenshots), `.secondary` (Tivio `.btn`), `.danger`, `.link`, switch (checked = `--fg` track like Tivio), checkbox/radio `accent-color: var(--fg)`, tables, `.badge` variants, `.alert-dot` (`--danger`), message bars (`--error-bg/fg`, `--ok-bg/fg`, `--warning-bg/warning`), `details/summary`, spinners. Light tokens on `:root`; dark in `[data-theme="dark"]` and `@media (prefers-color-scheme: dark) { :root:not([data-theme="light"]) {…} }`. Leave nav/sidebar rules to Task 4 (keep the old `.topbar` rules until then).
- [ ] **Step 4: Run** `grep -nE "#479ef5|#115ea3|#0f6cbd|#0c3b5e|#62abf5|Segoe" src/app/globals.css` → no output; typecheck; e2e → PASS.
- [ ] **Step 5: Commit** `feat(theme): Tivio design tokens, light and dark theme`.

### Task 4: Navigation — nav pill, profile menu, sidebar/drawer

**Files:**
- Create: `src/components/NavPill.tsx` (server), `src/components/ThemeToggle.tsx`, `src/components/ProfileMenu.tsx`, `src/components/Sidebar.tsx` (+ `SideLink` client part for active state, can replace `NavLink.tsx`)
- Modify: `src/app/admin/layout.tsx`, `src/components/TopBar.tsx` (becomes the signed-in shell for non-admin pages), `src/app/login/page.tsx`, `src/app/setup/page.tsx`, `src/app/network/keep/page.tsx`, `src/app/globals.css` (nav/sidebar/menu-fab/account-menu rules ported from Tivio `tailwind.css` `.nav-header`…`.menu-fab`, lines ~150-420; remove `.topbar` rules), `e2e/checks.mjs` (sign-out selector line ~1392)

**Interfaces:**
- Produces: `<NavPill home: string; tag?: string; menu?: { email: string; links: { href: string; label: string }[] } />` — wordmark link to `home`, optional tag ("Admin"), `<ThemeToggle/>` (button with `data-theme-toggle`, moon/sun icons, `aria-label="Switch theme"`), and when `menu` is set a `<ProfileMenu>`: button `aria-label="Account menu"` with `popovertarget="account-menu"`, popover listing the email, the links, and a sign-out form (`action={logout}`, button text "Sign out").
- Produces: `<Sidebar title: string; email?: string; links: { href: string; label: React.ReactNode; exact?: boolean }[] />` rendering `<aside id="sidebar" popover>` + the `.menu-fab` button (`popovertarget="sidebar"`, `aria-label="Open menu"`); in-flow and always visible from 1280px (CSS as Tivio).
- Admin layout: NavPill(home "/admin", tag "Admin", menu links: "Exit admin" → "/"), Sidebar links Home, People, Playlists, EPG (+ busy spinner), Alerts (+ alert dot), How to, Settings; content wrapper `.workspace` / `main.content` with top padding like Tivio (`pt-28` ≈ 7rem).
- TopBar (non-admin signed-in): NavPill(home "/", menu links: "Admin" → "/admin" when admin), Sidebar links Home, Players.
- Login/setup/network-keep: NavPill without menu; page content keeps its centred card.

- [ ] **Step 1: Write failing e2e steps:** `sign out via profile menu` (replace line ~1392: click `[aria-label="Account menu"]`, then `button:has-text("Sign out")`, expect `/login`); `navigate with the sidebar` (desktop: click sidebar link "People" → `/admin/users`; phone run: click `[aria-label="Open menu"]` first); `theme toggle` (click `[data-theme-toggle]` → `data-theme` flips; reload → kept); `content starts below the pill` (on /admin, /admin/users, /admin/sources: first `h1` `getBoundingClientRect().top` ≥ pill `bottom`); `login shows the pill` (`/login` has `[data-theme-toggle]` and brand).
- [ ] **Step 2: Run** e2e → FAIL.
- [ ] **Step 3: Implement** the components and layouts per Interfaces, porting markup and CSS from Tivio `templates/base.html` (header, account menu, sidebar, menu-fab) and `tailwind.css`. Popover API via the `popover`/`popovertarget` attributes (React 19 supports them). Close the drawer on link click (client `SideLink` calls `document.getElementById("sidebar")?.hidePopover?.()`). Truncate email/name in the pill and menu (`text-overflow: ellipsis`).
- [ ] **Step 4: Run** e2e desktop and `E2E_PHONE=1 npm test` → PASS, including the `overflow()` check on every shot ("phone overflow").
- [ ] **Step 5: Commit** `feat(nav): Tivio nav pill, profile menu and sidebar`.

### Task 5: Light-mode audit of inline styles, screenshot matrix

**Files:**
- Modify: the `.tsx` files with `style={{…}}` that set colours, borders or backgrounds (find with `grep -rln "style={{" src | xargs grep -lE "color|background|border"`), moving them to classes/tokens in `globals.css`
- Modify: `e2e/` runner: `E2E_TABLET=1` → viewport 820×1180 (touch), alongside existing `E2E_PHONE` (390px); shots dir suffix per mode/theme (e.g. `shots/phone-light/`)

**Interfaces:**
- Consumes: tokens from Task 3, `E2E_THEME` from Task 3.

- [ ] **Step 1:** Run `grep -rnE "style=\{\{[^}]*(#[0-9a-fA-F]{3,6}|rgb|var\(--(accent|brand|panel|text|muted|border|stroke))" src` → list; each hit is either replaced by a token-based class or a token var that exists in the new set (old names `--accent`, `--brand`, `--panel-2`, `--text`, `--muted`, `--border`, `--stroke` no longer exist unless aliased — decide: alias old names to new tokens at the end of `:root` only if a hit can't be moved).
- [ ] **Step 2:** Run the full matrix: `E2E_THEME=light|dark` × desktop / `E2E_TABLET=1` / `E2E_PHONE=1` → all PASS, no `overflow()` failures.
- [ ] **Step 3:** Look at every screenshot pair against Tivio's look (open Tivio's own screenshots in `Tivio/.github/assets/` for comparison); fix contrast/spacing issues in `globals.css`; rerun.
- [ ] **Step 4: Commit** `fix(theme): inline styles use tokens; e2e tablet and theme modes`.

### Task 6: Packaging and docs

**Files:**
- Modify: `unraid/tvtender-aio.xml` (Overview: "Tivio Live — part of Tivio. Manages the IPTV subscriptions you already have … Based on TV Tender."; Icon → `https://raw.githubusercontent.com/Arrgh106/TivioTvTender/main/brand/tivio-live-icon.png`; `<Name>` unchanged), `aio/README.md` (title "Tivio Live all-in-one container", intro line), `README.md` (a short block at the very top: this fork is Tivio Live, part of Tivio, based on TV Tender; link to `aio/README.md`; upstream README below unchanged)
- Test: XML well-formed (`python -c "import xml.dom.minidom,sys; xml.dom.minidom.parse('unraid/tvtender-aio.xml')"`)

- [ ] **Step 1:** Edit files; validate the XML.
- [ ] **Step 2: Commit** `docs: Tivio Live in Unraid template and READMEs`.

### Task 7: Owner review and ship

- [ ] **Step 1:** Push branch `tivio-live`, open PR in Arrgh106/TivioTvTender; CI (build + aio) green.
- [ ] **Step 2:** Reviewer pass on the whole branch; fix findings.
- [ ] **Step 3:** Show the owner the screenshots (login, setup, admin home, people, playlist, EPG, settings/about, account page) for phone/tablet/desktop × light/dark. Wait for approval or change requests.
- [ ] **Step 4:** Merge only after the owner says so; after publish, tell the owner to run "Check for Updates" + "apply update" in Unraid (container restart: ask first).
