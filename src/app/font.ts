// Inter, shared by the root layout and global-error.tsx (which renders its own <html>).
import localFont from "next/font/local";

export const inter = localFont({
  src: "./fonts/InterVariable.woff2",
  weight: "100 900",
  variable: "--font-inter",
  display: "swap",
});
