import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/post.dart';

class PostService {
  PostService({http.Client? client}) : _client = client ?? http.Client();

  static const String baseUrl = 'https://jsonplaceholder.typicode.com';
  static const Duration _timeout = Duration(seconds: 12);

  final http.Client _client;

  Future<List<Post>> fetchPosts() async {
    // 1. Buat alamat
    final uri = Uri.parse('$baseUrl/posts');

    // 2. Kirim request
    final http.Response response;
    try {
      response = await _client.get(uri).timeout(_timeout);
    } on TimeoutException {
      throw Exception('Waktu koneksi habis saat memuat pengumuman.');
    } on Exception catch (e) {
      throw Exception('Gagal terhubung ke server: $e');
    }

    // 3. Cek status code
    if (response.statusCode != 200) {
      throw Exception(
        'Gagal memuat pengumuman (Kode HTTP: ${response.statusCode}).',
      );
    }

    // 4. Ubah JSON menjadi objek
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! List) {
        throw const FormatException('Format respons daftar pengumuman tidak valid.');
      }
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(Post.fromJson)
          .toList();
    } on FormatException catch (e) {
      throw Exception('Gagal memproses data pengumuman: ${e.message}');
    }
  }

  Future<List<CommentItem>> fetchComments(int postId) async {
    // 1. Buat alamat
    final uri = Uri.parse('$baseUrl/posts/$postId/comments');

    // 2. Kirim request
    final http.Response response;
    try {
      response = await _client.get(uri).timeout(_timeout);
    } on TimeoutException {
      throw Exception('Waktu koneksi habis saat memuat komentar.');
    } on Exception catch (e) {
      throw Exception('Gagal terhubung ke server: $e');
    }

    // 3. Cek status code
    if (response.statusCode != 200) {
      throw Exception(
        'Gagal memuat komentar (Kode HTTP: ${response.statusCode}).',
      );
    }

    // 4. Ubah JSON menjadi objek
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! List) {
        throw const FormatException('Format respons komentar tidak valid.');
      }
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(CommentItem.fromJson)
          .toList();
    } on FormatException catch (e) {
      throw Exception('Gagal memproses data komentar: ${e.message}');
    }
  }

  Future<Post> createPost({
    required String title,
    required String body,
    int userId = 1,
  }) async {
    // 1. Buat alamat
    final uri = Uri.parse('$baseUrl/posts');

    // 2. Kirim request
    final http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: const {'Content-Type': 'application/json; charset=UTF-8'},
            body: jsonEncode({
              'title': title,
              'body': body,
              'userId': userId,
            }),
          )
          .timeout(_timeout);
    } on TimeoutException {
      throw Exception('Waktu koneksi habis saat mengirim pengumuman.');
    } on Exception catch (e) {
      throw Exception('Gagal terhubung ke server: $e');
    }

    // 3. Cek status code
    if (response.statusCode != 201 && response.statusCode != 200) {
      throw Exception(
        'Gagal mempublikasikan pengumuman (Kode HTTP: ${response.statusCode}).',
      );
    }

    // 4. Ubah JSON menjadi objek
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Format respons pengumuman baru tidak valid.');
      }
      return Post.fromJson(decoded);
    } on FormatException catch (e) {
      throw Exception('Gagal memproses respons server: ${e.message}');
    }
  }
}
