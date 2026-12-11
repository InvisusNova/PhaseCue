# PhaseCue User Manual
**Your Offline Exam Companion — Track • Plan • Prepare • Get Alerted**

## 1. First Launch & Empty State
- PhaseCue starts completely empty with **zero preloaded exams** and **English** as the default language.
- You own 100% of your data locally on your device. No account, internet connection, or subscription is ever required.
- From the Home Dashboard empty state, tap **+ Add Your First Exam** to enter an exam, **Import Backup** to restore an existing backup file, or **Preview Demo Mode** to explore sample records safely in an isolated sandbox without modifying your real database.

## 2. Managing Examinations
- Tap the center **+** button (mobile) or **Add Examination** (desktop sidebar) to open the 4-step wizard:
  1. **Basic**: Name, Organization/Commission, Department, Category (including custom categories), Exam Type, Status (`Confirmed`, `Tentative`, `Date Awaited`, `Upcoming`, `Ongoing`, `Postponed`, `Completed`, `Cancelled`), Priority, Advertisement & Notification numbers, Description.
  2. **Dates**: Application Start Date, Application Last Date, Examination Date, Official vs Expected toggle, Reporting & Exam Times, Venue, City, Official Website. Editing an existing exam's date lets you record a **Date Change Reason & Notes** in the exam's permanent history log.
  3. **Stages**: Add from 14 built-in templates (`Official Notification`, `Application Start`, `Application Deadline`, `Correction Window`, `Admit Card Release`, `Preliminary Exam`, `Main Exam`, `Physical Test / PET / PST`, `Skill Test`, `Interview`, `Document Verification`, `Medical Exam`, `Final Merit List`, `Final Result`) or add unlimited **Custom Stages**.
  4. **Other**: Favorite toggle, Top 5 exclusion toggle, Personal Notes, and unlimited Custom Key-Value Fields.

## 3. Top 5 Upcoming Exams
- Displayed prominently on the Home Dashboard.
- Automatically sorts eligible exams in strict serial order (`01` to `05`) by nearest upcoming examination date.
- Completed, cancelled, archived, dateless (`Date Awaited` without date), and user-excluded exams are automatically excluded—PhaseCue never fabricates countdowns.
- Tap any row (`01`–`05`) to open that examination directly.

## 4. Multi-Stage Tracking
- Open any exam and switch to the **Stages** tab to view the vertical progress timeline.
- Each stage with a date displays its own independent countdown.
- Mark stages completed, reorder them up/down, edit venues/times/notes, or add new stages anytime.

## 5. Official Links, Google Drive & Offline Documents
- Open an exam's **Links & Docs** tab (or the **Documents** screen) to manage:
  - **Official Links & Resources**: Save Google Drive, Google Docs, Google Sheets, Google Forms, Dropbox, OneDrive, government portal (`.gov.in`/`.nic.in`), and direct PDF links.
  - Actions per link: **Open Resource** (opens in app browser or external browser respecting Google Drive sign-in & permissions), **Copy Link**, **Share Link**, and **Save File Locally**.
  - **Important Offline Note**: A Google Drive URL alone requires internet to open. Use **Save File Locally** (for publicly accessible direct files) or **Attach Local File / PDF** (after downloading from Drive/browser) so your Admit Card, Notification, or Syllabus PDF is saved inside PhaseCue for 100% offline reading.
  - **Built-in PDF Reader**: Tap any saved PDF to read offline with page navigation, jump-to-page, pinch/button zoom, persistent page bookmarks, and file info.

## 6. Calendar, Reminders, Planner & Analytics
- **Calendar**: Switch between Monthly, Weekly, Daily Agenda, and Upcoming views; filter by Exam and Event Type; add Custom Events.
- **Reminders**: Schedule offline local alerts (`30/15/7/3/1/0` days before or custom date/time), toggle reminders on/off, grant notification permissions, send a test alert, and inspect Notification History with live delivery status badges (`Scheduled`, `Delivered`, `In-App Tracked`, or `Not Scheduled`; Linux displays a notice that only instant alerts are supported by the OS plugin).
- **Notes & Planner**: Organize pinned/exam-linked Notes, Today's Study Plan with completion counter, and Revision/Goal tasks.
- **Results & Analytics**: Record your actual scores, section-wise marks, cut-offs, ranks, and qualification status—PhaseCue never invents scores. View Score vs Cut-off bars and Status breakdown charts.

## 7. Customizable & Native Home-Screen Widgets
- Open **Widget Management** to design widgets across 10 types (`Single Countdown`, `Top 5 Upcoming`, `Next Exam Countdown`, `Multi-Exam List`, `Calendar`, `Stage Progress`, `Application Deadline`, `Admit Card Countdown`, `Detailed Countdown`, `Exam Status Summary`).
- Customize Small/Medium/Large size, Dark/Light/Auto theme, Accent color, Countdown format, Layout style, and visible fields while inspecting the **Live Widget Preview**.
- On **Android** and **iOS**, long-press your home screen and add any PhaseCue widget; widgets support adaptive Dark/Light styling, recompute remaining days automatically after midnight, and deep-link directly to exams or sections when tapped. On **Windows / macOS / Linux**, use the in-app **Desktop Widget Board**; single-instance desktop runners also support opening `phasecue://` links directly in your active window.

## 8. One-Click English / Hindi Switching
- Tap **हि / EN** in the top bar or choose **English** / **हिन्दी (Hindi)** in **Settings**.
- The entire interface, statuses, calendar months/weekdays, notifications, and home-screen widgets switch immediately without restarting, and your preference persists across restarts.

## 9. Backup & Restore
- Export **All Data** or **Selected Exams** as:
  - **JSON** (structured data)
  - **ZIP** (structured data + all local offline attachments)
  - **CSV** (spreadsheet summary)
- Optionally enable **AES-256 Password Protection** for JSON and ZIP backups.
- Use **Restore Backup** to inspect an **Import Preview** with automatic **Duplicate Detection**, then choose **Merge** (skip duplicates) or **Replace Existing Data**.
