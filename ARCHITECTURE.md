# SongGuessor — System Architecture

## 1. Architecture Overview

SongGuessor uses a feature-based Clean Architecture.

```text
Flutter Mobile App
        │
        │ HTTPS
        ▼
     FastAPI
        │
 ┌──────┼─────────┐
 ▼      ▼         ▼
Postgres Redis  Music APIs
```
