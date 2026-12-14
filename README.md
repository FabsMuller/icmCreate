# icmCreate

A lightweight, cross-platform Free Pascal application that scaffolds structured working directories following the **Interpretable Context Methodology (ICM)**.

Available in two standalone source editions:
- **`icmCreateEN.pas`** — English interface and English generated workspace templates.
- **`icmCreatePt.pas`** — Portuguese interface and Portuguese generated workspace templates.

---

## Brief Review of ICM (Interpretable Context Methodology)

The **Interpretable Context Methodology (ICM)** is a structured approach to organizing files and instructions for AI-assisted workflows so that both humans and AI agents operate with clear boundaries, minimal context bloat, and predictable quality.

Instead of dumping all rules and documents into a single prompt, ICM organizes a workspace into **five explicit layers**:

| Layer | File / Folder | Purpose |
| :--- | :--- | :--- |
| **Layer 0** | `CLAUDE.md` | Global workspace identity, folder map, and universal rules. Always loaded first. |
| **Layer 1** | `CONTEXT.md` (root) | Task router mapping each goal or deliverable to its dedicated folder and required config files. |
| **Layer 2** | `<stage>/CONTEXT.md` | Operational contract for a single stage or deliverable (inputs, process, outputs, and review gate). |
| **Layer 3** | `_config/` & `references/` | Stable guidelines (`voice.md`, `terminology.md`, `audiences.md`, `quality_rules.md`, `conventions.md`) and stage-specific reference assets. Loaded **selectively**, never all at once. |
| **Layer 4** | `<stage>/output/` | Working artifacts and generated outputs that act as mandatory **human review gates** before advancing. |
| **Memory** | `_session-log/` | Persistent cross-session decision logs and next steps. |

Key principles baked into every generated workspace:
- **Selective context loading** — Load only the `_config/` files declared by the active stage contract.
- **Human-in-the-loop review gates** — Every `output/` file is designed to be inspected and edited by a human before moving forward.
- **Edit-at-the-source** — Recurring AI mistakes are fixed in `_config/` or stage `CONTEXT.md` files rather than patched repeatedly in outputs.

---

## How the Program Works

`icmCreate` is written in **Free Pascal / Object Pascal** with zero external runtime frameworks, compiling to a single native binary on both Linux and Windows.

### 1. Choose a Workspace Model
When launched interactively, the program lets you pick between two models:

1. **Simple Model (`icm-template`)** — *Based on Jake Van Clief's ICM repository*
   Creates a ready-to-use 3-stage sequential pipeline (`01_research`, `02_outline`, `03_production` in English; `01_pesquisa`, `02_roteiro`, `03_producao` in Portuguese) under `stages/`, complete with Layer 0–4 files and `_config/` guidelines.
2. **Full Model (7-Question Discovery Interview)** — *Based on [maggiecopeland0-prog/pmm_folder](https://github.com/maggiecopeland0-prog/pmm_folder)*
   Guides you through 7 structured discovery questions:
   1. Your role, responsibilities, and collaborators
   2. Recurring deliverables (comma-separated — automatically slugified into dedicated Layer 2 workspace folders)
   3. Target audiences and how tone shifts between them
   4. Team terminology rules (required and forbidden terms)
   5. What "good" looks like (quality standard)
   6. Recurring AI mistakes to avoid (injected into Critical Rules)
   7. Common Layer 4 source materials (PRDs, briefs, meeting notes, etc.)

   Using your answers (with sensible defaults for any blank fields), it generates a fully tailored workspace with custom routing tables, stage contracts, and `_config/` documents.

### 2. Native Cross-Platform Interface
- **Linux**: Automatically detects graphical sessions (`DISPLAY` / `WAYLAND_DISPLAY`) and uses native dialogs via `zenity` (GTK/GNOME/XFCE/Cinnamon) or `kdialog` (KDE Plasma), including a mouse-driven OS directory picker. If neither is available (e.g., over SSH or headless environments), it seamlessly falls back to an interactive terminal mode.
- **Windows**: Uses native Win32 API windows (`CreateWindowExW`) and the native Windows folder picker (`SHBrowseForFolderW`).
- **Direct CLI Mode**: Passing two arguments skips the GUI and immediately scaffolds a Simple Model workspace:
  ```bash
  ./icmCreateEN <project_name> <target_directory>
  ```

### 3. Safe, Non-Destructive Generation
The scaffolder checks whether each target file already exists before writing. Existing files are preserved and skipped, making it safe to run against an existing project directory.

---

## Generated Structure Examples

### Simple Model
```text
<project_name>/
├── CLAUDE.md
├── CONTEXT.md
├── .gitignore
├── _config/
│   ├── voice.md
│   ├── quality_rules.md
│   └── conventions.md
├── _session-log/
│   └── README.md
└── stages/
    ├── 01_research/
    │   ├── CONTEXT.md
    │   ├── references/README.md
    │   └── output/.gitkeep
    ├── 02_outline/
    │   ├── CONTEXT.md
    │   ├── references/README.md
    │   └── output/.gitkeep
    └── 03_production/
        ├── CONTEXT.md
        ├── references/README.md
        └── output/.gitkeep
```

### Full Model
```text
<project_name>/
├── CLAUDE.md
├── CONTEXT.md
├── .gitignore
├── _config/
│   ├── voice.md
│   ├── terminology.md
│   └── audiences.md
├── _session-log/
│   └── README.md
└── <deliverable-slug>/          # One folder per deliverable from Question 2
    ├── CONTEXT.md
    ├── references/README.md
    └── output/.gitkeep
```

---

## Building and Running

### Prebuilt Binaries & Installers
- **Windows 64-bit Installer**: Download and run [`dist/icmCreate-1.0.0-win64-setup.exe`](dist/icmCreate-1.0.0-win64-setup.exe) (NSIS bilingual English / Portuguese BR wizard; automatically installs the edition matching your selected language, with Start Menu/Desktop shortcuts, app icon, and Add/Remove Programs uninstaller).
- **Linux Debian/Ubuntu Package (`.deb`, amd64)**:
  ```bash
  sudo apt install ./dist/icmcreate_1.0.0_amd64.deb
  ```
  Installs `icmcreate` (locale-aware launcher), `icmCreateEN`, `icmCreatePt`, application menu entry (`.desktop`), and icons.
- **Linux Universal Archive (`.tar.gz`, x86-64)**:
  ```bash
  tar -xzf dist/icmCreate-1.0.0-linux-x86_64.tar.gz
  cd icmCreate-1.0.0-linux-x86_64
  ./install.sh          # User-local (~/.local) or run with sudo for /usr/local
  ```
- **Standalone Binaries**: Prebuilt 64-bit binaries for Linux (`bin/icmCreateEN`, `bin/icmCreatePt`) and Windows (`bin/icmCreateEN.exe`, `bin/icmCreatePt.exe`) are included in the `bin/` folder. They were compiled using [Free Pascal 3.2.4](https://www.freepascal.org/) and [Lazarus 4.8](https://www.lazarus-ide.org/).

To rebuild the installers on Linux:
```bash
./packaging/windows/build-installer.sh   # Windows NSIS setup (requires nsis)
./packaging/linux/build-packages.sh      # Linux .deb and .tar.gz (requires dpkg-deb)
```

### Prerequisites
- [Free Pascal Compiler (FPC)](https://www.freepascal.org/) (and optionally [Lazarus IDE](https://www.lazarus-ide.org/))
- On Linux (optional, for native GUI dialogs): `zenity` or `kdialog`

### Compile

**English version:**
```bash
fpc icmCreateEN.pas
```

**Portuguese version:**
```bash
fpc icmCreatePt.pas
```

### Run

**Interactive GUI (or terminal fallback on headless Linux):**
```bash
./icmCreateEN
# or on Windows:
icmCreateEN.exe
```

**Direct CLI mode (Simple Model):**
```bash
./icmCreateEN my_workspace /path/to/parent/dir
```

---

## Credits & References

- **Option 1 (Simple Model)**: Based on **Jake Van Clief's** Interpretable Context Methodology (ICM) repository.
- **Option 2 (Full Model)**: Adapted from [maggiecopeland0-prog/pmm_folder](https://github.com/maggiecopeland0-prog/pmm_folder).
