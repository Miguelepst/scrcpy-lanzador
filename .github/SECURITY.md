# Security Policy / Politica de seguridad

## Supported versions / Versiones con soporte

Only the latest release and the `main` branch receive fixes. / Solo la ultima Release y la rama `main` reciben correcciones.

## Reporting a vulnerability / Reportar una vulnerabilidad

Please do **not** open a public issue. / Por favor **no** abras un issue publico.

1. Go to the **Security** tab of this repository.
2. Click **Report a vulnerability** (GitHub private vulnerability reporting).
3. Describe what you found, the steps to reproduce it and the impact. Redact personal paths, phone serial numbers, IP addresses and emails.

Ve a la pestana **Security** del repositorio, pulsa **Report a vulnerability** y describe el hallazgo, los pasos para reproducirlo y su impacto, sin datos personales.

This is a small project with a single maintainer: expect a first reply within a few days, and a fix as soon as it can be made and tested. Please give time to fix it before sharing details publicly. / Es un proyecto pequeno con un solo mantenedor: espera una primera respuesta en unos dias; da tiempo para corregir antes de divulgar.

## Scope / Alcance

In scope: how the launcher builds and runs `adb` and `scrcpy` commands, path handling in the file transfer panel (list, copy, move, rename, delete, open), the temporary copy used to open phone files, and the release files (`.ps1`, `.vbs`, `.bat`).

Fuera de alcance: errores propios de scrcpy o adb (reportalos a sus proyectos), la configuracion del telefono o del PC, e ingenieria social.

Not a vulnerability: deleting on the phone with `rm -rf` after the confirmation dialog is a documented feature; protected paths (`/sdcard`, `Android/data`, system folders) are blocked by design. A way to bypass that protection or the confirmation **is** in scope.
