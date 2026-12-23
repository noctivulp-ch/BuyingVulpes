# 0006 — La app nace con `wulf_flutter`, acento jade

**Estado:** Aceptada · **Fecha:** 2026-09-21

## Contexto

Wulfenite-UI se extrajo de VulpTiketing y DurdrawGUI justamente "para las
apps que vienen". Esta es la primera.

## Decisión

Dependencia git al repo público de Wulfenite, fijada a un commit. Se usan `WulfBandeja`
(por el tema), `WulfPozo`, `WulfDialogo`/`WulfAcciones`, `WulfRail`,
`WulfIcono`, `WulfFalla`, `mostrarAviso`, tokens de espaciado y radio.
Acento **jade**.

## Por qué

- Identidad de la casa sin reescribir nada; las reglas (dónde va Cancelar,
  cómo se ve el foco) vienen dentro de los widgets.
- Jade y no oro: en el mismo teléfono que VulpTiketing tienen que
  distinguirse de un vistazo, y el gris peltre no opina.

## Consecuencias

- Lo que la librería no trae (barra de navegación inferior, casillas de
  lista, calendario) se hace con Material temado por el `ColorScheme` de
  Wulfenite. Si alguna pieza se repite en otra app, se sube a la librería.
- Al principio el paquete se resolvía por ruta relativa y nadie más podía
  compilar el repo. Desde el 2026-12-23 es dependencia git: cada versión
  publicada tiene que poder reconstruirse desde su tag (GPL), y por eso se fija
  un commit y no la rama `main`.
- **Actualizar Wulfenite:** subir el cambio a su repo, poner el commit nuevo en
  `ref` de `pubspec.yaml` y ejecutar `flutter pub get`.
- **Probar un cambio de Wulfenite sin subirlo:** crear `pubspec_overrides.yaml`
  (ignorado por git) con `dependency_overrides: {wulf_flutter: {path: ...}}`.
  Al terminar, borrarlo y repetir `flutter pub get`: mientras existe,
  `pubspec.lock` apunta a la ruta local y no se debe subir.
