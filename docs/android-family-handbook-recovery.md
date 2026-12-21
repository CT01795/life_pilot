# Mina 手冊：Android 備用裝置復原上線檢查

Android 11 以上、已設定螢幕鎖且可使用硬體保護金鑰的手機才支援。這個入口預設關閉；不需重新部署 GitHub Pages 或 Edge Function。

1. 先在測試用 Supabase 專案依序套用 `20261221000100_family_handbook_recovery_review.sql` 和 `20261221000200_family_handbook_backup_gate.sql`，先確認其他待部署的遷移。不要將復原資料表開放給前端直接讀寫。
2. 建立 Android 測試版：`flutter build apk --debug --dart-define=FAMILY_ANDROID_RECOVERY=true`。若專案另外設定服務位址，使用測試環境的設定。只在無正式資料的測試手機安裝；第一次配對不可先移除正式 App，解除安裝會移除本機資料及手機金鑰。
3. 用同一帳號，在備用手機的「可信任裝置復原」取得配對資訊。原手機解鎖新手冊（或複製出的新手冊），貼上資訊並逐字核對裝置識別。加密傳輸檔會寫入「下載」，請用不經雲端的方式傳到備用手機，匯入後清理兩邊下載區的傳輸檔。
4. 測試本機、雲端及複製手冊各一次。確認未核准不放行、其他設備不能匯入、取消裝置驗證不會寫入、另一位管理員不能代為解密、僅有一位管理員時可自審並留下紀錄。分別測試裝置 PIN 與支援的強生物辨識。確認舊副本不覆寫較新的手冊、取消或清理斷線後只重試清理。
5. 真機通過後才將兩個遷移套到正式 Supabase，再以 `flutter build appbundle --release --dart-define=FAMILY_ANDROID_RECOVERY=true` 建置已簽章版本，先發到內部測試。部署不會自動為既有手冊登記復原，也不會復原未事先配對的舊資料。

備份是手動更新的快照，不是同步。雲端資料存在不同版本時禁止復原覆寫，需使用對應版本的備份。本機資料若已遺失，只能復原到加密副本建立的時間。管理員核准需連線；本機手冊日常離線填寫不受影響。

## 隔離的 Supabase 雙機測試

`tool/android_family_recovery_supabase_probe.dart` 使用正式程式的復原 Controller 與 Supabase RPC，但只在獨立的測試 App 內建立合成的本機手冊，完全不查詢或改寫雲端手冊內容。在 PowerShell 設定 `$env:LIFE_PILOT_ANDROID_RECOVERY_PROBE = '1'`，以 `flutter build apk --debug --target=tool/android_family_recovery_supabase_probe.dart --dart-define=FAMILY_PROBE_SUPABASE_URL=<測試專案網址> --dart-define=FAMILY_PROBE_PUBLISHABLE_KEY=<測試 publishable key>` 建置。安裝前確認套件 ID 是 `com.minavi.life_pilot.recoveryprobe`。登入密碼及裝置 PIN 僅由使用者在手機輸入。

備用手機產生 `e2e-public.b64`；以 USB 把內容複製至來源手機測試 App 的 `e2e-recipient.b64`，再將來源產生的 `e2e-outgoing.b64` 複製為備用手機的 `e2e-incoming.b64`。檔案均位於測試 App 私有的 `files` 目錄。備用手機先送出申請並確認未核准不放行，再用來源手機核准；核准後在備用手機完成系統驗證，確認舊密碼失效、新密碼能讀回合成紀錄，且加密副本已清理。若測試帳號不是唯一管理員，核准者需為既有的另一位管理員。

先在測試專案通過。若另行獲准在正式專案跑一筆，使用獨立測試 App、正式專案的 URL 及顯式的 `FAMILY_PROBE_PRODUCTION=true`；正式專案會留下合成測試的核准紀錄。不要套用 SQL 測試夾具、修改正式管理員角色或清除核准稽核紀錄。
