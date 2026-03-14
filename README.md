## Technologies Used

### Programming and markup languages
  <img src="https://img.shields.io/badge/dart-%230175C2.svg?style=for-the-badge&logo=dart&logoColor=white"/>
  <img src="https://img.shields.io/badge/yaml-%23CB171E.svg?style=for-the-badge&logo=yaml&logoColor=white"/>
  <img src="https://img.shields.io/badge/json-%23000000.svg?style=for-the-badge&logo=json&logoColor=white"/>
  <img src="https://img.shields.io/badge/markdown-%23000000.svg?style=for-the-badge&logo=markdown&logoColor=white"/>

### 🧰 Frameworks and libraries
  <img src="https://img.shields.io/badge/flutter-%2302569B.svg?style=for-the-badge&logo=flutter&logoColor=white"/>
  <img src="https://img.shields.io/badge/material_design-%23757575.svg?style=for-the-badge&logo=materialdesign&logoColor=white"/>
  <img src="https://img.shields.io/badge/geolocator-%232196F3.svg?style=for-the-badge&logo=googlemaps&logoColor=white"/>
  <img src="https://img.shields.io/badge/permission_handler-%234CAF50.svg?style=for-the-badge&logo=android&logoColor=white"/>
  <img src="https://img.shields.io/badge/http-%23005F99.svg?style=for-the-badge&logo=fastapi&logoColor=white"/>
  <img src="https://img.shields.io/badge/image_picker-%23FF7043.svg?style=for-the-badge&logo=googlephotos&logoColor=white"/>
  <img src="https://img.shields.io/badge/flutter_image_compress-%23AB47BC.svg?style=for-the-badge&logo=flutter&logoColor=white"/>

### Databases and cloud hosting
  <img src="https://img.shields.io/badge/fastapi_backend-%23009688.svg?style=for-the-badge&logo=fastapi&logoColor=white"/>
  <img src="https://img.shields.io/badge/mysql-%234479A1.svg?style=for-the-badge&logo=mysql&logoColor=white"/>
  <img src="https://img.shields.io/badge/aws_ses-%23FF9900.svg?style=for-the-badge&logo=amazonsimpleemailservice&logoColor=white"/>

### Software and tools
  <img src="https://img.shields.io/badge/android-%233DDC84.svg?style=for-the-badge&logo=android&logoColor=white"/>
  <img src="https://img.shields.io/badge/ios-%23000000.svg?style=for-the-badge&logo=ios&logoColor=white"/>
  <img src="https://img.shields.io/badge/gradle-%2302303A.svg?style=for-the-badge&logo=gradle&logoColor=white"/>
  <img src="https://img.shields.io/badge/xcode-%23147EFB.svg?style=for-the-badge&logo=xcode&logoColor=white"/>
  <img src="https://img.shields.io/badge/git-%23F05033.svg?style=for-the-badge&logo=git&logoColor=white"/>

# 📱 GPS Reporter - Aplicación Móvil Flutter

## 📋 Resumen del Proyecto

**GPS Reporter** es una aplicación móvil desarrollada con **Flutter** que permite a los usuarios crear y enviar reportes geolocalizados con fotografías. La app se integra con el backend FastAPI para gestionar autenticación, verificación de cuentas y envío de reportes en tiempo real.

---

## 🏗️ Arquitectura de la Aplicación

```
┌─────────────────────────────────────────────────────────────────────┐
│                    FLUJO DE LA APLICACIÓN                            │
├─────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  ┌──────────────────────────────────────────────────────────────┐   │
│  │                   APLICACIÓN FLUTTER                          │   │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────┐   │   │
│  │  │   Login/    │  │   GPS +     │  │   Cámara/Galería    │   │   │
│  │  │  Registro   │  │  Ubicación  │  │   Fotos             │   │   │
│  │  └──────┬──────┘  └──────┬──────┘  └──────────┬──────────┘   │   │
│  │         │                │                     │              │   │
│  │         └────────────────┼─────────────────────┘              │   │
│  │                          │                                    │   │
│  │                          ▼                                    │   │
│  │           ┌─────────────────────────────┐                     │   │
│  │           │      Envío de Reporte       │                     │   │
│  │           │  (JSON + Base64 + Coords)   │                     │   │
│  │           └──────────────┬──────────────┘                     │   │
│  └──────────────────────────│───────────────────────────────────┘   │
│                             │                                        │
│                             │ HTTP POST                              │
│                             ▼                                        │
│              ┌─────────────────────────────────┐                     │
│              │       API Backend FastAPI       │                     │
│              │   http://3.148.29.34:5000       │                     │
│              └─────────────────────────────────┘                     │
└─────────────────────────────────────────────────────────────────────┘
```

---

## 📁 Estructura del Proyecto

```
gps_reporter/
├── lib/
│   └── main.dart              # Código principal de la aplicación
├── android/                   # Configuración nativa Android
│   ├── app/
│   │   └── build.gradle.kts   # Configuración de build Android
│   └── gradle/
├── ios/                       # Configuración nativa iOS
├── pubspec.yaml               # Dependencias y configuración Flutter
├── test/                      # Tests unitarios
└── build/                     # Archivos compilados
```

---

## 🔧 Dependencias Principales

```yaml
dependencies:
  flutter: sdk
  geolocator: ^14.0.2          # Obtención de coordenadas GPS
  permission_handler: ^12.0.1   # Gestión de permisos del sistema
  http: ^1.1.0                  # Peticiones HTTP al backend
  intl: ^0.19.0                 # Formateo de fechas y localización
  image_picker: ^1.2.0          # Captura de fotos (cámara/galería)
  flutter_image_compress: ^2.4.0# Compresión de imágenes
  url_launcher: ^6.3.0          # Apertura de enlaces externos
```

---

## 🚀 Funcionalidades Principales

### 1. Sistema de Autenticación

| Funcionalidad           | Descripción                                                |
|-------------------------|------------------------------------------------------------|
| **Login**               | Autenticación con usuario y contraseña                     |
| **Registro**            | Creación de cuenta con validación de email                 |
| **Verificación**        | Código de 6 dígitos enviado por email                      |
| **Recuperación**        | Recuperar cuenta mediante código enviado al correo         |
| **Estado de cuenta**    | Visualización del estado de verificación                   |

### 2. Captura de Ubicación GPS

```dart
// Obtiene coordenadas con alta precisión
Position position = await Geolocator.getCurrentPosition(
  locationSettings: LocationSettings(
    accuracy: LocationAccuracy.high,
  ),
).timeout(Duration(seconds: 10));
```

**Características:**
- Precisión alta (LocationAccuracy.high)
- Timeout de 10 segundos
- Verificación de permisos automática
- Detección de GPS deshabilitado

### 3. Captura de Imágenes

- Soporte para cámara del dispositivo
- Selección desde galería
- Compresión automática al 50% de calidad
- Conversión a Base64 para envío

### 4. Tipos de Reportes

| Tipo de Reporte                | Campos especiales                    |
|--------------------------------|--------------------------------------|
| Daños en Planta Urbanísticas   | Descripción estándar                 |
| Eventos Culturales             | + Fecha inicio/fin del evento        |
| Eventos Deportivos             | + Fecha inicio/fin del evento        |
| Incidentes de Seguridad        | Descripción estándar                 |

### 5. Integración con Mapa Web

La app incluye un botón para abrir el mapa web interactivo donde se visualizan todos los reportes:

```dart
void _openMapUrl() {
  launchUrl(Uri.parse('http://reportapp.ddns.net/mapa'));
}
```

---

## 🔗 Articulación con el Backend

### Endpoints Consumidos

| Endpoint                        | Método | Uso en la App                        |
|---------------------------------|--------|--------------------------------------|
| `/login`                        | POST   | Autenticación de usuario             |
| `/usuarios/crear`               | POST   | Registro de nuevo usuario            |
| `/reportes/`                    | POST   | Envío de nuevo reporte               |
| `/enviar-codigo`                | POST   | Solicitar código de verificación     |
| `/verificar-codigo`             | POST   | Validar código de 6 dígitos          |
| `/usuario-estado/{email}`       | GET    | Obtener estado de verificación       |
| `/recuperar-usuario/enviar-codigo` | POST | Solicitar recuperación de cuenta  |
| `/recuperar-usuario/verificar`  | POST   | Completar recuperación               |

### Estructura de Datos Enviados

#### Reporte GPS
```json
{
  "latitud": 11.0193,
  "longitud": -74.8516,
  "timestamp": "2025-03-11T14:30:00",
  "foto_base64": "iVBORw0KGgoAAAANS...",
  "descripcion": "Descripción del reporte",
  "tipo_reporte": "Eventos Culturales",
  "fecha_inicio_evento": "2025-03-15T18:00:00",
  "fecha_fin_evento": "2025-03-15T22:00:00"
}
```

#### Login
```json
{
  "usuario": "nombre_usuario",
  "clave": "contraseña123"
}
```

---

## 📱 Interfaz de Usuario

### Pantalla Principal

```
┌─────────────────────────────────────┐
│  ☰ ReportApp                        │
├─────────────────────────────────────┤
│                                     │
│  ┌───────────────────────────────┐  │
│  │    Tipo de Reporte ▼          │  │
│  │  [Eventos Culturales    ▼]    │  │
│  └───────────────────────────────┘  │
│                                     │
│  ┌───────────────────────────────┐  │
│  │    📍 Ubicación GPS           │  │
│  │    Lat: 11.019300             │  │
│  │    Lng: -74.851600            │  │
│  └───────────────────────────────┘  │
│                                     │
│  ┌───────────────────────────────┐  │
│  │    📸 Foto del Reporte        │  │
│  │    [Imagen seleccionada]      │  │
│  └───────────────────────────────┘  │
│                                     │
│  ┌───────────────────────────────┐  │
│  │    📝 Descripción             │  │
│  │    [                        ] │  │
│  └───────────────────────────────┘  │
│                                     │
│  ┌───────────────────────────────┐  │
│  │  📅 Fecha Inicio  📅 Fecha Fin│  │
│  │  [Seleccionar]  [Seleccionar] │  │
│  └───────────────────────────────┘  │
│                                     │
│  ┌───────────────────────────────┐  │
│  │    📤 ENVIAR REPORTE          │  │
│  └───────────────────────────────┘  │
│                                     │
└─────────────────────────────────────┘
```

### Drawer (Menú Lateral)

**Sin sesión iniciada:**
- Campo de usuario
- Campo de contraseña
- Botón "Entrar"
- Botón "Crear usuario"
- Enlace "Recuperar Usuario"

**Con sesión iniciada:**
- Icono de usuario verificado/no verificado
- Nombre del usuario
- Estado de verificación
- Botón para enviar código de verificación
- Verificar con código de 6 dígitos
- Cerrar sesión

---

## 🔐 Sistema de Verificación

### Flujo de Verificación de Cuenta

```
┌─────────────────────────────────────────────────────────────────┐
│                                                                  │
│  1. Usuario se registra                                          │
│         ↓                                                        │
│  2. Cuenta creada con estado "no verificado"                     │
│         ↓                                                        │
│  3. Usuario intenta hacer login                                  │
│         ↓                                                        │
│  4. Sistema detecta cuenta no verificada                         │
│         ↓                                                        │
│  5. Usuario solicita código de verificación                      │
│         ↓                                                        │
│  6. AWS SES envía email con código de 6 dígitos                  │
│         ↓                                                        │
│  7. Usuario ingresa código en la app (15 min para expirar)       │
│         ↓                                                        │
│  8. Cuenta verificada, acceso completo                           │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

---

## ⚙️ Configuración

### URLs del Backend

```dart
const String kApiUrl = "http://3.148.29.34/reportes/";
const String kLoginUrl = "http://3.148.29.34/login";
const String kRegisterUrl = "http://3.148.29.34/usuarios/crear";
```

### Permisos Requeridos (Android)

```xml
<!-- android/app/src/main/AndroidManifest.xml -->
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
<uses-permission android:name="android.permission.INTERNET" />
```

### Localización

La app está configurada para español (Colombia):

```dart
localizationsDelegates: [
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
],
supportedLocales: [
  Locale('es', 'CO'),
  Locale('es', ''),
],
locale: Locale('es', 'CO'),
```

---

## 🔗 Integración con el Ecosistema

### ← Desde el Backend
- Recibe respuestas de autenticación
- Estado de verificación de usuario
- Confirmación de reportes enviados
- Mensajes de error detallados

### → Hacia el Backend
- Envío de credenciales de login
- Datos de registro de usuario
- Reportes completos con:
  - Coordenadas GPS (latitud/longitud)
  - Timestamp en formato ISO 8601
  - Foto codificada en Base64
  - Descripción y tipo de reporte
  - Fechas de eventos (si aplica)

### → Hacia el Mapa Web
- Enlace directo para visualizar reportes en mapa interactivo

---

## 🛠️ Compilación y Despliegue

### Requisitos
- Flutter SDK >= 3.0.0 < 4.0.0
- Android SDK para compilación Android
- Xcode para compilación iOS

### Comandos

```bash
# Instalar dependencias
flutter pub get

# Ejecutar en modo debug
flutter run

# Compilar APK release
flutter build apk --release

# Compilar para iOS
flutter build ios --release
```

---

## 📊 Manejo de Estados

La app utiliza `StatefulWidget` con los siguientes estados principales:

| Estado                     | Descripción                              |
|----------------------------|------------------------------------------|
| `_isLoggedIn`              | Usuario autenticado                      |
| `_isLoading`               | Operación en progreso                    |
| `_currentPosition`         | Posición GPS actual                      |
| `_selectedImageBytes`      | Imagen seleccionada (bytes)              |
| `_tipoReporte`             | Tipo de reporte seleccionado             |
| `_fechaInicioEvento`       | Fecha inicio (para eventos)              |
| `_fechaFinEvento`          | Fecha fin (para eventos)                 |
| `_userStatusGlobal`        | Estado de verificación del usuario       |

---

## 🔒 Seguridad

- Las contraseñas nunca se almacenan localmente
- Comunicación HTTP con el backend (considerar HTTPS en producción)
- Validación de formato de email antes de envío
- Limpieza de campos sensibles después de operaciones
- Permisos solicitados en tiempo de ejecución

---

## 📚 Documentación Adicional

- [README-setup.md](./README-setup.md) - Instrucciones de configuración
- [INSTRUCCIONES_SERVIDOR.md](./INSTRUCCIONES_SERVIDOR.md) - Configuración del servidor
- [VERIFICACION_CODIGO_6_DIGITOS.md](./VERIFICACION_CODIGO_6_DIGITOS.md) - Sistema de verificación

---

*Última actualización: Marzo 2026*
