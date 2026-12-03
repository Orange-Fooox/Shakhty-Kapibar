@echo off
chcp 65001 >nul
set "ROOT=%~dp0"
set "SOURCE=%USERPROFILE%\Downloads\image.webp"
if not exist "%SOURCE%" (
  echo Не найден файл %SOURCE%
  echo Скачай присланную обложку из чата в папку Downloads под именем image.webp.
  pause
  exit /b 1
)
taskkill /IM "Шахты капибар.exe" /F >nul 2>&1
timeout /t 1 /nobreak >nul
copy /Y "%SOURCE%" "%ROOT%build\title_cover.webp" >nul
copy /Y "%SOURCE%" "%ROOT%assets\ui\title_cover.webp" >nul
echo Обложка установлена.
start "" "%ROOT%build\Шахты капибар.exe"
