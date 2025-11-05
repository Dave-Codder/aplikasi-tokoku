import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:tokoku_app/pages/URL/constants.dart';

class AIChat extends StatefulWidget {
  const AIChat({super.key});

  @override
  State<AIChat> createState() => _AIChatState();
}

class _AIChatState extends State<AIChat> {
  final TextEditingController _controller = TextEditingController();
  final List<_ChatMessage> _messages = <_ChatMessage>[];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Add the initial welcome message from the assistant.
    _messages.add(
      _ChatMessage(
        role: 'assistant',
        content: 'Selamat datang di AI Granite untuk Tokoku',
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final content = _controller.text.trim();
    if (content.isEmpty || _isLoading) return;

    setState(() {
      _messages.add(_ChatMessage(role: 'user', content: content));
      _isLoading = true;
    });
    _controller.clear();

    try {
      final responseText = await _callWatsonx(messages: _messages);
      if (mounted) {
        setState(() {
          _messages.add(_ChatMessage(role: 'assistant', content: responseText));
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages.add(
            _ChatMessage(
              role: 'assistant',
              content: 'Terjadi kesalahan saat memanggil AI: $e',
              isError: true,
            ),
          );
          _isLoading = false;
        });
      }
    }
  }

  Future<String> _callWatsonx({required List<_ChatMessage> messages}) async {
    // Only Replicate is supported per request
    return _callReplicate(messages: messages);
  }

  Future<String> _callReplicate({required List<_ChatMessage> messages}) async {
    // Create prediction
    final dio = Dio(
      BaseOptions(
        baseUrl: REPLICATE_API_BASE,
        headers: {
          'Authorization': 'Bearer $REPLICATE_API_TOKEN',
          'Content-Type': 'application/json',
        },
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 60), // Increased timeout
      ),
    );

    // Prime the model to respond in Indonesian and plain text.
    final baseMessages =
        messages.map((m) => {'role': m.role, 'content': m.content}).toList();

    final chatMessages = [
      {
        'role': 'user',
        'content':
            'PENTING: Anda adalah Asisten Tokoku, sebuah asisten AI yang ramah dan membantu untuk aplikasi e-commerce bernama "Tokoku". Tugas utama Anda adalah menjawab pertanyaan pengguna terkait produk, pesanan, dan informasi umum tentang toko. Jaga agar jawaban Anda tetap relevan dengan konteks e-commerce. Selalu jawab dalam Bahasa Indonesia. Jangan gunakan format JSON, Markdown, atau format lainnya. Berikan jawaban hanya sebagai teks biasa.',
      },
      {
        'role': 'assistant',
        'content':
            'Baik, saya mengerti. Saya adalah Asisten Tokoku. Saya akan selalu menjawab dalam Bahasa Indonesia, tetap fokus pada topik e-commerce, dan memberikan jawaban sebagai teks biasa.'
      },
      ...baseMessages,
    ];

    final body = {
      'input': {
        'messages': chatMessages,
        'temperature': 0.6,
        'top_p': 0.9,
        'top_k': 50,
        'max_tokens': 1024, // Increased max_tokens for longer responses
        'min_tokens': 0,
        'add_generation_prompt': false, // Set to false as it can interfere
        'stream': false,
      },
    };

    Response createResp;
    try {
      createResp = await dio.post(
        '/v1/models/$REPLICATE_MODEL_OWNER/$REPLICATE_MODEL_NAME/predictions',
        data: jsonEncode(body),
      );
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final server = e.response?.data;
      if (status == 402) {
        throw Exception(
          'Replicate: 402 Payment Required. Tambahkan saldo/kartu di akun Replicate Anda atau kurangi biaya request (mis. max_tokens). ${server ?? ''}',
        );
      }
      if (status == 401) {
        throw Exception(
          'Replicate: 401 Unauthorized. Periksa API token. ${server ?? ''}',
        );
      }
      if (status == 429) {
        throw Exception(
          'Replicate: 429 Rate limited. Coba lagi nanti. ${server ?? ''}',
        );
      }
      throw Exception(
        'Replicate create failed (${status ?? 'unknown'}): ${e.message} ${server ?? ''}',
      );
    }
    final predictionId = createResp.data['id'] as String;

    // Poll until status is succeeded/failed/canceled
    String status = createResp.data['status'] as String? ?? 'starting';
    List<dynamic> output = [];
    while (status == 'starting' ||
        status == 'processing' ||
        status == 'queued') {
      await Future.delayed(const Duration(seconds: 2)); // Increased delay
      Response poll;
      try {
        poll = await dio.get('/v1/predictions/$predictionId');
      } on DioException catch (e) {
        final status = e.response?.statusCode;
        final server = e.response?.data;
        if (status == 402) {
          throw Exception(
            'Replicate: 402 Payment Required saat polling. ${server ?? ''}',
          );
        }
        if (status == 429) {
          throw Exception(
            'Replicate: 429 Rate limited saat polling. ${server ?? ''}',
          );
        }
        throw Exception(
          'Replicate poll failed (${status ?? 'unknown'}): ${e.message} ${server ?? ''}',
        );
      }
      status = poll.data['status'] as String? ?? status;
      output = (poll.data['output'] as List<dynamic>?) ?? output;
      if (status == 'succeeded') break;
      if (status == 'failed' || status == 'canceled') {
        final err = poll.data['error'];
        throw Exception('Replicate prediction $status: $err');
      }
    }

    if (output.isEmpty) {
      throw Exception('Replicate returned no output');
    }
    // Schema is array of strings; concatenate
    final buffer = StringBuffer();
    for (final chunk in output) {
      if (chunk is String) buffer.write(chunk);
    }
    var responseString = buffer.toString().trim();

    // The model sometimes returns a JSON object that looks like an OpenAI response.
    // We need to parse it to extract the actual content.
    final jsonStartIndex = responseString.indexOf('{');
    if (jsonStartIndex != -1) {
      final jsonPart = responseString.substring(jsonStartIndex);
      try {
        final decoded = jsonDecode(jsonPart);
        if (decoded is Map<String, dynamic>) {
          final choices = decoded['choices'] as List<dynamic>?;
          if (choices != null && choices.isNotEmpty) {
            final firstChoice = choices.first as Map<String, dynamic>?;
            if (firstChoice != null && firstChoice.containsKey('message')) {
              final message = firstChoice['message'] as Map<String, dynamic>?;
              if (message != null && message.containsKey('content')) {
                final content = message['content'] as String?;
                if (content != null) {
                  return content.trim();
                }
              }
            }
          }
        }
      } catch (e) {
        // JSON parsing failed, proceed to the next parsing methods.
      }
    }

    // 1. Coba ekstrak konten dari tag <response>
    final responseRegex = RegExp(r'<response>([\s\S]*?)<\/response>');
    var match = responseRegex.firstMatch(responseString);
    if (match != null && match.groupCount > 0) {
      responseString = match.group(1)!.trim();
    }

    // 2. Coba urai hasilnya sebagai JSON, karena model mungkin mengembalikan JSON
    try {
      final decoded = jsonDecode(responseString);
      if (decoded is Map<String, dynamic>) {
        // Coba kunci umum yang mungkin berisi respons teks
        const possibleKeys = [
          'response',
          'content',
          'text',
          'message',
          'answer',
          'jawaban'
        ];
        for (final key in possibleKeys) {
          if (decoded.containsKey(key) && decoded[key] is String) {
            return decoded[key];
          }
        }
        // Jika tidak ada kunci umum, dan hanya ada satu nilai dalam map, kembalikan itu
        if (decoded.values.length == 1 && decoded.values.first is String) {
          return decoded.values.first;
        }
      }
      // Jika JSON adalah list, gabungkan elemennya
      if (decoded is List) {
        return decoded.map((e) => e.toString()).join(' ');
      }
    } catch (e) {
      // Bukan JSON, jadi kita kembalikan string yang kita punya.
    }

    return responseString;
  }

  // Granite Playground support removed by request.

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Chat (Granite)'),
        backgroundColor: const Color(0xFF3F2373),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete),
            color: Colors.white,
            onPressed: () {
              setState(() {
                _messages.clear();
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final m = _messages[index];
                final isUser = m.role == 'user';
                return Align(
                  alignment:
                      isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 12,
                    ),
                    decoration: BoxDecoration(
                      color:
                          m.isError
                              ? Colors.red.shade100
                              : isUser
                              ? const Color(0xFF3f2179)
                              : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      m.content,
                      style: TextStyle(
                        color:
                            m.isError
                                ? Colors.red.shade800
                                : isUser
                                ? Colors.white
                                : Colors.black87,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: LinearProgressIndicator(minHeight: 2),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: const InputDecoration(
                        hintText: 'Tulis pesan...',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: _sendMessage,
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF3f2179),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatMessage {
  final String role; // 'user' | 'assistant'
  final String content;
  final bool isError;

  _ChatMessage({
    required this.role,
    required this.content,
    this.isError = false,
  });
}
