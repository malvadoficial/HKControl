# HKControl

Aplicacion macOS para controlar por MIDI un Hughes & Kettner Tubemeister 36 usando mensajes `Program Change`.

La app esta pensada para abrirse directamente desde Xcode y ofrece una interfaz sencilla para directo o ensayo, con una pantalla de control rapido y otra de ajustes donde se puede personalizar por completo el banco de botones.

## Caracteristicas

- Seleccion de salida MIDI disponible en macOS.
- Seleccion del canal MIDI de envio entre `1` y `16`.
- Pantalla principal con imagenes frontal y trasera del amplificador.
- Indicadores visuales de canal, potencia, `FX Loop` y `Reverb`.
- Reenvio del mismo programa aunque vuelvas a pulsar el boton activo.
- Editor de botones en formato tabla.
- Hasta `128` botones configurables.
- Validacion para impedir programas MIDI duplicados.
- Restauracion de los `16` botones por defecto del Tubemeister 36.
- Exportacion e importacion de configuraciones en formato `JSON`.

## Requisitos

- macOS `14.0` o superior.
- Xcode `26` o superior.
- `xcodegen` instalado si quieres regenerar el proyecto desde `project.yml`.
- Un dispositivo MIDI de salida conectado al amplificador, por ejemplo una interfaz de audio con puertos MIDI.

## Abrir el proyecto en Xcode

El proyecto ya incluye `HKControl.xcodeproj`, asi que normalmente basta con abrirlo:

```bash
open HKControl.xcodeproj
```

Si necesitas regenerarlo desde la definicion del proyecto:

```bash
xcodegen generate
open HKControl.xcodeproj
```

Luego en Xcode:

1. Selecciona el scheme `HKControl`.
2. Elige `My Mac` como destino.
3. Pulsa `Run`.

## Uso rapido

### Pantalla Control

- Muestra el titulo de la app y las imagenes del amplificador.
- Debajo aparecen los botones configurados.
- Cada boton envia su `Program Change` correspondiente.
- Si pulsas otra vez el boton ya activo, la app vuelve a reenviar el MIDI.
- El programa enviado se usa tambien para actualizar los indicadores visuales.

### Pantalla Ajustes

- Permite cambiar la salida MIDI.
- Permite cambiar el canal MIDI de envio.
- Permite refrescar la lista de salidas MIDI.
- Permite crear, borrar y editar botones.
- Permite restaurar el banco original del Tubemeister 36.
- Permite guardar una copia de la configuracion actual.
- Permite cargar una configuracion guardada anteriormente.

## Formato de los botones

Cada boton configurable incluye:

- `Programa`: numero MIDI de `1` a `128`.
- `Canal`: `Clean`, `Crunch` o `Lead`.
- `Potencia`: `0W`, `1W`, `5W`, `18W` o `36W`.
- `FX Loop`: `ON` u `OFF`.
- `Reverb`: `ON` u `OFF`.

No se permiten dos botones con el mismo programa MIDI.

## Configuracion por defecto

La aplicacion incluye los `16` presets base del Hughes & Kettner Tubemeister 36. Desde `Ajustes` puedes restaurarlos en cualquier momento con el boton `Valores por defecto`.

## Exportar e importar configuraciones

Desde `Ajustes`:

- `Guardar copia` exporta los botones actuales a un fichero `JSON`.
- `Cargar copia` recupera una configuracion desde un fichero `JSON`.

La importacion valida que:

- haya entre `1` y `128` botones,
- no existan programas repetidos,
- todos los programas esten entre `1` y `128`.

## Estructura del proyecto

```text
HKControl/
├── HKControl.xcodeproj
├── Resources/
├── Sources/HKControl/
├── DesignAssets/
├── project.yml
└── README.md
```

Archivos principales:

- `Sources/HKControl/ControlView.swift`: interfaz principal de control.
- `Sources/HKControl/SettingsView.swift`: ajustes MIDI y gestion de botones.
- `Sources/HKControl/MIDIManager.swift`: envio de mensajes MIDI.
- `Sources/HKControl/PresetStore.swift`: persistencia, validacion e importacion/exportacion.
- `Sources/HKControl/AmplifierPreset.swift`: modelo de datos y presets por defecto.

## Compilacion por linea de comandos

```bash
xcodebuild -project HKControl.xcodeproj -scheme HKControl -configuration Debug build
```

## Estado actual

El proyecto esta listo para:

- seguir refinando la interfaz visual,
- publicar releases del binario,
- mantener distintos bancos de botones para distintos usos.
