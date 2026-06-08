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
    final texto = formatearFecha(fecha);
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
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.sports_soccer,
                      size: 64,
                      color: Colors.green,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Mundial Pronósticos 2026',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Inicia sesión con la cuenta asignada',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: usernameController,
                      keyboardType: TextInputType.text,
                      decoration: const InputDecoration(
                        labelText: 'Usuario o correo',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.account_circle),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Contraseña',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.lock),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (error != null)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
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

  void cambiarPestana(int indice) {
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
        uid: widget.uid,
        nombre: widget.nombre,
        email: widget.email,
      ),
      const TablaPosicionesPage(),
      MasPage(uid: widget.uid, rol: widget.rol),
    ];

    return Scaffold(
      body: IndexedStack(index: indiceActual, children: paginas),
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

  Widget tarjetaResumen({
    required IconData icono,
    required String titulo,
    required String valor,
    Color? color,
  }) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icono, color: color ?? Colors.green),
              const SizedBox(height: 10),
              Text(
                titulo,
                style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
              const SizedBox(height: 4),
              Text(
                valor,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget accesoRapido({
    required IconData icono,
    required String titulo,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Icon(icono, size: 28, color: Colors.green.shade700),
                const SizedBox(height: 8),
                Text(
                  titulo,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
      ),
    );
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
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

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('fondos_dia')
                .snapshots(),
            builder: (context, fondoSnapshot) {
              final fondos = fondoSnapshot.data?.docs ?? [];
              final fondoDisponible = calcularFondoDisponible(fondos);

              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'Hola, $nombre 👋',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Rol: ${nombreRol(rol)}',
                    style: const TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 20),

                  Row(
                    children: [
                      tarjetaResumen(
                        icono: Icons.emoji_events,
                        titulo: 'Puntos',
                        valor: '$puntos pts',
                        color: Colors.amber.shade700,
                      ),
                      const SizedBox(width: 10),
                      tarjetaResumen(
                        icono: Icons.account_balance_wallet,
                        titulo: 'Saldo',
                        valor: formatoDinero(saldo),
                        color: Colors.green.shade700,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      tarjetaResumen(
                        icono: Icons.savings,
                        titulo: 'Fondo disponible',
                        valor: formatoDinero(fondoDisponible),
                        color: Colors.green.shade700,
                      ),
                      const SizedBox(width: 10),
                      tarjetaResumen(
                        icono: Icons.loop,
                        titulo: 'Estado',
                        valor: 'Activo',
                        color: Colors.blueGrey,
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  Card(
                    color: Colors.green.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Partidos del día',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Revisa los partidos seleccionados y registra o edita tu pronóstico.',
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: FilledButton.icon(
                              onPressed: onIrPartidos,
                              icon: const Icon(Icons.sports_soccer),
                              label: const Text('Ir a pronosticar'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    'Accesos rápidos',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      accesoRapido(
                        icono: Icons.leaderboard,
                        titulo: 'Ranking',
                        onTap: onIrRanking,
                      ),
                      const SizedBox(width: 10),
                      accesoRapido(
                        icono: Icons.history,
                        titulo: 'Histórico',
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
                        icono: Icons.savings,
                        titulo: 'Fondo',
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
                        icono: Icons.menu,
                        titulo: 'Más',
                        onTap: onIrMas,
                      ),
                    ],
                  ),

                  if (esAdmin) ...[
                    const SizedBox(height: 24),
                    const Text(
                      'Panel administrativo',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Card(
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.add),
                            title: const Text('Seleccionar partidos del día'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      SeleccionarPartidosPage(adminUid: uid),
                                ),
                              );
                            },
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.fact_check),
                            title: const Text('Registrar resultados reales'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      RegistrarResultadosPage(adminUid: uid),
                                ),
                              );
                            },
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.attach_money),
                            title: const Text('Registrar abonos'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      RegistrarAbonoPage(adminUid: uid),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (esDesarrollador) ...[
                    const SizedBox(height: 24),
                    const Text(
                      'Desarrollador',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.admin_panel_settings),
                        title: const Text('Herramientas avanzadas'),
                        subtitle: const Text(
                          'Usuarios, limpieza de pruebas y configuración',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: onIrMas,
                      ),
                    ),
                  ],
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

  Widget itemMenu({
    required IconData icono,
    required String titulo,
    required String subtitulo,
    required VoidCallback onTap,
    Color? color,
  }) {
    return ListTile(
      leading: Icon(icono, color: color),
      title: Text(titulo, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitulo),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  Widget tituloSeccion(String texto, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8, top: 18),
      child: Text(
        texto,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: color ?? Colors.black87,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(title: const Text('Más')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          tituloSeccion('Apariencia'),
          Card(
            child: ValueListenableBuilder<ThemeMode>(
              valueListenable: temaApp,
              builder: (context, modoTema, _) {
                final modoOscuro = modoTema == ThemeMode.dark;

                return SwitchListTile(
                  secondary: Icon(
                    modoOscuro ? Icons.dark_mode : Icons.light_mode,
                  ),
                  title: const Text(
                    'Modo oscuro',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    modoOscuro
                        ? 'Estilo oscuro activado'
                        : 'Usando la versión clara actual',
                  ),
                  value: modoOscuro,
                  onChanged: (activo) {
                    cambiarTemaApp(activo ? ThemeMode.dark : ThemeMode.light);
                  },
                );
              },
            ),
          ),
          tituloSeccion('General'),
          Card(
            child: Column(
              children: [
                itemMenu(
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
                const Divider(height: 1),
                itemMenu(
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
              ],
            ),
          ),

          if (esAdmin) ...[
            tituloSeccion('Administración'),
            Card(
              child: Column(
                children: [
                  itemMenu(
                    icono: Icons.add,
                    titulo: 'Seleccionar partidos',
                    subtitulo: 'Elegir los 2 partidos del día',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              SeleccionarPartidosPage(adminUid: uid),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  itemMenu(
                    icono: Icons.fact_check,
                    titulo: 'Registrar resultados',
                    subtitulo: 'Guardar marcadores reales y calcular puntos',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              RegistrarResultadosPage(adminUid: uid),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  itemMenu(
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
            ),
          ],

          if (esDesarrollador) ...[
            tituloSeccion('Desarrollador', color: Colors.red),
            Card(
              child: Column(
                children: [
                  itemMenu(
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
                  const Divider(height: 1),
                  itemMenu(
                    icono: Icons.manage_accounts,
                    titulo: 'Administrar usuarios',
                    subtitulo: 'Editar usuarios, roles y estado',
                    color: Colors.indigo,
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
                  const Divider(height: 1),
                  itemMenu(
                    icono: Icons.warning,
                    titulo: 'Herramientas de prueba',
                    subtitulo: 'Eliminar datos de prueba y reiniciar ciclos',
                    color: Colors.red,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              HerramientasDesarrolladorPage(uid: uid),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],

          tituloSeccion('Sesión'),
          Card(
            child: itemMenu(
              icono: Icons.logout,
              titulo: 'Cerrar sesión',
              subtitulo: 'Salir de esta cuenta',
              color: Colors.red,
              onTap: () async {
                await FirebaseAuth.instance.signOut();
              },
            ),
          ),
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
  final fechaController = TextEditingController(text: '2026-06-11');
  final Set<String> partidosSeleccionados = {};

  bool guardando = false;
  String? mensaje;

  @override
  void dispose() {
    fechaController.dispose();
    super.dispose();
  }

  void cambiarSeleccion(String partidoId) {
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
      return data['fecha'] == fecha;
    }).toList();

    filtrados.sort((a, b) {
      final horaA = a.data()['hora']?.toString() ?? '';
      final horaB = b.data()['hora']?.toString() ?? '';
      return horaA.compareTo(horaB);
    });

    return filtrados;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(title: const Text('Seleccionar partidos del día')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('partidos').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error al cargar partidos: ${snapshot.error}'),
            );
          }

          final todosLosPartidos = snapshot.data?.docs ?? [];
          final partidosDelDia = filtrarPartidosPorFecha(todosLosPartidos);

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Padding(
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
                              'Fecha de pronóstico',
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
                                  partidosSeleccionados.clear();
                                  mensaje = null;
                                });
                              },
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Seleccionados: ${partidosSeleccionados.length}/2',
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (mensaje != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: mensaje!.contains('correctamente')
                              ? Colors.green.shade50
                              : Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(mensaje!),
                      ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: partidosDelDia.isEmpty
                          ? const Center(
                              child: Text(
                                'No hay partidos registrados para esta fecha.',
                              ),
                            )
                          : ListView.separated(
                              itemCount: partidosDelDia.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final doc = partidosDelDia[index];
                                final data = doc.data();

                                final equipoLocal =
                                    data['equipoLocal']?.toString() ?? '';
                                final equipoVisitante =
                                    data['equipoVisitante']?.toString() ?? '';
                                final hora = data['hora']?.toString() ?? '';
                                final fase = data['fase']?.toString() ?? '';
                                final sede = data['sede']?.toString() ?? '';
                                final fechaPartido =
                                    data['fecha']?.toString() ??
                                    fechaController.text.trim();

                                final seleccionado = partidosSeleccionados
                                    .contains(doc.id);

                                return Card(
                                  elevation: seleccionado ? 4 : 1,
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: seleccionado
                                          ? Colors.green
                                          : Colors.grey.shade300,
                                      child: Icon(
                                        seleccionado
                                            ? Icons.check
                                            : Icons.sports_soccer,
                                        color: seleccionado
                                            ? Colors.white
                                            : Colors.black54,
                                      ),
                                    ),
                                    title: PartidoConBanderas(partido: data),
                                    subtitle: Text(
                                      '$fechaPartido • $hora • $fase\n$sede',
                                    ),
                                    isThreeLine: true,
                                    trailing: Checkbox(
                                      value: seleccionado,
                                      onChanged: (_) {
                                        cambiarSeleccion(doc.id);
                                      },
                                    ),
                                    onTap: () {
                                      cambiarSeleccion(doc.id);
                                    },
                                  ),
                                );
                              },
                            ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: guardando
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
  final fechaController = TextEditingController(text: '2026-06-11');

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
  }

  @override
  void dispose() {
    fechaController.dispose();
    p1LocalController.dispose();
    p1VisitanteController.dispose();
    p2LocalController.dispose();
    p2VisitanteController.dispose();
    super.dispose();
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

  void activarEdicionPronostico() {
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
      final participacionRef = firestore
          .collection('participaciones')
          .doc(participacionId);
      final movimientoRef = firestore.collection('movimientos_saldo').doc();

      String? mensajeBloqueo;
      bool eraEdicion = false;

      await firestore.runTransaction((transaction) async {
        final usuarioDoc = await transaction.get(usuarioRef);
        final pronosticoExistente = await transaction.get(pronosticoRef);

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

  Widget resumenPronosticoExistente() {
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
                  'Para modificarlo, presiona Editar.',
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

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    selectorFechaPronostico(),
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
                    resumenPronosticoExistente(),
                    const SizedBox(height: 16),
                    tarjetaPartido(
                      titulo: 'Partido 1',
                      partido: datos.partido1,
                      localController: p1LocalController,
                      visitanteController: p1VisitanteController,
                      habilitado: !formularioPronosticoBloqueado,
                    ),
                    const SizedBox(height: 16),
                    tarjetaPartido(
                      titulo: 'Partido 2',
                      partido: datos.partido2,
                      localController: p2LocalController,
                      visitanteController: p2VisitanteController,
                      habilitado: !formularioPronosticoBloqueado,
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
                                  guardando || formularioPronosticoBloqueado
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
                                      !formularioPronosticoBloqueado
                                  ? null
                                  : activarEdicionPronostico,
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

class TablaPosicionesPage extends StatelessWidget {
  const TablaPosicionesPage({super.key});

  String obtenerMedalla(int posicion) {
    if (posicion == 1) return '🥇';
    if (posicion == 2) return '🥈';
    if (posicion == 3) return '🥉';
    return '#$posicion';
  }

  Color obtenerColorRanking(int posicion) {
    if (posicion == 1) return Colors.amber.shade100;
    if (posicion == 2) return Colors.grey.shade200;
    if (posicion == 3) return Colors.brown.shade100;
    return Colors.white;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(title: const Text('Tabla de posiciones')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('usuarios')
            .orderBy('puntosActuales', descending: true)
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
                  'Error al cargar la tabla:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final usuarios =
              snapshot.data?.docs.where((doc) {
                final data = doc.data();
                final rol = data['rol']?.toString() ?? 'jugador';

                return data['activo'] == true &&
                    (rol == 'jugador' || rol == 'administrador');
              }).toList() ??
              [];

          if (usuarios.isEmpty) {
            return const Center(
              child: Text('No hay usuarios activos registrados.'),
            );
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'Ranking actual',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Puntos acumulados desde el último reinicio o desde el inicio del juego.',
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: ListView.separated(
                        itemCount: usuarios.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final posicion = index + 1;
                          final data = usuarios[index].data();

                          final nombre =
                              data['nombre']?.toString() ?? 'Usuario';
                          final email = data['email']?.toString() ?? '';
                          final rol = data['rol']?.toString() ?? 'jugador';
                          final puntos =
                              (data['puntosActuales'] as num?)?.toInt() ?? 0;

                          return Card(
                            color: obtenerColorRanking(posicion),
                            elevation: posicion <= 3 ? 4 : 1,
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.green.shade700,
                                child: Text(
                                  obtenerMedalla(posicion),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              title: Text(
                                nombre,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text('$email\nRol: $rol'),
                              isThreeLine: true,
                              trailing: Text(
                                '$puntos pts',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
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

class RegistrarResultadosPage extends StatefulWidget {
  final String adminUid;

  const RegistrarResultadosPage({super.key, required this.adminUid});

  @override
  State<RegistrarResultadosPage> createState() =>
      _RegistrarResultadosPageState();
}

class _RegistrarResultadosPageState extends State<RegistrarResultadosPage> {
  final fechaController = TextEditingController(text: '2026-06-11');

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
        mensaje = null;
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

  void activarEdicionResultado() {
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

        if (acertoAmbos) {
          puntosGanados = 0;
          ganadoresIds.add(usuarioId);
          ganadoresNombres.add(usuarioNombre);
        } else if (acertoPartido1 || acertoPartido2) {
          puntosGanados = 1;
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
            '\n\nEl premio queda pendiente de entrega. Luego agregaremos el botón para confirmar pago.';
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
        'creadoEn': FieldValue.serverTimestamp(),
      };
    }

    final List<Map<String, dynamic>> diasNoRepartidos = [];
    final Set<String> diasPremioTotal = {};

    double montoPremioTotalCalculado = 0;
    double montoNoRepartido = 0;

    for (final fondoDoc in fondosDisponibles) {
      final fondoData = fondoDoc.data();

      final fechaFondo = fondoData['fecha']?.toString() ?? fondoDoc.id;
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

      await firestore
          .collection('premios')
          .doc(premioId)
          .set(premio, SetOptions(merge: true));

      premiosCalculados.add(premio);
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

    if (!hayGanador) {
      setState(() {
        mensaje = 'No se puede cerrar el ciclo porque no hubo ganador.';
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

      final resultadoRef = firestore.collection('resultados').doc(fecha);
      final resultadoActualizado = await resultadoRef.get();

      if (resultadoActualizado.data()?['cicloCerrado'] == true) {
        if (!mounted) return;

        setState(() {
          procesando = false;
          mensaje = 'Este ciclo ya fue cerrado anteriormente.';
        });
        return;
      }

      final cicloId =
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
        return puntosB.compareTo(puntosA);
      });

      final ganadoresIds = List<String>.from(resultado['ganadoresIds'] ?? []);
      final ganadoresNombres = List<String>.from(
        resultado['ganadoresNombres'] ?? [],
      );

      final batch = firestore.batch();

      batch.update(firestore.collection('ciclos').doc(cicloId), {
        'estado': 'cerrado',
        'fechaFin': fecha,
        'motivoCierre': 'ganador_doble',
        'ganadoresIds': ganadoresIds,
        'ganadoresNombres': ganadoresNombres,
        'tablaFinal': tablaFinal,
        'cerradoPor': widget.adminUid,
        'cerradoEn': FieldValue.serverTimestamp(),
      });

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

      batch.update(resultadoRef, {
        'cicloCerrado': true,
        'cicloCerradoPor': widget.adminUid,
        'cicloCerradoEn': FieldValue.serverTimestamp(),
        'nuevoCicloId': nuevoCicloId,
      });

      for (final usuarioDoc in usuariosSnapshot.docs) {
        batch.update(usuarioDoc.reference, {'puntosActuales': 0});
      }

      await batch.commit();

      if (!mounted) return;

      setState(() {
        procesando = false;
        mensaje =
            'Ciclo cerrado correctamente.\n\n'
            'Ciclo cerrado: $cicloId\n'
            'Nuevo ciclo activo: $nuevoCicloId\n'
            'Los puntos actuales fueron reiniciados a 0.';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ciclo cerrado y puntos reiniciados')),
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
            Text(detallePartido(partido)),
            const SizedBox(height: 18),
            const Text(
              'Marcador real',
              style: TextStyle(fontWeight: FontWeight.bold),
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
          color: Colors.green.shade50,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Resultado ya registrado:\n\n'
                  '${data['partido1Nombre']}: ${data['p1LocalReal']} - ${data['p1VisitanteReal']}\n'
                  '${data['partido2Nombre']}: ${data['p2LocalReal']} - ${data['p2VisitanteReal']}\n\n'
                  'Ciclo: ${data['cicloId'] ?? 'Sin ciclo'}\n'
                  'Pronósticos procesados: ${data['totalPronosticosProcesados'] ?? 0}\n'
                  'Puntos entregados: ${data['totalPuntosEntregados'] ?? 0}\n'
                  'Ganador: $textoGanador\n'
                  'Premio calculado: ${hayGanador ? formatoDinero(montoPremioCalculado) : 'No aplica'}\n'
                  'Días incluidos en premio: ${diasPremio is List && diasPremio.isNotEmpty ? diasPremio.join(', ') : 'Ninguno'}\n'
                  'Premio entregado: ${premioEntregado ? 'Sí' : 'No'}\n'
                  'Ciclo cerrado: ${cicloCerrado ? 'Sí' : 'No'}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                if (hayGanador && !premioEntregado) ...[
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: procesando
                        ? null
                        : () => confirmarPremioEntregado(fecha),
                    icon: const Icon(Icons.payments),
                    label: const Text('Confirmar premio entregado'),
                  ),
                ],
                if (hayGanador && premioEntregado) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Premio entregado correctamente.',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
                if (hayGanador && !cicloCerrado) ...[
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: procesando
                        ? null
                        : () => cerrarCicloYReiniciarPuntos(data),
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('Cerrar ciclo y reiniciar puntos'),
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
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Fecha de resultados',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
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
                              'Cambia de día con las flechas o selecciona otra fecha desde el calendario.',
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
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: mensaje!.contains('Error')
                              ? Colors.orange.shade50
                              : Colors.green.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(mensaje!),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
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
                ),
              ),
            );
          }

          final resultados = snapshot.data?.docs ?? [];

          if (resultados.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Todavía no hay resultados registrados.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Días registrados',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Consulta los resultados reales, pronósticos y puntos entregados por cada día.',
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: ListView.separated(
                        itemCount: resultados.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final doc = resultados[index];
                          final data = doc.data();

                          final fecha = data['fecha']?.toString() ?? doc.id;
                          final partido1Nombre =
                              data['partido1Nombre']?.toString() ?? 'Partido 1';
                          final partido2Nombre =
                              data['partido2Nombre']?.toString() ?? 'Partido 2';

                          final p1LocalReal = data['p1LocalReal'] ?? '-';
                          final p1VisitanteReal =
                              data['p1VisitanteReal'] ?? '-';
                          final p2LocalReal = data['p2LocalReal'] ?? '-';
                          final p2VisitanteReal =
                              data['p2VisitanteReal'] ?? '-';

                          final totalPronosticos =
                              data['totalPronosticosProcesados'] ?? 0;
                          final totalPuntos =
                              data['totalPuntosEntregados'] ?? 0;

                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.green.shade700,
                                child: const Icon(
                                  Icons.calendar_month,
                                  color: Colors.white,
                                ),
                              ),
                              title: Text(
                                fecha,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                '$partido1Nombre: $p1LocalReal - $p1VisitanteReal\n'
                                '$partido2Nombre: $p2LocalReal - $p2VisitanteReal\n'
                                '${textoGanador(data)}\n'
                                'Pronósticos: $totalPronosticos • Puntos entregados: $totalPuntos',
                              ),
                              isThreeLine: false,
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        HistoricoDetallePage(fecha: fecha),
                                  ),
                                );
                              },
                            ),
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

  Widget tarjetaResultado(Map<String, dynamic> resultado) {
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

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Resultado real - $fecha',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            PartidoGuardadoConBanderas(
              data: resultado,
              prefijo: 'partido1',
              fontSize: 16,
            ),
            const SizedBox(height: 6),
            Text(
              'Resultado: $p1LocalReal - $p1VisitanteReal',
              style: const TextStyle(fontWeight: FontWeight.bold),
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
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            Text(
              textoGanador(resultado),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 12),
            Text('Pronósticos procesados: $totalPronosticos'),
            Text('Puntos entregados del día: $totalPuntos'),
            Text('Último ajuste aplicado a la tabla: $ajuste'),
            const SizedBox(height: 8),
            Text('Premio calculado: ${formatoDinero(montoPremio)}'),
            Text('Monto no repartido: ${formatoDinero(montoNoRepartido)}'),
          ],
        ),
      ),
    );
  }

  Widget tarjetaPronostico(Map<String, dynamic> pronostico) {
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
      estadoTexto = '🏆 Acertó ambos partidos';
    } else if (acertoPartido1 || acertoPartido2) {
      estadoTexto = 'Sumó 1 punto';
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              usuarioNombre,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            PartidoGuardadoConBanderas(
              data: pronostico,
              prefijo: 'partido1',
              fontSize: 15,
            ),
            const SizedBox(height: 4),
            Text('Pronóstico: $p1GolesLocal - $p1GolesVisitante'),
            const SizedBox(height: 10),
            PartidoGuardadoConBanderas(
              data: pronostico,
              prefijo: 'partido2',
              fontSize: 15,
            ),
            const SizedBox(height: 4),
            Text('Pronóstico: $p2GolesLocal - $p2GolesVisitante'),
            const SizedBox(height: 10),
            Text(
              estadoTexto,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: acertoAmbos || acertoPartido1 || acertoPartido2
                    ? Colors.green
                    : Colors.black54,
              ),
            ),
            Text('Puntos ganados este día: $puntosGanados'),
            Text('Aporte al fondo: ${formatoDinero(montoParticipacion)}'),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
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
                ),
              ),
            );
          }

          final data = snapshot.data ?? {};
          final resultado = data['resultado'] as Map<String, dynamic>?;
          final pronosticos =
              data['pronosticos'] as List<Map<String, dynamic>>? ?? [];

          if (resultado == null) {
            return const Center(
              child: Text('No se encontró el resultado de este día.'),
            );
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  tarjetaResultado(resultado),
                  const SizedBox(height: 16),
                  const Text(
                    'Pronósticos registrados',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  if (pronosticos.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'No hubo pronósticos registrados para este día.',
                        ),
                      ),
                    )
                  else
                    ...pronosticos.map(tarjetaPronostico),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(title: const Text('Herramientas de desarrollador')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  color: Colors.red.shade50,
                  child: const Padding(
                    padding: EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Zona de pruebas',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Estas acciones son solo para limpiar datos ficticios antes de usar la app de manera real.',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                if (procesando)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                if (mensaje != null) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: mensaje!.contains('Error')
                          ? Colors.orange.shade50
                          : Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(mensaje!),
                  ),
                  const SizedBox(height: 20),
                ],
                botonPeligro(
                  icono: Icons.restart_alt,
                  texto: 'Eliminar ciclos y reiniciar a ciclo 1',
                  onPressed: eliminarCiclosYReiniciar,
                ),
                const SizedBox(height: 14),
                botonPeligro(
                  icono: Icons.delete_forever,
                  texto: 'Eliminar resultados registrados',
                  onPressed: eliminarResultadosRegistrados,
                ),
                const SizedBox(height: 14),
                botonPeligro(
                  icono: Icons.money_off,
                  texto: 'Eliminar registros de abonos',
                  onPressed: eliminarRegistrosDeAbonos,
                ),
                const SizedBox(height: 14),
                botonPeligro(
                  icono: Icons.delete_sweep,
                  texto: 'Eliminar pronósticos de todos los usuarios',
                  onPressed: eliminarPronosticosDeUsuarios,
                ),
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
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        prefixIcon: Icon(icono),
      ),
    );
  }

  Widget selectorRol() {
    return DropdownButtonFormField<String>(
      value: rolSeleccionado,
      decoration: const InputDecoration(
        labelText: 'Rol del usuario',
        border: OutlineInputBorder(),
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
              });
            },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(title: const Text('Registrar usuario')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.person_add, size: 56, color: Colors.green),
                    const SizedBox(height: 12),
                    const Text(
                      'Nuevo usuario',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Crea una cuenta para un familiar. El usuario iniciará sesión con username y contraseña.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    campoTexto(
                      controller: nombreController,
                      label: 'Nombre visible',
                      icono: Icons.person,
                    ),
                    const SizedBox(height: 16),
                    campoTexto(
                      controller: usernameController,
                      label: 'Usuario',
                      icono: Icons.account_circle,
                    ),
                    const SizedBox(height: 16),
                    selectorRol(),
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
                    if (mensaje != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: mensaje!.contains('correctamente')
                              ? Colors.green.shade50
                              : Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(mensaje!),
                      ),
                    const SizedBox(height: 16),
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
      backgroundColor: const Color(0xFFF5F7FA),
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
                ),
              ),
            );
          }

          final usuarios = snapshot.data?.docs ?? [];

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Usuarios registrados',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Desde aquí puedes editar nombre, username, rol, estado y puntos. La eliminación real de Firebase Auth se hará más adelante con backend seguro.',
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (procesando)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    if (mensaje != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color:
                              mensaje!.contains('Error') ||
                                  mensaje!.contains('vacíos') ||
                                  mensaje!.contains('uso')
                              ? Colors.orange.shade50
                              : Colors.green.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(mensaje!),
                      ),
                      const SizedBox(height: 16),
                    ],
                    Expanded(
                      child: usuarios.isEmpty
                          ? const Center(
                              child: Text('No hay usuarios registrados.'),
                            )
                          : ListView.separated(
                              itemCount: usuarios.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final doc = usuarios[index];
                                return tarjetaUsuario(
                                  uid: doc.id,
                                  data: doc.data(),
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
      color: Colors.green.shade50,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              nombre,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text('Usuario: ${username.isEmpty ? 'Sin username' : username}'),
            Text('Rol: $rol'),
            Text('Estado: ${activo ? 'Activo' : 'Inactivo'}'),
            const SizedBox(height: 8),
            Text(
              'Saldo disponible: ${formatoDinero(saldo)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text('Total abonado: ${formatoDinero(totalAbonado)}'),
            Text('Total gastado: ${formatoDinero(totalGastado)}'),
          ],
        ),
      ),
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
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text('Todavía no hay abonos registrados.'),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Últimos abonos',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ...movimientos.map((doc) {
              final data = doc.data();

              final nombre = data['usuarioNombre']?.toString() ?? 'Usuario';
              final username = data['username']?.toString() ?? '';
              final monto = (data['monto'] as num?)?.toDouble() ?? 0;
              final saldoNuevo = (data['saldoNuevo'] as num?)?.toDouble() ?? 0;
              final observacion = data['observacion']?.toString() ?? '';

              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.green.shade700,
                    child: const Icon(Icons.attach_money, color: Colors.white),
                  ),
                  title: Text(
                    '$nombre ${username.isNotEmpty ? '($username)' : ''}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    'Abono: ${formatoDinero(monto)}\n'
                    'Saldo nuevo: ${formatoDinero(saldoNuevo)}'
                    '${observacion.isNotEmpty ? '\nObs: $observacion' : ''}',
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
      backgroundColor: const Color(0xFFF5F7FA),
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
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Abonar saldo a usuarios',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Registra pagos realizados por los participantes. Cada pronóstico consumirá \$1 del saldo disponible.',
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value:
                          usuarioSeleccionadoId != null &&
                              usuarios.any(
                                (doc) => doc.id == usuarioSeleccionadoId,
                              )
                          ? usuarioSeleccionadoId
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Usuario',
                        border: OutlineInputBorder(),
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
                    ),
                    const SizedBox(height: 16),
                    if (usuarioSeleccionado != null)
                      resumenUsuarioSeleccionado(usuarioSeleccionado.data()),
                    const SizedBox(height: 16),
                    TextField(
                      controller: montoController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Monto abonado',
                        hintText: 'Ejemplo: 5',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.attach_money),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: observacionController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Observación opcional',
                        hintText: 'Ejemplo: pago en efectivo',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.note),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (mensaje != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: mensaje!.contains('Error')
                              ? Colors.orange.shade50
                              : Colors.green.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(mensaje!),
                      ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: guardando || usuarioSeleccionado == null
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

class FondoAcumuladoPage extends StatefulWidget {
  const FondoAcumuladoPage({super.key});

  @override
  State<FondoAcumuladoPage> createState() => _FondoAcumuladoPageState();
}

class _FondoAcumuladoPageState extends State<FondoAcumuladoPage> {
  final desdeController = TextEditingController();
  final hastaController = TextEditingController();

  @override
  void dispose() {
    desdeController.dispose();
    hastaController.dispose();
    super.dispose();
  }

  bool fechaDentroDelFiltro(String fecha) {
    final desde = desdeController.text.trim();
    final hasta = hastaController.text.trim();

    if (desde.isNotEmpty && fecha.compareTo(desde) < 0) {
      return false;
    }

    if (hasta.isNotEmpty && fecha.compareTo(hasta) > 0) {
      return false;
    }

    return true;
  }

  List<QueryDocumentSnapshot<Map<String, dynamic>>> filtrarFondos(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> fondos,
  ) {
    return fondos.where((doc) {
      final data = doc.data();
      final fecha = data['fecha']?.toString() ?? doc.id;
      return fechaDentroDelFiltro(fecha);
    }).toList();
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

  Widget campoFecha({
    required TextEditingController controller,
    required String label,
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: 'YYYY-MM-DD',
        border: const OutlineInputBorder(),
        prefixIcon: const Icon(Icons.calendar_month),
      ),
      onChanged: (_) {
        setState(() {});
      },
    );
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

    Color colorEstado = Colors.green.shade700;

    if (estadoTexto == 'Reclamado') {
      colorEstado = Colors.grey;
    } else if (estadoTexto == 'Parcialmente repartido') {
      colorEstado = Colors.orange.shade700;
    }

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: colorEstado,
          child: const Icon(Icons.attach_money, color: Colors.white),
        ),
        title: Text(fecha, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(
          'Estado: $estadoTexto\n'
          'Disponible: ${formatoDinero(montoDisponible)}\n'
          'Entregado/Reclamado: ${formatoDinero(montoReclamado > 0 ? montoReclamado : 0)}\n'
          'Total del día: ${formatoDinero(montoTotal)}\n'
          'Participaciones: $totalParticipaciones\n'
          'Participantes: ${participantesTexto(participantes)}',
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => FondoDiaDetallePage(fecha: fecha),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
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
                ),
              ),
            );
          }

          final fondos = snapshot.data?.docs ?? [];
          final fondosFiltrados = filtrarFondos(fondos);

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
                      color: Colors.green.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Resumen del fondo',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Disponible en el filtro: ${formatoDinero(totalDisponible)}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                            Text(
                              'Total histórico en el filtro: ${formatoDinero(totalHistorico)}',
                            ),
                            Text(
                              'Total ya entregado/reclamado: ${formatoDinero(totalReclamado)}',
                            ),
                            Text('Días encontrados: ${fondosFiltrados.length}'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Column(
                      children: [
                        SelectorFechaNavegable(
                          controller: desdeController,
                          label: 'Desde',
                          permitirLimpiar: true,
                          onFechaCambiada: (_) {
                            setState(() {});
                          },
                        ),
                        const SizedBox(height: 12),
                        SelectorFechaNavegable(
                          controller: hastaController,
                          label: 'Hasta',
                          permitirLimpiar: true,
                          onFechaCambiada: (_) {
                            setState(() {});
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: fondosFiltrados.isEmpty
                          ? const Center(
                              child: Text(
                                'No hay fondos registrados para el filtro seleccionado.',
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

  Widget tarjetaParticipacion(Map<String, dynamic> data) {
    final nombre = data['usuarioNombre']?.toString() ?? 'Usuario';
    final email = data['usuarioEmail']?.toString() ?? '';
    final monto = (data['monto'] as num?)?.toDouble() ?? 0;

    final p1Local = data['p1GolesLocal'] ?? '-';
    final p1Visitante = data['p1GolesVisitante'] ?? '-';
    final p2Local = data['p2GolesLocal'] ?? '-';
    final p2Visitante = data['p2GolesVisitante'] ?? '-';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              nombre,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            if (email.isNotEmpty) Text(email),
            const SizedBox(height: 8),
            Text(
              'Aporte del día: ${formatoDinero(monto)}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 12),
            PartidoGuardadoConBanderas(
              data: data,
              prefijo: 'partido1',
              fontSize: 15,
            ),
            const SizedBox(height: 4),
            Text('Pronóstico: $p1Local - $p1Visitante'),
            const SizedBox(height: 10),
            PartidoGuardadoConBanderas(
              data: data,
              prefijo: 'partido2',
              fontSize: 15,
            ),
            const SizedBox(height: 4),
            Text('Pronóstico: $p2Local - $p2Visitante'),
          ],
        ),
      ),
    );
  }

  Widget tarjetaResumenFondo(Map<String, dynamic> data) {
    final montoTotal = (data['montoTotal'] as num?)?.toDouble() ?? 0;
    final montoDisponible = (data['montoDisponible'] as num?)?.toDouble() ?? 0;
    final montoReclamado = montoTotal - montoDisponible;
    final totalParticipaciones =
        (data['totalParticipaciones'] as num?)?.toInt() ?? 0;
    final estado = data['estado']?.toString() ?? 'disponible';
    String estadoVisual = 'Disponible';

    if (montoTotal <= 0) {
      estadoVisual = 'Sin fondo';
    } else if (montoDisponible <= 0) {
      estadoVisual = 'Reclamado';
    } else if (montoDisponible < montoTotal) {
      estadoVisual = 'Parcialmente repartido';
    }
    final participantes = data['participantesNombres'];

    String participantesTexto = 'Sin participantes';

    if (participantes is List && participantes.isNotEmpty) {
      participantesTexto = participantes.join(', ');
    }

    return Card(
      color: Colors.green.shade50,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Fondo del día $fecha',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'Monto disponible: ${formatoDinero(montoDisponible)}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            Text(
              'Monto entregado/reclamado: ${formatoDinero(montoReclamado > 0 ? montoReclamado : 0)}',
            ),
            Text('Monto total del día: ${formatoDinero(montoTotal)}'),
            Text('Participaciones: $totalParticipaciones'),
            Text('Estado: $estadoVisual'),
            Text('Estado interno: $estado'),
            const SizedBox(height: 8),
            Text('Participantes: $participantesTexto'),
          ],
        ),
      ),
    );
  }

  Widget tarjetaRepartosDelDia(Map<String, dynamic> fondo) {
    final repartos = fondo['repartos'];

    if (repartos is! List || repartos.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Todavía no se ha entregado premio usando el fondo de este día.',
          ),
        ),
      );
    }

    return Card(
      color: Colors.orange.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Premios entregados desde este fondo',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '$ganadorNombre recibió ${formatoDinero(monto)}'
                  '${fechaGanadora.isNotEmpty ? ' por ganar el $fechaGanadora' : ''}',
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
      backgroundColor: const Color(0xFFF5F7FA),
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
                  tarjetaResumenFondo(fondo),
                  const SizedBox(height: 16),
                  tarjetaRepartosDelDia(fondo),
                  const SizedBox(height: 18),
                  const Text(
                    'Participantes y pronósticos',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  if (participaciones.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'No hay participantes registrados para este día.',
                        ),
                      ),
                    )
                  else
                    ...participaciones.map(tarjetaParticipacion),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
