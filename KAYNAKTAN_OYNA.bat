@echo off
chcp 65001 >nul
cd /d "%~dp0"
if exist godot_yolu.txt set /p GD=<godot_yolu.txt
if not defined GD set /p GD=Godot 4.4.1 .exe dosyasinin tam yolu: 
set GD=%GD:"=%
if not exist "%GD%" (echo Godot bulunamadi: %GD% & del godot_yolu.txt 2>nul & pause & exit /b 1)
>godot_yolu.txt echo %GD%
if not exist .godot\ice_aktarildi.txt (
  echo Ilk acilis: modeller ve dokular ice aktariliyor. Uzun surer, bu pencereyi kapatma.
  "%GD%" --headless --path . --import
  if not exist .godot mkdir .godot
  >.godot\ice_aktarildi.txt echo tamam
)
if "%~1"=="" (start "" "%GD%" --path .) else (start "" "%GD%" --path . res://scenes/main.tscn -- --chapter=%~1)
