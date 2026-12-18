import 'package:app_lecturador/app/theme/app_theme.dart';
import 'package:app_lecturador/features/consulta_recibo/presentation/pages/consulta_recibo_page.dart';
import 'package:flutter/material.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Lecturador JASS',
      theme: AppTheme.light,
      home: const ConsultaReciboPage(),
    );
  }
}
