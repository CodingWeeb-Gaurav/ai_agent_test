import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:file_saver/file_saver.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'n8n AI Agent Test',
      theme: ThemeData.dark().copyWith(
        primaryColor: Colors.blue,
        scaffoldBackgroundColor: const Color(0xFF121212),
      ),
      home: const AgentForm(),
    );
  }
}

class AgentForm extends StatefulWidget {
  const AgentForm({super.key});

  @override
  State<AgentForm> createState() => _AgentFormState();
}

class _AgentFormState extends State<AgentForm> {
  final TextEditingController _controller = TextEditingController();
  String _response = "";

  final String samplePrompt = """
I need a simple system for managing appointments.
Patients should be able to book slots online instead of calling.
I want reminders sent automatically to reduce no-shows.
For me, I’d like to see a calendar of all appointments and patient history when they visit.
Billing also should be included so I don’t have to maintain separate records.
""";

  Future<void> _sendRequest() async {
    final url = Uri.parse("http://51.38.38.66:8080/api/prompt");

    setState(() {
      _response = "Waiting for response...";
    });

    try {
      final response = await http
          .post(
            url,
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({"input": _controller.text}),
          )
          .timeout(const Duration(minutes: 5));

      String outputText = "";

      if (response.statusCode == 200) {
        try {
          final decoded = json.decode(response.body);

          // Handle Map with 'output', or List with first element containing 'output'
          if (decoded is Map && decoded.containsKey('output')) {
            outputText = decoded['output']?.toString() ?? '';
          } else if (decoded is List && decoded.isNotEmpty) {
            final first = decoded[0];
            if (first is Map && first.containsKey('output')) {
              outputText = first['output']?.toString() ?? '';
            } else {
              outputText = const JsonEncoder.withIndent('  ').convert(decoded);
            }
          } else {
            // Some other JSON structure — pretty print
            outputText = const JsonEncoder.withIndent('  ').convert(decoded);
          }
        } catch (_) {
          // Not JSON — use raw body
          outputText = response.body;
        }

        // Normalize escaped newlines if they remain (defensive)
        outputText = outputText.replaceAll(r'\n', '\n');

        setState(() {
          _response = outputText;
        });
      } else {
        setState(() {
          _response = "Error: ${response.statusCode}\n${response.body}";
        });
      }
    } catch (e) {
      setState(() {
        _response = "Failed to connect to the server: $e";
      });
    }
  }

  Future<void> _saveAsTxt() async {
    if (_response.isEmpty) return;
    try {
      final Uint8List bytes = Uint8List.fromList(utf8.encode(_response));
      await FileSaver.instance.saveFile(
        name: "agent_response",
        bytes: bytes,
        ext: "txt",
        mimeType: MimeType.text,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Saved as agent_response.txt")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Save failed: $e")),
        );
      }
    }
  }

  Future<void> _saveAsMd() async {
    if (_response.isEmpty) return;
    try {
      final Uint8List bytes = Uint8List.fromList(utf8.encode(_response));
      // Use MimeType.other for .md (safe fallback)
      await FileSaver.instance.saveFile(
        name: "agent_response",
        bytes: bytes,
        ext: "md",
        mimeType: MimeType.other,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Saved as agent_response.md")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Save failed: $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("n8n AI Agent Test")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _controller,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: "Enter text for AI agent",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            // Row with Insert sample + Send
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      setState(() {
                        _controller.text = samplePrompt;
                      });
                    },
                    icon: const Icon(Icons.input),
                    label: const Text("Insert Sample Prompt"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _sendRequest,
                    icon: const Icon(Icons.send),
                    label: const Text("Send"),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Response area
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[900],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade800),
                ),
                child: _response.isEmpty
                    ? const Center(child: Text("No response yet"))
                    : Markdown(
                        data: _response,
                        selectable: true,
                        styleSheet: MarkdownStyleSheet(
                          h1: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.blue),
                          h2: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.lightBlueAccent),
                          h3: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.cyanAccent),
                          p: const TextStyle(fontSize: 15, height: 1.45),
                          listBullet: const TextStyle(fontSize: 15),
                          code: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                        ),
                      ),
              ),
            ),

            const SizedBox(height: 12),

            // Save buttons (disabled when no response)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: _response.isEmpty ? null : _saveAsTxt,
                  icon: const Icon(Icons.download),
                  label: const Text("Save as .txt"),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: _response.isEmpty ? null : _saveAsMd,
                  icon: const Icon(Icons.download),
                  label: const Text("Save as .md"),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
// to run: flutter run -d chrome