# backup-report

SQLite reporting for the backup & file-rotation service.

- `schema.sql` - tables and seed data
- `views.sql` - reusable views
- `report.sql` - the three reports consumed by the ops dashboard

Build and run:

```sh
sqlite3 backups.db < schema.sql
sqlite3 backups.db < views.sql
sqlite3 -list -noheader backups.db < report.sql
```
