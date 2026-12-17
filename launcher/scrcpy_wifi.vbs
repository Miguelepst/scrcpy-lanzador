' Lanzador sin destello de consola: crea pwsh ya oculto (sin cmd ni consola visible).
' Respaldo si Windows no tiene VBScript: scrcpy_wifi.bat (hace lo mismo con un destello breve).
Set fso = CreateObject("Scripting.FileSystemObject")
Set sh = CreateObject("WScript.Shell")
carpeta = fso.GetParentFolderName(WScript.ScriptFullName)
sh.CurrentDirectory = carpeta
sh.Run "pwsh.exe -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File """ & carpeta & "\scrcpy_wifi.ps1""", 0, False
