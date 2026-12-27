# ThamesDesk access workflow

```mermaid
flowchart TD
    A["Open ThamesDesk on a phone or computer"] --> B{"Valid HTTPS login?"}
    B -->|No| C["Request credentials"]
    B -->|Yes| D["Connect to noVNC"]
    D --> E["Use Chromium on the VPS"]
    E --> F["Save bookmarks in the profile volume"]
    E --> G["Route web requests through London WireGuard"]
```
