# Signing the release build

The release build reads its upload key from `android/key.properties`. That file is
listed in `.gitignore` and must never be committed, and the keystore it points at
(`.jks` / `.keystore` / `.p12`) must not be committed either.

`android/key.properties` looks like this:

```
storePassword=<store password>
keyPassword=<key password>
keyAlias=<key alias>
storeFile=<path to the .jks, relative to android/app/ or absolute>
```

Build the Play bundle with:

```
flutter build appbundle --release
```

The output is `build/app/outputs/bundle/release/app-release.aab`. When
`key.properties` is missing the build still runs, signs with the debug key and
prints a warning: that artifact cannot be uploaded to Play.
