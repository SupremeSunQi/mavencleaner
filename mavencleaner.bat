@echo off
setlocal EnableExtensions DisableDelayedExpansion
if "%MAVEN_CLEANER_WORKER%"=="1" if "%~1"=="--maven-cleaner-worker" goto check_worker
goto public_entry

:check_worker
if not "%2"=="" goto public_entry
if "%cleanAction%"=="help" goto worker
if not "%cleanAction%"=="clean" if not "%cleanAction%"=="preview" goto public_entry
if "%selection%"=="metadata" (
    call :validate_repo_id
    if errorlevel 1 goto public_entry
    goto worker
)
if not "%selection%"=="all" if not "%selection%"=="retry" goto public_entry
set "repoId=nexus"
goto worker

:public_entry
set "cleanAction="
set "selection=all"
set "repoId=nexus"
set "pauseAtEnd="
set "helpRequested="
set "invalidArguments="
set "mavenCleanerLog="

:parse_arguments
if "%~1"=="" goto end_arguments
set "option=%~1"
if /i "%option%"=="-H" set "option=--help"
if "%option%"=="/?" set "option=--help"
if /i "%option%"=="-P" set "option=--preview"
if /i "%option%"=="-C" set "option=--clean"
if /i "%option%"=="-R" set "option=--retry-only"
if /i "%option%"=="-I" set "option=--repo-id"
if /i "%option%"=="-N" set "option=--no-pause"
if /i "%option%"=="--help" (
    set "helpRequested=1"
    goto consume_argument
)
if /i "%option%"=="--repo-id" goto parse_repo_id
if /i "%option%"=="--log" goto parse_log
if /i "%option%"=="--preview" (
    if /i "%cleanAction%"=="clean" goto invalid_arguments
    set "cleanAction=preview"
    goto consume_argument
)
if /i "%option%"=="--clean" (
    if /i "%cleanAction%"=="preview" goto invalid_arguments
    set "cleanAction=clean"
    goto consume_argument
)
if /i "%option%"=="--retry-only" (
    if /i "%selection%"=="metadata" goto invalid_arguments
    set "selection=retry"
    goto consume_argument
)
if /i "%option%"=="--pause" (
    set "pauseAtEnd=1"
    goto consume_argument
)
if /i "%option%"=="--no-pause" (
    set "pauseAtEnd=0"
    goto consume_argument
)
goto invalid_arguments

:parse_log
if defined mavenCleanerLog goto invalid_arguments
set "mavenCleanerLog=%~dp0mavencleaner.log"
if "%~2"=="" goto consume_argument
if "%~2"=="/?" goto consume_argument
set "logOption=%~2"
if "%logOption:~0,1%"=="-" goto consume_argument
set "mavenCleanerLog=%~f2"
if /i "%mavenCleanerLog%"=="%~f0" goto invalid_arguments
if /i "%~fs2"=="%~fs0" goto invalid_arguments
set "logPathTail=%mavenCleanerLog:~2%"
if "%mavenCleanerLog:~0,4%"=="\\?\" set "logPathTail=%mavenCleanerLog:~6%"
if not "%logPathTail::=%"=="%logPathTail%" goto invalid_arguments
shift /1
goto consume_argument

:parse_repo_id
if /i not "%selection%"=="all" goto invalid_arguments
set "repoId=%~2"
call :validate_repo_id
if errorlevel 1 goto invalid_arguments
set "selection=metadata"
shift /1

:consume_argument
shift /1
goto parse_arguments

:end_arguments
rem An explicit empty argument must not select the default action.
if not "%1"=="" goto invalid_arguments
if defined helpRequested goto request_help
if not defined cleanAction set "cleanAction=clean"
goto start_utf8

:invalid_arguments
set "invalidArguments=1"

:request_help
set "cleanAction=help"
set "mavenCleanerLog="
goto start_utf8

:validate_repo_id
if not defined repoId exit /b 1
setlocal EnableDelayedExpansion
if "!repoId:~0,1!"=="-" goto invalid_repo_id
if not "!repoId:~200,1!"=="" goto invalid_repo_id
set "invalidChars=!repoId!"
for %%C in (a b c d e f g h i j k l m n o p q r s t u v w x y z 0 1 2 3 4 5 6 7 8 9 - _ .) do if defined invalidChars set "invalidChars=!invalidChars:%%C=!"
if defined invalidChars goto invalid_repo_id
endlocal
exit /b 0

:invalid_repo_id
endlocal
exit /b 1

:detect_file_association
rem Explorer opens a BAT without arguments using /c ""path" ".
setlocal EnableDelayedExpansion
set "cmdcmdline="
set "shellCommand=!cmdcmdline!"
set "associationArgs=/c ""!mavenCleanerFile!" ""
set "autoPause=0"
if /i "!shellCommand!"=="!SystemRoot!\System32\cmd.exe !associationArgs!" set "autoPause=1"
if /i "!shellCommand!"==""!SystemRoot!\System32\cmd.exe" !associationArgs!" set "autoPause=1"
endlocal & set "pauseAtEnd=%autoPause%"
exit /b 0

:prepare_transcript
if not defined TEMP exit /b 0
set "transcriptDirectory=%TEMP%\mavencleaner-%RANDOM%-%RANDOM%"
md "%transcriptDirectory%" >nul 2>&1
if errorlevel 1 exit /b 0
set "mavenCleanerTranscript=%transcriptDirectory%\console.txt"
exit /b 0

:start_utf8
set "mavenCleanerFile=%~f0"
if not defined pauseAtEnd call :detect_file_association
rem Start a new CMD after switching code pages, then restore the caller's code page.
set "previousCodePage="
for /f "tokens=2 delims=:" %%C in ('"%SystemRoot%\System32\chcp.com" ^<nul') do (
    for /f "tokens=1" %%P in ("%%C") do set "previousCodePage=%%P"
)
set "MAVEN_CLEANER_WORKER=1"
set "mavenCleanerTranscript="
if defined mavenCleanerLog call :prepare_transcript
if not defined mavenCleanerLog if not "%previousCodePage%"=="65001" if "%pauseAtEnd%"=="0" call :prepare_transcript
if defined mavenCleanerTranscript goto run_buffered_utf8
if "%previousCodePage%"=="65001" goto run_current_utf8
(
    "%SystemRoot%\System32\chcp.com" 65001 <nul >nul
    "%SystemRoot%\System32\cmd.exe" /d /v:off /s /c ""%%mavenCleanerFile%%" --maven-cleaner-worker"
    if defined previousCodePage "%SystemRoot%\System32\chcp.com" %previousCodePage% <nul >nul
    exit /b 0
)

:run_current_utf8
"%SystemRoot%\System32\cmd.exe" /d /v:off /s /c ""%%mavenCleanerFile%%" --maven-cleaner-worker"
exit /b 0

:run_buffered_utf8
rem Show all buffered results after restoring the code page, then pause if requested.
(
    if not "%previousCodePage%"=="65001" "%SystemRoot%\System32\chcp.com" 65001 <nul >nul
    "%SystemRoot%\System32\cmd.exe" /d /u /v:off /s /c ""%%mavenCleanerFile%%" --maven-cleaner-worker" >"%mavenCleanerTranscript%" 2>&1
    if defined previousCodePage if not "%previousCodePage%"=="65001" "%SystemRoot%\System32\chcp.com" %previousCodePage% <nul >nul
    type "%mavenCleanerTranscript%"
    del /q "%mavenCleanerTranscript%" >nul 2>&1
    rd "%transcriptDirectory%" >nul 2>&1
    if "%pauseAtEnd%"=="1" pause >nul
    exit /b 0
)

:worker
rem A buffered worker writes a UTF-16 byte order mark for TYPE.
if defined mavenCleanerTranscript echo(﻿
if /i "%cleanAction%"=="help" goto show_help
set "metadata=maven-metadata-%repoId%.xml"
set "metadataPatterns=%metadata% %metadata%.md5 %metadata%.sha1 %metadata%.sha256 %metadata%.sha512"
if defined mavenCleanerLog (
    echo 运行时间：%date% %time%
    if /i "%cleanAction%"=="preview" (
        echo 操作模式：预览
    ) else (
        echo 操作模式：清理
    )
    if /i "%selection%"=="all" echo 操作范围：全部清理规则
    if /i "%selection%"=="retry" echo 操作范围：下载状态标记
    if /i "%selection%"=="metadata" echo 操作范围：远程仓库 %repoId% 的元数据
)

set "launchRoot=%~dp0"
if "%launchRoot:~3%"=="" goto unsafe_root
pushd "%launchRoot%" >nul 2>&1
if errorlevel 1 goto open_failed

for %%D in (.) do set "rootDirectory=%%~fD"
if /i "%rootDirectory%"=="%SystemRoot%" goto unsafe_open_root
if /i "%rootDirectory%"=="%USERPROFILE%" goto unsafe_open_root

set "rootPrefix=%rootDirectory%"
if not "%rootPrefix:~-1%"=="\" set "rootPrefix=%rootPrefix%\"
set "scanRoot=%rootPrefix%."

if /i "%cleanAction%"=="preview" (
    echo 正在预览 Maven 仓库 "%launchRoot%"
) else (
    echo 正在清理 Maven 仓库 "%launchRoot%"
)

rem 计算目录前缀长度，处理每条扫描结果时核对文件范围。
setlocal EnableDelayedExpansion
set "prefixTail=!rootPrefix!"
set /a rootLength=0
:measure_root
if defined prefixTail (
    set "prefixTail=!prefixTail:~1!"
    set /a rootLength+=1 >nul
    goto measure_root
)
endlocal & set "rootLength=%rootLength%"

set "matched=0"
set "deleted=0"
set "remaining=0"
for %%K in (retry temporary remote legacy resolver metadata) do (
    set "matched_%%K=0"
    set "deleted_%%K=0"
    set "remaining_%%K=0"
)
set "scanStarted="
set "scanIncomplete="
set "patterns=*.lastUpdated aether-*-in-progress _remote.repositories _maven.repositories resolver-status.properties %metadataPatterns%"
if /i "%selection%"=="retry" set "patterns=*.lastUpdated"
if /i "%selection%"=="metadata" set "patterns=%metadataPatterns%"

rem /L 只列出文件，/XJD 跳过目录联接和目录符号链接。
rem /IS 和 /IT 让源目录与目标目录相同时也能列出匹配项。
rem 子 CMD 关闭延迟展开，以保留仓库路径中的感叹号。
set "scanArguments="%%scanRoot%%" "%%scanRoot%%" %patterns% /L /S /IS /IT /XJD /R:0 /W:0 /NJH /NJS /NDL /NS /NC /NP /FP /UNICODE"
for /f "tokens=*" %%F in ('echo MAVEN_SCAN_BEGIN^& "%SystemRoot%\System32\cmd.exe" /d /v:off /s /c ""%SystemRoot%\System32\robocopy.exe" %%scanArguments%%" ^& if errorlevel 8 echo MAVEN_SCAN_INCOMPLETE') do (
    if "%%F"=="MAVEN_SCAN_BEGIN" set "scanStarted=1"
    if defined scanStarted (
        if "%%F"=="MAVEN_SCAN_INCOMPLETE" set "scanIncomplete=1"
        if /i "%%F"=="%%~fF" (
            set "candidate=%%F"
            call :process_candidate
        ) else (
            set "scanLine=%%F"
            call :show_scan_message
        )
    )
)

popd
echo(
if /i "%cleanAction%"=="preview" (
    echo 预览共匹配 %matched% 个文件。
) else (
    echo 已删除 %deleted% 个文件，未删除 %remaining% 个文件。
    if %remaining% gtr 0 echo 请手动处理上面列出的文件。
)
if %matched% gtr 0 call :show_type_counts
if not defined scanStarted set "scanIncomplete=1"
if defined scanIncomplete echo 扫描遇到错误，部分目录可能没有处理。
goto finish

:show_help
if defined invalidArguments echo 参数无效或组合冲突。
echo 将本 BAT 放到 Maven 仓库根目录，双击即可递归清理。
echo(
echo mavencleaner.bat [-p ^| -c] [-r ^| -i ID] [--log [文件]] [--pause ^| -n]
echo   -p, --preview     只列出匹配文件及数量。
echo   -c, --clean       执行清理。无参数时也执行清理。
echo   -r, --retry-only  仅处理 .lastUpdated 下载状态文件。
echo   -i, --repo-id ID  仅处理指定远程仓库的元数据和校验文件。
echo   --log [文件]    追加 UTF-8 日志。默认写到 BAT 旁的 mavencleaner.log。
echo                   指定相对路径时，以启动命令时所在目录为准。
echo   --pause          输出后等待按键。无参数双击时默认等待。
echo   -n, --no-pause    输出后直接返回。命令行执行时默认返回。
echo   -h, --help, /?    显示帮助。
echo(
echo 调用示例
echo 在 CMD 中进入 BAT 所在目录后运行以下命令。
echo 在 PowerShell 中运行时，把命令中的 mavencleaner.bat 写成 .\mavencleaner.bat。
echo company-nexus 是示例仓库 ID，使用时换成实际 ID。
echo(
echo   仅预览          mavencleaner.bat --preview
echo   正式清理        mavencleaner.bat --clean
echo   仅清下载标记    mavencleaner.bat --retry-only
echo   预览指定镜像    mavencleaner.bat --preview --repo-id company-nexus
echo   清理并记日志    mavencleaner.bat --clean --log
echo   相对日志路径    mavencleaner.bat --preview --log ".\logs\preview.log"
echo   上级目录的日志  mavencleaner.bat --preview --log "..\logs\preview.log"
echo   绝对日志路径    mavencleaner.bat --preview --log "D:\logs\preview.log"
echo   预览后直接返回  mavencleaner.bat -p -n
echo   帮助页等待按键  mavencleaner.bat -h --pause
goto finish

:unsafe_open_root
popd
:unsafe_root
echo 请把 BAT 放在 Maven 仓库根目录。当前目录已跳过 "%launchRoot%"
goto finish

:open_failed
echo 无法打开 Maven 仓库 "%launchRoot%"

:finish
if defined mavenCleanerLog (
    call :append_log
    if errorlevel 1 (
        echo 无法写入日志："%mavenCleanerLog%"
    ) else (
        echo 日志已写入："%mavenCleanerLog%"
    )
)
if "%pauseAtEnd%"=="1" (
    echo 请按任意键退出。
    if not defined mavenCleanerTranscript pause >nul
)
exit /b 0

:append_log
if not defined mavenCleanerTranscript exit /b 1
if exist "%mavenCleanerLog%\" exit /b 1
for %%L in ("%mavenCleanerLog%") do (
    set "logParent=%%~dpL"
    set "candidateName=%%~nxL"
)
call :classify_candidate_name
if defined fileKind exit /b 1
if exist "%mavenCleanerLog%" (
    "%SystemRoot%\System32\fc.exe" /b "%mavenCleanerFile%" "%mavenCleanerLog%" >nul 2>&1
    if not errorlevel 1 exit /b 1
)
if not exist "%logParent%." md "%logParent%." >nul 2>&1
rem Read the worker's Unicode transcript using CMD in UTF-8 and append it.
"%SystemRoot%\System32\cmd.exe" /d /a /v:off /s /c "type "%%mavenCleanerTranscript%%"" 2>nul >>"%mavenCleanerLog%"
exit /b %errorlevel%

:show_type_counts
echo(
echo 按类型汇总
call :show_type_count retry "下载状态标记"
call :show_type_count temporary "Aether 临时文件"
call :show_type_count remote "远程仓库来源记录"
call :show_type_count legacy "旧版仓库来源记录"
call :show_type_count resolver "解析状态"
call :show_type_count metadata "远程元数据及校验文件"
exit /b

:show_type_count
setlocal EnableDelayedExpansion
if !matched_%~1! gtr 0 (
    if /i "!cleanAction!"=="preview" (
        echo(  %~2：匹配 !matched_%~1! 个
    ) else (
        echo(  %~2：匹配 !matched_%~1! 个，已删除 !deleted_%~1! 个，未删除 !remaining_%~1! 个
    )
)
endlocal
exit /b

:process_candidate
setlocal EnableDelayedExpansion
if /i not "!candidate:~0,%rootLength%!"=="!rootPrefix!" (
    endlocal
    exit /b
)
endlocal

for %%N in ("%candidate%") do set "candidateName=%%~nxN"
call :classify_candidate_name
if not defined fileKind exit /b

set /a "matched+=1, matched_%fileKind%+=1" >nul
if /i "%cleanAction%"=="preview" (
    echo "%candidate%"
    exit /b
)

rem 扩展路径支持超过 260 个字符的文件路径。
set "nativePath=\\?\%candidate%"
if exist "%nativePath%\" goto report_remaining
if not exist "%nativePath%" goto report_remaining
del /q /a "%nativePath%" >nul
if exist "%nativePath%" goto report_remaining
set /a "deleted+=1, deleted_%fileKind%+=1" >nul
exit /b

:report_remaining
echo 无法删除："%candidate%"
set /a "remaining+=1, remaining_%fileKind%+=1" >nul
exit /b

:classify_candidate_name
set "fileKind="
if /i "%candidateName:~-12%"==".lastUpdated" set "fileKind=retry"
if /i "%candidateName:~0,7%"=="aether-" if /i "%candidateName:~-12%"=="-in-progress" set "fileKind=temporary"
if /i "%candidateName%"=="_remote.repositories" set "fileKind=remote"
if /i "%candidateName%"=="_maven.repositories" set "fileKind=legacy"
if /i "%candidateName%"=="resolver-status.properties" set "fileKind=resolver"
for %%M in (%metadataPatterns%) do if /i "%candidateName%"=="%%M" set "fileKind=metadata"
exit /b 0

:show_scan_message
rem 忽略状态标记和文件列表开头的编码标记，保留 Robocopy 的诊断文字。
setlocal EnableDelayedExpansion
for /f "tokens=2" %%T in ("!scanLine!") do echo(扫描提示：!scanLine!
endlocal
exit /b
