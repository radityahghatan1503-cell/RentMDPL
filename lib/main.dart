import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/database/app_database.dart';
import 'repositories/auth_repository.dart';
import 'repositories/category_repository.dart';
import 'repositories/product_repository.dart';
import 'repositories/rental_repository.dart';
import 'repositories/payment_repository.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'viewmodels/home_viewmodel.dart';
import 'viewmodels/product_viewmodel.dart';
import 'viewmodels/cart_viewmodel.dart';
import 'viewmodels/rental_viewmodel.dart';
import 'viewmodels/payment_viewmodel.dart';
import 'viewmodels/profile_viewmodel.dart';
import 'routes/app_routes.dart';
import 'theme/app_theme.dart';
import 'package:sqflite/sqflite.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final database = AppDatabase.instance;
  final authRepository = SqfliteAuthRepository(database: database);
  final categoryRepository = SqfliteCategoryRepository(database: database);
  final productRepository = SqfliteProductRepository(database: database);
  final rentalRepository = SqfliteRentalRepository(database: database);
  final paymentRepository = SqflitePaymentRepository(database: database);
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) { databaseFactory = databaseFactoryFfiWeb; }
  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AuthViewModel(authRepository)),
      ChangeNotifierProvider(create: (_) => HomeViewModel(categoryRepository, productRepository)),
      ChangeNotifierProvider(create: (_) => ProductViewModel(productRepository)),
      ChangeNotifierProvider(create: (_) => CartViewModel(rentalRepository)),
      ChangeNotifierProvider(create: (_) => RentalViewModel(rentalRepository)),
      ChangeNotifierProvider(create: (_) => PaymentViewModel(paymentRepository, rentalRepository)),
      ChangeNotifierProvider(create: (_) => ProfileViewModel(authRepository)),
    ],
    child: const MyApp(),
  ));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'rentMDPL',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    initialRoute: AppRoutes.login,
    onGenerateRoute: AppRoutes.onGenerateRoute,
  );
}
