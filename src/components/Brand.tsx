import { BRAND_NAME } from "@/lib/brand";

// The "tivio live" wordmark, drawn as strokes (see brand/tivio-live-wordmark.svg; change both together).
// The violet dot is tivio's second i only; "live" is the same lettering at reduced opacity.
const VIEW_W = 128;
const VIEW_H = 28;

/** Wordmark in the current text colour. `height` in px; the width follows. */
export function Brand({ height = 22 }: { height?: number }) {
  return (
    <svg
      className="brand-logo"
      viewBox={`-1 0 ${VIEW_W} ${VIEW_H}`}
      height={height}
      width={(height * VIEW_W) / VIEW_H}
      fill="none"
      stroke="currentColor"
      strokeWidth="4"
      strokeLinecap="round"
      strokeLinejoin="round"
      role="img"
      aria-label={BRAND_NAME}
    >
      <path d="M6 4v15.5a4.5 4.5 0 0 0 4.5 4.5h1" />
      <path d="M2 10h9.5" />
      <path d="M18 11v13" />
      <path d="M24.5 11l6 13 6-13" />
      <path d="M43 11v13" />
      <circle cx="55.5" cy="17.5" r="6.5" />
      <circle cx="18" cy="4.25" r="2.25" fill="currentColor" stroke="none" />
      <circle cx="43" cy="4.25" r="2.25" style={{ fill: "var(--accent)" }} stroke="none" />
      <g opacity="0.55">
        <path d="M76 4v20" />
        <path d="M85 11v13" />
        <path d="M91.5 11l6 13 6-13" />
        <path d="M110.5 17.5h13a6.5 6.5 0 1 0-1.9 4.6" />
        <circle cx="85" cy="4.25" r="2.25" fill="currentColor" stroke="none" />
      </g>
    </svg>
  );
}
