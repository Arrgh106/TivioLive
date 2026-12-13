import type { Metadata } from "next";
import localFont from "next/font/local";
import { BRAND_NAME } from "@/lib/brand";
import "./globals.css";

const inter = localFont({
  src: "./fonts/InterVariable.woff2",
  weight: "100 900",
  variable: "--font-inter",
  display: "swap",
});

export const metadata: Metadata = {
  title: { default: BRAND_NAME, template: "%s · " + BRAND_NAME },
  description: "IPTV subscriptions for the household's TVs, part of Tivio",
  robots: { index: false, follow: false },
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en" className={inter.variable}>
      <body>{children}</body>
    </html>
  );
}
