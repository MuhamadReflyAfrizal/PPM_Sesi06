import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nusa_info/screens/home_screen.dart';
import 'package:nusa_info/services/post_service.dart';

Widget _buildTestApp(PostService postService) {
  return MaterialApp(
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
    ),
    home: HomeScreen(postService: postService),
  );
}

void main() {
  testWidgets('HomeScreen renders posts fetched from GET /posts', (
    tester,
  ) async {
    final mockClient = MockClient((request) async {
      if (request.method == 'GET' && request.url.path == '/posts') {
        return http.Response(
          jsonEncode([
            {
              'id': 1,
              'userId': 1,
              'title': 'Jadwal Kuliah Semester Genap',
              'body': 'Perkuliahan dimulai hari Senin pukul 08.00 WIB.',
            },
            {
              'id': 2,
              'userId': 2,
              'title': 'Beasiswa Prestasi 2026',
              'body': 'Pendaftaran dibuka hingga akhir bulan ini.',
            },
          ]),
          200,
        );
      }
      return http.Response('Not Found', 404);
    });

    await tester.pumpWidget(_buildTestApp(PostService(client: mockClient)));
    await tester.pumpAndSettle();

    expect(find.text('Jadwal Kuliah Semester Genap'), findsOneWidget);
    expect(find.text('Beasiswa Prestasi 2026'), findsOneWidget);
    expect(find.text('#1'), findsOneWidget);
    expect(find.text('#2'), findsOneWidget);
  });

  testWidgets('Network failure renders error state and Coba Lagi retry button', (
    tester,
  ) async {
    var shouldFail = true;
    final mockClient = MockClient((request) async {
      if (request.method == 'GET' && request.url.path == '/posts') {
        if (shouldFail) {
          return http.Response('Internal Server Error', 500);
        }
        return http.Response(
          jsonEncode([
            {
              'id': 10,
              'userId': 1,
              'title': 'Pengumuman Pemulihan Server',
              'body': 'Layanan akademik kembali normal.',
            },
          ]),
          200,
        );
      }
      return http.Response('Not Found', 404);
    });

    await tester.pumpWidget(_buildTestApp(PostService(client: mockClient)));
    await tester.pumpAndSettle();

    expect(find.text('Gagal Memuat Pengumuman'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Pengumuman Pemulihan Server'), findsOneWidget);
  });

  testWidgets(
    'Tapping a post navigates to DetailScreen and renders comments',
    (tester) async {
      final mockClient = MockClient((request) async {
        if (request.method == 'GET' && request.url.path == '/posts') {
          return http.Response(
            jsonEncode([
              {
                'id': 5,
                'userId': 3,
                'title': 'Seminar Nasional Teknologi',
                'body': 'Acara diselenggarakan di auditorium utama kampus.',
              },
            ]),
            200,
          );
        }
        if (request.method == 'GET' && request.url.path == '/posts/5/comments') {
          return http.Response(
            jsonEncode([
              {
                'id': 101,
                'postId': 5,
                'name': 'Rina Kartika',
                'email': 'rina@nusaputra.ac.id',
                'body': 'Apakah tersedia sertifikat untuk peserta?',
              },
            ]),
            200,
          );
        }
        return http.Response('Not Found', 404);
      });

      await tester.pumpWidget(_buildTestApp(PostService(client: mockClient)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Seminar Nasional Teknologi'));
      await tester.pumpAndSettle();

      expect(find.text('Detail Pengumuman'), findsOneWidget);
      expect(find.text('Post #5'), findsOneWidget);
      expect(find.text('User #3'), findsOneWidget);
      expect(find.text('Komentar'), findsOneWidget);
      expect(find.text('Rina Kartika'), findsOneWidget);
      expect(find.text('rina@nusaputra.ac.id'), findsOneWidget);
      expect(
        find.text('Apakah tersedia sertifikat untuk peserta?'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'AddPostScreen validates empty inputs, posts via POST /posts, and shows SnackBar on HomeScreen',
    (tester) async {
      final mockClient = MockClient((request) async {
        if (request.method == 'GET' && request.url.path == '/posts') {
          return http.Response(
            jsonEncode([
              {
                'id': 1,
                'userId': 1,
                'title': 'Pengumuman Lama',
                'body': 'Konten pengumuman lama yang sudah ada.',
              },
            ]),
            200,
          );
        }
        if (request.method == 'POST' && request.url.path == '/posts') {
          final payload = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'id': 101,
              'userId': payload['userId'],
              'title': payload['title'],
              'body': payload['body'],
            }),
            201,
          );
        }
        return http.Response('Not Found', 404);
      });

      await tester.pumpWidget(_buildTestApp(PostService(client: mockClient)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buat Pengumuman'));
      await tester.pumpAndSettle();

      // Submit empty form to trigger validation
      await tester.tap(find.text('Publikasikan Pengumuman'));
      await tester.pumpAndSettle();

      expect(find.text('Judul pengumuman wajib diisi.'), findsOneWidget);
      expect(find.text('Isi pengumuman wajib diisi.'), findsOneWidget);

      // Fill valid inputs and submit
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Judul Pengumuman'),
        'Libur Hari Raya',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Isi Pengumuman'),
        'Kegiatan perkuliahan diliburkan selama satu minggu penuh.',
      );

      await tester.tap(find.text('Publikasikan Pengumuman'));
      await tester.pumpAndSettle();

      expect(find.text('NusaInfo'), findsOneWidget);
      expect(find.text('Libur Hari Raya'), findsOneWidget);
      expect(find.text('Pengumuman berhasil dipublikasikan!'), findsOneWidget);
    },
  );
}
