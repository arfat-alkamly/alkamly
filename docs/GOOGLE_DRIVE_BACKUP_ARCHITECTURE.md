# Google Drive Backup Architecture (Deferred — No Credentials Configured)

> **Status:** Architecture & documentation only. **No fake sync** is exposed in the app.  
> **Reason:** Google Cloud OAuth 2.0 client credentials and `google-services.json` are not configured for `com.alkamly.ledger`.

## Current Offline-First State
Alkamly stores all customer, transaction, reminder, and shop profile records locally in SQLite (`alkamly.db`). Users can currently:
- Create timestamped local backups inside app storage (`DatabaseBackup.createBackup()`).
- Export a backup `.db` file anywhere on Android or share it via the system share sheet (`share_plus` / `file_picker`).
- Import an external `.db` backup file with **pre-restore SQLite integrity verification** (`PRAGMA integrity_check` + required table checks) and **automatic rollback** so a bad/corrupted file never causes data loss.

## Planned Google Drive Integration Architecture (Future Phase)

### 1. Required External Credentials (Never Commit to Git)
- Google Cloud project with **Google Drive API** enabled.
- Android OAuth 2.0 Client ID registered with:
  - Package name: `com.alkamly.ledger` (and `com.alkamly.ledger.debug` for debug builds).
  - Release & debug SHA-1 signing certificate fingerprints.
- OAuth scope restricted to **App Data Folder only**:
  - `https://www.googleapis.com/auth/drive.appdata` (least privilege; app cannot see user's personal Drive files).

### 2. Dependencies to Add When Ready
- `google_sign_in`
- `googleapis` (Drive v3 API)

### 3. Safe Upload / Restore Flow
1. **Sign in explicitly** only when the user taps "Connect Google Drive" (never auto-sign-in or auto-sync on launch without opt-in).
2. **Upload (`uploadBackup`):**
   - Run `DatabaseBackup.createBackup()` and verify `PRAGMA integrity_check == 'ok'`.
   - Upload to `appDataFolder` as `alkamly_backup_<unix_ts>.db` with SHA-256 checksum in `appProperties`.
   - Record last successful upload timestamp in `SharedPreferences`.
   - On network/auth failure, retain local backup and show a clear retry error.
3. **Restore (`downloadAndRestoreBackup`):**
   - Download into a temporary file (never directly over `alkamly.db`).
   - Verify SHA-256 checksum and run `DatabaseBackup.verifyBackupIntegrity(tempFile)`.
   - Create a local safety backup of the current DB before swapping.
   - Atomically swap and re-open SQLite; roll back to safety backup if opening fails.
