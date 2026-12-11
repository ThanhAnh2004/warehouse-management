<#
.SYNOPSIS
  Tự động tạo và khôi phục toàn bộ 3 database PostgreSQL (warehouse_inventory, warehouse_order, warehouse_supplier) cho WMS Pro.
.EXAMPLE
  .\restore-all.ps1 -PgUser postgres -PgPassword "your_password"
#>
param(
  [string]$PgHost = "localhost",
  [int]$PgPort = 5432,
  [string]$PgUser = "postgres",
  [string]$PgPassword = ""
)

$ErrorActionPreference = "Stop"

# Tìm psql.exe tự động (PATH hoặc Program Files\PostgreSQL\18..14)
$psql = (Get-Command psql -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Source -First 1)
if (-not $psql) {
  foreach ($ver in @(18, 17, 16, 15, 14)) {
    $candidate = "C:\Program Files\PostgreSQL\$ver\bin\psql.exe"
    if (Test-Path $candidate) { $psql = $candidate; break }
  }
}
if (-not $psql) {
  Write-Error "Không tìm thấy psql.exe! Vui lòng cài PostgreSQL hoặc thêm thư mục bin vào PATH."
  exit 1
}

if (-not $PgPassword) {
  $sec = Read-Host "Nhập mật khẩu PostgreSQL cho user '$PgUser'" -AsSecureString
  $bstr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
  $PgPassword = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr)
}

$env:PGPASSWORD = $PgPassword
$dumpDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$databases = @("warehouse_inventory", "warehouse_order", "warehouse_supplier")

Write-Host "Sử dụng psql: $psql" -ForegroundColor Cyan

foreach ($db in $databases) {
  $exists = & $psql -h $PgHost -p $PgPort -U $PgUser -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname='$db'"
  if ($exists -ne "1") {
    Write-Host "[1/2] Đang tạo database $db..." -ForegroundColor Yellow
    & $psql -h $PgHost -p $PgPort -U $PgUser -d postgres -c "CREATE DATABASE $db WITH ENCODING 'UTF8';"
  } else {
    Write-Host "[1/2] Database $db đã tồn tại — sẽ ghi đè dữ liệu sạch từ file dump." -ForegroundColor DarkGray
  }

  $sqlFile = Join-Path $dumpDir "$db.sql"
  if (-not (Test-Path $sqlFile)) {
    Write-Error "Không tìm thấy file: $sqlFile"
    exit 1
  }

  Write-Host "[2/2] Đang import $db.sql..." -ForegroundColor Green
  & $psql -h $PgHost -p $PgPort -U $PgUser -d $db -v ON_ERROR_STOP=1 -f $sqlFile | Out-Null
  if ($LASTEXITCODE -ne 0) {
    Write-Error "Import thất bại cho database $db!"
    exit 1
  }
  Write-Host "  ✓ Hoàn tất import $db!" -ForegroundColor Green
}

Write-Host "`nTất cả 3 database đã sẵn sàng! Hãy kiểm tra lại mật khẩu trong file .env.docker rồi chạy: docker compose up -d" -ForegroundColor Cyan
