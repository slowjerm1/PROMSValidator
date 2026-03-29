@echo off
cd /d "c:\Users\okipa\Documents\PROMsValidator\dashboard"
"C:\Program Files\R\R-4.5.2\bin\R.exe" -e "shiny::runApp('.', host='0.0.0.0', port=3838)"
pause
