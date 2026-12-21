@echo off
setlocal
rem =====================================================================
rem  SpeciesNet でカメラの写真をまとめて判定するバッチファイル
rem
rem  フォルダの形（例）:
rem    INPUTDIR
rem      ├ 2025調査1回目        ← 1段目のフォルダ（調査回・地域など）
rem      │   ├ CN01             ← 2段目のフォルダ（カメラごと）
rem      │   │   ├ IMG0001.JPG
rem      │   │   └ ...
rem      │   └ CN02
rem      └ 2025調査2回目
rem
rem  結果は SAVEDIR\1段目のフォルダ名\カメラ名_Sp2.json に保存されます。
rem  使い方は「マニュアル.pdf」を見てください。
rem =====================================================================

rem ===== 設定（ここだけ書き換えてください） =============================

rem 写真が入っているフォルダ（1段目のフォルダが並んでいる場所）
set "INPUTDIR=D:\camera\images"

rem 結果を保存するフォルダ（なければ自動で作ります）
set "SAVEDIR=D:\camera\results"

rem 撮影した国（3文字の国コード。日本は JPN）
set "COUNTRY=JPN"

rem 結果ファイル名の末尾（集計用Rスクリプトの json_suffix と合わせる）
set "SUFFIX=_Sp2"

rem 処理するフォルダの絞り込み（* はすべて。例: CN* は CN で始まるものだけ）
set "PATTERN1=*"
set "PATTERN2=*"

rem SpeciesNet を入れた Miniforge（または Miniconda）の環境名（使わない場合は空欄にする）
set "CONDA_ENV=speciesnet"

rem 職場のネットワークでプロキシを使う場合のみ記入（例: http://proxy.example.go.jp:8080）
rem 初回にAIのデータをダウンロードするときに使います。分からなければ情報システム担当に確認してください。
set "PROXY="

rem =====================================================================


rem ---- 準備 -----------------------------------------------------------
if not "%PROXY%"=="" (
  set "HTTP_PROXY=%PROXY%"
  set "HTTPS_PROXY=%PROXY%"
)
rem conda の環境に切り替える（英語のメッセージは表示しない）
set "ENV_OK=0"
if "%CONDA_ENV%"=="" goto :ENV_DONE
call conda activate %CONDA_ENV% >nul 2>&1
if /i "%CONDA_DEFAULT_ENV%"=="%CONDA_ENV%" set "ENV_OK=1"
for %%b in ("%USERPROFILE%\miniforge3" "%LOCALAPPDATA%\miniforge3" "%ProgramData%\miniforge3" "%USERPROFILE%\miniconda3" "%LOCALAPPDATA%\miniconda3" "%ProgramData%\miniconda3" "%USERPROFILE%\anaconda3" "%ProgramData%\anaconda3") do (
  if exist "%%~b\Scripts\activate.bat" call :TRY_ACTIVATE "%%~b"
)
if not "%ENV_OK%"=="1" (
  echo [注意] conda の環境「%CONDA_ENV%」が見つからないか、切り替えられませんでした。
  echo        パソコンに入っている Python で続けます。
  echo        環境の名前は Miniforge Prompt で「conda env list」と入力すると確認できます。
  echo.
)
:ENV_DONE

python -c "import speciesnet" 2>nul
if errorlevel 1 (
  echo [エラー] SpeciesNet が見つかりません。
  echo   マニュアルの「準備」の手順で SpeciesNet を入れたか、
  echo   CONDA_ENV の環境名が正しいかを確認してください。
  goto :END
)

if not exist "%INPUTDIR%\" (
  echo [エラー] 写真のフォルダが見つかりません: %INPUTDIR%
  goto :END
)
if not exist "%SAVEDIR%\" mkdir "%SAVEDIR%"
for /f "delims=" %%p in ('python -c "import sys; print(sys.executable)"') do echo 使用する Python: %%p


rem ---- カメラのフォルダごとに SpeciesNet を実行 ------------------------
set "COUNT=0"
for /d %%d in ("%INPUTDIR%\%PATTERN1%") do (
  for /d %%f in ("%%d\%PATTERN2%") do (
    if not exist "%SAVEDIR%\%%~nxd\" mkdir "%SAVEDIR%\%%~nxd"
    echo.
    echo ==== 処理中: %%~nxd\%%~nxf ====
    python -m speciesnet.scripts.run_model --folders "%%f" --country "%COUNTRY%" --predictions_json "%SAVEDIR%\%%~nxd\%%~nxf%SUFFIX%.json"
    if errorlevel 1 (
      echo [注意] %%~nxd\%%~nxf の処理でエラーが出ました。
    )
    set /a COUNT+=1 >nul
  )
)

echo.
if "%COUNT%"=="0" (
  echo [注意] 処理するフォルダが見つかりませんでした。
  echo   INPUTDIR の下が「1段目のフォルダ\カメラのフォルダ\写真」の形になっているか確認してください。
) else (
  echo すべての処理が終わりました。（%COUNT% フォルダ）
  echo 結果の保存先: %SAVEDIR%
)

:END
echo.
pause
endlocal
exit /b

rem ---- conda の環境への切り替えを1か所ずつ試す（上から呼び出す） ----
:TRY_ACTIVATE
if "%ENV_OK%"=="1" goto :eof
call "%~1\Scripts\activate.bat" %CONDA_ENV% >nul 2>&1
if /i "%CONDA_DEFAULT_ENV%"=="%CONDA_ENV%" set "ENV_OK=1"
goto :eof
