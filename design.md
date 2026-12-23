# EchoGrid — Design System & UI Architecture (`design.md`)

> Single source of truth for **EchoGrid's** visual language, blur & immersion architecture, typography, component patterns, and screen-by-screen UI guidelines.  
> Pair with [instructions.md](./instructions.md) for product scope, data schemas, and strict non-goals.

---

## 1. Design Philosophy

EchoGrid should feel like a **flagship, calm, atmospheric spatial app** — never like a cluttered emergency dashboard or a stack of heavy grey boxes.

1. **Immersive Full-Bleed Canvas:** Content floats directly over living edge-to-edge backdrops — looping weather videos on `Home`, dark atmospheric OSM satellite/vector maps on `Map` & `Tactical Map`, soft tonal halos on `Family` & `Supplies`, and a clean 3D cutaway viewport on the `3D Building Sheet`.
2. **Progressive Blur Over Boxy Cards:** Instead of wrapping every section in thick bordered cards, separate foreground hierarchy with **gradual top-to-bottom progressive blur**, **lightweight frosted accents**, and **generous whitespace + hairline dividers (`0.6–0.8px`)**.
3. **Calm-to-Storm Adaptive Mood:** One unified visual grammar shifts seamlessly across four operational states:
   - **Calm** — Serene, airy, weather-driven daylight/dusk atmosphere.
   - **Storm** — Deeper dramatic tones, sharper amber/crimson accents, pulsing alert dot.
   - **Disaster (OLED `#000000`)** — Zero blur, zero video, zero animations, maximum contrast for survival battery life.
   - **Rescuer (Tactical Dark)** — Obsidian + botanical/slate dark map + crisp lime/cyan/amber action tokens.
4. **Performance-First Blur (Budget Android Friendly):** Everything runs smoothly at 60fps on devices like the **Redmi 8A Dual (Android 10 / SD439)** without heavy custom fragment shaders or paid third-party shader packages.

---

## 2. Color System & Tokens

### Core Surfaces
| Token | Value | Usage |
|---|---|---|
| `bgObsidian` | `#050608` | Base canvas & bottom fade anchor across Citizen screens |
| `bgTactical` | `#07090C` | Base canvas for Rescuer screens |
| `bgOled` | `#000000` | Pure black canvas for Disaster Mode (OLED pixel-off savings) |
| `surfaceGlassDark` | `rgba(10, 13, 18, 0.34–0.46)` | Floating dock, pills, search bars, live overlay cards |
| `surfaceSheetDark` | `rgba(14, 18, 16, 0.82–0.90)` | Seamless bottom sheets over maps & tactical lists |
| `surfaceOledCard` | `#0A0A0C` | Disaster Mode flat containers (zero blur) |
| `surfaceTintSoft` | `rgba(255, 255, 255, 0.08–0.15)` | Active chips, selected dock pill, subtle frosted highlight |
| `hairlineSubtle` | `rgba(255, 255, 255, 0.16)` | Section dividers, `3×2` metric rules, list separators |
| `hairlineRim` | `rgba(255, 255, 255, 0.20–0.28)` | Crisp rim stroke on floating blur pills & dock |

### Typography Colors
| Token | Value | Contrast Role |
|---|---|---|
| `textPrimary` | `#FFFFFF` | Headlines, temperatures, primary metric values, active labels |
| `textSecondary` | `rgba(255, 255, 255, 0.78)` | Subtitles, metric labels, timestamps, inactive nav labels |
| `textTertiary` | `rgba(255, 255, 255, 0.54)` | Quiet kickers, fading bottom rows, placeholder search text |
| `textOnLightPill` | `#0B0E11` | Text/icons inside crisp solid white active dock pills & halos |

### Semantic & Atmospheric Accents
| Role | Token | Value | Usage |
|---|---|---|---|
| Safe / Clear / Ready | `accentSafe` | `#34D399` / `#22C55E` | Offline Vault synced, Safe Entry (3D), I'm Safe, resolved |
| Tactical Route / Active Track | `accentPulseLime` | `#E4F4B8` | Active route line, live progress beacon, dry elevation badge |
| Info / Water / Calm Sky | `accentCyan` | `#38BDF8` | Water level, calm weather accents, Rescuer claimed partial |
| Watch / Storm / Caution | `accentAmber` | `#F59E0B` / `#FBBF24` | Storm warnings, supplies needed, claimed lock, battery watch |
| Critical / Blocked / SOS | `accentCritical` | `#EF4444` / `#FF2D2D` | Live alert dot, Hold-to-SOS, blocked entrance (3D), `<15%` battery |
| Cyclone / Extreme | `accentStormViolet` | `#7C3AED` | Extreme pressure-eye glow, severe atmospheric haze |

---

## 3. Blur, Immersion & Depth Architecture

### A. Progressive Blur (Full-Bleed Backdrops)
Used on `Home` (over live weather video) and `Map` / `Tactical Map` (behind lower sheets):
- **Never** wrap a `BackdropFilter` inside a `ShaderMask(blendMode: BlendMode.dstIn)` whose child is `Colors.transparent` — alpha `0 × mask = 0` wipes out the blur entirely on Android and iOS.
- Use **non-overlapping horizontal `ClipRect` + `BackdropFilter` strips** with gently increasing `sigma`, layered beneath a **continuous multi-stop `LinearGradient` scrim** so there are zero hard seam steps.
- **Recommended Home Video Progressive Ramp (`WeatherVideoBackdrop`):**
  - `0% → 48%` — Unblurred (`sigma: 0`) so real-life video shines clearly
  - `48% → 59%` — `sigma: 1.5`
  - `59% → 70%` — `sigma: 3.5`
  - `70% → 80%` — `sigma: 6.0`
  - `80% → 90%` — `sigma: 9.5`
  - `90% → 100%` — `sigma: 13.0`
- **Continuous Scrim Overlay (over blur):**
  - `0.00`: `rgba(5, 6, 8, 0.22)` (`0x38`) — protects top bar & bold title
  - `0.24`: `rgba(5, 6, 8, 0.05)` (`0x0E`) — crystal-clear focal window
  - `0.48`: `rgba(5, 6, 8, 0.21)` (`0x36`) — soft transition start
  - `0.68`: `rgba(5, 6, 8, 0.44)` (`0x70`) — mid readability haze
  - `0.85`: `rgba(5, 6, 8, 0.62)` (`0x9E`) — high contrast for gauges/charts
  - `1.00`: `rgba(5, 6, 8, 0.75)` (`0xBF`) — anchors floating bottom dock
- **Hardware Video Rule:** Always create Android `VideoPlayerController` with `viewType: VideoViewType.textureView` and `VideoPlayerOptions(mixWithOthers: true)` so `BackdropFilter` samples video frames reliably on Android 10+.

### B. Light Blur Accents (Depth-of-Field UI)
Keep blur lightweight and intentional — **no `oc_liquid_glass` fragment shaders**.
- **Floating Pills / Circular Icon Buttons:** `ClipRRect` + `BackdropFilter(sigma: 12)` + `rgba(0,0,0,0.28)` + `0.8px` white `20%` rim.
- **Floating Bottom Menu Bar (Dock):** `ClipRRect(borderRadius: 32)` + `BackdropFilter(sigma: 14–16)` + `rgba(0,0,0,0.34)` + `0.8px` white `18%` rim.
- **Floating Mini Overlay Cards (e.g. Live Tracking / SOS Status):** `ClipRRect(borderRadius: 20)` + `BackdropFilter(sigma: 14)` + `rgba(12,16,14,0.52)` + `0.8px` white `18%` rim.
- **Blur-Accent Focus States (Selector Rows):** For discrete pickers (floor `F0–F4`, weather scenes, severity tags, mood/status checks):
  - **Active item:** crisp, full-contrast, soft radial white halo (`BoxShadow` blur `22`, `rgba(255,255,255,0.28)`), crisp icon/label.
  - **Inactive neighbors:** gently muted opacity (`0.42–0.58`) with subtle translucent ring so the active choice pops effortlessly through depth-of-field.

### C. Fading Bottom Lists
Inside bottom sheets and long scrollable feeds, apply a **gentle vertical opacity fade** near the lower edge (`alpha 1.0 → 0.55 → 0.25`) or sit beneath `BottomProgressiveBlurFade` (`sigma: 5` → `10`, dark gradient `0.0 → 0.25 → 0.62`) so scrolling content dissolves softly behind the floating dock instead of clipping harshly.

---

## 4. Typography Scale

Use the crisp system sans-serif (`Roboto` on Android) with tight display tracking, generous body readability, and a custom **5×7 `DotMatrixText`** widget for signature technical readouts.

| Style | Size / Weight | Tracking / Height | Example Usage |
|---|---|---|---|
| **Editorial Hero Title** | `44sp` / `w900` | `+1.5` / `0.96` | `KHARGHAR` (uppercase over clear sky) |
| **Hero Sub-Metric** | `18sp` / `w500` | `+2.0` / `1.2` | `29° · SUNNY` |
| **Screen Heading** | `24–28sp` / `w500–w600` | `-0.5` / `1.15` | Greeting / modal sheet header |
| **Dot-Matrix Readout** | `DotMatrixText` (`dotSize: 3.1–4.2`) | — | Flood Risk Score (`84`), SOS Tag (`F2-4P`) |
| **Metric Primary Value** | `19–22sp` / `w600–w700` | `-0.3` | `48%`, `9 km/h`, `18.6 mm` |
| **Row / Card Title** | `15–16sp` / `w600–w700` | `0.0` | `Sai Krupa CHS`, `Sector 3 Main Circle` |
| **Body / Advisory** | `13sp` / `w400` | `+0.1` / `1.4` | Storm advisories, empty states, notes |
| **Section Kicker** | `10–11sp` / `w700` | `+1.1–1.2` | `FLOOD RISK INDEX`, `RAIN & SURGE TREND` |
| **Metric Label / Nav** | `10–11sp` / `w500` | `+0.2` | `Humidity`, `Wind`, `Home`, `Map` |

- **Text Over Video Rule:** Always add a soft protective drop shadow on unboxed foreground text over bright skies/clouds:  
  `Shadow(blurRadius: 12–24, color: Color(0x66000000))`

---

## 5. Layout, Spacing & Chrome Grammar

- **Edge-to-Edge Screens:** Always use `extendBody: true`, `extendBodyBehindAppBar: true` on immersive backdrop tabs (`Home`, `Map`, `Tactical Map`), and `SystemUiOverlayStyle.light`.
- **Base Margins:** `16–20dp` horizontal padding on content; `12–18dp` padding on floating controls.
- **Scroll Bottom Clearance:** Always add `bottomInset + 116dp` bottom padding on scrollable lists so the final item scrolls comfortably above the floating bottom dock.
- **Border Radius Hierarchy:**
  - Floating bottom dock & primary pill CTAs: `30–36dp`
  - Seamless bottom sheets: `28dp` top corners
  - Overlay telemetry cards & modals: `20–24dp`
  - Filter chips & quick buttons: `12–16dp`
  - Circular icon droplets: `999dp` (full circle)
- **Dividers:** Prefer `0.6px` `rgba(255,255,255,0.16)` hairlines over full card borders.

---

## 6. Signature Reusable Components

### 1. Floating Blur Bottom Menu Bar (`Dock`)
- Suspended `12dp` above bottom safe area (`margin: 18dp` horizontal).
- Translucent frosted pill (`sigma: 14`, `rgba(0,0,0,0.34)`, `0.8px` rim).
- **Active tab treatment:** Either a crisp soft translucent pill **or** a solid white circular badge with dark icon (`#0B0E11`) for maximum glanceability on atmospheric backdrops.
- **Optional detached quick-action circle** (`52dp` frosted circle to the right of the dock) for 1-tap high-frequency actions:
  - Citizen: quick jump to `SOS` / `Report Road Block`
  - Rescuer: quick jump to `Paste Forwarded Chaos`
- **Disaster / `<15%` Battery override:** Drops blur completely, switches to pure `#000000` with `#242428` hairline stroke.

### 2. Top-Bar Floating Controls
- Left: `30–36dp` circular frosted brand/menu droplet.
- Right: Discreet frosted pill (`DemoSwitcherPill` — dot + current mode/scene + tune icon) or notification/alert circle with crisp `#EF4444` unread dot.

### 3. Editorial Atmospheric Hero
- Fullscreen edge-to-edge backdrop (`WeatherVideoBackdrop`).
- Upper crisp zone: 5-dot horizontal scene pager → bold uppercase location (`KHARGHAR`) → temperature & condition (`29° · SUNNY`).
- Lower feathered blur zone: pin icon + society name (`Sai Krupa CHS`) + quiet metadata (`Sector 3 · Date · Offline Ready`).
- Horizontal swipe switches scenes smoothly without cluttered buttons.

### 4. Borderless `3×2` Editorial Weather Metrics
- Zero card rectangles — values sit directly on the blurred video canvas.
- Separated exclusively by `0.6px` horizontal and vertical hairlines.
- Keeps the screen airy, scannable in under a second, and visually calm.

### 5. Floating Live Status Overlay Card (Map & Missions)
- Anchored compactly over the edge of a live map (`~52%` width or slim floating banner).
- Anatomy:
  1. Kicker with pulsing status dot (`● LIVE TRACKING` / `● ACTIVE RESCUE`) + diagonal expand arrow (`↗`).
  2. Bold headline (`Boat-04 · 4 min`, `Water: 4.5 ft`).
  3. Subtle subtitle (`Main Gate submerged · Rear Stair dry`).
  4. **Thin horizontal progress bar** with glowing `accentPulseLime` fill and moving circular icon marker (evacuation progress / ETA / water depth).

### 6. Seamless Frosted Bottom Sheet (`Map` & `Tactical Map`)
- Rounded `28dp` top corners, `surfaceSheetDark` (`rgba(14,18,16,0.86)`) + light `BackdropFilter(sigma: 16)` + `0.8px` top rim.
- Integrated translucent pill search bar (`Search building, flat, or hazard...`).
- Borderless list rows with circular leading icon chip, 2-line title/meta, right-aligned priority/ETA readout, and subtle bottom opacity fade on older/lower items.

### 7. Depth-of-Field Blur-Accent Selector
- Row of 5 circular nodes (`F0`–`F4`, weather moods, hazard types, or severity states).
- Selected node renders bright and sharp with a soft white radial halo; unselected nodes sit softly recessed & slightly translucent.

### 8. Segmented Progress / Streak / Delivery Strip
- Compact frosted rounded container holding circular step dots connected horizontally:
  - Completed: solid white/green check circle
  - Current: crisp glowing ring/badge (`TODAY` / `RELAYING`)
  - Upcoming: dashed translucent circle (`rgba(255,255,255,0.28)`)
- Used identically for **3-Step SOS Delivery Tracker**, **Household Preparedness Checklist**, and **Mission Evacuation Steps**.

### 9. Dot-Matrix Radial Tick Gauge & Stepped Forecast Chart
- `RadialTickGauge`: 36 radial ticks, active ticks colored by semantic accent, centered `DotMatrixText` score, subtitle, and bordered status pill.
- `SteppedForecastChart`: clean stepped horizontal segments, vertical soft gradient fill beneath, single glowing peak marker + label.

---

## 7. Adaptive Lifecycle Overrides

| State | Backdrop | Blur & Motion | Bottom Dock | Primary Accent |
|---|---|---|---|---|
| **Calm** | Fullscreen sunny/cloudy video | Progressive blur (`sigma 1.5–13`), smooth transitions | Floating frosted pill | `#34D399` / `#38BDF8` |
| **Storm** | Fullscreen rain/storm/cyclone video | Progressive blur + crimson/amber advisory CTA | Floating frosted pill | `#F59E0B` / `#EF4444` |
| **Disaster** | Pure `#000000` OLED black | **ZERO** blur, **ZERO** video, **ZERO** animations | Flat `#000000` + `#242428` border | `#FF2D2D` / `#22C55E` |
| **Rescuer** | Dark muted map / `#07090C` obsidian | Light blur on floating sheets, pills & dock | Floating frosted dark pill | `#E4F4B8` / `#38BDF8` |
| **Battery Guard (`<15%`)** | Static frame / obsidian | Automatically pauses video, disables blur & animations | Flat hairline border | `#EF4444` warning strip |

---

## 8. Screen-by-Screen Application Guide

| Screen | Backdrop | Key Components |
|---|---|---|
| **Citizen `Home`** | Fullscreen weather video + progressive bottom blur | Editorial `KHARGHAR` hero, `3×2` borderless weather metrics, `ENTER DISASTER MODE` pill CTA (severe), `RadialTickGauge`, `SteppedForecastChart`, 3-column quick links |
| **Citizen `Map`** | Fullscreen dark-tinted OSM map (`flutter_map`) | Top floating circular droplets + `"N hazards nearby ⌄"` pill, compact floating Live Alert card, seamless frosted bottom sheet with search pill & road blockage rows |
| **Citizen `My Building`** | Subtle atmospheric obsidian gradient | Depth-of-field **Floor Selector (`F0–F4`)**, clean 2D `CustomPainter` floorplan with entrance chips (`Open` / `Blocked`), known hazard tags, segmented preparedness strip |
| **Citizen `Family`** | Soft tonal emerald/obsidian radial halo | Minimal greeting heading, inline stepper controls for headcount & floor, frosted hairline form fields, blur-accent vulnerability tag circles (`Elderly`, `Wheelchair`, `Pregnant`, `Infant`), pill Save CTA |
| **Citizen `Disaster Mode`** | Pure `#000000` OLED | Battery % + offline pill, crisp SOS/Needs tab switch, floor/people quick chips, large Hold-to-SOS ring with `DotMatrixText`, 3-step segmented Delivery Tracker, `"I'm Safe"` button, `2×2` 1-tap emergency dialers |
| **Rescuer `Assignments`** | `#07090C` obsidian with subtle ambient top glow | Summary counters, detached/floating `"Paste Chaos"` quick-action button, filter pills, borderless hairline mission rows with priority score & `Claim & Lock` pill |
| **Rescuer `Tactical Map`** | Fullscreen dark-tinted OSM map | Same visual language as Screenshot 1: floating `"N active clusters ⌄"` pill, glowing lime active route + cluster markers, Live Mission tracking overlay card, seamless bottom sheet listing road blocks & buildings (tap → opens 3D Sheet) |
| **Rescuer `3D Building Sheet`** | Seamless rounded `28dp` dark frosted sheet over map | Embedded offline Three.js WebView, clean **0–20 ft Water-Level Slider** with live depth readout, `BLOCKED` (red) vs `SAFE ENTRY` (green/lime) pills, partial evacuation counter (`Evacuated X / Y`), 1-tap entrance override buttons |
| **Rescuer `Supplies & Sync`** | `#07090C` obsidian + soft cyan/amber halo | Segmented mesh/sync status strip, airy hairline supply demand list, active team lock summary |

---

## 9. Accessibility, Contrast & Readability Guardrails

- Maintain **≥ 4.5:1 effective contrast** for body text and labels; never place low-alpha text directly over raw unblurred bright video.
- Use `Shadow(blurRadius: 12–24, color: Color(0x66000000))` on floating hero text over dynamic footage.
- Minimum interactive tap target: **`44 × 44 dp`** (dock items, circular droplets, chips, floor steppers, SOS button).
- Provide `Semantics` labels (`button`, `selected`, concise state description) on every icon-only button, dock tab, pager dot, and gauge.
- Never rely on color alone for safety status — always pair red/green/amber with explicit icon + uppercase text (`BLOCKED`, `SAFE ENTRY`, `LOW PWR`, `RESOLVED`).

---

## 10. Technical Rules & Anti-Patterns

- **DO NOT** re-add `oc_liquid_glass` or heavy custom refraction shaders (hurts frame rate on Android 10 / budget GPUs and requires Impeller).
- **DO NOT** wrap `BackdropFilter` inside `ShaderMask(blendMode: BlendMode.dstIn)` with a transparent child (causes invisible blur on Android & iOS).
- **DO NOT** stack thick opaque cards over full-bleed videos — use progressive blur strips + hairlines + whitespace.
- **DO NOT** use paid Google Maps SDK — style free `flutter_map` + OpenStreetMap tiles with a muted dark atmospheric color filter (`ColorFilter.matrix`) to match Screenshot 1.
- **DO NOT** block screen boot on network calls or video initialization; always show the offline fallback backdrop or SQLite cache instantaneously.
- **ALWAYS** keep blur/video/animations gated behind `!appState.shouldDisableAnimations` (`Disaster Mode` or Battery Guard `<15%`).

