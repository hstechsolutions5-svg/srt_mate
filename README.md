# SRT Mate — Subtitle Viewer, Editor & Analyzer

**Built by [Huzentra Technologies](https://linkedin.com/in/huzentra-technologies/)**  
*Building Technology. Creating Possibilities.*

SRT Mate is a clean, lightweight Flutter mobile utility for opening, reading, editing, translating, analyzing, comparing, and exporting `.srt` subtitle files directly from your phone.

---

## ✨ Features

### Core Subtitle Workspace
- **Instant `.srt` Import:** Load subtitle files directly from device storage using the modern `file_picker` static API (`FilePicker.pickFile()`).
- **Clean Timestamped Cards:** Browse cues in a responsive, overflow-safe Material 3 layout styled with Huzentra Technologies branding.
- **Search & Filter:** Search by dialogue text or cue number, and filter by detected emotional tone.
- **Inline Cue Editing:** Edit subtitle text safely in a dedicated dialog without breaking timestamps.
- **Recent Files History:** Quickly reopen previously viewed `.srt` files.
- **First-Launch Onboarding:** 3-screen introduction (Huzentra Technologies intro + 2 app overview screens) shown only on first install; subsequent launches open directly into the Home Screen.

### Multilingual Translation, Tone & Summaries
- **Batch Translation (6 Languages):** Translate subtitles across **English (`en`)**, **Urdu (`ur`)**, **Hindi (`hi`)**, **Spanish (`es`)**, **French (`fr`)**, and **German (`de`)** with live progress tracking.
- **Original / Translated Toggle:** Switch back and forth between the source and translated script with one tap.
- **Multilingual Tone Detection:** Automatically tags cues across `Positive`, `Angry`, `Sad`, `Fear`, `Questioning`, and `Neutral` using Unicode-aware keyword and punctuation analysis.
- **Key Highlights Summary:** Extracts top keyword-driven highlights from any loaded or translated subtitle script.

### Standout Analysis Tools
- **Tone-Arc Timeline:** Interactive horizontal mood strip showing how tone shifts across the entire file—tap any segment or legend chip to filter cues immediately.
- **SRT Version Compare:** Open any two `.srt` files side by side to inspect **Modified**, **Added**, **Removed**, and **Time-Shifted** cues with diff counts and quick filters.
- **Pacing & Silence-Gap Inspector:** Analyze speaking pace in **words/second** (`Slow` / `Ideal` / `Fast` heatmap), detect silence gaps with an adjustable threshold slider (`1.0s – 5.0s`), and highlight dash-prefixed dialogue lines (`- `).

### Export & Reporting
- **Clean `.SRT` Export:** Save edited or translated subtitles as a standard `.srt` file via `FilePicker.saveFile()`.
- **Executive PDF Report Export:** Generate a Huzentra-branded A4 PDF featuring a hero banner, 4 KPI cards (`Total Cues`, `Time Span`, `Word Count`, `Top Tone`), tone distribution bars, Key Highlights, and color-coded cue cards.

---

## 🎨 Brand Identity

| Token | Hex |
| --- | --- |
| Midnight Navy | `#0B1F4D` |
| Royal Blue | `#114DCE` |
| Horizon Blue | `#1E88FF` |
| Aqua Teal | `#18C6C8` |
| Bright Cyan | `#35D7E7` |
| Soft Ice | `#F5F8FC` |

- **Typography:** `Sora` (headings) & `Manrope` (body)

---

## 📁 Project Structure

```text
lib/
├── main.dart                         # App entry point & first-launch onboarding check
├── models/
│   └── subtitle_model.dart           # Subtitle cue data model
├── services/
│   ├── export_service.dart           # .SRT and executive A4 PDF report export
│   ├── file_parser_service.dart      # .SRT parsing and serialization
│   ├── history_service.dart          # Recent files tracking
│   ├── summarizer_service.dart       # Key highlights extraction
│   ├── tone_service.dart             # Multilingual tone detection
│   └── translation_service.dart      # Batch translation service
├── theme/
│   └── huzentra_theme.dart           # Huzentra brand colors & Material 3 theme
├── views/
│   ├── compare_srt_screen.dart       # SRT Version Compare (cue-by-cue diff)
│   ├── history_screen.dart           # Recent files screen
│   ├── home_screen.dart              # Main workspace screen
│   ├── onboarding_screen.dart        # First-launch 3-screen onboarding
│   └── pacing_inspector_screen.dart  # Pacing heatmap & silence-gap inspector
└── widgets/
    ├── subtitle_card.dart            # Cue card & inline edit dialog
    └── tone_arc_timeline.dart        # Interactive Tone-Arc Timeline strip
