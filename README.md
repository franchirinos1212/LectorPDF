# Lector PDF (iOS)

Aplicación nativa para **iPhone y iPad** construida con **SwiftUI** y **PDFKit** (iOS 17+), sin dependencias externas.

## Funcionalidades incluidas

- **Biblioteca local**: importa uno o varios PDFs desde la app *Archivos* o ábrelos directamente desde *Mail*, *WhatsApp* o *Safari* ("Abrir con Lector PDF").
- **Progreso guardado automáticamente**: recuerda la última página leída en cada documento y muestra una barra de progreso con miniatura.
- **Gestión de archivos**: buscar por nombre, renombrar, compartir y eliminar documentos.
- **Lector PDFKit completo**:
  - Zoom y desplazamiento fluido.
  - Barra superior e inferior ocultables al tocar la pantalla.
  - Deslizador inferior para saltar rápido a cualquier página.
  - **Búsqueda de texto** dentro del PDF con resaltado y navegación anterior/siguiente.
  - **Marcadores** por página con vista de lista.
  - **Índice (tabla de contenidos)** y **cuadrícula de miniaturas**.
  - **Modos de lectura**: Normal, Sepia y Nocturno.
  - **Modos de desplazamiento**: Vertical continuo, Página por página (horizontal) o Dos páginas.
  - Opción para mantener la pantalla encendida mientras lees.

## Estructura del proyecto

```text
LectorPDF/
├── project.yml
├── LectorPDF/
│   ├── Info.plist
│   ├── LectorPDFApp.swift
│   ├── Assets.xcassets/
│   ├── Models/
│   │   ├── PDFItem.swift
│   │   └── ReaderSettings.swift
│   ├── ViewModels/
│   │   └── LibraryViewModel.swift
│   └── Views/
│       ├── LibraryView.swift
│       ├── PDFKitRepresentedView.swift
│       ├── PDFReaderView.swift
│       └── OutlineBookmarksView.swift
└── README.md
```

## Cómo compilar e instalar en tu iPhone

### Opción A: Sin Mac (Windows + GitHub Actions + Sideloadly)

Este repositorio incluye un workflow de GitHub Actions ([`.github/workflows/build-ios.yml`](.github/workflows/build-ios.yml)) que compila la app en la nube usando un Mac de GitHub y genera el archivo **`LectorPDF-unsigned.ipa`**.

1. En GitHub, ve a la pestaña **Actions** → selecciona el workflow **Build iOS IPA (sin firma)** → abre la última ejecución exitosa (verde).
2. En la sección **Artifacts**, descarga **`LectorPDF-unsigned-ipa`** y descomprime el `.zip` para obtener `LectorPDF-unsigned.ipa`.
3. En tu PC con **Windows**:
   - Instala **iTunes** e **iCloud** (versiones directas de Apple, *no* las de Microsoft Store).
   - Instala **[Sideloadly](https://sideloadly.io/)** (gratis).
4. Conecta tu iPhone a la PC por cable USB (pulsa *Confiar* en el iPhone si te lo pide).
5. Abre Sideloadly, arrastra `LectorPDF-unsigned.ipa`, escribe tu **Apple ID** (puede ser gratuito) y pulsa **Start**.
6. En tu iPhone, ve a **Ajustes → General → VPN y gestión de dispositivos**, selecciona tu correo y pulsa **Confiar**.
7. Si tu iPhone usa iOS 16+, activa **Ajustes → Privacidad y seguridad → Modo de desarrollador** y reinicia el teléfono.

> **Importante**: Con un Apple ID gratuito, Apple firma la app por **7 días**. Para renovarla, solo vuelve a abrir Sideloadly o usa **AltStore / SideStore** (con renovación automática por Wi-Fi).

### Opción B: Con Mac y XcodeGen (recomendada si tienes Mac)

1. Copia o clona la carpeta `LectorPDF` en tu Mac.
2. Instala XcodeGen si no lo tienes:
   ```bash
   brew install xcodegen
   ```
3. Genera el proyecto de Xcode:
   ```bash
   cd LectorPDF
   xcodegen generate
   open LectorPDF.xcodeproj
   ```
4. En Xcode, selecciona el target **LectorPDF** → **Signing & Capabilities**.
5. Elige tu **Team** (funciona incluso con un Apple ID gratuito para instalarlo en tu propio iPhone) y cambia el **Bundle Identifier** si es necesario (por ejemplo, `com.tunombre.LectorPDF`).
6. Conecta tu iPhone por USB, selecciónalo como destino y pulsa **Run (⌘R)**.

### Opción C: Con Mac sin XcodeGen (manual)

1. Abre Xcode → **File → New → Project → iOS App**.
2. Nombre: `LectorPDF`, Interface: **SwiftUI**, Language: **Swift**, Minimum Deployments: **iOS 17.0**.
3. Reemplaza los archivos generados por los de la carpeta `LectorPDF/` (incluyendo `Info.plist` para habilitar "Abrir con" para archivos PDF).
4. Firma con tu Apple ID y ejecuta en tu iPhone.
