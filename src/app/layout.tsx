import type { Metadata } from "next";
import { BRAND_NAME } from "@/lib/brand";
import { THEME_SCRIPT } from "@/lib/theme-script";
import { inter } from "./font";
import "./globals.css";

export const metadata: Metadata = {
  title: { default: BRAND_NAME, template: "%s · " + BRAND_NAME },
  description: "IPTV subscriptions for the household's TVs, part of Tivio",
  robots: { index: false, follow: false },
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    // suppressHydrationWarning: the theme script sets data-theme on <html> before React hydrates.
    <html lang="en" className={inter.variable} suppressHydrationWarning>
      <head>
        <meta name="color-scheme" content="light dark" />
        <script dangerouslySetInnerHTML={{ __html: THEME_SCRIPT }} />
      </head>
      <body>{children}</body>
    </html>
  );
}
