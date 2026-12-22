# Part 2 setup

## 1. Packages
flutter pub add file_picker record audioplayers open_filex scrollable_positioned_list
flutter pub get

## 2. Android  (android/app/src/main/AndroidManifest.xml, inside <manifest>)
<uses-permission android:name="android.permission.RECORD_AUDIO"/>
<uses-permission android:name="android.permission.CAMERA"/>
- minSdk must be 23 or higher (android/app/build.gradle).

## 3. iOS  (ios/Runner/Info.plist)
NSMicrophoneUsageDescription   -> Record voice messages
NSCameraUsageDescription       -> Take photos and videos
NSPhotoLibraryUsageDescription -> Share photos and videos

## 4. Run
flutter clean && flutter pub get && flutter run
