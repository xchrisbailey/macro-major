# SQLite via GRDB, not SwiftData

All data lives in SQLite through GRDB: read-only food databases (bundled generic foods, the branded asset pack) and a separate user database. We need FTS5 prefix search over hundreds of thousands of rows, read-only databases built at build time and swapped on refresh, and cross-database queries, none of which SwiftData offers. The user database uses UUID keys so iCloud sync can be added later (CKSyncEngine, or Point-Free's SQLiteData on top of GRDB) without migrating identifiers.
