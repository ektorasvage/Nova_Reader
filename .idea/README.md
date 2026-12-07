# Standalone Web Novel Reader

A cross-platform, fully standalone Flutter application for browsing, downloading, and reading web novels offline. Built with a local SQLite database, native on-device scraping with Cloudflare fallback, and independent UI/reader theming—no external backend server required.

---

## Features

### Offline Library & Reading
* **Local SQLite Storage:** Stores all downloaded novels, chapters (with cascade delete), and catalog entries locally on-device.
* **Reading Progress & Bookmarks:** Automatically tracks your last read chapter and displays completion progress bars in the library.
* **Table of Contents (TOC):** Jump directly to any downloaded chapter.
* **Library Management:** Instant offline search, swipe-to-delete with confirmation, and sorting by alphabetical order, total chapters, or chapters read.

### Standalone Catalog & Search
* **Instant Offline Catalog:** Browse and search thousands of novels with zero latency using the local `offline_catalog` SQLite table.
* **Bundled & Importable Data:** Automatically seeds the catalog on first launch from `assets/master_catalog.json`, with a built-in local JSON file importer to update your catalog anytime.
* **Live Online Search Fallback:** If a novel isn't in your offline catalog, trigger an on-device live search on NovelFull. Found novels are automatically cached into your offline catalog for future use.

### On-Device Download Engine
* **Native Scraping:** Fetches chapters directly on-device using `http` and `html` parsing, with a headless WebView fallback (`flutter_inappwebview`) to handle Cloudflare challenges.
* **Smart Resume & Cancel:** Saves the next chapter URL in `SharedPreferences` so interrupted or paused downloads resume from the exact chapter you left off.
* **Clean Formatting:** Automatically resolves novel index pages to Chapter 1 and strips hex watermark strings from chapter text.

### Customization & Notifications
* **Independent Theming:** Separate theme controls for the global app UI and the reading view, persisted via `SharedPreferences`.
* **Reader Controls:** Dynamic font size adjustments for comfortable long-form reading.
* **Local Notifications:** Push alerts via `flutter_local_notifications` when downloads finish.

---

## Tech Stack

* **Framework:** Flutter (Dart)
* **Database:** `sqflite` (SQLite v3)
* **Preferences:** `shared_preferences`
* **Scraping & Parsing:** `http`, `html`, `flutter_inappwebview`
* **File Import:** `file_picker`
* **Notifications:** `flutter_local_notifications`

---

## Project Structure

```text
├── assets/
│   └── master_catalog.json       # Optional bundled catalog for first-launch seeding
├── lib/
│   ├── main.dart                 # App entry point, UI screens, themes, and DownloadDialog
│   ├── database_helper.dart      # SQLite schema (novels, chapters, offline_catalog)
│   ├── scraper_service.dart      # On-device chapter scraper & live search fallback
│   └── notification_service.dart # Local notification setup and triggers
└── pubspec.yaml                  # Dependencies and asset declarations
