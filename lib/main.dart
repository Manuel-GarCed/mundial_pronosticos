import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';

const String dominioInternoAuth = 'mundial.local';

final ValueNotifier<ThemeMode> temaApp = ValueNotifier(ThemeMode.light);

Future<void> cargarTemaGuardado() async {
  final prefs = await SharedPreferences.getInstance();
  final temaGuardado = prefs.getString('temaApp') ?? 'light';

  if (temaGuardado == 'dark') {
    temaApp.value = ThemeMode.dark;
  } else {
    temaApp.value = ThemeMode.light;
  }
}

Future<void> cambiarTemaApp(ThemeMode nuevoTema) async {
  temaApp.value = nuevoTema;

  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(
    'temaApp',
    nuevoTema == ThemeMode.dark ? 'dark' : 'light',
  );
}

String limpiarUsername(String valor) {
  return valor
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'\s+'), '')
      .replaceAll(RegExp(r'[^a-z0-9._-]'), '');
}

String construirEmailInterno(String username) {
  final limpio = limpiarUsername(username);
  return '$limpio@$dominioInternoAuth';
}

String obtenerEmailParaLogin(String valor) {
  final texto = valor.trim().toLowerCase();

  if (texto.contains('@')) {
    return texto;
  }

  return construirEmailInterno(texto);
}

String formatoDinero(num valor) {
  return '\$${valor.toDouble().toStringAsFixed(2)}';
}

final DateTime fechaInicialMundial = DateTime(2026, 6, 11);
final DateTime fechaMinimaMundial = DateTime(2026, 6, 1);
final DateTime fechaMaximaMundial = DateTime(2026, 7, 31);

String formatearFecha(DateTime fecha) {
  final year = fecha.year.toString().padLeft(4, '0');
  final month = fecha.month.toString().padLeft(2, '0');
  final day = fecha.day.toString().padLeft(2, '0');

  return '$year-$month-$day';
}

DateTime? parsearFecha(String texto) {
  try {
    final partes = texto.trim().split('-');

    if (partes.length != 3) {
      return null;
    }

    final year = int.parse(partes[0]);
    final month = int.parse(partes[1]);
    final day = int.parse(partes[2]);

    return DateTime(year, month, day);
  } catch (_) {
    return null;
  }
}

DateTime soloFecha(DateTime fecha) {
  return DateTime(fecha.year, fecha.month, fecha.day);
}

DateTime fechaDefaultMundial() {
  final hoy = soloFecha(DateTime.now());
  final inicio = soloFecha(fechaInicialMundial);
  final fin = soloFecha(fechaMaximaMundial);

  if (hoy.isBefore(inicio)) {
    return inicio;
  }

  if (hoy.isAfter(fin)) {
    return fin;
  }

  return hoy;
}

String fechaDefaultMundialTexto() {
  return formatearFecha(fechaDefaultMundial());
}

DateTime ahoraEcuador() {
  final ecuador = DateTime.now().toUtc().subtract(const Duration(hours: 5));

  return DateTime(
    ecuador.year,
    ecuador.month,
    ecuador.day,
    ecuador.hour,
    ecuador.minute,
    ecuador.second,
  );
}

DateTime? fechaHoraEcuadorDesdeTexto({
  required String fecha,
  required String hora,
}) {
  try {
    final partesFecha = fecha.trim().split('-');
    final partesHora = hora.trim().split(':');

    if (partesFecha.length != 3 || partesHora.length < 2) {
      return null;
    }

    final year = int.parse(partesFecha[0]);
    final month = int.parse(partesFecha[1]);
    final day = int.parse(partesFecha[2]);

    final hour = int.parse(partesHora[0]);
    final minute = int.parse(partesHora[1]);

    return DateTime(year, month, day, hour, minute);
  } catch (_) {
    return null;
  }
}

DateTime? fechaHoraPartidoEcuador(Map<String, dynamic> partido) {
  final fecha = partido['fecha']?.toString() ?? '';
  final hora = partido['hora']?.toString() ?? '';

  if (fecha.isEmpty || hora.isEmpty) {
    return null;
  }

  return fechaHoraEcuadorDesdeTexto(fecha: fecha, hora: hora);
}

DateTime? inicioPrimerPartidoDiaEcuador(DatosDiaPronostico datos) {
  final inicio1 = fechaHoraPartidoEcuador(datos.partido1);
  final inicio2 = fechaHoraPartidoEcuador(datos.partido2);

  final inicios = <DateTime>[
    if (inicio1 != null) inicio1,
    if (inicio2 != null) inicio2,
  ];

  if (inicios.isEmpty) {
    return null;
  }

  inicios.sort();

  return inicios.first;
}

DateTime? cierrePronosticoDiaEcuador(DatosDiaPronostico datos) {
  final inicioPrimerPartido = inicioPrimerPartidoDiaEcuador(datos);

  if (inicioPrimerPartido == null) {
    return null;
  }

  return inicioPrimerPartido.subtract(const Duration(hours: 1));
}

Duration? tiempoRestantePronostico(DatosDiaPronostico datos) {
  final cierre = cierrePronosticoDiaEcuador(datos);

  if (cierre == null) {
    return null;
  }

  return cierre.difference(ahoraEcuador());
}

bool pronosticoAbiertoPorTiempo(DatosDiaPronostico datos) {
  final restante = tiempoRestantePronostico(datos);

  if (restante == null) {
    return true;
  }

  return restante > Duration.zero;
}

String formatoContador(Duration duracion) {
  final d = duracion.isNegative ? Duration.zero : duracion;

  final dias = d.inDays;
  final horas = d.inHours.remainder(24);
  final minutos = d.inMinutes.remainder(60);
  final segundos = d.inSeconds.remainder(60);

  return '${dias.toString().padLeft(2, '0')}:'
      '${horas.toString().padLeft(2, '0')}:'
      '${minutos.toString().padLeft(2, '0')}:'
      '${segundos.toString().padLeft(2, '0')}';
}

String formatoFechaHoraEcuador(DateTime fecha) {
  final fechaTexto = formatearFecha(fecha);
  final horaTexto =
      '${fecha.hour.toString().padLeft(2, '0')}:${fecha.minute.toString().padLeft(2, '0')}';

  return '$fechaTexto $horaTexto';
}

class SelectorFechaNavegable extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final ValueChanged<String> onFechaCambiada;
  final bool permitirLimpiar;
  final DateTime? primeraFecha;
  final DateTime? ultimaFecha;

  const SelectorFechaNavegable({
    super.key,
    required this.controller,
    required this.label,
    required this.onFechaCambiada,
    this.permitirLimpiar = false,
    this.primeraFecha,
    this.ultimaFecha,
  });

  DateTime get fechaActual {
    return parsearFecha(controller.text) ?? fechaInicialMundial;
  }

  void aplicarFecha(DateTime fecha) {
    final primera = primeraFecha ?? fechaMinimaMundial;
    final ultima = ultimaFecha ?? fechaMaximaMundial;

    DateTime fechaAjustada = soloFecha(fecha);

    if (fechaAjustada.isBefore(soloFecha(primera))) {
      fechaAjustada = soloFecha(primera);
    }

    if (fechaAjustada.isAfter(soloFecha(ultima))) {
      fechaAjustada = soloFecha(ultima);
    }

    final texto = formatearFecha(fechaAjustada);
    controller.text = texto;
    onFechaCambiada(texto);
  }

  Future<void> abrirCalendario(BuildContext context) async {
    final seleccionada = await showDatePicker(
      context: context,
      initialDate: fechaActual,
      firstDate: primeraFecha ?? fechaMinimaMundial,
      lastDate: ultimaFecha ?? fechaMaximaMundial,
    );

    if (seleccionada == null) {
      return;
    }

    aplicarFecha(seleccionada);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton.filledTonal(
          tooltip: 'Día anterior',
          onPressed: () {
            aplicarFecha(fechaActual.subtract(const Duration(days: 1)));
          },
          icon: const Icon(Icons.chevron_left),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: controller,
            readOnly: true,
            onTap: () => abrirCalendario(context),
            decoration: InputDecoration(
              labelText: label,
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.calendar_month),
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filledTonal(
          tooltip: 'Abrir calendario',
          onPressed: () => abrirCalendario(context),
          icon: const Icon(Icons.calendar_month),
        ),
        const SizedBox(width: 8),
        IconButton.filledTonal(
          tooltip: 'Día siguiente',
          onPressed: () {
            aplicarFecha(fechaActual.add(const Duration(days: 1)));
          },
          icon: const Icon(Icons.chevron_right),
        ),
        if (permitirLimpiar) ...[
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Limpiar fecha',
            onPressed: () {
              controller.clear();
              onFechaCambiada('');
            },
            icon: const Icon(Icons.clear),
          ),
        ],
      ],
    );
  }
}

class AppEstilos {
  static bool esOscuro(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark;
  }

  static Color fondo(BuildContext context) {
    return esOscuro(context)
        ? const Color(0xFF0B0F0C)
        : const Color(0xFFF5F7FA);
  }

  static Color tarjeta(BuildContext context) {
    return esOscuro(context) ? const Color(0xFF171C18) : Colors.white;
  }

  static Color tarjetaSuave(BuildContext context) {
    return esOscuro(context) ? const Color(0xFF1D2A1F) : Colors.green.shade50;
  }

  static Color tarjetaAdvertencia(BuildContext context) {
    return esOscuro(context) ? const Color(0xFF2A2315) : Colors.orange.shade50;
  }

  static Color textoPrincipal(BuildContext context) {
    return esOscuro(context) ? Colors.white : Colors.black87;
  }

  static Color textoSecundario(BuildContext context) {
    return esOscuro(context) ? Colors.white70 : Colors.black54;
  }

  static Color borde(BuildContext context) {
    return esOscuro(context) ? Colors.white24 : Colors.black12;
  }

  static Color verdePrincipal(BuildContext context) {
    return esOscuro(context) ? const Color(0xFF55C667) : Colors.green.shade700;
  }

  static BoxDecoration cajaMensaje(
    BuildContext context, {
    required bool exito,
  }) {
    return BoxDecoration(
      color: exito ? tarjetaSuave(context) : tarjetaAdvertencia(context),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: exito
            ? verdePrincipal(context).withOpacity(0.35)
            : Colors.orange.withOpacity(0.35),
      ),
    );
  }

  static TextStyle tituloPantalla(BuildContext context) {
    return TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.bold,
      color: textoPrincipal(context),
    );
  }

  static TextStyle tituloTarjeta(BuildContext context) {
    return TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.bold,
      color: textoPrincipal(context),
    );
  }

  static TextStyle textoNormal(BuildContext context) {
    return TextStyle(color: textoPrincipal(context));
  }

  static TextStyle textoSecundarioStyle(BuildContext context) {
    return TextStyle(color: textoSecundario(context));
  }
}

Future<String> obtenerEmailAuthParaLogin(String valor) async {
  final texto = valor.trim().toLowerCase();

  if (texto.contains('@')) {
    return texto;
  }

  final username = limpiarUsername(texto);

  final usernameDoc = await FirebaseFirestore.instance
      .collection('usernames')
      .doc(username)
      .get();

  if (usernameDoc.exists) {
    final data = usernameDoc.data();
    final authEmail = data?['authEmail']?.toString();

    if (authEmail != null && authEmail.isNotEmpty) {
      return authEmail;
    }
  }

  return construirEmailInterno(username);
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await cargarTemaGuardado();

  runApp(const MundialPronosticosApp());
}

class MundialPronosticosApp extends StatelessWidget {
  const MundialPronosticosApp({super.key});

  ThemeData temaClaro() {
    return ThemeData(
      colorSchemeSeed: Colors.green,
      brightness: Brightness.light,
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFFF5F7FA),
      cardTheme: CardThemeData(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    );
  }

  ThemeData temaOscuro() {
    const fondoOscuro = Color(0xFF0B0F0C);
    const tarjetaOscura = Color(0xFF171C18);
    const verdePrincipal = Color(0xFF3FA34D);

    return ThemeData(
      colorSchemeSeed: verdePrincipal,
      brightness: Brightness.dark,
      useMaterial3: true,
      scaffoldBackgroundColor: fondoOscuro,
      cardColor: tarjetaOscura,
      appBarTheme: const AppBarTheme(
        backgroundColor: fondoOscuro,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: tarjetaOscura,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: tarjetaOscura,
        indicatorColor: Colors.white.withOpacity(0.12),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            );
          }

          return const TextStyle(color: Colors.white70);
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: Colors.white);
          }

          return const IconThemeData(color: Colors.white70);
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: verdePrincipal,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: Colors.white),
        bodyMedium: TextStyle(color: Colors.white),
        bodySmall: TextStyle(color: Colors.white70),
        titleLarge: TextStyle(color: Colors.white),
        titleMedium: TextStyle(color: Colors.white),
        titleSmall: TextStyle(color: Colors.white),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF101511),
        labelStyle: const TextStyle(color: Colors.white70),
        hintStyle: const TextStyle(color: Colors.white38),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.white24),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.white10),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF55C667), width: 1.5),
        ),
      ),
      dividerTheme: const DividerThemeData(color: Colors.white12),
      listTileTheme: const ListTileThemeData(
        textColor: Colors.white,
        iconColor: Colors.white70,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: temaApp,
      builder: (context, modoTema, _) {
        return MaterialApp(
          title: 'Mundial Pronósticos 2026',
          debugShowCheckedModeBanner: false,
          themeMode: modoTema,
          theme: temaClaro(),
          darkTheme: temaOscuro(),
          home: const AuthWrapper(),
        );
      },
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  Future<Map<String, dynamic>?> _obtenerDatosUsuario(String uid) async {
    final doc = await FirebaseFirestore.instance
        .collection('usuarios')
        .doc(uid)
        .get();

    if (!doc.exists) {
      return null;
    }

    return doc.data();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const PantallaCarga();
        }

        final user = snapshot.data;

        if (user == null) {
          return const LoginPage();
        }

        return FutureBuilder<Map<String, dynamic>?>(
          future: _obtenerDatosUsuario(user.uid),
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState == ConnectionState.waiting) {
              return const PantallaCarga();
            }

            if (userSnapshot.hasError) {
              return ErrorFirestorePage(mensaje: userSnapshot.error.toString());
            }

            if (!userSnapshot.hasData || userSnapshot.data == null) {
              return UsuarioNoRegistradoPage(uid: user.uid);
            }

            final datos = userSnapshot.data!;
            final activo = datos['activo'] == true;

            if (!activo) {
              return const UsuarioInactivoPage();
            }

            return MainShellPage(
              uid: user.uid,
              nombre: datos['nombre'] ?? 'Usuario',
              email: datos['email'] ?? user.email ?? '',
              rol: datos['rol'] ?? 'jugador',
              puntosActuales: datos['puntosActuales'] ?? 0,
            );
          },
        );
      },
    );
  }
}

class PantallaCarga extends StatelessWidget {
  const PantallaCarga({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

String obtenerUrlBandera(String codigo) {
  final limpio = codigo.trim().toLowerCase();

  if (limpio.isEmpty) {
    return '';
  }

  return 'https://flagcdn.com/w40/$limpio.png';
}

class EquipoConBandera extends StatelessWidget {
  final String nombre;
  final String codigo;
  final String? banderaUrl;
  final double fontSize;
  final FontWeight fontWeight;

  const EquipoConBandera({
    super.key,
    required this.nombre,
    required this.codigo,
    this.banderaUrl,
    this.fontSize = 16,
    this.fontWeight = FontWeight.normal,
  });

  @override
  Widget build(BuildContext context) {
    final url = banderaUrl?.isNotEmpty == true
        ? banderaUrl!
        : obtenerUrlBandera(codigo);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (url.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: Image.network(
              url,
              width: 28,
              height: 20,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(Icons.flag, size: 20, color: Colors.grey);
              },
            ),
          ),
        if (url.isNotEmpty) const SizedBox(width: 8),
        Flexible(
          child: Text(
            nombre,
            style: TextStyle(fontSize: fontSize, fontWeight: fontWeight),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class PartidoConBanderas extends StatelessWidget {
  final Map<String, dynamic> partido;
  final double fontSize;

  const PartidoConBanderas({
    super.key,
    required this.partido,
    this.fontSize = 16,
  });

  @override
  Widget build(BuildContext context) {
    final equipoLocal = partido['equipoLocal']?.toString() ?? 'Local';
    final equipoVisitante =
        partido['equipoVisitante']?.toString() ?? 'Visitante';

    final codigoLocal = partido['codigoLocal']?.toString() ?? '';
    final codigoVisitante = partido['codigoVisitante']?.toString() ?? '';

    final banderaLocalUrl = partido['banderaLocalUrl']?.toString();
    final banderaVisitanteUrl = partido['banderaVisitanteUrl']?.toString();

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 6,
      children: [
        EquipoConBandera(
          nombre: equipoLocal,
          codigo: codigoLocal,
          banderaUrl: banderaLocalUrl,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
        ),
        Text(
          'vs',
          style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold),
        ),
        EquipoConBandera(
          nombre: equipoVisitante,
          codigo: codigoVisitante,
          banderaUrl: banderaVisitanteUrl,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
        ),
      ],
    );
  }
}

class PartidoGuardadoConBanderas extends StatelessWidget {
  final Map<String, dynamic> data;
  final String prefijo;
  final double fontSize;

  const PartidoGuardadoConBanderas({
    super.key,
    required this.data,
    required this.prefijo,
    this.fontSize = 16,
  });

  @override
  Widget build(BuildContext context) {
    final local = data['${prefijo}Local']?.toString() ?? '';
    final visitante = data['${prefijo}Visitante']?.toString() ?? '';

    final codigoLocal = data['${prefijo}CodigoLocal']?.toString() ?? '';
    final codigoVisitante = data['${prefijo}CodigoVisitante']?.toString() ?? '';

    final banderaLocalUrl = data['${prefijo}BanderaLocalUrl']?.toString();
    final banderaVisitanteUrl = data['${prefijo}BanderaVisitanteUrl']
        ?.toString();

    final nombreFallback = data['${prefijo}Nombre']?.toString() ?? 'Partido';

    if (local.isEmpty || visitante.isEmpty) {
      return Text(
        nombreFallback,
        style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold),
      );
    }

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 6,
      children: [
        EquipoConBandera(
          nombre: local,
          codigo: codigoLocal,
          banderaUrl: banderaLocalUrl,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
        ),
        Text(
          'vs',
          style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold),
        ),
        EquipoConBandera(
          nombre: visitante,
          codigo: codigoVisitante,
          banderaUrl: banderaVisitanteUrl,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
        ),
      ],
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();

  bool cargando = false;
  String? error;

  Future<void> iniciarSesion() async {
    setState(() {
      cargando = true;
      error = null;
    });

    try {
      final authEmail = await obtenerEmailAuthParaLogin(
        usernameController.text,
      );

      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: authEmail,
        password: passwordController.text.trim(),
      );
    } on FirebaseAuthException catch (e) {
      setState(() {
        error = _traducirErrorFirebase(e.code);
      });
    } catch (e) {
      setState(() {
        error = 'Ocurrió un error inesperado.';
      });
    } finally {
      if (mounted) {
        setState(() {
          cargando = false;
        });
      }
    }
  }

  String _traducirErrorFirebase(String code) {
    switch (code) {
      case 'invalid-email':
        return 'El correo ingresado no es válido.';
      case 'user-disabled':
        return 'Este usuario está deshabilitado.';
      case 'user-not-found':
        return 'No existe una cuenta con este correo.';
      case 'wrong-password':
        return 'La contraseña es incorrecta.';
      case 'invalid-credential':
        return 'Correo o contraseña incorrectos.';
      case 'operation-not-allowed':
        return 'El inicio de sesión por correo no está activado en Firebase.';
      default:
        return 'No se pudo iniciar sesión. Código: $code';
    }
  }

  @override
  void dispose() {
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final verde = AppEstilos.verdePrincipal(context);

    return Scaffold(
      backgroundColor: AppEstilos.fondo(context),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              color: AppEstilos.tarjeta(context),
              elevation: AppEstilos.esOscuro(context) ? 8 : 4,
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.sports_soccer, size: 64, color: verde),
                    const SizedBox(height: 18),
                    Text(
                      'Mundial Pronósticos 2026',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppEstilos.textoPrincipal(context),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Inicia sesión con la cuenta asignada',
                      textAlign: TextAlign.center,
                      style: AppEstilos.textoNormal(context),
                    ),
                    const SizedBox(height: 26),

                    TextField(
                      controller: usernameController,
                      keyboardType: TextInputType.text,
                      decoration: const InputDecoration(
                        labelText: 'Usuario o correo',
                        prefixIcon: Icon(Icons.account_circle),
                      ),
                    ),

                    const SizedBox(height: 16),

                    TextField(
                      controller: passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Contraseña',
                        prefixIcon: Icon(Icons.lock),
                      ),
                    ),

                    if (error != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppEstilos.esOscuro(context)
                              ? const Color(0xFF2A1515)
                              : Colors.red.shade50,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: Colors.redAccent.withOpacity(0.35),
                          ),
                        ),
                        child: Text(
                          error!,
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),

                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: cargando ? null : iniciarSesion,
                        child: cargando
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Ingresar'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MainShellPage extends StatefulWidget {
  final String uid;
  final String nombre;
  final String email;
  final String rol;
  final int puntosActuales;

  const MainShellPage({
    super.key,
    required this.uid,
    required this.nombre,
    required this.email,
    required this.rol,
    required this.puntosActuales,
  });

  @override
  State<MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<MainShellPage> {
  int indiceActual = 0;

  final GlobalKey<_PronosticoDelDiaPageState> pronosticoPageKey =
      GlobalKey<_PronosticoDelDiaPageState>();

  void cambiarPestana(int indice) {
    final saliendoDePartidos = indiceActual == 1 && indice != 1;

    if (saliendoDePartidos) {
      pronosticoPageKey.currentState?.restaurarModoLecturaPronostico();
    }

    setState(() {
      indiceActual = indice;
    });
  }

  bool get esAdmin =>
      widget.rol == 'administrador' || widget.rol == 'desarrollador';

  bool get esDesarrollador => widget.rol == 'desarrollador';

  @override
  Widget build(BuildContext context) {
    final paginas = [
      InicioDashboardPage(
        uid: widget.uid,
        nombre: widget.nombre,
        email: widget.email,
        rol: widget.rol,
        puntosActuales: widget.puntosActuales,
        onIrPartidos: () => cambiarPestana(1),
        onIrRanking: () => cambiarPestana(2),
        onIrMas: () => cambiarPestana(3),
      ),
      PronosticoDelDiaPage(
        key: pronosticoPageKey,
        uid: widget.uid,
        nombre: widget.nombre,
        email: widget.email,
      ),
      const TablaPosicionesPage(),
      MasPage(uid: widget.uid, rol: widget.rol),
    ];

    return Scaffold(
      body: paginas[indiceActual],
      bottomNavigationBar: NavigationBar(
        selectedIndex: indiceActual,
        onDestinationSelected: cambiarPestana,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.sports_soccer_outlined),
            selectedIcon: Icon(Icons.sports_soccer),
            label: 'Partidos',
          ),
          NavigationDestination(
            icon: Icon(Icons.leaderboard_outlined),
            selectedIcon: Icon(Icons.leaderboard),
            label: 'Ranking',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu),
            selectedIcon: Icon(Icons.menu_open),
            label: 'Más',
          ),
        ],
      ),
    );
  }
}

class InicioDashboardPage extends StatelessWidget {
  final String uid;
  final String nombre;
  final String email;
  final String rol;
  final int puntosActuales;
  final VoidCallback onIrPartidos;
  final VoidCallback onIrRanking;
  final VoidCallback onIrMas;

  const InicioDashboardPage({
    super.key,
    required this.uid,
    required this.nombre,
    required this.email,
    required this.rol,
    required this.puntosActuales,
    required this.onIrPartidos,
    required this.onIrRanking,
    required this.onIrMas,
  });

  bool get esAdmin => rol == 'administrador' || rol == 'desarrollador';
  bool get esDesarrollador => rol == 'desarrollador';

  String nombreRol(String valor) {
    switch (valor) {
      case 'jugador':
        return 'Jugador';
      case 'administrador':
        return 'Administrador';
      case 'desarrollador':
        return 'Desarrollador';
      default:
        return valor;
    }
  }

  double calcularFondoDisponible(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    double total = 0;

    for (final doc in docs) {
      final data = doc.data();
      total += (data['montoDisponible'] as num?)?.toDouble() ?? 0;
    }

    return total;
  }

  Widget tarjetaResumen({
    required BuildContext context,
    required IconData icono,
    required String titulo,
    required String valor,
    required Color color,
  }) {
    return Expanded(
      child: Card(
        color: AppEstilos.tarjeta(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: color.withOpacity(0.14),
                child: Icon(icono, color: color, size: 21),
              ),
              const SizedBox(height: 14),
              Text(
                titulo,
                style: TextStyle(
                  fontSize: 13,
                  color: AppEstilos.textoSecundario(context),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                valor,
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: AppEstilos.textoPrincipal(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget accesoRapido({
    required BuildContext context,
    required IconData icono,
    required String titulo,
    required String subtitulo,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Card(
        color: AppEstilos.tarjeta(context),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  icono,
                  size: 28,
                  color: AppEstilos.verdePrincipal(context),
                ),
                const SizedBox(height: 12),
                Text(
                  titulo,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppEstilos.textoPrincipal(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitulo,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppEstilos.textoSecundario(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget itemPanel({
    required BuildContext context,
    required IconData icono,
    required String titulo,
    required String subtitulo,
    required VoidCallback onTap,
    Color? color,
  }) {
    final colorIcono = color ?? AppEstilos.verdePrincipal(context);

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: colorIcono.withOpacity(0.14),
        child: Icon(icono, color: colorIcono),
      ),
      title: Text(
        titulo,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: AppEstilos.textoPrincipal(context),
        ),
      ),
      subtitle: Text(
        subtitulo,
        style: TextStyle(color: AppEstilos.textoSecundario(context)),
      ),
      trailing: Icon(
        Icons.chevron_right,
        color: AppEstilos.textoSecundario(context),
      ),
      onTap: onTap,
    );
  }

  Widget tituloSeccion(BuildContext context, String texto, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        texto,
        style: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.bold,
          color: color ?? AppEstilos.textoPrincipal(context),
        ),
      ),
    );
  }

  Widget tarjetaPartidosDelDia(BuildContext context) {
    return Card(
      color: AppEstilos.tarjetaSuave(context),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.sports_soccer,
              color: AppEstilos.verdePrincipal(context),
              size: 32,
            ),
            const SizedBox(height: 12),
            Text(
              'Partidos del día',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppEstilos.textoPrincipal(context),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Revisa los partidos seleccionados y registra o edita tu pronóstico.',
              style: TextStyle(color: AppEstilos.textoSecundario(context)),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton.icon(
                onPressed: onIrPartidos,
                icon: const Icon(Icons.sports_soccer),
                label: const Text('Ir a pronosticar'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget panelAdministrativo(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        tituloSeccion(context, 'Panel administrativo'),
        Card(
          color: AppEstilos.tarjeta(context),
          child: Column(
            children: [
              itemPanel(
                context: context,
                icono: Icons.add,
                titulo: 'Seleccionar partidos',
                subtitulo: 'Elegir los 2 partidos del día',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SeleccionarPartidosPage(adminUid: uid),
                    ),
                  );
                },
              ),
              const Divider(height: 1),
              itemPanel(
                context: context,
                icono: Icons.fact_check,
                titulo: 'Registrar resultados',
                subtitulo: 'Ingresar marcadores reales y calcular puntos',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RegistrarResultadosPage(adminUid: uid),
                    ),
                  );
                },
              ),
              const Divider(height: 1),
              itemPanel(
                context: context,
                icono: Icons.attach_money,
                titulo: 'Registrar abonos',
                subtitulo: 'Cargar saldo a jugadores',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RegistrarAbonoPage(adminUid: uid),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget panelDesarrollador(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        tituloSeccion(context, 'Desarrollador', color: Colors.redAccent),
        Card(
          color: AppEstilos.tarjeta(context),
          child: itemPanel(
            context: context,
            icono: Icons.admin_panel_settings,
            titulo: 'Herramientas avanzadas',
            subtitulo: 'Usuarios, limpieza de pruebas y configuración',
            color: Colors.redAccent,
            onTap: onIrMas,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final verde = AppEstilos.verdePrincipal(context);

    return Scaffold(
      backgroundColor: AppEstilos.fondo(context),
      appBar: AppBar(
        title: const Text('Inicio'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('usuarios')
            .doc(uid)
            .snapshots(),
        builder: (context, usuarioSnapshot) {
          final usuarioData = usuarioSnapshot.data?.data();

          final puntos =
              (usuarioData?['puntosActuales'] as num?)?.toInt() ??
              puntosActuales;

          final saldo =
              (usuarioData?['saldoDisponible'] as num?)?.toDouble() ?? 0;

          final totalPremios =
              (usuarioData?['totalPremiosGanados'] as num?)?.toDouble() ?? 0;

          return FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
            future: FirebaseFirestore.instance.collection('fondos_dia').get(),
            builder: (context, fondoSnapshot) {
              final fondos = fondoSnapshot.data?.docs ?? [];
              final fondoDisponible = calcularFondoDisponible(fondos);

              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'Hola, $nombre 👋',
                    style: AppEstilos.tituloPantalla(context),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: AppEstilos.tarjetaSuave(context),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          nombreRol(rol),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: verde,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  Row(
                    children: [
                      tarjetaResumen(
                        context: context,
                        icono: Icons.emoji_events,
                        titulo: 'Puntos',
                        valor: '$puntos pts',
                        color: Colors.amber.shade700,
                      ),
                      const SizedBox(width: 10),
                      tarjetaResumen(
                        context: context,
                        icono: Icons.account_balance_wallet,
                        titulo: 'Saldo',
                        valor: formatoDinero(saldo),
                        color: verde,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      tarjetaResumen(
                        context: context,
                        icono: Icons.savings,
                        titulo: 'Fondo',
                        valor: formatoDinero(fondoDisponible),
                        color: verde,
                      ),
                      const SizedBox(width: 10),
                      tarjetaResumen(
                        context: context,
                        icono: Icons.payments,
                        titulo: 'Premios',
                        valor: formatoDinero(totalPremios),
                        color: Colors.blueGrey,
                      ),
                    ],
                  ),

                  const SizedBox(height: 22),
                  tarjetaPartidosDelDia(context),

                  const SizedBox(height: 24),
                  tituloSeccion(context, 'Accesos rápidos'),
                  Row(
                    children: [
                      accesoRapido(
                        context: context,
                        icono: Icons.leaderboard,
                        titulo: 'Ranking',
                        subtitulo: 'Tabla actual',
                        onTap: onIrRanking,
                      ),
                      const SizedBox(width: 10),
                      accesoRapido(
                        context: context,
                        icono: Icons.history,
                        titulo: 'Histórico',
                        subtitulo: 'Días jugados',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const HistoricoPage(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      accesoRapido(
                        context: context,
                        icono: Icons.savings,
                        titulo: 'Fondo',
                        subtitulo: 'Acumulado',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const FondoAcumuladoPage(),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 10),
                      accesoRapido(
                        context: context,
                        icono: Icons.menu,
                        titulo: 'Más',
                        subtitulo: 'Opciones',
                        onTap: onIrMas,
                      ),
                    ],
                  ),

                  if (esAdmin) ...[
                    const SizedBox(height: 26),
                    panelAdministrativo(context),
                  ],

                  if (esDesarrollador) ...[
                    const SizedBox(height: 26),
                    panelDesarrollador(context),
                  ],

                  const SizedBox(height: 20),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class MasPage extends StatelessWidget {
  final String uid;
  final String rol;

  const MasPage({super.key, required this.uid, required this.rol});

  bool get esAdmin => rol == 'administrador' || rol == 'desarrollador';
  bool get esDesarrollador => rol == 'desarrollador';

  Widget tituloSeccion(BuildContext context, String texto, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10, top: 18),
      child: Text(
        texto,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: color ?? AppEstilos.textoPrincipal(context),
        ),
      ),
    );
  }

  Widget itemMenu({
    required BuildContext context,
    required IconData icono,
    required String titulo,
    required String subtitulo,
    required VoidCallback onTap,
    Color? color,
  }) {
    final colorIcono = color ?? AppEstilos.verdePrincipal(context);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: CircleAvatar(
        radius: 22,
        backgroundColor: colorIcono.withOpacity(0.14),
        child: Icon(icono, color: colorIcono),
      ),
      title: Text(
        titulo,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: AppEstilos.textoPrincipal(context),
        ),
      ),
      subtitle: Text(
        subtitulo,
        style: TextStyle(color: AppEstilos.textoSecundario(context)),
      ),
      trailing: Icon(
        Icons.chevron_right,
        color: AppEstilos.textoSecundario(context),
      ),
      onTap: onTap,
    );
  }

  Widget tarjetaSeccion({
    required BuildContext context,
    required List<Widget> children,
  }) {
    return Card(
      color: AppEstilos.tarjeta(context),
      child: Column(children: children),
    );
  }

  Widget divisor() {
    return const Divider(height: 1);
  }

  @override
  Widget build(BuildContext context) {
    final modoOscuroActual = temaApp.value == ThemeMode.dark;

    return Scaffold(
      backgroundColor: AppEstilos.fondo(context),
      appBar: AppBar(title: const Text('Más')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          tituloSeccion(context, 'Apariencia'),
          Card(
            color: AppEstilos.tarjeta(context),
            child: ValueListenableBuilder<ThemeMode>(
              valueListenable: temaApp,
              builder: (context, modoTema, _) {
                final modoOscuro = modoTema == ThemeMode.dark;

                return SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  secondary: CircleAvatar(
                    radius: 22,
                    backgroundColor: AppEstilos.verdePrincipal(
                      context,
                    ).withOpacity(0.14),
                    child: Icon(
                      modoOscuro ? Icons.dark_mode : Icons.light_mode,
                      color: AppEstilos.verdePrincipal(context),
                    ),
                  ),
                  title: Text(
                    'Modo oscuro',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppEstilos.textoPrincipal(context),
                    ),
                  ),
                  subtitle: Text(
                    modoOscuro
                        ? 'Estilo oscuro activado'
                        : 'Usando la versión clara actual',
                    style: TextStyle(
                      color: AppEstilos.textoSecundario(context),
                    ),
                  ),
                  value: modoOscuro,
                  onChanged: (activo) {
                    cambiarTemaApp(activo ? ThemeMode.dark : ThemeMode.light);
                  },
                );
              },
            ),
          ),

          tituloSeccion(context, 'General'),
          tarjetaSeccion(
            context: context,
            children: [
              itemMenu(
                context: context,
                icono: Icons.history,
                titulo: 'Histórico',
                subtitulo: 'Resultados y pronósticos por día',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const HistoricoPage()),
                  );
                },
              ),
              divisor(),
              itemMenu(
                context: context,
                icono: Icons.savings,
                titulo: 'Fondo acumulado',
                subtitulo: 'Montos por día y premios entregados',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const FondoAcumuladoPage(),
                    ),
                  );
                },
              ),
              divisor(),
              itemMenu(
                context: context,
                icono: Icons.payments,
                titulo: 'Premios cobrados',
                subtitulo: 'Dinero ganado por cada participante',
                color: Colors.amber.shade700,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const PremiosCobradosPage(),
                    ),
                  );
                },
              ),
            ],
          ),

          if (esAdmin) ...[
            tituloSeccion(context, 'Administración'),
            tarjetaSeccion(
              context: context,
              children: [
                itemMenu(
                  context: context,
                  icono: Icons.add,
                  titulo: 'Seleccionar partidos',
                  subtitulo: 'Elegir los 2 partidos del día',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SeleccionarPartidosPage(adminUid: uid),
                      ),
                    );
                  },
                ),
                divisor(),
                itemMenu(
                  context: context,
                  icono: Icons.fact_check,
                  titulo: 'Registrar resultados',
                  subtitulo: 'Guardar marcadores reales y calcular puntos',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RegistrarResultadosPage(adminUid: uid),
                      ),
                    );
                  },
                ),
                divisor(),
                itemMenu(
                  context: context,
                  icono: Icons.attach_money,
                  titulo: 'Registrar abonos',
                  subtitulo: 'Cargar saldo a los participantes',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => RegistrarAbonoPage(adminUid: uid),
                      ),
                    );
                  },
                ),
              ],
            ),
            divisor(),
            itemMenu(
              context: context,
              icono: Icons.emoji_events,
              titulo: 'Cierre final por ranking',
              subtitulo: 'Simular y repartir el fondo según la tabla de puntos',
              color: Colors.amber.shade700,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CierreFinalRankingPage(adminUid: uid),
                  ),
                );
              },
            ),
          ],

          if (esDesarrollador) ...[
            tituloSeccion(context, 'Desarrollador', color: Colors.redAccent),
            tarjetaSeccion(
              context: context,
              children: [
                itemMenu(
                  context: context,
                  icono: Icons.person_add,
                  titulo: 'Registrar usuario',
                  subtitulo: 'Crear jugador, administrador o desarrollador',
                  color: Colors.blueGrey,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            RegistrarJugadorPage(desarrolladorUid: uid),
                      ),
                    );
                  },
                ),
                divisor(),
                itemMenu(
                  context: context,
                  icono: Icons.manage_accounts,
                  titulo: 'Administrar usuarios',
                  subtitulo: 'Editar usuarios, roles y estado',
                  color: Colors.indigoAccent,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            GestionUsuariosPage(desarrolladorUid: uid),
                      ),
                    );
                  },
                ),
                divisor(),
                itemMenu(
                  context: context,
                  icono: Icons.warning,
                  titulo: 'Herramientas de prueba',
                  subtitulo: 'Eliminar datos de prueba y reiniciar ciclos',
                  color: Colors.redAccent,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => HerramientasDesarrolladorPage(uid: uid),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],

          tituloSeccion(context, 'Sesión'),
          tarjetaSeccion(
            context: context,
            children: [
              itemMenu(
                context: context,
                icono: Icons.logout,
                titulo: 'Cerrar sesión',
                subtitulo: 'Salir de esta cuenta',
                color: Colors.redAccent,
                onTap: () async {
                  await FirebaseAuth.instance.signOut();
                },
              ),
            ],
          ),

          const SizedBox(height: 24),
          Center(
            child: Text(
              modoOscuroActual ? 'Modo oscuro activo' : 'Modo claro activo',
              style: TextStyle(color: AppEstilos.textoSecundario(context)),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  final String uid;
  final String nombre;
  final String email;
  final String rol;
  final int puntosActuales;

  const HomePage({
    super.key,
    required this.uid,
    required this.nombre,
    required this.email,
    required this.rol,
    required this.puntosActuales,
  });

  bool get esAdmin => rol == 'administrador' || rol == 'desarrollador';
  bool get esDesarrollador => rol == 'desarrollador';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pronósticos Mundial 2026'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bienvenido, $nombre',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text('Correo interno: $email'),
                          Text('Rol: $rol'),
                          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                            stream: FirebaseFirestore.instance
                                .collection('usuarios')
                                .doc(uid)
                                .snapshots(),
                            builder: (context, snapshot) {
                              final data = snapshot.data?.data();

                              final puntos =
                                  (data?['puntosActuales'] as num?)?.toInt() ??
                                  puntosActuales;

                              final saldo =
                                  (data?['saldoDisponible'] as num?)
                                      ?.toDouble() ??
                                  0;
                              final totalAbonado =
                                  (data?['totalAbonado'] as num?)?.toDouble() ??
                                  0;
                              final totalGastado =
                                  (data?['totalGastado'] as num?)?.toDouble() ??
                                  0;
                              final totalPremios =
                                  (data?['totalPremiosGanados'] as num?)
                                      ?.toDouble() ??
                                  0;

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Puntos actuales: $puntos'),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Saldo disponible: ${formatoDinero(saldo)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green,
                                    ),
                                  ),
                                  Text(
                                    'Total abonado: ${formatoDinero(totalAbonado)}',
                                  ),
                                  Text(
                                    'Total gastado: ${formatoDinero(totalGastado)}',
                                  ),
                                  Text(
                                    'Premios ganados: ${formatoDinero(totalPremios)}',
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PronosticoDelDiaPage(
                            uid: uid,
                            nombre: nombre,
                            email: email,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.sports_soccer),
                    label: const Text('Ver partidos del día'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TablaPosicionesPage(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.leaderboard),
                    label: const Text('Ver tabla de posiciones'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const HistoricoPage(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.history),
                    label: const Text('Ver histórico'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const FondoAcumuladoPage(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.savings),
                    label: const Text('Ver fondo acumulado'),
                  ),
                  if (esAdmin) ...[
                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 12),
                    const Text(
                      'Panel de administración',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                SeleccionarPartidosPage(adminUid: uid),
                          ),
                        );
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Seleccionar partidos del día'),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                RegistrarResultadosPage(adminUid: uid),
                          ),
                        );
                      },
                      icon: const Icon(Icons.edit),
                      label: const Text('Registrar resultados reales'),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RegistrarAbonoPage(adminUid: uid),
                          ),
                        );
                      },
                      icon: const Icon(Icons.attach_money),
                      label: const Text('Registrar abonos'),
                    ),
                    if (esDesarrollador) ...[
                      const SizedBox(height: 24),
                      const Divider(),
                      const SizedBox(height: 12),
                      const Text(
                        'Herramientas de desarrollador',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.blueGrey,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  RegistrarJugadorPage(desarrolladorUid: uid),
                            ),
                          );
                        },
                        icon: const Icon(Icons.person_add),
                        label: const Text('Registrar usuario'),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.indigo,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  GestionUsuariosPage(desarrolladorUid: uid),
                            ),
                          );
                        },
                        icon: const Icon(Icons.manage_accounts),
                        label: const Text('Administrar usuarios'),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  HerramientasDesarrolladorPage(uid: uid),
                            ),
                          );
                        },
                        icon: const Icon(Icons.warning),
                        label: const Text('Abrir herramientas de prueba'),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class UsuarioNoRegistradoPage extends StatelessWidget {
  final String uid;

  const UsuarioNoRegistradoPage({super.key, required this.uid});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Usuario no registrado'),
        actions: [
          IconButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Tu cuenta existe en Authentication, pero no tiene documento en Firestore.\n\n'
            'Crea un documento en la colección usuarios con este UID:\n\n$uid',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

class ErrorFirestorePage extends StatelessWidget {
  final String mensaje;

  const ErrorFirestorePage({super.key, required this.mensaje});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Error de Firestore'),
        actions: [
          IconButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'No se pudo leer la información del usuario.\n\n'
            'Esto puede pasar por reglas de seguridad, conexión o configuración de Firebase.\n\n'
            'Detalle:\n$mensaje',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

class UsuarioInactivoPage extends StatelessWidget {
  const UsuarioInactivoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Usuario inactivo'),
        actions: [
          IconButton(
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Tu cuenta está inactiva. Contacta al administrador.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

class SeleccionarPartidosPage extends StatefulWidget {
  final String adminUid;

  const SeleccionarPartidosPage({super.key, required this.adminUid});

  @override
  State<SeleccionarPartidosPage> createState() =>
      _SeleccionarPartidosPageState();
}

class _SeleccionarPartidosPageState extends State<SeleccionarPartidosPage> {
  final fechaController = TextEditingController(
    text: fechaDefaultMundialTexto(),
  );
  final Set<String> partidosSeleccionados = {};

  bool guardando = false;
  String? mensaje;

  bool cargandoEstadoDia = false;
  bool diaConResultadoRegistrado = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      cargarEstadoSeleccionDia();
    });
  }

  @override
  void dispose() {
    fechaController.dispose();
    super.dispose();
  }

  Future<void> cargarEstadoSeleccionDia() async {
    final fecha = fechaController.text.trim();

    if (fecha.isEmpty) {
      return;
    }

    setState(() {
      cargandoEstadoDia = true;
      mensaje = null;
    });

    try {
      final firestore = FirebaseFirestore.instance;

      final diaDoc = await firestore
          .collection('dias_pronostico')
          .doc(fecha)
          .get();

      final resultadoDoc = await firestore
          .collection('resultados')
          .doc(fecha)
          .get();

      final seleccionGuardada = <String>{};

      if (diaDoc.exists) {
        final data = diaDoc.data() ?? {};

        final partido1Id = data['partido1Id']?.toString() ?? '';
        final partido2Id = data['partido2Id']?.toString() ?? '';

        if (partido1Id.isNotEmpty) {
          seleccionGuardada.add(partido1Id);
        }

        if (partido2Id.isNotEmpty) {
          seleccionGuardada.add(partido2Id);
        }
      }

      if (!mounted) return;

      setState(() {
        partidosSeleccionados
          ..clear()
          ..addAll(seleccionGuardada);

        diaConResultadoRegistrado = resultadoDoc.exists;
        cargandoEstadoDia = false;

        // No mostramos mensaje inferior aquí porque ya existe
        // la advertencia visual dentro de la tarjeta de fecha.
        mensaje = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        cargandoEstadoDia = false;
        mensaje = 'Error al cargar el estado del día: $e';
      });
    }
  }

  void cambiarSeleccion(String partidoId) {
    if (diaConResultadoRegistrado) {
      setState(() {
        mensaje =
            'No puedes modificar los partidos de un día que ya tiene resultados reales registrados.';
      });
      return;
    }

    setState(() {
      mensaje = null;

      if (partidosSeleccionados.contains(partidoId)) {
        partidosSeleccionados.remove(partidoId);
      } else {
        if (partidosSeleccionados.length >= 2) {
          mensaje = 'Solo puedes seleccionar 2 partidos por día.';
          return;
        }

        partidosSeleccionados.add(partidoId);
      }
    });
  }

  Future<void> guardarPartidosDelDia(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> partidos,
  ) async {
    if (diaConResultadoRegistrado) {
      setState(() {
        mensaje =
            'No puedes guardar cambios porque este día ya tiene resultados reales registrados.';
      });
      return;
    }

    if (partidosSeleccionados.length != 2) {
      setState(() {
        mensaje = 'Debes seleccionar exactamente 2 partidos.';
      });
      return;
    }

    final fecha = fechaController.text.trim();

    if (fecha.isEmpty) {
      setState(() {
        mensaje = 'Ingresa una fecha válida.';
      });
      return;
    }

    final seleccionados = partidos
        .where((doc) => partidosSeleccionados.contains(doc.id))
        .toList();

    if (seleccionados.length != 2) {
      setState(() {
        mensaje = 'No se pudieron leer los partidos seleccionados.';
      });
      return;
    }

    setState(() {
      guardando = true;
      mensaje = null;
    });

    try {
      final partido1 = seleccionados[0];
      final partido2 = seleccionados[1];

      final resultadoDoc = await FirebaseFirestore.instance
          .collection('resultados')
          .doc(fecha)
          .get();

      if (resultadoDoc.exists) {
        if (!mounted) return;

        setState(() {
          guardando = false;
          diaConResultadoRegistrado = true;
          mensaje =
              'No puedes guardar cambios porque este día ya tiene resultados reales registrados.';
        });

        return;
      }

      await FirebaseFirestore.instance.collection('dias_pronostico').doc(fecha).set({
        'fecha': fecha,
        'partido1Id': partido1.id,
        'partido2Id': partido2.id,
        'partido1Nombre':
            '${partido1.data()['equipoLocal']} vs ${partido1.data()['equipoVisitante']}',
        'partido2Nombre':
            '${partido2.data()['equipoLocal']} vs ${partido2.data()['equipoVisitante']}',
        'estado': 'abierto',
        'creadoPor': widget.adminUid,
        'creadoEn': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      setState(() {
        guardando = false;
        mensaje = 'Partidos del día guardados correctamente.';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Partidos del día guardados correctamente'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        guardando = false;
        mensaje = 'Error al guardar: $e';
      });
    }
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> filtrarPartidosPorFecha(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final fecha = fechaController.text.trim();

    final filtrados = docs.where((doc) {
      final data = doc.data();

      final fechaPartido = data['fecha']?.toString() ?? '';
      final fechaSeleccion = data['fechaSeleccion']?.toString() ?? '';

      final fechaParaSeleccion = fechaSeleccion.isNotEmpty
          ? fechaSeleccion
          : fechaPartido;

      return fechaParaSeleccion == fecha;
    }).toList();

    filtrados.sort((a, b) {
      final dataA = a.data();
      final dataB = b.data();

      final fechaA = dataA['fecha']?.toString() ?? '';
      final horaA = dataA['hora']?.toString() ?? '';

      final fechaB = dataB['fecha']?.toString() ?? '';
      final horaB = dataB['hora']?.toString() ?? '';

      return '$fechaA $horaA'.compareTo('$fechaB $horaB');
    });

    return filtrados;
  }

  Widget selectorFechaSeleccionPartidos() {
    return Card(
      color: AppEstilos.tarjeta(context),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Fecha de pronóstico',
              style: AppEstilos.tituloTarjeta(context),
            ),
            const SizedBox(height: 14),
            SelectorFechaNavegable(
              controller: fechaController,
              label: 'Fecha',
              onFechaCambiada: (_) {
                setState(() {
                  partidosSeleccionados.clear();
                  diaConResultadoRegistrado = false;
                  mensaje = null;
                });

                cargarEstadoSeleccionDia();
              },
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: partidosSeleccionados.length == 2
                    ? AppEstilos.tarjetaSuave(context)
                    : AppEstilos.tarjetaAdvertencia(context),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Seleccionados: ${partidosSeleccionados.length}/2',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: partidosSeleccionados.length == 2
                      ? AppEstilos.verdePrincipal(context)
                      : Colors.orange,
                ),
              ),
            ),
            if (diaConResultadoRegistrado) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppEstilos.tarjetaAdvertencia(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.orange.withOpacity(0.35)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lock, color: Colors.orange),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Este día ya tiene resultados reales registrados. La selección de partidos está bloqueada.',
                        style: AppEstilos.textoNormal(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget mensajeSeleccionPartidos() {
    if (mensaje == null) {
      return const SizedBox.shrink();
    }

    final esExito = mensaje!.contains('correctamente');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppEstilos.cajaMensaje(context, exito: esExito),
      child: Text(mensaje!, style: AppEstilos.textoNormal(context)),
    );
  }

  Widget tarjetaSinPartidos() {
    return Card(
      color: AppEstilos.tarjeta(context),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.event_busy,
              size: 54,
              color: AppEstilos.textoSecundario(context),
            ),
            const SizedBox(height: 16),
            Text(
              'No hay partidos registrados para esta fecha.',
              textAlign: TextAlign.center,
              style: AppEstilos.tituloTarjeta(context),
            ),
            const SizedBox(height: 8),
            Text(
              'Cambia de día con las flechas o selecciona otra fecha desde el calendario.',
              textAlign: TextAlign.center,
              style: AppEstilos.textoSecundarioStyle(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget tarjetaPartidoSeleccionable(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    final hora = data['hora']?.toString() ?? '';
    final fase = data['fase']?.toString() ?? '';
    final sede = data['sede']?.toString() ?? '';
    final estadio = data['estadio']?.toString() ?? '';
    final fechaPartido =
        data['fecha']?.toString() ?? fechaController.text.trim();

    final seleccionado = partidosSeleccionados.contains(doc.id);
    final bloqueado = diaConResultadoRegistrado;

    final colorEstado = bloqueado
        ? Colors.orange
        : seleccionado
        ? AppEstilos.verdePrincipal(context)
        : AppEstilos.textoSecundario(context);

    return Card(
      color: seleccionado
          ? AppEstilos.tarjetaSuave(context)
          : AppEstilos.tarjeta(context),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: bloqueado
            ? null
            : () {
                cambiarSeleccion(doc.id);
              },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: colorEstado.withOpacity(0.16),
                child: Icon(
                  bloqueado && seleccionado
                      ? Icons.lock
                      : seleccionado
                      ? Icons.check
                      : Icons.sports_soccer,
                  color: colorEstado,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PartidoConBanderas(partido: data, fontSize: 17),
                    const SizedBox(height: 8),
                    Text(
                      '$fechaPartido • $hora • $fase',
                      style: AppEstilos.textoSecundarioStyle(context),
                    ),
                    Text(sede, style: AppEstilos.textoNormal(context)),
                    if (estadio.isNotEmpty)
                      Text(
                        estadio,
                        style: AppEstilos.textoSecundarioStyle(context),
                      ),
                  ],
                ),
              ),
              Checkbox(
                value: seleccionado,
                onChanged: bloqueado
                    ? null
                    : (_) {
                        cambiarSeleccion(doc.id);
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppEstilos.fondo(context),
      appBar: AppBar(title: const Text('Seleccionar partidos del día')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('partidos')
            .where('fecha', isEqualTo: fechaController.text.trim())
            
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Error al cargar partidos:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: AppEstilos.textoNormal(context),
                ),
              ),
            );
          }

          final partidosDelDia = snapshot.data?.docs ?? [];

          partidosDelDia.sort((a, b) {
            final numeroA = (a.data()['numeroPartido'] as num?)?.toInt() ?? 0;
            final numeroB = (b.data()['numeroPartido'] as num?)?.toInt() ?? 0;

            return numeroA.compareTo(numeroB);
          });
          /*
          final partidosDelDia = filtrarPartidosPorFecha(todosLosPartidos);
          */
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    selectorFechaSeleccionPartidos(),
                    const SizedBox(height: 14),
                    mensajeSeleccionPartidos(),
                    if (mensaje != null) const SizedBox(height: 14),

                    Expanded(
                      child: partidosDelDia.isEmpty
                          ? Center(child: tarjetaSinPartidos())
                          : ListView.separated(
                              itemCount: partidosDelDia.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final doc = partidosDelDia[index];
                                return tarjetaPartidoSeleccionable(doc);
                              },
                            ),
                    ),

                    const SizedBox(height: 16),
                    SizedBox(
                      height: 50,
                      child: FilledButton.icon(
                        onPressed:
                            guardando ||
                                diaConResultadoRegistrado ||
                                cargandoEstadoDia
                            ? null
                            : () => guardarPartidosDelDia(partidosDelDia),
                        icon: guardando
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.save),
                        label: const Text('Guardar partidos del día'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class DatosDiaPronostico {
  final String fecha;
  final String estado;
  final String partido1Id;
  final String partido2Id;
  final Map<String, dynamic> partido1;
  final Map<String, dynamic> partido2;

  const DatosDiaPronostico({
    required this.fecha,
    required this.estado,
    required this.partido1Id,
    required this.partido2Id,
    required this.partido1,
    required this.partido2,
  });
}

class PronosticoDelDiaPage extends StatefulWidget {
  final String uid;
  final String nombre;
  final String email;

  const PronosticoDelDiaPage({
    super.key,
    required this.uid,
    required this.nombre,
    required this.email,
  });

  @override
  State<PronosticoDelDiaPage> createState() => _PronosticoDelDiaPageState();
}

class _PronosticoDelDiaPageState extends State<PronosticoDelDiaPage> {
  Timer? temporizadorContador;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
  suscripcionDiaPronostico;
  final fechaController = TextEditingController(
    text: fechaDefaultMundialTexto(),
  );

  final p1LocalController = TextEditingController();
  final p1VisitanteController = TextEditingController();
  final p2LocalController = TextEditingController();
  final p2VisitanteController = TextEditingController();
  late Future<DatosDiaPronostico?> datosDiaFuture;

  bool guardando = false;
  String? mensaje;

  bool existePronosticoActual = false;
  bool formularioPronosticoBloqueado = false;
  String? pronosticoCargadoId;

  @override
  void initState() {
    super.initState();

    datosDiaFuture = cargarDatosDelDia();
    escucharCambiosDelDiaPronostico();

    temporizadorContador = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;

      setState(() {
        // Esto actualiza el contador y desactiva botones/campos
        // automáticamente cuando el tiempo llega a 0.
      });
    });
  }

  @override
  void dispose() {
    temporizadorContador?.cancel();
    suscripcionDiaPronostico?.cancel();

    fechaController.dispose();
    p1LocalController.dispose();
    p1VisitanteController.dispose();
    p2LocalController.dispose();
    p2VisitanteController.dispose();

    super.dispose();
  }

  void escucharCambiosDelDiaPronostico() {
    final fecha = fechaController.text.trim();

    suscripcionDiaPronostico?.cancel();

    if (fecha.isEmpty) {
      return;
    }

    suscripcionDiaPronostico = FirebaseFirestore.instance
        .collection('dias_pronostico')
        .doc(fecha)
        .snapshots()
        .listen((snapshot) {
          if (!mounted) return;

          final data = snapshot.data();

          final estado = data?['estado']?.toString() ?? 'abierto';
          final resultadoRegistrado = data?['resultadoRegistrado'] == true;

          final debeBloquear = estado != 'abierto' || resultadoRegistrado;

          setState(() {
            datosDiaFuture = cargarDatosDelDia();

            if (debeBloquear) {
              formularioPronosticoBloqueado = true;

              if (mensaje == null ||
                  mensaje!.contains('editar') ||
                  mensaje!.contains('guardar')) {
                mensaje =
                    'Los resultados reales de este día ya fueron registrados. Ya no se puede modificar el pronóstico.';
              }
            }
          });
        });
  }

  Future<DatosDiaPronostico?> cargarDatosDelDia() async {
    final fecha = fechaController.text.trim();

    final diaDoc = await FirebaseFirestore.instance
        .collection('dias_pronostico')
        .doc(fecha)
        .get();

    if (!diaDoc.exists) {
      return null;
    }

    final diaData = diaDoc.data()!;

    final partido1Id = diaData['partido1Id']?.toString() ?? '';
    final partido2Id = diaData['partido2Id']?.toString() ?? '';

    if (partido1Id.isEmpty || partido2Id.isEmpty) {
      throw Exception('El día de pronóstico no tiene partidos válidos.');
    }

    final partido1Doc = await FirebaseFirestore.instance
        .collection('partidos')
        .doc(partido1Id)
        .get();

    final partido2Doc = await FirebaseFirestore.instance
        .collection('partidos')
        .doc(partido2Id)
        .get();

    if (!partido1Doc.exists || !partido2Doc.exists) {
      throw Exception('Uno de los partidos seleccionados no existe.');
    }

    return DatosDiaPronostico(
      fecha: fecha,
      estado: diaData['estado']?.toString() ?? 'abierto',
      partido1Id: partido1Id,
      partido2Id: partido2Id,
      partido1: partido1Doc.data()!,
      partido2: partido2Doc.data()!,
    );
  }

  String nombrePartido(Map<String, dynamic> partido) {
    final local = partido['equipoLocal']?.toString() ?? '';
    final visitante = partido['equipoVisitante']?.toString() ?? '';
    return '$local vs $visitante';
  }

  String detallePartido(Map<String, dynamic> partido) {
    final fecha = partido['fecha']?.toString() ?? '';
    final hora = partido['hora']?.toString() ?? '';
    final fase = partido['fase']?.toString() ?? '';
    final sede = partido['sede']?.toString() ?? '';

    return '$fecha • $hora • $fase\n$sede';
  }

  int? leerMarcador(TextEditingController controller) {
    final texto = controller.text.trim();

    if (texto.isEmpty) {
      return null;
    }

    return int.tryParse(texto);
  }

  void cargarPronosticoEnFormularioSiExiste({
    required String pronosticoId,
    required Map<String, dynamic> data,
  }) {
    if (pronosticoCargadoId == pronosticoId && existePronosticoActual) {
      return;
    }

    pronosticoCargadoId = pronosticoId;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      p1LocalController.text = '${data['p1GolesLocal'] ?? ''}';
      p1VisitanteController.text = '${data['p1GolesVisitante'] ?? ''}';
      p2LocalController.text = '${data['p2GolesLocal'] ?? ''}';
      p2VisitanteController.text = '${data['p2GolesVisitante'] ?? ''}';

      setState(() {
        existePronosticoActual = true;
        formularioPronosticoBloqueado = true;
        mensaje = null;
      });
    });
  }

  void prepararFormularioNuevoPronostico(String pronosticoId) {
    if (pronosticoCargadoId == pronosticoId && !existePronosticoActual) {
      return;
    }

    pronosticoCargadoId = pronosticoId;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      p1LocalController.clear();
      p1VisitanteController.clear();
      p2LocalController.clear();
      p2VisitanteController.clear();

      setState(() {
        existePronosticoActual = false;
        formularioPronosticoBloqueado = false;
        mensaje = null;
      });
    });
  }

  void activarEdicionPronostico(DatosDiaPronostico datos) {
    if (datos.estado != 'abierto') {
      setState(() {
        mensaje = 'Los pronósticos para este día ya no están abiertos.';
      });
      return;
    }

    if (!pronosticoAbiertoPorTiempo(datos)) {
      setState(() {
        mensaje =
            'El tiempo para modificar este pronóstico ya terminó. Se cerró 1 hora antes del primer partido del día.';
      });
      return;
    }

    setState(() {
      formularioPronosticoBloqueado = false;
      mensaje =
          'Ahora puedes editar tu pronóstico. Recuerda guardar los cambios.';
    });
  }

  Future<void> guardarPronostico(DatosDiaPronostico datos) async {
    final p1Local = leerMarcador(p1LocalController);
    final p1Visitante = leerMarcador(p1VisitanteController);
    final p2Local = leerMarcador(p2LocalController);
    final p2Visitante = leerMarcador(p2VisitanteController);

    if (p1Local == null ||
        p1Visitante == null ||
        p2Local == null ||
        p2Visitante == null) {
      setState(() {
        mensaje = 'Debes ingresar todos los marcadores.';
      });
      return;
    }

    if (p1Local < 0 || p1Visitante < 0 || p2Local < 0 || p2Visitante < 0) {
      setState(() {
        mensaje = 'Los goles no pueden ser negativos.';
      });
      return;
    }

    if (datos.estado != 'abierto') {
      setState(() {
        mensaje = 'Los pronósticos para este día ya no están abiertos.';
      });
      return;
    }

    if (!pronosticoAbiertoPorTiempo(datos)) {
      setState(() {
        mensaje =
            'El tiempo para registrar o modificar este pronóstico ya terminó. Se cerró 1 hora antes del primer partido del día.';
      });
      return;
    }

    final fecha = datos.fecha;
    const costoParticipacion = 1.0;

    final pronosticoId = '${fecha}_${widget.uid}';
    final participacionId = '${fecha}_${widget.uid}';

    final combinacionPronostico =
        '${datos.partido1Id}_${p1Local}-${p1Visitante}_${datos.partido2Id}_${p2Local}-${p2Visitante}';

    setState(() {
      guardando = true;
      mensaje = null;
    });

    try {
      final firestore = FirebaseFirestore.instance;

      final usuarioRef = firestore.collection('usuarios').doc(widget.uid);
      final pronosticoRef = firestore
          .collection('pronosticos')
          .doc(pronosticoId);
      final fondoDiaRef = firestore.collection('fondos_dia').doc(fecha);
      final diaRef = firestore.collection('dias_pronostico').doc(fecha);
      final resultadoRef = firestore.collection('resultados').doc(fecha);
      final participacionRef = firestore
          .collection('participaciones')
          .doc(participacionId);
      final movimientoRef = firestore.collection('movimientos_saldo').doc();

      String? mensajeBloqueo;
      bool eraEdicion = false;

      await firestore.runTransaction((transaction) async {
        final usuarioDoc = await transaction.get(usuarioRef);
        final pronosticoExistente = await transaction.get(pronosticoRef);

        final diaDoc = await transaction.get(diaRef);
        final resultadoDoc = await transaction.get(resultadoRef);

        if (!diaDoc.exists) {
          mensajeBloqueo = 'No se encontró la configuración del día.';
          return;
        }

        final diaData = diaDoc.data() ?? {};
        final estadoDia = diaData['estado']?.toString() ?? 'abierto';
        final resultadoRegistrado = diaData['resultadoRegistrado'] == true;

        if (estadoDia != 'abierto' ||
            resultadoRegistrado ||
            resultadoDoc.exists) {
          mensajeBloqueo =
              'Los resultados reales de este día ya fueron registrados. Ya no se puede registrar ni modificar el pronóstico.';
          return;
        }

        if (!usuarioDoc.exists) {
          mensajeBloqueo = 'No se encontró tu usuario en la base de datos.';
          return;
        }

        final usuarioData = usuarioDoc.data() ?? {};
        final saldoDisponible =
            (usuarioData['saldoDisponible'] as num?)?.toDouble() ?? 0;

        eraEdicion = pronosticoExistente.exists;

        if (!eraEdicion && saldoDisponible < costoParticipacion) {
          mensajeBloqueo =
              'No tienes saldo suficiente para participar. Comunícate con el administrador.';
          return;
        }

        final datosPronostico = {
          'fecha': fecha,
          'usuarioId': widget.uid,
          'usuarioNombre': widget.nombre,
          'usuarioEmail': widget.email,
          'partido1Id': datos.partido1Id,
          'partido2Id': datos.partido2Id,
          'partido1Nombre': nombrePartido(datos.partido1),
          'partido2Nombre': nombrePartido(datos.partido2),
          'partido1Local': datos.partido1['equipoLocal'],
          'partido1Visitante': datos.partido1['equipoVisitante'],
          'partido1CodigoLocal': datos.partido1['codigoLocal'] ?? '',
          'partido1CodigoVisitante': datos.partido1['codigoVisitante'] ?? '',
          'partido1BanderaLocalUrl': datos.partido1['banderaLocalUrl'] ?? '',
          'partido1BanderaVisitanteUrl':
              datos.partido1['banderaVisitanteUrl'] ?? '',
          'partido2Local': datos.partido2['equipoLocal'],
          'partido2Visitante': datos.partido2['equipoVisitante'],
          'partido2CodigoLocal': datos.partido2['codigoLocal'] ?? '',
          'partido2CodigoVisitante': datos.partido2['codigoVisitante'] ?? '',
          'partido2BanderaLocalUrl': datos.partido2['banderaLocalUrl'] ?? '',
          'partido2BanderaVisitanteUrl':
              datos.partido2['banderaVisitanteUrl'] ?? '',
          'p1GolesLocal': p1Local,
          'p1GolesVisitante': p1Visitante,
          'p2GolesLocal': p2Local,
          'p2GolesVisitante': p2Visitante,
          'combinacionPronostico': combinacionPronostico,
          'estado': 'pendiente',
          'puntosGanados': 0,
          'acertoPartido1': false,
          'acertoPartido2': false,
          'acertoAmbos': false,
          'montoParticipacion': costoParticipacion,
          'participacionId': participacionId,
          'fondoDiaId': fecha,
          'actualizadoEn': FieldValue.serverTimestamp(),
        };

        final datosParticipacion = {
          'fecha': fecha,
          'usuarioId': widget.uid,
          'usuarioNombre': widget.nombre,
          'usuarioEmail': widget.email,
          'pronosticoId': pronosticoId,
          'partido1Nombre': nombrePartido(datos.partido1),
          'partido2Nombre': nombrePartido(datos.partido2),
          'partido1Local': datos.partido1['equipoLocal'],
          'partido1Visitante': datos.partido1['equipoVisitante'],
          'partido1CodigoLocal': datos.partido1['codigoLocal'] ?? '',
          'partido1CodigoVisitante': datos.partido1['codigoVisitante'] ?? '',
          'partido1BanderaLocalUrl': datos.partido1['banderaLocalUrl'] ?? '',
          'partido1BanderaVisitanteUrl':
              datos.partido1['banderaVisitanteUrl'] ?? '',
          'partido2Local': datos.partido2['equipoLocal'],
          'partido2Visitante': datos.partido2['equipoVisitante'],
          'partido2CodigoLocal': datos.partido2['codigoLocal'] ?? '',
          'partido2CodigoVisitante': datos.partido2['codigoVisitante'] ?? '',
          'partido2BanderaLocalUrl': datos.partido2['banderaLocalUrl'] ?? '',
          'partido2BanderaVisitanteUrl':
              datos.partido2['banderaVisitanteUrl'] ?? '',
          'p1GolesLocal': p1Local,
          'p1GolesVisitante': p1Visitante,
          'p2GolesLocal': p2Local,
          'p2GolesVisitante': p2Visitante,
          'combinacionPronostico': combinacionPronostico,
          'monto': costoParticipacion,
          'estado': 'activo',
          'actualizadoEn': FieldValue.serverTimestamp(),
        };

        if (eraEdicion) {
          transaction.set(
            pronosticoRef,
            datosPronostico,
            SetOptions(merge: true),
          );
          transaction.set(
            participacionRef,
            datosParticipacion,
            SetOptions(merge: true),
          );
        } else {
          final saldoNuevo = saldoDisponible - costoParticipacion;

          transaction.update(usuarioRef, {
            'saldoDisponible': FieldValue.increment(-costoParticipacion),
            'totalGastado': FieldValue.increment(costoParticipacion),
            'actualizadoEn': FieldValue.serverTimestamp(),
          });

          transaction.set(pronosticoRef, {
            ...datosPronostico,
            'creadoEn': FieldValue.serverTimestamp(),
          });

          transaction.set(participacionRef, {
            ...datosParticipacion,
            'creadoEn': FieldValue.serverTimestamp(),
          });

          transaction.set(fondoDiaRef, {
            'fecha': fecha,
            'montoTotal': FieldValue.increment(costoParticipacion),
            'montoDisponible': FieldValue.increment(costoParticipacion),
            'totalParticipaciones': FieldValue.increment(1),
            'participantesIds': FieldValue.arrayUnion([widget.uid]),
            'participantesNombres': FieldValue.arrayUnion([widget.nombre]),
            'estado': 'disponible',
            'actualizadoEn': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

          transaction.set(movimientoRef, {
            'tipo': 'gasto_participacion',
            'usuarioId': widget.uid,
            'usuarioNombre': widget.nombre,
            'usuarioEmail': widget.email,
            'fecha': fecha,
            'monto': costoParticipacion,
            'saldoAnterior': saldoDisponible,
            'saldoNuevo': saldoNuevo,
            'pronosticoId': pronosticoId,
            'participacionId': participacionId,
            'descripcion': 'Participación en pronóstico del día $fecha',
            'creadoEn': FieldValue.serverTimestamp(),
          });
        }
      });

      if (!mounted) return;

      if (mensajeBloqueo != null) {
        setState(() {
          guardando = false;
          mensaje = mensajeBloqueo;
        });
        return;
      }

      setState(() {
        guardando = false;
        existePronosticoActual = true;
        formularioPronosticoBloqueado = true;
        mensaje = eraEdicion
            ? 'Pronóstico actualizado correctamente.'
            : 'Pronóstico registrado correctamente.\n\nSe descontó \$1.00 de tu saldo y se sumó al fondo del día.';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            eraEdicion
                ? 'Pronóstico actualizado correctamente'
                : 'Pronóstico registrado correctamente',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        guardando = false;
        mensaje = 'No se pudo guardar el pronóstico. Intenta nuevamente.';
      });
    }
  }

  Widget marcadorInput({
    required String label,
    required TextEditingController controller,
    required bool habilitado,
  }) {
    return Expanded(
      child: TextField(
        controller: controller,
        enabled: habilitado,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget tarjetaPartido({
    required String titulo,
    required Map<String, dynamic> partido,
    required TextEditingController localController,
    required TextEditingController visitanteController,
    required bool habilitado,
  }) {
    final local = partido['equipoLocal']?.toString() ?? 'Local';
    final visitante = partido['equipoVisitante']?.toString() ?? 'Visitante';

    return Card(
      color: AppEstilos.tarjeta(context),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 8),
            PartidoConBanderas(partido: partido, fontSize: 20),
            const SizedBox(height: 6),
            Text(
              detallePartido(partido),
              style: AppEstilos.textoSecundarioStyle(context),
            ),
            const SizedBox(height: 18),
            Text(
              'Tu marcador',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppEstilos.textoPrincipal(context),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                marcadorInput(
                  label: local,
                  controller: localController,
                  habilitado: habilitado,
                ),
                const SizedBox(width: 12),
                const Text('-', style: TextStyle(fontSize: 24)),
                const SizedBox(width: 12),
                marcadorInput(
                  label: visitante,
                  controller: visitanteController,
                  habilitado: habilitado,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget resumenPronosticoExistente({required bool puedeEditarPorTiempo}) {
    final fecha = fechaController.text.trim();
    final pronosticoId = '${fecha}_${widget.uid}';

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('pronosticos')
          .doc(pronosticoId)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          prepararFormularioNuevoPronostico(pronosticoId);
          return const SizedBox.shrink();
        }

        final data = snapshot.data!.data()!;

        cargarPronosticoEnFormularioSiExiste(
          pronosticoId: pronosticoId,
          data: data,
        );

        return Card(
          color: AppEstilos.tarjetaSuave(context),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: AppEstilos.verdePrincipal(context),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Pronóstico registrado',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppEstilos.textoPrincipal(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '${data['partido1Nombre']}: ${data['p1GolesLocal']} - ${data['p1GolesVisitante']}',
                  style: AppEstilos.textoNormal(context),
                ),
                Text(
                  '${data['partido2Nombre']}: ${data['p2GolesLocal']} - ${data['p2GolesVisitante']}',
                  style: AppEstilos.textoNormal(context),
                ),
                const SizedBox(height: 12),
                Text(
                  puedeEditarPorTiempo
                      ? 'Para modificarlo, presiona Editar.'
                      : 'El tiempo para modificar este pronóstico ya terminó.',
                  style: AppEstilos.textoSecundarioStyle(context),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget selectorFechaPronostico() {
    return Card(
      color: AppEstilos.tarjeta(context),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Fecha de pronóstico',
              style: AppEstilos.tituloTarjeta(context),
            ),
            const SizedBox(height: 14),
            SelectorFechaNavegable(
              controller: fechaController,
              label: 'Fecha',
              onFechaCambiada: (_) {
                setState(() {
                  mensaje = null;
                  pronosticoCargadoId = null;
                  existePronosticoActual = false;
                  formularioPronosticoBloqueado = false;

                  p1LocalController.clear();
                  p1VisitanteController.clear();
                  p2LocalController.clear();
                  p2VisitanteController.clear();

                  datosDiaFuture = cargarDatosDelDia();
                });

                escucharCambiosDelDiaPronostico();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget tarjetaCierrePronostico(DatosDiaPronostico datos) {
    final cierre = cierrePronosticoDiaEcuador(datos);
    final restante = tiempoRestantePronostico(datos);

    if (cierre == null || restante == null) {
      return Card(
        color: AppEstilos.tarjetaAdvertencia(context),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const Icon(Icons.warning, color: Colors.orange),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'No se pudo calcular la hora de cierre.',
                  style: AppEstilos.textoNormal(context),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final cerradoPorEstado = datos.estado != 'abierto';
    final cerradoPorTiempo = restante <= Duration.zero;
    final puedePronosticar = !cerradoPorEstado && !cerradoPorTiempo;

    final color = puedePronosticar
        ? AppEstilos.verdePrincipal(context)
        : Colors.orange;

    final titulo = puedePronosticar
        ? 'Cierre de pronóstico'
        : cerradoPorEstado
        ? 'Día cerrado'
        : 'Pronósticos cerrados';

    final textoChip = puedePronosticar ? formatoContador(restante) : 'Cerrado';

    final subtitulo = puedePronosticar
        ? 'Hasta ${formatoFechaHoraEcuador(cierre)} hora Ecuador'
        : 'Ya no se puede registrar ni editar este pronóstico.';

    return Card(
      color: puedePronosticar
          ? AppEstilos.tarjetaSuave(context)
          : AppEstilos.tarjetaAdvertencia(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: color.withOpacity(0.16),
              child: Icon(
                puedePronosticar ? Icons.timer : Icons.lock_clock,
                color: color,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppEstilos.textoPrincipal(context),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitulo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppEstilos.textoSecundario(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: color.withOpacity(0.14),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: color.withOpacity(0.25)),
              ),
              child: Text(
                textoChip,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: color,
                  letterSpacing: puedePronosticar ? 0.6 : 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> restaurarModoLecturaPronostico() async {
    if (!existePronosticoActual) {
      return;
    }

    if (formularioPronosticoBloqueado) {
      return;
    }

    final fecha = fechaController.text.trim();

    if (fecha.isEmpty) {
      return;
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('pronosticos')
          .where('usuarioId', isEqualTo: widget.uid)
          .where('fecha', isEqualTo: fecha)
          .limit(1)
          .get();

      if (!mounted) return;

      if (snapshot.docs.isNotEmpty) {
        final data = snapshot.docs.first.data();

        p1LocalController.text = '${data['p1GolesLocal'] ?? ''}';
        p1VisitanteController.text = '${data['p1GolesVisitante'] ?? ''}';
        p2LocalController.text = '${data['p2GolesLocal'] ?? ''}';
        p2VisitanteController.text = '${data['p2GolesVisitante'] ?? ''}';
      }

      setState(() {
        formularioPronosticoBloqueado = true;
        mensaje = null;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        formularioPronosticoBloqueado = true;
        mensaje = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppEstilos.fondo(context),
      appBar: AppBar(title: const Text('Partidos del día')),
      body: FutureBuilder<DatosDiaPronostico?>(
        future: datosDiaFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Error al cargar los partidos:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final datos = snapshot.data;

          if (datos == null) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    selectorFechaPronostico(),
                    const SizedBox(height: 24),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Icon(
                              Icons.event_busy,
                              size: 54,
                              color: Colors.grey.shade600,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No hay partidos seleccionados para la fecha ${fechaController.text.trim()}.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Puedes cambiar de día con las flechas o seleccionar otra fecha desde el calendario.',
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final puedePronosticar =
              datos.estado == 'abierto' && pronosticoAbiertoPorTiempo(datos);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    selectorFechaPronostico(),
                    const SizedBox(height: 16),
                    tarjetaCierrePronostico(datos),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: datos.estado == 'abierto'
                            ? AppEstilos.tarjetaSuave(context)
                            : AppEstilos.tarjetaAdvertencia(context),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        'Estado: ${datos.estado}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: datos.estado == 'abierto'
                              ? AppEstilos.verdePrincipal(context)
                              : Colors.orange,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    resumenPronosticoExistente(
                      puedeEditarPorTiempo: puedePronosticar,
                    ),
                    const SizedBox(height: 16),
                    tarjetaPartido(
                      titulo: 'Partido 1',
                      partido: datos.partido1,
                      localController: p1LocalController,
                      visitanteController: p1VisitanteController,
                      habilitado:
                          !formularioPronosticoBloqueado && puedePronosticar,
                    ),
                    const SizedBox(height: 16),
                    tarjetaPartido(
                      titulo: 'Partido 2',
                      partido: datos.partido2,
                      localController: p2LocalController,
                      visitanteController: p2VisitanteController,
                      habilitado:
                          !formularioPronosticoBloqueado && puedePronosticar,
                    ),
                    const SizedBox(height: 16),
                    if (mensaje != null)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: AppEstilos.cajaMensaje(
                          context,
                          exito: mensaje!.contains('correctamente'),
                        ),
                        child: Text(
                          mensaje!,
                          style: AppEstilos.textoNormal(context),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: FilledButton.icon(
                              onPressed:
                                  guardando ||
                                      formularioPronosticoBloqueado ||
                                      !puedePronosticar
                                  ? null
                                  : () => guardarPronostico(datos),
                              icon: guardando
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.save),
                              label: const Text('Guardar'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton.icon(
                              onPressed:
                                  guardando ||
                                      !existePronosticoActual ||
                                      !formularioPronosticoBloqueado ||
                                      !puedePronosticar
                                  ? null
                                  : () => activarEdicionPronostico(datos),
                              icon: const Icon(Icons.edit),
                              label: const Text('Editar'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class TablaPosicionesPage extends StatefulWidget {
  const TablaPosicionesPage({super.key});

  @override
  State<TablaPosicionesPage> createState() => _TablaPosicionesPageState();
}

class _TablaPosicionesPageState extends State<TablaPosicionesPage> {
  final Set<String> fechasSeleccionadas = <String>{};
  String? usuarioFiltroId;

  int obtenerPuntosActuales(Map<String, dynamic> data) {
    return (data['puntosActuales'] as num?)?.toInt() ?? 0;
  }

  String obtenerNombre(Map<String, dynamic> data) {
    return data['nombre']?.toString() ?? 'Usuario';
  }

  String obtenerRol(Map<String, dynamic> data) {
    return data['rol']?.toString() ?? 'jugador';
  }

  String textoRol(String rol) {
    switch (rol) {
      case 'jugador':
        return 'Jugador';
      case 'administrador':
        return 'Administrador';
      default:
        return rol;
    }
  }

  bool esUsuarioRanking(Map<String, dynamic> data) {
    final activo = data['activo'] == true;
    final rol = obtenerRol(data);

    return activo && (rol == 'jugador' || rol == 'administrador');
  }

  String medallaRanking(int posicion) {
    switch (posicion) {
      case 1:
        return '🥇';
      case 2:
        return '🥈';
      case 3:
        return '🥉';
      default:
        return '#$posicion';
    }
  }

  Color colorRanking(int posicion, BuildContext context) {
    switch (posicion) {
      case 1:
        return Colors.amber.shade700;
      case 2:
        return Colors.blueGrey.shade300;
      case 3:
        return Colors.brown.shade400;
      default:
        return AppEstilos.verdePrincipal(context);
    }
  }

  List<String> obtenerFechasDisponibles(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> resultados,
  ) {
    final fechas = resultados
        .map((doc) {
          final data = doc.data();
          return data['fecha']?.toString() ?? doc.id;
        })
        .where((fecha) {
          return fecha.trim().isNotEmpty;
        })
        .toSet()
        .toList();

    fechas.sort((a, b) => b.compareTo(a));

    return fechas;
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> usuariosValidos(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> usuarios,
  ) {
    final filtrados = usuarios.where((doc) {
      return esUsuarioRanking(doc.data());
    }).toList();

    filtrados.sort((a, b) {
      final nombreA = obtenerNombre(a.data()).toLowerCase();
      final nombreB = obtenerNombre(b.data()).toLowerCase();
      return nombreA.compareTo(nombreB);
    });

    return filtrados;
  }

  List<Map<String, dynamic>> construirRanking({
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> usuariosDocs,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> pronosticosDocs,
  }) {
    final usarPuntosPronosticos =
        fechasSeleccionadas.isNotEmpty || usuarioFiltroId != null;

    final usuarios = usuariosValidos(usuariosDocs);

    var ranking = usuarios.map((doc) {
      final data = doc.data();

      return <String, dynamic>{
        'uid': doc.id,
        'nombre': obtenerNombre(data),
        'email': data['email']?.toString() ?? '',
        'rol': obtenerRol(data),
        'puntos': usarPuntosPronosticos ? 0 : obtenerPuntosActuales(data),
      };
    }).toList();

    final indicePorUid = <String, int>{};

    for (var i = 0; i < ranking.length; i++) {
      indicePorUid[ranking[i]['uid'] as String] = i;
    }

    if (usarPuntosPronosticos) {
      for (final doc in pronosticosDocs) {
        final data = doc.data();

        final uid = data['usuarioId']?.toString() ?? '';
        final fecha = data['fecha']?.toString() ?? '';

        if (!indicePorUid.containsKey(uid)) {
          continue;
        }

        if (usuarioFiltroId != null && uid != usuarioFiltroId) {
          continue;
        }

        if (fechasSeleccionadas.isNotEmpty &&
            !fechasSeleccionadas.contains(fecha)) {
          continue;
        }

        final puntosGanados = (data['puntosGanados'] as num?)?.toInt() ?? 0;
        final index = indicePorUid[uid]!;

        ranking[index]['puntos'] =
            (ranking[index]['puntos'] as int) + puntosGanados;
      }
    }

    if (usuarioFiltroId != null) {
      ranking = ranking.where((jugador) {
        return jugador['uid'] == usuarioFiltroId;
      }).toList();
    }

    ranking.sort((a, b) {
      final puntosA = a['puntos'] as int;
      final puntosB = b['puntos'] as int;

      final comparacionPuntos = puntosB.compareTo(puntosA);

      if (comparacionPuntos != 0) {
        return comparacionPuntos;
      }

      final nombreA = a['nombre'].toString().toLowerCase();
      final nombreB = b['nombre'].toString().toLowerCase();

      return nombreA.compareTo(nombreB);
    });

    return ranking;
  }

  List<MapEntry<String, int>> diasConPuntosJugador(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> pronosticosDocs,
  ) {
    final uid = usuarioFiltroId;

    if (uid == null) {
      return [];
    }

    final puntosPorFecha = <String, int>{};

    for (final doc in pronosticosDocs) {
      final data = doc.data();

      final usuarioId = data['usuarioId']?.toString() ?? '';
      final fecha = data['fecha']?.toString() ?? '';

      if (usuarioId != uid || fecha.isEmpty) {
        continue;
      }

      if (fechasSeleccionadas.isNotEmpty &&
          !fechasSeleccionadas.contains(fecha)) {
        continue;
      }

      final puntos = (data['puntosGanados'] as num?)?.toInt() ?? 0;

      if (puntos <= 0) {
        continue;
      }

      puntosPorFecha[fecha] = (puntosPorFecha[fecha] ?? 0) + puntos;
    }

    final lista = puntosPorFecha.entries.toList();
    lista.sort((a, b) => b.key.compareTo(a.key));

    return lista;
  }

  String nombreUsuarioSeleccionado(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> usuariosDocs,
  ) {
    final uid = usuarioFiltroId;

    if (uid == null) {
      return '';
    }

    for (final doc in usuariosDocs) {
      if (doc.id == uid) {
        return obtenerNombre(doc.data());
      }
    }

    return 'Jugador';
  }

  String subtituloResumen({
    required bool hayFiltros,
    required int totalJugadores,
  }) {
    if (!hayFiltros) {
      return 'Puntos acumulados desde el último reinicio del juego.';
    }

    if (fechasSeleccionadas.isNotEmpty && usuarioFiltroId != null) {
      return 'Puntos del jugador en los días seleccionados.';
    }

    if (fechasSeleccionadas.isNotEmpty) {
      return 'Ranking calculado solo con los días seleccionados.';
    }

    return 'Detalle histórico del jugador seleccionado.';
  }

  Future<void> abrirSelectorFechas(List<String> fechasDisponibles) async {
    if (fechasDisponibles.isEmpty) {
      return;
    }

    final seleccionTemporal = Set<String>.from(fechasSeleccionadas);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final alto = MediaQuery.of(sheetContext).size.height * 0.72;

            return SafeArea(
              child: SizedBox(
                height: alto,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Filtrar días',
                              style: AppEstilos.tituloTarjeta(context),
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              Navigator.pop(sheetContext);
                            },
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Selecciona uno o varios días. Pueden ser días no consecutivos.',
                        style: AppEstilos.textoSecundarioStyle(context),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: SingleChildScrollView(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: fechasDisponibles.map((fecha) {
                              final seleccionado = seleccionTemporal.contains(
                                fecha,
                              );

                              return FilterChip(
                                label: Text(fecha),
                                selected: seleccionado,
                                onSelected: (valor) {
                                  setModalState(() {
                                    if (valor) {
                                      seleccionTemporal.add(fecha);
                                    } else {
                                      seleccionTemporal.remove(fecha);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                setModalState(() {
                                  seleccionTemporal.clear();
                                });
                              },
                              icon: const Icon(Icons.cleaning_services),
                              label: const Text('Limpiar'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () {
                                setState(() {
                                  fechasSeleccionadas.clear();
                                  fechasSeleccionadas.addAll(seleccionTemporal);
                                });

                                Navigator.pop(sheetContext);
                              },
                              icon: const Icon(Icons.check),
                              label: const Text('Aplicar'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget tarjetaResumenRanking({
    required BuildContext context,
    required int totalJugadores,
    required int mayorPuntaje,
    required bool hayFiltros,
  }) {
    return Card(
      color: AppEstilos.tarjeta(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: AppEstilos.verdePrincipal(
                context,
              ).withOpacity(0.16),
              child: Icon(
                Icons.leaderboard,
                color: AppEstilos.verdePrincipal(context),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hayFiltros ? 'Ranking filtrado' : 'Ranking actual',
                    style: AppEstilos.tituloTarjeta(context),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtituloResumen(
                      hayFiltros: hayFiltros,
                      totalJugadores: totalJugadores,
                    ),
                    style: AppEstilos.textoSecundarioStyle(context),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$mayorPuntaje pts',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppEstilos.verdePrincipal(context),
                  ),
                ),
                Text(
                  '$totalJugadores jugadores',
                  style: AppEstilos.textoSecundarioStyle(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget tarjetaFiltrosRanking({
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> usuariosDocs,
    required List<String> fechasDisponibles,
  }) {
    final usuarios = usuariosValidos(usuariosDocs);

    final valorUsuario =
        usuarioFiltroId != null &&
            usuarios.any((doc) => doc.id == usuarioFiltroId)
        ? usuarioFiltroId!
        : '';

    final hayFiltros =
        fechasSeleccionadas.isNotEmpty || usuarioFiltroId != null;

    final fechasTexto = fechasSeleccionadas.isEmpty
        ? 'Todos los días'
        : '${fechasSeleccionadas.length} día(s)';

    return Card(
      color: AppEstilos.tarjeta(context),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Filtros',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppEstilos.textoPrincipal(context),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 210,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: fechasDisponibles.isEmpty
                        ? null
                        : () => abrirSelectorFechas(fechasDisponibles),
                    icon: const Icon(Icons.filter_alt),
                    label: Text(fechasTexto),
                  ),
                ),
                SizedBox(
                  width: 270,
                  child: DropdownButtonFormField<String>(
                    value: valorUsuario,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Jugador',
                      prefixIcon: Icon(Icons.person_search),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: '',
                        child: Text('Todos los jugadores'),
                      ),
                      ...usuarios.map((doc) {
                        final data = doc.data();
                        final nombre = obtenerNombre(data);
                        final rol = textoRol(obtenerRol(data));

                        return DropdownMenuItem(
                          value: doc.id,
                          child: Text(
                            '$nombre • $rol',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }),
                    ],
                    onChanged: (valor) {
                      setState(() {
                        usuarioFiltroId = valor == null || valor.isEmpty
                            ? null
                            : valor;
                      });
                    },
                  ),
                ),
                if (hayFiltros)
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        fechasSeleccionadas.clear();
                        usuarioFiltroId = null;
                      });
                    },
                    icon: const Icon(Icons.close),
                    label: const Text('Limpiar filtros'),
                  ),
              ],
            ),
            if (fechasSeleccionadas.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final fecha
                      in (fechasSeleccionadas.toList()
                        ..sort((a, b) => b.compareTo(a))))
                    InputChip(
                      label: Text(fecha),
                      onDeleted: () {
                        setState(() {
                          fechasSeleccionadas.remove(fecha);
                        });
                      },
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget tarjetaJugadorRankingCompacta({
    required BuildContext context,
    required int posicion,
    required Map<String, dynamic> data,
  }) {
    final nombre = data['nombre']?.toString() ?? 'Usuario';
    final rol = data['rol']?.toString() ?? 'jugador';
    final puntos = (data['puntos'] as num?)?.toInt() ?? 0;

    final color = colorRanking(posicion, context);

    return Card(
      color: AppEstilos.tarjeta(context),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: posicion <= 3 ? color.withOpacity(0.38) : Colors.transparent,
            width: posicion <= 3 ? 1.1 : 0,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: color.withOpacity(0.16),
              child: Text(
                medallaRanking(posicion),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: posicion > 3 ? color : null,
                  fontSize: posicion > 3 ? 13 : 16,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppEstilos.textoPrincipal(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    textoRol(rol),
                    style: AppEstilos.textoSecundarioStyle(context),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              '$puntos pts',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget tarjetaDiasConPuntos({
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> usuariosDocs,
    required List<QueryDocumentSnapshot<Map<String, dynamic>>> pronosticosDocs,
  }) {
    if (usuarioFiltroId == null) {
      return const SizedBox.shrink();
    }

    final nombre = nombreUsuarioSeleccionado(usuariosDocs);
    final dias = diasConPuntosJugador(pronosticosDocs);

    return Card(
      color: AppEstilos.tarjetaSuave(context),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Días con puntos de $nombre',
              style: AppEstilos.tituloTarjeta(context),
            ),
            const SizedBox(height: 6),
            Text(
              fechasSeleccionadas.isEmpty
                  ? 'Se muestran todos los días donde consiguió puntos.'
                  : 'Se muestran solo los días seleccionados donde consiguió puntos.',
              style: AppEstilos.textoSecundarioStyle(context),
            ),
            const SizedBox(height: 12),
            if (dias.isEmpty)
              Text(
                'No consiguió puntos en el filtro seleccionado.',
                style: AppEstilos.textoSecundarioStyle(context),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: dias.map((entry) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppEstilos.tarjeta(context),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppEstilos.verdePrincipal(
                          context,
                        ).withOpacity(0.25),
                      ),
                    ),
                    child: Text(
                      '${entry.key} • ${entry.value} pts',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppEstilos.verdePrincipal(context),
                      ),
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget tarjetaSinResultados() {
    return Card(
      color: AppEstilos.tarjeta(context),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.search_off,
              size: 48,
              color: AppEstilos.textoSecundario(context),
            ),
            const SizedBox(height: 12),
            Text(
              'No hay datos para el filtro seleccionado.',
              textAlign: TextAlign.center,
              style: AppEstilos.tituloTarjeta(context),
            ),
            const SizedBox(height: 6),
            Text(
              'Prueba limpiando los filtros o seleccionando otros días.',
              textAlign: TextAlign.center,
              style: AppEstilos.textoSecundarioStyle(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget errorCargando(String texto) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          texto,
          textAlign: TextAlign.center,
          style: AppEstilos.textoNormal(context),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppEstilos.fondo(context),
      appBar: AppBar(title: const Text('Ranking')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('usuarios')
            .where('activo', isEqualTo: true)
            .orderBy('puntosActuales', descending: true)
            .snapshots(),
        builder: (context, usuariosSnapshot) {
          if (usuariosSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (usuariosSnapshot.hasError) {
            return errorCargando(
              'Error al cargar usuarios:\n${usuariosSnapshot.error}',
            );
          }

          return FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
            future: FirebaseFirestore.instance
                .collection('resultados')
                .orderBy('fecha', descending: true)
                .get(),
            builder: (context, resultadosSnapshot) {
              if (resultadosSnapshot.hasError) {
                return errorCargando(
                  'Error al cargar días:\n${resultadosSnapshot.error}',
                );
              }

              return FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
                future: FirebaseFirestore.instance
                    .collection('pronosticos')
                    .get(),
                builder: (context, pronosticosSnapshot) {
                  if (pronosticosSnapshot.hasError) {
                    return errorCargando(
                      'Error al cargar pronósticos:\n${pronosticosSnapshot.error}',
                    );
                  }

                  final usuariosDocs = usuariosSnapshot.data?.docs ?? [];
                  final resultadosDocs = resultadosSnapshot.data?.docs ?? [];
                  final pronosticosDocs = pronosticosSnapshot.data?.docs ?? [];

                  final fechasDisponibles = obtenerFechasDisponibles(
                    resultadosDocs,
                  );

                  final ranking = construirRanking(
                    usuariosDocs: usuariosDocs,
                    pronosticosDocs: pronosticosDocs,
                  );

                  final hayFiltros =
                      fechasSeleccionadas.isNotEmpty || usuarioFiltroId != null;

                  final mayorPuntaje = ranking.isEmpty
                      ? 0
                      : (ranking.first['puntos'] as num?)?.toInt() ?? 0;

                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          tarjetaResumenRanking(
                            context: context,
                            totalJugadores: ranking.length,
                            mayorPuntaje: mayorPuntaje,
                            hayFiltros: hayFiltros,
                          ),
                          const SizedBox(height: 12),

                          tarjetaFiltrosRanking(
                            usuariosDocs: usuariosDocs,
                            fechasDisponibles: fechasDisponibles,
                          ),

                          if (usuarioFiltroId != null) ...[
                            const SizedBox(height: 12),
                            tarjetaDiasConPuntos(
                              usuariosDocs: usuariosDocs,
                              pronosticosDocs: pronosticosDocs,
                            ),
                          ],

                          const SizedBox(height: 16),
                          Text(
                            hayFiltros
                                ? 'Resultado del filtro'
                                : 'Participantes',
                            style: AppEstilos.tituloTarjeta(context),
                          ),
                          const SizedBox(height: 8),

                          if (ranking.isEmpty)
                            tarjetaSinResultados()
                          else
                            ...ranking.asMap().entries.map((entry) {
                              final index = entry.key;
                              final data = entry.value;

                              return tarjetaJugadorRankingCompacta(
                                context: context,
                                posicion: index + 1,
                                data: data,
                              );
                            }),

                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class RegistrarResultadosPage extends StatefulWidget {
  final String adminUid;

  const RegistrarResultadosPage({super.key, required this.adminUid});

  @override
  State<RegistrarResultadosPage> createState() =>
      _RegistrarResultadosPageState();
}

class _RegistrarResultadosPageState extends State<RegistrarResultadosPage> {
  final fechaController = TextEditingController(
    text: fechaDefaultMundialTexto(),
  );

  final p1LocalRealController = TextEditingController();
  final p1VisitanteRealController = TextEditingController();
  final p2LocalRealController = TextEditingController();
  final p2VisitanteRealController = TextEditingController();
  late Future<DatosDiaPronostico?> datosDiaFuture;

  bool procesando = false;
  String? mensaje;

  bool existeResultadoActual = false;
  bool formularioResultadoBloqueado = false;
  String? resultadoCargadoFecha;

  @override
  void initState() {
    super.initState();
    datosDiaFuture = cargarDatosDelDia();
  }

  @override
  void dispose() {
    fechaController.dispose();
    p1LocalRealController.dispose();
    p1VisitanteRealController.dispose();
    p2LocalRealController.dispose();
    p2VisitanteRealController.dispose();
    super.dispose();
  }

  int? leerMarcador(TextEditingController controller) {
    final texto = controller.text.trim();

    if (texto.isEmpty) {
      return null;
    }

    return int.tryParse(texto);
  }

  Future<DatosDiaPronostico?> cargarDatosDelDia() async {
    final fecha = fechaController.text.trim();

    final diaDoc = await FirebaseFirestore.instance
        .collection('dias_pronostico')
        .doc(fecha)
        .get();

    if (!diaDoc.exists) {
      return null;
    }

    final diaData = diaDoc.data()!;

    final partido1Id = diaData['partido1Id']?.toString() ?? '';
    final partido2Id = diaData['partido2Id']?.toString() ?? '';

    if (partido1Id.isEmpty || partido2Id.isEmpty) {
      throw Exception('El día de pronóstico no tiene partidos válidos.');
    }

    final partido1Doc = await FirebaseFirestore.instance
        .collection('partidos')
        .doc(partido1Id)
        .get();

    final partido2Doc = await FirebaseFirestore.instance
        .collection('partidos')
        .doc(partido2Id)
        .get();

    if (!partido1Doc.exists || !partido2Doc.exists) {
      throw Exception('Uno de los partidos seleccionados no existe.');
    }

    return DatosDiaPronostico(
      fecha: fecha,
      estado: diaData['estado']?.toString() ?? 'abierto',
      partido1Id: partido1Id,
      partido2Id: partido2Id,
      partido1: partido1Doc.data()!,
      partido2: partido2Doc.data()!,
    );
  }

  String nombrePartido(Map<String, dynamic> partido) {
    final local = partido['equipoLocal']?.toString() ?? '';
    final visitante = partido['equipoVisitante']?.toString() ?? '';
    return '$local vs $visitante';
  }

  String detallePartido(Map<String, dynamic> partido) {
    final fecha = partido['fecha']?.toString() ?? '';
    final hora = partido['hora']?.toString() ?? '';
    final fase = partido['fase']?.toString() ?? '';
    final sede = partido['sede']?.toString() ?? '';

    return '$fecha • $hora • $fase\n$sede';
  }

  Future<String> obtenerOCrearCicloActivo(String fecha) async {
    final firestore = FirebaseFirestore.instance;

    final configRef = firestore.collection('configuracion').doc('juego');
    final configDoc = await configRef.get();

    final configData = configDoc.data();
    final cicloActivoId = configData?['cicloActivoId']?.toString();

    if (cicloActivoId != null && cicloActivoId.isNotEmpty) {
      final cicloDoc = await firestore
          .collection('ciclos')
          .doc(cicloActivoId)
          .get();

      if (cicloDoc.exists && cicloDoc.data()?['estado'] == 'activo') {
        return cicloActivoId;
      }
    }

    final numeroActual =
        (configData?['numeroCicloActual'] as num?)?.toInt() ?? 0;
    final nuevoNumero = numeroActual + 1;
    final nuevoCicloId = 'ciclo_${nuevoNumero.toString().padLeft(3, '0')}';

    final batch = firestore.batch();

    batch.set(firestore.collection('ciclos').doc(nuevoCicloId), {
      'cicloId': nuevoCicloId,
      'numero': nuevoNumero,
      'estado': 'activo',
      'fechaInicio': fecha,
      'fechaFin': null,
      'motivoCierre': null,
      'ganadoresIds': [],
      'ganadoresNombres': [],
      'creadoEn': FieldValue.serverTimestamp(),
    });

    batch.set(configRef, {
      'cicloActivoId': nuevoCicloId,
      'numeroCicloActual': nuevoNumero,
      'actualizadoEn': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await batch.commit();

    return nuevoCicloId;
  }

  void cargarResultadoEnFormularioSiExiste({
    required String fecha,
    required Map<String, dynamic> data,
  }) {
    if (resultadoCargadoFecha == fecha && existeResultadoActual) {
      return;
    }

    resultadoCargadoFecha = fecha;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      p1LocalRealController.text = '${data['p1LocalReal'] ?? ''}';
      p1VisitanteRealController.text = '${data['p1VisitanteReal'] ?? ''}';
      p2LocalRealController.text = '${data['p2LocalReal'] ?? ''}';
      p2VisitanteRealController.text = '${data['p2VisitanteReal'] ?? ''}';

      setState(() {
        existeResultadoActual = true;
        formularioResultadoBloqueado = true;

        if (data['cicloCerrado'] == true) {
          mensaje =
              'Este resultado pertenece a un ciclo cerrado. No se puede modificar.';
        } else {
          mensaje = null;
        }
      });
    });
  }

  void prepararFormularioNuevoResultado(String fecha) {
    if (resultadoCargadoFecha == fecha && !existeResultadoActual) {
      return;
    }

    resultadoCargadoFecha = fecha;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      p1LocalRealController.clear();
      p1VisitanteRealController.clear();
      p2LocalRealController.clear();
      p2VisitanteRealController.clear();

      setState(() {
        existeResultadoActual = false;
        formularioResultadoBloqueado = false;
        mensaje = null;
      });
    });
  }

  Future<void> activarEdicionResultado() async {
    final fecha = fechaController.text.trim();

    if (fecha.isEmpty) {
      setState(() {
        mensaje = 'Selecciona una fecha válida.';
      });
      return;
    }

    final resultadoDoc = await FirebaseFirestore.instance
        .collection('resultados')
        .doc(fecha)
        .get();

    if (resultadoDoc.exists) {
      final data = resultadoDoc.data() ?? {};
      final cicloCerrado = data['cicloCerrado'] == true;

      if (cicloCerrado) {
        setState(() {
          formularioResultadoBloqueado = true;
          mensaje =
              'Este resultado pertenece a un ciclo cerrado. No se puede modificar.';
        });
        return;
      }
    }

    setState(() {
      formularioResultadoBloqueado = false;
      mensaje =
          'Ahora puedes editar el resultado real. Recuerda guardar los cambios.';
    });
  }

  Future<void> procesarResultados(DatosDiaPronostico datos) async {
    final p1LocalReal = leerMarcador(p1LocalRealController);
    final p1VisitanteReal = leerMarcador(p1VisitanteRealController);
    final p2LocalReal = leerMarcador(p2LocalRealController);
    final p2VisitanteReal = leerMarcador(p2VisitanteRealController);

    if (p1LocalReal == null ||
        p1VisitanteReal == null ||
        p2LocalReal == null ||
        p2VisitanteReal == null) {
      setState(() {
        mensaje = 'Debes ingresar todos los marcadores reales.';
      });
      return;
    }

    if (p1LocalReal < 0 ||
        p1VisitanteReal < 0 ||
        p2LocalReal < 0 ||
        p2VisitanteReal < 0) {
      setState(() {
        mensaje = 'Los goles no pueden ser negativos.';
      });
      return;
    }

    setState(() {
      procesando = true;
      mensaje = null;
    });

    try {
      final firestore = FirebaseFirestore.instance;
      final fecha = datos.fecha;

      final resultadoRef = firestore.collection('resultados').doc(fecha);
      final resultadoExistente = await resultadoRef.get();

      if (resultadoExistente.exists &&
          resultadoExistente.data()?['cicloCerrado'] == true) {
        if (!mounted) return;

        setState(() {
          procesando = false;
          mensaje =
              'Este resultado pertenece a un ciclo ya cerrado. No se puede modificar sin reabrir el ciclo manualmente.';
        });
        return;
      }

      final cicloId =
          resultadoExistente.data()?['cicloId']?.toString() ??
          await obtenerOCrearCicloActivo(fecha);

      final pronosticosSnapshot = await firestore
          .collection('pronosticos')
          .where('fecha', isEqualTo: fecha)
          .get();

      final batch = firestore.batch();

      final diaRef = firestore.collection('dias_pronostico').doc(fecha);

      final List<String> ganadoresIds = [];
      final List<String> ganadoresNombres = [];

      int totalPronosticosProcesados = 0;
      int totalPuntosEntregados = 0;
      int totalAjustePuntos = 0;

      for (final doc in pronosticosSnapshot.docs) {
        final data = doc.data();

        final usuarioId = data['usuarioId']?.toString() ?? '';
        final usuarioNombre = data['usuarioNombre']?.toString() ?? 'Usuario';

        final p1Local = (data['p1GolesLocal'] as num?)?.toInt();
        final p1Visitante = (data['p1GolesVisitante'] as num?)?.toInt();
        final p2Local = (data['p2GolesLocal'] as num?)?.toInt();
        final p2Visitante = (data['p2GolesVisitante'] as num?)?.toInt();

        if (usuarioId.isEmpty ||
            p1Local == null ||
            p1Visitante == null ||
            p2Local == null ||
            p2Visitante == null) {
          continue;
        }

        final puntosAnteriores = (data['puntosGanados'] as num?)?.toInt() ?? 0;

        final acertoPartido1 =
            p1Local == p1LocalReal && p1Visitante == p1VisitanteReal;

        final acertoPartido2 =
            p2Local == p2LocalReal && p2Visitante == p2VisitanteReal;

        final acertoAmbos = acertoPartido1 && acertoPartido2;

        int puntosGanados = 0;

        if (acertoPartido1) {
          puntosGanados++;
        }

        if (acertoPartido2) {
          puntosGanados++;
        }

        if (acertoAmbos) {
          ganadoresIds.add(usuarioId);
          ganadoresNombres.add(usuarioNombre);
        }

        final diferenciaPuntos = puntosGanados - puntosAnteriores;

        totalPronosticosProcesados++;
        totalPuntosEntregados += puntosGanados;
        totalAjustePuntos += diferenciaPuntos;

        batch.update(doc.reference, {
          'cicloId': cicloId,
          'estado': 'evaluado',
          'acertoPartido1': acertoPartido1,
          'acertoPartido2': acertoPartido2,
          'acertoAmbos': acertoAmbos,
          'puntosGanados': puntosGanados,
          'puntosAnteriores': puntosAnteriores,
          'ultimaDiferenciaPuntos': diferenciaPuntos,
          'evaluadoEn': FieldValue.serverTimestamp(),
        });

        if (diferenciaPuntos != 0) {
          final usuarioRef = firestore.collection('usuarios').doc(usuarioId);

          batch.update(usuarioRef, {
            'puntosActuales': FieldValue.increment(diferenciaPuntos),
          });
        }
      }

      batch.set(resultadoRef, {
        'fecha': fecha,
        'cicloId': cicloId,
        'cicloCerrado': false,
        'partido1Id': datos.partido1Id,
        'partido2Id': datos.partido2Id,
        'partido1Nombre': nombrePartido(datos.partido1),
        'partido2Nombre': nombrePartido(datos.partido2),
        'p1LocalReal': p1LocalReal,
        'p1VisitanteReal': p1VisitanteReal,
        'p2LocalReal': p2LocalReal,
        'p2VisitanteReal': p2VisitanteReal,
        'registradoPor': widget.adminUid,
        'registradoEn': FieldValue.serverTimestamp(),
        'totalPronosticosProcesados': totalPronosticosProcesados,
        'totalPuntosEntregados': totalPuntosEntregados,
        'totalAjustePuntos': totalAjustePuntos,
        'hayGanador': ganadoresIds.isNotEmpty,
        'ganadoresIds': ganadoresIds,
        'ganadoresNombres': ganadoresNombres,

        'partido1Local': datos.partido1['equipoLocal'],
        'partido1Visitante': datos.partido1['equipoVisitante'],
        'partido1CodigoLocal': datos.partido1['codigoLocal'] ?? '',
        'partido1CodigoVisitante': datos.partido1['codigoVisitante'] ?? '',
        'partido1BanderaLocalUrl': datos.partido1['banderaLocalUrl'] ?? '',
        'partido1BanderaVisitanteUrl':
            datos.partido1['banderaVisitanteUrl'] ?? '',

        'partido2Local': datos.partido2['equipoLocal'],
        'partido2Visitante': datos.partido2['equipoVisitante'],
        'partido2CodigoLocal': datos.partido2['codigoLocal'] ?? '',
        'partido2CodigoVisitante': datos.partido2['codigoVisitante'] ?? '',
        'partido2BanderaLocalUrl': datos.partido2['banderaLocalUrl'] ?? '',
        'partido2BanderaVisitanteUrl':
            datos.partido2['banderaVisitanteUrl'] ?? '',
      }, SetOptions(merge: true));

      batch.update(diaRef, {
        'cicloId': cicloId,
        'estado': 'cerrado',
        'resultadoRegistrado': true,
        'cerradoEn': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      final premiosCalculados = await calcularPremiosPendientes(
        fechaGanadora: fecha,
        cicloId: cicloId,
        ganadoresIds: ganadoresIds,
        ganadoresNombres: ganadoresNombres,
      );

      if (!mounted) return;

      String textoFinal =
          'Resultados registrados correctamente.\n\n'
          'Ciclo: $cicloId\n'
          'Pronósticos procesados: $totalPronosticosProcesados\n'
          'Puntos actuales del día: $totalPuntosEntregados\n'
          'Ajuste aplicado a la tabla: $totalAjustePuntos';

      if (ganadoresNombres.isNotEmpty) {
        textoFinal += '\n\n🏆 Ganador(es): ${ganadoresNombres.join(', ')}';

        if (premiosCalculados.isNotEmpty) {
          for (final premio in premiosCalculados) {
            final ganadorNombre =
                premio['ganadorNombre']?.toString() ?? 'Ganador';
            final montoPremio =
                (premio['montoPremio'] as num?)?.toDouble() ?? 0;
            final diasIncluidos = premio['diasIncluidos'];

            String diasTexto = 'Sin días incluidos';

            if (diasIncluidos is List && diasIncluidos.isNotEmpty) {
              diasTexto = diasIncluidos
                  .map((dia) {
                    if (dia is Map) {
                      final fechaDia = dia['fecha']?.toString() ?? '';
                      final montoAsignado =
                          (dia['montoAsignadoAlGanador'] as num?)?.toDouble() ??
                          0;
                      final montoDelDia =
                          (dia['montoDisponibleDelDia'] as num?)?.toDouble() ??
                          0;
                      final cantidadGanadores =
                          (dia['cantidadGanadoresElegibles'] as num?)
                              ?.toInt() ??
                          1;

                      return '$fechaDia: ${formatoDinero(montoAsignado)} de ${formatoDinero(montoDelDia)} dividido entre $cantidadGanadores';
                    }

                    return '';
                  })
                  .where((texto) => texto.isNotEmpty)
                  .join(', ');
            }

            textoFinal +=
                '\n\nPremio calculado para $ganadorNombre: ${formatoDinero(montoPremio)}'
                '\nDías incluidos: $diasTexto';
          }
        }

        textoFinal +=
            '\n\nEl premio queda pendiente de entrega. Puedes confirmarlo desde la tarjeta de resultado registrado.';
      }

      setState(() {
        procesando = false;
        existeResultadoActual = true;
        formularioResultadoBloqueado = true;
        mensaje = textoFinal;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Resultados procesados correctamente')),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje = 'Error al procesar resultados: $e';
      });
    }
  }

  Future<List<Map<String, dynamic>>> calcularPremiosPendientes({
    required String fechaGanadora,
    required String cicloId,
    required List<String> ganadoresIds,
    required List<String> ganadoresNombres,
  }) async {
    final firestore = FirebaseFirestore.instance;

    final premiosAnterioresSnapshot = await firestore
        .collection('premios')
        .where('fechaGanadora', isEqualTo: fechaGanadora)
        .get();

    if (premiosAnterioresSnapshot.docs.isNotEmpty) {
      final batchEliminar = firestore.batch();

      for (final doc in premiosAnterioresSnapshot.docs) {
        final data = doc.data();
        final estado = data['estado']?.toString() ?? '';

        if (estado == 'pendiente_entrega' || estado == 'calculado') {
          batchEliminar.delete(doc.reference);
        }
      }

      await batchEliminar.commit();
    }

    if (ganadoresIds.isEmpty) {
      await firestore.collection('resultados').doc(fechaGanadora).set({
        'premiosPendientes': [],
        'montoPremioTotalCalculado': 0,
        'diasPremioTotal': [],
        'diasNoRepartidos': [],
        'montoNoRepartido': 0,
        'reglaPremio': 'reparto_por_dia_solo_entre_ganadores_que_participaron',
        'premioCalculadoEn': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      return [];
    }

    final Map<String, String> nombresGanadores = {};

    for (int i = 0; i < ganadoresIds.length; i++) {
      final id = ganadoresIds[i];
      final nombre = i < ganadoresNombres.length
          ? ganadoresNombres[i]
          : 'Ganador';
      nombresGanadores[id] = nombre;
    }

    final Map<String, Set<String>> fechasParticipadasPorGanador = {};

    for (final ganadorId in ganadoresIds) {
      final participacionesSnapshot = await firestore
          .collection('participaciones')
          .where('usuarioId', isEqualTo: ganadorId)
          .get();

      final fechas = participacionesSnapshot.docs
          .map((doc) {
            final data = doc.data();
            return data['fecha']?.toString() ?? '';
          })
          .where((fecha) => fecha.isNotEmpty)
          .toSet();

      fechasParticipadasPorGanador[ganadorId] = fechas;
    }

    final fondosSnapshot = await firestore.collection('fondos_dia').get();

    final fondosDisponibles = fondosSnapshot.docs.where((doc) {
      final data = doc.data();

      final estado = data['estado']?.toString() ?? 'disponible';
      final montoDisponible =
          (data['montoDisponible'] as num?)?.toDouble() ?? 0;

      return estado == 'disponible' && montoDisponible > 0;
    }).toList();

    fondosDisponibles.sort((a, b) {
      final fechaA = a.data()['fecha']?.toString() ?? a.id;
      final fechaB = b.data()['fecha']?.toString() ?? b.id;
      return fechaA.compareTo(fechaB);
    });

    final Map<String, Map<String, dynamic>> premiosPorGanador = {};

    for (final ganadorId in ganadoresIds) {
      premiosPorGanador[ganadorId] = {
        'premioId': '${fechaGanadora}_$ganadorId',
        'fechaGanadora': fechaGanadora,
        'cicloId': cicloId,
        'ganadorId': ganadorId,
        'ganadorNombre': nombresGanadores[ganadorId] ?? 'Ganador',
        'montoPremio': 0.0,
        'diasIncluidos': <Map<String, dynamic>>[],
        'diasIncluidosFechas': <String>[],
        'estado': 'pendiente_entrega',
        'creadoPor': widget.adminUid,
      };
    }

    final List<Map<String, dynamic>> diasNoRepartidos = [];
    final Set<String> diasPremioTotal = {};

    double montoPremioTotalCalculado = 0;
    double montoNoRepartido = 0;

    for (final fondoDoc in fondosDisponibles) {
      final fondoData = fondoDoc.data();

      final fechaFondo = fondoData['fecha']?.toString() ?? fondoDoc.id;

      // No se puede usar dinero de días posteriores al día ganador.
      if (fechaFondo.compareTo(fechaGanadora) > 0) {
        continue;
      }

      final montoDisponible =
          (fondoData['montoDisponible'] as num?)?.toDouble() ?? 0;
      final montoTotal = (fondoData['montoTotal'] as num?)?.toDouble() ?? 0;

      if (montoDisponible <= 0) {
        continue;
      }

      final ganadoresElegiblesIds = ganadoresIds.where((ganadorId) {
        final fechas = fechasParticipadasPorGanador[ganadorId] ?? <String>{};
        return fechas.contains(fechaFondo);
      }).toList();

      if (ganadoresElegiblesIds.isEmpty) {
        montoNoRepartido += montoDisponible;

        diasNoRepartidos.add({
          'fecha': fechaFondo,
          'montoDisponible': montoDisponible,
          'montoTotal': montoTotal,
          'motivo': 'Ningún ganador participó este día',
        });

        continue;
      }

      final cantidadGanadoresElegibles = ganadoresElegiblesIds.length;
      final montoPorGanador = montoDisponible / cantidadGanadoresElegibles;
      final porcentajeDelDia = 100 / cantidadGanadoresElegibles;

      final ganadoresElegiblesNombres = ganadoresElegiblesIds.map((id) {
        return nombresGanadores[id] ?? 'Ganador';
      }).toList();

      diasPremioTotal.add(fechaFondo);
      montoPremioTotalCalculado += montoDisponible;

      for (final ganadorId in ganadoresElegiblesIds) {
        final premio = premiosPorGanador[ganadorId];

        if (premio == null) {
          continue;
        }

        final montoActual = (premio['montoPremio'] as num?)?.toDouble() ?? 0;
        final diasIncluidos =
            premio['diasIncluidos'] as List<Map<String, dynamic>>;
        final diasIncluidosFechas =
            premio['diasIncluidosFechas'] as List<String>;

        premio['montoPremio'] = montoActual + montoPorGanador;

        diasIncluidos.add({
          'fecha': fechaFondo,
          'montoDisponibleDelDia': montoDisponible,
          'montoTotalDelDia': montoTotal,
          'montoAsignadoAlGanador': montoPorGanador,
          'porcentajeDelDia': porcentajeDelDia,
          'cantidadGanadoresElegibles': cantidadGanadoresElegibles,
          'ganadoresElegiblesIds': ganadoresElegiblesIds,
          'ganadoresElegiblesNombres': ganadoresElegiblesNombres,
        });

        diasIncluidosFechas.add(fechaFondo);
      }
    }

    final List<Map<String, dynamic>> premiosCalculados = [];

    for (final ganadorId in ganadoresIds) {
      final premio = premiosPorGanador[ganadorId];

      if (premio == null) {
        continue;
      }

      final premioId =
          premio['premioId']?.toString() ?? '${fechaGanadora}_$ganadorId';

      await firestore.collection('premios').doc(premioId).set({
        ...premio,
        'creadoEn': FieldValue.serverTimestamp(),
        'actualizadoEn': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      premiosCalculados.add(Map<String, dynamic>.from(premio));
    }

    await firestore.collection('resultados').doc(fechaGanadora).set({
      'premiosPendientes': premiosCalculados,
      'montoPremioTotalCalculado': montoPremioTotalCalculado,
      'diasPremioTotal': diasPremioTotal.toList(),
      'diasNoRepartidos': diasNoRepartidos,
      'montoNoRepartido': montoNoRepartido,
      'reglaPremio': 'reparto_por_dia_solo_entre_ganadores_que_participaron',
      'premioCalculadoEn': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return premiosCalculados;
  }

  Future<bool> confirmarEntregaPremioDialogo() async {
    final confirmado = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('Confirmar premio entregado'),
          content: const Text(
            '¿Confirmas que el premio ya fue entregado presencialmente?\n\n'
            'Esta acción descontará los montos correspondientes del fondo acumulado y marcará el premio como entregado.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirmar entrega'),
            ),
          ],
        );
      },
    );

    return confirmado == true;
  }

  Future<void> confirmarPremioEntregado(String fechaGanadora) async {
    final confirmado = await confirmarEntregaPremioDialogo();

    if (!confirmado) return;

    setState(() {
      procesando = true;
      mensaje = null;
    });

    try {
      final firestore = FirebaseFirestore.instance;

      final premiosSnapshot = await firestore
          .collection('premios')
          .where('fechaGanadora', isEqualTo: fechaGanadora)
          .where('estado', isEqualTo: 'pendiente_entrega')
          .get();

      if (premiosSnapshot.docs.isEmpty) {
        if (!mounted) return;

        setState(() {
          procesando = false;
          mensaje = 'No hay premios pendientes de entrega para esta fecha.';
        });
        return;
      }

      final Map<String, double> descuentoPorDia = {};
      final Map<String, List<Map<String, dynamic>>> detallePorDia = {};

      double totalEntregado = 0;

      for (final premioDoc in premiosSnapshot.docs) {
        final premio = premioDoc.data();

        final ganadorId = premio['ganadorId']?.toString() ?? '';
        final ganadorNombre = premio['ganadorNombre']?.toString() ?? 'Ganador';
        final montoPremio = (premio['montoPremio'] as num?)?.toDouble() ?? 0;
        final diasIncluidos = premio['diasIncluidos'];

        totalEntregado += montoPremio;

        if (diasIncluidos is List) {
          for (final dia in diasIncluidos) {
            if (dia is! Map) continue;

            final fechaDia = dia['fecha']?.toString() ?? '';
            final montoAsignado =
                (dia['montoAsignadoAlGanador'] as num?)?.toDouble() ?? 0;

            if (fechaDia.isEmpty || montoAsignado <= 0) continue;

            descuentoPorDia[fechaDia] =
                (descuentoPorDia[fechaDia] ?? 0) + montoAsignado;

            detallePorDia.putIfAbsent(fechaDia, () => []);

            detallePorDia[fechaDia]!.add({
              'ganadorId': ganadorId,
              'ganadorNombre': ganadorNombre,
              'montoAsignado': montoAsignado,
              'fechaGanadora': fechaGanadora,
            });
          }
        }
      }

      final batch = firestore.batch();

      for (final entry in descuentoPorDia.entries) {
        final fechaDia = entry.key;
        final montoADescontar = entry.value;

        final fondoRef = firestore.collection('fondos_dia').doc(fechaDia);
        final fondoDoc = await fondoRef.get();

        if (!fondoDoc.exists) {
          continue;
        }

        final fondoData = fondoDoc.data() ?? {};
        final montoDisponibleActual =
            (fondoData['montoDisponible'] as num?)?.toDouble() ?? 0;

        double montoNuevo = montoDisponibleActual - montoADescontar;

        if (montoNuevo < 0.01) {
          montoNuevo = 0;
        }

        batch.set(fondoRef, {
          'montoDisponible': montoNuevo,
          'estado': montoNuevo <= 0 ? 'reclamado' : 'disponible',
          'ultimaFechaGanadora': fechaGanadora,
          'repartos': FieldValue.arrayUnion(detallePorDia[fechaDia] ?? []),
          'actualizadoPor': widget.adminUid,
          'actualizadoEn': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      for (final premioDoc in premiosSnapshot.docs) {
        final premio = premioDoc.data();

        final ganadorId = premio['ganadorId']?.toString() ?? '';
        final montoPremio = (premio['montoPremio'] as num?)?.toDouble() ?? 0;

        batch.set(premioDoc.reference, {
          'estado': 'entregado',
          'entregadoPor': widget.adminUid,
          'entregadoEn': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        if (ganadorId.isNotEmpty && montoPremio > 0) {
          final usuarioRef = firestore.collection('usuarios').doc(ganadorId);

          batch.set(usuarioRef, {
            'totalPremiosGanados': FieldValue.increment(montoPremio),
            'actualizadoPor': widget.adminUid,
            'actualizadoEn': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

          final movimientoRef = firestore.collection('movimientos_saldo').doc();

          batch.set(movimientoRef, {
            'tipo': 'premio_entregado',
            'usuarioId': ganadorId,
            'usuarioNombre': premio['ganadorNombre']?.toString() ?? 'Ganador',
            'fechaGanadora': fechaGanadora,
            'monto': montoPremio,
            'premioId': premioDoc.id,
            'descripcion': 'Premio entregado por ganar en $fechaGanadora',
            'registradoPor': widget.adminUid,
            'creadoEn': FieldValue.serverTimestamp(),
          });
        }
      }

      batch.set(
        firestore.collection('resultados').doc(fechaGanadora),
        {
          'premioEntregado': true,
          'premioEntregadoPor': widget.adminUid,
          'premioEntregadoEn': FieldValue.serverTimestamp(),
          'totalPremioEntregado': totalEntregado,
        },
        SetOptions(merge: true),
      );

      await batch.commit();

      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje =
            'Premio confirmado como entregado.\n\n'
            'Total entregado: ${formatoDinero(totalEntregado)}\n'
            'Los fondos correspondientes fueron descontados.';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Premio entregado y fondos actualizados')),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje = 'Error al confirmar premio entregado: $e';
      });
    }
  }

  Future<void> cerrarCicloYReiniciarPuntos(
    Map<String, dynamic> resultado,
  ) async {
    final hayGanador = resultado['hayGanador'] == true;
    final cicloCerrado = resultado['cicloCerrado'] == true;
    final premioEntregado = resultado['premioEntregado'] == true;

    if (!hayGanador) {
      setState(() {
        mensaje = 'No se puede cerrar este premio porque no hubo ganador.';
      });
      return;
    }

    if (!premioEntregado) {
      setState(() {
        mensaje =
            'Primero debes confirmar que el premio fue entregado antes de cerrar este ciclo.';
      });
      return;
    }

    if (cicloCerrado) {
      setState(() {
        mensaje = 'Este ciclo ya fue cerrado anteriormente.';
      });
      return;
    }

    setState(() {
      procesando = true;
      mensaje = null;
    });

    try {
      final firestore = FirebaseFirestore.instance;
      final fecha =
          resultado['fecha']?.toString() ?? fechaController.text.trim();

      if (fecha.isEmpty) {
        if (!mounted) return;

        setState(() {
          procesando = false;
          mensaje = 'No se pudo identificar la fecha del resultado.';
        });
        return;
      }

      final resultadoRef = firestore.collection('resultados').doc(fecha);
      final resultadoActualizado = await resultadoRef.get();

      if (!resultadoActualizado.exists) {
        if (!mounted) return;

        setState(() {
          procesando = false;
          mensaje = 'No se encontró el resultado registrado para esta fecha.';
        });
        return;
      }

      final resultadoData = resultadoActualizado.data() ?? {};

      if (resultadoData['cicloCerrado'] == true) {
        if (!mounted) return;

        setState(() {
          procesando = false;
          mensaje = 'Este ciclo ya fue cerrado anteriormente.';
        });
        return;
      }

      if (resultadoData['premioEntregado'] != true) {
        if (!mounted) return;

        setState(() {
          procesando = false;
          mensaje =
              'Primero debes confirmar que el premio fue entregado antes de cerrar este ciclo.';
        });
        return;
      }

      final cicloId =
          resultadoData['cicloId']?.toString() ??
          resultado['cicloId']?.toString() ??
          await obtenerOCrearCicloActivo(fecha);

      final configRef = firestore.collection('configuracion').doc('juego');
      final configDoc = await configRef.get();

      final numeroActual =
          (configDoc.data()?['numeroCicloActual'] as num?)?.toInt() ?? 1;

      final nuevoNumero = numeroActual + 1;
      final nuevoCicloId = 'ciclo_${nuevoNumero.toString().padLeft(3, '0')}';

      final usuariosSnapshot = await firestore
          .collection('usuarios')
          .where('activo', isEqualTo: true)
          .get();

      final tablaFinal = usuariosSnapshot.docs.map((doc) {
        final data = doc.data();

        return {
          'uid': doc.id,
          'nombre': data['nombre']?.toString() ?? 'Usuario',
          'email': data['email']?.toString() ?? '',
          'rol': data['rol']?.toString() ?? '',
          'puntosFinales': (data['puntosActuales'] as num?)?.toInt() ?? 0,
        };
      }).toList();

      tablaFinal.sort((a, b) {
        final puntosA = a['puntosFinales'] as int;
        final puntosB = b['puntosFinales'] as int;

        final comparacionPuntos = puntosB.compareTo(puntosA);

        if (comparacionPuntos != 0) {
          return comparacionPuntos;
        }

        final nombreA = a['nombre'].toString().toLowerCase();
        final nombreB = b['nombre'].toString().toLowerCase();

        return nombreA.compareTo(nombreB);
      });

      final ganadoresIds = List<String>.from(
        resultadoData['ganadoresIds'] ?? resultado['ganadoresIds'] ?? [],
      );

      final ganadoresNombres = List<String>.from(
        resultadoData['ganadoresNombres'] ??
            resultado['ganadoresNombres'] ??
            [],
      );

      final batch = firestore.batch();

      batch.set(firestore.collection('ciclos').doc(cicloId), {
        'cicloId': cicloId,
        'estado': 'cerrado',
        'fechaFin': fecha,
        'motivoCierre': 'premio_entregado',
        'ganadoresIds': ganadoresIds,
        'ganadoresNombres': ganadoresNombres,
        'tablaFinal': tablaFinal,
        'cerradoPor': widget.adminUid,
        'cerradoEn': FieldValue.serverTimestamp(),
        'actualizadoEn': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      batch.set(resultadoRef, {
        'cicloCerrado': true,
        'cicloCerradoPor': widget.adminUid,
        'cicloCerradoEn': FieldValue.serverTimestamp(),
        'actualizadoEn': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      batch.set(firestore.collection('ciclos').doc(nuevoCicloId), {
        'cicloId': nuevoCicloId,
        'numero': nuevoNumero,
        'estado': 'activo',
        'fechaInicio': fecha,
        'creadoPor': widget.adminUid,
        'creadoEn': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      batch.set(configRef, {
        'numeroCicloActual': nuevoNumero,
        'cicloActivoId': nuevoCicloId,
        'actualizadoPor': widget.adminUid,
        'actualizadoEn': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // IMPORTANTE:
      // Ya no se reinician puntosActuales.
      // El ranking permanece acumulado desde el día 1.

      await batch.commit();

      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje =
            'Ciclo cerrado correctamente.\n\n'
            'El premio quedó cerrado y se creó un nuevo ciclo para próximos acumulados.\n\n'
            'Los puntos del ranking NO fueron reiniciados.';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ciclo cerrado sin reiniciar puntos')),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje = 'Error al cerrar ciclo: $e';
      });
    }
  }

  Widget marcadorInput({
    required String label,
    required TextEditingController controller,
    required bool habilitado,
  }) {
    return Expanded(
      child: TextField(
        controller: controller,
        enabled: habilitado,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget tarjetaResultado({
    required String titulo,
    required Map<String, dynamic> partido,
    required TextEditingController localController,
    required TextEditingController visitanteController,
    required bool habilitado,
  }) {
    final local = partido['equipoLocal']?.toString() ?? 'Local';
    final visitante = partido['equipoVisitante']?.toString() ?? 'Visitante';

    return Card(
      color: AppEstilos.tarjeta(context),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titulo,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppEstilos.verdePrincipal(context),
              ),
            ),
            const SizedBox(height: 8),
            PartidoConBanderas(partido: partido, fontSize: 20),
            const SizedBox(height: 6),
            Text(
              detallePartido(partido),
              style: AppEstilos.textoSecundarioStyle(context),
            ),
            const SizedBox(height: 18),
            Text(
              'Marcador real',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppEstilos.textoPrincipal(context),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                marcadorInput(
                  label: local,
                  controller: localController,
                  habilitado: habilitado,
                ),
                const SizedBox(width: 12),
                const Text('-', style: TextStyle(fontSize: 24)),
                const SizedBox(width: 12),
                marcadorInput(
                  label: visitante,
                  controller: visitanteController,
                  habilitado: habilitado,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget resumenResultadoExistente() {
    final fecha = fechaController.text.trim();

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('resultados')
          .doc(fecha)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          prepararFormularioNuevoResultado(fecha);
          return const SizedBox.shrink();
        }

        final data = snapshot.data!.data()!;

        cargarResultadoEnFormularioSiExiste(fecha: fecha, data: data);

        final hayGanador = data['hayGanador'] == true;
        final cicloCerrado = data['cicloCerrado'] == true;
        final ganadores = data['ganadoresNombres'];
        final premioEntregado = data['premioEntregado'] == true;
        final montoPremioCalculado =
            (data['montoPremioTotalCalculado'] as num?)?.toDouble() ?? 0;
        final diasPremio = data['diasPremioTotal'];

        String textoGanador = 'No hubo';

        if (hayGanador && ganadores is List && ganadores.isNotEmpty) {
          textoGanador = ganadores.join(', ');
        } else if (hayGanador) {
          textoGanador = 'Sí hubo ganador';
        }

        return Card(
          color: AppEstilos.tarjetaSuave(context),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.fact_check,
                      color: AppEstilos.verdePrincipal(context),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Resultado registrado',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppEstilos.textoPrincipal(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '${data['partido1Nombre']}: ${data['p1LocalReal']} - ${data['p1VisitanteReal']}',
                  style: AppEstilos.textoNormal(context),
                ),
                Text(
                  '${data['partido2Nombre']}: ${data['p2LocalReal']} - ${data['p2VisitanteReal']}',
                  style: AppEstilos.textoNormal(context),
                ),
                const SizedBox(height: 12),
                Text(
                  'Premio entregado: ${premioEntregado ? 'Sí' : 'No'}',
                  style: AppEstilos.textoSecundarioStyle(context),
                ),
                Text(
                  'Ciclo cerrado: ${cicloCerrado ? 'Sí' : 'No'}',
                  style: AppEstilos.textoSecundarioStyle(context),
                ),
                if (hayGanador &&
                    !premioEntregado &&
                    montoPremioCalculado > 0) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: procesando
                          ? null
                          : () => confirmarPremioEntregado(
                              data['fecha']?.toString() ?? fecha,
                            ),
                      icon: const Icon(Icons.payments),
                      label: const Text('Confirmar premio entregado'),
                    ),
                  ),
                ],

                if (hayGanador && premioEntregado && !cicloCerrado) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: procesando
                          ? null
                          : () => cerrarCicloYReiniciarPuntos(data),
                      icon: const Icon(Icons.lock),
                      label: const Text('Cerrar premio del ciclo'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget selectorFechaResultado() {
    return Card(
      color: AppEstilos.tarjeta(context),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Fecha de resultados',
              style: AppEstilos.tituloTarjeta(context),
            ),
            const SizedBox(height: 14),
            SelectorFechaNavegable(
              controller: fechaController,
              label: 'Fecha',
              onFechaCambiada: (_) {
                setState(() {
                  mensaje = null;
                  resultadoCargadoFecha = null;
                  existeResultadoActual = false;
                  formularioResultadoBloqueado = false;

                  p1LocalRealController.clear();
                  p1VisitanteRealController.clear();
                  p2LocalRealController.clear();
                  p2VisitanteRealController.clear();

                  datosDiaFuture = cargarDatosDelDia();
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppEstilos.fondo(context),
      appBar: AppBar(title: const Text('Registrar resultados reales')),
      body: FutureBuilder<DatosDiaPronostico?>(
        future: datosDiaFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Error al cargar datos:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final datos = snapshot.data;

          if (datos == null) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    selectorFechaResultado(),
                    const SizedBox(height: 24),
                    Card(
                      color: AppEstilos.tarjeta(context),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Icon(
                              Icons.event_busy,
                              size: 54,
                              color: AppEstilos.textoSecundario(context),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No hay partidos seleccionados para la fecha ${fechaController.text.trim()}.',
                              textAlign: TextAlign.center,
                              style: AppEstilos.tituloTarjeta(context),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Cambia de día con las flechas o selecciona otra fecha desde el calendario.',
                              textAlign: TextAlign.center,
                              style: AppEstilos.textoSecundarioStyle(context),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Fecha de resultados',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            SelectorFechaNavegable(
                              controller: fechaController,
                              label: 'Fecha',
                              onFechaCambiada: (_) {
                                setState(() {
                                  mensaje = null;
                                  resultadoCargadoFecha = null;
                                  existeResultadoActual = false;
                                  formularioResultadoBloqueado = false;

                                  p1LocalRealController.clear();
                                  p1VisitanteRealController.clear();
                                  p2LocalRealController.clear();
                                  p2VisitanteRealController.clear();

                                  datosDiaFuture = cargarDatosDelDia();
                                });
                              },
                            ),
                            const SizedBox(height: 12),
                            Text('Estado actual: ${datos.estado}'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    resumenResultadoExistente(),
                    const SizedBox(height: 16),
                    tarjetaResultado(
                      titulo: 'Partido 1',
                      partido: datos.partido1,
                      localController: p1LocalRealController,
                      visitanteController: p1VisitanteRealController,
                      habilitado: !formularioResultadoBloqueado,
                    ),
                    const SizedBox(height: 16),
                    tarjetaResultado(
                      titulo: 'Partido 2',
                      partido: datos.partido2,
                      localController: p2LocalRealController,
                      visitanteController: p2VisitanteRealController,
                      habilitado: !formularioResultadoBloqueado,
                    ),
                    const SizedBox(height: 16),
                    if (mensaje != null)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: AppEstilos.cajaMensaje(
                          context,
                          exito:
                              !mensaje!.contains('Error') &&
                              !mensaje!.contains('No hay') &&
                              !mensaje!.contains('no se'),
                        ),
                        child: Text(
                          mensaje!,
                          style: AppEstilos.textoNormal(context),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: FilledButton.icon(
                              onPressed:
                                  procesando || formularioResultadoBloqueado
                                  ? null
                                  : () => procesarResultados(datos),
                              icon: procesando
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.fact_check),
                              label: const Text('Guardar'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton.icon(
                              onPressed:
                                  procesando ||
                                      !existeResultadoActual ||
                                      !formularioResultadoBloqueado
                                  ? null
                                  : activarEdicionResultado,
                              icon: const Icon(Icons.edit),
                              label: const Text('Editar'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class HistoricoPage extends StatelessWidget {
  const HistoricoPage({super.key});

  String textoGanador(Map<String, dynamic> data) {
    final hayGanador = data['hayGanador'] == true;

    if (!hayGanador) {
      return 'No hubo ganador';
    }

    final ganadores = data['ganadoresNombres'];

    if (ganadores is List && ganadores.isNotEmpty) {
      return 'Ganador: ${ganadores.join(', ')}';
    }

    return 'Hubo ganador';
  }

  Color colorEstadoResultado(BuildContext context, Map<String, dynamic> data) {
    final hayGanador = data['hayGanador'] == true;
    final premioEntregado = data['premioEntregado'] == true;

    if (hayGanador && premioEntregado) {
      return AppEstilos.verdePrincipal(context);
    }

    if (hayGanador) {
      return Colors.orange;
    }

    return Colors.blueGrey;
  }

  String estadoResultado(Map<String, dynamic> data) {
    final hayGanador = data['hayGanador'] == true;
    final premioEntregado = data['premioEntregado'] == true;

    if (hayGanador && premioEntregado) {
      return 'Premio entregado';
    }

    if (hayGanador) {
      return 'Premio pendiente';
    }

    return 'Sin ganador';
  }

  Widget tarjetaResumenHistorico({
    required BuildContext context,
    required int totalDias,
    required int diasConGanador,
  }) {
    return Card(
      color: AppEstilos.tarjetaSuave(context),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: AppEstilos.verdePrincipal(
                context,
              ).withOpacity(0.16),
              child: Icon(
                Icons.history,
                color: AppEstilos.verdePrincipal(context),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Días registrados',
                    style: AppEstilos.tituloTarjeta(context),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Consulta resultados, ganadores y pronósticos.',
                    style: AppEstilos.textoSecundarioStyle(context),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$totalDias',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppEstilos.textoPrincipal(context),
                  ),
                ),
                Text(
                  '$diasConGanador con ganador',
                  style: AppEstilos.textoSecundarioStyle(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget tarjetaResultadoHistorico({
    required BuildContext context,
    required QueryDocumentSnapshot<Map<String, dynamic>> doc,
  }) {
    final data = doc.data();

    final fecha = data['fecha']?.toString() ?? doc.id;

    final p1LocalReal = data['p1LocalReal'] ?? '-';
    final p1VisitanteReal = data['p1VisitanteReal'] ?? '-';
    final p2LocalReal = data['p2LocalReal'] ?? '-';
    final p2VisitanteReal = data['p2VisitanteReal'] ?? '-';

    final totalPronosticos = data['totalPronosticosProcesados'] ?? 0;
    final totalPuntos = data['totalPuntosEntregados'] ?? 0;

    final montoPremio =
        (data['montoPremioTotalCalculado'] as num?)?.toDouble() ?? 0;

    final colorEstado = colorEstadoResultado(context, data);
    final estado = estadoResultado(data);

    return Card(
      color: AppEstilos.tarjeta(context),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => HistoricoDetallePage(fecha: fecha),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: colorEstado.withOpacity(0.16),
                child: Icon(Icons.fact_check, color: colorEstado),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fecha,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: AppEstilos.textoPrincipal(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: colorEstado.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        estado,
                        style: TextStyle(
                          color: colorEstado,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    PartidoGuardadoConBanderas(
                      data: data,
                      prefijo: 'partido1',
                      fontSize: 15,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Resultado: $p1LocalReal - $p1VisitanteReal',
                      style: AppEstilos.textoNormal(context),
                    ),
                    const SizedBox(height: 10),
                    PartidoGuardadoConBanderas(
                      data: data,
                      prefijo: 'partido2',
                      fontSize: 15,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Resultado: $p2LocalReal - $p2VisitanteReal',
                      style: AppEstilos.textoNormal(context),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      textoGanador(data),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: colorEstado,
                      ),
                    ),
                    Text(
                      'Pronósticos: $totalPronosticos • Puntos entregados: $totalPuntos',
                      style: AppEstilos.textoSecundarioStyle(context),
                    ),
                    Text(
                      'Premio calculado: ${formatoDinero(montoPremio)}',
                      style: AppEstilos.textoSecundarioStyle(context),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: AppEstilos.textoSecundario(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppEstilos.fondo(context),
      appBar: AppBar(title: const Text('Histórico')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('resultados')
            .orderBy('fecha', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Error al cargar histórico:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: AppEstilos.textoNormal(context),
                ),
              ),
            );
          }

          final resultados = snapshot.data?.docs ?? [];

          if (resultados.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Card(
                  color: AppEstilos.tarjeta(context),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.history,
                          size: 56,
                          color: AppEstilos.textoSecundario(context),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Todavía no hay resultados registrados.',
                          textAlign: TextAlign.center,
                          style: AppEstilos.tituloTarjeta(context),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }

          final diasConGanador = resultados.where((doc) {
            final data = doc.data();
            return data['hayGanador'] == true;
          }).length;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  tarjetaResumenHistorico(
                    context: context,
                    totalDias: resultados.length,
                    diasConGanador: diasConGanador,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Resultados registrados',
                    style: AppEstilos.tituloTarjeta(context),
                  ),
                  const SizedBox(height: 10),
                  ...resultados.map(
                    (doc) =>
                        tarjetaResultadoHistorico(context: context, doc: doc),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class HistoricoDetallePage extends StatelessWidget {
  final String fecha;

  const HistoricoDetallePage({super.key, required this.fecha});

  Future<Map<String, dynamic>> cargarDetalle() async {
    final firestore = FirebaseFirestore.instance;

    final resultadoDoc = await firestore
        .collection('resultados')
        .doc(fecha)
        .get();

    final diaDoc = await firestore
        .collection('dias_pronostico')
        .doc(fecha)
        .get();

    final pronosticosSnapshot = await firestore
        .collection('pronosticos')
        .where('fecha', isEqualTo: fecha)
        .get();

    final pronosticos = pronosticosSnapshot.docs.map((doc) {
      return {'id': doc.id, ...doc.data()};
    }).toList();

    pronosticos.sort((a, b) {
      final nombreA = a['usuarioNombre']?.toString() ?? '';
      final nombreB = b['usuarioNombre']?.toString() ?? '';
      return nombreA.compareTo(nombreB);
    });

    return {
      'resultado': resultadoDoc.data(),
      'dia': diaDoc.data(),
      'pronosticos': pronosticos,
    };
  }

  String textoGanador(Map<String, dynamic> resultado) {
    final hayGanador = resultado['hayGanador'] == true;

    if (!hayGanador) {
      return 'No hubo ganador en este día.';
    }

    final ganadores = resultado['ganadoresNombres'];

    if (ganadores is List && ganadores.isNotEmpty) {
      return 'Ganador(es): ${ganadores.join(', ')}';
    }

    return 'Hubo ganador en este día.';
  }

  Color colorEstadoPronostico(
    BuildContext context,
    Map<String, dynamic> pronostico,
  ) {
    final acertoAmbos = pronostico['acertoAmbos'] == true;
    final acertoPartido1 = pronostico['acertoPartido1'] == true;
    final acertoPartido2 = pronostico['acertoPartido2'] == true;

    if (acertoAmbos) {
      return Colors.amber.shade700;
    }

    if (acertoPartido1 || acertoPartido2) {
      return AppEstilos.verdePrincipal(context);
    }

    return Colors.blueGrey;
  }

  Widget tarjetaResultado(
    BuildContext context,
    Map<String, dynamic> resultado,
  ) {
    final p1LocalReal = resultado['p1LocalReal'] ?? '-';
    final p1VisitanteReal = resultado['p1VisitanteReal'] ?? '-';
    final p2LocalReal = resultado['p2LocalReal'] ?? '-';
    final p2VisitanteReal = resultado['p2VisitanteReal'] ?? '-';

    final totalPronosticos = resultado['totalPronosticosProcesados'] ?? 0;
    final totalPuntos = resultado['totalPuntosEntregados'] ?? 0;
    final ajuste = resultado['totalAjustePuntos'] ?? 0;

    final montoPremio =
        (resultado['montoPremioTotalCalculado'] as num?)?.toDouble() ?? 0;
    final montoNoRepartido =
        (resultado['montoNoRepartido'] as num?)?.toDouble() ?? 0;

    final hayGanador = resultado['hayGanador'] == true;
    final premioEntregado = resultado['premioEntregado'] == true;
    final cicloCerrado = resultado['cicloCerrado'] == true;

    Color colorEstado = Colors.blueGrey;
    String estado = 'Sin ganador';

    if (hayGanador && premioEntregado) {
      colorEstado = AppEstilos.verdePrincipal(context);
      estado = 'Premio entregado';
    } else if (hayGanador) {
      colorEstado = Colors.orange;
      estado = 'Premio pendiente';
    }

    return Card(
      color: AppEstilos.tarjetaSuave(context),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: colorEstado.withOpacity(0.16),
                  child: Icon(Icons.fact_check, color: colorEstado),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'Resultado real - $fecha',
                    style: AppEstilos.tituloTarjeta(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: colorEstado.withOpacity(0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                estado,
                style: TextStyle(
                  color: colorEstado,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 18),
            PartidoGuardadoConBanderas(
              data: resultado,
              prefijo: 'partido1',
              fontSize: 16,
            ),
            const SizedBox(height: 6),
            Text(
              'Resultado: $p1LocalReal - $p1VisitanteReal',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppEstilos.textoPrincipal(context),
              ),
            ),
            const SizedBox(height: 14),
            PartidoGuardadoConBanderas(
              data: resultado,
              prefijo: 'partido2',
              fontSize: 16,
            ),
            const SizedBox(height: 6),
            Text(
              'Resultado: $p2LocalReal - $p2VisitanteReal',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppEstilos.textoPrincipal(context),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              textoGanador(resultado),
              style: TextStyle(fontWeight: FontWeight.bold, color: colorEstado),
            ),
            const SizedBox(height: 10),
            Text(
              'Pronósticos procesados: $totalPronosticos',
              style: AppEstilos.textoNormal(context),
            ),
            Text(
              'Puntos entregados del día: $totalPuntos',
              style: AppEstilos.textoNormal(context),
            ),
            Text(
              'Último ajuste aplicado a la tabla: $ajuste',
              style: AppEstilos.textoSecundarioStyle(context),
            ),
            const SizedBox(height: 10),
            Text(
              'Premio calculado: ${formatoDinero(montoPremio)}',
              style: AppEstilos.textoNormal(context),
            ),
            Text(
              'Monto no repartido: ${formatoDinero(montoNoRepartido)}',
              style: AppEstilos.textoSecundarioStyle(context),
            ),
            const SizedBox(height: 10),
            Text(
              'Premio entregado: ${premioEntregado ? 'Sí' : 'No'}',
              style: AppEstilos.textoSecundarioStyle(context),
            ),
            Text(
              'Ciclo cerrado: ${cicloCerrado ? 'Sí' : 'No'}',
              style: AppEstilos.textoSecundarioStyle(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget tarjetaPronostico(
    BuildContext context,
    Map<String, dynamic> pronostico,
  ) {
    final usuarioNombre = pronostico['usuarioNombre']?.toString() ?? 'Usuario';

    final p1GolesLocal = pronostico['p1GolesLocal'] ?? '-';
    final p1GolesVisitante = pronostico['p1GolesVisitante'] ?? '-';
    final p2GolesLocal = pronostico['p2GolesLocal'] ?? '-';
    final p2GolesVisitante = pronostico['p2GolesVisitante'] ?? '-';

    final acertoPartido1 = pronostico['acertoPartido1'] == true;
    final acertoPartido2 = pronostico['acertoPartido2'] == true;
    final acertoAmbos = pronostico['acertoAmbos'] == true;
    final puntosGanados = pronostico['puntosGanados'] ?? 0;

    final montoParticipacion =
        (pronostico['montoParticipacion'] as num?)?.toDouble() ?? 0;

    String estadoTexto = 'No acertó marcador exacto';

    if (acertoAmbos) {
      estadoTexto = '🏆 Acertó ambos partidos • Sumó 2 puntos';
    } else if (acertoPartido1 || acertoPartido2) {
      estadoTexto = 'Sumó 1 punto';
    }

    final colorEstado = colorEstadoPronostico(context, pronostico);

    return Card(
      color: AppEstilos.tarjeta(context),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: colorEstado.withOpacity(0.16),
                  child: Icon(
                    acertoAmbos ? Icons.emoji_events : Icons.person,
                    color: colorEstado,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    usuarioNombre,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppEstilos.textoPrincipal(context),
                    ),
                  ),
                ),
                Text(
                  '$puntosGanados pts',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colorEstado,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            PartidoGuardadoConBanderas(
              data: pronostico,
              prefijo: 'partido1',
              fontSize: 15,
            ),
            const SizedBox(height: 4),
            Text(
              'Pronóstico: $p1GolesLocal - $p1GolesVisitante',
              style: AppEstilos.textoNormal(context),
            ),
            const SizedBox(height: 10),
            PartidoGuardadoConBanderas(
              data: pronostico,
              prefijo: 'partido2',
              fontSize: 15,
            ),
            const SizedBox(height: 4),
            Text(
              'Pronóstico: $p2GolesLocal - $p2GolesVisitante',
              style: AppEstilos.textoNormal(context),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: colorEstado.withOpacity(0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                estadoTexto,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: colorEstado,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Aporte al fondo: ${formatoDinero(montoParticipacion)}',
              style: AppEstilos.textoSecundarioStyle(context),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppEstilos.fondo(context),
      appBar: AppBar(title: Text('Detalle $fecha')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: cargarDetalle(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Error al cargar detalle:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: AppEstilos.textoNormal(context),
                ),
              ),
            );
          }

          final data = snapshot.data ?? {};
          final resultado = data['resultado'] as Map<String, dynamic>?;
          final pronosticos =
              data['pronosticos'] as List<Map<String, dynamic>>? ?? [];

          if (resultado == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Card(
                  color: AppEstilos.tarjeta(context),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'No se encontró el resultado de este día.',
                      textAlign: TextAlign.center,
                      style: AppEstilos.textoNormal(context),
                    ),
                  ),
                ),
              ),
            );
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  tarjetaResultado(context, resultado),
                  const SizedBox(height: 20),
                  Text(
                    'Pronósticos registrados',
                    style: AppEstilos.tituloTarjeta(context),
                  ),
                  const SizedBox(height: 12),
                  if (pronosticos.isEmpty)
                    Card(
                      color: AppEstilos.tarjeta(context),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'No hubo pronósticos registrados para este día.',
                          style: AppEstilos.textoSecundarioStyle(context),
                        ),
                      ),
                    )
                  else
                    ...pronosticos.map(
                      (pronostico) => tarjetaPronostico(context, pronostico),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class CierreFinalRankingPage extends StatefulWidget {
  final String adminUid;

  const CierreFinalRankingPage({super.key, required this.adminUid});

  @override
  State<CierreFinalRankingPage> createState() => _CierreFinalRankingPageState();
}

class _CierreFinalRankingPageState extends State<CierreFinalRankingPage> {
  late Future<Map<String, dynamic>> simulacionFuture;
  bool procesando = false;
  String? mensaje;

  @override
  void initState() {
    super.initState();
    simulacionFuture = calcularSimulacion();
  }

  void refrescarSimulacion() {
    setState(() {
      mensaje = null;
      simulacionFuture = calcularSimulacion();
    });
  }

  bool usuarioValidoRanking(Map<String, dynamic> data) {
    final activo = data['activo'] == true;
    final rol = data['rol']?.toString() ?? 'jugador';

    return activo && (rol == 'jugador' || rol == 'administrador');
  }

  String textoRolCierre(String rol) {
    switch (rol) {
      case 'administrador':
        return 'Administrador';
      case 'jugador':
        return 'Jugador';
      default:
        return rol;
    }
  }

  Future<Map<String, dynamic>> calcularSimulacion() async {
    final firestore = FirebaseFirestore.instance;

    final usuariosSnap = await firestore.collection('usuarios').get();
    final fondosSnap = await firestore.collection('fondos_dia').get();
    final pronosticosSnap = await firestore.collection('pronosticos').get();

    final usuarios = usuariosSnap.docs
        .where((doc) {
          return usuarioValidoRanking(doc.data());
        })
        .map((doc) {
          final data = doc.data();

          return <String, dynamic>{
            'uid': doc.id,
            'nombre': data['nombre']?.toString() ?? 'Usuario',
            'email': data['email']?.toString() ?? '',
            'rol': data['rol']?.toString() ?? 'jugador',
            'puntos': (data['puntosActuales'] as num?)?.toInt() ?? 0,
            'posicionRanking': 0,
          };
        })
        .toList();

    usuarios.sort((a, b) {
      final puntosA = a['puntos'] as int;
      final puntosB = b['puntos'] as int;

      final comparacionPuntos = puntosB.compareTo(puntosA);

      if (comparacionPuntos != 0) {
        return comparacionPuntos;
      }

      return a['nombre'].toString().compareTo(b['nombre'].toString());
    });

    int posicionActual = 0;
    int? puntosAnterior;

    for (var i = 0; i < usuarios.length; i++) {
      final puntos = usuarios[i]['puntos'] as int;

      if (puntosAnterior == null || puntos != puntosAnterior) {
        posicionActual = i + 1;
        puntosAnterior = puntos;
      }

      usuarios[i]['posicionRanking'] = posicionActual;
    }

    final participacionesPorUsuario = <String, Set<String>>{};

    for (final doc in pronosticosSnap.docs) {
      final data = doc.data();

      final usuarioId = data['usuarioId']?.toString() ?? '';
      final fecha = data['fecha']?.toString() ?? '';

      if (usuarioId.isEmpty || fecha.isEmpty) {
        continue;
      }

      participacionesPorUsuario.putIfAbsent(usuarioId, () => <String>{});
      participacionesPorUsuario[usuarioId]!.add(fecha);
    }

    final fondos = fondosSnap.docs
        .map((doc) {
          final data = doc.data();

          final fecha = data['fecha']?.toString() ?? doc.id;
          final montoDisponible =
              (data['montoDisponible'] as num?)?.toDouble() ?? 0;
          final montoTotal = (data['montoTotal'] as num?)?.toDouble() ?? 0;

          return <String, dynamic>{
            'fecha': fecha,
            'docId': doc.id,
            'montoDisponible': montoDisponible,
            'montoTotal': montoTotal,
          };
        })
        .where((fondo) {
          return (fondo['montoDisponible'] as double) > 0;
        })
        .toList();

    fondos.sort((a, b) {
      return a['fecha'].toString().compareTo(b['fecha'].toString());
    });

    final disponiblePorFecha = <String, double>{};

    for (final fondo in fondos) {
      disponiblePorFecha[fondo['fecha'].toString()] =
          fondo['montoDisponible'] as double;
    }

    final premiosPorUsuario = <String, Map<String, dynamic>>{};
    final montoUsadoPorFecha = <String, double>{};
    final repartosPorFecha = <String, List<Map<String, dynamic>>>{};

    void agregarPremio({
      required Map<String, dynamic> usuario,
      required String fecha,
      required double montoDia,
      required double montoAsignado,
    }) {
      final uid = usuario['uid'].toString();

      premiosPorUsuario.putIfAbsent(uid, () {
        return <String, dynamic>{
          'usuarioId': uid,
          'usuarioNombre': usuario['nombre']?.toString() ?? 'Usuario',
          'rol': usuario['rol']?.toString() ?? 'jugador',
          'posicionRanking': usuario['posicionRanking'] ?? 0,
          'puntos': usuario['puntos'] ?? 0,
          'montoPremio': 0.0,
          'diasIncluidos': <Map<String, dynamic>>[],
        };
      });

      premiosPorUsuario[uid]!['montoPremio'] =
          (premiosPorUsuario[uid]!['montoPremio'] as double) + montoAsignado;

      final diasIncluidos =
          premiosPorUsuario[uid]!['diasIncluidos']
              as List<Map<String, dynamic>>;

      diasIncluidos.add({
        'fecha': fecha,
        'montoDia': montoDia,
        'montoAsignado': montoAsignado,
      });

      montoUsadoPorFecha[fecha] =
          (montoUsadoPorFecha[fecha] ?? 0) + montoAsignado;

      repartosPorFecha.putIfAbsent(fecha, () => <Map<String, dynamic>>[]);
      repartosPorFecha[fecha]!.add({
        'ganadorId': uid,
        'ganadorNombre': usuario['nombre']?.toString() ?? 'Usuario',
        'posicionRanking': usuario['posicionRanking'] ?? 0,
        'puntos': usuario['puntos'] ?? 0,
        'montoAsignado': montoAsignado,
        'origen': 'cierre_final_ranking',
      });
    }

    var index = 0;

    while (index < usuarios.length) {
      final puntosGrupo = usuarios[index]['puntos'] as int;

      final grupo = <Map<String, dynamic>>[];

      while (index < usuarios.length &&
          usuarios[index]['puntos'] == puntosGrupo) {
        grupo.add(usuarios[index]);
        index++;
      }

      for (final fondo in fondos) {
        final fecha = fondo['fecha'].toString();
        final montoDisponible = disponiblePorFecha[fecha] ?? 0;

        if (montoDisponible <= 0) {
          continue;
        }

        final elegibles = grupo.where((usuario) {
          final uid = usuario['uid'].toString();
          final participaciones = participacionesPorUsuario[uid] ?? <String>{};

          return participaciones.contains(fecha);
        }).toList();

        if (elegibles.isEmpty) {
          continue;
        }

        final montoPorGanador = montoDisponible / elegibles.length;

        for (final ganador in elegibles) {
          agregarPremio(
            usuario: ganador,
            fecha: fecha,
            montoDia: montoDisponible,
            montoAsignado: montoPorGanador,
          );
        }

        disponiblePorFecha[fecha] = 0;
      }

      final quedaFondo = disponiblePorFecha.values.any((monto) => monto > 0);

      if (!quedaFondo) {
        break;
      }
    }

    final premiosCalculados = premiosPorUsuario.values.toList();

    premiosCalculados.sort((a, b) {
      final posicionA = (a['posicionRanking'] as num?)?.toInt() ?? 0;
      final posicionB = (b['posicionRanking'] as num?)?.toInt() ?? 0;

      final comparacionPosicion = posicionA.compareTo(posicionB);

      if (comparacionPosicion != 0) {
        return comparacionPosicion;
      }

      final montoA = (a['montoPremio'] as num?)?.toDouble() ?? 0;
      final montoB = (b['montoPremio'] as num?)?.toDouble() ?? 0;

      return montoB.compareTo(montoA);
    });

    final totalDisponibleInicial = fondos.fold<double>(0, (total, fondo) {
      return total + ((fondo['montoDisponible'] as num?)?.toDouble() ?? 0);
    });

    final totalEntregado = premiosCalculados.fold<double>(0, (total, premio) {
      return total + ((premio['montoPremio'] as num?)?.toDouble() ?? 0);
    });

    final totalSobrante = disponiblePorFecha.values.fold<double>(0, (a, b) {
      return a + b;
    });

    final fondosSobrantes = disponiblePorFecha.entries
        .where((entry) {
          return entry.value > 0;
        })
        .map((entry) {
          return {'fecha': entry.key, 'montoDisponible': entry.value};
        })
        .toList();

    return {
      'rankingUsado': usuarios,
      'fondosDisponibles': fondos,
      'totalDisponibleInicial': totalDisponibleInicial,
      'totalEntregado': totalEntregado,
      'totalSobrante': totalSobrante,
      'premiosCalculados': premiosCalculados,
      'montoUsadoPorFecha': montoUsadoPorFecha,
      'repartosPorFecha': repartosPorFecha,
      'fondosSobrantes': fondosSobrantes,
    };
  }

  Future<void> confirmarCierreFinal(Map<String, dynamic> simulacion) async {
    final totalEntregado =
        (simulacion['totalEntregado'] as num?)?.toDouble() ?? 0;

    if (totalEntregado <= 0) {
      setState(() {
        mensaje = 'No hay monto disponible para entregar en este cierre.';
      });
      return;
    }

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Confirmar cierre final'),
          content: Text(
            '¿Estás seguro de cerrar el juego por ranking?\n\n'
            'Se registrarán premios finales por ${formatoDinero(totalEntregado)}.\n\n'
            'Esta acción marcará los fondos correspondientes como reclamados.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Confirmar cierre'),
            ),
          ],
        );
      },
    );

    if (confirmar != true) {
      return;
    }

    setState(() {
      procesando = true;
      mensaje = null;
    });

    try {
      final firestore = FirebaseFirestore.instance;

      final simulacionActual = await calcularSimulacion();

      final premios = (simulacionActual['premiosCalculados'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList();

      final totalEntregadoActual =
          (simulacionActual['totalEntregado'] as num?)?.toDouble() ?? 0;

      if (totalEntregadoActual <= 0 || premios.isEmpty) {
        if (!mounted) return;

        setState(() {
          procesando = false;
          mensaje =
              'No se pudo confirmar porque ya no hay fondo disponible para entregar.';
        });

        return;
      }

      final cierreRef = firestore.collection('cierres_finales').doc();

      final montoUsadoPorFecha = Map<String, dynamic>.from(
        simulacionActual['montoUsadoPorFecha'],
      );

      final repartosPorFecha = Map<String, dynamic>.from(
        simulacionActual['repartosPorFecha'],
      );

      final batch = firestore.batch();

      batch.set(cierreRef, {
        'estado': 'confirmado',
        'tipo': 'ranking_final',
        'adminUid': widget.adminUid,
        'totalDisponibleInicial':
            simulacionActual['totalDisponibleInicial'] ?? 0,
        'totalEntregado': totalEntregadoActual,
        'totalSobrante': simulacionActual['totalSobrante'] ?? 0,
        'rankingUsado': simulacionActual['rankingUsado'] ?? [],
        'premiosCalculados': premios,
        'fondosSobrantes': simulacionActual['fondosSobrantes'] ?? [],
        'creadoEn': FieldValue.serverTimestamp(),
      });

      for (final premio in premios) {
        final usuarioId = premio['usuarioId']?.toString() ?? '';
        final montoPremio = (premio['montoPremio'] as num?)?.toDouble() ?? 0;

        if (usuarioId.isEmpty || montoPremio <= 0) {
          continue;
        }

        final usuarioRef = firestore.collection('usuarios').doc(usuarioId);

        batch.update(usuarioRef, {
          'totalPremiosGanados': FieldValue.increment(montoPremio),
          'actualizadoEn': FieldValue.serverTimestamp(),
        });

        final premioRef = firestore
            .collection('premios_finales')
            .doc('${cierreRef.id}_$usuarioId');

        batch.set(premioRef, {
          'cierreFinalId': cierreRef.id,
          'usuarioId': usuarioId,
          'usuarioNombre': premio['usuarioNombre'] ?? 'Usuario',
          'posicionRanking': premio['posicionRanking'] ?? 0,
          'puntos': premio['puntos'] ?? 0,
          'montoPremio': montoPremio,
          'diasIncluidos': premio['diasIncluidos'] ?? [],
          'tipo': 'ranking_final',
          'estado': 'pendiente_entrega',
          'creadoEn': FieldValue.serverTimestamp(),
        });
      }

      for (final entry in montoUsadoPorFecha.entries) {
        final fecha = entry.key;
        final montoUsado = (entry.value as num?)?.toDouble() ?? 0;

        if (montoUsado <= 0) {
          continue;
        }

        final repartos = repartosPorFecha[fecha];

        final fondoRef = firestore.collection('fondos_dia').doc(fecha);

        batch.update(fondoRef, {
          'montoDisponible': 0,
          'estado': 'reclamado',
          'reclamadoPorCierreFinal': true,
          'cierreFinalId': cierreRef.id,
          'actualizadoEn': FieldValue.serverTimestamp(),
          if (repartos is List) 'repartos': FieldValue.arrayUnion(repartos),
        });
      }

      final cicloActivoSnapshot = await firestore
          .collection('ciclos')
          .where('estado', isEqualTo: 'activo')
          .limit(1)
          .get();

      if (cicloActivoSnapshot.docs.isNotEmpty) {
        final cicloRef = cicloActivoSnapshot.docs.first.reference;

        batch.update(cicloRef, {
          'estado': 'cerrado_final',
          'cierreFinalId': cierreRef.id,
          'cerradoEn': FieldValue.serverTimestamp(),
          'cerradoPor': widget.adminUid,
        });
      }

      await batch.commit();

      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje =
            'Cierre final confirmado correctamente. Total entregado: ${formatoDinero(totalEntregadoActual)}.';
        simulacionFuture = calcularSimulacion();
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje = 'Error al confirmar cierre final: $e';
      });
    }
  }

  Widget mensajeCierre() {
    if (mensaje == null) {
      return const SizedBox.shrink();
    }

    final esError = mensaje!.contains('Error') || mensaje!.contains('No se');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppEstilos.cajaMensaje(context, exito: !esError),
      child: Text(mensaje!, style: AppEstilos.textoNormal(context)),
    );
  }

  Widget tarjetaResumenCierre(Map<String, dynamic> simulacion) {
    final totalDisponible =
        (simulacion['totalDisponibleInicial'] as num?)?.toDouble() ?? 0;
    final totalEntregado =
        (simulacion['totalEntregado'] as num?)?.toDouble() ?? 0;
    final totalSobrante =
        (simulacion['totalSobrante'] as num?)?.toDouble() ?? 0;

    return Card(
      color: AppEstilos.tarjetaSuave(context),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: Colors.amber.withOpacity(0.18),
              child: Icon(
                Icons.emoji_events,
                color: Colors.amber.shade700,
                size: 30,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cierre final por ranking',
                    style: AppEstilos.tituloTarjeta(context),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Simula la distribución del fondo según puntos y días participados.',
                    style: AppEstilos.textoSecundarioStyle(context),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Fondo disponible: ${formatoDinero(totalDisponible)}',
                    style: AppEstilos.textoNormal(context),
                  ),
                  Text(
                    'Total a entregar: ${formatoDinero(totalEntregado)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppEstilos.verdePrincipal(context),
                    ),
                  ),
                  Text(
                    'Fondo sobrante: ${formatoDinero(totalSobrante)}',
                    style: AppEstilos.textoSecundarioStyle(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget tarjetaPremioFinal(Map<String, dynamic> premio) {
    final nombre = premio['usuarioNombre']?.toString() ?? 'Usuario';
    final rol = premio['rol']?.toString() ?? 'jugador';
    final posicion = (premio['posicionRanking'] as num?)?.toInt() ?? 0;
    final puntos = (premio['puntos'] as num?)?.toInt() ?? 0;
    final monto = (premio['montoPremio'] as num?)?.toDouble() ?? 0;

    final dias = premio['diasIncluidos'];

    return Card(
      color: AppEstilos.tarjeta(context),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.amber.withOpacity(0.18),
                  child: Text(
                    posicion == 1 ? '🥇' : '#$posicion',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    nombre,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppEstilos.textoPrincipal(context),
                    ),
                  ),
                ),
                Text(
                  formatoDinero(monto),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppEstilos.verdePrincipal(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${textoRolCierre(rol)} • $puntos pts',
              style: AppEstilos.textoSecundarioStyle(context),
            ),
            const SizedBox(height: 12),
            if (dias is List && dias.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: dias.map((dia) {
                  if (dia is! Map) {
                    return const SizedBox.shrink();
                  }

                  final fecha = dia['fecha']?.toString() ?? '';
                  final montoAsignado =
                      (dia['montoAsignado'] as num?)?.toDouble() ?? 0;

                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppEstilos.tarjetaSuave(context),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: AppEstilos.verdePrincipal(
                          context,
                        ).withOpacity(0.25),
                      ),
                    ),
                    child: Text(
                      '$fecha • ${formatoDinero(montoAsignado)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppEstilos.verdePrincipal(context),
                      ),
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }

  Widget tarjetaSobrantes(Map<String, dynamic> simulacion) {
    final sobrantes = simulacion['fondosSobrantes'];

    if (sobrantes is! List || sobrantes.isEmpty) {
      return Card(
        color: AppEstilos.tarjetaSuave(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'No quedaría fondo sobrante después del cierre.',
            style: AppEstilos.textoNormal(context),
          ),
        ),
      );
    }

    return Card(
      color: AppEstilos.tarjetaAdvertencia(context),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Fondos que quedarían sobrantes',
              style: AppEstilos.tituloTarjeta(context),
            ),
            const SizedBox(height: 8),
            Text(
              'Estos días no pudieron ser reclamados por ningún jugador elegible según el ranking.',
              style: AppEstilos.textoSecundarioStyle(context),
            ),
            const SizedBox(height: 12),
            ...sobrantes.map((fondo) {
              if (fondo is! Map) {
                return const SizedBox.shrink();
              }

              final fecha = fondo['fecha']?.toString() ?? '';
              final monto = (fondo['montoDisponible'] as num?)?.toDouble() ?? 0;

              return Text(
                '$fecha: ${formatoDinero(monto)}',
                style: AppEstilos.textoNormal(context),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget tarjetaRankingUsado(Map<String, dynamic> simulacion) {
    final ranking = simulacion['rankingUsado'];

    if (ranking is! List || ranking.isEmpty) {
      return const SizedBox.shrink();
    }

    return Card(
      color: AppEstilos.tarjeta(context),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ranking usado para el cierre',
              style: AppEstilos.tituloTarjeta(context),
            ),
            const SizedBox(height: 12),
            ...ranking.map((usuario) {
              if (usuario is! Map) {
                return const SizedBox.shrink();
              }

              final nombre = usuario['nombre']?.toString() ?? 'Usuario';
              final rol = usuario['rol']?.toString() ?? 'jugador';
              final puntos = (usuario['puntos'] as num?)?.toInt() ?? 0;
              final posicion =
                  (usuario['posicionRanking'] as num?)?.toInt() ?? 0;

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 42,
                      child: Text(
                        '#$posicion',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppEstilos.verdePrincipal(context),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        '$nombre • ${textoRolCierre(rol)}',
                        style: AppEstilos.textoNormal(context),
                      ),
                    ),
                    Text(
                      '$puntos pts',
                      style: AppEstilos.textoSecundarioStyle(context),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppEstilos.fondo(context),
      appBar: AppBar(
        title: const Text('Cierre final'),
        actions: [
          IconButton(
            tooltip: 'Actualizar simulación',
            onPressed: procesando ? null : refrescarSimulacion,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: simulacionFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Error al calcular cierre final:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: AppEstilos.textoNormal(context),
                ),
              ),
            );
          }

          final simulacion = snapshot.data ?? {};
          final premios = simulacion['premiosCalculados'];

          final totalEntregado =
              (simulacion['totalEntregado'] as num?)?.toDouble() ?? 0;

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  tarjetaResumenCierre(simulacion),

                  if (mensaje != null) ...[
                    const SizedBox(height: 16),
                    mensajeCierre(),
                  ],

                  if (procesando) ...[
                    const SizedBox(height: 16),
                    const Center(child: CircularProgressIndicator()),
                  ],

                  const SizedBox(height: 20),
                  Text(
                    'Distribución calculada',
                    style: AppEstilos.tituloTarjeta(context),
                  ),
                  const SizedBox(height: 10),

                  if (premios is! List || premios.isEmpty)
                    Card(
                      color: AppEstilos.tarjeta(context),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Text(
                          'No hay premios finales para entregar con los datos actuales.',
                          style: AppEstilos.textoSecundarioStyle(context),
                        ),
                      ),
                    )
                  else
                    ...premios.map((premio) {
                      if (premio is! Map<String, dynamic>) {
                        return const SizedBox.shrink();
                      }

                      return tarjetaPremioFinal(premio);
                    }),

                  const SizedBox(height: 16),
                  tarjetaSobrantes(simulacion),

                  const SizedBox(height: 16),
                  tarjetaRankingUsado(simulacion),

                  const SizedBox(height: 20),
                  SizedBox(
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: procesando || totalEntregado <= 0
                          ? null
                          : () => confirmarCierreFinal(simulacion),
                      icon: const Icon(Icons.emoji_events),
                      label: const Text('Confirmar cierre final'),
                    ),
                  ),

                  const SizedBox(height: 12),
                  Text(
                    'Revisa la simulación antes de confirmar. Una vez confirmado, los fondos usados quedarán marcados como reclamados.',
                    textAlign: TextAlign.center,
                    style: AppEstilos.textoSecundarioStyle(context),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class HerramientasDesarrolladorPage extends StatefulWidget {
  final String uid;

  const HerramientasDesarrolladorPage({super.key, required this.uid});

  @override
  State<HerramientasDesarrolladorPage> createState() =>
      _HerramientasDesarrolladorPageState();
}

class _HerramientasDesarrolladorPageState
    extends State<HerramientasDesarrolladorPage> {
  bool procesando = false;
  String? mensaje;

  Future<bool> confirmarEliminacion({
    required String titulo,
    required String contenido,
  }) async {
    final confirmado = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: Text(titulo),
          content: Text(contenido),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    return confirmado == true;
  }

  Future<int> eliminarColeccion(String nombreColeccion) async {
    final firestore = FirebaseFirestore.instance;
    int totalEliminados = 0;

    while (true) {
      final snapshot = await firestore
          .collection(nombreColeccion)
          .limit(400)
          .get();

      if (snapshot.docs.isEmpty) {
        break;
      }

      final batch = firestore.batch();

      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      totalEliminados += snapshot.docs.length;
    }

    return totalEliminados;
  }

  Future<void> reiniciarPuntosUsuarios() async {
    final firestore = FirebaseFirestore.instance;
    final usuariosSnapshot = await firestore.collection('usuarios').get();

    if (usuariosSnapshot.docs.isEmpty) {
      return;
    }

    final batch = firestore.batch();

    for (final doc in usuariosSnapshot.docs) {
      batch.update(doc.reference, {'puntosActuales': 0});
    }

    await batch.commit();
  }

  Future<void> limpiarReferenciasDeCiclos() async {
    final firestore = FirebaseFirestore.instance;

    final resultadosSnapshot = await firestore.collection('resultados').get();

    for (int i = 0; i < resultadosSnapshot.docs.length; i += 400) {
      final batch = firestore.batch();
      final grupo = resultadosSnapshot.docs.skip(i).take(400);

      for (final doc in grupo) {
        batch.update(doc.reference, {
          'cicloId': 'ciclo_001',
          'cicloCerrado': false,
          'cicloCerradoPor': FieldValue.delete(),
          'cicloCerradoEn': FieldValue.delete(),
          'nuevoCicloId': FieldValue.delete(),
        });
      }

      await batch.commit();
    }

    final diasSnapshot = await firestore.collection('dias_pronostico').get();

    for (int i = 0; i < diasSnapshot.docs.length; i += 400) {
      final batch = firestore.batch();
      final grupo = diasSnapshot.docs.skip(i).take(400);

      for (final doc in grupo) {
        batch.update(doc.reference, {'cicloId': FieldValue.delete()});
      }

      await batch.commit();
    }

    final pronosticosSnapshot = await firestore.collection('pronosticos').get();

    for (int i = 0; i < pronosticosSnapshot.docs.length; i += 400) {
      final batch = firestore.batch();
      final grupo = pronosticosSnapshot.docs.skip(i).take(400);

      for (final doc in grupo) {
        batch.update(doc.reference, {'cicloId': FieldValue.delete()});
      }

      await batch.commit();
    }
  }

  Future<void> eliminarCiclosYReiniciar() async {
    final confirmado = await confirmarEliminacion(
      titulo: 'Eliminar ciclos',
      contenido:
          '¿Estás seguro de que quieres eliminar todos los ciclos y reiniciar el juego al ciclo 1? Esta acción es irreversible.',
    );

    if (!confirmado) return;

    setState(() {
      procesando = true;
      mensaje = null;
    });

    try {
      final firestore = FirebaseFirestore.instance;

      final ciclosEliminados = await eliminarColeccion('ciclos');

      final batch = firestore.batch();

      batch.set(firestore.collection('ciclos').doc('ciclo_001'), {
        'cicloId': 'ciclo_001',
        'numero': 1,
        'estado': 'activo',
        'fechaInicio': null,
        'fechaFin': null,
        'motivoCierre': null,
        'ganadoresIds': [],
        'ganadoresNombres': [],
        'creadoPor': widget.uid,
        'creadoEn': FieldValue.serverTimestamp(),
      });

      batch.set(
        firestore.collection('configuracion').doc('juego'),
        {
          'cicloActivoId': 'ciclo_001',
          'numeroCicloActual': 1,
          'actualizadoPor': widget.uid,
          'actualizadoEn': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      await batch.commit();

      await limpiarReferenciasDeCiclos();
      await reiniciarPuntosUsuarios();

      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje =
            'Ciclos eliminados correctamente.\n\n'
            'Ciclos eliminados: $ciclosEliminados\n'
            'Nuevo ciclo activo: ciclo_001\n'
            'Resultados desbloqueados del ciclo anterior.\n'
            'Puntos actuales reiniciados a 0.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje = 'Error al eliminar ciclos: $e';
      });
    }
  }

  Future<void> limpiarEstadosDePronosticos() async {
    final firestore = FirebaseFirestore.instance;
    final pronosticosSnapshot = await firestore.collection('pronosticos').get();

    if (pronosticosSnapshot.docs.isEmpty) {
      return;
    }

    for (int i = 0; i < pronosticosSnapshot.docs.length; i += 400) {
      final batch = firestore.batch();
      final grupo = pronosticosSnapshot.docs.skip(i).take(400);

      for (final doc in grupo) {
        batch.update(doc.reference, {
          'estado': 'pendiente',
          'acertoPartido1': false,
          'acertoPartido2': false,
          'acertoAmbos': false,
          'puntosGanados': 0,
          'puntosAnteriores': FieldValue.delete(),
          'ultimaDiferenciaPuntos': FieldValue.delete(),
          'evaluadoEn': FieldValue.delete(),
          'cicloId': FieldValue.delete(),
        });
      }

      await batch.commit();
    }
  }

  Future<void> limpiarDiasPronostico() async {
    final firestore = FirebaseFirestore.instance;
    final diasSnapshot = await firestore.collection('dias_pronostico').get();

    if (diasSnapshot.docs.isEmpty) {
      return;
    }

    for (int i = 0; i < diasSnapshot.docs.length; i += 400) {
      final batch = firestore.batch();
      final grupo = diasSnapshot.docs.skip(i).take(400);

      for (final doc in grupo) {
        batch.update(doc.reference, {
          'estado': 'abierto',
          'resultadoRegistrado': false,
          'cerradoEn': FieldValue.delete(),
          'cicloId': FieldValue.delete(),
        });
      }

      await batch.commit();
    }
  }

  Future<void> eliminarResultadosRegistrados() async {
    final confirmado = await confirmarEliminacion(
      titulo: 'Eliminar resultados',
      contenido:
          '¿Estás seguro de que quieres eliminar todos los resultados registrados? Esta acción es irreversible.',
    );

    if (!confirmado) return;

    setState(() {
      procesando = true;
      mensaje = null;
    });

    try {
      final resultadosEliminados = await eliminarColeccion('resultados');

      await limpiarEstadosDePronosticos();
      await limpiarDiasPronostico();
      await reiniciarPuntosUsuarios();

      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje =
            'Resultados eliminados correctamente.\n\n'
            'Resultados eliminados: $resultadosEliminados\n'
            'Pronósticos regresados a estado pendiente.\n'
            'Días de pronóstico regresados a estado abierto.\n'
            'Puntos actuales reiniciados a 0.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje = 'Error al eliminar resultados: $e';
      });
    }
  }

  Future<void> reiniciarCamposEconomicosUsuarios({
    bool conservarAbonos = false,
  }) async {
    final firestore = FirebaseFirestore.instance;
    final usuariosSnapshot = await firestore.collection('usuarios').get();

    if (usuariosSnapshot.docs.isEmpty) {
      return;
    }

    for (int i = 0; i < usuariosSnapshot.docs.length; i += 400) {
      final batch = firestore.batch();
      final grupo = usuariosSnapshot.docs.skip(i).take(400);

      for (final doc in grupo) {
        final data = doc.data();

        final totalAbonado = conservarAbonos
            ? ((data['totalAbonado'] as num?)?.toDouble() ?? 0)
            : 0.0;

        batch.update(doc.reference, {
          'saldoDisponible': totalAbonado,
          'totalAbonado': totalAbonado,
          'totalGastado': 0,
          'totalPremiosGanados': 0,
          'actualizadoPor': widget.uid,
          'actualizadoEn': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();
    }
  }

  Future<void> eliminarRegistrosDeAbonos() async {
    final confirmado = await confirmarEliminacion(
      titulo: 'Eliminar abonos',
      contenido:
          '¿Estás seguro de que quieres eliminar todos los registros de abonos y reiniciar los saldos económicos? Esta acción es irreversible.',
    );

    if (!confirmado) return;

    setState(() {
      procesando = true;
      mensaje = null;
    });

    try {
      final movimientosEliminados = await eliminarColeccion(
        'movimientos_saldo',
      );
      final fondosEliminados = await eliminarColeccion('fondos_dia');
      final participacionesEliminadas = await eliminarColeccion(
        'participaciones',
      );
      final premiosEliminados = await eliminarColeccion('premios');

      await reiniciarCamposEconomicosUsuarios(conservarAbonos: false);

      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje =
            'Registros económicos eliminados correctamente.\n\n'
            'Movimientos eliminados: $movimientosEliminados\n'
            'Fondos por día eliminados: $fondosEliminados\n'
            'Participaciones eliminadas: $participacionesEliminadas\n'
            'Premios eliminados: $premiosEliminados\n'
            'Saldos de usuarios reiniciados a \$0.00.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje = 'Error al eliminar registros de abonos: $e';
      });
    }
  }

  Future<void> eliminarPronosticosDeUsuarios() async {
    final confirmado = await confirmarEliminacion(
      titulo: 'Eliminar pronósticos',
      contenido:
          '¿Estás seguro de que quieres eliminar todos los pronósticos de los usuarios? También se eliminarán las combinaciones únicas, participaciones, fondos generados y premios calculados. Esta acción es irreversible.',
    );

    if (!confirmado) return;

    setState(() {
      procesando = true;
      mensaje = null;
    });

    try {
      final pronosticosEliminados = await eliminarColeccion('pronosticos');
      final pronosticosUnicosEliminados = await eliminarColeccion(
        'pronosticos_unicos',
      );
      final participacionesEliminadas = await eliminarColeccion(
        'participaciones',
      );
      final fondosEliminados = await eliminarColeccion('fondos_dia');
      final premiosEliminados = await eliminarColeccion('premios');

      await limpiarDiasPronostico();

      // Conserva lo abonado por cada usuario, pero devuelve el dinero gastado en pronósticos.
      await reiniciarCamposEconomicosUsuarios(conservarAbonos: true);

      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje =
            'Pronósticos eliminados correctamente.\n\n'
            'Pronósticos eliminados: $pronosticosEliminados\n'
            'Combinaciones únicas eliminadas: $pronosticosUnicosEliminados\n'
            'Participaciones eliminadas: $participacionesEliminadas\n'
            'Fondos eliminados: $fondosEliminados\n'
            'Premios eliminados: $premiosEliminados\n'
            'Días de pronóstico regresados a estado abierto.\n'
            'El saldo disponible de cada usuario volvió a su total abonado.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje = 'Error al eliminar pronósticos: $e';
      });
    }
  }

  Widget botonPeligro({
    required IconData icono,
    required String texto,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      height: 52,
      child: FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: Colors.red,
          foregroundColor: Colors.white,
        ),
        onPressed: procesando ? null : onPressed,
        icon: Icon(icono),
        label: Text(texto),
      ),
    );
  }

  Widget tarjetaZonaPruebas() {
    return Card(
      color: AppEstilos.esOscuro(context)
          ? const Color(0xFF2A1515)
          : Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: Colors.redAccent.withOpacity(0.16),
              child: const Icon(
                Icons.warning,
                color: Colors.redAccent,
                size: 30,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Zona de pruebas',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppEstilos.esOscuro(context)
                          ? Colors.redAccent
                          : Colors.red.shade700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Estas acciones son solo para limpiar datos ficticios antes de usar la app de manera real.',
                    style: AppEstilos.textoNormal(context),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withOpacity(0.13),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.redAccent.withOpacity(0.28),
                      ),
                    ),
                    child: const Text(
                      'Acciones irreversibles',
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget mensajeHerramientas() {
    if (mensaje == null) {
      return const SizedBox.shrink();
    }

    final esError = mensaje!.contains('Error');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppEstilos.cajaMensaje(context, exito: !esError),
      child: Text(mensaje!, style: AppEstilos.textoNormal(context)),
    );
  }

  Widget tarjetaAccionPeligro({
    required IconData icono,
    required String titulo,
    required String descripcion,
    required VoidCallback? onTap,
  }) {
    return Card(
      color: AppEstilos.tarjeta(context),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: procesando ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.redAccent.withOpacity(0.15),
                child: Icon(icono, color: Colors.redAccent),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppEstilos.textoPrincipal(context),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      descripcion,
                      style: AppEstilos.textoSecundarioStyle(context),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: AppEstilos.textoSecundario(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget tarjetaRecordatorioProduccion() {
    return Card(
      color: AppEstilos.tarjetaSuave(context),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.verified_user,
              color: AppEstilos.verdePrincipal(context),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Antes de usar la app de forma real, recuerda limpiar los datos ficticios de pruebas y crear un commit estable en GitHub.',
                style: AppEstilos.textoNormal(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> confirmarEliminacionPersonalizada({
    required String titulo,
    required String mensaje,
  }) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(titulo),
          content: Text(mensaje),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    return confirmar == true;
  }

  Future<void> eliminarDocumentosColeccion(String coleccion) async {
    final firestore = FirebaseFirestore.instance;

    while (true) {
      final snapshot = await firestore.collection(coleccion).limit(400).get();

      if (snapshot.docs.isEmpty) {
        break;
      }

      final batch = firestore.batch();

      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
    }
  }

  Future<void> eliminarRegistrosPremiosEntregados() async {
    final confirmar = await confirmarEliminacionPersonalizada(
      titulo: 'Eliminar premios entregados',
      mensaje:
          '¿Estás seguro de que quieres eliminar todos los registros de premios entregados?\n\n'
          'Se borrarán cierres finales, premios finales, repartos registrados y se devolverá el fondo disponible a cada día.\n\n'
          'Esta acción es irreversible.',
    );

    if (!confirmar) {
      return;
    }

    setState(() {
      procesando = true;
      mensaje = null;
    });

    try {
      final firestore = FirebaseFirestore.instance;

      await eliminarDocumentosColeccion('premios_finales');
      await eliminarDocumentosColeccion('cierres_finales');

      final usuariosSnapshot = await firestore.collection('usuarios').get();

      for (var i = 0; i < usuariosSnapshot.docs.length; i += 400) {
        final batch = firestore.batch();
        final grupo = usuariosSnapshot.docs.skip(i).take(400);

        for (final doc in grupo) {
          batch.update(doc.reference, {
            'totalPremiosGanados': 0,
            'actualizadoEn': FieldValue.serverTimestamp(),
          });
        }

        await batch.commit();
      }

      final fondosSnapshot = await firestore.collection('fondos_dia').get();

      for (var i = 0; i < fondosSnapshot.docs.length; i += 400) {
        final batch = firestore.batch();
        final grupo = fondosSnapshot.docs.skip(i).take(400);

        for (final doc in grupo) {
          final data = doc.data();

          final montoTotal = (data['montoTotal'] as num?)?.toDouble() ?? 0;

          batch.update(doc.reference, {
            'montoDisponible': montoTotal,
            'repartos': [],
            'estado': montoTotal > 0 ? 'disponible' : 'sin_fondo',
            'reclamadoPorCierreFinal': false,
            'cierreFinalId': FieldValue.delete(),
            'actualizadoEn': FieldValue.serverTimestamp(),
          });
        }

        await batch.commit();
      }

      final resultadosSnapshot = await firestore.collection('resultados').get();

      for (var i = 0; i < resultadosSnapshot.docs.length; i += 400) {
        final batch = firestore.batch();
        final grupo = resultadosSnapshot.docs.skip(i).take(400);

        for (final doc in grupo) {
          batch.update(doc.reference, {
            'premioEntregado': false,
            'premioEntregadoEn': FieldValue.delete(),
            'premioEntregadoPor': FieldValue.delete(),
            'premiosCalculados': FieldValue.delete(),
            'montoPremioTotalCalculado': 0,
            'montoNoRepartido': FieldValue.delete(),
            'cierreFinalId': FieldValue.delete(),
            'actualizadoEn': FieldValue.serverTimestamp(),
          });
        }

        await batch.commit();
      }

      final ciclosSnapshot = await firestore.collection('ciclos').get();

      for (var i = 0; i < ciclosSnapshot.docs.length; i += 400) {
        final batch = firestore.batch();
        final grupo = ciclosSnapshot.docs.skip(i).take(400);

        for (final doc in grupo) {
          final data = doc.data();

          if (data['estado'] == 'cerrado_final') {
            batch.update(doc.reference, {
              'estado': 'activo',
              'cierreFinalId': FieldValue.delete(),
              'cerradoEn': FieldValue.delete(),
              'cerradoPor': FieldValue.delete(),
              'actualizadoEn': FieldValue.serverTimestamp(),
            });
          }
        }

        await batch.commit();
      }

      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje =
            'Premios eliminados correctamente. El fondo de cada día fue restaurado como disponible.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje = 'Error al eliminar premios entregados: $e';
      });
    }
  }

  Future<void> eliminarPartidosDelDiaSeleccionados() async {
    final confirmar = await confirmarEliminacionPersonalizada(
      titulo: 'Eliminar partidos seleccionados',
      mensaje:
          '¿Estás seguro de que quieres eliminar todos los partidos del día seleccionados por el administrador?\n\n'
          'Esto borrará los documentos de dias_pronostico, pero NO eliminará el calendario maestro de partidos.\n\n'
          'Esta acción es irreversible.',
    );

    if (!confirmar) {
      return;
    }

    setState(() {
      procesando = true;
      mensaje = null;
    });

    try {
      await eliminarDocumentosColeccion('dias_pronostico');

      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje = 'Partidos del día seleccionados eliminados correctamente.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje = 'Error al eliminar partidos seleccionados: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppEstilos.fondo(context),
      appBar: AppBar(title: const Text('Herramientas de desarrollador')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                tarjetaZonaPruebas(),
                const SizedBox(height: 20),

                if (procesando)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    ),
                  ),

                if (mensaje != null) ...[
                  mensajeHerramientas(),
                  const SizedBox(height: 20),
                ],

                Text(
                  'Limpieza de datos',
                  style: AppEstilos.tituloTarjeta(context),
                ),
                const SizedBox(height: 10),

                tarjetaAccionPeligro(
                  icono: Icons.restart_alt,
                  titulo: 'Eliminar ciclos y reiniciar a ciclo 1',
                  descripcion:
                      'Borra los ciclos registrados y deja activo nuevamente el ciclo inicial.',
                  onTap: eliminarCiclosYReiniciar,
                ),
                const SizedBox(height: 12),

                tarjetaAccionPeligro(
                  icono: Icons.delete_forever,
                  titulo: 'Eliminar resultados registrados',
                  descripcion:
                      'Borra resultados reales, reinicia puntos y devuelve los días al estado abierto.',
                  onTap: eliminarResultadosRegistrados,
                ),
                const SizedBox(height: 12),

                tarjetaAccionPeligro(
                  icono: Icons.money_off,
                  titulo: 'Eliminar registros de abonos',
                  descripcion:
                      'Borra movimientos económicos, fondos, participaciones, premios y saldos de prueba.',
                  onTap: eliminarRegistrosDeAbonos,
                ),
                const SizedBox(height: 12),

                tarjetaAccionPeligro(
                  icono: Icons.delete_sweep,
                  titulo: 'Eliminar pronósticos de todos los usuarios',
                  descripcion:
                      'Borra pronósticos y participaciones, pero conserva los abonos registrados.',
                  onTap: eliminarPronosticosDeUsuarios,
                ),
                const SizedBox(height: 12),

                tarjetaAccionPeligro(
                  icono: Icons.emoji_events,
                  titulo: 'Eliminar registros de premios entregados',
                  descripcion:
                      'Borra premios finales, cierres finales y reinicia el total de premios ganados.',
                  onTap: eliminarRegistrosPremiosEntregados,
                ),

                const SizedBox(height: 12),

                tarjetaAccionPeligro(
                  icono: Icons.event_busy,
                  titulo: 'Eliminar partidos del día seleccionados',
                  descripcion:
                      'Borra las selecciones de partidos hechas por administrador, sin eliminar el calendario maestro.',
                  onTap: eliminarPartidosDelDiaSeleccionados,
                ),

                const SizedBox(height: 20),
                tarjetaRecordatorioProduccion(),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RegistrarJugadorPage extends StatefulWidget {
  final String desarrolladorUid;

  const RegistrarJugadorPage({super.key, required this.desarrolladorUid});

  @override
  State<RegistrarJugadorPage> createState() => _RegistrarJugadorPageState();
}

class _RegistrarJugadorPageState extends State<RegistrarJugadorPage> {
  final nombreController = TextEditingController();
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmarPasswordController = TextEditingController();

  String rolSeleccionado = 'jugador';

  bool guardando = false;
  String? mensaje;

  @override
  void dispose() {
    nombreController.dispose();
    usernameController.dispose();
    passwordController.dispose();
    confirmarPasswordController.dispose();
    super.dispose();
  }

  Future<FirebaseAuth> obtenerAuthSecundario() async {
    const appName = 'registro_usuarios_secundario';

    try {
      final secondaryApp = await Firebase.initializeApp(
        name: appName,
        options: DefaultFirebaseOptions.currentPlatform,
      );

      return FirebaseAuth.instanceFor(app: secondaryApp);
    } on FirebaseException catch (e) {
      if (e.code == 'duplicate-app') {
        final secondaryApp = Firebase.app(appName);
        return FirebaseAuth.instanceFor(app: secondaryApp);
      }

      rethrow;
    }
  }

  String traducirErrorFirebase(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'Ya existe una cuenta registrada con este usuario.';
      case 'invalid-email':
        return 'El usuario generado internamente no es válido.';
      case 'weak-password':
        return 'La contraseña es muy débil. Usa al menos 6 caracteres.';
      case 'operation-not-allowed':
        return 'El registro con correo y contraseña no está habilitado en Firebase.';
      default:
        return 'No se pudo registrar el usuario. Código: $code';
    }
  }

  String nombreRol(String rol) {
    switch (rol) {
      case 'jugador':
        return 'Jugador';
      case 'administrador':
        return 'Administrador';
      case 'desarrollador':
        return 'Desarrollador';
      default:
        return rol;
    }
  }

  Future<void> registrarJugador() async {
    final nombre = nombreController.text.trim();
    final username = limpiarUsername(usernameController.text);
    final authEmail = construirEmailInterno(username);
    final password = passwordController.text.trim();
    final confirmarPassword = confirmarPasswordController.text.trim();

    if (nombre.isEmpty || username.isEmpty || password.isEmpty) {
      setState(() {
        mensaje = 'Completa nombre, usuario y contraseña.';
      });
      return;
    }

    if (username.length < 3) {
      setState(() {
        mensaje = 'El usuario debe tener al menos 3 caracteres.';
      });
      return;
    }

    if (password.length < 6) {
      setState(() {
        mensaje = 'La contraseña debe tener al menos 6 caracteres.';
      });
      return;
    }

    if (password != confirmarPassword) {
      setState(() {
        mensaje = 'Las contraseñas no coinciden.';
      });
      return;
    }

    setState(() {
      guardando = true;
      mensaje = null;
    });

    try {
      final usernameRef = FirebaseFirestore.instance
          .collection('usernames')
          .doc(username);

      final usernameDoc = await usernameRef.get();

      if (usernameDoc.exists) {
        if (!mounted) return;

        setState(() {
          guardando = false;
          mensaje = 'Ese nombre de usuario ya está en uso.';
        });
        return;
      }

      final authSecundario = await obtenerAuthSecundario();

      final credencial = await authSecundario.createUserWithEmailAndPassword(
        email: authEmail,
        password: password,
      );

      final nuevoUsuario = credencial.user;

      if (nuevoUsuario == null) {
        throw Exception('No se pudo obtener el usuario creado.');
      }

      await nuevoUsuario.updateDisplayName(nombre);

      await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(nuevoUsuario.uid)
          .set({
            'nombre': nombre,
            'username': username,
            'authEmail': authEmail,
            'email': authEmail,
            'rol': rolSeleccionado,
            'activo': true,
            'puntosActuales': 0,

            // Campos económicos
            'saldoDisponible': 0,
            'totalAbonado': 0,
            'totalGastado': 0,
            'totalPremiosGanados': 0,

            'creadoPor': widget.desarrolladorUid,
            'creadoEn': FieldValue.serverTimestamp(),
          });

      await usernameRef.set({
        'uid': nuevoUsuario.uid,
        'username': username,
        'authEmail': authEmail,
        'nombre': nombre,
        'activo': true,
        'creadoPor': widget.desarrolladorUid,
        'creadoEn': FieldValue.serverTimestamp(),
      });

      await authSecundario.signOut();

      if (!mounted) return;

      setState(() {
        guardando = false;
        mensaje =
            'Usuario registrado correctamente.\n\n'
            'Nombre: $nombre\n'
            'Usuario: $username\n'
            'Rol: ${nombreRol(rolSeleccionado)}';

        nombreController.clear();
        usernameController.clear();
        passwordController.clear();
        confirmarPasswordController.clear();
        rolSeleccionado = 'jugador';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Usuario registrado correctamente')),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        guardando = false;
        mensaje = traducirErrorFirebase(e.code);
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        guardando = false;
        mensaje = 'Error al registrar usuario: $e';
      });
    }
  }

  Widget campoTexto({
    required TextEditingController controller,
    required String label,
    required IconData icono,
    bool oculto = false,
    TextInputType tipo = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      obscureText: oculto,
      keyboardType: tipo,
      enabled: !guardando,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icono)),
    );
  }

  Widget selectorRol() {
    return DropdownButtonFormField<String>(
      value: rolSeleccionado,
      decoration: const InputDecoration(
        labelText: 'Rol del usuario',
        prefixIcon: Icon(Icons.admin_panel_settings),
      ),
      items: const [
        DropdownMenuItem(value: 'jugador', child: Text('Jugador')),
        DropdownMenuItem(value: 'administrador', child: Text('Administrador')),
        DropdownMenuItem(value: 'desarrollador', child: Text('Desarrollador')),
      ],
      onChanged: guardando
          ? null
          : (valor) {
              if (valor == null) return;

              setState(() {
                rolSeleccionado = valor;
                mensaje = null;
              });
            },
    );
  }

  Widget tarjetaEncabezadoRegistroUsuario() {
    return Card(
      color: AppEstilos.tarjetaSuave(context),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppEstilos.verdePrincipal(
                context,
              ).withOpacity(0.16),
              child: Icon(
                Icons.person_add,
                color: AppEstilos.verdePrincipal(context),
                size: 30,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Nuevo usuario',
                    style: AppEstilos.tituloTarjeta(context),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Crea una cuenta para un familiar. Podrá ingresar con username y contraseña.',
                    style: AppEstilos.textoSecundarioStyle(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget tarjetaInfoRol() {
    String descripcion = '';

    switch (rolSeleccionado) {
      case 'jugador':
        descripcion =
            'Podrá pronosticar, ver partidos, ranking, histórico y fondo acumulado.';
        break;
      case 'administrador':
        descripcion =
            'Tendrá permisos de jugador y además podrá seleccionar partidos, registrar resultados y abonos.';
        break;
      case 'desarrollador':
        descripcion =
            'Tendrá acceso completo, incluyendo administración de usuarios y herramientas de prueba.';
        break;
    }

    Color colorRol = AppEstilos.verdePrincipal(context);

    if (rolSeleccionado == 'administrador') {
      colorRol = Colors.orange;
    } else if (rolSeleccionado == 'desarrollador') {
      colorRol = Colors.redAccent;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorRol.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorRol.withOpacity(0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: colorRol),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              descripcion,
              style: TextStyle(color: AppEstilos.textoPrincipal(context)),
            ),
          ),
        ],
      ),
    );
  }

  Widget mensajeRegistroUsuario() {
    if (mensaje == null) {
      return const SizedBox.shrink();
    }

    final esExito = mensaje!.contains('correctamente');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppEstilos.cajaMensaje(context, exito: esExito),
      child: Text(mensaje!, style: AppEstilos.textoNormal(context)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppEstilos.fondo(context),
      appBar: AppBar(title: const Text('Registrar usuario')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                tarjetaEncabezadoRegistroUsuario(),
                const SizedBox(height: 16),

                Card(
                  color: AppEstilos.tarjeta(context),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Datos de la cuenta',
                          style: AppEstilos.tituloTarjeta(context),
                        ),
                        const SizedBox(height: 16),

                        campoTexto(
                          controller: nombreController,
                          label: 'Nombre visible',
                          icono: Icons.person,
                        ),
                        const SizedBox(height: 16),

                        campoTexto(
                          controller: usernameController,
                          label: 'Username',
                          icono: Icons.account_circle,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'El usuario iniciará sesión con este nombre, sin escribir correo.',
                          style: AppEstilos.textoSecundarioStyle(context),
                        ),

                        const SizedBox(height: 16),
                        selectorRol(),
                        const SizedBox(height: 12),
                        tarjetaInfoRol(),

                        const SizedBox(height: 16),
                        campoTexto(
                          controller: passwordController,
                          label: 'Contraseña temporal',
                          icono: Icons.lock,
                          oculto: true,
                        ),

                        const SizedBox(height: 16),
                        campoTexto(
                          controller: confirmarPasswordController,
                          label: 'Confirmar contraseña',
                          icono: Icons.lock_outline,
                          oculto: true,
                        ),

                        const SizedBox(height: 16),
                        mensajeRegistroUsuario(),
                        if (mensaje != null) const SizedBox(height: 16),

                        SizedBox(
                          height: 50,
                          child: FilledButton.icon(
                            onPressed: guardando ? null : registrarJugador,
                            icon: guardando
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.save),
                            label: const Text('Registrar usuario'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),
                Card(
                  color: AppEstilos.tarjeta(context),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.security,
                          color: AppEstilos.verdePrincipal(context),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'El correo interno se genera automáticamente usando el dominio $dominioInternoAuth. '
                            'El usuario solo deberá recordar su username y contraseña.',
                            style: AppEstilos.textoSecundarioStyle(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class GestionUsuariosPage extends StatefulWidget {
  final String desarrolladorUid;

  const GestionUsuariosPage({super.key, required this.desarrolladorUid});

  @override
  State<GestionUsuariosPage> createState() => _GestionUsuariosPageState();
}

class _GestionUsuariosPageState extends State<GestionUsuariosPage> {
  bool procesando = false;
  String? mensaje;

  String nombreRol(String rol) {
    switch (rol) {
      case 'jugador':
        return 'Jugador';
      case 'administrador':
        return 'Administrador';
      case 'desarrollador':
        return 'Desarrollador';
      default:
        return rol;
    }
  }

  Color colorRolUsuario(String rol) {
    switch (rol) {
      case 'administrador':
        return Colors.orange;
      case 'desarrollador':
        return Colors.redAccent;
      case 'jugador':
      default:
        return AppEstilos.verdePrincipal(context);
    }
  }

  Widget chipGestion({
    required String texto,
    required Color color,
    IconData? icono,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.13),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icono != null) ...[
            Icon(icono, size: 14, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            texto,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget tarjetaEncabezadoGestionUsuarios({
    required int totalUsuarios,
    required int usuariosActivos,
  }) {
    return Card(
      color: AppEstilos.tarjetaSuave(context),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppEstilos.verdePrincipal(
                context,
              ).withOpacity(0.16),
              child: Icon(
                Icons.manage_accounts,
                color: AppEstilos.verdePrincipal(context),
                size: 30,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Administrar usuarios',
                    style: AppEstilos.tituloTarjeta(context),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Edita nombres, roles, estado y puntos de los participantes.',
                    style: AppEstilos.textoSecundarioStyle(context),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      chipGestion(
                        texto: '$totalUsuarios usuarios',
                        color: AppEstilos.verdePrincipal(context),
                        icono: Icons.people,
                      ),
                      chipGestion(
                        texto: '$usuariosActivos activos',
                        color: Colors.blueGrey,
                        icono: Icons.check_circle,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget mensajeGestionUsuarios() {
    if (mensaje == null) {
      return const SizedBox.shrink();
    }

    final esError = mensaje!.contains('Error');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppEstilos.cajaMensaje(context, exito: !esError),
      child: Text(mensaje!, style: AppEstilos.textoNormal(context)),
    );
  }

  Widget tarjetaUsuarioGestion(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    final uid = doc.id;
    final nombre = data['nombre']?.toString() ?? 'Usuario';
    final username = data['username']?.toString() ?? '';
    final email = data['email']?.toString() ?? '';
    final rol = data['rol']?.toString() ?? 'jugador';
    final activo = data['activo'] == true;

    final puntos = (data['puntosActuales'] as num?)?.toInt() ?? 0;
    final saldo = (data['saldoDisponible'] as num?)?.toDouble() ?? 0;
    final totalAbonado = (data['totalAbonado'] as num?)?.toDouble() ?? 0;
    final totalGastado = (data['totalGastado'] as num?)?.toDouble() ?? 0;

    final colorRol = colorRolUsuario(rol);
    final colorEstado = activo
        ? AppEstilos.verdePrincipal(context)
        : Colors.redAccent;

    return Card(
      color: AppEstilos.tarjeta(context),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: colorRol.withOpacity(0.16),
              child: Icon(
                rol == 'desarrollador'
                    ? Icons.code
                    : rol == 'administrador'
                    ? Icons.admin_panel_settings
                    : Icons.person,
                color: colorRol,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nombre,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppEstilos.textoPrincipal(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (username.isNotEmpty)
                    Text(
                      '@$username',
                      style: AppEstilos.textoSecundarioStyle(context),
                    ),
                  if (email.isNotEmpty)
                    Text(
                      email,
                      style: AppEstilos.textoSecundarioStyle(context),
                    ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      chipGestion(
                        texto: nombreRol(rol),
                        color: colorRol,
                        icono: Icons.badge,
                      ),
                      chipGestion(
                        texto: activo ? 'Activo' : 'Inactivo',
                        color: colorEstado,
                        icono: activo ? Icons.check_circle : Icons.block,
                      ),
                      chipGestion(
                        texto: '$puntos pts',
                        color: Colors.amber.shade700,
                        icono: Icons.emoji_events,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Saldo: ${formatoDinero(saldo)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppEstilos.verdePrincipal(context),
                    ),
                  ),
                  Text(
                    'Abonado: ${formatoDinero(totalAbonado)} • Gastado: ${formatoDinero(totalGastado)}',
                    style: AppEstilos.textoSecundarioStyle(context),
                  ),
                ],
              ),
            ),
            PopupMenuButton<String>(
              enabled: !procesando,
              icon: Icon(
                Icons.more_vert,
                color: AppEstilos.textoSecundario(context),
              ),
              onSelected: (opcion) {
                if (opcion == 'editar') {
                  editarUsuario(uid: uid, data: data);
                }

                if (opcion == 'estado') {
                  cambiarEstadoUsuario(
                    uid: uid,
                    username: username,
                    activoActual: activo,
                  );
                }

                if (opcion == 'puntos') {
                  reiniciarPuntosUsuario(uid);
                }
              },
              itemBuilder: (context) {
                return [
                  const PopupMenuItem(
                    value: 'editar',
                    child: ListTile(
                      leading: Icon(Icons.edit),
                      title: Text('Editar usuario'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'estado',
                    child: ListTile(
                      leading: Icon(activo ? Icons.block : Icons.check_circle),
                      title: Text(
                        activo ? 'Desactivar usuario' : 'Activar usuario',
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'puntos',
                    child: ListTile(
                      leading: Icon(Icons.restart_alt),
                      title: Text('Reiniciar puntos'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ];
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> confirmarAccion({
    required String titulo,
    required String contenido,
    String textoConfirmar = 'Confirmar',
    Color colorConfirmar = Colors.red,
  }) async {
    final confirmado = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: Text(titulo),
          content: Text(contenido),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colorConfirmar,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(textoConfirmar),
            ),
          ],
        );
      },
    );

    return confirmado == true;
  }

  Future<void> cambiarEstadoUsuario({
    required String uid,
    required String username,
    required bool activoActual,
  }) async {
    final accion = activoActual ? 'desactivar' : 'activar';

    final confirmado = await confirmarAccion(
      titulo: '${accion[0].toUpperCase()}${accion.substring(1)} usuario',
      contenido:
          '¿Estás seguro de que quieres $accion este usuario?\n\n'
          'Si está inactivo, no podrá usar la app.',
      textoConfirmar: activoActual ? 'Desactivar' : 'Activar',
      colorConfirmar: activoActual ? Colors.red : Colors.green,
    );

    if (!confirmado) return;

    setState(() {
      procesando = true;
      mensaje = null;
    });

    try {
      final firestore = FirebaseFirestore.instance;

      await firestore.collection('usuarios').doc(uid).update({
        'activo': !activoActual,
        'actualizadoPor': widget.desarrolladorUid,
        'actualizadoEn': FieldValue.serverTimestamp(),
      });

      if (username.isNotEmpty) {
        await firestore.collection('usernames').doc(username).set({
          'activo': !activoActual,
          'actualizadoPor': widget.desarrolladorUid,
          'actualizadoEn': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje = 'Estado del usuario actualizado correctamente.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje = 'Error al cambiar estado: $e';
      });
    }
  }

  Future<void> reiniciarPuntosUsuario(String uid) async {
    final confirmado = await confirmarAccion(
      titulo: 'Reiniciar puntos',
      contenido:
          '¿Estás seguro de que quieres reiniciar los puntos de este usuario a 0?',
      textoConfirmar: 'Reiniciar',
      colorConfirmar: Colors.orange,
    );

    if (!confirmado) return;

    setState(() {
      procesando = true;
      mensaje = null;
    });

    try {
      await FirebaseFirestore.instance.collection('usuarios').doc(uid).update({
        'puntosActuales': 0,
        'actualizadoPor': widget.desarrolladorUid,
        'actualizadoEn': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje = 'Puntos reiniciados correctamente.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje = 'Error al reiniciar puntos: $e';
      });
    }
  }

  Future<void> editarUsuario({
    required String uid,
    required Map<String, dynamic> data,
  }) async {
    final nombreController = TextEditingController(
      text: data['nombre']?.toString() ?? '',
    );

    final usernameAnterior = data['username']?.toString() ?? '';
    final usernameController = TextEditingController(text: usernameAnterior);

    String rolSeleccionado = data['rol']?.toString() ?? 'jugador';

    final resultado = await showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Editar usuario'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nombreController,
                      decoration: const InputDecoration(
                        labelText: 'Nombre visible',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.person),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: usernameController,
                      decoration: const InputDecoration(
                        labelText: 'Username',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.account_circle),
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: rolSeleccionado,
                      decoration: const InputDecoration(
                        labelText: 'Rol',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.admin_panel_settings),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'jugador',
                          child: Text('Jugador'),
                        ),
                        DropdownMenuItem(
                          value: 'administrador',
                          child: Text('Administrador'),
                        ),
                        DropdownMenuItem(
                          value: 'desarrollador',
                          child: Text('Desarrollador'),
                        ),
                      ],
                      onChanged: (valor) {
                        if (valor == null) return;
                        setDialogState(() {
                          rolSeleccionado = valor;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Nota: cambiar el username actualiza el acceso de login, pero no cambia el correo interno de Firebase Auth.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () {
                    Navigator.pop(context, {
                      'nombre': nombreController.text.trim(),
                      'username': limpiarUsername(usernameController.text),
                      'rol': rolSeleccionado,
                    });
                  },
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );

    nombreController.dispose();
    usernameController.dispose();

    if (resultado == null) return;

    final nuevoNombre = resultado['nombre']?.toString() ?? '';
    final nuevoUsername = resultado['username']?.toString() ?? '';
    final nuevoRol = resultado['rol']?.toString() ?? 'jugador';

    if (nuevoNombre.isEmpty || nuevoUsername.isEmpty) {
      setState(() {
        mensaje = 'Nombre y username no pueden estar vacíos.';
      });
      return;
    }

    if (nuevoUsername.length < 3) {
      setState(() {
        mensaje = 'El username debe tener al menos 3 caracteres.';
      });
      return;
    }

    setState(() {
      procesando = true;
      mensaje = null;
    });

    try {
      final firestore = FirebaseFirestore.instance;

      final authEmail =
          data['authEmail']?.toString() ??
          data['email']?.toString() ??
          construirEmailInterno(usernameAnterior);

      if (nuevoUsername != usernameAnterior) {
        final nuevoUsernameDoc = await firestore
            .collection('usernames')
            .doc(nuevoUsername)
            .get();

        if (nuevoUsernameDoc.exists) {
          if (!mounted) return;

          setState(() {
            procesando = false;
            mensaje = 'Ese username ya está en uso.';
          });
          return;
        }
      }

      final batch = firestore.batch();

      final usuarioRef = firestore.collection('usuarios').doc(uid);

      batch.update(usuarioRef, {
        'nombre': nuevoNombre,
        'username': nuevoUsername,
        'rol': nuevoRol,
        'actualizadoPor': widget.desarrolladorUid,
        'actualizadoEn': FieldValue.serverTimestamp(),
      });

      if (usernameAnterior.isNotEmpty && usernameAnterior != nuevoUsername) {
        batch.delete(firestore.collection('usernames').doc(usernameAnterior));
      }

      batch.set(
        firestore.collection('usernames').doc(nuevoUsername),
        {
          'uid': uid,
          'username': nuevoUsername,
          'authEmail': authEmail,
          'nombre': nuevoNombre,
          'activo': data['activo'] == true,
          'actualizadoPor': widget.desarrolladorUid,
          'actualizadoEn': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      await batch.commit();

      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje = 'Usuario actualizado correctamente.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje = 'Error al actualizar usuario: $e';
      });
    }
  }

  Widget tarjetaUsuario({
    required String uid,
    required Map<String, dynamic> data,
  }) {
    final nombre = data['nombre']?.toString() ?? 'Usuario';
    final username = data['username']?.toString() ?? '';
    final email = data['email']?.toString() ?? '';
    final rol = data['rol']?.toString() ?? 'jugador';
    final activo = data['activo'] == true;
    final puntos = (data['puntosActuales'] as num?)?.toInt() ?? 0;
    final saldo = (data['saldoDisponible'] as num?)?.toDouble() ?? 0;
    final totalAbonado = (data['totalAbonado'] as num?)?.toDouble() ?? 0;
    final totalGastado = (data['totalGastado'] as num?)?.toDouble() ?? 0;

    return Card(
      color: activo ? Colors.white : Colors.grey.shade200,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: activo ? Colors.green.shade700 : Colors.grey,
                  child: Icon(
                    activo ? Icons.person : Icons.person_off,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    nombre,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Chip(label: Text(nombreRol(rol))),
              ],
            ),
            const SizedBox(height: 10),
            Text('Username: ${username.isEmpty ? 'Sin username' : username}'),
            Text('Auth email: $email'),
            Text('Estado: ${activo ? 'Activo' : 'Inactivo'}'),
            Text('Puntos actuales: $puntos'),
            Text('Saldo disponible: \$${saldo.toStringAsFixed(2)}'),
            Text('Total abonado: \$${totalAbonado.toStringAsFixed(2)}'),
            Text('Total gastado: \$${totalGastado.toStringAsFixed(2)}'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: procesando
                      ? null
                      : () => editarUsuario(uid: uid, data: data),
                  icon: const Icon(Icons.edit),
                  label: const Text('Editar'),
                ),
                OutlinedButton.icon(
                  onPressed: procesando
                      ? null
                      : () => cambiarEstadoUsuario(
                          uid: uid,
                          username: username,
                          activoActual: activo,
                        ),
                  icon: Icon(activo ? Icons.block : Icons.check_circle),
                  label: Text(activo ? 'Desactivar' : 'Activar'),
                ),
                OutlinedButton.icon(
                  onPressed: procesando
                      ? null
                      : () => reiniciarPuntosUsuario(uid),
                  icon: const Icon(Icons.restart_alt),
                  label: const Text('Reiniciar puntos'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppEstilos.fondo(context),
      appBar: AppBar(title: const Text('Administrar usuarios')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('usuarios')
            .orderBy('nombre')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Error al cargar usuarios:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: AppEstilos.textoNormal(context),
                ),
              ),
            );
          }

          final usuarios = snapshot.data?.docs ?? [];
          final activos = usuarios.where((doc) {
            final data = doc.data();
            return data['activo'] == true;
          }).length;

          if (usuarios.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Card(
                  color: AppEstilos.tarjeta(context),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.people,
                          size: 56,
                          color: AppEstilos.textoSecundario(context),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No hay usuarios registrados.',
                          textAlign: TextAlign.center,
                          style: AppEstilos.tituloTarjeta(context),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  tarjetaEncabezadoGestionUsuarios(
                    totalUsuarios: usuarios.length,
                    usuariosActivos: activos,
                  ),

                  if (procesando) ...[
                    const SizedBox(height: 16),
                    const Center(child: CircularProgressIndicator()),
                  ],

                  if (mensaje != null) ...[
                    const SizedBox(height: 16),
                    mensajeGestionUsuarios(),
                  ],

                  const SizedBox(height: 20),
                  Text(
                    'Usuarios registrados',
                    style: AppEstilos.tituloTarjeta(context),
                  ),
                  const SizedBox(height: 10),

                  ...usuarios.map(tarjetaUsuarioGestion),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class RegistrarAbonoPage extends StatefulWidget {
  final String adminUid;

  const RegistrarAbonoPage({super.key, required this.adminUid});

  @override
  State<RegistrarAbonoPage> createState() => _RegistrarAbonoPageState();
}

class _RegistrarAbonoPageState extends State<RegistrarAbonoPage> {
  final montoController = TextEditingController();
  final observacionController = TextEditingController();

  String? usuarioSeleccionadoId;
  bool guardando = false;
  String? mensaje;

  @override
  void dispose() {
    montoController.dispose();
    observacionController.dispose();
    super.dispose();
  }

  double? leerMonto() {
    final texto = montoController.text.trim().replaceAll(',', '.');

    if (texto.isEmpty) {
      return null;
    }

    return double.tryParse(texto);
  }

  String formatoDinero(num valor) {
    return '\$${valor.toDouble().toStringAsFixed(2)}';
  }

  Future<void> registrarAbono({
    required String usuarioId,
    required Map<String, dynamic> usuarioData,
  }) async {
    final monto = leerMonto();

    if (monto == null || monto <= 0) {
      setState(() {
        mensaje = 'Ingresa un monto válido mayor a 0.';
      });
      return;
    }

    setState(() {
      guardando = true;
      mensaje = null;
    });

    try {
      final firestore = FirebaseFirestore.instance;

      final usuarioRef = firestore.collection('usuarios').doc(usuarioId);
      final movimientoRef = firestore.collection('movimientos_saldo').doc();

      await firestore.runTransaction((transaction) async {
        final usuarioDoc = await transaction.get(usuarioRef);

        if (!usuarioDoc.exists) {
          throw Exception('El usuario seleccionado ya no existe.');
        }

        final data = usuarioDoc.data() ?? {};

        final nombre = data['nombre']?.toString() ?? 'Usuario';
        final username = data['username']?.toString() ?? '';
        final rol = data['rol']?.toString() ?? 'jugador';
        final saldoAnterior =
            (data['saldoDisponible'] as num?)?.toDouble() ?? 0;

        final saldoNuevo = saldoAnterior + monto;

        transaction.update(usuarioRef, {
          'saldoDisponible': FieldValue.increment(monto),
          'totalAbonado': FieldValue.increment(monto),
          'actualizadoPor': widget.adminUid,
          'actualizadoEn': FieldValue.serverTimestamp(),
        });

        transaction.set(movimientoRef, {
          'tipo': 'abono',
          'usuarioId': usuarioId,
          'usuarioNombre': nombre,
          'username': username,
          'rol': rol,
          'monto': monto,
          'saldoAnterior': saldoAnterior,
          'saldoNuevo': saldoNuevo,
          'observacion': observacionController.text.trim(),
          'registradoPor': widget.adminUid,
          'creadoEn': FieldValue.serverTimestamp(),
        });
      });

      if (!mounted) return;

      setState(() {
        guardando = false;
        mensaje = 'Abono registrado correctamente.';
        montoController.clear();
        observacionController.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Abono registrado correctamente')),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        guardando = false;
        mensaje = 'Error al registrar abono: $e';
      });
    }
  }

  Widget resumenUsuarioSeleccionado(Map<String, dynamic> data) {
    final nombre = data['nombre']?.toString() ?? 'Usuario';
    final username = data['username']?.toString() ?? '';
    final rol = data['rol']?.toString() ?? 'jugador';
    final activo = data['activo'] == true;

    final saldo = (data['saldoDisponible'] as num?)?.toDouble() ?? 0;
    final totalAbonado = (data['totalAbonado'] as num?)?.toDouble() ?? 0;
    final totalGastado = (data['totalGastado'] as num?)?.toDouble() ?? 0;

    return Card(
      color: AppEstilos.tarjetaSuave(context),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: AppEstilos.verdePrincipal(
                context,
              ).withOpacity(0.16),
              child: Icon(
                Icons.person,
                color: AppEstilos.verdePrincipal(context),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(nombre, style: AppEstilos.tituloTarjeta(context)),
                  const SizedBox(height: 4),
                  Text(
                    'Usuario: ${username.isEmpty ? 'Sin username' : username}',
                    style: AppEstilos.textoSecundarioStyle(context),
                  ),
                  Text(
                    'Rol: $rol',
                    style: AppEstilos.textoSecundarioStyle(context),
                  ),
                  Text(
                    'Estado: ${activo ? 'Activo' : 'Inactivo'}',
                    style: TextStyle(
                      color: activo
                          ? AppEstilos.verdePrincipal(context)
                          : Colors.orange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Saldo disponible: ${formatoDinero(saldo)}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppEstilos.verdePrincipal(context),
                    ),
                  ),
                  Text(
                    'Total abonado: ${formatoDinero(totalAbonado)}',
                    style: AppEstilos.textoNormal(context),
                  ),
                  Text(
                    'Total gastado: ${formatoDinero(totalGastado)}',
                    style: AppEstilos.textoNormal(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget tarjetaEncabezadoAbonos() {
    return Card(
      color: AppEstilos.tarjeta(context),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: AppEstilos.verdePrincipal(
                context,
              ).withOpacity(0.16),
              child: Icon(
                Icons.account_balance_wallet,
                color: AppEstilos.verdePrincipal(context),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Abonar saldo',
                    style: AppEstilos.tituloTarjeta(context),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Registra pagos realizados por los participantes. Cada pronóstico consumirá \$1 del saldo disponible.',
                    style: AppEstilos.textoSecundarioStyle(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget selectorUsuarioAbono(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> usuarios,
  ) {
    return DropdownButtonFormField<String>(
      value:
          usuarioSeleccionadoId != null &&
              usuarios.any((doc) => doc.id == usuarioSeleccionadoId)
          ? usuarioSeleccionadoId
          : null,
      decoration: const InputDecoration(
        labelText: 'Usuario',
        prefixIcon: Icon(Icons.person),
      ),
      items: usuarios.map((doc) {
        final data = doc.data();

        final nombre = data['nombre']?.toString() ?? 'Usuario';
        final username = data['username']?.toString() ?? '';
        final rol = data['rol']?.toString() ?? 'jugador';
        final activo = data['activo'] == true;

        return DropdownMenuItem(
          value: doc.id,
          child: Text(
            '$nombre ${username.isNotEmpty ? '($username)' : ''} • $rol ${activo ? '' : '• inactivo'}',
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      onChanged: guardando
          ? null
          : (valor) {
              setState(() {
                usuarioSeleccionadoId = valor;
                mensaje = null;
              });
            },
    );
  }

  Widget campoMontoAbono() {
    return TextField(
      controller: montoController,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: const InputDecoration(
        labelText: 'Monto abonado',
        hintText: 'Ejemplo: 5',
        prefixIcon: Icon(Icons.attach_money),
      ),
    );
  }

  Widget campoObservacionAbono() {
    return TextField(
      controller: observacionController,
      maxLines: 2,
      decoration: const InputDecoration(
        labelText: 'Observación opcional',
        hintText: 'Ejemplo: pago en efectivo',
        prefixIcon: Icon(Icons.note),
      ),
    );
  }

  Widget mensajeAbono() {
    if (mensaje == null) {
      return const SizedBox.shrink();
    }

    final esError =
        mensaje!.contains('Error') ||
        mensaje!.contains('válido') ||
        mensaje!.contains('no existe');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppEstilos.cajaMensaje(context, exito: !esError),
      child: Text(mensaje!, style: AppEstilos.textoNormal(context)),
    );
  }

  Widget historialAbonos() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('movimientos_saldo')
          .orderBy('creadoEn', descending: true)
          .limit(10)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final movimientos = snapshot.data!.docs.where((doc) {
          final data = doc.data();
          return data['tipo'] == 'abono';
        }).toList();

        if (movimientos.isEmpty) {
          return Card(
            color: AppEstilos.tarjeta(context),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Todavía no hay abonos registrados.',
                style: AppEstilos.textoSecundarioStyle(context),
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Últimos abonos', style: AppEstilos.tituloTarjeta(context)),
            const SizedBox(height: 10),
            ...movimientos.map((doc) {
              final data = doc.data();

              final nombre = data['usuarioNombre']?.toString() ?? 'Usuario';
              final username = data['username']?.toString() ?? '';
              final monto = (data['monto'] as num?)?.toDouble() ?? 0;
              final saldoNuevo = (data['saldoNuevo'] as num?)?.toDouble() ?? 0;
              final observacion = data['observacion']?.toString() ?? '';

              return Card(
                color: AppEstilos.tarjeta(context),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  leading: CircleAvatar(
                    backgroundColor: AppEstilos.verdePrincipal(
                      context,
                    ).withOpacity(0.16),
                    child: Icon(
                      Icons.attach_money,
                      color: AppEstilos.verdePrincipal(context),
                    ),
                  ),
                  title: Text(
                    '$nombre ${username.isNotEmpty ? '($username)' : ''}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppEstilos.textoPrincipal(context),
                    ),
                  ),
                  subtitle: Text(
                    'Abono: ${formatoDinero(monto)}\n'
                    'Saldo nuevo: ${formatoDinero(saldoNuevo)}'
                    '${observacion.isNotEmpty ? '\nObs: $observacion' : ''}',
                    style: AppEstilos.textoSecundarioStyle(context),
                  ),
                  isThreeLine: true,
                ),
              );
            }),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppEstilos.fondo(context),
      appBar: AppBar(title: const Text('Registrar abonos')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('usuarios')
            .orderBy('nombre')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Error al cargar usuarios:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: AppEstilos.textoNormal(context),
                ),
              ),
            );
          }

          final usuarios = snapshot.data?.docs ?? [];

          QueryDocumentSnapshot<Map<String, dynamic>>? usuarioSeleccionado;

          for (final doc in usuarios) {
            if (doc.id == usuarioSeleccionadoId) {
              usuarioSeleccionado = doc;
              break;
            }
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    tarjetaEncabezadoAbonos(),
                    const SizedBox(height: 16),

                    Card(
                      color: AppEstilos.tarjeta(context),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Datos del abono',
                              style: AppEstilos.tituloTarjeta(context),
                            ),
                            const SizedBox(height: 16),
                            selectorUsuarioAbono(usuarios),
                            const SizedBox(height: 16),
                            if (usuarioSeleccionado != null) ...[
                              resumenUsuarioSeleccionado(
                                usuarioSeleccionado.data(),
                              ),
                              const SizedBox(height: 16),
                            ],
                            campoMontoAbono(),
                            const SizedBox(height: 16),
                            campoObservacionAbono(),
                            const SizedBox(height: 16),
                            mensajeAbono(),
                            if (mensaje != null) const SizedBox(height: 16),
                            SizedBox(
                              height: 50,
                              child: FilledButton.icon(
                                onPressed:
                                    guardando || usuarioSeleccionado == null
                                    ? null
                                    : () => registrarAbono(
                                        usuarioId: usuarioSeleccionado!.id,
                                        usuarioData: usuarioSeleccionado.data(),
                                      ),
                                icon: guardando
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.save),
                                label: const Text('Registrar abono'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),
                    historialAbonos(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class PremiosCobradosPage extends StatelessWidget {
  const PremiosCobradosPage({super.key});

  bool usuarioVisible(Map<String, dynamic> data) {
    final rol = data['rol']?.toString() ?? 'jugador';
    final activo = data['activo'] == true;

    return activo && (rol == 'jugador' || rol == 'administrador');
  }

  String textoRol(String rol) {
    switch (rol) {
      case 'administrador':
        return 'Administrador';
      case 'jugador':
        return 'Jugador';
      default:
        return rol;
    }
  }

  double obtenerPremios(Map<String, dynamic> data) {
    return (data['totalPremiosGanados'] as num?)?.toDouble() ?? 0;
  }

  double calcularTotalPremios(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> usuarios,
  ) {
    double total = 0;

    for (final doc in usuarios) {
      total += obtenerPremios(doc.data());
    }

    return total;
  }

  Widget tarjetaResumenPremios({
    required BuildContext context,
    required double totalPremios,
    required int totalParticipantes,
  }) {
    return Card(
      color: AppEstilos.tarjetaSuave(context),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: Colors.amber.withOpacity(0.18),
              child: Icon(
                Icons.payments,
                color: Colors.amber.shade700,
                size: 30,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Premios cobrados',
                    style: AppEstilos.tituloTarjeta(context),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Resumen del dinero ganado por jugadores y administradores.',
                    style: AppEstilos.textoSecundarioStyle(context),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    formatoDinero(totalPremios),
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppEstilos.verdePrincipal(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$totalParticipantes participante(s)',
                    style: AppEstilos.textoSecundarioStyle(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget tarjetaUsuarioPremio({
    required BuildContext context,
    required int posicion,
    required Map<String, dynamic> data,
  }) {
    final nombre = data['nombre']?.toString() ?? 'Usuario';
    final username = data['username']?.toString() ?? '';
    final rol = data['rol']?.toString() ?? 'jugador';
    final premios = obtenerPremios(data);

    Color color = AppEstilos.verdePrincipal(context);

    if (posicion == 1 && premios > 0) {
      color = Colors.amber.shade700;
    } else if (premios <= 0) {
      color = AppEstilos.textoSecundario(context);
    }

    return Card(
      color: AppEstilos.tarjeta(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: color.withOpacity(0.16),
              child: Icon(
                premios > 0 ? Icons.emoji_events : Icons.person,
                color: color,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppEstilos.textoPrincipal(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${textoRol(rol)}${username.isNotEmpty ? ' • @$username' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppEstilos.textoSecundarioStyle(context),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              formatoDinero(premios),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: premios > 0
                    ? AppEstilos.verdePrincipal(context)
                    : AppEstilos.textoSecundario(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget tarjetaSinPremios(BuildContext context) {
    return Card(
      color: AppEstilos.tarjeta(context),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            Icon(
              Icons.payments,
              size: 48,
              color: AppEstilos.textoSecundario(context),
            ),
            const SizedBox(height: 12),
            Text(
              'Todavía no hay premios cobrados.',
              textAlign: TextAlign.center,
              style: AppEstilos.tituloTarjeta(context),
            ),
            const SizedBox(height: 6),
            Text(
              'Cuando se confirmen premios diarios o cierres finales, aparecerán aquí.',
              textAlign: TextAlign.center,
              style: AppEstilos.textoSecundarioStyle(context),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppEstilos.fondo(context),
      appBar: AppBar(title: const Text('Premios cobrados')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('usuarios').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Error al cargar premios cobrados:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: AppEstilos.textoNormal(context),
                ),
              ),
            );
          }

          final usuarios = (snapshot.data?.docs ?? []).where((doc) {
            return usuarioVisible(doc.data());
          }).toList();

          usuarios.sort((a, b) {
            final premiosA = obtenerPremios(a.data());
            final premiosB = obtenerPremios(b.data());

            final comparacionPremios = premiosB.compareTo(premiosA);

            if (comparacionPremios != 0) {
              return comparacionPremios;
            }

            final nombreA = a.data()['nombre']?.toString().toLowerCase() ?? '';
            final nombreB = b.data()['nombre']?.toString().toLowerCase() ?? '';

            return nombreA.compareTo(nombreB);
          });

          final totalPremios = calcularTotalPremios(usuarios);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  tarjetaResumenPremios(
                    context: context,
                    totalPremios: totalPremios,
                    totalParticipantes: usuarios.length,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Participantes',
                    style: AppEstilos.tituloTarjeta(context),
                  ),
                  const SizedBox(height: 10),
                  if (usuarios.isEmpty || totalPremios <= 0)
                    tarjetaSinPremios(context)
                  else
                    ...usuarios.asMap().entries.map((entry) {
                      final index = entry.key;
                      final doc = entry.value;

                      return tarjetaUsuarioPremio(
                        context: context,
                        posicion: index + 1,
                        data: doc.data(),
                      );
                    }),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class FondoAcumuladoPage extends StatefulWidget {
  const FondoAcumuladoPage({super.key});

  @override
  State<FondoAcumuladoPage> createState() => _FondoAcumuladoPageState();
}

class _FondoAcumuladoPageState extends State<FondoAcumuladoPage> {
  final Set<String> fechasSeleccionadasFondo = <String>{};

  @override
  void dispose() {
    super.dispose();
  }

  String participantesTexto(dynamic participantes) {
    if (participantes is List && participantes.isNotEmpty) {
      return participantes.join(', ');
    }

    return 'Sin participantes';
  }

  double calcularTotalDisponible(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> fondos,
  ) {
    double total = 0;

    for (final doc in fondos) {
      final data = doc.data();
      total += (data['montoDisponible'] as num?)?.toDouble() ?? 0;
    }

    return total;
  }

  double calcularTotalHistorico(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> fondos,
  ) {
    double total = 0;

    for (final doc in fondos) {
      final data = doc.data();
      total += (data['montoTotal'] as num?)?.toDouble() ?? 0;
    }

    return total;
  }

  double calcularTotalReclamado(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> fondos,
  ) {
    double total = 0;

    for (final doc in fondos) {
      final data = doc.data();

      final montoTotal = (data['montoTotal'] as num?)?.toDouble() ?? 0;
      final montoDisponible =
          (data['montoDisponible'] as num?)?.toDouble() ?? 0;

      final reclamado = montoTotal - montoDisponible;

      if (reclamado > 0) {
        total += reclamado;
      }
    }

    return total;
  }

  String estadoFondoTexto({
    required double montoTotal,
    required double montoDisponible,
  }) {
    if (montoTotal <= 0) {
      return 'Sin fondo';
    }

    if (montoDisponible <= 0) {
      return 'Reclamado';
    }

    if (montoDisponible < montoTotal) {
      return 'Parcialmente repartido';
    }

    return 'Disponible';
  }

  Widget tarjetaFondoDia(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();

    final fecha = data['fecha']?.toString() ?? doc.id;
    final montoTotal = (data['montoTotal'] as num?)?.toDouble() ?? 0;
    final montoDisponible = (data['montoDisponible'] as num?)?.toDouble() ?? 0;
    final montoReclamado = montoTotal - montoDisponible;

    final totalParticipaciones =
        (data['totalParticipaciones'] as num?)?.toInt() ?? 0;

    final participantes = data['participantesNombres'];

    final estadoTexto = estadoFondoTexto(
      montoTotal: montoTotal,
      montoDisponible: montoDisponible,
    );

    Color colorEstado = AppEstilos.verdePrincipal(context);
    IconData iconoEstado = Icons.savings;

    if (estadoTexto == 'Reclamado') {
      colorEstado = Colors.grey;
      iconoEstado = Icons.lock;
    } else if (estadoTexto == 'Parcialmente repartido') {
      colorEstado = Colors.orange;
      iconoEstado = Icons.payments;
    }

    return Card(
      color: AppEstilos.tarjeta(context),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => FondoDiaDetallePage(fecha: fecha),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: colorEstado.withOpacity(0.16),
                child: Icon(iconoEstado, color: colorEstado),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fecha,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppEstilos.textoPrincipal(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: colorEstado.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        estadoTexto,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: colorEstado,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Disponible: ${formatoDinero(montoDisponible)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppEstilos.verdePrincipal(context),
                      ),
                    ),
                    Text(
                      'Entregado/Reclamado: ${formatoDinero(montoReclamado > 0 ? montoReclamado : 0)}',
                      style: AppEstilos.textoNormal(context),
                    ),
                    Text(
                      'Total del día: ${formatoDinero(montoTotal)}',
                      style: AppEstilos.textoNormal(context),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Participaciones: $totalParticipaciones',
                      style: AppEstilos.textoSecundarioStyle(context),
                    ),
                    Text(
                      'Participantes: ${participantesTexto(participantes)}',
                      style: AppEstilos.textoSecundarioStyle(context),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: AppEstilos.textoSecundario(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<String> obtenerFechasDisponiblesFondo(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> fondos,
  ) {
    final fechas = fondos
        .map((doc) {
          final data = doc.data();
          return data['fecha']?.toString() ?? doc.id;
        })
        .where((fecha) {
          return fecha.trim().isNotEmpty;
        })
        .toSet()
        .toList();

    fechas.sort((a, b) => b.compareTo(a));

    return fechas;
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> filtrarFondosPorFechas(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> fondos,
  ) {
    if (fechasSeleccionadasFondo.isEmpty) {
      return fondos;
    }

    return fondos.where((doc) {
      final data = doc.data();
      final fecha = data['fecha']?.toString() ?? doc.id;

      return fechasSeleccionadasFondo.contains(fecha);
    }).toList();
  }

  Future<void> abrirSelectorFechasFondo(List<String> fechasDisponibles) async {
    if (fechasDisponibles.isEmpty) {
      return;
    }

    final seleccionTemporal = Set<String>.from(fechasSeleccionadasFondo);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final alto = MediaQuery.of(sheetContext).size.height * 0.72;

            return SafeArea(
              child: SizedBox(
                height: alto,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Filtrar días',
                              style: AppEstilos.tituloTarjeta(context),
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              Navigator.pop(sheetContext);
                            },
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Selecciona uno o varios días para consultar el fondo acumulado.',
                        style: AppEstilos.textoSecundarioStyle(context),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: SingleChildScrollView(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: fechasDisponibles.map((fecha) {
                              final seleccionado = seleccionTemporal.contains(
                                fecha,
                              );

                              return FilterChip(
                                label: Text(fecha),
                                selected: seleccionado,
                                onSelected: (valor) {
                                  setModalState(() {
                                    if (valor) {
                                      seleccionTemporal.add(fecha);
                                    } else {
                                      seleccionTemporal.remove(fecha);
                                    }
                                  });
                                },
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                setModalState(() {
                                  seleccionTemporal.clear();
                                });
                              },
                              icon: const Icon(Icons.cleaning_services),
                              label: const Text('Limpiar'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () {
                                setState(() {
                                  fechasSeleccionadasFondo.clear();
                                  fechasSeleccionadasFondo.addAll(
                                    seleccionTemporal,
                                  );
                                });

                                Navigator.pop(sheetContext);
                              },
                              icon: const Icon(Icons.check),
                              label: const Text('Aplicar'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget tarjetaFiltrosFondo(List<String> fechasDisponibles) {
    final hayFiltros = fechasSeleccionadasFondo.isNotEmpty;

    final textoBoton = hayFiltros
        ? '${fechasSeleccionadasFondo.length} día(s) seleccionado(s)'
        : 'Todos los días';

    return Card(
      color: AppEstilos.tarjeta(context),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Filtros',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppEstilos.textoPrincipal(context),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: fechasDisponibles.isEmpty
                        ? null
                        : () => abrirSelectorFechasFondo(fechasDisponibles),
                    icon: const Icon(Icons.filter_alt),
                    label: Text(textoBoton),
                  ),
                ),
                if (hayFiltros)
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        fechasSeleccionadasFondo.clear();
                      });
                    },
                    icon: const Icon(Icons.close),
                    label: const Text('Limpiar filtros'),
                  ),
              ],
            ),
            if (hayFiltros) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final fecha
                      in (fechasSeleccionadasFondo.toList()
                        ..sort((a, b) => b.compareTo(a))))
                    InputChip(
                      label: Text(fecha),
                      onDeleted: () {
                        setState(() {
                          fechasSeleccionadasFondo.remove(fecha);
                        });
                      },
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppEstilos.fondo(context),
      appBar: AppBar(title: const Text('Fondo acumulado')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('fondos_dia')
            .orderBy('fecha', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Error al cargar fondo acumulado:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: AppEstilos.textoNormal(context),
                ),
              ),
            );
          }

          final fondos = snapshot.data?.docs ?? [];

          final fechasDisponibles = obtenerFechasDisponiblesFondo(fondos);
          final fondosFiltrados = filtrarFondosPorFechas(fondos);
          //final fondosFiltrados = filtrarFondos(fondos);

          final totalDisponible = calcularTotalDisponible(fondosFiltrados);
          final totalHistorico = calcularTotalHistorico(fondosFiltrados);
          final totalReclamado = calcularTotalReclamado(fondosFiltrados);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      color: AppEstilos.tarjetaSuave(context),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor: AppEstilos.verdePrincipal(
                                    context,
                                  ).withOpacity(0.16),
                                  child: Icon(
                                    Icons.savings,
                                    color: AppEstilos.verdePrincipal(context),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    'Resumen del fondo',
                                    style: AppEstilos.tituloTarjeta(context),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Disponible en el filtro',
                              style: AppEstilos.textoSecundarioStyle(context),
                            ),
                            Text(
                              formatoDinero(totalDisponible),
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: AppEstilos.verdePrincipal(context),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Total histórico: ${formatoDinero(totalHistorico)}',
                              style: AppEstilos.textoNormal(context),
                            ),
                            Text(
                              'Total ya entregado/reclamado: ${formatoDinero(totalReclamado)}',
                              style: AppEstilos.textoNormal(context),
                            ),
                            Text(
                              'Días encontrados: ${fondosFiltrados.length}',
                              style: AppEstilos.textoSecundarioStyle(context),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    tarjetaFiltrosFondo(fechasDisponibles),
                    const SizedBox(height: 14),
                    Expanded(
                      child: fondosFiltrados.isEmpty
                          ? Center(
                              child: Text(
                                'No hay fondos registrados para el filtro seleccionado.',
                                style: AppEstilos.textoSecundarioStyle(context),
                                textAlign: TextAlign.center,
                              ),
                            )
                          : ListView.separated(
                              itemCount: fondosFiltrados.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                return tarjetaFondoDia(
                                  context,
                                  fondosFiltrados[index],
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class FondoDiaDetallePage extends StatelessWidget {
  final String fecha;

  const FondoDiaDetallePage({super.key, required this.fecha});

  Widget tarjetaParticipacion(BuildContext context, Map<String, dynamic> data) {
    final nombre = data['usuarioNombre']?.toString() ?? 'Usuario';
    final email = data['usuarioEmail']?.toString() ?? '';
    final monto = (data['monto'] as num?)?.toDouble() ?? 0;

    final p1Local = data['p1GolesLocal'] ?? '-';
    final p1Visitante = data['p1GolesVisitante'] ?? '-';
    final p2Local = data['p2GolesLocal'] ?? '-';
    final p2Visitante = data['p2GolesVisitante'] ?? '-';

    return Card(
      color: AppEstilos.tarjeta(context),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppEstilos.verdePrincipal(
                    context,
                  ).withOpacity(0.16),
                  child: Icon(
                    Icons.person,
                    color: AppEstilos.verdePrincipal(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    nombre,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppEstilos.textoPrincipal(context),
                    ),
                  ),
                ),
              ],
            ),
            if (email.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(email, style: AppEstilos.textoSecundarioStyle(context)),
            ],
            const SizedBox(height: 12),
            Text(
              'Aporte del día: ${formatoDinero(monto)}',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppEstilos.verdePrincipal(context),
              ),
            ),
            const SizedBox(height: 14),
            PartidoGuardadoConBanderas(
              data: data,
              prefijo: 'partido1',
              fontSize: 15,
            ),
            const SizedBox(height: 4),
            Text(
              'Pronóstico: $p1Local - $p1Visitante',
              style: AppEstilos.textoNormal(context),
            ),
            const SizedBox(height: 10),
            PartidoGuardadoConBanderas(
              data: data,
              prefijo: 'partido2',
              fontSize: 15,
            ),
            const SizedBox(height: 4),
            Text(
              'Pronóstico: $p2Local - $p2Visitante',
              style: AppEstilos.textoNormal(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget tarjetaResumenFondo(BuildContext context, Map<String, dynamic> data) {
    final montoTotal = (data['montoTotal'] as num?)?.toDouble() ?? 0;
    final montoDisponible = (data['montoDisponible'] as num?)?.toDouble() ?? 0;
    final montoReclamado = montoTotal - montoDisponible;

    final totalParticipaciones =
        (data['totalParticipaciones'] as num?)?.toInt() ?? 0;
    final estado = data['estado']?.toString() ?? 'disponible';
    final participantes = data['participantesNombres'];

    String estadoVisual = 'Disponible';

    if (montoTotal <= 0) {
      estadoVisual = 'Sin fondo';
    } else if (montoDisponible <= 0) {
      estadoVisual = 'Reclamado';
    } else if (montoDisponible < montoTotal) {
      estadoVisual = 'Parcialmente repartido';
    }

    String participantesTexto = 'Sin participantes';

    if (participantes is List && participantes.isNotEmpty) {
      participantesTexto = participantes.join(', ');
    }

    Color colorEstado = AppEstilos.verdePrincipal(context);

    if (estadoVisual == 'Reclamado') {
      colorEstado = Colors.grey;
    } else if (estadoVisual == 'Parcialmente repartido') {
      colorEstado = Colors.orange;
    }

    return Card(
      color: AppEstilos.tarjetaSuave(context),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: colorEstado.withOpacity(0.16),
                  child: Icon(Icons.savings, color: colorEstado),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'Fondo del día $fecha',
                    style: AppEstilos.tituloTarjeta(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: colorEstado.withOpacity(0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                estadoVisual,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: colorEstado,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Monto disponible',
              style: AppEstilos.textoSecundarioStyle(context),
            ),
            Text(
              formatoDinero(montoDisponible),
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppEstilos.verdePrincipal(context),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Monto entregado/reclamado: ${formatoDinero(montoReclamado > 0 ? montoReclamado : 0)}',
              style: AppEstilos.textoNormal(context),
            ),
            Text(
              'Monto total del día: ${formatoDinero(montoTotal)}',
              style: AppEstilos.textoNormal(context),
            ),
            Text(
              'Participaciones: $totalParticipaciones',
              style: AppEstilos.textoNormal(context),
            ),
            Text(
              'Estado interno: $estado',
              style: AppEstilos.textoSecundarioStyle(context),
            ),
            const SizedBox(height: 10),
            Text(
              'Participantes: $participantesTexto',
              style: AppEstilos.textoSecundarioStyle(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget tarjetaRepartosDelDia(
    BuildContext context,
    Map<String, dynamic> fondo,
  ) {
    final repartos = fondo['repartos'];

    if (repartos is! List || repartos.isEmpty) {
      return Card(
        color: AppEstilos.tarjeta(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Todavía no se ha entregado premio usando el fondo de este día.',
            style: AppEstilos.textoSecundarioStyle(context),
          ),
        ),
      );
    }

    return Card(
      color: AppEstilos.tarjetaAdvertencia(context),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.payments, color: Colors.orange),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Premios entregados desde este fondo',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppEstilos.textoPrincipal(context),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...repartos.map((reparto) {
              if (reparto is! Map) {
                return const SizedBox.shrink();
              }

              final ganadorNombre =
                  reparto['ganadorNombre']?.toString() ?? 'Ganador';
              final fechaGanadora = reparto['fechaGanadora']?.toString() ?? '';
              final monto = (reparto['montoAsignado'] as num?)?.toDouble() ?? 0;

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppEstilos.tarjeta(context),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange.withOpacity(0.25)),
                ),
                child: Text(
                  '$ganadorNombre recibió ${formatoDinero(monto)}'
                  '${fechaGanadora.isNotEmpty ? ' por ganar el $fechaGanadora' : ''}',
                  style: AppEstilos.textoNormal(context),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Future<Map<String, dynamic>> cargarDetalle() async {
    final firestore = FirebaseFirestore.instance;

    final fondoDoc = await firestore.collection('fondos_dia').doc(fecha).get();

    final participacionesSnapshot = await firestore
        .collection('participaciones')
        .where('fecha', isEqualTo: fecha)
        .get();

    final participaciones = participacionesSnapshot.docs.map((doc) {
      return {'id': doc.id, ...doc.data()};
    }).toList();

    participaciones.sort((a, b) {
      final nombreA = a['usuarioNombre']?.toString() ?? '';
      final nombreB = b['usuarioNombre']?.toString() ?? '';
      return nombreA.compareTo(nombreB);
    });

    return {'fondo': fondoDoc.data(), 'participaciones': participaciones};
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppEstilos.fondo(context),
      appBar: AppBar(title: Text('Detalle fondo $fecha')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: cargarDetalle(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Error al cargar detalle del fondo:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final data = snapshot.data ?? {};
          final fondo = data['fondo'] as Map<String, dynamic>?;
          final participaciones =
              data['participaciones'] as List<Map<String, dynamic>>? ?? [];

          if (fondo == null) {
            return const Center(
              child: Text('No existe fondo registrado para este día.'),
            );
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  tarjetaResumenFondo(context, fondo),
                  const SizedBox(height: 16),
                  tarjetaRepartosDelDia(context, fondo),
                  const SizedBox(height: 18),
                  Text(
                    'Participantes y pronósticos',
                    style: AppEstilos.tituloTarjeta(context),
                  ),
                  const SizedBox(height: 12),
                  if (participaciones.isEmpty)
                    Card(
                      color: AppEstilos.tarjeta(context),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'No hay participantes registrados para este día.',
                          style: AppEstilos.textoSecundarioStyle(context),
                        ),
                      ),
                    )
                  else
                    ...participaciones.map(
                      (participacion) =>
                          tarjetaParticipacion(context, participacion),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
