# Kahoot Clone - Flutter & Firebase

Este proyecto es una aplicación clon de Kahoot desarrollada en Flutter con Firebase Realtime Database como backend. Permite crear salas de juego, unirse como cliente, gestionar preguntas y jugar en tiempo real con persistencia avanzada.

## 🚀 Características Principales

### 1. Sistema de Juego en Tiempo Real
- **Sincronización Total**: Los clientes reciben las preguntas y estados de la partida al instante gracias a Firebase.
- **Temporizadores Sincronizados**: El servidor controla el tiempo de cada pregunta y los clientes ven la cuenta atrás en tiempo real.
- **Resultados Automáticos**: Al finalizar el tiempo, todos los usuarios son redirigidos automáticamente a la pantalla de resultados.

### 2. Persistencia de Sesión (Background Persistence)
- Implementación de **Singletons** (`ServerSessionManager` y `ClientSessionManager`) que mantienen el estado de la partida vivo aunque se navegue fuera de las pantallas principales.
- Indicadores visuales en el inicio ("EN VIVO" / "JUGANDO") que permiten retomar sesiones activas.

### 3. Creador de Cuestionarios
- Herramienta integrada para diseñar cuestionarios personalizados.
- Guardado y carga de sets de preguntas directamente desde Firebase.
- Validación de campos y generación de IDs únicos (UUID).

### 4. Interfaz Moderna y Premium
- Gradientes dinámicos y animaciones fluidas.
- Badges dinámicos en la pantalla de inicio.
- Feedback visual para respuestas correctas e incorrectas.

## 🛠️ Tecnologías Utilizadas
- **Lenguaje**: Dart
- **Framework**: Flutter
- **Backend**: Firebase Realtime Database (RTDB)
- **Gestión de Estado**: Singletons con `ChangeNotifier`.

## 📂 Estructura del Proyecto
- `lib/models/`: Definición de objetos `Player` y `Question`.
- `lib/screens/`: Pantallas de Inicio, Servidor, Cliente y Creador.
- `lib/services/`: Capa de datos (`GameService`) y gestión de sesiones persistentes.

## 📦 Entrega Recomendada
Para la entrega de este proyecto, se recomienda incluir:
1. **Código Fuente**: Toda la carpeta del proyecto (comprimida).
2. **Documentación**: Este archivo `README.md` que detalla las funcionalidades.
3. **APK**: Archivo instalable generado con `flutter build apk`.
