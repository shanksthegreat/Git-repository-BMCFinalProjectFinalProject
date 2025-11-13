import 'package:my_app/providers/cart_provider.dart';
import 'package:my_app/screens/auth_wrapper.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'package:google_fonts/google_fonts.dart';


// Kitchenware & Appliances inspired colors
const Color kPrimaryBrown = Color(0xFF6B4F3F);    // Warm wood brown (primary)
const Color kSecondaryGray = Color(0xFF7D7D7D);  // Stainless steel gray (secondary)
const Color kLightCream = Color(0xFFF5F3EE);     // Light cream/off-white background
const Color kDarkText = Color(0xFF2C2A29);       // Dark charcoal text
const Color kErrorTerracotta = Color(0xFFD9573C);// Earthy terracotta red for errors

void main() async {
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();

  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final cartProvider = CartProvider();
  cartProvider.initializeAuthListener();

  runApp(
    ChangeNotifierProvider.value(
      value: cartProvider,
      child: const MyApp(),
    ),
  );

  FlutterNativeSplash.remove();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Kitchenware & Appliances',

      theme: ThemeData(
        colorScheme: ColorScheme(
          brightness: Brightness.light,
          primary: kPrimaryBrown,
          onPrimary: Colors.white,
          secondary: kSecondaryGray,
          onSecondary: Colors.white,
          error: kErrorTerracotta,
          onError: Colors.white,
          background: kLightCream,
          onBackground: kDarkText,
          surface: Colors.white,
          onSurface: kDarkText,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: kLightCream,

        textTheme: GoogleFonts.latoTextTheme(
          Theme.of(context).textTheme.apply(
            bodyColor: kDarkText,
            displayColor: kDarkText,
          ),
        ),

        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: kPrimaryBrown,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),

        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: kSecondaryGray.withOpacity(0.5)),
          ),
          labelStyle: TextStyle(color: kPrimaryBrown.withOpacity(0.85)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: kPrimaryBrown, width: 2.0),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: kErrorTerracotta, width: 2.0),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: kErrorTerracotta, width: 2.5),
          ),
        ),

        cardTheme: CardThemeData(
          elevation: 2,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          clipBehavior: Clip.antiAlias,
        ),

        appBarTheme: AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: kDarkText,
          elevation: 2,
          centerTitle: true,
          iconTheme: IconThemeData(color: kDarkText),
          titleTextStyle: GoogleFonts.lato(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: kDarkText,
          ),
        ),

        snackBarTheme: SnackBarThemeData(
          backgroundColor: kPrimaryBrown,
          contentTextStyle: const TextStyle(color: Colors.white),
          actionTextColor: kSecondaryGray,
        ),

        chipTheme: ChipThemeData(
          backgroundColor: kSecondaryGray.withOpacity(0.15),
          labelStyle: TextStyle(color: kPrimaryBrown),
          secondaryLabelStyle: TextStyle(color: kPrimaryBrown.withOpacity(0.7)),
          brightness: Brightness.light,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),

        bottomNavigationBarTheme: BottomNavigationBarThemeData(
          backgroundColor: kLightCream,
          selectedItemColor: kPrimaryBrown,
          unselectedItemColor: kSecondaryGray,
          elevation: 6,
          showUnselectedLabels: true,
        ),
      ),

      home: const AuthWrapper(),
    );
  }
}
