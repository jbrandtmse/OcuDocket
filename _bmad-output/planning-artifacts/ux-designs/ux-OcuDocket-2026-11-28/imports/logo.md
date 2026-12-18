# Import: the OcuDocket logo

Supplied by the owner on 2026-11-28. The files stay where the owner put them, in the repository's `logo/` folder; this note points to them instead of copying them.

| File (from the repository root) | What it is |
| --- | --- |
| `logo/OcuDocket-Logo-light.jpeg`, `logo/OcuDocket-Logo-dark.jpeg` | Full logo, 2752 by 1536: the mark, the wordmark and the tagline, on off-white and on navy |
| `logo/OcuDocket-Icon-light.jpeg`, `logo/OcuDocket-Icon-dark.jpeg` | The mark alone, 2048 by 2048 |
| `logo/web/OcuDocket-Logo-light-1280.png`, `-640.png`, `logo/web/OcuDocket-Logo-dark-1280.png`, `-640.png` | Full logo at web sizes |
| `logo/web/OcuDocket-Social-1280x640.png` | Social preview image |
| `logo/web/icon-512.png`, `icon-192.png`, `apple-touch-icon.png`, `favicon-32.png`, `favicon-16.png`, `favicon.ico` | The mark on a navy square, as app icons and favicons |

## What the logo shows

- **Mark:** an eye. The outline is a teal line; the iris is split down the middle, teal on the left and orange-red on the right, on navy; the pupil is a white disc holding a navy checklist (one checked line, two bulleted lines).
- **Wordmark:** "OcuDocket" in a bold geometric sans, "Ocu" in navy (white on the dark version) and "Docket" in orange-red.
- **Tagline:** "DECISION LIST FOR SUPPLY CHAIN ORCHESTRATOR", in small tracked capitals.
- **Versions:** light (on off-white) and dark (on navy).

## Colors sampled from the web files

Sampled from the PNG files, so approximate (the artwork is a raster image with slight variation).

| Role in the logo | Sampled value |
| --- | --- |
| Navy (ring, "Ocu", dark background) | about #102840 |
| Teal (outline, left half of the iris) | about #379496 |
| Orange-red (right half of the iris, "Docket") | about #E04B2D |
| Off-white (light background, pupil) | about #F8F8F8 |

## Relation to the owner's other products

The same family as OcuTalon and OcuPilot: an eye mark carrying a motif from the product's noun (here a checklist for "docket"), navy with teal, and a two-tone wordmark with "Ocu" in navy. The three hues are close to OcuTalon's logo colors (teal #399897, orange #DE5034, navy ink #102A45 in its design document).

## Derived marks (2026-11-29)

At the owner's direction, two files were derived from the web files above and added to `logo/web/`. Each is the mark alone on a transparent ground.

| File (from the repository root) | Size | Derived from | Use |
| --- | --- | --- | --- |
| `logo/web/OcuDocket-Mark-light.png` | 503 by 322 | `logo/web/OcuDocket-Logo-light-1280.png` | The header and the sign-in in light mode |
| `logo/web/OcuDocket-Mark-dark.png` | 485 by 316 | `logo/web/icon-512.png` | The header and the sign-in in dark mode |

The background was removed by a flood fill from the image's border, so the white inside the mark stays, and the edge pixels were un-premultiplied so no background color remains in them. Both were checked on every ground the screen uses. They are raster files: a vector file would be sharper at large sizes, but nothing on Sam's screen needs one.
