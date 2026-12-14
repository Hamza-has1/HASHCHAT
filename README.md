# HashChat — Worldwide Real-Time Messaging (Atelier Edition)

HashChat is a cross-platform Flutter messaging app (Web + Android) backed by **Firebase Authentication**, **Cloud Firestore**, **Firebase Storage**, **WebRTC P2P Audio/Video Calling**, and **Firebase Hosting**.

- **Live Web App:** https://hashchat-app-live.web.app
- **Firebase Project:** `hashchat-app-live` (`HashChat`, Region: `asia-south1`)

## Key Features
- Unique `@handle` + password authentication (Firebase Auth + globally unique handle reservation)
- Real-time 1-to-1 messaging with Delivered & Blue Read Ticks, Typing Indicators, and Live Presence
- Interactive Polls, Location & Live Location, Document Sharing, Contact Cards, Round Video Notes, Voice Notes, Emoji/Stickers, View-Once Media, Rich Link Previews
- Multi-Select, Message Forwarding, Scheduled & Silent Messages, Draft Auto-Save, Live In-Chat Auto-Translation, AI Chat Summary & Tone Rewriter
- WebRTC Audio & Video Calls with Firestore real-time signaling, Screen Share & PiP controls
- 24-Hour Disappearing Status Stories, Communities, Groups, Public Channels & Event Broadcasts
- Borderless Minimalist Luxury UI (Velvet Obsidian Night Mode & Alabaster Silk Day Mode)

## Run Locally
```powershell
flutter pub get
flutter run -d chrome
```
