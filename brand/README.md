# Tivio Live logo

Tivio Live uses Tivio's mark: the black square with a white "t" and a violet dot, and the lowercase "tivio"
lettering, followed by "live" in the same style, slightly lighter.

| File | Use |
| --- | --- |
| `tivio-live-logo-light.svg` | "tivio live" lettering for light backgrounds (dark strokes). |
| `tivio-live-logo-dark.svg` | The same for dark backgrounds (light strokes). |
| `tivio-live-wordmark.svg` | The lettering on its own. |
| `tivio-live-icon.svg` | The Tivio icon; the app's browser-tab icon. |
| `tivio-live-icon.png` | The icon as PNG, for the Unraid template. |

Accent colour violet `#8b7cff`; lettering `#090a0e` on light, `#f6f7f9` on dark. Font: Inter.
`src/components/Brand.tsx` draws the lettering inline: change both together.

The files below are TV Tender's original logo, kept because TV Tender's site and release files use them.

| File | Use |
| --- | --- |
| `logo-dark.svg` | Logo for dark backgrounds (light lettering). The app and tvtender.app use this one. |
| `logo-light.svg` | Logo for light backgrounds (dark lettering). |
| `logo-mono.svg` | One colour (`currentColor`), for print or places that allow a single colour. |
| `wordmark.svg` | The "TV Tender" lettering on its own (`currentColor`). |
| `icon.svg` | The house mark on its own, for 32 px and larger. |
| `icon-small.svg` | A heavier version of the mark for 16–24 px (browser tab). It is `src/app/icon.svg`. |
| `avatar.png` | 512 × 512, for the GitHub organisation picture. |
| `social-preview.png` | 1280 × 640 link preview, for the repository's social preview and `site/img/og.png`. |

Colours: blue `#479ef5`, warm `#f5a524`, lettering `#f2f4f8` on dark or `#161a22` on light.

The lettering is Inter Bold (SIL Open Font License) turned into outlines, so no font file is needed.
`src/components/Brand.tsx` has the same shapes inline: change both together.
Keep clear space around the logo of at least the height of the house, and don't recolour, stretch or
rearrange it.
