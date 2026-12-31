# Life Pilot 後端開發

## 需求

- Python 3.11
- 資料庫連線字串 `DB_URL`

Python 3.13 目前無法搭配本專案指定的 `numpy < 2.0` 安裝完整相依套件，請使用 Python 3.11，以符合 CI 環境。

## 建立本機環境（Windows PowerShell）

在 `python_ai_service` 資料夾中執行：

```powershell
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
```

若電腦沒有 `py` 指令，請在 VS Code 選擇 `.venv\Scripts\python.exe` 作為 Python 解譯器。

## 設定環境變數

請在本機設定 `DB_URL`，不要把實際連線字串提交到 Git：

```powershell
$env:DB_URL = "postgresql://USER:PASSWORD@HOST:5432/DATABASE"
```

## Mac 股票發布設定

App 的股票訓練請求使用 Mac 的 `/stock/...`，發布請求使用同一台 Mac
的 `/published/stock/...`，不再呼叫 Render。

新版股票服務需搭配 Supabase 遷移 `20270115000100`。兩個股票路徑都會使用
原登入帳號向 Supabase 確認股票權限；查不到權限時不會改用管理員身分放行。
正式啟用前須更新所有仍可連線的舊股票服務，避免它們沿用舊的管理員規則。

在 `python_ai_service/.env` 設定兩個獨立連線：

```dotenv
DB_URL=postgresql://LOCAL_USER:LOCAL_PASSWORD@localhost:5432/TRAINING_DATABASE
PUBLISHED_DB_URL=postgresql://CLOUD_USER:CLOUD_PASSWORD@CLOUD_HOST:5432/CLOUD_DATABASE
```

`PUBLISHED_DB_URL` 使用原本 Render 的雲端資料庫連線；不可與訓練連線相同。
缺少發布設定時回傳 HTTP 503，不會改用訓練資料庫。修改設定後重啟後端。
發布入口只開放七種股票操作，沿用 Supabase 登入及管理員權限驗證。
App 讀取股票畫面的 Supabase 查詢不變；跨裝置使用時 Mac 後端須保持運作，
裝置也須能連到 `lib/utils/const.dart` 設定的 Mac 位址。

## 啟動 API

```powershell
uvicorn app:app --reload
```

啟動後可開啟 `http://127.0.0.1:8000/health` 確認服務狀態。

## 執行測試

```powershell
python -m unittest discover -s tests
```

健康檢查測試會使用記憶體資料庫，不會連線到正式資料庫。
