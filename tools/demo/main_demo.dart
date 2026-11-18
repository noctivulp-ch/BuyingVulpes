// Punto de entrada de la variante de demostración: la app normal, con datos
// inventados la primera vez que arranca (si la base está vacía).
//
//   flutter build apk --release -t tools/demo/main_demo.dart --android-project-arg=demo=true
//
// Con `demo=true` el APK se llama «BuyingVulpes Demo» y tiene otro id
// (`com.vulpes.buying_vulpes.demo`), así que se instala al lado de la real sin
// tocar sus datos. Tiendas y productos inventados: nada de compras de nadie.
import 'package:buying_vulpes/core/db/app_database.dart';
import 'package:buying_vulpes/core/medida.dart';
import 'package:buying_vulpes/features/compra/compra_dao.dart';
import 'package:buying_vulpes/features/compra/compra_model.dart';
import 'package:buying_vulpes/features/compra/libro_compras.dart';
import 'package:buying_vulpes/features/producto/producto_dao.dart';
import 'package:buying_vulpes/features/producto/producto_model.dart';
import 'package:buying_vulpes/features/tienda/tienda_dao.dart';
import 'package:buying_vulpes/features/tienda/tienda_model.dart';
import 'package:buying_vulpes/main.dart' as app;
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _tiendas = {
  't-mercado': 'Mercado central',
  't-super': 'Supermercado',
  't-panaderia': 'Panadería',
  't-ferreteria': 'Ferretería',
};

// (id, tienda, nombre, precio, cantidad de la medida, medida)
const _productos = [
  ('p-tomate', 't-mercado', 'Tomate', 1450.0, 1.0, Medida.kilogramo),
  ('p-aguacate', 't-mercado', 'Aguacate', 600.0, 1.0, Medida.unidad),
  ('p-cebolla', 't-mercado', 'Cebolla', 1100.0, 1.0, Medida.kilogramo),
  ('p-huevos', 't-mercado', 'Huevos', 2900.0, 1.0, Medida.docena),
  ('p-banano', 't-mercado', 'Banano', 90.0, 1.0, Medida.unidad),
  ('p-arroz', 't-super', 'Arroz', 1850.0, 2.0, Medida.kilogramo),
  ('p-frijoles', 't-super', 'Frijoles negros', 1300.0, 900.0, Medida.gramo),
  ('p-leche', 't-super', 'Leche', 1050.0, 1.0, Medida.litro),
  ('p-cafe', 't-super', 'Café molido', 3200.0, 500.0, Medida.gramo),
  ('p-aceite', 't-super', 'Aceite de girasol', 2600.0, 1.0, Medida.litro),
  ('p-pan', 't-panaderia', 'Pan baguette', 900.0, 1.0, Medida.unidad),
  ('p-galletas', 't-panaderia', 'Galletas de avena', 1600.0, 1.0, Medida.paquete),
  ('p-bombillo', 't-ferreteria', 'Bombillo LED', 1900.0, 1.0, Medida.unidad),
  ('p-cinta', 't-ferreteria', 'Cinta adhesiva', 750.0, 1.0, Medida.unidad),
];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await AppDatabase.abrir();
  if ((await TiendaDao(db).listar()).isEmpty) await _sembrar(db);
  await app.main();
}

Future<void> _sembrar(Database db) async {
  final ahora = DateTime.now();
  for (final t in _tiendas.entries) {
    await TiendaDao(db).insertar(Tienda(id: t.key, nombre: t.value, updatedAt: ahora));
  }
  final porId = {for (final x in _productos) x.$1: x};
  for (final (id, tienda, nombre, precio, cantidad, medida) in _productos) {
    await ProductoDao(db).insertar(Producto(
      id: id,
      tiendaId: tienda,
      nombre: nombre,
      precio: precio,
      cantidad: cantidad,
      medida: medida,
      updatedAt: ahora,
    ));
  }

  final compras = CompraDao(db);
  var n = 0;
  Future<void> compra(String id, DateTime cuando, double? presupuesto,
      List<(String, double, bool)> lineas, {bool finalizada = true}) async {
    await compras.insertarCompra(Compra(
      id: id,
      iniciadaEn: cuando,
      finalizadaEn: finalizada ? cuando.add(const Duration(hours: 1)) : null,
      presupuesto: presupuesto,
      updatedAt: cuando,
    ));
    for (final (producto, enLista, enCarrito) in lineas) {
      final x = porId[producto]!;
      await compras.insertarLinea(LineaCompra(
        id: 'l${n++}',
        compraId: id,
        productoId: x.$1,
        tiendaId: x.$2,
        tiendaNombre: _tiendas[x.$2]!,
        productoNombre: x.$3,
        precio: x.$4,
        cantidad: enLista,
        medida: x.$6,
        enCarrito: enCarrito,
        updatedAt: cuando,
      ));
    }
  }

  // Compras ya cerradas este mes, para que el historial y su calendario no salgan vacíos.
  // Si el mes acaba de empezar, quedan en el día 1: el libro abierto es el del año en curso.
  DateTime haceDias(int d, int hora) {
    final dia = ahora.subtract(Duration(days: d));
    final enMes = dia.month == ahora.month ? dia : DateTime(ahora.year, ahora.month, 1);
    return DateTime(enMes.year, enMes.month, enMes.day, hora);
  }

  await compra('c-demo-1', haceDias(12, 9), 25000, [
    ('p-arroz', 1, true), ('p-frijoles', 2, true), ('p-aceite', 1, true), ('p-leche', 4, true),
    ('p-cafe', 1, true),
  ]);
  await compra('c-demo-2', haceDias(6, 17), 12000, [
    ('p-tomate', 1.5, true), ('p-aguacate', 3, true), ('p-cebolla', 1, true), ('p-huevos', 1, true),
    ('p-pan', 2, true),
  ]);
  await compra('c-demo-3', haceDias(2, 11), null, [
    ('p-bombillo', 2, true), ('p-cinta', 1, true),
  ]);

  // La lista que se está armando, a medio recorrer.
  await compra('c-demo-en-curso', ahora, 30000, [
    ('p-tomate', 1.5, true), ('p-aguacate', 3, true), ('p-cebolla', 1, false), ('p-huevos', 1, false),
    ('p-banano', 6, true), ('p-arroz', 1, true), ('p-frijoles', 2, false), ('p-leche', 4, false),
    ('p-cafe', 1, true), ('p-pan', 2, false), ('p-galletas', 1, false),
  ], finalizada: false);

  final directorio = p.dirname(await AppDatabase.ruta());
  await LibroComprasService(directorio: directorio).recontarDias(db);
}
