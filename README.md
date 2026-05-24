# Items Scanner

A Flutter inventory management app built for small shop owners. Scan barcodes to add items, track stock, manage a cart, and back everything up to Google Drive, all from your phone.

Built with Flutter · AI-assisted development using Antigravity and Gemini

---

## The Problem

Managing a small shop inventory manually is slow and error-prone. Writing down item names, prices, and stock counts by hand, or tracking everything across scattered notes, leaves too much room for mistakes. Items Scanner was built to solve that directly.

## The Solution

Items Scanner turns your phone camera into an inventory terminal. Scan a barcode and the item is logged. Scan it again at checkout and it is added to the cart. Everything is stored locally on-device, with Google Drive backup so data is never lost.

---

## Features

### Barcode Scanning
- Scan any product barcode using the device camera
- Instantly add scanned items to inventory or cart
- Fast and lightweight, designed for real shop use

### Inventory Management
- Add items with name, price, and stock quantity via barcode scan
- Search inventory quickly by name or barcode
- Edit or remove items at any time

### Cart and Checkout
- Scan items directly into a cart for point-of-sale use
- View cart totals in real time
- Clear cart after checkout

### Export
- Export inventory data for use in spreadsheets or external records

### Google Drive Backup
- Back up your full inventory to Google Drive
- Restore data on any device

### Local Storage
- All data stored locally on-device, works fully offline
- No server required, no subscription, no internet needed for core features

---

## Tech Stack

| Layer | Technology |
|---|---|
| Framework | Flutter (Dart) |
| Storage | Local on-device storage |
| Backup | Google Drive API |
| Barcode Scanning | Flutter barcode scanning package |
| AI Development Tools | Antigravity IDE, Gemini AI Agent |

---

## AI-Assisted Development

This app was built using an AI-assisted prototyping workflow. Antigravity and Gemini were used as active development partners throughout, accelerating feature implementation, debugging, and iteration speed.

---

## Getting Started

```bash
# Clone the repo
git clone https://github.com/noureddinacc/items_scanner.git

# Install dependencies
flutter pub get

# Run the app
flutter run
```

Requires Flutter SDK. Android device or emulator recommended.

---

## Author

Noureddine Al-Issa · [github.com/noureddinacc](https://github.com/noureddinacc)
