# MotoScan AI — Flutter Setup Guide

## Quick Start (Run on Windows / Web / Android)

### Step 1 — One-time platform setup
After unzipping, open a terminal in the `moto_obd_app` folder and run:

```bash
# This generates the missing web, windows (and android) platform folders
flutter create . --platforms=web,windows,android
```

### Step 2 — Get packages
```bash
flutter pub get
```

### Step 3 — Run on your chosen platform
```bash
# Edge / Chrome browser
flutter run -d edge
flutter run -d chrome

# Windows desktop
flutter run -d windows

# Android (connect device or start emulator first)
flutter run -d android
```

---

## Project Structure

```
lib/
├── main.dart                  # Entry point
├── app.dart                   # App root + Provider setup
├── theme/
│   └── app_theme.dart         # Dark color scheme
├── models/
│   └── models.dart            # DTC, SensorReading, MaintenanceItem, etc.
├── providers/
│   └── app_state.dart         # State management + mock OBD data
├── screens/
│   ├── main_shell.dart        # Bottom nav scaffold
│   ├── dashboard_screen.dart  # Home: connection, bike profile, maintenance
│   ├── scan_results_screen.dart # DTCs with AI root cause + NLP repair steps
│   ├── live_data_screen.dart  # Real-time sensors + sparkline charts
│   └── settings_screen.dart   # BT config, motorcycle profile, app settings
└── widgets/
    ├── connection_banner.dart  # BT connection status bar
    ├── maintenance_card.dart   # GRU prediction maintenance item
    ├── section_header.dart     # Reusable section label
    └── status_badge.dart       # Stat counter badge
```

## Features Implemented

| Feature | Screen | Tech Label |
|---------|--------|-----------|
| OBD-II Bluetooth connect/disconnect | Dashboard | ELM327 simulation |
| Animated scan with progress steps | Scan Results | RF + GRU pipeline |
| DTC cards with expandable detail | Scan Results | Random Forest |
| Confidence score bar per DTC | Scan Results | RF Confidence |
| Severity badges (Critical/Moderate/Minor) | Scan Results | 3-class output |
| AI root cause analysis text | Scan Results | NLP output |
| Step-by-step repair guidance | Scan Results | NLP Repair Gen |
| Live sensor grid (6 sensors) | Live Data | Kalman Filtered |
| RPM + Temperature sparkline charts | Live Data | Time-series |
| GRU predictive maintenance list | Dashboard | GRU Network |
| Motorcycle profile editor | Settings | — |
| Offline mode toggle | Settings | SQLite / TFLite |
| Cloud sync toggle | Settings | Optional sync |
