@echo off
setlocal EnableDelayedExpansion
set APP_DIR=%~dp0
set PG_DIR=%APP_DIR%database
set PG_DATA=%APP_DIR%database\data
set LOG_DIR=%APP_DIR%logs

:: Create logs dir
if not exist "%LOG_DIR%" mkdir "%LOG_DIR%"

echo [1/5] Telechargement de NSSM...
if not exist "%APP_DIR%nssm.exe" (
    powershell -Command "Invoke-WebRequest -Uri 'https://nssm.cc/release/nssm-2.24.zip' -OutFile '%TEMP%\nssm.zip' -UseBasicParsing; Expand-Archive '%TEMP%\nssm.zip' -DestinationPath '%TEMP%\nssm_extract' -Force; Copy-Item '%TEMP%\nssm_extract\nssm-2.24\win64\nssm.exe' '%APP_DIR%nssm.exe'"
)

echo [2/5] Initialisation de PostgreSQL...
if not exist "%PG_DATA%\PG_VERSION" (
    "%PG_DIR%\bin\initdb.exe" -D "%PG_DATA%" -U postgres -E UTF8 --locale=C
    if !errorlevel! neq 0 (
        echo ERREUR: Impossible d'initialiser PostgreSQL >> "%LOG_DIR%\install.log"
        exit /b 1
    )
)

echo [3/5] Installation du service PostgreSQL...
"%APP_DIR%nssm.exe" remove SGESecDiarraDB confirm 2>nul
"%APP_DIR%nssm.exe" install SGESecDiarraDB "%PG_DIR%\bin\postgres.exe"
"%APP_DIR%nssm.exe" set SGESecDiarraDB AppParameters "-D ""%PG_DATA%"""
"%APP_DIR%nssm.exe" set SGESecDiarraDB DisplayName "SGE SecDiarra - Base de donnees"
"%APP_DIR%nssm.exe" set SGESecDiarraDB Description "PostgreSQL 16 pour SGE SecDiarra"
"%APP_DIR%nssm.exe" set SGESecDiarraDB Start SERVICE_AUTO_START
"%APP_DIR%nssm.exe" set SGESecDiarraDB AppStdout "%LOG_DIR%\postgres.log"
"%APP_DIR%nssm.exe" set SGESecDiarraDB AppStderr "%LOG_DIR%\postgres-error.log"

net start SGESecDiarraDB
timeout /t 5 /nobreak >nul

echo [4/5] Creation de la base de donnees...
"%PG_DIR%\bin\psql.exe" -U postgres -c "CREATE DATABASE sge_secdiarra ENCODING 'UTF8';" 2>>"%LOG_DIR%\install.log"
"%PG_DIR%\bin\psql.exe" -U postgres -c "CREATE USER sge_user WITH PASSWORD 'sge_password';" 2>>"%LOG_DIR%\install.log"
"%PG_DIR%\bin\psql.exe" -U postgres -c "GRANT ALL PRIVILEGES ON DATABASE sge_secdiarra TO sge_user;" 2>>"%LOG_DIR%\install.log"
"%PG_DIR%\bin\psql.exe" -U postgres -c "ALTER DATABASE sge_secdiarra OWNER TO sge_user;" 2>>"%LOG_DIR%\install.log"

echo [5/5] Installation du service backend API...
"%APP_DIR%nssm.exe" remove SGESecDiarraAPI confirm 2>nul
"%APP_DIR%nssm.exe" install SGESecDiarraAPI "node.exe"
"%APP_DIR%nssm.exe" set SGESecDiarraAPI AppParameters """%APP_DIR%backend\src\index.js"""
"%APP_DIR%nssm.exe" set SGESecDiarraAPI AppDirectory "%APP_DIR%backend"
"%APP_DIR%nssm.exe" set SGESecDiarraAPI DisplayName "SGE SecDiarra - API"
"%APP_DIR%nssm.exe" set SGESecDiarraAPI Description "API Node.js pour SGE SecDiarra"
"%APP_DIR%nssm.exe" set SGESecDiarraAPI Start SERVICE_AUTO_START
"%APP_DIR%nssm.exe" set SGESecDiarraAPI AppStdout "%LOG_DIR%\backend.log"
"%APP_DIR%nssm.exe" set SGESecDiarraAPI AppStderr "%LOG_DIR%\backend-error.log"
"%APP_DIR%nssm.exe" set SGESecDiarraAPI DependOnService SGESecDiarraDB

net start SGESecDiarraAPI

echo.
echo ============================================
echo  Installation terminee avec succes!
echo  - Base de donnees : SGESecDiarraDB (port 5432)
echo  - API Backend     : SGESecDiarraAPI (port 3000)
echo  - Logs            : %LOG_DIR%
echo ============================================
