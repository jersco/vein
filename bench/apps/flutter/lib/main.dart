// The bench app: 1,000 rows with a picture and two lines, a pushed page, a text field, one animation.
import 'package:flutter/material.dart';

void main() => runApp(const MaterialApp(title: 'Bench', home: HomePage()));

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bench')),
      body: Column(children: [
        const Padding(padding: EdgeInsets.all(16), child: TextField(decoration: InputDecoration(hintText: 'Write here'))),
        Expanded(
          child: ListView.builder(
            itemCount: 1000,
            itemBuilder: (context, i) => ListTile(
              leading: Image.asset('assets/p${i % 8}.png', width: 48, height: 48),
              title: Text('Row $i'),
              subtitle: Text('Second line of row $i'),
              onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (context) => DetailPage(row: i))),
            ),
          ),
        ),
      ]),
    );
  }
}

class DetailPage extends StatefulWidget {
  const DetailPage({super.key, required this.row});
  final int row;

  @override
  State<DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<DetailPage> {
  bool big = false;

  @override
  Widget build(BuildContext context) {
    final side = big ? 240.0 : 120.0;
    return Scaffold(
      appBar: AppBar(title: Text('Row ${widget.row}')),
      body: Center(
        child: Column(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutBack,
            width: side,
            height: side,
            child: Image.asset('assets/p${widget.row % 8}.png'),
          ),
          FilledButton(onPressed: () => setState(() => big = !big), child: const Text('Grow')),
        ]),
      ),
    );
  }
}
