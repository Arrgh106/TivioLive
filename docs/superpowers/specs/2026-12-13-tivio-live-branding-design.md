# Tivio Live: Tivio branding for the TV Tender fork

Date: 2026-12-13 · Repo: Arrgh106/TivioTvTender (fork of tvtender/tvtender) · Status: for approval

## Intent

The owner runs Tivio (own project, `C:/Users/Eckhardt/Documents/Tivio`, github.com/Arrgh106/Tivio): a
self-hosted backend with a web UI for the household's TV apps. This fork of TV Tender (IPTV subscription
manager) should **look and feel like a building block of Tivio**, and will **later be connected to Tivio**.
It gets the name **Tivio Live** (live TV channels). The UI stays **English** for now.

Success: someone who knows Tivio's web UI opens Tivio Live and sees the same product family: same icon
language, wordmark style, font, colours, light/dark behaviour, navigation pill, buttons, cards and fields.

## Goals

- Name "Tivio Live" everywhere a person sees the product name in the app (tab title, logo, login, setup,
  settings/about, update notices, network texts, messages).
- Tivio's visual language, completely: tokens, Inter font, radii, shadows, monochrome primary buttons, violet
  accent used sparingly, floating dark nav pill, borderless faint cards, light **and** dark theme with a toggle
  (default: system setting), as in Tivio.
- Unraid template shows Tivio Live (icon, overview text).
- Identifiers that leave the server carry the new name: XMLTV `generator-info-name`, User-Agent strings.
- Attribution kept (AGPL-3.0): Settings → About says it is based on TV Tender, with a link to the upstream
  project and to this fork's source.

## Non-goals

- No German translation (later, separately).
- No connection to Tivio yet (accounts, SSO, shared nav). Nothing that would make that harder either.
- No change to what TV apps receive, apart from the XMLTV generator name.
- No rename of internal/infrastructure names: database name/role `tvtender`, env vars (`TVTENDER_*`),
  installer, compose project, `/usr/local/lib/tvtender-aio`, image name `ghcr.io/arrgh106/tiviotvtender-aio`,
  `package.json` name. Renaming them breaks existing installs and nobody sees them.
- No changes to the marketing sites (`site/`, `site-waitlist/`) or upstream docs beyond what's listed below.

## Anti-goals (a failure even if it works)

- Anything that looks "almost Tivio": leftover Fluent blue, Segoe UI, 4px corners, blue focus rings.
- Unreadable or broken pages in the light theme (the app was dark-only; inline styles may assume dark).
- Broken TV-facing behaviour, or a failing e2e suite.
- Removing the upstream attribution.

## Approaches considered

- **A) Rewrite TV Tender's own stylesheet (`src/app/globals.css`) in Tivio's design.** One clean
  stylesheet, no override layer. Cost: upstream style changes will conflict in that file when pulling new TV
  Tender releases. **Chosen by the owner.**
- B) Keep upstream `globals.css`, add a `tivio.css` override layer and a central brand module. Fewer merge
  conflicts, but overrides selector by selector. Not chosen.
- C) Port the app to Tailwind like Tivio. Touches nearly every component for no visible gain. Dropped.

## Design

### Name and wordmark

- Product name string: `Tivio Live`. Page titles follow Tivio's pattern `{page} · Tivio Live` where the app
  already sets page titles; the root metadata title is `Tivio Live`, description "IPTV subscriptions for the
  household's TVs, part of Tivio" (wording is the builder's call).
- One source of truth for the name: `src/lib/brand.ts` exporting `BRAND_NAME = "Tivio Live"` and
  `BRAND_SLUG = "tivio-live"` (UA, XMLTV). UI strings use it instead of literals where practical.
- Wordmark: Tivio's stroke wordmark (`Tivio/services/tivio/assets/tivio-wordmark.svg`: lowercase "tivio",
  stroke-width 4, round caps/joins, `currentColor`, violet `#8B7CFF` dot on the second i) followed by
  **"live" drawn in the same stroke style** (letters l, i, v, e on the same baseline and x-height; the i's dot
  in `currentColor`, not violet, so there is still one accent dot). "live" is rendered at reduced emphasis
  (≈ 50 % opacity of `currentColor`), so it reads as a module of Tivio; it must stay readable on the dark
  pill and directly on light and dark page backgrounds (raise the opacity if 50 % is too faint). Inlined in `src/components/Brand.tsx`
  like today (replaces the house mark + "TV Tender" path). The "Admin" tag next to the brand stays.
- Icon / favicon: Tivio's icon exactly (`tivio-icon.svg`: dark rounded tile, white "t", violet dot) as
  `src/app/icon.svg`, plus a 512 px PNG as apple-touch icon (`src/app/apple-icon.png`). Same icon as Tivio
  deliberately: it is part of Tivio; the tab title tells them apart. *(Builder may propose a variant; the
  owner sees it in the screenshots.)*
- `brand/`: add `tivio-live-icon.svg`, `tivio-live-icon.png` (512), `tivio-live-wordmark.svg`,
  `tivio-live-logo-{dark,light}.svg`. Upstream files stay (README uses them). The Unraid template icon points
  to `brand/tivio-live-icon.png`.

### Visual system (globals.css rewrite)

Port Tivio's tokens from `Tivio/services/tivio/tailwind.css` (`@theme` + dark blocks) into plain CSS custom
properties in `globals.css`; keep TV Tender's class names and markup elsewhere (no component rewrites beyond
the navigation below and what the look needs).

- Theme switching exactly like Tivio: `data-theme="light|dark"` on `<html>` wins, else
  `prefers-color-scheme`. Light tokens on `:root`, dark tokens in `[data-theme="dark"]` and in the
  `prefers-color-scheme: dark` media query for `:root:not([data-theme="light"])`. `color-scheme` set
  accordingly.
- Toggle: a small button in the top bar (sun/moon from `lucide-react`, already a dependency), storing the
  choice in `localStorage` and setting `data-theme`; an inline script in `<head>` (root layout) applies the
  stored choice before paint to avoid a flash. Copy Tivio's behaviour (look at its nav toggle in
  `services/tivio/templates/` / `src/web/layout.rs`).
- Font: Inter variable, self-hosted (`InterVariable.woff2` + `Inter-OFL.txt` from
  `Tivio/services/tivio/assets/fonts/`), loaded with `next/font/local` or `@font-face` (builder's call),
  font features `"cv11", "ss03"` like Tivio. Monospace stack unchanged.
- **Navigation = Tivio's real pattern (owner's decision, option b).** Look at
  `Tivio/services/tivio/templates/base.html`, `src/web/layout.rs` and the `.nav-pill`, `.sidebar`,
  `.side-link(-active)`, `.menu-fab` rules in `tailwind.css`, and reproduce them:
  - Fixed floating dark nav pill, centred, `sm:max-w-md`-like width, dark in both themes
    (`rgb(25 25 25 / .94)`, text `#f6f7f9`, border white 12 %, `backdrop-filter: blur(18px)`,
    `--shadow-nav`, pill radius). Contents: wordmark (+ "Admin" tag in the admin area), theme toggle, and a
    profile popover menu holding the email, "Exit admin" (admin area) / "Admin" (for admins outside it) and
    "Sign out". Page content gets top padding like Tivio's `pt-28`.
  - Page links in a sidebar like Tivio's: sticky from 1280 px; below that hidden behind a floating
    `.menu-fab` button (bottom left) that opens it as a popover drawer. Active link = `.side-link-active`.
    Admin area: Home, People, Playlists, EPG (with the busy spinner), Alerts (with the alert dot), How to,
    Settings. Signed-in non-admin area (`TopBar.tsx`): Home, Players.
  - This rewrites `src/app/admin/layout.tsx` and `src/components/TopBar.tsx` (and adds small client
    components for the toggle, profile menu and drawer). Update e2e navigation selectors accordingly.
  - Check that sticky elements and popovers (`RowDisclosure`, `Menu`, table headers) don't slide under the
    fixed pill.
  - Login, setup and `network/keep` pages also get the pill (wordmark + theme toggle, no menu), like Tivio's
    auth pages. *(Builder's call, stated to the owner.)*
- Cards: borderless, `--surface` tint, radius 0.75rem, Tivio padding. Tiles/stats: `--card` tint, 0.625rem.
- Buttons: Tivio `.btn` (rounded-lg, min-height 36px, 12px semibold, panel bg, 12 % fg border) for
  `button.secondary`; primary `button` = Tivio `.btn-primary` (fg background, bg text); `button.danger` red
  per tokens; `button.link` plain text. Login/setup submit = Tivio `.btn-block` (full-width pill, min-height
  48px, `--shadow-action`).
- Fields: min-height 44px, radius 0.75rem, field/field-border tokens, focus ring fg 8 % (no blue).
- Switches, checkboxes, radios, details/summary, tables, badges, alert dot, message bars (error/notice/ok/
  warn), spinners: Tivio tokens (danger/warning/ok/error and their `-bg`), monochrome where Tivio is
  monochrome; violet only where Tivio uses accent. Replace all ~30 hard-coded hex values in globals.css.
- Root font size: keep TV Tender's 14 px base (dense admin tables), Tivio's sizes for headings, nav and
  buttons where they differ (builder's call, judged on screenshots).
- Inline styles: check the 37 `.tsx` files with `style={{}}` for colours/assumptions that break in light
  mode; move colour-bearing ones to classes or tokens.

### Name changes in code

Visible strings (from the survey): `src/app/layout.tsx`, `src/app/setup/page.tsx`, `src/app/admin/page.tsx`,
`src/app/admin/settings/page.tsx`, `src/app/admin/settings/network/page.tsx`, `src/components/NetworkSwitch.tsx`,
`src/lib/network.ts`, `src/lib/streams.ts`, `src/app/icon.svg`, `src/components/Brand.tsx`.

- Settings → About: "Tivio Live {version}" plus a line "Based on TV Tender (AGPL-3.0)" linking
  github.com/tvtender/tvtender, and "Source" linking github.com/Arrgh106/TivioTvTender.
- Update notices (`src/lib/updates.ts`, admin home banner, settings): the check keeps looking at upstream TV
  Tender releases; texts say that a new **TV Tender** release exists and Tivio Live gets it with the next
  update of the fork (exact wording builder's call). UA for that request: `Tivio-Live/<version>`.
- XMLTV `generator-info-name="tivio-live"` (`src/app/xmltv.php/route.ts`, `src/lib/epg/serve.ts`).
- EPG/iptv-org UA: `Mozilla/5.0 (compatible; tivio-live)` (`src/lib/epg/xmltv.ts`, `src/lib/iptv-org.ts`).
- Network page texts mention "Tivio Live"; the all-in-one image has no applier, behaviour unchanged.
- Comments mentioning TV Tender may stay.
- `e2e/checks.mjs`: update assertions that contain the name (e.g. "TV Tender 9.9.0 is available", version
  row).

### Packaging

- `unraid/tvtender-aio.xml`: Overview/description says Tivio Live (based on TV Tender), icon → Tivio Live
  icon. Container `<Name>` stays `tvtender` (the owner's existing container; renaming means recreating it).
- `aio/README.md`: title/intro mention Tivio Live. README.md (root) gets a short note at the top that this
  fork is Tivio Live; the rest of upstream README stays.

## Verification

- `npm run typecheck`, e2e suite (`cd e2e && npm test`, and `E2E_PHONE=1`), CI (build + aio workflows).
- Screenshots for the owner **before merge**: login, setup, admin home, people, playlist detail, EPG, settings
  (about), account page; phone / tablet / desktop; light and dark. Built locally from the production build
  against the e2e fake provider (or a local dev run).
- Reviewer pass on the diff.
- Grep check: no `TV Tender` left in user-visible strings in `src/` except the About attribution and update
  texts; no old Fluent hex values left in `globals.css`.

## Left to the builder

Exact copy for description/update texts, font loading method, how "live" is drawn (within the stroke style),
heading/nav sizes, how inline styles are migrated, file split inside `globals.css`.
