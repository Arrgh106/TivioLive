"use client";

import { useEffect } from "react";

/** Closes the drawer when the window grows past 1280px, where the sidebar sits in the flow instead. */
export function DrawerAutoClose() {
  useEffect(() => {
    const wide = window.matchMedia("(min-width: 80rem)");
    const onChange = () => {
      const drawer = document.getElementById("sidebar");
      if (wide.matches && drawer?.matches(":popover-open")) drawer.hidePopover();
    };
    wide.addEventListener("change", onChange);
    return () => wide.removeEventListener("change", onChange);
  }, []);
  return null;
}
