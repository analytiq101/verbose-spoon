# FilterScout release signing

The Android release build supports a persistent signing key through GitHub Actions repository secrets. A persistent key is required for future APKs to update an already-installed release without uninstalling the app.

## Create a private keystore on Windows

Run this in Windows CMD from a private folder (not inside the Git repository):

```cmd
keytool -genkeypair -v -keystore filterscout-release.jks -alias filterscout -keyalg RSA -keysize 4096 -validity 10000
```

Keep the keystore password and key password private. Back up the `.jks` file in at least two secure offline locations. If it is lost, you cannot sign compatible updates with that key.

Create a Base64 copy (PowerShell is invoked from CMD only for this encoding step):

```cmd
powershell -NoProfile -Command "[Convert]::ToBase64String([IO.File]::ReadAllBytes('filterscout-release.jks')) | Set-Content -NoNewline 'filterscout-release.b64'"
```

Open the resulting `filterscout-release.b64` file and copy its full one-line content.

## Add GitHub Actions secrets

In the repository, open **Settings → Secrets and variables → Actions** and add these repository secrets:

- `RELEASE_KEYSTORE_BASE64` — the complete Base64 content.
- `RELEASE_STORE_PASSWORD` — keystore password.
- `RELEASE_KEY_ALIAS` — `filterscout`.
- `RELEASE_KEY_PASSWORD` — key password.

The workflow decodes the keystore only into the temporary GitHub Actions runner, sets restrictive file permissions, and verifies the APK signature. The keystore and passwords are not added to the repository or APK artifact.

If these secrets are absent, the workflow deliberately continues with Android's debug signing key and labels the artifact `debug-test`. Do not distribute that artifact as a trusted public release.

## Important migration warning

The currently tested Build #12 was built before persistent release signing was configured and uses the CI runner's debug signing identity. A future APK signed with a new persistent release key will not install as an in-place update over that build. Android will reject the signature mismatch. Uninstalling the old app first removes its private local database and settings.

Therefore, do not switch signing identities on the installed app until you have exported or otherwise safely preserved any data you need. Keep the existing working APK installed if you do not need a new build yet.

Never commit `filterscout-release.jks`, `filterscout-release.b64`, passwords, or signing secrets to Git.
