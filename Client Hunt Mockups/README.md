# ClientHunt — UI Reference & Build Specification

This document is the single source of truth for every prompt after A1. It records what the approved
mockups contain, which values are authoritative, and how the Flutter build resolves the places where the
mockups disagree with each other or with `DESIGN.md`.

> **Read this first:** `DESIGN.md` is **obsolete for color**. It describes an indigo/teal system
> (`#4F46E5`, `#0D9488`, status colors, gradients). The approved screens are strictly monochrome. Only
> the typography families, the spacing scale, the radius scale and the motion durations from `DESIGN.md`
> survive; every color in this document comes from the `code.html` files.

---

## 1. Overview

### 1.1 What the app is

ClientHunt is a B2B lead-generation app for Android, built for freelancers, agencies and small sales
teams in India. A user types a niche and a city, the app finds local businesses, extracts public contact
details (phone, email, website, social profiles) and lets the user save, tag, track and export those
leads as a simple on-device CRM.

- Application ID / namespace: `com.craftlineinteractive.clienthunt`
- Dart package: `clienthunt`
- App label: `ClientHunt`
- Portrait only, Android first
- Offline-first: leads and CRM state live on the device (local data layer arrives in prompt C)

### 1.2 The eight approved screens

| # | Folder | Screen | Role | Bottom nav |
|---|--------|--------|------|-----------|
| 1 | `home_screen/` | Search (home) | Niche + location entry, sources, quick filters, recent searches | Yes (Search active) |
| 2 | `search_results/` | Search results | Scannable lead list with bulk selection and export entry | No (pushed) |
| 3 | `lead_detail/` | Lead details | Full lead profile, contact actions, notes, tags, status, reminder | No (pushed) |
| 4 | `saved_leads/` | Saved leads | On-device CRM pipeline with lists, statuses, bulk actions | Yes (Saved active) |
| 5 | `search_filters/` | Search filters | Pre-search precision tuning (contact, quality, keywords, area, results, cleanup) | No (modal sheet) |
| 6 | `export_leads/` | Export leads | Scope, format, columns, file name, cleanup, quick copy | No (pushed) |
| 7 | `go_pro/` | ClientHunt Pro | Paywall: three plans, feature list, comparison, sample reviews | No (pushed) |
| 8 | `settings/` | Settings | Theme, defaults, storage, privacy/ads, support, legal | Yes (Settings active) |

### 1.3 How to read the folder

Each screen folder contains exactly two files:

- **`code.html` — source of truth.** All exact values live here: hex colors, pixel sizes, spacing,
  radii, font sizes/weights, copy text and Material icon names. When this document and a mockup
  disagree, `code.html` wins (except where Section 8 records a deliberate resolution).
- **`screen.png` — visual reference.** A 390 × 844 render of both frames, used to judge composition,
  density and hierarchy. PNGs are never a source for a hex value or a pixel size.
- **`DESIGN.md`** (folder root) — typography families, spacing scale, radius scale, motion durations
  only. Its color, elevation and component sections are superseded.

### 1.4 How the two frames are organized

Every `code.html` renders two phone frames side by side at 390 × 844 CSS px:

- **Frame 1 — Light Mode.** Comment marker `FRAME 1: LIGHT MODE`. Background `#FFFFFF`, primary
  `#111111`.
- **Frame 2 — Dark Mode.** Comment marker `FRAME 2: DARK MODE`. Background `#0A0A0A`, primary
  `#FAFAFA`.

The two frames are near-duplicates that swap color tokens. They differ in a few places, and the dark
frames are **not uniformly well built**:

- `home_screen` and `search_results` have correct, consistent dark frames. These are the authority for
  the dark palette.
- `lead_detail`'s dark frame is effectively a second light frame (it keeps `#FFFFFF` surfaces and
  `#111111` text).
- `saved_leads`, `search_filters`, `export_leads` and `settings` mix light values into their dark
  frames (`#F5F5F5`, `#E5E5E5`, `#111111` on dark surfaces).
- `go_pro` uses a hand-written off-palette dark set (`#0d0e11`, `#14161b`, `#242730`, `#9da3ae`,
  `#4b5262`).

**Resolution:** the dark theme is normalized to the `home_screen` / `search_results` values (Section 2),
and every dark frame in the mockups is interpreted through that palette. Section 8 lists the specific
substitutions.

### 1.5 Non-negotiable rules that override the mockups

These come from the product owner and win over any mockup value that contradicts them:

1. **Strictly monochrome** — black, white and neutral grays. No hue anywhere. Errors, success and
   warnings are expressed with an icon plus text weight, never color.
2. **Light and dark are both first-class.** Every shared widget must be correct in both.
3. **No UI text below 13 px; every touch target at least 48 px.** The mockups contain 10–12 px labels
   and 28–44 px controls. In Flutter the *visual* box keeps the mockup size where it is safe, but the
   label is raised to 13 px and the *tap target* is expanded to 48 px with transparent padding.
4. **Real vector icons only**, from Flutter's built-in rounded Material set (`Icons.*_rounded`). Never
   render an icon name as text.
5. **Fonts** — Plus Jakarta Sans (headings), Inter (body/UI), JetBrains Mono (emails, phones, domains,
   codes) via `google_fonts`.
6. **No gradients, no illustrations, no fake urgency, no color accents.**

---

## 2. Design tokens

### 2.1 Color — core roles

Every role below is implemented in `lib/core/theme/app_colors.dart` as a `ThemeExtension` (`AppColors`),
with `AppColors.light` and `AppColors.dark` instances.

| Role | Token | Light | Dark | Where it is used |
|------|-------|-------|------|------------------|
| Background | `background` | `#FFFFFF` | `#0A0A0A` | Phone/screen body on home, detail, export, settings, saved |
| Canvas / list background | `canvas` | `#FAFAFA` | `#0A0A0A` | Search results list body, filters body, settings body, lead-detail hero card |
| Surface | `surface` | `#F5F5F5` | `#141414` | Grouped input fill, unselected chip fill, segmented-control track, pill backgrounds |
| Card | `card` | `#FFFFFF` | `#171717` | All cards, list rows, result cards, plan rows (dark) |
| Card subtle | `cardSubtle` | `#FAFAFA` | `#141414` | Plan rows (light), review cards, fact tiles, section header rows |
| Border | `border` | `#E5E5E5` | `#2A2A2A` | 1 px card/input/chip outlines, app bar and bottom nav top border |
| Divider | `divider` | `#E5E5E5` | `#262626` | Row dividers inside cards and lists |
| Divider subtle | `dividerSubtle` | `#F0F0F0` | `#1F1F1F` | Hairline dividers on saved/settings/filters/export (`#F0F0F0`, `#F5F5F5`) |
| Primary | `primary` | `#111111` | `#FAFAFA` | Filled buttons, selected chips, selected toggles, active nav pill, selected segment |
| On primary | `onPrimary` | `#FFFFFF` | `#111111` | Text/icons on primary |
| Text primary | `textPrimary` | `#111111` | `#FAFAFA` | Headings, values, names |
| Text secondary | `textSecondary` | `#525252` | `#A3A3A3` | Supporting labels, icons inside rows, unselected chip text |
| Text muted | `textMuted` | `#8A8A8A` | `#737373` | Captions, metadata, placeholders, "Not set", timestamps |
| Disabled fill | `disabled` | `#D4D4D4` | `#404040` | Off track of switches, disabled checkbox border, disabled control fill |
| Disabled foreground | `disabledForeground` | `#B0B0B0` | `#525252` | Disabled icons/labels |
| Inverse surface | `inverseSurface` | `#111111` | `#FAFAFA` | Selection action bar, Pro status card, tooltips, snackbars |
| On inverse surface | `onInverseSurface` | `#FAFAFA` | `#111111` | Text/icons on inverse surfaces |
| Shadow | `shadow` | `#000000` @ 4–6% | transparent | Soft card shadow in light; none in dark |

### 2.2 Overlay alphas

The mockups only ever express interaction states as flat grays (`hover:bg-[#F5F5F5]`,
`active:bg-[#E5E5E5]`, `#262626` / `#333333` in dark). Converted to overlays on the surface beneath:

| Role | Light | Dark | Mockup evidence |
|------|-------|------|-----------------|
| `overlayHover` | black @ 4% | white @ 6% | `#FFFFFF → #F5F5F5` (light), `#171717 → #262626` (dark) |
| `overlayPressed` | black @ 8% | white @ 10% | `#F5F5F5 → #E5E5E5` (light), `#262626 → #333333` (dark) |
| `overlayFocus` | black @ 12% | white @ 14% | Focus wash; focus border switches to `primary` |
| `overlayScrim` | black @ 40% | black @ 60% | Bottom sheets and dialogs |

Focus is also shown with a 2 px `primary` ring offset 2 px on inputs and keyboard focus.

### 2.3 Other grays that appear in the mockups

These are **not** new tokens. They are the same neutrals expressed inconsistently (three families are in
play: neutral, zinc and slate). Each maps to the nearest role above.

**Light frames**

| Hex | Frequency / where | Maps to |
|-----|-------------------|---------|
| `#FAFAFA` | Search-results body, hero card, plan rows, review cards, chips' selected label | `canvas` / `cardSubtle` |
| `#F9F9F9` | Saved-card status pill fill, ad strip, quick-copy hover | `cardSubtle` |
| `#F7F7F7` | Selected CSV format tile | `surface` |
| `#F5F5F5` | Grouped fields, chips, off rows, dividers in export | `surface` / `dividerSubtle` |
| `#F4F4F5` | Filters: segmented track, keyword chips (zinc-100) | `surface` |
| `#F2F2F2` | Export: count badge behind "42" | `surface` |
| `#F0F0F0` | Soft dividers (saved, settings, filters), icon tiles, segmented track, settings nav pill | `dividerSubtle` / `surface` |
| `#EBEBEB` | Lead-detail initials tile, saved count-pill border, export card border | `surface` / `border` |
| `#EAEAEA` | Pressed icon-button state, format-tile icon tile | `overlayPressed` |
| `#E5E5E5` | Borders, dividers, disabled fills, ad "Ad" tag | `border` / `divider` |
| `#E4E4E7` | Filters: slider track, off switch track (zinc-200) | `disabled` |
| `#DCDCDC` | Export: unselected column chip border | `disabled` |
| `#D8D8D8` | Export: off toggle track | `disabled` |
| `#D4D4D4` | Badge borders, disabled text, dashed borders | `disabled` |
| `#C5C5C5` | Export: unselected radio border | `disabledForeground` |
| `#CCCCCC` | Export: file-name / secondary button border, "Coming soon" pill | `disabled` |
| `#BBBBBB` | go_pro: unselected plan radio | `disabledForeground` |
| `#B0B0B0` | Saved: checkbox border, disabled action icon, dashed "New list" border | `disabledForeground` |
| `#A1A1AA` | Filters: slider min/max labels, placeholder (zinc-400) | `textMuted` |
| `#8A8A8A` | Muted captions, "Saved 2d ago", chevrons | `textMuted` |
| `#888888` | Export: count badges, file-name icon, summary icon | `textMuted` |
| `#828A96` | go_pro frame label (outside the phone) | n/a — documentation chrome |
| `#777777` | Export: format subtitle, footer notice | `textMuted` |
| `#71717A` | Filters: secondary labels, "Reset", inactive segment (zinc-500) | `textSecondary`/`textMuted` |
| `#666666` | Export/settings: section overlines, plan detail | `textSecondary` |
| `#555555` | Settings row values, go_pro "Restore" | `textSecondary` |
| `#525252` | Standard secondary text | `textSecondary` |
| `#444444` | Export: unselected scope labels, footer links | `textSecondary` |
| `#333333` | Settings row icons, review body text | `textPrimary` |
| `#222222` | Export/settings row labels, plan table cells | `textPrimary` |
| `#111111` | Primary text, fills | `textPrimary` / `primary` |
| `#000000` | Active pressed button, notch | `primary` (pressed) |

**Dark frames**

| Hex | Where | Maps to |
|-----|-------|---------|
| `#FAFAFA` | Primary text, primary fill | `textPrimary` / `primary` |
| `#E5E5E5` | lead_detail dark frame's light leftovers; go_pro feature text | `textPrimary` |
| `#A3A3A3` | Secondary text/icons | `textSecondary` |
| `#9DA3AE` | go_pro: subtitles, table headers | `textSecondary` |
| `#8B929E` | go_pro: coming-soon row, muted | `textMuted` |
| `#737373` | Muted captions, nav inactive | `textMuted` |
| `#525252` | Disabled foreground | `disabledForeground` |
| `#4B5262` | go_pro: unselected plan radio | `disabledForeground` |
| `#404040` | Disabled fill / off track | `disabled` |
| `#3F4452` | go_pro: "Coming soon" pill border | `border` |
| `#333333` | Pressed surface | `overlayPressed` |
| `#2E2E2E` | saved_leads card border variant | `border` |
| `#2A2A2A` | Card/input/chip border, frame border | `border` |
| `#27272A` | Filters: phone frame ring (zinc-800) | outside app chrome |
| `#262626` | Dividers, nav border, export button count pill, pressed fill | `divider` / `overlayPressed` |
| `#242730` | go_pro: plan/section card border | `border` |
| `#242424` | Export: card border variant | `border` |
| `#222222` | Phone frame border (mockup chrome) | outside app chrome |
| `#212121` | Filters: card variant | `card` |
| `#202020` | Settings: card variant | `card` |
| `#1F1F1F` | Divider subtle, tag fill | `dividerSubtle` |
| `#1E1E1E` | Export: card variant | `card` |
| `#1C1C1C` | saved_leads: card variant | `card` |
| `#1A1A1A` | Inner field group variant | `surface` |
| `#191C22` | go_pro: selected plan row | `card` |
| `#191919` | lead_detail: inner group | `surface` |
| `#171717` | Cards, inner field groups, hover fill | `card` |
| `#151515` | Settings: card variant | `card` |
| `#14161B` | go_pro: section/plan card | `card` |
| `#141414` | Surface, unselected chips, selected plan row (light-on-dark) | `surface` |
| `#0D0E11` / `#0B0C0E` | go_pro frame / page backdrop | n/a — documentation chrome |
| `#0A0A0A` | App background | `background` |
| `#60A5FA` | go_pro header chip dot — **BLUE, banned** | `textMuted` neutral dot |

The `.dart` implementation exposes exactly the roles in 2.1/2.2; the rest of this table exists so future
prompts can translate any stray value they find in a mockup.

### 2.4 Typography

Three families, loaded with `google_fonts`: **Plus Jakarta Sans** (headings), **Inter** (body and UI),
**JetBrains Mono** (emails, phones, domains, codes). Mono styles use
`FontFeature.tabularFigures()`.

| Token | Family | Size | Weight | Line height | Tracking | Where |
|-------|--------|------|--------|-------------|----------|-------|
| `headlineLg` | PJS | 26 | 700 | 32 | −0.01 em | Home question "Who are you looking for?" |
| `headlineMd` | PJS | 24 | 700 | 32 | −0.02 em | Paywall title "ClientHunt Pro" |
| `headlineSm` | PJS | 22 | 700 | 28 | −0.02 em | Settings title |
| `titleLg` | PJS | 20 | 700 | 28 | −0.01 em | "Saved leads", wordmark |
| `titleMd` | PJS | 18 | 700 | 26 | −0.01 em | Pushed app-bar titles ("Filters", "Export leads"), lead-detail name |
| `titleSm` | PJS | 16 | 600 | 24 | 0 | Result-card names, app-bar titles, Pro card title |
| `titleXs` | PJS | 15 | 600 | 22 | 0 | Saved-card names, primary button labels |
| `bodyLg` | Inter | 16 | 400 | 24 | 0 | Long copy, input text |
| `bodyMd` | Inter | 14 | 400 | 20 | 0 | Row labels, feature text, notes |
| `bodySm` | Inter | 13 | 400 | 18 | 0 | Captions, metadata, secondary rows |
| `labelLg` | Inter | 14 | 500 | 20 | 0 | Chips, quick filters, segmented labels |
| `labelMd` | Inter | 13 | 500 | 18 | 0 | Settings labels, card metadata, captions |
| `labelSm` | Inter | 13 | 600 | 18 | +0.02 em | Badges, pills, overlines (uppercase at call site) |
| `monoMd` | JB Mono | 14 | 400 | 20 | 0 | Result-card contact values |
| `monoSemibold` | JB Mono | 14 | 500 | 20 | 0 | Lead-detail contact values, counts |
| `monoSm` | JB Mono | 13 | 400 | 18 | 0 | Badges (source), timestamps, "5 filters active", min/max labels |
| `button` | PJS | 15 | 600 | 20 | 0 | Primary/secondary buttons |

**Minimum 13 px.** The mockups use 10 px (filter count bubble, ad tag), 11 px (Pro sources label,
"PRO" badges, bottom-nav labels, nav labels in settings, review "Play store" label) and 12 px
(Pro pill, profiles Pro chip, stats labels, ad copy). All of these are raised to **13 px** in Flutter.
Sizes are otherwise preserved.

### 2.5 Spacing scale

4 px base (`lib/core/theme/app_spacing.dart`):

| Token | Value | Use |
|-------|-------|-----|
| `xs` | 4 | Icon-to-label micro gap, dot gaps |
| `sm` | 8 | Chip gaps, stacked label pairs, list-row gaps |
| `md` | 12 | Card inner gaps, between related controls |
| `lg` | 16 | Screen padding, card padding, section gaps |
| `xl` | 20 | Between form sections |
| `xxl` | 24 | Major block separation |
| `xxxl` | 32 | Empty-state / large separation |
| `huge` | 48 | Screen-level separation |

Screen padding is 16 px horizontally. Card padding is 12–16 px (12 for dense cards, 14 for result
cards, 16 for section cards). Section gap is 12–16 px; list gap between cards is 8–12 px.

### 2.6 Radius scale

| Token | Value | Use |
|-------|-------|-----|
| `sm` | 8 | Small badges, inner segmented option, tiny tags, checkboxes (4 in mockups, 4 is allowed for checkboxes) |
| `md` | 12 | Inputs, action buttons, icon tiles, contact cards, sheets' inner rows |
| `tile` | 14 | Initials tiles, 52 px action buttons on detail, primary button on detail |
| `lg` | 16 | Cards, result cards, primary CTA on home/results, plan rows |
| `xl` | 20 | Bottom sheets, dialogs |
| `pill` | 999 | Chips, badges, status pills, switches, segmented track, nav pill |

Checkboxes are 4 px; radios are circular.

### 2.7 Borders, elevation, shadows

- Every card, input, chip and list container has a **1 px border** in `border`.
- **Light:** cards add a soft shadow — `0 1px 3px rgba(0,0,0,0.04)` (cards), sticky bars use
  `0 -4px 16px rgba(0,0,0,0.06)`, the paywall's selected plan row uses `0 4px 16px rgba(0,0,0,0.05)`.
  Use `AppCard` which applies it (and skips it in dark).
- **Dark:** **no shadows at all.** Depth comes from surface lightness steps
  (`#0A0A0A → #141414 → #171717 → #1F1F1F`) plus 1 px borders.
- App bars, bottom nav and sticky bars are flat with a single 1 px top/bottom border.
- No gradients anywhere. The saved-leads mockup has a right-edge
  `linear-gradient(#FFFFFF → transparent)` fade on the list-chip row; that is a scroll affordance, not
  decoration, and is **removed** in the Flutter build (the row simply clips at the padding edge).

### 2.8 Motion

| Token | Duration | Curve | Use |
|-------|----------|-------|-----|
| `micro` | 100 ms | `cubic-bezier(0.4, 0, 0.2, 1)` | Hover/press, toggle thumb, chip select |
| `standard` | 200 ms | `cubic-bezier(0.16, 1, 0.3, 1)` | Expand/collapse, tab change, snackbar |
| `structural` | 300 ms | `cubic-bezier(0.16, 1, 0.3, 1)` | Page push, bottom sheet, dialog |

### 2.9 Icons

Rounded Material icons only (`Icons.*_rounded`), matching the mockups' *Rounded* family. The mockups mix
*Outlined* and *Rounded*; Flutter uses Rounded everywhere.

| Size | Use |
|------|-----|
| 16 | Inline indicators, badges, checkmarks inside chips, chevrons |
| 18 | Chip icons, contact-row icons, small actions |
| 20 | Field leading icons, app-bar actions, list icons, contact-row glyphs (cards) |
| 22 | Bottom-nav icons, default `IconTheme` size |
| 24 | Pushed app-bar leading/actions, detail action buttons |
| 28 | Paywall hero tile |
| 32 | Empty state |

No icon is ever rendered as text. (In `search_results/code.html` the names `call`, `mail` and
`language` appear as literal strings inside contact rows — that is an icon-font loading bug in the HTML,
not the design. They are icons in Flutter.)

---

## 3. Global patterns

### 3.1 App bars — two variants

**Tab title bar** (`AppTopBar.tab`) — height 56, horizontal padding 16, no back button, title at
`titleLg` (20/700) or `headlineSm` (22/700) on the left, up to two 40 px icon buttons on the right,
1 px bottom border in `border`. Examples: "ClientHunt" wordmark + Pro pill + settings; "Saved leads"
with count pill; "Settings".
Wordmark variant: `filter_center_focus_rounded` 20 px + "ClientHunt" in `titleLg` weight 800.

**Pushed screen bar** (`AppTopBar.pushed`) — height 56, 40 px leading button (`arrow_back_rounded` or
`close_rounded`), title at `titleSm`/`titleMd`, optional 13 px muted subtitle under the title, up to
three 40 px icon actions (`search_rounded`, `more_vert_rounded`, `share_rounded`, bookmark), 1 px bottom
border. Examples: results (back, title + "42 leads · Maps", search, more), lead details (back, title,
bookmark filled, share, more), filters/export (close + title + text action), paywall (close, "Restore"
text action). Every leading slot keeps a 48 px tap target.

Hairline borders: `#E5E5E5` light / `#2A2A2A` dark. No elevation, no scrolled-under tint (transparent
surface tint).

### 3.2 Bottom navigation (three tabs)

`AppBottomNav` reads `navTabs` from `lib/core/constants/nav_tabs.dart` — the single list constant.

| Tab | Icon (inactive) | Icon (active) | Route |
|-----|-----------------|---------------|-------|
| Search | `search_rounded` | `search_rounded` (filled look) | `/search` |
| Saved | `bookmark_border_rounded` | `bookmark_rounded` | `/saved` |
| Settings | `settings_rounded` | `settings_rounded` | `/settings` |

- Height 64 (+ safe area). Background `background`, 1 px top border `border`.
- Inactive: icon 22 + label 13/500 in `textMuted` (mockups use `#8A8A8A` / `#737373`).
- Active: icon inside a **pill indicator** 40 × 28, fill `primary`, icon `onPrimary`; label 13/600 in
  `textPrimary`. (Saved-leads mockups use a 40×28 pill; home uses `px-2.5 py-0.5` ≈ 34×26. Use 40×28.)
- Labels are always visible. Tap targets are full 48+ px wide columns.
- The mockup's four-tab version includes **History**, for which there is no approved screen; the build
  has three tabs (Section 8, decision b).

### 3.3 Chips

`AppChip` — pill, height 36 (quick filters, columns) or 44 (source pills, list filters), horizontal
padding 12–14, optional leading icon 16–18, optional trailing count (mono 13), optional lock 16.

| State | Light | Dark |
|-------|-------|------|
| Selected | fill `#111111`, text `#FFFFFF`, optional check icon | fill `#FAFAFA`, text `#111111` |
| Unselected | fill `#F5F5F5`, 1 px `#E5E5E5`, text `#111111` (home popular niches) **or** fill `#FFFFFF`, 1 px `#E5E5E5`, text `#525252` (results/quick filters) | fill `#171717`, 1 px `#2A2A2A`, text `#FAFAFA` **or** fill `#141414`, text `#A3A3A3` |
| Locked / Pro | fill `#F5F5F5`, border `#E5E5E5`, text `#525252`, lock icon `#8A8A8A` | fill `#141414`, border `#2A2A2A`, text `#A3A3A3`, lock `#737373` |
| Disabled | 40% opacity over the unselected style | same |
| Dashed "add" | dashed 1 px `#8A8A8A` / `#B0B0B0`, fill `#FAFAFA`, `add_rounded` 16 | dashed `#404040`, fill `#141414` |

Selected chips with a count render the count in mono 13 at 80% opacity of the label color.

### 3.4 Badges and pills

- **Pro badge** — pill, height 24, fill `primary`, text `onPrimary` at 13/600, `lock_rounded` 16.
  Appears in the home app bar (with `workspace_premium_rounded` instead of the lock), on the paywall
  header, on the profiles card, on locked filters ("PRO"), on locked depth/result options.
- **Free badge** — pill, height 24, fill `surface`, 1 px `border`, text `textSecondary` 13/600.
- **Source badge** ("Maps", "Instagram", …) — height 24, 1 px `border`, fill `surface`, mono 13,
  text `textSecondary`. In result rows it sits between dot separators.
- **Status pill** (New / Contacted / Replied / Closed) — height 24, pill, 1 px border, 13/600.
  New: border `primary`, text `primary`, fill `#F9F9F9` / `#1F1F1F`. Contacted: border `#B0B0B0`,
  text `#525252`, fill `#FAFAFA` / `#141414`. Replied: border `primary`, text `primary`, fill `surface`.
  Closed: border `#D4D4D4`, text `#737373`, fill `#F5F5F5` / `#141414`. Differences are border/surface
  contrast plus weight, never hue.
- **Count pill** — "128" beside "Saved leads": mono 13, fill `surface`, 1 px `#EBEBEB` / `#2A2A2A`.

### 3.5 Cards

`AppCard` — radius 16, 1 px `border`, fill `card`, padding 12–16, soft shadow in light only.
Variants used: search card (p16), result card (p14), section card (p16), saved card (p12), fact tile
(radius 12, p10, fill `cardSubtle`), plan row (radius 16, min height 72, p14, fill `cardSubtle`; selected
state = 2 px `primary` border, fill `card`, shadow in light only), review card (radius 16, p14, width
≈ 264, fill `cardSubtle`).

Dense list rows live inside one card with `divider` hairlines between rows (contact details, settings
groups, profiles, recent searches, scope options).

### 3.6 Inputs

- **Grouped field** (home niche/location): container radius 12, fill `surface`, 1 px `border`, rows
  52 px high, 14 px horizontal padding, leading icon 20 in `textSecondary`, text 16 in `textPrimary`,
  placeholder `textMuted`; rows separated by 1 px `divider`; trailing action icon 20 (`my_location_rounded`).
- **Plain outlined field**: height 48–52, radius 12, fill `card` (or `background`), 1 px `border`
  (`#CCCCCC` in export, `#E5E5E5` elsewhere), text 14–16, placeholder `textMuted`. Focus: border
  `primary` at 1.5 px plus 2 px focus ring.
- **Textarea** (notes): radius 12, fill `cardSubtle`, 1 px border, 12 px padding, 14 px text, 3 rows,
  placeholder `textMuted`.
- **Dropdown / select row**: same as outlined field with `expand_more_rounded` 18; label 14 in
  `textPrimary`, value 13–14 in `textSecondary` (mono when numeric).
- **Keyword / tag input**: container radius 12, 1 px border, min height 44, 6 px padding, tags as
  radius-8 chips (`#F4F4F5` fill, 1 px border, mono 13, `close_rounded` 14), inline text field 13 with
  placeholder `textMuted`.

### 3.7 Toggles, checkboxes, radios, segmented controls, sliders

- **Switch** — track 44 × 24, thumb 20, 2 px inset. On: track `primary`, thumb `onPrimary` (light:
  black track, white thumb; dark: white track, black thumb). Off: track `disabled`, thumb `background`/
  `card`. 100 ms thumb motion. Tap target ≥ 48.
- **Checkbox** — 18 × 18 visual (mockup 16), radius 4, 1.5 px border `#B0B0B0`/`#525252`; checked:
  fill `primary`, `check_rounded` in `onPrimary`; 48 px tap target via `MaterialTapTargetSize.padded`.
- **Radio** — 20 circle, 2 px border `#BBBBBB`/`#525252`; selected: border `primary` + 10 px inner dot
  `primary`. Used by scope options and plan rows.
- **Segmented control** — track radius 12, 4 px padding, fill `surface` (`#F0F0F0`/`#F4F4F5` in some
  mockups, normalize to `surface`), 1 px `border`; option radius 8, height 32–40; selected = fill `card`
  with shadow-sm and text `textPrimary` (filters/status/theme) **or** fill `primary` with `onPrimary`
  (lead-detail status control). Two styles exist; the *boxed white* style is the default for settings,
  filters and saved-list statuses, and the *filled primary* style is used for lead-detail status.
  Counts render under labels in mono 13 for the saved-list status control.
- **Slider** — track height 6, radius pill, active `primary`, inactive `disabled` (`#E4E4E7`); thumb
  20 circle, `primary`; no value bubble; min/max labels 13 in `textMuted`.

### 3.8 Sticky bars

- **Bottom action bar** — full-width, fill `background`, 1 px top border, 16 px padding, 24 px bottom
  padding (safe area), optional 13 px caption above the button, primary button 52 (radius 16) or 48–52
  with an icon. Light: top shadow `0 -4px 16px rgba(0,0,0,0.06)`; dark: none.
- **Selection action bar** — floating 14 px above the bottom nav, radius 16, fill `inverseSurface`,
  height 56, 16 px padding, left: live dot + "1 selected" in `titleSm`; right: 36 px icon buttons
  (44 tap target) for export, add-to-list, tag and delete, with `overlayHover` = `#262626` / `#E5E5E5`.
  Inverted in both themes.

### 3.9 Ads — no banner slots

**The mockups draw a 320 × 50 banner on Home, Results, Saved and Lead detail. The product has only
rewarded and interstitial ads, so that element is intentionally removed — there is no banner, native
or inline ad placement anywhere in the app.** `AdBannerPlaceholder` no longer exists, and
`test/ads_test.dart` fails if the word "banner" or that class returns under `lib/`.

What replaces it:

* **Rewarded, opt-in.** A Free user taps Find Leads, confirms in a dialog, watches a short ad, and
  only then does the search run. Pro users never see it.
* **Interstitial, at natural breaks.** Controlled by `AdPolicy` (35% chance, 2 actions, 120 s apart,
  never in the first 60 s, never within 60 s of a rewarded ad, never for Pro).

Full rules, failure handling and the AdMob swap: Section 12.

### 3.10 Mono text

JetBrains Mono with tabular figures for: phone numbers, emails, domains, file names/extensions, source
badges, counts inside chips/pills, timestamps ("Saved 2d ago"), radii and prices ("₹2,999 / year"),
version strings, and the contact rows on result cards. Never use mono for prose.

---

## 4. Screen specifications

Notation: sizes in px, `icon:name` = rounded Material icon, `mono` = JetBrains Mono. "Lead fields" lists
which parts of the `Lead` model the screen renders. Every screen is a `Scaffold` with the app bar in
`appBar` and a sticky bar in `bottomNavigationBar`; avoid `Stack` + `Positioned` for bars so safe-area
and keyboard insets work.

### 4.1 home — Search (tab, `/search`)

**Purpose.** Turn a niche + location into a search. Secondary: explain the free quota, show lead
sources, expose two quick filters, reopen recent searches.

**Navigation.** Opened at launch (tab index 0). "Find Leads" → `/results`. Filters chip → `/filters`.
Settings icon → `/settings` tab. Pro pill and locked source chips → `/pro`. Recent row → re-runs that
search and opens `/results` (in B screens it can prefill the field). Bottom nav → Saved, Settings.

**Layout, top to bottom**

1. **Tab app bar** 56: `icon:filter_center_focus_rounded` 20 + "ClientHunt" (`titleLg`, w800,
tracking −0.02); right: Pro pill (28 h, `workspace_premium_rounded` 16 filled + "Pro" 13/600) and a
40 px settings icon button (`icon:settings_rounded` 20, `textSecondary`). Bottom border.
2. **Body** — 16 padding, 16 gaps.
   - Overline row: "Find your next client" (13/500 `textSecondary`) + quota pill (24 h, `surface`,
     1 px border, `icon:bolt_rounded` 14 + "3/5 free today" 13/600 `textPrimary`).
   - Question: "Who are you looking for?" (`headlineLg`).
   - **Search card** (radius 16, `card`, border, p16, soft shadow):
     - Grouped fields (radius 12, `surface`, border, two 52 px rows, 1 px divider):
       `icon:business_center_rounded` 20 `textSecondary` + placeholder "Niche, e.g. Dentists";
       `icon:location_on_rounded` 20 + placeholder "City or area, e.g. Ahmedabad" +
       trailing `icon:my_location_rounded` 20 ("Use my location").
     - Popular niche chips (36 h, 12 gap 6, horizontal scroll, clipped): "Dentists" (selected),
       "Cafes", "Salons", "Gyms", "Real Estate", "Lawyers". Tapping fills the niche field.
   - **Sources** header: "Sources" (14/600) + right `icon:lock_rounded` 14 + "Pro sources" (13/600
     `textSecondary`). Source pills (44 h, horizontal scroll): "Maps" selected with
     `icon:check_rounded` 16, `icon:map_rounded` 18; "Instagram" `icon:photo_camera_rounded`;
     "LinkedIn" `icon:badge_rounded`; "Facebook" `icon:groups_rounded`; "X" `icon:tag_rounded` — the
     four social pills are locked (13 tap → paywall).
   - **Quick filters** (36 h, single row, horizontal): "Email" selected (`icon:mail_rounded` 16),
     "Phone" selected (`icon:call_rounded` 16), "Website" unselected (`icon:language_rounded` 16),
     "Filters" outlined with a 16 px count bubble showing "2" (`icon:tune_rounded` 16) pushed to the
     right (`ml-auto`), tap → `/filters`.
   - **Primary action**: "Find Leads" 56 h, radius 16, `primary`/`onPrimary`, `icon:search_rounded` 20,
     `button` typography, active scale 0.99. Disabled until niche and location are non-empty.
   - **Recent**: header "Recent" (14/600) + "Clear all" (13/500 `textSecondary`, tap → confirm).
     Card with 1 px dividers, rows 56: `icon:history_rounded` 20 `textSecondary`, title 13/600, meta
     11→13 `textMuted` ("42 leads · Maps · 2 days ago"), trailing `icon:chevron_right_rounded` 18.
     Mockup data: "Dentists in Ahmedabad" (42, Maps, 2 days ago), "Cafes in Mumbai" (88, Maps, 4 days
     ago).
   - ~~Ad slot~~ — **removed.** The mockup's banner is not part of the product (Section 3.9).
3. **Bottom nav** — 3 tabs, Search active.

**States.** Empty fields; niche filled only; both filled (CTA enabled); free quota exhausted (quota pill
shows "0/5" and CTA opens paywall); locked source tapped; recent list empty (hide block).

**Interactive elements.** Two text fields, location autofill button, 6 niche chips, 5 source pills,
4 quick-filter chips, Find Leads, Clear all, 2 recent rows, Pro pill, settings button, 3 nav tabs.

**Dummy data.** Quota "3/5 free today"; recent searches above; filters count "2" (Email + Phone).

**Pro-gated.** Social sources (Instagram, LinkedIn, Facebook, X). The "Pro sources" label is
informational, not a control.

**Shared components.** `AppTopBar.tab`, `ProBadge`, `AppChip`, `AppTextField` (+ group), `AppButton`,
`AppCard`, `AppBottomNav`, `SectionHeader` (Recent/Sources), `AppDialog`.

**Lead fields.** None directly (the screen produces `SearchQuery`); recent rows show result counts and
source.

**Flutter notes.** `SingleChildScrollView` over a `Column`; the body scrolls, the app bar and bottom nav
are fixed. Chip rows are `SizedBox(height: …)` + horizontal `ListView` with `ClipRect`. Two
`TextEditingController`s in a small local state object (Riverpod form state arrives in B2). CTA must sit
inside the scrolling content (the mockup scrolls it), not in a sticky bar.

**Implemented behavior (B1).** The Search tab is real UI on the A2 fakes:

- **Typeahead.** Both fields suggest from `NicheCatalog` (60 niches) and `CityCatalog` (46 cities) after two
  characters. The list is an overlay, so it never pushes the card. Enter or a tap fills the field; both values
  are normalized on submit ("dental clinic" → "Dentists", "Bombay" → "Mumbai").
- **Validation.** 2–60 characters from letters, digits, space and `. , & ' - /`. The CTA stays disabled until
  both fields pass and at least one source is selected.
- **Sources.** Maps is free; the four social pills return `SourceToggleResult.locked` for Free and open `/pro`
  with `LockReason.sourceRequiresPro`. The last selected source cannot be deselected.
- **Quick filters.** Email, Phone and Website write into the same `SearchFilters` the Filters screen returns, so
  the badge and that screen's caption can never disagree. The badge is hidden at 0: the mockup's "2" counts
  the Email + Phone defaults, not active changes.
- **Quota.** At 0 the pill reads exhausted and the CTA opens `/pro` with
  `LockReason.dailySearchLimitReached`; Pro shows "Unlimited". Home checks the quota and never consumes it.
- **Free search flow.** Find Leads → validate → quota → opt-in `AppDialog` → rewarded ad → `/results`. Pro skips
  both the dialog and the ad. No ad or a failed ad proceeds without blocking; closing early stays on Home with a
  snackbar. Home never writes a history entry; B2 does, when a search completes with at least one lead.
- **Recent.** Two rows from the history stream, hidden when empty; "Clear all" empties the list; a row refills
  the fields and runs the same flow.
- **No other ad placement.** There is no banner slot (Section 3.9) and no interstitial can fire on Home: typing,
  launching, loading, the moment after a rewarded ad and the whole Pro session all fail the policy (Section 12).

### 4.2 search_results — Results (pushed, `/results`)

**Purpose.** Scan and act on a result set fast; select for bulk actions; jump to export.

**Navigation.** Opened from home "Find Leads" or a recent row. Back → home. Card tap → `/lead`. Search
icon → in-list search field (B screens). More → sheet (sort, filter, export, select). Export → `/export`.
Filter icon → `/filters`. Smooth scroll bottom → pagination in D/E.

**Layout, top to bottom**

1. **Pushed app bar** 56: back 40 (`arrow_back_rounded` 24); title "Dentists in Ahmedabad"
   (`titleSm`, truncating) with subtitle "42 leads · Maps" (13/500 `textMuted`); actions 40:
   `search_rounded`, `more_vert_rounded`.
2. **Body on `canvas` (`#FAFAFA` / `#0A0A0A`)**:
   - **Stats strip** 48 h, `card`, border, radius 12, three equal cells split by 1 px dividers:
     `icon:group_rounded` 16 + "42" (14 PJS w700) + "Leads" (13/500 `textSecondary`);
     `icon:mail_rounded` + "31" + "Emails"; `icon:call_rounded` + "40" + "Phones".
   - **Info note**: `icon:info_outline_rounded` 16 + "Emails are unverified" (13 `textMuted`) +
     `icon:close_rounded` 16 dismiss. (Copy must become "Public contact details are unverified" to match
     rule e — see Section 8.)
   - **Filter chips** 36, horizontal: "All" selected, then "Email", "Phone", "Website", "WhatsApp",
     "Rating 4+", "Saved". Single-select, filters the list client-side.
   - **Select row** 44: checkbox + "Select all" (13/500); right: two 40 px icon buttons (radius 12,
     `card`, border) `icon:swap_vert_rounded` (sort menu) and `icon:tune_rounded` (filters).
   - **Lead cards** (radius 16, `card`, border, p14, gap 12, soft shadow):
     - Row 1: checkbox; initials tile 40 (radius 12, `surface`, border, PJS 14 w700, e.g. "SD"); name
       (`titleSm`, truncate) + "Dental clinic · Navrangpura" (13/500 `textMuted`); 32 px bookmark button
       (saved = filled `primary`).
     - Row 2: `icon:star_rounded` 14 filled + "4.8" (13/600) + "(184)" (13 `textMuted`) · 4 px dot ·
       **Source badge** "Maps" (24 h, mono 13) · dot · "Open now" 13/500 (`textPrimary`) or
       "Closes 8 PM" (`textMuted`).
     - Rows 3–5: contact lines, 14 mono, leading 20 px icon `call_rounded`/`mail_rounded`/
       `language_rounded` in `textMuted`; missing data renders italic 13 sans "No website found" /
       "No email found" in `textMuted`.
     - Row 6: four equal 44 px buttons (radius 12, `card`, border): `call_rounded`, `chat_rounded`,
       `mail_rounded`, `content_copy_rounded`. Missing channel → disabled at 40% opacity.
     - Mockup data: Shalby Dental Clinic — 4.8 (184) — Maps — Open now — +91 79 4020 1888 /
       contact@shalbydental.com / shalbydental.com. Perfect Smile Orthodontics — 4.6 (92) — Open now —
       +91 98250 44120 / dr.patel@perfectsmile.in / *No website found* (bookmarked). Smile Dental Studio
       — 4.9 (210) — Closes 8 PM — +91 79 2676 9911 / *No email found* / smilestudioahmedabad.com.
       Ahmedabad Dental Care — 4.7 (146) — Open now — +91 79 2630 1120 / care@ahmedabaddental.in /
       ahmedabaddental.in.
3. **Sticky bottom bar**: "Export Leads" (52 h, radius 16) with `file_download_rounded` 20 and a count
   pill "42" (mono 13, `#262626`/`#FAFAFA` inside the button); a 52 × 52 outlined copy-all button
   (`content_copy_rounded`); caption "CSV · Excel · PDF · VCF" (13/500 `textMuted`).
4. No bottom nav (pushed).

**States.** Loading skeleton; empty; single-select filter; all selected (bar switches to
`SelectionActionBar`); a card with missing website/email/phone; saved vs unsaved bookmark; open/closed;
Pro-only source results (rating row hidden — see Section 7).

**Interactive elements.** Back, in-list search, more, 7 filter chips, select-all checkbox, sort, filters,
per-card checkbox, card body, bookmark, 4 action buttons per card, export, copy all.

**Dummy data.** 42 / 31 / 40 in the stats strip; four cards above; export count 42.

**Pro-gated.** None on this screen itself, but social-source result sets only exist for Pro.

**Shared components.** `AppTopBar.pushed`, `StatsStrip`, `InfoNote`, `AppChip`, `AppCard`,
`InitialsAvatar`, `SourceBadge`, `RatingBadge` (inline variant), `ContactRow` (compact result variant),
`AppIconButton`, `BottomActionBar`.

**Lead fields.** name, category, area, phones, emails, website, rating, reviewCount, isOpenNow,
sources, isSaved, id.

**Flutter notes.** `CustomScrollView` + `SliverList` (cards) with the stats/notice/chips/select row in a
`SliverToBoxAdapter` or a pinned `SliverPersistentHeader` (chips are *not* sticky in the mockup — keep
them scrolling). Bottom bar via `bottomNavigationBar`. Result card is its own widget
`features/results/widgets/lead_result_card.dart` in B.

#### Implemented behavior (B2)

`/results` is the real screen (`lib/features/results/results_page.dart`), driven by the fake
`LeadSearchEngine` stream through `ResultsController`. No network, no storage, no ad SDK, no engine logic:
Lead Detail, Filters, Export and Pro are still placeholders, and Results only navigates to them.

**Route contract.** `/results` takes a `SearchRequest` as `extra`. A route with no extra (a restored
deep link) renders a calm `EmptyState` with "Back to search" instead of an error.

**State machine.** `ResultsPhase` is `searching`, `partial`, `completed`, `empty`, `failed`, `cancelled`.
`ResultsState` holds the request, the search id, the phase and stage, the source list and per-source
`SourceStatus`, the leads seen so far and the full list, the filter (chip + text), the sort, the selection,
the filtered-and-sorted `visibleLeads`, live and final counts, the error, the session-only dismissed flag for
the unverified note, the live saved ids and the `filtersChanged` flag. Counts are live while searching and
final on completion.

**Quota and history — the completion rule.** Results owns both. One `QuotaRepository.consumeOne()` and one
`SearchHistoryEntry` are written **only** when `SearchCompleted` arrives with `summary.total >= 1`, and only
for the first completion of a search id: the controller keeps `Set<String> _finalisedSearchIds` and records
the id before the writes, so a duplicate event, a late batch from a replaced run or a rebuild of the screen
cannot spend twice. `SearchCompleted` with `total == 0` becomes the empty phase and writes nothing; a failure,
a cancel or an empty result consumes nothing and writes no history. Each run uses its own search id, so a
retry is a new search and a new entry.

**Interstitial.** No ad while searching or on arrival. Leaving a **completed** search (app bar back or system
back) records one policy user action and calls
`AdCoordinator.maybeShowInterstitial(AdTrigger.resultsClosed, isBusy: false)` after the pop. Leaving during a
running search cancels it silently, shows nothing and never triggers an ad.

**Copy.** Every string comes from `app_strings.dart`. Emails and phones are unverified; the screen says
"Emails are unverified" and never claims a value was checked.

**Free cap.** Free returns at most 50 leads, Pro 200 (`Entitlements.maxResultsPerSearch`). When a completed
search's total **equals** the Free cap, a flat `InfoNote` under the stats reads "Showing the first 50 leads.
Pro shows up to 200." with a Go Pro action that opens `/pro` with
`LockReason.maxResultsRequiresPro`. Pro never sees it, and neither does a search below the cap.

**Maps-only data.** Rating, review count, Maps badge and open/closed state are hidden — not zeroed — for
leads that did not come from Maps. `ResultsSort` puts leads missing a rating or review count **last** instead
of treating them as 0, and keeps arrival order as the tie-break.

**Client-side filtering.** `ResultsFilter` (chips `all`, `email`, `phone`, `website`, `whatsApp`,
`rating4Plus`, `saved`, plus a text query) and `ResultsSort` live in `domain/results` as pure tested code.
Chips and the query combine with AND. The query matches name, category, area, phone digits, email and website
domain, case-insensitively. `saved` reads the live saved ids, so a bookmark shows up immediately.

**Filters hand-off.** `tune` opens `/filters` with the request's filters. On return, the parts that can be
applied locally (website, WhatsApp, social, no-website, minimum rating, minimum reviews, required and
excluded keywords) apply to the current leads through `matchesLocalFilters`; settings that change the search
itself (sources, depth, max results, open status, cleanup flags) show "Filters changed. Search again to
apply." with a Search again action that starts a new run — whose quota follows the normal completion rule.
Engine-level `hasEmail`/`hasPhone` are deliberately **not** re-applied: the mockup's 42 leads include two
without a phone.

**Contact rules.** Pure predicates in `domain/results/contact_rules.dart`: call needs any phone; WhatsApp
needs a **mobile** (a landline cannot receive WhatsApp, so the action is disabled at 40 % opacity, not
failed); email needs an address; copy needs a phone or an email. `primaryPhone`/`primaryEmail` prefer the
`isPrimary` contact, otherwise the first. Call, WhatsApp and Email go through the `ContactLauncher`
interface (fake in B2, platform intents in a later prompt) and answer with a snackbar from strings; Copy uses
Flutter's real clipboard and copies the primary phone and email on separate lines.

**Selection and export.** The checkbox on a card selects that lead; the select row toggles every currently
visible lead and shows "N selected" only when something is selected. The bottom bar's Export Leads passes an
`ExportArgs` (title, lead ids, scope hint, counts) — the selected ids when there is a selection, otherwise
every visible id — and the export placeholder prints it, so the hand-off is visible. The copy button opens a
menu with "Copy emails (N)" and "Copy phones (M)", disabled at 0.

**Saving.** The bookmark goes through `LeadRepositoryWriter`, which respects `Entitlements.maxSavedLeads`.
Past the cap nothing is saved and the controller emits `ResultsOpenPro(savedLeadLimitReached)`; the page
navigates, so the rule stays testable without a widget tree.

**States.** Searching with no leads: a progress card with the stage in words, one row per source
(Waiting / Searching / Done / Pro only / Blocked / Failed), "Found N so far" and Cancel, above four static
skeletons whose pulse respects the platform reduce-motion setting. Once a batch arrives, a slim one-line
header (stage, found count, thin progress bar) sits above the list and batches append without moving the
scroll offset. Completed with no leads: an `EmptyState` with Edit search and, when local filters are active,
Clear filters. Local filters hiding everything: Clear filters. Failure with no leads: per `SearchErrorType`
(no network / rate limited / source blocked / unknown) with Retry and Edit search; a failure **after** partial
results keeps the list and adds a Retry note instead.

**Leaving.** Back pops to Home. While searching, back cancels the run silently (the controller also cancels on
dispose, so a removed screen never leaves a stream running).

**Event to UI**

| Event | What the screen does |
|-------|----------------------|
| `SearchStarted` | Skeleton and progress card; per-source rows to Waiting/Searching; previous leads cleared. |
| `SearchProgress` | Stage caption and source words update; "Found N so far" and the stats strip follow. |
| `SearchPartialResults` | Batch appended by lead id (never duplicated), switch to `partial`, slim header stays above the list. |
| `SearchCompleted` (total ≥ 1) | Phase `completed`; stats and subtitle become final; quota and history written once; export enabled; cap note if at the cap; lead session finalised for B3. |
| `SearchCompleted` (total 0) | Phase `empty`; nothing spent, no history; empty state with Edit search. |
| `SearchFailed` | `noResults` → empty; `noNetwork`, `rateLimited`, `sourceBlocked`, `unknown` → error state with Retry; `cancelled` → leave; partial leads are kept with a Retry note. |
| `leave()` | `AdTrigger.resultsClosed` only when the run is not searching. |

**Performance.** The list is a `SliverList.builder` with `ValueKey(lead.id)`; each card watches only its own
selection and saved state. A widget test drives the 200-lead `large` scenario and asserts that only the visible
handful of cards is built, before and after a fling, so the list stays lazy; no frame-rate measurement was taken
on a device.

**Differences from the mockup (B2)**

| Mockup | Built | Why |
|---|---|---|
| Icon names rendered as words ("swap_vert", "group") | Real rounded icons | The mockup is a hand-drawn bug; the prompt forbids icon-name text. |
| Copy-all button only | Copy button with a menu (emails / phones) | The prompt asks for one-per-line menus with disabled zero entries. |
| Count pill inside the Export button | Count pill beside the button | Keeps the shared `BottomActionBar` primary label intact and passes 48 px targets. |
| No progress, partial, error or cap states | Progress card, slim header, four error variants, Retry note, cap note, filters-changed note | The prompt requires them; the mockup only draws the finished screen. |
| 36 px chips / 44 px select row | 40 px chips (48 px tap) and a 48 px select row | 48 px touch targets override the drawing. |
| "Public contact details are unverified" (Section 8 rule e) | "Emails are unverified" | The prompt keeps the shorter note verbatim. |
| Card is one widget in the list | Shared `LeadCard` with an action list | One card for Results and Saved; nothing is duplicated. |
| Chips and stats scroll as one block | Same, chips are **not** sticky | Matches the mockup and the prompt; the select row scrolls with them. |

**Decisions recorded during B3 housekeeping**

1. **Selection is pruned, not just hidden.** Changing the chip, the text query or the applied filters drops any selected
   lead id that is no longer visible, so the "N selected" count, the Export badge and `ExportArgs.leadIds` only ever
   describe leads the user can see. Sorting changes only the order, so it never prunes.
2. **The plan cap is enforced defensively.** `maxResults` is the engine's contract, but Results also drops anything
   past `request.filters.maxResults` in arrival order and rewrites a completion summary that claims more leads than
   the plan allowed. An engine that ignores the cap therefore cannot make the screen show 200 leads to a Free user;
   the stats strip stays consistent with the list. The 200-lead performance scenario runs as Pro with a 200 cap.
3. **A successful contact launch still shows a snackbar.** The fake launcher opens nothing, so silence made Call,
   WhatsApp and Email look like dead buttons in a build. When the real platform intents land (prompt D), the
   `launched` outcome becomes silent again — the three `launching*` strings will then be unused and go with them.
4. **The engine must enforce `hasEmail` and `hasPhone` itself (prompt D).** Results deliberately does not re-check
   them: the mockup's 42 leads include two without a phone, so a client-side re-check would hide leads the engine
   chose to return.

### 4.3 lead_detail — Lead details (pushed, `/lead`)

**Purpose.** The full lead profile: contact, outreach actions, social profiles, business facts, private
notes/tags/status/reminder, destructive actions.

**Navigation.** Opened from a result card or a saved card. Back → previous. Bookmark toggles saved.
Share → share sheet. More → menu (copy all, export single, remove). Call/WhatsApp/Email/Directions →
external intents. Save to contacts → contacts insert (D/E). Website `open_in_new` → browser. Address
`directions` → maps. Pro badge on profiles → `/pro`. Add tag → tag sheet. Reminder row → date/time
picker. "Remove lead" → confirm dialog. No ad placement (Section 3.9).

**Layout, top to bottom**

1. **Pushed app bar** 56: back; "Lead details" (`titleSm` 16/600); actions: bookmark (filled when
   saved), `share_rounded`, `more_vert_rounded`.
2. **Hero card** (`cardSubtle` in light / `card` in dark, radius 16, border, p16, 3 gap): initials tile
   64 (radius 14, `#EBEBEB`/`#262626`, border, PJS 20 w700); name "Shalby Dental Clinic" (`titleMd`);
   "Dental clinic · Navrangpura, Ahmedabad" (13 `textSecondary`); badge row (28 h): rating pill
   (`star_rounded` 16 filled + "4.8" + "(184)" muted), "Maps" pill, and "Open now" pill with a 6 px
   `primary` dot.
3. **Action row**: four 52 px buttons (radius 14, `card`, border, soft shadow): `call_rounded`,
   `chat_bubble_rounded`, `mail_rounded`, `directions_rounded` (24 icons). Below: "Save to contacts"
   48 h, radius 14, primary, `contact_phone_rounded` 20.
4. **Contact details card** (radius 16, `card`, border, header row on `cardSubtle`, rows split by
   dividers): header "CONTACT DETAILS" (13 mono/600 uppercase, tracking +0.04) + right caption
   **"Public contact details"** (13 `textMuted`; the mockup says "Direct & Verified" — replaced, see
   Section 8). Rows:
   - Phone 56: `call_rounded` 20 + label "Phone" 13 `textMuted` + value "+91 79 4020 1888" (15 mono
     w500) + copy 36 button.
   - Mobile (second number) 56: `smartphone_rounded` + "+91 98250 44120" + copy.
   - Email: `mail_rounded` + label "Email" + "contact@shalbydental.example" + copy; under it
     `icon:info_outline_rounded` 16 + "Found on a public page, not verified." (13 `textMuted`).
   - Website 56: `language_rounded` + "shalbydental.example" + `open_in_new_rounded` + copy.
   - Address: `location_on_rounded` + "Navrangpura, Ahmedabad, Gujarat 380009" (14/500, 2 lines) +
     `directions_rounded` + copy.
5. **Profiles card**: header "Profiles" (`titleSm`) + "(4 checked)" + **Pro badge** (lock + "Pro").
   Inner card radius 12 with 4 rows 48: Instagram `photo_camera_rounded` → "@shalbydental_official"
   (mono 13) + `open_in_new_rounded`; LinkedIn `work_rounded` → "company/shalby-dental";
   Facebook `public_rounded` → "Not found" (italic, row at 60% opacity); X `tag_rounded` →
   "X (Twitter)" → "Not found". Found rows sit on `cardSubtle`.
6. **Business details card**: title "Business details"; 2 × 2 fact tiles (radius 12, `cardSubtle`,
   border, p10): Rating `star_rounded` "4.8 / 5.0"; Reviews `reviews_rounded` "184 reviews"; Hours
   `schedule_rounded` "Mon-Sat, 9AM-8PM"; Status `storefront_rounded` "Open now".
7. **My notes card**: header "My notes" + `lock_rounded` 16; right "Only on this device" (13
   `textMuted`). Tag chips: "Hot lead" (outlined), "Follow up" (selected, check), "Add tag" (dashed,
   `add_rounded`). Note textarea (3 rows, placeholder "Add a note about this lead..."). "Lead status"
   label + 4-option segmented control (New selected, filled primary style): New / Contacted / Replied /
   Closed. Follow-up reminder row 44: `alarm_rounded` 18 + "Follow-up reminder" + "Not set" +
   `chevron_right_rounded`.
8. **Secondary actions**: two 44 px outlined buttons, "Copy all details" (`content_copy_rounded`) and
   "Remove lead" (`delete_rounded`). Destructive action stays monochrome; confirmation dialog carries the
   weight (title + body + destructive-styled button using `primary`, not red).
9. **No ad slot.** The mockup's banner is intentionally not built (Section 3.9).

**States.** Saved/unsaved; missing email/phone/website/address (row hidden or "Not found"); social found
vs not found; Pro vs Free (profiles unlocked vs locked); status per value; reminder set/not set; note
empty/filled; tag selected/unselected; phone/email validation states (`ValidationStatus`) shown as a
small suffix icon + label, never color.

**Dummy data.** Everything above (Shalby Dental Clinic). Email/domain use `.example` TLD on purpose —
not real data.

**Pro-gated.** Social profile values (the card is visible as a teaser, rows show "Not found"/blurred
until Pro; lock + Pro badge).

**Shared components.** `AppTopBar.pushed`, `AppCard`, `SectionHeader`, `InitialsAvatar`, `RatingBadge`,
`SourceBadge`, `AppChip`, `ContactRow`, `MonoText`, `AppSegmentedControl`, `ProBadge`, `ToggleRow`,
`AppButton`, `AppIconButton`, `InfoNote`, `AppDialog`.

**Lead fields.** name, category, area, city, state, address, phones (all, with kind), emails (all),
website, socialLinks, rating, reviewCount, isOpenNow, openingHours, sources, tags, note, status,
reminderAt, isSaved, latitude/longitude (for directions).

**Flutter notes.** One `SingleChildScrollView` + `Column`, sections as widgets under
`features/lead_detail/widgets/`. The screen is long: keep the app bar fixed and nothing else. Text
scaling must not break the 2-column fact grid — use `Wrap`/`IntrinsicHeight` rather than fixed heights
for text rows (fixed 56 only where the label is one line).

#### Implemented behavior (B3)

Built as `features/lead_detail/lead_detail_page.dart` over `LeadDetailController` (one auto-disposing
controller per lead id) and `leadByIdProvider` + `LeadRepository`. The screen is a pushed route on the
root navigator: no bottom navigation, no sticky bottom bar, everything scrolls under a fixed app bar.

**Where the lead comes from.** `leadByIdProvider(id)` resolves the current search session first, then the
saved store. The controller then merges the *saved* copy over the session copy whenever the lead is saved,
so bookmark state, status, tags, note and follow-up date follow the repository (and stay in step with
Results and, later, Saved). If the id resolves to nothing, the screen shows the not-found state instead of
an empty card.

**Save and unsave.** The bookmark toggles saved state through the shared `LeadSaveController`, so Results
and Lead Detail apply the same Free saved-lead cap and the same Pro event.

**Auto-save before a CRM edit (decided).** A lead opened from Results may be unsaved. Editing its status,
tags, note or follow-up date saves it first, then writes the edit:

1. `LeadSaveController.ensureSaved(lead)` runs first, exactly as the bookmark would.
2. If the Free cap (`entitlements.maxSavedLeads`, 50) refuses the save, **nothing is written**: the
   optimistic control reverts to its previous value, no tag/status/note change survives, and `/pro`
   opens with `LockReason.savedLeadLimitReached`.
3. A repository failure restores the previous state and shows a short snackbar. Edits are optimistic and
   show no spinner.

**Unsaving deletes private data, so it asks first.** Unsaving a lead that has any note, any tag, a status
other than New, or a follow-up date shows `AppDialog` — "Removing this lead also deletes your notes and
tags." A lead with no CRM data is unsaved in one tap with no dialog.

**"Remove lead"** appears only for a saved lead (footer button and `more_vert` menu), uses the same
confirmation, deletes the lead from the repository, pops, and shows "Lead removed" *on the screen
underneath* through the root `ScaffoldMessenger`.

**Public contact details.** The card is titled "Public contact details" (the mockup's "Direct & Verified"
is not used). It lists every phone with its `PhoneKind` label (Phone / Mobile / Landline / Toll-free),
every email, the website (with an `open_in_new` action) and the address (with a `directions` action) — no
fixed slot limit. Each row copies its own value. A phone or email row adds a muted "Found on <domain>"
line only when the `ContactPoint` carries `foundOnUrl`; under the emails the exact line "Found on a public
page, not verified." is kept. Missing values are omitted; when there is no contact information at all the
card shows one muted row, "No public contact details found".

**Profiles, Free versus Pro.** The card lists Instagram, LinkedIn, Facebook and X with neutral glyphs (no
brand logos).

- **Pro** (`socialProfilesVisible`): found rows show the handle (or the URL host when there is no handle)
  and open the link through `ContactLauncher.openUrl`; missing rows read "Not found".
- **Free**: found rows read "Found" with a lock icon and announce "Pro feature, locked"; tapping any of
  them opens `/pro` with `LockReason.socialProfilesRequirePro`. Missing rows still read "Not found".
  A Free user with no profiles at all does not see the card (nothing to tease); Pro always sees it.
- Copying or sharing a lead never includes social links for a Free user (`LeadTextFormatter.format`'s
  `includeSocialLinks: false`), so the gate cannot be bypassed through the clipboard.

**Follow-up date, never a notification.** The row is labelled "Follow-up date" and stores a date *and*
time in `lead.reminderAt`. Nothing is scheduled in B3 and the copy never promises an alert or reminder;
the row reads "Not set" until a date exists, opens the built-in date picker then time picker, and offers
"Change date" / "Clear" once set. A later logic prompt adds notifications.

**Maps-only data is hidden when missing.** The business-details card exists only when rating, review
count or opening hours exist, and it shows only the facts that do. No empty tiles, no dash placeholders.

**Interstitial.** `AdCoordinator.maybeShowInterstitial(AdTrigger.leadDetailClosed)` runs after the user
leaves — never on arrival, never with a dialog or picker open — and only if the visit contained a CRM
edit, a save or a contact action (any call / WhatsApp / email / website / directions / contacts / copy /
share). The flag comes from `LeadDetailController.leave()`, which also flushes the note first.
`recordUserAction()` is called on every CRM edit and save.

**The note is debounced.** Typing updates the draft only; 600 ms after the last keystroke the note is
written. It is also flushed immediately on back (system or app bar), on dispose, and when the app goes to
the background, so a quick exit never loses text. The field shows a character counter only past 1800 of
2000 characters, and `CrmRules` caps the text at 2000.

**Tags.** Chips with a remove x plus a dashed "Add tag" action that opens a small sheet with suggestions
from `LeadRepository.watchAllTags()` (the distinct tags across saved leads). `CrmRules` enforces 10 tags,
1–24 characters after trimming, letters/numbers/space/`-`/`_`/`&` only, and rejects case-insensitive
duplicates; each failure has its own sentence in the sheet.

**Tags are not lists.** A tag is a free-text label on one lead, shown and edited here. A list is a named
collection on Saved that leads belong to (`lead.listIds`). They are separate concepts with separate
limits, and this screen does not create or assign lists; B4 defines how lists are presented.

**Differences from the mockup (and why).**

| Mockup | Built | Why |
| --- | --- | --- |
| Header "Direct & Verified" | "Public contact details" | Nothing here is verified; the words are banned for our data. |
| Icon names rendered as text | Real rounded icons | The mockup's icon font did not load. |
| Ad slot under the footer | Removed | No banners anywhere (Section 3.9). |
| Two phones, one email | Every phone and email | The data has more than one; hiding them loses real numbers. |
| "(4 checked)" caption on Profiles | Pro badge only | "Checked" implies a verification claim. |
| Fixed 56 px contact rows | Minimum 48 px rows | Text scaling to 1.3 must not clip a two-line address. |
| No loading, not-found, or edit states | Skeleton, not-found, optimistic edits, dialogs | The mockup only showed the happy path. |
| "Follow-up reminder" + "Reminder set" | "Follow-up date" + "Follow-up date set" | No notification is scheduled yet. |
| Share opens a share sheet | `ShareService` recorder | `share_plus` is not a B3 dependency; prompt D supplies the real implementation. |
| Save to contacts inserts | Records the call on `ContactLauncher` | Contact permissions arrive with the real intents. |

**Debug.** The design gallery (`/dev/gallery`, debug builds only) gains "Lead detail samples (B3)": one
chip per `DummyData` sample lead (full data, landline only, no email, no website, Maps with long text,
social only) and a saved/unsaved toggle. Saved opens the repository copy; unsaved publishes the sample as
the current search session, which is how an unsaved result is opened. The existing "Pretend Pro
subscription" toggle covers the Free and Pro profile states.

**Decisions recorded after B3.** These were taken while building and clarifying B3 and are binding for
later prompts:

1. **Deleting a lead never triggers an interstitial.** "Remove lead" deletes and pops; it records a user
   action but `leadDetailClosed` is not requested, so a removal can never be interrupted by an ad.
2. **A failed note write keeps the draft.** When the debounced write fails the text stays in the field and
   the screen shows the failure snackbar, so nothing the user typed is thrown away on a transport error.
3. **Free users with no profiles do not see the Profiles card.** There is nothing to tease, so the card is
   omitted rather than shown empty; Pro always sees it (rows read "Not found" when missing).
4. **Copy all and Share omit social links on Free.** `LeadTextFormatter` is called with
   `includeSocialLinks: false` for a Free user, so the clipboard and the share text cannot bypass the
   `socialProfilesVisible` gate.
5. **The Pro screen (B7) must read the `LockReason` route extra.** Every paywall navigation passes a
   `LockReason` (`savedLeadLimitReached`, `socialProfilesRequirePro`, `maxResultsRequiresPro`, …). B7 has to
   read that extra and highlight the matching feature; it must not guess from the entry point.
6. **The flush-on-dispose caveat is resolved in prompt C.** Today a note typed and abandoned within the
   debounce window relies on `leave()`/dispose flush; with real storage prompt C moves the write to the
   repository's transaction and keeps the same guarantee.

### 4.4 saved_leads — Saved leads (tab, `/saved`)

**Purpose.** Lightweight on-device CRM: lists, statuses, tags, notes, reminders, bulk actions.

**Navigation.** Tab index 1. Card tap → `/lead`. Search icon → search saved leads. More → menu
(export all, manage lists, clear). List chip → filter; "New list" → create-list dialog. Status segment
→ filter. Sort → menu. View toggle → list/grid (grid deferred). Action buttons → call/chat/email.
Selection bar actions → export (`/export`), add to list, tag, delete. Pro upsell (if free limit hit) →
`/pro`.

**Layout, top to bottom**

1. **Tab app bar** 56: "Saved leads" (`titleLg`) + count pill "128" (mono 13, `surface`, border);
   right: `search_rounded` 40, `more_vert_rounded` 40.
2. **List row** (bordered bottom, on `background`): 40 h scrollable pills: "All 128" (selected),
   "Hot leads 14", "Follow up 9", "Dentists 36", "Cafes 22", and a dashed "New list" (`add_rounded`
   14). Counts in mono 13, muted when unselected.
3. **Status segmented** (5 options, track `surface`, radius 12, p4): All 128 (selected), New 42,
   Contacted 38, Replied 19, Closed 29 — label 13 (selected 700, others 500) with the count below in
   mono 13 (`textMuted`).
4. **Toolbar row** 44: checkbox + "Select all" (13/500 `textSecondary`); right: "Recent" text button
   with `swap_vert_rounded` 14, and a 32 px view toggle (`view_list_rounded`).
5. **Saved cards** (radius 16, `card`, border, p12, gap 8):
   - Row 1: checkbox (16 visual); initials tile 40 (radius 12, `#F0F0F0`/`#262626`, border); name
     (`titleXs` 15/600, truncate) + "Dental clinic · Ahmedabad" (13 `textMuted`); **StatusPill**
     (New / Contacted / Replied / Closed).
   - Row 2 (top border, 6 pt gap): tag chips 20 h radius 6 (`#FAFAFA`/`#141414`, border, 13/500
     `textSecondary`) e.g. "Hot lead", "Dentists"; right: "Saved 2d ago" (mono 13 `textMuted`).
   - Row 3: optional reminder line (`alarm_rounded` 14 + "Tomorrow, 10:00 AM" mono 13/600 + note
     preview `notes_rounded` 14 + one-line text 13); right: three 36 px outlined action buttons
     (`call_rounded`, `chat_rounded`, `mail_rounded`); missing channel disabled at 40%. Row 3's note part
     is omitted when there is no note (Apex Dental Care).
   - Selected card: 1.5 px `primary` border and a filled checkbox.
   - Mockup data: Shalby Dental Clinic (New, Hot lead/Dentists, Saved 2d ago, reminder "Tomorrow, 10:00
     AM", note "Spoke to clinic manager, requested PDF proposal", selected); Perfect Smile
     Orthodontics (Contacted, Follow up, 4d, "Sent outreach email to dr.patel, waiting for response");
     Roastery Coffee House (Replied, Hot lead/Cafes, 1w, "Owner interested in coffee bean wholesale
     supply", email disabled); Apex Dental Care (Closed, Dentists, 2w, no note); Cafe De Bella (New,
     Follow up/Cafes, 3w, "Found via Instagram outreach, needs tasting appointment").
6. **No ad slot.** The mockup's dashed banner is intentionally not built (Section 3.9).
7. **Floating selection bar** (when selection > 0): inverse pill above the nav, live dot + "1 selected",
   actions `file_download_rounded`, `playlist_add_rounded`, `sell_rounded`, `delete_rounded` (36 px
   buttons, 44 tap).
8. **Bottom nav** — 3 tabs, Saved active.

**States.** Empty (EmptyState: bookmark icon, "Nothing saved yet", body, "Find leads" → `/search`);
no results for a filter; free saved-lead limit reached (upsell card); selection 0 vs n; missing
note; missing channel; reminder overdue (icon + weight, no red).

**Interactive elements.** Search, more, list chips, New list, 5 status segments, select all, sort, view
toggle, per-card checkbox, card, 3 action buttons per card, ad action, 4 selection actions, nav tabs.

**Dummy data.** 128 saved / 42 new / 38 contacted / 19 replied / 29 closed; list counts 14/9/36/22;
five cards above.

**Pro-gated.** Unlimited saved leads/lists (free limit is 50 — see Section 6). Reaching the limit shows
`ProUpsellCard` and the save action opens the paywall.

**Shared components.** `AppTopBar.tab`, `AppChip`, `AppSegmentedControl`, `StatusPill`, `AppCard`,
`InitialsAvatar`, `AppIconButton`, `SelectionActionBar`, `EmptyState`,
`ProUpsellCard`, `AppBottomNav`.

**Lead fields.** name, category, area/city, status, tags, note, reminderAt, savedAt, phones, emails,
website, listIds.

**Flutter notes.** `CustomScrollView` with a `SliverAppBar`-free layout: app bar fixed, list chips and
status control scroll with the list (they are not sticky in the mockup). Cards are
`features/saved/widgets/saved_lead_card.dart` in B. Selection state is local in B, Riverpod in C.

#### Implemented behavior (B4)

Built as `features/saved/saved_page.dart` over `SavedController` (a non-autoDispose `NotifierProvider`,
because the shell's `IndexedStack` keeps the tab alive) and exactly one repository stream:
`Stream<SavedSnapshot> watchSaved(SavedQuery)`. `watchSavedLeads` is gone; Lead Detail, Results and this
screen all read saved state through the same query stream.

**One snapshot, so counts and cards cannot disagree.** `SavedQueryEngine.apply(allLeads, lists, query, now)`
returns the visible `leads`, `totalSaved`, `listCounts`, `statusCounts` and `matchedCount` together, and
every count on screen is read from that one snapshot:

- **Header pill = total saved leads.** Filter-independent.
- **List chip counts = leads in that list** (All = total), ignoring the status, text, tag and follow-up
  filters.
- **Status segment counts = leads matching the current list plus text, tag and follow-up filters**,
  ignoring the status filter itself (All = the sum of the four statuses).
- List chip counts stay fixed while a status/text/tag/follow-up filter is active; the status counts move
  with the list and the extra filters.

**The engine is the specification for prompt C.** `lib/domain/saved/saved_query_engine.dart` is pure and is
what the real database implementation must mirror. Text search is case- and diacritics-insensitive and
matches name, category, area, city, phone digits, email, website domain, note and tags; tags match with ANY
semantics. Sorts: recently saved (savedAt desc), name A–Z, follow-up soonest (missing dates last), status in
New → Contacted → Replied → Closed order, rating high to low (missing last). "Overdue" is relative to the
injected `now`, so tests control it.

**Limits.** Free: at most 50 saved leads and 3 lists; Pro is unlimited. Data over a limit is never deleted
or hidden (the 128-lead Free scenario shows all 128); only adding is blocked.
`SavedLimitState` (`unlimited`, `ok`, `nearLimit`, `atLimit`, `overLimit`) drives an `InfoNote` that only
Free sees:

| State | Copy | Dismissible |
| --- | --- | --- |
| 45–49 | "N of 50 saved leads used" + Go Pro | Yes, for the session |
| exactly 50 | "Free plan limit reached (50 saved leads). Remove leads or go Pro to save more." | No |
| above 50 | "You have more saved leads than the Free plan allows. They are all kept, but you can't save new ones until you are under 50 or go Pro." | No |

Creating a fourth list on Free never creates it: `FeatureGate.canCreateList` refuses and `/pro` opens with
`LockReason.listLimitReached`.

**Lists are not tags.** A list is a named collection the lead belongs to (the chip row, `LeadList`, several
leads per list); a tag is a free-text label on one lead (the card chips, at most 10, `CrmRules`). "Hot
leads" and "Follow up" are lists in the dummy data, while card chips such as "Hot lead" are tags — the
mockup mixed the two and that is why the same words appear in both places.

**Selection.** Long-press or a checkbox starts selection; tapping the card still opens Lead Detail. Select
all applies to visible leads only. Changing list, status, text, a tag or the follow-up filter prunes the
selection to what is visible; changing sort or density does not. Selection survives tab switches, and is
in memory only. System back clears the selection first, then closes inline search, then leaves the app
(`PopScope` with `canPop: !hasSelection && !isSearchMode`).

**Bulk actions, deletes and ads.** Every bulk action, list creation and lead deletion calls
`AdPolicy.recordUserAction()`; an interstitial is never shown from Saved. Bulk writes are optimistic with
rollback and a snackbar on failure, and success messages state the numbers ("Added 12 leads to Hot leads.
2 skipped."). Bulk add-to-list skips leads already in the list or already at the tag cap, and `BulkResult`
reports both counts. Lead deletion always confirms with
"Delete N leads? Their notes and tags are deleted too. This can't be undone." and has no undo. Deleting a
list asks first and never deletes its leads; only membership goes.

**Contacts.** Call, WhatsApp and email go through `ContactRules` + `ContactLauncher` and the existing
result snackbars; channels the rules disable are shown at 40% and inert. After a launched action on a lead
whose status is New, "Mark as contacted?" offers "Mark", which sets Contacted. Status is never changed
silently.

**Sort, filters, density, search.** The toolbar carries select all, the sort button, a filter button with a
badge counting extra filters, and a density toggle. The filter sheet has tag chips (ANY), a follow-up
segment (Any / Has follow-up / Overdue), Reset and Apply. Search is inline (the title becomes an autofocus
field with clear and close, 250 ms debounce). Density is comfortable or compact (in memory until prompt C).
The compact row is about 64 px: checkbox, initials, name, "Category · Area" and status, nothing else.

**States.** Four-card skeleton while loading (static blocks with a subtle pulse that honours reduce motion,
no shimmer), no-saved-leads empty state ("Nothing saved yet" / "Save leads from your results to build your
pipeline" / "Start a search" switches to the Search tab), filtered-or-search empty ("No leads match" +
clear), and empty selected list ("This list is empty").

**Differences from the mockup (and why).**

| Mockup | Implementation | Why |
| --- | --- | --- |
| Dashed ad slot under the app bar | Removed | No banner ads, ever |
| 40 px icon buttons, 44 px toolbar, 36 px card actions, small 13 px labels | 48 px targets everywhere, card actions 44 px visible inside a 48 px hit area, minimum 13 px text | Accessibility minimums |
| List chip row fades out with a CSS gradient mask | Row clips at the edge with no fade | Gradients are banned |
| Five-segment status control at every width | Segmented at 420 dp and above (text scale ≤ 1.15); narrower or larger text uses a scrolling pill row | Five 13 px labels cannot fit their fifth of the track before 420 dp ("Contacted" is 68 px; the segment gives `(width − 40) / 5 − 8`), so this is the no-clipping fallback |
| Sort button always shows its text | Text at 380 dp and above; icon-only with the current sort in the tooltip below | Same toolbar fit; the label came from 13 px text |
| Cards show three tag chips | At most two, then "+N" | Keeps the row inside the card at 320 dp |
| Card reminder and note share row 3, actions on the right | Follow-up line, one-line note preview, then three equal contact buttons | 48 px targets cannot share a row with two text blocks |
| "Saved 2d ago" on the tag row | Its own muted line under the tags | Monochrome layout, no second border row |
| Overdue reminder in red | Overdue by icon + bold weight only ("Overdue · Mon, 24 Nov") | Strictly monochrome |
| View toggle (list/grid) | Density toggle comfortable/compact | Grid is deferred; density is what B4 needs |
| Free limit shown as a `ProUpsellCard` | `InfoNote` with the exact copy above and a Go Pro action | The decided limit-note rules |
| Selection actions 36 px | 44 px icon buttons in the inverted bar | 48 px hit area |
| More menu: export all, manage lists, clear | Select all, Export visible, Clear filters (only when a filter is active) | Prompt B4 menu |
| Search opens a saved-search screen | Inline search field over the title | Prompt B4 |
| Five dummy cards with those exact names | Dummy data keeps the 128 count and 42/38/19/29 split, four lists 14/9/36/22, tags, notes and follow-up dates | Prompt B4 data rules |

**B4 decisions recorded (B5).** These are the B4 judgments this build depends on:

- The status control is segmented only at 420 dp and above with text scale ≤ 1.15; every narrower width
  uses the scrolling pill row, because five 13 px labels cannot fit their fifth of the track before then.
- The sort button shows its label from 380 dp up and collapses to an icon whose tooltip names the current
  sort below that.
- Density (comfortable/compact) is in memory only; prompt C persists it with the rest of the saved state.
- `SavedController` is not auto-disposed: the shell's `IndexedStack` keeps the tab alive, and disposing it
  would drop the query, selection and density on every tab switch.
- `SavedQueryEngine.apply` is the specification the real database implementation in prompt C must mirror:
  same filters, same sort orders, same facet counts. Prompt C must move filtering, counting and sorting
  into SQL; the current engine re-runs over every saved lead on each query change, which is acceptable at
  1000 leads in a fake store and is not acceptable as a final design.

### 4.5 search_filters — Filters (modal/pushed, `/filters`)

**Purpose.** Precise pre-search tuning so the lead engine does less work: contact presence, quality
thresholds, keyword include/exclude, geography, depth and result count, cleanup rules.

**Navigation.** Opened from home's "Filters" chip (and from results' tune icon). Close (X) → discard.
"Reset" → defaults. "Apply filters" → returns to home and updates the active count. "No website" locked
row → `/pro`. Deep depth and 200 results locked → `/pro`.

#### Filters contract (B5)

**Return contract.** `AppNavigator.openFilters(context, initial:, sources:)` returns
`Future<SearchFilters?>`. `null` means the screen was closed or the changes were discarded; a value means
Apply was pressed and it is the (sanitized) draft. The route extra is always a `FiltersArgs` carrying
`initial` and `sources`; callers never pass or receive anything else. Home and Results both pass their
current filters and their current sources.

**One definition of defaults, one count.** `SearchFilters.defaults` is the only defaults value;
`SearchFilters.fromSettings` derives the same value from `AppSettings` (Home and the Filters screen both
call it), and `SearchFilters.activeFilterCount` is the only count. The Home badge, the Results screen, the
Filters caption and Reset all use it, so Reset always lands on `activeFilterCount == 0` and on the same
object Home starts with (email and phone on, everything else off or at its default).

**Country.** `SearchFilters.country` is nullable: `null` means "use the app default country". Supported
countries are a const list with one entry, India; the row shows that name, is not interactive, and carries
the muted caption "More countries coming soon". Adding a country later is one line in that list. The
catalogs, phone rules and validation target India.

**Applicability.** Rating, minimum reviews and Open now only apply to Maps leads. When the sources passed
in do not include Maps, or include any non-Maps source, a flat `InfoNote` at the top of Business quality
reads "Rating, reviews and Open now only apply to Maps leads." The controls stay usable.

**Pro locks.** Every lock comes from `FeatureGate`, never a plan check written inline:

| Control | Free | Reason when locked |
| --- | --- | --- |
| Max results 25 / 50 | Open | — |
| Max results 100 / 200 | Locked | `maxResultsRequiresPro` |
| Depth Deep | Locked | `deepSearchRequiresPro` |
| No website | Locked | `noWebsiteFilterRequiresPro` |

A locked control renders at 40% opacity with a lock icon and a Pro badge, stays tappable, and opening it
pushes `/pro` with that reason without touching the draft. Returning from the paywall leaves the draft
exactly as it was; if the plan changed meanwhile (the debug Pro toggle), the locks update live because the
gate is watched, not copied at open.

**Sanitize on open.** `sanitizeForPlan(initial, gate)` runs on the draft only and the initial is kept for
the change check: a locked `maxResults` becomes the highest unlocked option at or below it (200 on Free
becomes 50), a locked Deep depth becomes Fast, and a locked "No website" becomes off. A lapsed
subscription therefore opens on a usable screen instead of showing a draft the plan cannot run.

**requiresNewSearch table.**

| Change | Applied locally | Needs a new search |
| --- | --- | --- |
| hasEmail, hasPhone | | yes (the engine owns these constraints) |
| hasWebsite | yes | |
| hasWhatsApp, hasSocial | yes | |
| noWebsite | | yes |
| minRating, minReviews | yes | |
| openStatus | | yes |
| mustInclude, exclude | yes | |
| depth, maxResults | | yes |
| radiusKm, country | | yes |
| dedupe, skipSaved, removeInvalidPhones, groupByCity | | yes |
| sortBy | yes (Results re-sorts what it has) | |

When a returned value contains both kinds, Results applies the local ones to the leads already received
and shows "Filters changed. Search again to apply." for the rest. `hasEmail` and `hasPhone` are in the
new-search column deliberately: B2's local filter never re-checked them.

**Layout, top to bottom** (body on `canvas`, 16 padding, 12 gaps)

1. **Pushed app bar (close variant)**: `close_rounded` 24 in a 40 px button; "Filters" (`titleMd`);
   right text action "Reset" (14/500 `textSecondary` → `textPrimary`).
2. **Section cards** (radius 16, `card`, border, p16, soft shadow), each with `SectionHeader`
   (16–18 px icon + title `titleSm` 14/600):
   - **Contact** (`mail_rounded`): rows 48 with label 13/500 and a **switch** on the right. "Has email"
     **on**, "Has phone" **on**, "Has website" off, "Has WhatsApp number" off, "Has social profile
     link" off, "No website" off with an inline **PRO** badge (fill `primary`, lock 14, text 13) and a
     60% opacity disabled switch.
   - **Business quality** (`star_border_rounded`): "Minimum rating" + 5 `OptionPill`s (36 h, radius 8,
     mono 13): Any / 3.0+ / 3.5+ / **4.0+ (selected)** / 4.5+. "Minimum reviews": Any / **10+
     (selected)** / 50+ / 100+. "Status" + 2-option segmented: **Any (selected)** / Open now.
     ("Recently active" was removed — see Section 9.)
   - **Keywords** (`tag_rounded` or `sell_rounded`): "Must include" TagInput with chips "implants",
     "family" + inline placeholder "Type keyword..."; "Exclude" TagInput with "supplies", "training".
     Chips are radius 8, mono 13, fill `#F4F4F5`/`#262626`, `close_rounded` 14.
   - **Area** (`location_on_rounded`): "Country" select showing "India" (`public_rounded` 16 +
     `expand_more_rounded`); "Radius" label + value pill "25 km" (mono 13, `surface`, border) on a
     slider 1–100 km at 25, with 13 px min/max labels "1 km", "50 km", "100 km".
   - **Results** (`assignment_rounded`): "Search depth" with two `RadioTile`s — **Fast** (selected,
     2 px `primary` border, `cardSubtle`, radio selected, subtitle "Listing details only") and **Deep**
     (normal border, 80% opacity, radio empty, PRO badge, subtitle "Also scans websites for emails").
     "Max results": 25 / **50 (selected)** / 100 / 200 with a lock icon and 70% opacity. "Sort by"
     select showing "Relevance" (`expand_more_rounded`).
   - **Cleanup** (`delete_rounded`): rows 48 with switches: "Remove duplicates" **on**, "Skip leads I
     already saved" **on**, "Remove invalid phone numbers" **on**, "Group by city" off.
3. **Sticky bottom bar**: caption row centered, `tune_rounded` 14 + "5 filters active" (mono 13
   `textMuted`); "Apply filters" 52 h, radius 16, primary, `check_rounded` 20.
4. No bottom nav.

**States.** Each toggle on/off; every pill/segment selected state; locked rows (Pro); empty keyword
inputs; radius extremes; active filter count 0 ("No filters active"); apply returns.

**Interactive elements.** Close, Reset, 6 contact switches, 5 rating pills, 4 review pills, 3 status
segments, 2 tag inputs with removable chips, country select, radius slider, 2 depth radios, 4 result
pills, sort select, 4 cleanup switches, Apply.

**Dummy data.** The defaults above (rating 4.0+, reviews 10+, 50 results, 25 km, keywords).

**Pro-gated.** "No website" filter, Deep search depth, 200 results.

**Shared components.** `AppTopBar.pushed` (close), `AppCard`, `SectionHeader`, `ToggleRow`,
`AppSegmentedControl`, `OptionPill`/`OptionPillRow`, `RadioTile`, `TagInput`, `AppChip`, `ProBadge`,
`AppButton`/`BottomActionBar`.

**Lead fields.** Everything it filters on: emails, phones, website, whatsApp, socialLinks, rating,
reviewCount, isOpenNow, name/category (keywords), city/country, lat/lng (radius), plus engine options
(depth, maxResults, sortBy, dedupe, skipSaved, removeInvalidPhones, groupByCity).

**Flutter notes.** `Scaffold` + scroll view + `bottomNavigationBar` (sticky Apply). Dismissing returns
`SearchFilters?` — use `Navigator.pop(context, filters)` so the caller decides whether to apply. Radius
slider uses the themed `Slider`; keep the value pill in sync.

#### Implemented behavior (B5)

Built as `features/filters/filters_page.dart` over `FiltersController`
(`NotifierProvider.autoDispose.family<FiltersState, FiltersArgs>`), with every rule in the pure
`lib/domain/filters/filter_rules.dart` so both the screen and Results share one table.

**Draft, defaults and the changed check.** The controller keeps `initial` (the filters the screen opened
with) and a `draft`; only `draft` is edited. Apply is enabled only while `draft != initial`, so opening the
screen and pressing Apply without edits is impossible. `SearchFilters.defaults` is the only defaults value
and `SearchFilters.fromSettings(AppSettings, maxResultsCap:)` derives it from the stored settings; Home and
Filters both call it, so Reset lands exactly on the filters Home starts from and the caption reads "No
filters active". Reset is disabled when the draft already equals the defaults.

**Plan changes and sanitizing.** On open, a draft holding values the current plan cannot use is sanitized
(200 results → the plan cap, Deep → Fast, "No website" → off) while `initial` is left untouched, so the
screen shows the difference and Apply becomes enabled. Locks are recomputed from `FeatureGate` whenever the
entitlements change; the draft is never rebuilt from `initial`, so someone upgrading from the paywall keeps
their edits and the locks simply disappear.

**Locks.** Every locked control dims to 40%, carries a lock icon and a Pro badge, and is tappable: tapping
it opens `/pro` and reports why (`maxResultsRequiresPro`, `deepSearchRequiresPro`,
`noWebsiteFilterRequiresPro`). The controller emits the reason *before* mutating, so a locked tap can never
change the draft.

**Keywords.** Two lists, at most 10 each. A keyword is 2–30 characters of letters, numbers, spaces, `-`, `&`,
`'` and `.`, normalized to collapse whitespace; duplicates are case-insensitive, and the same word cannot
be in both lists — the error on the second list names the first. Errors sit under their input and the first
character of typing clears them; the counter shows `n of 10`.

**What needs a new search.** `FilterRules.requiresNewSearch(before, after)` is the one table:

| Fields | Effect when changed from Results |
| --- | --- |
| `hasEmail`, `hasPhone`, `noWebsite`, `openStatus`, `depth`, `maxResults`, `radiusKm`, `country`, `dedupe`, `skipSaved`, `removeInvalidPhones`, `groupByCity`, `sortBy` | Applied immediately where visible, and Results shows "Filters changed. Search again to apply." because only the engine can honour them |
| `hasWebsite`, `hasWhatsApp`, `hasSocial`, `minRating`, `minReviews`, `mustInclude`, `exclude` | Applied to the current leads immediately; no note; no re-run |

A mixed change does both: the local part re-filters the list and the note appears for the rest. `sortBy`
counts as engine work only because Results would otherwise re-order a list the engine is about to replace.

**Country and radius.** `country == null` means "the app default" and does not count as an active filter.
The supported list is a constant with one entry (India), so the row is a non-interactive value with the
caption "More countries coming soon". Radius is 5–100 km in 5 km steps, default 25, drawn with the themed
`Slider` plus a live value pill and slider semantics (label, value, increased/decreased values and actions).

**Maps-only note.** The Business quality section explains that rating/review filters need Maps data; the
note is shown only when the request includes at least one non-Maps source.

**Closing.** The pushed app bar uses the close variant (tooltip "Close"). Closing with changes asks
"Discard changes?" / "Your filter changes won't be applied." with "Keep editing" and "Discard"; closing
without changes pops immediately. Both the system back gesture and the X go through the same guard
(`PopScope` + a controller event), and Apply pops with the draft.

**Widgets.** `OptionPillRow` gained `OptionPillOption.isLocked` and `onLocked` (dim, lock icon, semantic
"…, Pro feature, locked", 48 px hit area) and `BottomActionBar` gained a `captionIcon`, so the sticky bar
shows the filter count with an icon as specified.

**Differences from the mockup (B5).**

| Mockup | Implementation | Why |
| --- | --- | --- |
| Rating pills `4.0+`, reviews `10+` preselected | "Any" for both by default | The prompt's single-defaults rule; Home's defaults have no quality floor |
| Country row opens a picker | Static value with "More countries coming soon" | Only India is supported in B5 |
| Keyword list with placeholder chips | `TagInput` chips plus a `n of 10` counter and an inline error line | Validation is part of the prompt |
| Slider min/max labels beside the track | Value pill in the row heading and slider semantics | Keeps the track full width at 320 dp without 13 px labels under it |
| Locked rows are plain disabled switches | Dimmed, locked, badged **and** tappable into `/pro` | Prompt: locks must open the paywall, not dead-end |
| Apply always enabled | Enabled only when the draft differs from the filters it opened with | Prompt decision |

**Verification (B5).** `flutter analyze` reports no issues; `flutter test` passes 517 tests, including 20
controller tests, 22 screen tests (320/360/390/411 dp at 1.3 text), Results split tests and six Filters
goldens (`filters_default`, `filters_active`, `filters_free_locked` in light and dark). Not checked: a real
device/emulator run and a visual review against the mockup images.

**Decisions confirmed after B5.**

1. **`sortBy` needs a new search.** Results cannot re-order a list the engine is about to replace, so a
   sort change from Filters is treated as engine work: the note appears and the list is left alone until
   the next run. It is listed in `FilterRules.requiresNewSearch`.
2. **Defaults come from settings, not constants.** `SearchFilters.defaults` is still the one literal
   default, but the effective defaults Filters compares against are derived through
   `SearchFilters.fromSettings(AppSettings, maxResultsCap)` — the same call Home uses. When the Settings
   screen lands (B8), a changed default must therefore reach Home, the Filters reset state and
   `activeFilterCount` at once, with no second copy of the numbers.
3. **`.` and `'` are literal keyword characters.** The engine (prompt D) must escape or quote them in its
   query; they are not wildcards and not a prefix/suffix operator in this app.
4. **One close guard.** The `PopScope` system-back path and the close icon both call the controller's
   `requestClose()`, so the discard dialog, the discard action and the no-change pop cannot drift apart.

### 4.6 export_leads — Export (pushed, `/export`)

**Purpose.** Configure and run a lead export: scope, format, columns, file name, cleanup, quick copy.

**Navigation.** Opened from results' sticky "Export Leads", from saved's selection bar, or from
settings' "Export all saved leads". Close (X) → discard. "Export as CSV" (label follows selected
format) → runs export and opens the system share sheet. Share icon → share without saving. Quick copy →
clipboard + snackbar.

**Layout, top to bottom** (body on `canvas`, 16 padding, 12 gaps)

1. **Pushed app bar (close variant)**: `close_rounded`; "Export leads" (`titleMd`); empty right slot.
2. **"What to export" card**: uppercase overline 13/600 `textSecondary`; four scope rows 48 with radios:
   **All leads 42 (selected)**, "Selected only 0", "Only with email 31", "Only with phone 40" — counts
   right-aligned in mono 13/600 (muted for unselected).
3. **"Format" card**: 2 × 2 `SelectableTile`s 72 h (radius 12): **CSV** (selected: 1.5 px `primary`
   border, `surface` fill, check circle) with `description_rounded` in a 36 px tile and subtitle ".csv";
   Excel (`.xlsx`, `table_chart_rounded`); PDF (`.pdf`, `picture_as_pdf_rounded`); VCF (".vcf,
   contacts", `contact_page_rounded`). Subtitle in mono 13 `textMuted`.
4. **"Columns" card**: header + "Select all" text action; wrapped chips 36: selected (fill `primary`,
   `check_rounded` 16) "Name", "Phone", "Email", "Website", "Address"; unselected (border `#DCDCDC`,
   text `textSecondary`) "Category", "Rating", "Reviews", "Source", "Social links", "Notes", "Tags",
   "Status".
5. **"File name" card**: outlined field 48, radius 12, border `#CCCCCC`: `description_rounded` 16 muted +
   "dentists-ahmedabad-leads" (mono 14/500) + right suffix ".csv" (mono 13 `textMuted`).
6. **"Cleanup & Formatting" card**: rows 48 with switches: "Remove duplicates" **on**, "Skip leads
   without contact info" off, "Add header row" **on**.
7. **"Quick copy" card**: two 48 px outlined buttons — `mail_rounded` + "Copy emails" + count pill "31",
   `call_rounded` + "Copy phones" + "40"; caption "Copies one per line, ready to paste."
8. **Summary line**: `info_outline_rounded` 16 + "42 leads · 5 columns · CSV · about 12 KB" (mono 13
   `textSecondary`).
9. **Sticky bar**: 52 × 52 outlined share button (`share_rounded`) + "Export as CSV" (52 h, radius 12,
   primary, `file_download_rounded` 20).
10. No bottom nav.

**States.** Scope per value (Selected only disabled at 0); each format selected; columns on/off;
file-name editing (extensions follow format); cleanup toggles; export in progress (button loading at 40%
opacity); no data (EmptyState).

**Interactive elements.** Close, 4 scope radios, 4 format tiles, 14 column chips, Select all, file-name
field, 3 cleanup switches, 2 quick-copy buttons, share, export.

**Dummy data.** 42 / 0 / 31 / 40 scopes; 31 emails, 40 phones; file name; 12 KB estimate.

**Pro-gated (confirmed in B6).** All four formats are available on Free and Pro. `Entitlements.exportFormats`
contains all four on both plans and the screen asks `FeatureGate.canExport`, never comparing formats itself.
The mockup's "non-CSV is Pro" and "unlimited exports" note was a placeholder; the only Pro gate on this
screen is the **Social links** column. The VCF format depends on phone extraction.

**Shared components.** `AppTopBar.pushed` (close), `AppCard`, `RadioTile`, `SelectableTile`, `AppChip`,
`AppTextField`, `ToggleRow`, `AppButton`, `AppIconButton`, `InfoNote`, `BottomActionBar`.

**Lead fields.** All exportable columns: name, phone(s), email(s), website, address, category, rating,
reviews, source(s), social links, notes, tags, status. Scope depends on hasEmail/hasPhone.

**Flutter notes.** Format and column chips must wrap (`Wrap`, spacing 8) rather than scroll. Keep the
total estimated size as a derived placeholder until the engine exists. File writing/sharing is prompt E.

#### Implemented behavior (B6)

Built as `features/export/export_page.dart` over `ExportController`
(`NotifierProvider.autoDispose.family<ExportState, ExportArgs>`), with every rule in the pure
`lib/domain/export/` library. Results and Saved still own their lists: they hand over ids, never lead
objects — `leadIds` is the visible pool in display order and `selectedIds` the subset that is still visible.
The screen resolves ids through `LeadResolver` (session first, saved store second), so an unsaved result
exports exactly as its card showed, a saved lead still opens after a restart, and an id that exists in
neither produces the empty state instead of an error.

**One plan for every number.** `ExportPlanner.plan` applies scope, cleanup, columns and escaping once and
returns an `ExportPlan` holding the included leads, the rows, the unique contact lists and the estimate.
The scope counts, Quick copy counts, summary and file that the service writes all come from that plan, so
the screen cannot promise a different file from the one produced.

**Scope.** All leads, Selected only, Only with email, Only with phone. Selected only is disabled at zero and
the controller refuses it; the screen opens with Selected only when the caller passed a selection, otherwise
All leads. Scope is never remembered between visits, because it follows the selection.

**Cleanup order.** Remove duplicates (default on) runs first, keeping the first lead of each
`LeadSignature` — primary phone's last ten digits, else the lowercased primary email, else website domain
plus lowercased name. Then Skip leads without contact info (default off). Add header row (default on) is
applied only to CSV and Excel; the toggle is disabled with the subtitle "CSV and Excel only" for PDF and
VCF. The planner reports both dropped counts for tests, though the B6 screen does not surface them.

**Columns.** Name, Phone, Email, Website, Address (default on), Category, Rating, Reviews, Source, Social
links, Notes, Tags, Status. Multi-value cells join with `; `, Source joins names with `, `, and the last
remaining column cannot be unchecked (a short message explains why). Social links is Pro only: on Free its
chip carries a lock and opens `/pro` with `LockReason.socialProfilesRequirePro` without changing the
selection. VCF ignores the chips, always writes name, phones, emails, website and address, shows
"Contacts include name, phones, emails, website and address." and keeps the chip selection in memory for
switching back.

**Spreadsheet safety.** For CSV and Excel, a text cell beginning with `=`, `+`, `-`, `@`, tab or CR gets a
leading apostrophe. A whole-cell phone number is exempt (it may start with `+`), and Rating/Reviews are
exempt because they are numbers. PDF and VCF are not formula engines, so they keep the raw value.

**File name.** Suggested from the query plus today's date through an injectable clock, e.g.
`dentists-ahmedabad-leads-2026-11-29`; filler words ("in", "the", …) are dropped and an existing `-leads`
is not doubled. The extension is drawn as a fixed muted suffix, typing a matching extension is stripped, and
the base name is validated (trimmed 1–60 characters, no `/ \ : * ? " < > |` or control characters, no
leading/trailing dot or space, no Windows device names). Errors use plain 13 px text with an info icon,
never red, and Export stays disabled until the name is usable.

**Summary and Quick copy.** "42 leads · 5 columns · CSV · about 12 KB" comes from the plan and the
`ExportSizeEstimator`; VCF omits the columns segment. Sizes below 1 KB read "under 1 KB". Quick copy writes
distinct emails or phones (one per line, deduplicated case-insensitively for emails and by digits for
phones), is disabled at zero and confirms with "Copied". The legal caption reads "Exports contain contact
details found on public pages. Use them in line with the laws that apply to you."

**Running an export.** The primary button is labelled from the format ("Export as CSV"); it shows a spinner,
disables both actions and keeps the screen open while `ExportService.export` runs. Success shows "Exported N
leads as <file>" with a Share action; failure shows the failure copy with "Try again" and keeps every
setting. The share icon writes the file and opens the share sheet immediately. Both a successful export and
a success followed by sharing count as one completed user action, and both make leaving eligible for
`AdTrigger.exportFinished` through `AdCoordinator` (Pro never sees it). Arriving and leaving without an
export never shows an interstitial, and no ad ever runs during an export.

**Session preferences.** Format, columns and the three cleanup switches live in `ExportPreferences` for the
session; the file name is suggested fresh every visit and the scope follows the new selection.

**Differences from the mockup (B6).**

| Mockup | Implementation | Why |
| --- | --- | --- |
| Two Quick copy buttons side by side with separate count pills | Two full-width secondary buttons labelled "Copy emails (31)" and "Copy phones (40)" | At 320 dp with 1.3 text the pair cannot keep a 13 px label and a pill without truncating; the count stays visible in the label |
| Add header row looks available for every format | Disabled for PDF and VCF with "CSV and Excel only" | The prompt scopes the header row to CSV and Excel |
| Source column unspecified | Enum-order source names joined with `, ` | Deterministic and readable in one cell |
| Format cards advertise a Free/Pro split elsewhere in the app | All four formats selectable on both plans | Confirmed entitlement set |

**Decisions confirmed after B6.**

1. **The dedupe signature moved to the domain.** `LeadSignature` is shared by the export planner and the
   fake repository's `existsBySignature`; the planner keeps the first lead, the repository keeps its
   "already saved" semantics unchanged.
2. **A share counts as an export.** The share icon writes a file before opening the sheet, so it records one
   user action and makes the exit interstitial eligible exactly like the primary button.
3. **`leave()` returns a bool, not an ad event.** The page pops first and then asks the coordinator, so an
   interstitial never covers the closing screen and the controller holds no navigator.
4. **VCF leaves the column set untouched.** The plan substitutes the five contact fields, so switching back
   to CSV/Excel restores the user's chips without a second piece of state.

**Verification (B6).** `flutter analyze` reports no issues. `flutter test --exclude-tags golden` passes 531
tests, including 23 domain export rules, 17 controller tests and 20 screen tests (320/360/390/411 dp at 1.3
text); the whole golden suite passes 57 images, 10 of them Export (`export_default`, `export_selection`,
`export_vcf`, `export_empty`, `export_exporting`, each in light and dark). Planning 1000 leads with the five
default columns, de-duplication and cleanup took 10–11 ms in the domain test. Not checked: a real
device/emulator run, or a side-by-side visual review against the mockup images beyond the generated goldens.

**Decisions recorded after B6**

1. **All four formats on both plans.** CSV, Excel, PDF and VCF are free; the only
   Pro-gated export column is **Social profiles and social links**. The mockup's
   "non-CSV formats are Pro" and "without limits" claims are retired.
2. **The header row is a CSV/Excel option only.** PDF and VCF never write one,
   and the switch is disabled with an explanation on those formats.
3. **The de-duplication signature is shared.** `LeadSignature` is used by the
   Export planner and by `FakeLeadRepository.existsBySignature`, so "skip leads I
   already saved" cannot disagree with Export's "Remove duplicates". Prompt D's
   engine owns the real merge, including switchboard numbers; the app-level
   signature is a UI/export rule, not a claim that two businesses are one.
4. **Sharing counts as an export.** A successful share increments the completed
   action counter and makes leaving the screen eligible for the normal exit
   interstitial (the policy still decides). Supplying a file is the action.
5. **Quick copy follows the plan.** The unique email and phone lists are built
   from the leads the current scope, de-duplication and cleanup keep — not from
   the raw pool.

**HARD REQUIREMENT for the export writers (prompt E).** In addition to the
formula protection (`'` prefix for cells starting `= + - @`, tab or CR), every
writer must apply **RFC 4180 CSV quoting**: a field containing a comma, a double
quote or a line break is wrapped in double quotes, and an embedded double quote
is doubled. Excel/PDF/VCF writers consume the same `ExportTable`; none may
re-implement row building. Without RFC 4180 quoting, notes or tags containing
commas silently shift columns.

### 4.7 go_pro — ClientHunt Pro paywall (pushed, `/pro`)

**Purpose.** Convert to Pro: three plans, what is included, Free vs Pro, social proof.

**Navigation.** Opened from the Pro pill, locked sources, locked filters, saved-limit upsell, settings'
"Go Pro". Close (X) → back. "Restore" → restore purchases. "Continue" → purchase flow (prompt E).
Footer links → legal/restore.

**Layout, top to bottom**

1. **Pushed app bar (close variant)**: `close_rounded` 24; right text action "Restore" (14/600
   `textSecondary`). No title.
2. **Hero** (centered): 48 px tile (radius 14, `primary` fill, `workspace_premium_rounded` 28 in
   `onPrimary`); "ClientHunt Pro" (`headlineMd`); "Find more leads, from more places." (14
   `textSecondary`).
3. **Plan stack** (gap 8), rows min height 72, radius 16, p14, full-width tappable:
   - **Yearly — selected**: 2 px `primary` border, `card` fill, soft shadow (light). Radio selected
     (20, 2 px border, 10 px inner dot); "Yearly" (`titleXs` 15/700) + **"Best value"** filled badge
     (primary, 13/600 uppercase) + **"Save 16%"** outlined badge; second line "About ₹250 / month"
     (13 `textSecondary`); right: "₹2,999 / year" (mono 14/600).
   - **Monthly**: 1 px border, `cardSubtle`; "Monthly" + "Billed every month"; "₹299 / month".
   - **Weekly**: "Weekly" + "Billed every week"; "₹99 / week".
   (Prices are INR; the glyph is ₹. The plan rows are the radio group — only one selectable.)
4. **"Included in all plans"** card: header with `workspace_premium_rounded` 22; 8 features, each
   `check_circle_rounded` 20 primary + text 14 `textSecondary`:
   "Search Instagram, LinkedIn, Facebook and X" · "Deep search that scans websites for emails" ·
   "Up to 200 results per search" · "Unlimited saved leads and lists" · "Find businesses with no
   website" · "Export to CSV, Excel, PDF and VCF without limits" · "Ad-free experience" ·
   "Priority support". Then a separated row: `lock_rounded` 18 + "AI to organize, format and verify
   leads" + outlined pill "Coming soon" (13).
5. **"Free vs Pro comparison"** card (`balance_rounded` 20): table, header "Feature / Free / Pro"
   (13/600 `textSecondary`, Pro header in a small filled pill), rows separated by hairlines:
   Maps leads ✓/✓ · Social sources —/✓ · Deep search —/✓ · Results per search 50/200 · Saved leads
   50/Unlimited · Ads Yes/No. Pro column bold. Icons 18; "—" is text, not an icon. (The 50 is the
   Free `maxResultsPerSearch`; the "Max results" row on Filters therefore locks 100 and 200.)
6. **"What users say"** card (`forum_rounded` 20 + "4.7" star metric + "Play store" 13): horizontally
   scrolling review cards (width ≈ 264, `cardSubtle`, border, p14): 5 stars (`star_rounded` 17, last one
   `star_half_rounded` for 4.5), review text 13 `textSecondary`, footer with 32 px initials avatar +
   name 13/600 + role 13 `textMuted`. Mockup reviews: Amit K. / Agency Owner; Priya S. / B2B Consultant;
   Rahul M. / Freelancer. Closing caption: **"Sample reviews for design only"** (13 `textMuted`).
7. **Footer**: links row "Terms · Privacy Policy · Restore purchases" (13, underlined on tap); legal
   note `info_outline_rounded` 16 + "Subscription renews automatically until cancelled. Cancel anytime
   in Google Play."
8. **Sticky bar**: "₹2,999 billed yearly" caption (mono 13 `textMuted`); "Continue" 52 h radius 16
   primary with `arrow_forward_rounded` 20.
9. No bottom nav.

**States.** Three plans selected; restore in progress; purchase loading/error (icon + text weight);
reviews loading/unavailable.

**Interactive elements.** Close, Restore, 3 plan rows, 3 footer links, Continue.

**Pro-gated.** This *is* the gate. Everything in the feature list is the Pro entitlement set.

**Shared components.** `AppTopBar.pushed` (close), `AppCard`, `SectionHeader`, `ProBadge`,
`StatusPill`-like small outlined badge, `RadioTile`/plan row, `InitialsAvatar`, `InfoNote` (legal),
`BottomActionBar`.

**Lead fields.** None.

**Flutter notes.** **The three reviews and the 4.7 rating are dummy data.** They live in
`kSampleProReviews` / `kSampleProRating` behind `showSampleProReviewsProvider`, which defaults to
`kDebugMode`. A horizontal `ListView` sizes each card ~264 × ~150. The release build hides the whole
section, including the rating. Purchases use the stateful fake described below; no billing SDK is
linked yet.

#### Implemented behavior (B7)

Built as `features/pro/pro_page.dart` over `ProController`, with the rules in
`lib/domain/subscription/` and `lib/domain/entitlements/`. `/pro` carries a typed `ProArgs`; every
entry point passes a `LockReason`, so the headline, subtitle and first benefit match the reason the
user arrived. `AppNavigator.openPro` returns `Future<bool>` (whether the account is Pro when the
screen closes) and the close/back button pops `false`.

**One source of truth.** `SubscriptionStatus` owns the entitlements; `StatusPill`-style Pro badges,
the Home Pro pill, Export's social column, Filters' max-results locks and every other gate read
`entitlementsProvider`, which maps `SubscriptionRepository.watchStatus()`. The debug "pretend Pro"
switch flips the fake repository's status, so the whole app follows without a second flag.

**Plans.** Prices come from `SubscriptionRepository.loadOffers()` and are never written on the screen.
The fake returns Yearly ₹2,999, Monthly ₹299 and Weekly ₹99, all with `trialDays: null`; a trial line is
rendered only if a future store offer provides one. "Save 16%" is
`PlanMath.savingPercent(yearly, monthly)` and "About ₹250 / month" is
`PlanMath.perMonthRupees(yearly)`, so changing an offer amount changes both labels. The yearly row is
selected by default, a session-only preference remembers the last choice, and the sticky bar repeats
the selected plan's price and period.

**Benefits and comparison are generated.** `ProBenefits` builds the seven rows from
`proEntitlements`; `ProComparison.rows` pairs each Free value with the Pro value. The reason's benefit
is moved to the top and given the primary icon weight; color never carries the meaning. The retired
claims are gone: all four export formats are free on both plans, "Priority support" is not offered,
and the only export lock is the social column. The AI row stays as "Coming soon" with a lock.

**Purchase and restore.** `FakeSubscriptionRepository` returns a sealed result for purchase
(`success`, `cancelled`, `pending`, `failed`, `alreadyOwned`) and restore (`found`, `nothing`,
`failed`). A `pending` result never grants Pro. Success sets the plan, `renewsAt = now + period` and
`autoRenewing = true`; the fake can also return an already-owned plan whose date is shown as "Renews
on" or "Ends on". Restore lives in the app bar and in the footer; found shows the success view, while
nothing and failure show snackbars without changing the plan.

**States.**

| Phase | What the screen shows | What is enabled |
| --- | --- | --- |
| `loadingOffers` | Skeleton plan cards; motion reduced when the OS asks | Close and Restore; Continue disabled |
| `offersFailed` | "Plans are unavailable right now" + Try again | Try again and Close; Continue disabled |
| `ready` | Three plans, included list, comparison, footer legal | Plans, Continue, Restore, links, Close |
| `purchasing` | Continue label becomes Processing | Nothing, including Close and back |
| `pending` | Info note explaining the store has not confirmed | Close; Continue disabled; Pro not granted |
| `success` | Check, "You're on Pro", plan, renewal date, Done | Done pops `true` |
| `alreadyPro` | Plan and "Renews on" / "Ends on" date, Manage subscription | Manage opens the Play subscriptions page; Done pops `true` |

**Legal and links.** Under the button: the selected price and period, "Renews automatically until you
cancel.", and "Cancel anytime in Google Play, in Subscriptions. Cancel before the renewal date to avoid
the next charge." Terms and Privacy Policy are the documented `AppLinks` TODO placeholders; Restore
purchases and Manage subscription call the real Play URLs.

**No ads.** The page never reads the ad service, and closing it never asks `AdCoordinator` for an
interstitial. This is asserted with a recording fake in the screen tests.

**Differences from the mockup (B7).**

| Mockup | Implementation | Why |
| --- | --- | --- |
| Eight benefits, including "Priority support" and "Export … without limits" | Seven generated benefits; priority support removed; export limits retired | The approved entitlement set has no priority support and all formats are free |
| Plan prices and "Save 16%" hardcoded in the layout | Store offer amounts; labels derived in `PlanMath` | The store is the only price authority |
| Reviews and "4.7 Play store" always visible | Debug-only section behind an injectable flag, with "Sample reviews for design only" | Invented social proof must not ship |
| Footer says the subscription renews and can be cancelled in Google Play | Exact billing and cancellation lines, including the pre-renewal warning | Prompt requirement; the mockup copy was shorter |
| Restore only in the footer | Restore in the app bar and in the footer | The mockup's top action was present but the prompt requires a visible restore control |
| Purchase buttons show a snackbar | Full fake flow: pending, success, cancel, failure, already owned and restore | B7's subscription layer; real Play Billing belongs to prompt E |
| Price sits on the right of the plan row at every width | At 320 dp or large text the price drops to its own right-aligned line | Keeps the price at 13 px or larger without truncation |

**Decisions to confirm (B7).**

1. **No billing package.** The repository interface is the seam; prompt E adds Play Billing behind it.
   No package seems necessary for B7.
2. **No subscription storage.** The fake keeps status in memory; Settings remains its placeholder
   screen. Prompt C owns persistence, so a cold start currently returns to Free.
3. **The paywall never starts an ad.** Closing it is not an `AdTrigger`; a Free user sees no
   interstitial on the way out.
4. **The fake shares one latency for offers and purchase.** Tests that need a fast offer load and a
   slow purchase set the outcome explicitly instead of relying on two delays.

**Recorded decisions (B7, carried into B8).**

* **The rupee glyph is approved.** Prices render as `₹2,999`, not `Rs`. The bundled Inter subset has no
  rupee glyph on every runner, so `AppTypography` declares `fontFamilyFallback: ['Inter', 'Plus Jakarta
  Sans']`; the glyph is part of the approved copy and the fallback exists only to keep it visible.
* **The extra benefit row is approved.** `ProBenefits` adds "Search as often as you like" so the daily
  search limit has a matching benefit. The mockup's list is otherwise generated from the entitlement
  sets; export-format differences and "Priority support" are not product promises and stay out.
* **The plan choice is session-only.** Reopening the paywall selects the yearly plan again; it is not a
  preference and prompt C does not need to persist it.
* **Terms, Privacy and the support address are release blockers.** `AppLinks.terms`, `AppLinks.privacy`,
  `AppLinks.help` and `AppLinks.supportEmail` are still `example.com` / `support@yourdomain`
  placeholders. A hosted legal page and a real address must exist before launch.
* **The fake subscription repository and the debug Pretend Pro toggle exist only until prompt E.** The
  toggle is debug-only and never renders in a release build. Prompt E replaces the fake with Play
  Billing behind the same `SubscriptionRepository` interface.
* **A cold start can show locks before status loads.** With no persistence, the first frame is Free
  until `watchStatus` emits. Prompt C must cache the last status and reconcile on launch, so a paying
  user never sees a locked screen for a frame.

**Verification (B7).** `flutter analyze` reports no issues. `flutter test --exclude-tags golden` passes
579 tests, including 13 controller tests, 16 screen tests (derived labels, both review modes, every
terminal state, links, 320/360/390/411 dp at 1.3 text, no ad on close) and the typed-reason assertions
for every gate. The golden suite passes 69 images, 12 of them new (`pro_ready`, `pro_weekly`,
`pro_failed`, `pro_success`, `pro_already`, `pro_reviews`, each in light and dark at 390 × 844). Not
checked in this run: a real device/emulator pass, or a side-by-side comparison with the mockup beyond
the generated goldens.

### 4.8 settings — Settings (tab, `/settings`)

**Purpose.** Theme, country and search defaults, device storage, privacy/ads, support, legal, Pro entry.

**Navigation.** Tab index 2. Pro card "Go Pro" → `/pro`. "Manage subscription" → `/pro` (or store
subscription page later). Theme segment → `themeModeProvider`. Rows with chevrons push placeholder
screens/dialogs in B (they are stubs in A1). External-link rows open URLs (later). Export all saved →
`/export`. Clear history / clear saved → confirm dialogs. Bottom nav → Search, Saved.

**Layout, top to bottom** (body on `canvas`, 16 padding, 20 gaps)

1. **Tab app bar**: "Settings" (`headlineSm` 22/700), no actions.
2. **Pro status card** (inverse: fill `primary`, text `onPrimary`, radius 16, p16; in light this is a
   black card, in dark a white card): 40 px tile (radius 12, `#171717`/`#F5F5F5`, border,
   `workspace_premium_rounded` 20) + "ClientHunt Pro" 16/700 + "Unlock social sources and unlimited
   leads" (13, on primary at 70%) + "Go Pro" pill (32 h, fill `onPrimary`, text `primary`, 13/600).
   Below, outside the card: "Manage subscription" (13 `textMuted`) + `chevron_right_rounded` 16.
3. **Appearance group**: 32 px icon tile (`surface`, `palette_rounded` 16 in `textPrimary`) + "Theme"
   (14/500) and the 3-option segmented Light / Dark / **System** (selected, fill `primary`); then
   "Default country" + value "India" + `expand_more_rounded`.
4. **Search defaults group**: "Default sources" + "Maps" + chevron; "Max results per search" + "50"
   (mono 13) + chevron; "Remove duplicates" switch **on**; "Skip leads I already saved" switch **on**.
5. **Data and storage group**: "Storage used" + "2.4 MB" (mono 13 `textMuted`); "Export all saved
   leads" + chevron; "Clear search history" + chevron; "Clear all saved leads" + chevron (destructive by
   confirmation, still monochrome). Caption under the group: `lock_rounded` 14 + "Your leads are stored
   only on this device." (13 `textMuted`).
6. **Privacy and ads group**: "Ad personalization" switch **on**; "Reset advertising ID" +
   `open_in_new_rounded` 16; "Privacy choices" + chevron.
7. **Support group**: "Rate ClientHunt" + chevron; "Share the app" + chevron; "Send feedback" +
   chevron; "Contact support" + "support@yourdomain" (mono 13) + chevron (external); "Help and FAQ" +
   chevron.
8. **About and legal group**: "Privacy Policy" + external; "Terms of Use" + external; "Open source
   licenses" + chevron; "App version" + "1.0.0 (1)" (mono 13).
9. **Footer**: "Made with care by Craftline Interactive" (13 `textMuted`, centered).
10. **Bottom nav** — 3 tabs, Settings active.

**States.** Theme light/dark/system; toggles on/off; Pro vs Free (Pro card copy changes to "Manage" vs
"Go Pro"); storage empty/data; confirmation dialogs; long labels do not wrap under values.

**Interactive elements.** Go Pro, manage subscription, theme segment, country row, 4 search-default rows,
4 data rows, 4 privacy rows, 5 support rows, 4 about rows, nav tabs.

**Dummy data.** Country India, max results 50, storage 2.4 MB, version 1.0.0 (1), support email.

**Pro-gated.** The Pro status card is the entry point; "Ad personalization" only matters for Free users.

**Shared components.** `AppTopBar.tab`, `SettingsGroup`, `SettingsRow`, `ToggleRow`,
`AppSegmentedControl`, `AppChip`/`ProBadge`, `AppCard`, `AppBottomNav`.

**Lead fields.** None directly; "Export all saved leads" and storage depend on saved counts.

**Flutter notes.** One `SingleChildScrollView` + `Column`; groups are `SettingsGroup(title, children)`
with a rounded card that clips dividers. Theme segment writes to `themeModeProvider` (in memory in A1).
Version string should come from `package_info_plus` in a later prompt — hardcode in A1.

**Implemented behavior (B8).**

* **Chrome.** Settings is the third shell tab (index 2). `AppTopBar.tab` with the plain title, no back
  button, bottom nav visible. 16 px page padding, 20 px between groups. Groups and row order follow the
  mockup with the prompt's fixes:
  1. Pro card: Free shows `ProUpsellCard` ("ClientHunt Pro" / "Unlock social sources and unlimited
     leads" / Go Pro, no reason); Pro shows the same inverse card with `Yearly`/`Monthly`/`Weekly` and
     "Renews on …" or "Ends on …" from `autoRenewing`, plus a "Manage subscription" row **below** the
     card. That row (Pro only) calls `ContactLauncher.openUrl(AppLinks.playSubscriptions)`.
  2. Appearance: a 3-way Light/Dark/System segment and the non-interactive country row ("India"). The
     segment writes `AppSettings.themeMode`; `themeModeProvider` derives from the settings store, so
     Settings and the app theme have one source. Caption: "More countries coming soon".
  3. Search defaults: Default sources (sheet), Max results (sheet), Remove duplicates, Skip leads I
     already saved. The source sheet is multi-select for Pro, locks the four social sources on Free to
     `sourceRequiresPro`, and never lets the last source be removed. The cap sheet lists
     `FeatureGate.maxResultsValues`; 100 and 200 open `maxResultsRequiresPro` on Free.
  4. Data and storage: "about N KB" from `StorageEstimator`; Export all saved leads (Export with every
     saved lead as the pool, title "Saved leads", snackbar when empty); Clear search history; Clear all
     saved leads; Reset settings to defaults. Every destructive action confirms first. Caption with a
     lock icon: "Your leads are stored only on this device."
  5. Privacy and ads (**Free only; hidden for Pro**): Ad personalization switch with
     "Personalized ads use your advertising ID."; Reset advertising ID (`StoreActions`); Privacy
     choices only when `AdPrivacyService.privacyOptionsRequired`.
  6. Support: Rate (`StoreActions.rateApp`), Share (`ShareService.shareText` with the listing URL),
     Send feedback and Contact support (`ContactLauncher.email`), Help and FAQ (`openUrl`). The support
     address is shown in mono.
  7. About and legal: Privacy Policy, Terms of Use, Open source licenses (Flutter's `LicensePage` with
     the app name and version) and the version row (`1.0.0 (1)` from `AppInfoService`).
  8. Centered footer "Made with care by Craftline Interactive".
  9. Developer tools (**debug only**): one row that pushes `/dev/gallery`, so back returns to Settings.
     The row is gated by the injectable `debugToolsEnabledProvider` (defaults to `kDebugMode`); a test
     overrides it to false to prove the group is absent.
* **Live values.** The controller streams settings, subscription status, saved count, list count and
  history count; the storage estimate and every count update after a clear without a reload. Clearing
  saved leads keeps the four lists and sets their counts to zero.
* **Theme.** Theme changes apply immediately and survive tab switches because the settings value is the
  only in-memory source; a restart returns to System until prompt C persists it.
* **Copy.** All row labels, dialog copy and snackbars live in `SettingsStrings` (plus shared
  `CommonStrings`/`HomeStrings` affixes). There is no inline copy in the screen.

**Clear-data guarantees.**

| Action | What changes | What must not change | Proof |
|---|---|---|---|
| Clear search history | `SearchHistoryRepository.clear()`; History count and Home's Recent block empty | Saved leads, lists, settings, subscription, quota | `settings_controller_test` (clear history asks, then clears only history), `DataMaintenance` unit test |
| Clear all saved leads | `LeadRepository.deleteAllSaved()` removes every saved lead (notes, tags, follow-ups); lists stay with count 0 | History, settings, subscription, quota | `settings_services_test` (deleteAllSaved), `settings_controller_test` (count, list count, no subscription/quota change) |
| Reset settings | `SettingsRepository.reset()` writes `AppSettings.defaults` | Saved leads, lists, history, subscription, quota | `settings_services_test` and `settings_controller_test` (reset asks, then resets settings only) |

The controller cannot reach the subscription or quota stores: `DataMaintenance` is constructed with
only `LeadRepository`, `SearchHistoryRepository` and `SettingsRepository`, so the guarantee is
structural. The tests also read a Pro status and a 2-search quota before and after all three actions.

**Effective defaults (the B5 follow-up).**

* `effectiveDefaultFiltersProvider` is `SearchFilters.fromSettings(settings, maxResultsCap:
  entitlements.maxResultsPerSearch)`. `effectiveDefaultSourcesProvider` is the saved source set
  restricted to the plan, falling back to Maps.
* `SearchFilters.deviationCount(defaults)` is the only comparison. Home's Filters badge, the Filters
  caption, the Reset parity check and Results' local-filter check all use it; `activeFilterCount` and
  `hasActiveChanges` no longer exist.
* Home follows defaults only while the form is untouched: `filters == defaults` and `sources ==
  defaultSources`. When the user has customized either, the values are kept but re-sanitized against
  the plan (`FilterRules.sanitizeForPlan` plus source filtering), so a lapsed Pro plan clamps 200 to 50
  and switches off Deep/No website without a dialog.
* Filters resets to the same value Home starts from, so after Reset the draft equals the effective
  defaults and the caption is hidden.

**B8 decisions (recorded for later prompts).**

* **External actions are silent on success.** Rate, Share, Send feedback, Contact support, Help, Privacy,
  Terms and Manage subscription call their services and show nothing when the service reports
  `launched`; only `unavailable` and `failed` produce a snackbar. The recording fakes make the rows look
  inert today because there is no real intent behind them yet; prompts D (platform intents, share sheet)
  and E (Play review, billing) supply the implementations behind the same interfaces, and the silent
  success path is already the production behavior.
* **Storage estimates are estimates.** `StorageEstimator` multiplies counts by fixed per-record weights
  (640 B a lead, 96 B a list, 120 B a history entry, 256 B settings, 16 B a source, 4096 B base).
  Prompt C measures the real database and the copy can then describe a measurement.
* **Theme and settings reset on cold start.** The fakes keep `AppSettings` in memory only, so a restart
  returns to System theme and the default search settings. That is expected until prompt C persists them;
  no screen compensates for it.
* **The release APK used debug signing.** B8's release check (`flutter build apk --release`) was signed
  with the debug keystore and made no shrinking or size work. Real signing, R8/shrinking and APK size
  belong to prompt F; the B8 size (53.8 MB) is not a shipping number.
* **Any deviation from the effective defaults counts.** The badge counts country, radius and every quick
  toggle (Email, Phone, Website) as well as the advanced filters, through the single
  `SearchFilters.deviationCount(defaults)` function, against the same `effectiveDefaultFiltersProvider`
  the Filters screen resets to. There is no second count and no literal-defaults comparison anywhere.

**Fakes and later prompts.**

| B8 fake | Replaced by |
|---|---|
| `FakeAppInfoService` ("ClientHunt", "1.0.0", "1") | Prompt D: `package_info_plus` behind `AppInfoService` |
| `FakeStoreActions` (records rate/ads settings calls) | Prompt E: Play in-app review and the advertising-ID settings intent |
| `FakeAdPrivacyService` (debug requirement switch) | Prompt E: the ad SDK's consent form and real requirement |
| `FakeSettingsRepository`, `FakeLeadRepository`, `FakeSearchHistoryRepository` | Prompt C: SQLite behind the same interfaces |
| `FakeSubscriptionRepository` and Pretend Pro | Prompt E: Play Billing |

**AppLinks TODO (release blockers).** `terms`, `privacy`, `help` and `supportEmail` are placeholders;
`playStoreListing` has the final package id but the app is not published yet. Confirm hosted pages and
the real support address before launch. The Google Play subscriptions URL is real.

**Differences from the settings mockup (and why).**

| Mockup | B8 | Why |
|---|---|---|
| Only the top half is drawn | Every group from the prompt is implemented | The mockup image stops after Data and storage; the row list comes from the brief |
| Pro card is a Go Pro card only | Free: Go Pro card; Pro: plan + renewal/end line + Manage row | One card cannot state both states; prompt rule |
| "Manage subscription" shown for Free | Pro only | A Free user has nothing to manage |
| Theme and value share one row | Theme label above the full-width segment | Three segments plus a label do not fit at 320 dp and 1.3 text |
| Nav labels 11 px, dark frame off-palette | 13 px labels, canonical dark tokens, 52 px rows | Global design rules; the six off-palette dark frames are mockup noise |
| No confirmation, loading or Pro state | Confirm dialogs, live counts, Free/Pro variants | Prompt rules; destructive actions need confirmation |
| Storage "2.4 MB" | "about 85 KB" from the current counts | Honest estimate until prompt C measures the database |
| No Privacy choices row | Row shown only when the ad SDK requires it | A required entry point must not be decorative |

---

## 5. Navigation map

| From | Action | To | Bottom nav |
|------|--------|----|-----------|
| Launch | — | `/search` | shown, Search active |
| Search | "Find Leads" | `/results` | hidden |
| Search | recent row | `/results` (same query) | hidden |
| Search | "Filters" chip | `/filters` | hidden |
| Search | "Pro" pill / locked source | `/pro` | hidden |
| Search | settings icon | `/settings` | shown, Settings active |
| Search | nav Saved / Settings | `/saved` / `/settings` | shown |
| Results | back | previous (Search) | shown again |
| Results | lead card | `/lead` | hidden |
| Results | tune | `/filters` | hidden |
| Results | "Export Leads" | `/export` | hidden |
| Results | more | bottom sheet (sort/filter/export) | hidden |
| Lead detail | back | previous | as previous |
| Lead detail | profiles Pro badge | `/pro` | hidden |
| Lead detail | remove | confirm dialog → previous | hidden |
| Saved | card | `/lead` | hidden |
| Saved | selection export | `/export` | hidden |
| Saved | Pro upsell | `/pro` | hidden |
| Saved | nav Search / Settings | `/search` / `/settings` | shown |
| Filters | close | previous (discard) | as previous |
| Filters | apply | previous (with `SearchFilters`) | as previous |
| Filters | "No website" / Deep / 200 | `/pro` | hidden |
| Export | close | previous | as previous |
| Export | export / share | system share sheet | hidden |
| Pro | close | previous | as previous |
| Pro | continue | purchase flow (E) | hidden |
| Settings | Go Pro / manage | `/pro` | hidden |
| Settings | export all | `/export` | hidden |
| Settings | nav Search / Saved | `/search` / `/saved` | shown |
| any (debug) | — | `/dev/gallery` | hidden |

**Bottom nav visibility.** Only the three tab destinations (`/search`, `/saved`, `/settings`) show the
bottom navigation, implemented with `StatefulShellRoute.indexedStack`. All other destinations are pushed
on the root navigator so the shell (and its nav bar) is covered. Filters is a modal-style pushed route,
not a bottom sheet, because it has its own sticky Apply bar.

**Back-stack rules.** Implemented by the shot stack, not by per-screen overrides — no route intercepts
pop, so the Android system back button always does exactly what the app-bar arrow does.

| Screen | Opened from | Back / close returns to |
|--------|-------------|--------------------------|
| Results (`/results`) | Search (Find Leads or a recent row) | Search, with its form state intact |
| Lead detail (`/lead/:id`) | Results or Saved | The screen that opened it (results or saved), at the same scroll position |
| Filters (`/filters`) | Search's Filters chip, or results' tune icon | Where it was opened; applying pops with the `SearchFilters` result |
| Export (`/export`) | Results' sticky bar, Saved's selection bar, Settings' export row | Where it was opened |
| Pro (`/pro`) | Home Pro pill, Settings Pro card, any locked source chip, any locked filter | Where it was opened |
| Debug gallery (`/dev/gallery`) | Debug builds only | Where it was opened |

Each tab is its own stack inside the shell, so switching tabs and coming back preserves that tab's
position. Navigation calls go through the typed helpers in `lib/core/router/app_routes.dart`
(`goToResults`, `goToLead(id)`, `openFilters`, `openExport`, `openPro`, `goToTab`); no screen builds a
path string. `test/router_test.dart` asserts that the bottom bar is present on exactly the three tab
routes and absent — and restored after pop — on every pushed route.

---

## 6. Pro vs Free matrix

### 6.1 Gated features

| Feature | Free | Pro | Where it is gated in the UI |
|---------|------|-----|------------------------------|
| Maps source | ✓ | ✓ | Home source pills (Maps is always available) |
| Instagram / LinkedIn / Facebook / X sources | ✗ | ✓ | Home locked source chips; paywall feature list |
| Searches per day | 5 | no limit | Home quota pill "3/5 free today" |
| Deep search (crawl websites for emails) | ✗ | ✓ | Filters → Results → Search depth = Deep (lock + PRO) |
| Results per search | 50 | 200 | Filters → Max results 100 and 200 each carry a Pro lock badge on Free; comparison table 50/200 |
| "No website" filter | ✗ | ✓ | Filters → Contact → No website (PRO, disabled switch) |
| Saved leads | 50 | unlimited | Saved → limit note (45–49 dismissible count, 50 and over permanent) and `FeatureGate.canSaveMore`; comparison table |
| Lists | 3 | unlimited | Saved → "New list" opens `/pro` with `LockReason.listLimitReached` once three lists exist (existing lists are kept and shown) |
| Export formats | CSV, Excel, PDF, VCF | same four, without limits | Export format tiles; paywall list. All four formats are allowed on Free — the Pro claim is "without limits", not "more formats" |
| Ads | opt-in rewarded ad before each search, plus interstitials at breaks | none | Home Find Leads dialog; `AdPolicy` triggers. **No banner slots exist** (Section 3.9) |
| Social profile values | network and "Found" visible, handle and link locked | ✓ | Lead detail profiles card: Free rows show the glyph plus "Found" with a lock, tapping opens `/pro` with `LockReason.socialProfilesRequirePro`; Pro rows show the handle and `open_in_new`. `Entitlements.socialProfilesVisible` is the single flag |
| Priority support | ✗ | ✓ | Paywall feature list only |
| AI organize/format/verify leads | — | coming soon | Paywall coming-soon row |

### 6.2 Plans

| Plan | Price | Period | Badges | Caption | Bottom-bar caption |
|------|-------|--------|--------|---------|--------------------|
| Yearly (default selected) | ₹2,999 | year | "Best value" (filled), "Save 16%" (outlined) | "About ₹250 / month" | "₹2,999 billed yearly" |
| Monthly | ₹299 | month | — | "Billed every month" | "₹299 billed monthly" |
| Weekly | ₹99 | week | — | "Billed every week" | "₹99 billed weekly" |

The selected plan drives the sticky bar caption and the button label ("Continue"). Savings math:
₹299 × 12 = ₹3,588; ₹2,999 is 16.4% less → "Save 16%"; ₹2,999 / 12 ≈ ₹249.9 → "About ₹250 / month".
Only the three plan prices are literal, and they live in `ProPlan`. "Save 16%", "About ₹250 / month"
and "₹2,999 billed yearly" are *derived* from those numbers (`savingsPercent`, `caption`,
`billingSummary`), so a price change cannot leave stale copy behind. A test fails on any other rupee
amount in `lib/`. Billing itself is prompt E.

**Entitlements are one value, not scattered booleans.** Every Free/Pro limit in this table is a field
of `Entitlements` (`lib/domain/entitlements/`), with exactly two constants — `freeEntitlements` and
`proEntitlements` — and one `FeatureGate` that answers `canUseSource`, `canUseDeepSearch`,
`maxResultsOptions` and `reasonForLock`. Screens ask the gate; they never compare numbers.

---

## 7. Data requirements for the lead engine

This table is the contract between the UI and the engine prompts (D). "All" means every source type can
produce it *some of the time*; "Maps only" means social-only or website-only leads must hide the UI
element rather than show an empty or zero value.

| UI field | Model field | Maps listing | Website crawl | Social search | Coverage | Validation needed later |
|----------|-------------|--------------|---------------|---------------|----------|--------------------------|
| Name | `name` | ✓ | partial (page title / OG title) | ✓ (profile/display name) | All | Normalize whitespace, strip suffixes ("- Google Maps"), dedupe |
| Category | `category` | ✓ | partial (schema.org, meta) | partial (bio/category) | All, mostly Maps | Map to a canonical niche list; keyword match for include/exclude |
| Address | `address` | ✓ | ✓ (contact page) | partial (bio/"contact" link) | All | Parse into area/city/state/pin; geocode |
| Area / city / state / country | `area`, `city`, `state`, `country` | ✓ | ✓ | partial | All | Canonical names, country whitelist, `groupByCity` key |
| Latitude / longitude | `latitude`, `longitude` | ✓ | ✗ (geocode) | ✗ | Maps (+ derived) | Geocode website/social addresses; radius filtering needs coords |
| Phone(s) | `phones` | ✓ | ✓ (`tel:` links, text) | partial (bio, contact button) | All | E.164 normalization + country default, line type (mobile/landline/toll-free), validity, dedupe, `removeInvalidPhones` |
| Email(s) | `emails` | rare (some listings) | ✓ (`mailto:`, page text) | rare (bio) | Website best, Maps rare | Syntax, MX/domain lookup, role-based flag, disposable domain flag, matches-website-domain, confidence |
| Website | `website` | ✓ | — (it is the crawl subject) | ✓ (bio link) | All | Reachability, HTTP status/redirect, canonical domain, strip tracking params |
| Rating | `rating` | ✓ | ✗ | ✗ | **Maps only** | Range 0–5; hide badge, `minRating` filter and `sortBy=rating` for non-Maps leads |
| Review count | `reviewCount` | ✓ | ✗ | ✗ | **Maps only** | Integer ≥ 0; hide for non-Maps, `minReviews` excludes non-Maps |
| Open now | `isOpenNow` | ✓ | ✗ | ✗ | **Maps only** | Timezone-aware; refresh policy; hide for non-Maps |
| Opening hours | `openingHours` | ✓ | partial | partial | Maps + some web/social | Parse into structured hours; compute open/closed |
| Social profile links | `socialLinks` | partial | ✓ (footer/social icons) | ✓ (canonical profile) | All | Canonicalize URLs, strip query, validate handle/company path, dedupe, confidence |
| WhatsApp availability | derived from phones / `socialLinks` | partial (`wa.me` in listing) | ✓ (`wa.me` links) | partial (bio link) | Some | Must be a mobile number + `wa.me` evidence, not a guess |
| Source(s) | `sources` | ✓ | ✓ | ✓ | All | Set semantics; a lead can be Maps + web; drives the source badge |
| Confidence score | `confidenceScore` | computed | computed | computed | All | 0–100 from contact count, validation status, source agreement |
| Discovered at | `discoveredAt` | ✓ | ✓ | ✓ | All | Clock handling, "2 days ago" formatting |
| Saved state / saved at | `isSaved`, `savedAt` | local | local | local | All | Local only, never from a source |
| Status | `status` | local | local | local | All | Enum only (`newLead`, `contacted`, `replied`, `closed`) |
| Tags | `tags` | local | local | local | All | Trim, dedupe, max count/length |
| Note | `note` | local | local | local | All | Length cap |
| Reminder | `reminderAt` | local | local | local | All | Timezone, past-date handling, local notifications later |
| List membership | `listIds` | local | local | local | All | Referential integrity with `LeadList` |

### 7.1 Filters and sorts that depend on engine capability

| Filter / sort | Depends on | Behaviour for leads that lack the data |
|---------------|-----------|-----------------------------------------|
| `hasEmail` / `hasPhone` / `hasWebsite` / `hasWhatsApp` / `hasSocial` | extraction depth per source | Leads without the field are excluded |
| `noWebsite` (Pro) | Maps `website` presence | Only meaningful on Maps results; social profiles always have a link, so they are excluded |
| `minRating`, `minReviews` | Maps rating/reviews | Non-Maps leads cannot satisfy them → excluded when set |
| `openStatus.openNow` | Maps open state | Non-Maps leads excluded when set |
| `mustInclude` / `exclude` | name, category, description keywords | Applied after normalization; case/space-insensitive |
| `radiusKm` | lat/lng | Non-geocoded leads excluded when radius < country-wide |
| `depth` fast / deep | website crawl | Deep = fetch contact/about pages for emails/phones |
| `maxResults` 25/50/100/200 | engine result cap | 200 is Pro |
| `sortBy` relevance / rating / reviews / newest / name | rating & reviews = Maps only | Rating/review sorts place non-Maps leads last (stable) |
| `dedupe` | name + phone + domain fingerprint | Merge contact points, keep best confidence |
| `skipSaved` | local saved set | Exclude already-saved leads |
| `removeInvalidPhones` | phone validation | Drop leads whose only phones are invalid |
| `groupByCity` | city normalization | Groups section headers |

---

## 8. Discrepancies and resolutions

### 8.1 The known conflicts (a–g)

**a) `DESIGN.md` colors are obsolete.** It specifies indigo `#4F46E5`, teal `#0D9488`, amber
`#F59E0B`, semantic green/red/blue, gradients and a pale indigo background `#F8FAFC`. None of this
appears in the approved screens. **Resolution:** colors come only from `code.html` (Section 2);
`DESIGN.md` is used for font families, the 4/8/12/16/20/24/32/48 spacing steps, the 4/8/12/16/24/pill
radius steps (mapped to 8/12/16/pill in code) and the 100/200/300 ms motion tokens.

**b) Bottom navigation 4 tabs vs 3 tabs.** `home_screen` and `saved_leads` show Search, Saved, History,
Settings; `settings` shows Search, Saved, Settings. There is no History screen mockup. **Resolution:**
three tabs — Search, Saved, Settings — defined once in `lib/core/constants/nav_tabs.dart` as `navTabs`.
Adding History later is a one-line data change plus a route; no widget changes.
**Resolved 26 Nov 2026:** three tabs are final; History is not a destination.

**c) Icon names rendered as text in `search_results`.** The contact rows print `call`, `mail`,
`language` as literal text because the icon font failed to load in that file. **Resolution:** real
rounded icons (`Icons.call_rounded`, `Icons.mail_rounded`, `Icons.language_rounded`) at 20 px in
`textMuted`, exactly as the other screens do. No icon name is ever rendered as string content.

**d) Blue dot in `go_pro`.** The paywall's header chip uses `#60A5FA` (`.spec-pill span.dot`). It sits
outside the phone frame (documentation chrome), but it is still a hue and is removed. **Resolution:**
neutral dot — `#8A8A8A` light / `#737373` dark (`textMuted`); nothing blue exists in the app.

**e) "Direct & Verified".** `lead_detail` labels its contact card "Direct & Verified". The app does not
verify emails or phones yet. **Resolution:** the label becomes **"Public contact details"**, and the
email note stays **"Found on a public page, not verified."** The results-screen notice "Emails are
unverified" is matched to the same language: **"Contact details are sourced publicly and unverified."**
No UI copy anywhere claims verification. Status words use icons + weight only.
**Resolved 26 Nov 2026:** the only approved use of the word "verify" is the Pro feature line "AI to
organize, format and verify leads", which keeps its "Coming soon" badge. `test/decisions_test.dart`
fails if any other string in `app_strings.dart` mentions verification.

**f) Sample reviews and rating in `go_pro`.** Three reviews and a "4.7 Play store" metric are invented.
**Resolution:** kept as design-only dummy data, stored in `AppStrings` with
`kShowSampleProReviews = kDebugMode` and a doc comment "SAMPLE DATA — replace with real Play Store
reviews before release"; the caption "Sample reviews for design only" stays visible. A release build
renders no reviews section and no rating metric at all — invented testimonials never ship.

**g) Mixed Outlined + Rounded Material Symbols.** **Resolution:** `Icons.*_rounded` everywhere,
centralized in `lib/core/constants/app_icons.dart` so a wrong family cannot sneak in.

### 8.2 Additional discrepancies found

| # | Finding | Resolution |
|---|---------|-----------|
| h | Dark frames are inconsistent: `lead_detail` has a light-styled "dark" frame; `saved_leads`, `search_filters`, `export_leads`, `settings` mix light values in; `go_pro` uses its own off-palette dark set | **Final:** dark theme is the normalized `home_screen`/`search_results` dark set (Section 2). The six off-palette dark frames are mockup noise and must never be copied literally. Every alternate maps to a canonical token (Section 2.3) |
| i | Three different neutral families are mixed (neutral `#525252`, zinc `#71717A/#F4F4F5/#E4E4E7`, slate-ish `#666/#555/#444`) | One neutral scale, role-based tokens. Screening maps are in Section 2.3 |
| j | Corners: cards are radius 16, but tiles/actions vary 10/12/14/16/20 and chips/badges are pills | Four radius tokens (8/12/16/pill) plus `tile` 14; every value in the mockups falls on one of them |
| k | Text below 13 px everywhere: 10 px ad tag and filter count, 11 px nav labels/"Pro sources"/"PRO" badges, 12 px Pro pill/ad copy | Raise to 13 px; adjust pill padding so nothing clips. The app-wide minimum is 13 px and is asserted by the gallery |
| l | Touch targets below 48 px: 16 px checkboxes, 28 px badges, 32–40 px icon buttons, 36 px chips | Visual size preserved where safe; tap area expanded to ≥ 48 px with transparent padding or `MaterialTapTargetSize.padded` |
| m | `search_results` uses `#FAFAFA` for its body while home/others use `#FFFFFF`; saved uses `#FFFFFF` | Intentional layering: `canvas` (`#FAFAFA`) for list/filter/export/settings bodies, `background` (`#FFFFFF`) for home/detail. Both are tokens |
| n | Bottom nav shows four tabs on two screens and three on settings; nav heights 56 vs 64, labels 11 vs 12 vs 13 | One `AppBottomNav`: height 64, labels 13, 40 × 28 pill indicator, three tabs |
| o | `saved_leads` list-chip row fades out with a CSS gradient mask | Gradients are banned. The row clips at the content edge; a 1 px border separates the row. No fade |
| p | Two different selected-segment styles (white box with shadow vs filled primary) | Both are supported: boxed-white is the default segmented style, filled-primary is used for the lead-detail status control. Nothing blue, both monochrome |
| q | Switch colors differ per screen (black track/white thumb vs white track/black knob) | One themed monochrome switch: on = `primary` track with `onPrimary` thumb; off = `disabled` track with `background` thumb |
| r | `search_filters` draws its slider thumb as a white circle with a black border; Material's default thumb is a filled dot | Themed `Slider` with `primary` thumb and `primary`/`disabled` track; no custom painting in A1 |
| s | `go_pro` prices say "₹2,999 / year" but its bottom bar says "₹2,999 billed yearly"; monthly/weekly captions are only in the list | Keep both: plan row shows unit price, sticky bar shows the selected plan's billing caption |
| t | `go_pro`'s comparison table uses a literal `—` and plain "Unlimited" (font shifts mid-cell) | `—` stays text; "Unlimited" uses the same 13 px label style as other cells, with Pro column at weight 600 |
| u | `settings` bottom-nav labels are 11 px while `home_screen` uses 12 px | 13 px everywhere |
| v | `export_leads` format tiles are 72 px with an icon tile + title + mono extension, but `search_results` labels the same formats only in the bar caption | Both presentations are correct for their context; no change |
| w | `lead_detail` shows "Mobile (second number)" but the data model must express phone kinds | Label derives from `PhoneKind`: mobile → "Mobile", landline → "Landline", tollFree → "Toll-free", plus a secondary marker when a second phone exists |
| x | `settings` "Contact support" shows `support@yourdomain`, a placeholder domain | Keep as the mockup's placeholder, flagged in `AppStrings` as a TODO until the real address exists |
| y | `home_screen` status bar/time and notch are mockup chrome, not app UI | Not implemented; the real system status bar is used |
| z | `search_results` does not show a bottom nav, but is reached from a tab and the bar has no back-to-search affordance besides the app-bar arrow | Implemented as a pushed route with the app-bar back arrow; bottom nav hidden (as drawn) |

---

## 9. Resolved decisions and remaining questions

### 9.1 Resolved decisions (26 November 2026)

These are final. Where a decision is enforceable, code and tests enforce it — not just this document.

1. **Navigation — exactly three tabs: Search, Saved, Settings.** History is not a destination. The
   Search screen keeps its "Recent" list with "Clear all"; that is where past searches live. The
   two four-tab frames (`home_screen`, `saved_leads`) are outdated. Defined once as `navTabs`.
2. **Dark palette — the normalized values are final.** Dark theme uses the `home_screen` /
   `search_results` dark set recorded in Section 2. The six remaining off-palette dark frames
   (`lead_detail`, `saved_leads`, `search_filters`, `export_leads`, `settings`, `go_pro`) are mockup
   noise and must not be copied literally. Nothing in the app may introduce a new neutral.
3. **Trust copy — "Public contact details", never "Verified".** The lead-detail contact card header
   is "Public contact details"; the email note stays "Found on a public page, not verified." The only
   approved use of the word "verify" is the Pro feature line "AI to organize, format and verify
   leads", which always carries its "Coming soon" badge. `test/decisions_test.dart` fails on any other
   mention of verification in `app_strings.dart`.
4. **Sample Pro reviews and the 4.7 rating are debug-only.** `kShowSampleProReviews` derives from
   `kDebugMode`; a release build renders no "What users say" section and no rating metric. Real Play
   Store reviews must replace the sample list before launch.
5. **Prices are final: ₹2,999 / year, ₹299 / month, ₹99 / week. No trial.** Yearly shows "Save 16%"
   and "About ₹250 / month". Both are *derived* from the plan numbers in `ProPlan`, never written as
   literals, and no other price text may exist anywhere in `lib/` (guarded by a test — this is what
   retires the earlier ₹249 drift).
6. **"Recently active" is removed.** `OpenStatus` has exactly two values, `any` and `openNow`, and
   open-now applies to Maps leads only. The Filters screen shows a 2-option status segment. There is
   no social last-activity data, so offering the filter would be a promise the app cannot keep.
7. **Plans and trial.** The three plans above are the launch set; there is no free trial and no
   annual-only discount beyond the derived 16% saving.

### 9.2 Still open

These do not block any screen prompt (B1–B8): each has a safe default implemented already.

1. **Free saved-lead cap behaviour on lapse** — the Free cap is 50 saved leads. If a Pro subscription
   lapses with more than 50 saved, are the extra leads read-only, oldest-hidden, or export-only?
   Safe default: keep all leads readable, block only *new* saves until under the cap.
2. **WhatsApp action** — show it only when a `wa.me` link exists in the source, or also for any valid
   mobile number? Safe default: mobile numbers only (`PhoneKind.supportsWhatsApp`).
3. **Currency and locale** — INR and English only for v1. Confirm no localization before launch.
4. **Support contact** — `support@yourdomain` is a placeholder and needs a real address.
5. **Export file name** — should the default follow the search ("dentists-ahmedabad-leads") and stay
   editable? Drawn that way; treated as editable.
6. **Verification badges later** — if a future engine exposes validation states, Section 7's
   `ValidationStatus` already models them as icon + label. Confirm the wording before any badge ships.

---

*End of reference.*

## 10. Testing

Two commands must stay green:

```
flutter analyze     # zero issues, no exceptions
flutter test        # every unit, widget, router, guard and golden test
```

| Suite | What it protects |
|-------|------------------|
| `test/app_test.dart` | The app builds in light and dark and the three tabs switch. |
| `test/router_test.dart` | Bottom nav appears on exactly `/search`, `/saved`, `/settings`; every pushed route covers it and restores it on pop. |
| `test/monochrome_guard_test.dart` | No `Color(0x…)` or named `Colors.*` outside `lib/core/theme`. |
| `test/decisions_test.dart` | No copy claims verification; sample reviews follow `kDebugMode`; `OpenStatus` has two values; prices are exact and derived; no stray rupee amount anywhere in `lib/`. |
| `test/entitlements_test.dart` | Every Free/Pro gate rule and the two plan constants. |
| `test/dummy_data_test.dart` | 42 / 31 / 40 leads, 128 saved with the 42/38/19/29 split and 14/9/36/22 lists, deterministic output, and all data is fictional (`.example`, `+91 00000 xxxxx`, no real brand names). |
| `test/fake_engine_test.dart` | The event sequence per scenario and the terminal event for empty, error and cancel. |
| `test/fake_repositories_test.dart` | Saved CRUD, lists and counts, quota drain, history dedupe, settings, subscription, export. |
| `test/golden/shared_widgets_golden_test.dart` | Core widgets at 390 px in both themes (tag `golden`). |

**Goldens.** Generate with

```
flutter test --update-goldens --tags golden
```

Golden images are **platform sensitive**: glyph rasterization and shadows differ between operating systems, so generate them on the same OS that verifies them (these were generated on Windows). Committing goldens generated on another platform will fail here and vice versa. The test tag is declared in `dart_test.yaml`.

Fonts are bundled, so no network is involved. A widget test still starts with the placeholder test font, so the golden file registers Plus Jakarta Sans, Inter, JetBrains Mono and Material Icons from the asset bundle once in `setUpAll`; without that every glyph and icon would render as a block. No other test needs font loading.

## 11. Architecture for B, C and D prompts

### 11.1 Layers and the one seam

```
core/          theme, constants (strings, icons, nav), router          — no data
domain/models  immutable data shapes                                   — no logic
domain/repositories  interfaces only (LeadSearchEngine, LeadRepository,
                     SearchHistoryRepository, SettingsRepository,
                     QuotaRepository, SubscriptionRepository, ExportService)
domain/entitlements  Entitlements + FeatureGate                        — the only Free/Pro truth
data/fake/     in-memory implementations + DummyData                   — development only
app/providers.dart   the seam: one provider per interface              — swap point for C and D
shared/widgets A1 component library                                    — pure props
features/      screens (prompts B1–B8)                                 — consume providers only
```

Rules that keep the seam intact:

1. **A screen never imports `data/fake`.** It imports `domain/repositories`, `domain/models` and `app/providers.dart`.
2. **A screen never compares limits.** It asks `ref.watch(featureGateProvider)` (`canUseSource`, `maxResultsOptions`, `reasonForLock`, …).
3. **A screen never hard-codes a route or a price.** Routes come from `AppRoutes`/`AppNavigator`; prices from `ProPlan`.
4. **All copy comes from `core/constants/app_strings.dart`**, grouped per screen.
5. **Every provider is a plain Riverpod `Provider`/`StreamProvider`**, so a test can `overrideWithValue` any of them.

### 11.2 How a screen prompt consumes providers

Search results, as the pattern for every B prompt:

```dart
class ResultsPage extends ConsumerStatefulWidget { … }

// 1. Entitlements: locked UI, ads, result caps.
final FeatureGate gate = ref.watch(featureGateProvider);

// 2. Data: read the interface, never the fake.
final LeadSearchEngine engine = ref.read(leadSearchEngineProvider);
final LeadRepository saved = ref.read(leadRepositoryProvider);

// 3. Start a run and drive the UI from the event stream.
Stream<SearchEvent> run = engine.search(
  SearchRequest(id: searchId, query: query, filters: filters),
);
```

Saved, Home and Settings follow the same shape with `LeadRepository`, `SearchHistoryRepository`, `QuotaRepository` and `SettingsRepository`; the Export screen uses `ExportService`; the paywall uses `SubscriptionRepository`.

### 11.3 The SearchEvent flow the Results screen follows

The stream always ends with exactly one `SearchCompleted` or `SearchFailed`, and the hierarchy is `sealed`, so a `switch` is exhaustive and a state cannot be forgotten:

| Event | What the screen does |
|-------|----------------------|
| `SearchStarted(searchId, sources)` | Hide the previous list, show the skeleton, draw the per-source status chips as `pending`. |
| `SearchProgress(stage, sourceStatuses, leadsFoundSoFar)` | Update the stage caption (`ResultsStrings.loadingQuerying` … `loadingDeduplicating`), the source chip states (`running` / `done` / `blocked` / `skippedPro` / `failed`) and the live count. |
| `SearchPartialResults(leads, foundSoFar)` | Render these leads immediately and keep the list interactive; keep listening for the rest. |
| `SearchCompleted(summary)` | Fill the stats strip from `total` / `withEmail` / `withPhone`, show per-source outcomes, enable export, write a `SearchHistoryEntry`. |
| `SearchFailed(error)` | Switch on `error.type`: `noResults` → empty state, `noNetwork` → retry state, `rateLimited` → “slow down” copy, `sourceBlocked` → partial-warning, `cancelled` → back to the previous screen. Never parse `message` to decide the state. |

Cancelling is `engine.cancel(searchId)` (the stream then ends with a `cancelled` failure). Disposing the subscription must also cancel the run.

### 11.4 How C and D replace the fakes

* **Prompt C (storage)** implements `LeadRepository`, `SearchHistoryRepository`, `SettingsRepository` and `QuotaRepository` over SQLite and changes only those four provider bodies in `app/providers.dart`. The fake already behaves like a real store (async, stream-first, full CRUD, live list counts), so screens need no edits.
* **Prompt D (engine)** implements `LeadSearchEngine.search`/`cancel` and changes `leadSearchEngineProvider`. It must emit the same events in the same order contract; `test/fake_engine_test.dart` doubles as the contract test, so a real-engine test can assert the identical sequence.
* **Prompt E (billing/export)** implements `SubscriptionRepository` and `ExportService`, changing two providers. Entitlements then come from the store instead of the debug switch, and every gate in the UI already follows.
* Nothing in `data/fake` may leak into `features/`. When C and D land, `data/fake` stays as the test double, which is why its latency and seed are injectable.

### 11.5 Debug controls for building screens

`/dev/gallery` (debug builds only) has a “Fake data scenarios” section: `normal`, `slow`, `large: 200 leads`, `empty: no results`, `empty: completed`, `no network`, `rate limited`, `partial: source blocked` (which still completes), plus a pretend-Pro switch. That is how B prompts check loading, empty, error and locked states without a network or a purchase. The scenario feeds `FakeLeadSearchEngine`; the Pro switch feeds `FakeSubscriptionRepository`, which is the only thing that decides entitlements.

## 12. Ads model

**There are no banner ads, no native ads and no ad slot in any layout.** The mockup's home banner was removed
(Section 3.9); the only two formats are a *rewarded* ad the user opts into before a Free search and an
*interstitial* at a natural break. Both run through one coordinator and one frequency policy, so no screen can
invent its own rules.

### 12.1 The two formats

| | Rewarded | Interstitial |
|---|---|---|
| When | Before a Free search, after an explicit opt-in | Only at a break the user finished |
| Consent | `AppDialog`: “Watch ad”, “Go Pro”, “Cancel” | None; it is the price of the Free tier |
| If it fails | Proceed anyway, logged | Nothing happens, logged |
| If the user refuses | Stay on Home; no search, no quota use | n/a |
| Pro | Never shown, never loaded | Never shown, never loaded |

### 12.2 Rewarded: the Free search flow

1. Find Leads validates the form. Invalid → nothing happens.
2. The quota is checked. Exhausted → `/pro` with `LockReason.dailySearchLimitReached`.
3. Free users get the opt-in `AppDialog`. Cancel or “Go Pro” releases the button and stays on Home.
4. `AdCoordinator.runRewardedGate()` preloads if needed, shows the ad and returns exactly one of
   `proceed` (reward earned), `cancelledByUser` (closed early) or `skippedNoAd` (no fill, load error, playback
   error, SDK exception).
5. `proceed` and `skippedNoAd` both navigate to `/results`; only `cancelledByUser` stays, with
   `AdsStrings.rewardedDismissed`. An ad problem must never cost a Free user their search.
6. Home records the action in `AdPolicy` but never consumes quota or writes history. B2 does both, after a
   search completes with at least one lead.

### 12.3 Interstitial frequency

One `AdPolicy` per session, in `lib/domain/ads/ad_policy.dart`. All numbers are in `AdPolicyConfig`:

| Rule | Default | Why |
|---|---|---|
| Chance when everything else passes | 35% | Frequent enough to earn, rare enough not to annoy |
| Minimum gap between interstitials | 120 s | Never two in a row |
| Completed user actions between interstitials | 2 | The user has to have *done* something |
| No interstitial in the first | 60 s | Never at launch |
| No interstitial within | 60 s after a rewarded ad | The user just watched one |
| Pro | always false | Paid means ad-free |
| Busy | always false | Never while typing, loading or while a dialog is open |

Triggers are finished actions only: `AdTrigger.resultsClosed` (B2), `leadSaved` and `leadDetailClosed` (B3/B4),
`exportFinished` (B6). App resume is deliberately not a trigger. Screens call
`AdCoordinator.maybeShowInterstitial(trigger, isBusy: …)`; the coordinator applies the policy, shows, and calls
`recordInterstitialShown()`, which resets the action counter and starts the interval clock. `recordUserAction()`
is called when the user completes something.

### 12.4 Failure, logging and the test ad

`AdCoordinator` never throws: an SDK error becomes a logged skip. `AdLogger` is the seam for prompt E's
analytics/crash reporter; the default prints `[ads] …` in debug builds only. `FakeAdService` presents
`TestAdPage`, a plainly labelled five-second stand-in, instead of an SDK. It is debug-only and prompt E replaces
it with AdMob behind the same `AdService` interface.

### 12.5 Debug controls

The gallery's “Search, quota and ads (B1)” section sets the remaining Free searches (0–5), clears and restores
the seeded recents, picks the location outcome and the rewarded/interstitial outcomes, forces the next
interstitial past the policy roll, reads the live policy counters, opens the test ad page and shows the real
opt-in dialog. That is how every ad and quota state is checked without a network, an SDK or a purchase.

### 12.6 What B1 does not do

No ads SDK, no ad unit ids, no consent-management platform, no billing, and no interstitial trigger of its own:
B1 ships the policy, the coordinator, the rewarded flow on Home and the fake ad page, and later prompts call the
triggers they own.

## 13. Engine build policy

The lead engine is prompt D. When its capabilities are specified, **the first step is always a package
search, not a file**.

**Rule.** For every capability the engine needs, check maintained Flutter or Dart packages first. Use a package
whenever one qualifies; write custom code only where none does.

**A package qualifies when all of these hold:**

- actively maintained (recent releases, issues answered, no abandoned upstream);
- a permissive license (MIT/BSD/Apache-2.0; no copyleft we cannot ship);
- Android support on the minimum SDK, with no missing platform channel;
- no unacceptable terms-of-service or legal risk for the data source it touches (scraping restrictions, API
  terms, personal-data rules);
- a small footprint: no transitive dependency that pulls in a second HTTP stack, a database or a large native
  library.

**Capabilities to evaluate this way** (the list will grow as the engine is specified): HTTP with timeouts and
retries, rate limiting and backoff, HTML parsing and CSS selection, phone number parsing and
mobile/landline classification, email syntax and domain checks, DNS/MX lookup, export writers (CSV, XLSX, PDF,
vCard), and vCard generation.

**Recording.** Every package evaluated — accepted or rejected — is written into the engine's section of this
document with: the capability, the package and version, the decision, and the reason in one line (maintenance,
license, platform support, footprint, or data-source terms). A rejected package is as important to record as an
accepted one: it stops the next session from re-running the same evaluation.

**Not done here.** B2 researches no packages and adds no dependency. It only records the policy so prompt D
starts from it.
## 14. B9 stabilisation decisions

These are the decisions prompt B9 made; later prompts build on them.

- **One defaults source.** `effectiveDefaultFiltersProvider` is the only value Home
  starts from, Filters resets to, and both the Home badge and the Filters caption
  count deviations against. `test/features/filters/filter_count_parity_test.dart`
  enforces it over 30+ filter combinations, so Home and Results can never count
  against different defaults.
- **One deviation count.** `SearchFilters.deviationCount` is the only comparison;
  no screen recomputes it.
- **The integration suite is the on-device regression check.**
  `integration_test/app_smoke_test.dart` holds the eight flows; `flutter test
  integration_test -d <device>` runs them. It needs a debug build and a device.
- **adb is only for what integration tests cannot do**: system settings (dark mode,
  font scale, display size), rotation, system back, process death and logcat. It is
  never the way a flow asserts UI state.

### 14.1 The Home Filters button (B9 finding, resolved here)

**What B9 reported:** tapping the "Filters" control on Home toggled a quick filter
chip instead of opening the Filters screen.

**What it actually was: a real defect, not a bad tap.** Measured with `uiautomator`
on the emulator (Pixel 6 Pro, 1440×3120 @ 560 dpi → 411 dp), before the fix:

| Width | Filters node bounds (px) | Size | Quick chips inside it |
|---|---|---|---|
| 411 dp | `[56,1787][1384,1955]` | 1328×168 px = 380×48 dp | Email `[56,1801][315,1941]`, Phone `[336,1801][619,1941]`, Website `[640,1801][965,1941]` all inside |
| 360 dp | `[56,1769][1204,1937]` | 1148×168 px | same three, inside |
| 320 dp | `[56,1867][1064,2035]` | 1008×168 px | same three, inside |

The Filters control's accessibility node took the **whole row**, so the centre of the
node (what an accessibility tool, TalkBack or `adb shell input tap` aims at) sat over
the Phone/Website chips. A tap there toggled a chip, exactly as B9 saw.

**Root cause.** The button's `Semantics` node merged into the row and then inherited
the row's bounds; two causes contributed: `Semantics` was not a container, and the
button's own content was wrapped in an expanding `Center` inside the row.

**Fix.** `Semantics(container: true, …)` gives the button its own node, and the
expanding `Center` was replaced by a pass-through `SizedBox`, so the button's target
is its own 48 dp pill. After the fix, measured the same way:

| Width | Filters node bounds (px) | Size | Nearest chip right edge |
|---|---|---|---|
| 411 dp | `[1097,1787][1384,1955]` | 287×168 px = 82×48 dp | Website ends at 965 px — clear |
| 360 dp | `[917,1769][1204,1937]` | 287×168 px | Website ends at 889 px — clear |
| 320 dp | `[777,1867][1064,2035]` | 287×168 px | Website ends at 749 px — clear |

No hit areas overlap, and the button keeps a full 48 dp target. The button is already
visually distinct from a toggle chip — it is always outlined and carries the tune icon
plus the count badge, while a quick chip fills when selected — so no visual change was
needed.

**Regression tests** (`test/features/home/home_page_test.dart`):

- *the Filters button never overlaps a quick filter chip* — at 320, 360 and 411 dp,
  asserts each chip's rect does not overlap the button's, the button stays ≥ 48 px
  tall, then taps the **centre of the button** (the tap the device run made) and
  asserts Filters opened and no quick chip toggled.
- *the Filters button opens Filters and toggles no chip* — taps the button, asserts
  the Filters screen and that no badge appeared on return.

Verified again on the emulator after the fix: a tap at the button's own centre
(1240, 1871) opened Filters, and the saved default chips (email, phone) were
unchanged.

### 14.2 Saved select-all label at 320 dp

B9 saw the label ellipsised to "Sel…". Below 360 dp the toolbar now shows the short
label "All" (`SavedStrings.allChip`) while the semantics label stays "Select all", so
the accessible name never shortens. Covered by *below 360 dp the select-all label stays
readable* and *from 360 dp the select-all label is the full one* in
`test/features/saved/saved_page_test.dart`.

## 15. Local database (prompt C1)

### 15.1 Package decisions

Candidates checked live on pub.dev (December 2026), not from memory:

| Package | Version / published | Publisher, license | Platforms | Relational (joins, GROUP BY) | Typed queries | Reactive watch | Migrations | In-memory on host (Windows) | Native lib in the APK | 16 KB pages |
|---|---|---|---|---|---|---|---|---|---|---|
| **drift** | **2.35.4**, 3 weeks ago | simonbinder.eu, MIT, Flutter Favorite, 2.4k likes | Android, iOS, Linux, macOS, Windows, web | Yes (SQL) | Yes (codegen) | Yes (`watch()`) | Yes, first-class: schema versions, generated helpers, `drift_dev schema` tooling, migration tests | Yes, `NativeDatabase.memory()` on the VM | SQLite through `package:sqlite3` 3.x | Yes: SQLite ≥ 3.48 and the 3.x `sqlite3` native library are 16 KB aligned; verified on the built `.so`, not assumed |
| sqflite | 2.4.6, 2 weeks ago | tekartik.com, BSD, 5.5k likes | Android, iOS, macOS (desktop via `sqflite_common_ffi`, web experimental) | Yes (raw SQL) | No, raw `Map` rows | No reactive streams | Manual `onUpgrade` SQL only, no test harness | Yes, via `sqflite_common_ffi` | Uses the platform SQLite (no bundled `.so`) | Inherited from the OS SQLite — fine, nothing of ours to align |
| sembast | 3.10.1, 3 weeks ago | tekartik.com, BSD, 1.1k likes | Android, iOS, Linux, macOS, Windows, web | **No** — document store, no joins, no GROUP BY | No, map documents | Yes | Manual, key-based only | Yes | No native library | Not applicable |
| objectbox | 5.3.2, May 2026 | commercial vendor, Apache | Android, iOS, Linux, macOS, Windows (**no web**) | **No** SQL joins; links/relations only | Yes (codegen) | Yes | Model versions, in-place | No (needs the native library per host) | ~2–3 MB per ABI | Must be checked per ABI; not verified here |
| isar | 3.1.0+1, April 2023 | dormant, no stable release since 2023 | Android, iOS, desktop | **No** — object store, no SQL joins | Yes (codegen) | Yes | Schema version, manual | No | Per ABI | Unmaintained, not verified |
| isar_community | 3.3.2 | community fork, Apache | Android, iOS, Linux, macOS, Windows, **no web** | Same as isar | Yes | Yes | Manual | No | Per ABI | Not verified |

**Decision: `drift` 2.35.4**, with `drift_dev` 2.35.4 (dev dependency),
`build_runner` for code generation, `path` to build the database file path and
`path_provider` for the app documents directory. `sqlite3` 3.x arrives as drift's own
dependency and supplies the native library on Android, so `sqlite3_flutter_libs` is not
added — that package is end-of-life (`0.6.0+eol`: "update to version 3.x of
package:sqlite3 instead").

**Why drift:** it is the only candidate that meets every requirement at once —
relational SQL with joins and GROUP BY (the facet counts are one query, not a filter in
Dart), transactions, reactive streams, typed queries and first-class migrations with a
test harness, plus an in-memory database that runs on the host with `flutter test`.
sembast and isar fail the relational requirement outright; objectbox is a commercial
object store with no web target and a large native library; sqflite qualifies
relationally but has no typed queries, no reactive streams and no migration tooling, so
the parity rule and the watch streams would have to be handwritten in raw SQL.

**Risk:** code generation adds `build_runner` and generated `*.g.dart` files to the
build (committed, so a fresh checkout compiles without running the generator), and
drift's native SQLite adds roughly 1–2 MB per ABI to the APK — measured in section
15.6.

**Regenerate after changing a table** (single command):

```bash
dart run build_runner build --delete-conflicting-outputs
```

### 15.2 Conscious decisions

- **Encryption at rest: not added.** The stored data is public business contact
  details (name, address, phone, email, website) plus the user's own notes and
  follow-ups. `sqlcipher` would add weight, a second native library and a key
  lifecycle to manage for data that is not secret, so this is a deliberate "no".
- **Key-value storage for C2:** `shared_preferences` 2.5.6 (flutter.dev, BSD) with
  the `SharedPreferencesAsync` API (the legacy `SharedPreferences` API is documented
  as deprecated). Settings, the subscription cache, quota, export preferences,
  density and ad counters are in memory until C2; they do not need the relational
  store.
- **Notifications in C2:** `flutter_local_notifications` is the package to evaluate
  then (reminder scheduling with time zones). It is **not** added now.
### 15.3 Schema (version 1)

Only saved leads and their CRM data are persisted. A lead that exists only in a
search session lives in `LeadSession` and is never written.

| Table | Columns | Keys and indexes |
|---|---|---|
| `leads` | `id`, `name`, `category`, `address`, `area`, `city`, `state`, `country`, `latitude`, `longitude`, `website`, `rating`, `review_count`, `is_open_now`, `opening_hours`, `confidence_score`, `discovered_at`, `is_saved`, `saved_at`, `status`, `note`, `reminder_at`, `signature`, `search_text`, `search_digits`, `name_fold` | PK `id`; indexes on `status`, `reminder_at`, `signature`, `saved_at` |
| `contact_points` | `id`, `lead_id`, `kind` (`phone`/`email`), `value`, `type_label`, `phone_kind`, `email_role_based`, `email_disposable`, `email_domain_has_mx`, `email_matches_website_domain`, `status`, `confidence`, `found_on_url`, `found_at`, `is_primary`, `position` | PK `id`; FK `lead_id` → `leads.id` **cascade**; index on `lead_id`; `position` keeps discovery order |
| `lead_sources` | `lead_id`, `source` | PK (`lead_id`, `source`); FK cascade |
| `social_links` | `lead_id`, `source`, `url` | PK (`lead_id`, `source`); FK cascade |
| `tags` | `lead_id`, `tag`, `tag_key`, `position` | PK (`lead_id`, `tag_key`) — one tag per lead, case-folded; FK cascade; index on `lead_id` |
| `lists` | `id`, `name`, `name_key`, `created_at` | PK `id`; **unique** index on `name_key` (case-insensitive names) |
| `list_members` | `list_id`, `lead_id` | PK both; FK `list_id` → `lists.id` cascade, FK `lead_id` → `leads.id` cascade; index on `lead_id` |
| `search_history` | `id`, `niches`, `locations`, `sources`, `radius_km`, `country`, `lead_count`, `created_at` | PK `id`; index on `created_at` |

Dates are `INTEGER` milliseconds since the epoch; `status` is `LeadStatus.index`;
`sources` on leads are enum indexes and `social_links.url` holds the profile URL.

**Derived columns are written by one function.** `LeadSearchText` in
`lib/data/db/lead_mapper.dart` builds `search_text` (folded haystack: name,
category, area, city, address, note, tags, emails, website domain, phones — the
exact order and separators `SavedQueryEngine.matchesText` uses), `search_digits`
(its digits, so a phone query matches in SQL) and `name_fold` (the folded name,
so SQL name ordering equals the engine's). `signature` is
`LeadSignature.of(lead)`. Every write path goes through `LeadMapper.toCompanion`,
and a test asserts the SQL text search equals the engine's for the same rows.

**Cascades.** Deleting a lead removes its contact points, sources, social links,
tags and list memberships. Deleting a list removes only its memberships; the
leads stay saved. `deleteAllSaved` deletes leads (and thus every membership) but
keeps the empty lists.

### 15.4 Migration procedure

Schema version 1 lives in `lib/data/db/app_database.dart`; every later change is
one `DbMigration` step in `dbMigrations`:

1. Change the table (or add one) and raise `AppDatabase.currentSchemaVersion`.
2. Add a `DbMigration(from: n, to: n + 1, describe: '…', apply: (db, m) async { … })`
   to `dbMigrations`. `migrationApplies` decides which steps run for an upgrade.
3. Regenerate: `dart run build_runner build --delete-conflicting-outputs`.
4. Add a test to `test/data/db/migration_test.dart` in the shape of *a v1 file
   reopens with its data*: create the old file, insert a row, reopen with the new
   build, assert the row survived and the new column has its default.

The harness today proves the v1 → v1 no-op, that a v1 file reopens with its rows,
`user_version` and `PRAGMA foreign_keys = 1`, and that the selection rule takes
only the steps inside the upgraded range.

---

## 16. Engine decisions (D0)

Research and decision record for the real lead engine. Prompt D0 changed documentation only:
the evidence lives in `docs/engine/DATA_SOURCES.md`, `docs/engine/PACKAGES.md` and
`docs/engine/ENGINE_OPTIONS.md`. Nothing in `lib/`, `test/`, `pubspec.yaml` or Android changed.
All terms, prices, quotas and package versions were read live on 7 December 2026. **This is not legal
advice** — see decision 9.

### 16.1 The recommendation in one paragraph

Launch with an **on-device engine**: business listings from **Overture Places city packs** (permissive
licence, and the only free source whose schema carries phones, emails, websites and social links), plus
**a crawl of each business's own website** for email and phone enrichment. No backend, no API key, no
paid API at launch. The engine shows name, category, address, coordinates, phone, website, emails found
on the business's site, social links found there, hours where the data has them, and a confidence
score. It does **not** show ratings, review counts or "open now", because no source that permits
permanent storage provides them. Deep search becomes the headline Pro feature, the "Maps" source is
renamed "Listings", and the four social sources are removed from the Pro promise. A thin backend
(Geoapify live listings) is the designed fallback if the packs cannot cover enough of India, and the
interface does not change if that happens.

### 16.2 Decision matrix

| Source | Legal risk | Cost / 1,000 searches | Fields | Verdict |
|---|---|---|---|---|
| Google Places API (New) | **High** — bans export and saving names/addresses | ~$130 | richest, incl. ratings | **Not usable** |
| OSM via public Overpass/Nominatim | Medium (ODbL) + policy ban | $0 | sparse contacts; measured 10–33% phone | **Not usable** |
| OSM via paid host (Geoapify) | Low–medium | $0 in free tier; ~$6 at paid cap | OSM fields | Usable with conditions |
| **Overture Places** | **Low** (CDLA-Permissive-2.0 / Apache-2.0) | ~$0 | phones, emails, websites, socials, categories, hours | **Usable — recommended** |
| Foursquare OS Places | Low (Apache-2.0 + NOTICE) | ~$0 | same shape, portal-gated | Usable with conditions |
| HERE / TomTom / Mapbox / Azure / Yelp / Foursquare API | High for permanent storage | paid | rich | **Not usable** |
| Brave Search API | Medium | ~$5 | URLs + snippets only | Usable with conditions (discovery only) |
| Search-page scraping (Google, DDG) | **Very high** | $0 | — | **Prohibited** |
| **Business's own website** | Low (company) / medium (named people) | ~$0 | email, phone, socials, hours | **Usable — recommended** |
| Meta / Instagram / LinkedIn / X | **Very high** | — | — | **Not usable** — no compliant search |
| Hunter / Apollo | Low–medium (contract) | vendor | verified emails | Hunter later; Apollo not without OEM deal |

### 16.3 Decisions the owner must make

1. **Which sources at launch.** *(a)* Overture city packs + website crawl — recommended; *(b)* the same
   plus a thin Geoapify backend for national coverage; *(c)* a licensed vendor. **Consequence:** (a) is
   free and low-risk but only covers built cities and data is 1–2 months old; (b) adds a server and a
   vendor dependency; (c) costs more than the current Pro price can carry.
2. **Whether to run a backend.** *(a)* None at launch, static pack hosting only — recommended;
   *(b)* serverless proxy now. **Consequence:** (a) keeps keys and personal data off any server and keeps
   the Play Data safety form at "no collection"; (b) buys national coverage and freshness at ~$0–64/month
   and a privacy policy that must declare it.
3. **Whether social sources stay in the Pro promise.** *(a)* Remove them, keep social links found on
   business sites — recommended; *(b)* keep the promise and license data (no route found).
   **Consequence:** (a) requires copy, entitlement and paywall changes in D6; (b) is not deliverable
   compliantly and would be a deceptive-behaviour risk.
4. **What to say about verification and accuracy.** *(a)* Never claim verification; show where each
   contact came from — recommended; *(b)* add a later email-verification feature with its own honest
   wording. **Consequence:** (a) keeps the existing copy guard; (b) needs a vendor and a new disclaimer.
5. **Data retention for saved leads.** *(a)* Keep until the user deletes, clears data or uninstalls;
   no server copy — recommended; *(b)* auto-expire stale contacts after N months. **Consequence:** (a) is
   simplest and matches the local-CRM promise; (b) needs a UI for stale leads and a refresh path.
6. **Which regions the app is offered in.** *(a)* India first — recommended, because the packs, the
   phone metadata and the DPDP analysis are India-shaped; *(b)* India + English-speaking markets.
   **Consequence:** (b) adds GDPR/UK GDPR notice duties and a wider suffix/phone metadata burden.
7. **Disclaimer for users who message leads.** *(a)* In-app guidance plus a Terms clause: contact only
   businesses you may lawfully contact; consent and DLT registration apply to bulk SMS and calls —
   recommended; *(b)* no guidance. **Consequence:** (a) is a few strings; (b) leaves misuse entirely with
   the user and weakens the app's position with Play and TRAI.
8. **Pricing and the Pro value proposition.** *(a)* Keep ₹299/₹2,999 and re-base Pro on deep search,
   volume, no-website filter, unlimited saved and ad-free — recommended; *(b)* re-price for a paid data
   vendor. **Consequence:** (a) needs no billing change; (b) is prompt E territory.
9. **Lawyer review before launch.** *(a)* Yes — recommended and required for the DPDP position on
   storing named individuals' published contact details, and the ODbL/CDLA attribution wording;
   *(b)* launch without it. **Consequence:** (a) may change the retention or notice design; (b) is the
   largest avoidable risk in the project.
10. **Which cities ship in the first pack set.** *(a)* The measured metros (Ahmedabad, Mumbai, Jaipur,
    Delhi NCR, Bengaluru, Hyderabad, Pune, Chennai, Kolkata, Surat) — recommended; *(b)* nationwide
    from day one. **Consequence:** (a) keeps the download small and lets coverage be verified per city;
    (b) needs the backend or a very large download.

### 16.4 Proposed engine prompt plan

| Prompt | Scope |
|---|---|
| **D1** | **Measure before building.** Build a throwaway Overture India extract and measure the same 3 niches × 3 cities as D0 plus phone/email/website fill rates and `operating_status`. Decision gate: go/no-go for Option A. No app code. |
| **D2** | Engine skeleton and packages: add `dio`, `html`, `phone_numbers_parser`, `string_similarity`, `robots_txt`, `email_validator`; pack loader; query parsing; `LeadSearchEngine` implementation that returns listings only. |
| **D3** | Local search: category mapping, text/radius filters, `maxResults`, normalization, dedupe signature, confidence scoring, full `SearchEvent` stream and cancellation. |
| **D4** | Deep search: robots.txt, per-host politeness, page cap, `mailto:`/`tel:`/`wa.me`/JSON-LD extraction, provenance per contact point. |
| **D5** | Validation: E.164 + line type, email syntax/role/disposable, optional MX over DoH, `removeInvalidPhones`, accuracy harness on a 50-lead sample. |
| **D6** | Truthful UI: rename Maps→Listings, hide rating/reviews/open-now, reword social copy, entitlement changes, attribution screen, freshness line. |
| **D7** | Tests and hardening: recorded fixtures, golden query set, contract tests, offline determinism, performance budget, pack schema pin. |
| **D8** *(conditional)* | Thin backend (Option B) only if D1 or launch data shows packs are insufficient: serverless proxy, Geoapify key, quota, no query logs, privacy and Data safety updates. |
| **D9** *(later)* | Pro data expansion: paid places tier or a Hunter OEM arrangement, metering, cost caps, re-priced Pro. |

Each prompt stays separate so a failed coverage measurement (D1) or a licensing surprise stops the
chain before any engine code is written.
## 17. D1 results and gate

Coverage and licensing were the two things D0 could not answer. D1 measured them. Everything below is
in `docs/engine/D1_RESULTS.md`, `D1_ENRICHMENT.md`, `D1_PACK_AND_DELIVERY.md`, `D1_DECISION.md` and
`LAWYER_BRIEF.md`. Thresholds were committed and pushed in `D1_MEASUREMENT_PLAN.md` **before any data
query ran**, so the verdict cannot be argued into existence afterwards. Data was read live on
8 December 2026 from Overture release `2026-11-18.0` (schema `2.0.0`, 90,295,748 places).
**This is not legal advice.**

### 17.1 The gate

Measured over Mumbai / Delhi / Bengaluru × Dentists / Cafes / Gyms, as fixed in advance.

| Threshold | Measured | Result |
|---|---|---|
| median places per dentist cell ≥ 30 | **2,297** | PASS (77×) |
| median plausible-phone fill ≥ 50 % | **86.9 %** | PASS |
| median own-domain website fill ≥ 30 % | **36.0 %** | PASS |
| closed share < 15 % | 0.0 % | **NOT EVALUABLE** — 99.78 % of Indian records have no operating status |
| near-duplicate rate < 10 % | 17.0 % | **FAIL as defined** — 96 % of it is the shared-phone leg |

No NO-GO condition was met: phone fill 86.9 % (bar < 30 %), own-domain site fill 36.0 % (bar < 15 %),
large-metro dentist cells 1,607–2,737 (bar < 15).

**Verdict: CONDITIONAL.** Proceed to D2. The one failing threshold is a bad predicate rather than a bad
dataset — the name-and-distance leg, which is what actually identifies the same business listed twice,
measures **0.1–0.7 %**, and only 2.6–13.3 % of places sharing a phone are within 150 m of each other.
The freshness threshold is not a pass either: Overture publishes no operating status for India, so the
app must never imply a business is still trading.

### 17.2 What changed against D0

- **The schema moved.** `categories` is gone; Overture now ships `taxonomy` (`primary`, `hierarchy`,
  `alternates`) plus a flat `basic_category`. D0's planned category mapping does not exist any more, and
  D1 mapped all twelve niches to the live values instead.
- **Overture is not marginally better than OSM — it is a different dataset.** Ahmedabad dentists:
  D0's OSM found 20 places with 10 % phone, 5 % website and 5 % email; Overture finds **903 places with
  96 % phone, 47 % own-domain site and 66 % email**. Cafes 41 → 667, gyms 15 → 648.
- **The packs are small enough to bundle.** Ten metros × twelve niches is **57 MB gzipped**; all
  categories would be **316 MB**. Nothing needs Play Asset Delivery at launch, and Flutter's Asset
  Delivery packages are too immature to depend on anyway.
- **`bbox` is a real struct with row-group statistics**, so a city costs ~0.02 GB to extract instead of
  the whole 11.96 GB dataset. Total data transferred for the whole measurement: **0.246 GB**.
- **Deep search is a filler, not a multiplier.** A polite crawl found an email on 80 % of *reachable*
  sites, but 37.5 % of listed websites do not resolve at all, and the pack already carries a phone for
  about 90 % of places. It should not be the Pro headline.
- **The contact data is personal data in practice.** 73–85 % of the valid phones are mobiles and
  76–88 % of the emails are free-mail mailboxes, not `info@`. That is the main question in the lawyer
  brief.
- **Licences arrive per record**: CDLA-Permissive-2.0 for most, Apache-2.0 for Foursquare-derived
  records, CC0-1.0 for AllThePlaces — so a pack carries the licence in each row, not just once.
- **SQLite is confirmed, not assumed**: the app's own `sqlite3` build reports version 3.53.4 with
  `ENABLE_FTS5` and `ENABLE_RTREE`.

### 17.3 Revised engine plan

Section 16.4 stands except for **D1 (done)** and **D2, which now also owns the pack builder and the
delivery method** — D0 left both out.

| Prompt | Scope |
|---|---|
| ~~**D1**~~ | **Done.** Overture measurement, enrichment sample, pack prototype, delivery evaluation, lawyer brief. Gate: CONDITIONAL, proceeding. |
| **D2** | **Pack production + engine skeleton.** Committed pack builder (promoted from `tools/pack_research/build_pack.py`) writing one SQLite pack per city from a pinned release, with `meta`, FTS5, R\*Tree and per-record licence columns; packs bundled as app assets and loaded read-only; packages `dio`, `html`, `phone_numbers_parser`, `string_similarity`, `robots_txt`, `email_validator`; query parsing; `LeadSearchEngine` returning listings only. **No crawling.** |
| **D3** | Local search over the pack: category mapping, text/radius filters, `maxResults`, normalisation via the existing `foldText`, the **corrected** dedupe rule, confidence ranking, full `SearchEvent` stream, cancellation. |
| **D4** | Deep search: robots.txt, per-host politeness, 3-page cap, `mailto:`/`tel:`/`wa.me`/JSON-LD extraction, provenance per contact point. **Blocked until a real contact URL exists for the production User-Agent.** |
| **D5** | Validation: E.164 + line type, email syntax/role/disposable, optional MX over DoH, `removeInvalidPhones`, 50-lead accuracy harness. Must re-test the Dart phone package against D1's `phonenumbers` results. |
| **D6** | Truthful UI: Maps→Listings, no rating/reviews/open-now, reworded social copy, entitlement changes, attribution screen fed by the pack's `meta`, freshness wording that promises nothing. |
| **D7** | Tests and hardening: recorded fixtures, golden query set, contract tests, offline determinism, performance budget, pinned pack schema. |
| **D8** *(conditional)* | Backend (Option B) or Play Asset Delivery only if an all-category pack or cities beyond ten become a requirement. Not planned. |
| **D9** *(later)* | Pro data expansion: paid places tier or a Hunter OEM arrangement, metering, cost caps, re-priced Pro. |

### 17.4 Decisions the owner still has to make

1. **Launch city set — there is a real gap.** D0's decision 10 names Chennai and Kolkata among the first
   ten cities, but D1's pre-registered list measured Vadodara and Rajkot instead. Either measure Chennai
   and Kolkata before D2 (~0.05 GB, minutes) or launch on the ten measured cities.
2. **Approve the corrected duplicate rule** (same name within 100 m, or same phone *and* within 150 m),
   or the 17 % figure stands and has to be explained in the release notes.
3. **Lawyer review before launch** (D0 decision 9). The brief is written and waiting in
   `docs/engine/LAWYER_BRIEF.md`; the per-record licence mix and the free-mail emails are the two items
   most likely to change the design.
4. **Approve "deep search" as a filler rather than the Pro headline**, on the measured evidence.
5. **Provide a contact URL for the production crawler** — D4 cannot exist without it.
## 18. D2 decisions: what the launch engine is, and what it is not

Prompt D2 turns the D1 research into binding decisions. Everything here is
final for v1 unless a later prompt records a change. **This is not legal advice**;
the lawyer review runs in parallel on `docs/engine/LAWYER_BRIEF.md`.

### 18.1 The launch engine

- **Overture Places city packs, bundled in the app.** Not downloaded, not fetched,
  not hosted. Release `2026-11-18.0`, schema `2.0.0`, packs built by
  `tools/pack_builder/` and shipped as app assets.
- **No backend.** See §18.5. There is no server of ours, no account, no sync, no
  remote config and no telemetry.
- **Twelve measured niches**, over the launch city set recorded in
  `docs/engine/D1_DECISION.md` / this prompt's results section.

### 18.2 The corrected duplicate rule

D1 measured 17 % "duplicates" on a predicate that counted a shared phone number
as a duplicate. The corrected rule, binding on D3:

> Two places are the same business when their names match at **similarity ≥ 0.92**
> on the folded name **and** they are within **100 m**, **or** when they share the
> same normalised phone **and** are within **150 m**.

Rationale: only 2.6–13.3 % of shared-phone places are co-located, so a phone alone
is not evidence. D3 tunes the exact similarity threshold on real data and records
what it chose.

### 18.3 What "deep search" is worth, and what sells Pro

- **Deep search is a filler, not the headline.** D1's crawl found an email on 80 %
  of *reachable* sites, but 37.5 % of listed websites do not resolve and the pack
  already carries a phone for ~90 % of places.
- **The no-website filter is the Pro differentiator.** About **64 % of listings
  have no own-domain website** — that is the segment a web-design, SEO or
  marketing user actually wants, and no competitor surfaces it.
- **Free-mail emails are kept, but every email carries a class** — `role`,
  `freemail`, `owndomain`, `other`. A later prompt adds a
  business-domain-emails-only filter. The pack stores the class per contact so the
  filter needs no re-derivation.
- **Fill rate is not accuracy.** 87 % phone fill means 87 % of listings *have a
  phone number*, not that 87 % of those numbers are correct or current. No copy may
  imply otherwise.
- **No copy may say or imply a business is still trading.** `operating_status` is
  99.78 % NULL for India; the app cannot know.

### 18.4 The crawler contact page

The production crawler's User-Agent needs a real contact URL. It will be a
**static information page, not a backend**: one page that also hosts the privacy
policy and the Terms. It serves HTML and nothing else — no API, no form handler,
no cookies. D4 is blocked until it exists.

### 18.5 No-backend architecture (binding on this and every later prompt)

1. **No server of ours.** No own API, no accounts, no cloud sync, no remote
   config, no analytics, crash-reporting or telemetry SDK that transmits data. All
   lead data is bundled in the app or created on the device.
2. **The only allowed network uses, ever:** (a) the ads SDK (prompt E), (b) Google
   Play Billing (prompt E), (c) fetching a business's own public website for deep
   search (prompt D4), (d) opening external links through system intents. Nothing
   else.
3. **Packs are bundled in app assets.** No pack download, no static-hosting
   dependency, no Play Asset Delivery.
4. **Subscription state is checked on the device** through Google Play's client
   library only (prompt E); no server-side receipt validation.

### 18.6 Cancelled, and accepted risks

- **Cancelled:** the D0 plan item "optional MX check over DNS-over-HTTPS". A
  third-party resolver would see every domain a user investigates, which is user
  behaviour we promised never to emit. Email validation in D6 is syntax, role,
  disposable-list and pack-class only.
- **Accepted v1 risk:** client-side-only subscription checks can be faked on a
  rooted device. No server-side receipt validation means a determined user can
  obtain Pro without paying. Accepted because the alternative is the backend this
  architecture forbids; it is recorded here so the decision is deliberate rather
  than forgotten.

## 19. D2 results: the pack data layer

Measured on 2026-12-08, Overture release `2026-11-18.0`, builder 1.0.0. Every
"PASS" below is something that actually ran; anything that did not is marked
NOT RUN with its reason.

### 19.1 What shipped

| Piece | Where |
| --- | --- |
| Format spec (versioned, normative rules) | `docs/engine/PACK_FORMAT.md` |
| Size budget, variants A–G | `docs/engine/PACK_BUDGET.md` |
| Builder + tests | `tools/pack_builder/` |
| Release gate | `tools/release_preflight.py` |
| Pack layer | `lib/data/packs/` |
| Debug inspector | design gallery, "City packs" |
| Fold contract | `tools/pack_builder/testdata/fold_cases.json` |

### 19.2 The numbers

- **11 cities, 12 niches, 290,185 places**, each with the contacts and links its
  source provides.
- **58.7 MB gzipped** — inside the 60 MB budget, which D1's 250 B/place estimate
  would have missed (D1 projected ~62.7 MB for this set; the shipped format is
  202 B/place).
- **173.4 MB unpacked**, which is why the app installs a city on first search
  rather than everything at startup.
- Getting inside the budget took three measured index changes, not a bigger
  budget: stop indexing `name_fold` beside `search_text` that already starts with
  it (−3.2 MB), `detail=none, columnsize=0` on FTS5 (−4.5 MB), and drop the
  separate `name_fold` index (−3.7 MB).

### 19.3 Validation

- **PASS** — `dart format`, `flutter analyze` (no issues), `flutter test`
  (945 passed, 4 skipped), Python unittest (31 passed).
- **PASS** — the Real Estate phone anomaly is a data gap, not a parser bug: the
  parser keeps 99.0–99.6 % of values, and only 60.9 % of Chennai Real Estate
  listings have any phone at all (`tools/pack_builder/README.md`).
- **PASS** — determinism: two builds, and a build over reversed input, are
  byte-identical, including the gzip header.
- **PASS** — the builder refuses a pack whose licence has no registered notice.
- **PASS** — `release_preflight.py`: 41 checks, 0 failed.
- **PASS** — `flutter build apk --debug` bundles exactly 12 pack files (11 packs
  + the manifest), not the unpacked databases.
- **PASS** — the debug APK installs on the Pixel 6 Pro emulator (Android 16,
  API 36) and launches with no error in logcat.
- **NOT RUN** — the debug inspector was not opened on the device. The packs are
  in the APK and the app runs, but nobody has looked at the "City packs" section
  on screen.
- **PASS** — no-backend guards (`test/packs/no_backend_guard_test.dart`): no HTTP
  client or socket in `lib/`, no networking or telemetry SDK, no download path in
  the pack layer, no DoH resolver anywhere, no receipt-validation endpoint, real
  packs ignored by git.
- **UNVERIFIED** — the guards are static, file-based checks. They cannot prove a
  runtime makes no network call; only traffic capture can, and that was not done.

### 19.4 Known limitations, stated rather than hidden

- **Non-Latin names do not fold.** `SavedQueryEngine.foldText` lowercases and
  strips Latin diacritics, and passes Devanagari, Gujarati, Tamil and Bengali
  through unchanged. So `ahmedabad` will not match `अहमदाबाद`. The fold rule is
  shared with saved-lead search, so D2 recorded the limitation (with generated
  cases) instead of changing it.
- **The fold rule is inconsistent**, and the builder reproduces the app exactly
  rather than the app's intent: `Ærø` folds to `aero` but `Œuvre` stays `œuvre`.
- **Byte-identity is promised within one SQLite version**, not across upgrades.
  The manifest hashes are the source of truth.
- **Headroom is 1.3 MB.** Adding another city needs a narrower niche set, not a
  quiet budget bump.
- **Row ids are not stable across rebuilds** (rows are sorted for determinism),
  so nothing may persist a pack row id.
- **No real pack is committed**, by design, so a fresh checkout has an empty
  manifest and the debug inspector says so.

### 19.5 Decisions taken in D2

- One read-only SQLite file per city, gzipped in the APK, installed under the app
  support directory (not documents: packs are regenerable app data and must stay
  out of backup).
- Two hashes, then a staging rename: a pack is never used unless it matches the
  manifest, and a killed install never leaves a truncated database.
- `own`-domain linkage is the only thing that counts as a website; a directory
  listing or social page is stored as a link with its class and must never be
  crawled. This is the gate for the ~64 % "no website" Pro filter.
- Unparseable phones are dropped at build time, so nothing downstream has to
  repair them.
- `crypto` was added to `pubspec.yaml` for SHA-256 and used only by
  `lib/data/packs/`. No other dependency was added.
