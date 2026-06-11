import 'package:admob_multi_inline_banner_examples/AdaptiveSizeNoRecyclePage.dart';
import 'package:admob_multi_inline_banner_examples/AdaptiveSizeRecyclePage.dart';
import 'package:admob_multi_inline_banner_examples/AdManagerAdaptiveSizeNoRecyclePage.dart';
import 'package:admob_multi_inline_banner_examples/AdManagerAdaptiveSizeRecyclePage.dart';
import 'package:admob_multi_inline_banner_examples/DummyTestingPage.dart';
import 'package:admob_multi_inline_banner_examples/FixedSizeNoRecyclePage.dart';
import 'package:admob_multi_inline_banner_examples/FixedSizeRecyclePage.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const MyHomePage(title: 'Multiple inline banners'),
    );
  }
}

class MyHomePage extends StatelessWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(title)
      ),
      body: Center(
        child: ListView(
          children: [
            TextButton(child: Text("Fixed Size, No Recycle"), onPressed: () {
              Navigator.of(context).push(MaterialPageRoute(builder: (context) => FixedSizeNoRecyclePage()));
            }),
            TextButton(child: Text("Fixed Size, Recycle"), onPressed: () {
              Navigator.of(context).push(MaterialPageRoute(builder: (context) => FixedSizeRecyclePage()));
            }),
            TextButton(child: Text("Adaptive Size, No Recycle"), onPressed: () {
              Navigator.of(context).push(MaterialPageRoute(builder: (context) => AdaptiveSizeNoRecyclePage()));
            }),
            TextButton(child: Text("Adaptive Size, Recycle"), onPressed: () {
              Navigator.of(context).push(MaterialPageRoute(builder: (context) => AdaptiveSizeRecyclePage()));
            }),
            TextButton(child: Text("AdManager Adaptive Size, No Recycle"), onPressed: () {
              Navigator.of(context).push(MaterialPageRoute(builder: (context) => AdManagerAdaptiveSizeNoRecyclePage()));
            }),
            TextButton(child: Text("AdManager Adaptive Size, Recycle"), onPressed: () {
              Navigator.of(context).push(MaterialPageRoute(builder: (context) => AdManagerAdaptiveSizeRecyclePage()));
            }),
            TextButton(child: Text("Dummy Testing"), onPressed: () {
              Navigator.of(context).push(MaterialPageRoute(builder: (context) => DummyTestingPage()));
            }),
          ],
        ),
      ),
    );
  }
}
