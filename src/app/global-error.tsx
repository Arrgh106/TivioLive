"use client";

// Errors in the root layout itself: same page as error.tsx, with its own <html> and <body>, so it brings the
// root layout's font and theme script along.
import { useEffect } from "react";
import { THEME_SCRIPT } from "@/lib/theme-script";
import { inter } from "./font";
import "./globals.css";
import ErrorPage from "./error";

export default function GlobalError(props: { error: Error & { digest?: string }; reset: () => void }) {
  // Rendered in the browser the inline script doesn't run: apply the stored choice here as well.
  useEffect(() => {
    try {
      const stored = localStorage.getItem("tivio-theme");
      if (stored === "light" || stored === "dark") document.documentElement.setAttribute("data-theme", stored);
    } catch {}
  }, []);
  return (
    <html lang="en" className={inter.variable} suppressHydrationWarning>
      <head>
        <meta name="color-scheme" content="light dark" />
        <script dangerouslySetInnerHTML={{ __html: THEME_SCRIPT }} />
      </head>
      <body>
        <ErrorPage {...props} />
      </body>
    </html>
  );
}
