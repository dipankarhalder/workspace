# Workspace

A native macOS project management and workflow diagramming app built with **SwiftUI**, **SwiftData**, and **AppKit**.

## Features

### Authentication & Team Management
- **First-Time Super Admin Setup**: When no users exist, the app prompts to create the initial `super_admin` account.
- **Role-Based Internal Accounts**: Supports `Super Admin`, `Manager`, and `Member` roles with salted password hashing (`PasswordHasher`).
- **Team Management Sheet**: Super Admins can add and remove internal team members directly from the Projects or Project Hub screens.

### Projects & Hub
- **Projects Home**: Adaptive project card grid with color themes (`Blue`, `Indigo`, `Teal`, `Orange`, `Purple`), task completion counts, and inline Edit/Delete actions.
- **Project Workspace Hub**: Central project view linking to:
  - **Progress Report** (Kanban board)
  - **Flow Diagram** (visual workflow editor)
  - **Team & Access**
  - **Project Settings**

### Kanban Progress Report Board
- **Customizable Columns**: Default seeded columns (`TO DO`, `IN PROGRESS`, `IN REVIEW`, `DONE`), plus creating, renaming, deleting, and drag-and-drop column reordering (with undo confirmation).
- **Task Management**: Drag-and-drop cards across columns, priority levels (`Low`, `Medium`, `High`, `Urgent`), optional due dates, yellow flag highlights, and a right-side **Task Details** drawer.
- **Rich Text Descriptions**: Full RTFD/RTF formatting toolbar (text styles, fonts, font size, bold/italic/underline, text & highlight colors, links, images, alignment, line spacing, lists, indentation, and clear formatting).

### Visual Flow Diagram Editor
- **Multiple Diagrams per Project**: Create, switch, rename, and delete named flow diagrams per project (with a starter `"Main Flow"` seeded on first open).
- **7 Flow Element Types**:
  - Card nodes: `Start`, `Action`, `Decision`, `Input / Data`, `Subprocess`
  - Capsule terminal/status nodes: `End`, `Indicator`
- **Interactive Dotted Canvas**:
  - Pan, zoom (`40%`–`200%` with native vector text/icon scaling), and freely drag nodes.
  - Drag-and-drop connector ports on all four edges of every node, plus `+` quick-add dropdown ports to create and connect new nodes in one step.
  - **Connector Options**: `Solid Line` or `Dashed Line`; `Single Arrow (→)`, `Both Sides (↔)`, or `No Arrow (—)`; `Auto` semantic coloring (green for valid/success/indicator paths, red for error/else/end paths) or manual colors (`Gray`, `Green`, `Red`, `Amber`, `Blue`, `Purple`).
  - **Inline & Inspector Editing**: Click any connector label to edit inline, or use the right-side **Node Properties** / **Connection** inspector (with rich-text node descriptions and top-right comment indicator badges).
- **Dockable Node Toolbox & Modes**:
  - Floating node toolbox can sit on the **left** (draggable anywhere on the canvas, with collapsible labels `chevron.left.2` / `chevron.right.2`) or dock at the **bottom** beside the navigation bar (icon-only with black hover tooltips), and can be toggled on/off.
  - **`Builder` | `Preview`** toggle: Build and edit diagrams in `Builder`, or step through connected branches interactively in `Preview`.

## Tech Stack
- **UI**: SwiftUI + AppKit (`NSTextView` for rich text editing/display)
- **Persistence**: SwiftData (`AppUser`, `Project`, `BoardColumn`, `TodoItem`, `FlowDiagram`, `FlowNode`, `FlowEdge`)
- **Platform**: macOS (`MACOSX_DEPLOYMENT_TARGET = 27.2`, Swift 5)

## Project Structure
```text
workspace/
├── workspaceApp.swift              # App entry point & SwiftData ModelContainer
├── ContentView.swift               # Auth & project screen routing (Hub, Board, Flow Diagram)
├── Assets.xcassets/                # AppIcon & AppLogo assets
├── Components/
│   ├── AppControlStyles.swift      # Unified 36pt inputs, AppSelectMenu, DateBox, & button styles
│   ├── AppLogoView.swift           # Shared app logo view
│   └── RichText*.swift             # NSTextView rich text controller, toolbar, editor, and viewer
├── Models/
│   ├── AppUser.swift               # User accounts & UserRole
│   ├── PasswordHasher.swift        # Salted password hashing
│   ├── Project.swift               # Project model & ProjectTheme
│   ├── BoardColumn.swift           # Kanban column model
│   ├── TodoItem.swift              # Task model & RichTextDataCodec
│   ├── TaskEnums.swift             # TaskPriority
│   ├── SampleBoardSeeder.swift     # Default Kanban columns seeder
│   └── FlowDiagramModels.swift     # FlowDiagram, FlowNode, FlowEdge & FlowDiagramSeeder
└── Views/
    ├── Auth/                       # AuthView, TeamManagementSheet
    ├── Projects/                   # ProjectsHomeView, ProjectEditorSheet, ProjectDetailHubView
    ├── FlowDiagram/                # FlowDiagramView, FlowNodeCardView, FlowEdgeLayer, FlowDiagramInspector
    ├── ProjectBoardView.swift      # Kanban board view
    ├── BoardHeaderView.swift       # Board top bar & progress indicator
    ├── KanbanColumnView.swift      # Column & drop target view
    ├── KanbanCardView.swift        # Task card view
    ├── TaskEditorSheet.swift       # Create/edit task sheet
    ├── TaskDetailDrawerView.swift  # Slide-over task details drawer
    └── ColumnEditorSheet.swift     # Create/rename column sheet
```

## Getting Started

1. Open `workspace.xcodeproj` in Xcode.
2. Select the `workspace` scheme and **My Mac** destination.
3. Build and run (`Cmd + R`), or build from the command line:
   ```sh
   xcodebuild -project workspace.xcodeproj -scheme workspace -configuration Debug build
   ```
4. On first launch, create the initial **Super Admin** account to unlock the workspace.
