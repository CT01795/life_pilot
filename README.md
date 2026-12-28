# Life Pilot

Life Pilot 是一個個人生活規劃工具，協助使用者管理行程、探索活動與景點，並掌握日常支出與集點紀錄。

## 核心功能

- 今日行程與提醒
- 活動與景點推薦
- 個人記帳與支出摘要
- 集點與回憶紀錄
- 多語系介面：繁體中文、英文、日文、韓文

## 開發環境

- Flutter / Dart
- Supabase（帳號與資料）
- FastAPI / Python（資料服務）

## 開始開發

### Mac 拉回程式後更新裝置

在專案根目錄執行。請使用 CI 指定的 Flutter 版本，並把 Flutter 與 CocoaPods 加到 Mac 的 PATH。

```bash
git pull --ff-only
bash tool/install_native.sh ios release 00008030-000D701821C3C02E
bash tool/install_native.sh ios debug 00008030-000D701821C3C02E
bash tool/install_native.sh macos release
bash tool/install_native.sh android debug HA27GPB3
bash tool/install_native.sh android release HA27GPB3
```

- iPhone 和 iPad 都使用 `ios`。用 `flutter devices` 查裝置 ID。Release 透過 Apple 的裝置工具更新安裝，Debug 透過 Flutter 啟動。無線安裝時請保持裝置解鎖、已配對且已開啟開發者模式。
- Apple 憑證與私鑰留在 Mac 鑰匙圈。iOS 沿用專案的開發團隊與 Bundle ID。若有多張開發憑證，macOS 可用 `LIFE_PILOT_APPLE_IDENTITY` 指定 `security find-identity -v -p codesigning` 列出的憑證雜湊。macOS Release 請先關閉桌面版，工具會重新簽署內嵌框架和主程式，再更新 `/Applications/life_pilot.app` 並保留舊程式作為備份。
- Android 指令預設把 Debug 裝成獨立的 `com.minavi.life_pilot.debug`，可和 Release 共存，兩者各有自己的資料。若要更新以前用這台 Mac 安裝的 Debug（`com.minavi.life_pilot`），在指令前加 `LIFE_PILOT_ANDROID_LEGACY_DEBUG=1`，並保留原來的 `~/.android/debug.keystore`。Windows 與 Mac 各自產生的 Debug 金鑰通常不同。請用固定的建置電腦，或以安全方式備份及移轉原 Debug 金鑰。
- Android Release 需要原本簽署 APK 的金鑰。按 `android/upload-key.properties.example` 建立本機 `android/key.properties`，填入原金鑰位置與密碼。若原本是 Google Play 安裝的版本，請透過同一個 Play 發布管道更新。工具在覆蓋已安裝 APK 前會先比對憑證。
- Git 同步專案設定、安裝工具與套件鎖檔。Apple 私鑰、Android 金鑰及 `android/key.properties` 請另外備份，避免換電腦後無法覆蓋既有安裝。

```bash
flutter pub get
flutter run
```

Python 服務位於 `python_ai_service/`。請以環境變數設定資料庫連線，勿將密碼或 API 金鑰提交至版本控制。
