import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // <-- Add this import
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api/backend.dart'; // local backendUrl / backendUri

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
        colorScheme: ColorScheme.fromSeed(seedColor: const Color.fromARGB(255, 170, 255, 189)),
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color.fromARGB(255, 46, 58, 48),
          brightness: Brightness.dark,
        ),
      ),
      themeMode: ThemeMode.system, // Uses system theme (light/dark)
      home: const MyHomePage(title: 'Spam Detector'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});
  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final TextEditingController _controller = TextEditingController(); // <-- Add controller
  bool _isSubmitted = false;
  bool _isSpam = false;

  // new fields to hold API result
  String _prediction = '';
  double? _confidence;
  bool _loading = false;
  String _resultMessage = '';

  void _pasteMessage() async {
    final clipboardData = await Clipboard.getData('text/plain');
    if (clipboardData != null && clipboardData.text != null) {
      setState(() {
        _controller.text = clipboardData.text!;
      });
    }
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() {
        _resultMessage = 'Please enter a message.';
        _isSubmitted = true;
        _isSpam = false;
        _prediction = '';
        _confidence = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _resultMessage = '';
      _isSubmitted = false;
      _prediction = '';
      _confidence = null;
    });

    try {
      final resp = await http.post(
        backendUri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'text': text}),
      );

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body);
        final pred = (data['prediction'] ?? '').toString();
        final confNum = data['confidence'];
        final conf = confNum is num ? confNum.toDouble() : null;

        final isSpam = pred.toLowerCase().contains('spam');

        setState(() {
          _prediction = pred;
          _confidence = conf;
          _isSpam = isSpam;
          _isSubmitted = true;
          _resultMessage = 'Prediction: $_prediction${conf != null ? '  •  Confidence: ${(conf * 100).toStringAsFixed(1)}%' : ''}';
        });
      } else {
        setState(() {
          _resultMessage = 'Server error: ${resp.statusCode}';
          _isSubmitted = true;
          _isSpam = false;
        });
      }
    } catch (e) {
      setState(() {
        _resultMessage = 'Request failed: $e';
        _isSubmitted = true;
        _isSpam = false;
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: Container(
        color: const Color.fromARGB(255, 39, 56, 48),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 30.0),
                    child: const Text('Enter your message below:',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        color: Color.fromARGB(255, 182, 172, 123)
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.only(left: 20.0, right: 20.0),
                child: TextField(
                  controller: _controller, // <-- Attach controller
                  decoration: InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: 'Type your message here',
                    fillColor: const Color.fromARGB(0, 255, 255, 255),
                    filled: true,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // result box under the textbox
              if (_isSubmitted && _resultMessage.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.black12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _resultMessage,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: _isSpam ? Colors.red : Colors.green,
                          ),
                        ),
                        if (_prediction.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 6.0),
                            child: Text(
                              'Model output: $_prediction',
                              style: const TextStyle(fontSize: 12, color: Colors.white70),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),

              // legacy simple text if you still want it (optional)
              if (!_isSubmitted && _resultMessage.isEmpty) const SizedBox(),
            ],
          ),
        ),
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton(
            onPressed: _pasteMessage, // <-- Call paste method
            tooltip: 'Paste',
            child: const Icon(Icons.paste),
          ),
          const SizedBox(height: 16),
          FloatingActionButton(
            onPressed: _loading ? null : _sendMessage,
            tooltip: 'Send',
            child: _loading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.send),
          ),
        ],
      )
    );
  }
}
