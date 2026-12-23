# Signing the release build

The release build reads its upload key from `android/key.properties`. That file is
listed in `.gitignore` and must never be committed, and the keystore it points at
(`.jks` / `.keystore` / `.p12`) must not be committed either.

`android/key.properties` looks like this (see `key.properties.example`):

```
storePassword=<store password>
keyPassword=<key password>
keyAlias=omran-upload
storeFile=upload-keystore.jks
```

`storeFile` is relative to `android/app/` (or absolute). The keystore that matches
this project lives at `android/app/upload-keystore.jks` and is **not** in git.

Build the Play bundle with:

```
flutter build appbundle --release --dart-define-from-file=<release env file>
```

The output is `build/app/outputs/bundle/release/app-release.aab`.

## This is an upload key, not the app signing key

Play App Signing is on for `com.omranco.customer`. Google holds the real app
signing key; the keystore in this repo is only the **upload key** that proves an
upload comes from us. That has two consequences:

- If the upload key is lost or leaked, it is recoverable: Play Console →
  App integrity → App signing → *Request upload key reset*, then generate a new
  keystore and upload the new certificate. The app on Play keeps its identity and
  installed users are unaffected.
- The upload key must still stay private. Anyone holding it can upload a bundle
  for this applicationId, so it is treated like a password: vault, not git, not
  chat.

## How the keystore was generated

```
keytool -genkeypair -v \
  -keystore android/app/upload-keystore.jks \
  -storetype PKCS12 \
  -alias omran-upload \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -dname "CN=Omran Furniture, O=Omran for Furniture and Manufacturing, L=Talkha, C=EG" \
  -storepass:file <password file>
```

PKCS12 uses one password for the store and the key, so `storePassword` and
`keyPassword` in `key.properties` are the same value.

## Where the passwords live

In the owner's Vault (entry name: **Omran upload keystore**), not in this repo and
not in chat. The keystore file itself has to be backed up by the owner: keep a copy
outside the project (password manager attachment, encrypted backup). Losing the
file is recoverable through the upload-key reset above; losing it and the Play
Console access is not.

## What the build does when the key is missing

A release task (`bundleRelease`, `assembleRelease`, …) fails immediately with a
clear message when `android/key.properties` is missing or incomplete, or when the
keystore it points at does not exist. It never falls back to the debug key: an AAB
signed with the debug key cannot be uploaded to Play, and silently producing one
is how a debug-signed build reaches a release step.

Debug and profile builds do not read `key.properties` and are unaffected.
