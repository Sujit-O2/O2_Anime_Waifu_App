import 'package:anime_waifu/services/anime_media/manga_service.dart';
import 'package:anime_waifu/services/manga_providers/comick_provider.dart';
import 'package:anime_waifu/services/manga_providers/hmanga_provider.dart';
import 'package:anime_waifu/services/manga_providers/manga_dex_provider.dart';
import 'package:anime_waifu/services/manga_providers/mangapill_provider.dart';
import 'package:anime_waifu/services/manga_providers/mangafire_provider.dart';
import 'package:anime_waifu/services/manga_providers/mangabuddy_provider.dart';
import 'package:anime_waifu/services/manga_providers/mangago_provider.dart';
import 'package:anime_waifu/services/manga_providers/nhentai_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('Manga and Manhwa expose their curated providers', () {
    final mangaSources = kCategorySources[MangaCategory.manga]!;
    final manhwaSources = kCategorySources[MangaCategory.manhwa]!;

    expect(mangaSources, hasLength(6));
    expect(manhwaSources, hasLength(4));
    expect(mangaSources[1], MangaSource.mangabuddy);
    expect(mangaSources[2], MangaSource.mangapill);

    expect(mangaSources.toSet(), {
      MangaSource.dex,
      MangaSource.comick,
      MangaSource.mangapill,
      MangaSource.mangafire,
      MangaSource.mangabuddy,
      MangaSource.mangago,
    });
    expect(manhwaSources.toSet(), {
      MangaSource.dex,
      MangaSource.comick,
      MangaSource.mangafire,
      MangaSource.mangabuddy,
    });
    expect(MangaService.sourceDisplayName(MangaSource.mangapill), 'MangaPill');
    expect(MangaService.sourceDisplayName(MangaSource.mangafire), 'MangaFire');
    expect(
      MangaService.sourceDisplayName(MangaSource.mangabuddy),
      'MangaBuddy',
    );
    expect(MangaService.sourceDisplayName(MangaSource.mangago), 'MangaGo');
  });

  test('Adult section restores NHentai and maintained catalog sources', () {
    expect(kCategorySources[MangaCategory.adult], [
      MangaSource.nhentai,
      MangaSource.hmanga,
      MangaSource.dex,
      MangaSource.comick,
    ]);
    expect(MangaService.sourceDisplayName(MangaSource.nhentai), 'NHentai');
    expect(MangaService.sourceDisplayName(MangaSource.hmanga), 'HManga');
    expect(kCategorySources[MangaCategory.adultManhwa], [
      MangaSource.dex,
      MangaSource.comick,
    ]);
  });

  test('All sources have valid display names', () {
    final allSources = {
      ...kCategorySources[MangaCategory.manga]!,
      ...kCategorySources[MangaCategory.manhwa]!,
    };

    for (final src in allSources) {
      final name = MangaService.sourceDisplayName(src);
      expect(name, isNotEmpty);
      expect(name.contains('Unknown'), isFalse);
    }
  });

  test('MangaPill image requests include its required origin headers', () {
    final headers = MangaService.coverImageHeaders(MangaSource.mangapill);
    expect(headers['Referer'], 'https://mangapill.com/');
    expect(headers['User-Agent'], contains('Mozilla/5.0'));
    expect(MangaService.coverImageHeaders(MangaSource.dex), isEmpty);
    expect(
      MangaService.coverImageHeadersForUrl(
        'https://cdn.readdetectiveconan.com/file/mangapill/i/123.jpeg',
      ),
      headers,
    );
    expect(
      MangaService.coverImageHeadersForUrl(
        'https://uploads.mangadex.org/covers/id/cover.jpg',
      ),
      isEmpty,
    );
  });

  test('MangaDex applies the selected category to catalog requests', () async {
    final requests = <Uri>[];
    final provider = MangaDexProvider(
      client: MockClient((request) async {
        requests.add(request.url);
        return http.Response('{"data":[]}', 200);
      }),
    );

    for (final category in MangaCategory.values) {
      await provider.searchManga('test', category: category);
      await provider.getTrending(category: category);
      await provider.getByTag(
        '391b0423-d847-456f-aff0-8b0cfc03066b',
        category: category,
      );
    }

    expect(requests, hasLength(12));
    for (var index = 0; index < requests.length; index++) {
      final categoryIndex = index ~/ 3;
      final expectedLanguage = categoryIndex == 1 || categoryIndex == 3
          ? 'ko'
          : 'ja';
      expect(requests[index].queryParametersAll['originalLanguage[]'], [
        expectedLanguage,
      ]);
      expect(
        requests[index].queryParametersAll['contentRating[]'],
        categoryIndex >= 2
            ? ['erotica', 'pornographic']
            : ['safe', 'suggestive'],
      );
    }
  });

  test('ComicK applies the selected category to catalog requests', () async {
    final requests = <Uri>[];
    final provider = ComickProvider(
      client: MockClient((request) async {
        requests.add(request.url);
        return http.Response('[]', 200);
      }),
    );

    for (final category in MangaCategory.values) {
      await provider.searchManga('test', category: category);
      await provider.getTrending(category: category);
      await provider.getByTag('1', category: category);
    }

    expect(requests, hasLength(12));
    for (var index = 0; index < requests.length; index++) {
      final categoryIndex = index ~/ 3;
      expect(
        requests[index].queryParameters['country'],
        categoryIndex == 1 || categoryIndex == 3 ? 'kr' : 'jp',
      );
      expect(
        requests[index].queryParameters['genres'],
        categoryIndex >= 2 && index % 3 != 2
            ? '47'
            : index % 3 == 2
            ? '1'
            : null,
      );
    }
  });

  test('search providers honor the next-page offset', () async {
    final dexRequests = <Uri>[];
    final dex = MangaDexProvider(
      client: MockClient((request) async {
        dexRequests.add(request.url);
        return http.Response('{"data":[]}', 200);
      }),
    );
    await dex.searchManga('test', limit: 24, offset: 24);
    expect(dexRequests.single.queryParameters['offset'], '24');

    final comickRequests = <Uri>[];
    final comick = ComickProvider(
      client: MockClient((request) async {
        comickRequests.add(request.url);
        return http.Response('[]', 200);
      }),
    );
    await comick.searchManga('test', limit: 24, offset: 24);
    expect(comickRequests.single.queryParameters['page'], '2');

    final nhentaiRequests = <Uri>[];
    final nhentai = NhentaiProvider(
      client: MockClient((request) async {
        nhentaiRequests.add(request.url);
        return http.Response('{"result":[]}', 200);
      }),
    );
    await nhentai.searchManga('test', limit: 24, offset: 24);
    expect(nhentaiRequests.single.queryParameters['page'], '2');

    final hmangaRequests = <Uri>[];
    final hmanga = HmangaProvider(
      client: MockClient((request) async {
        hmangaRequests.add(request.url);
        return http.Response('{"results":[]}', 200);
      }),
    );
    await hmanga.searchManga('test', limit: 24, offset: 24);
    expect(hmangaRequests.single.queryParameters['p'], '2');

    final mangaPillRequests = <Uri>[];
    final mangaPill = MangaPillProvider(
      client: MockClient((request) async {
        mangaPillRequests.add(request.url);
        return http.Response('<html></html>', 200);
      }),
    );
    await mangaPill.searchManga('test', limit: 24, offset: 24);
    expect(mangaPillRequests.single.queryParameters['page'], '2');
  });

  test('MangaPill parses catalog entries and chapter reader pages', () async {
    final requests = <Uri>[];
    final provider = MangaPillProvider(
      client: MockClient((request) async {
        requests.add(request.url);
        if (request.url.path == '/search') {
          return http.Response(
            '<a href="/manga/3069/naruto"><img '
            'data-src="https://cdn.example/naruto.jpg" alt="Naruto"></a>'
            '<a href="/manga/3069/naruto"><div>Naruto</div></a>',
            200,
          );
        }
        if (request.url.path == '/manga/3069/naruto') {
          return http.Response(
            '<a href="/chapters/3069-10700000/naruto-chapter-700" '
            'title="Chapter 700">Chapter 700</a>',
            200,
          );
        }
        return http.Response(
          '<img class="js-page" data-src="https://cdn.example/page-1.jpg">'
          '<img class="js-page" data-src="javascript:alert(1)">',
          200,
        );
      }),
    );

    final results = await provider.searchManga(
      'Naruto',
      category: MangaCategory.manga,
    );
    final chapters = await provider.getChapters(results.single.id);
    final pages = await provider.getChapterPages(chapters.single.id);

    expect(results, hasLength(1));
    expect(results.single.title, 'Naruto');
    expect(results.single.coverUrl, 'https://cdn.example/naruto.jpg');
    expect(chapters.single.chapter, '700');
    expect(pages!.pageUrls, ['https://cdn.example/page-1.jpg']);
    expect(requests.first.queryParameters, {
      'q': 'Naruto',
      'page': '1',
      'type': 'manga',
    });
  });

  test(
    'MangaFire sends explicit category filters and parses chapter pages',
    () async {
      final requests = <Uri>[];
      final provider = MangaFireProvider(
        client: MockClient((request) async {
          requests.add(request.url);
          if (request.url.path.endsWith('/titles')) {
            return http.Response(
              '{"items":[{"id":"solo-leveling","title":"Solo Leveling",'
              '"type":"manhwa","poster":{"medium":"https://cdn.example/cover.jpg"},'
              '"genres":[{"name":"Action"}]}]}',
              200,
            );
          }
          if (request.url.path.endsWith('/chapters')) {
            return http.Response(
              '{"items":[{"id":"ch-1","chapter":"1","title":"Start"}]}',
              200,
            );
          }
          return http.Response(
            '{"data":{"pages":[{"url":"https://cdn.example/page-1.jpg"}]}}',
            200,
          );
        }),
      );

      final items = await provider.searchManga(
        'solo leveling',
        category: MangaCategory.manhwa,
      );
      final chapters = await provider.getChapters(items.single.id);
      final pages = await provider.getChapterPages(chapters.single.id);

      expect(items.single.title, 'Solo Leveling');
      expect(items.single.coverUrl, 'https://cdn.example/cover.jpg');
      expect(requests.first.queryParametersAll['types[]'], ['manhwa']);
      expect(chapters.single.chapter, '1');
      expect(pages!.pageUrls, ['https://cdn.example/page-1.jpg']);
    },
  );

  test(
    'MangaBuddy strictly filters catalog cards by their source type',
    () async {
      final requests = <Uri>[];
      final provider = MangaBuddyProvider(
        client: MockClient((request) async {
          requests.add(request.url);
          return http.Response(
            '<div><a href="/series/test-one.ABC123">'
            '<img alt="Cover of Manga Entry" '
            'src="https://cdn.example/manga.jpg"></a>'
            '<span>manga</span></div>'
            '<div><a href="/series/test-two.DEF456">'
            '<img alt="Cover of Manhwa Entry" '
            'src="https://cdn.example/manhwa.jpg"></a>'
            '<span>manhwa</span></div>',
            200,
          );
        }),
      );

      final manga = await provider.getTrending(category: MangaCategory.manga);
      final manhwa = await provider.searchManga(
        'test',
        category: MangaCategory.manhwa,
        offset: 24,
      );

      expect(manga.map((item) => item.title), ['Manga Entry']);
      expect(manhwa.map((item) => item.title), ['Manhwa Entry']);
      expect(requests.first.queryParameters['type'], 'manga');
      expect(requests.last.queryParameters['type'], 'manhwa');
      expect(requests.last.queryParameters['page'], '2');
    },
  );

  test('MangaGo limits its catalog to the Manga category', () async {
    final requests = <Uri>[];
    final provider = MangaGoProvider(
      client: MockClient((request) async {
        requests.add(request.url);
        return http.Response(
          '<ul id="search_list"><li><a '
          'href="/read-manga/test_manga/" title="Test Manga">'
          '<img src="https://cdn.example/manga.jpg" '
          'alt="Test Manga"></a></li></ul>',
          200,
        );
      }),
    );

    final items = await provider.getTrending(category: MangaCategory.manga);
    final manhwa = await provider.getTrending(category: MangaCategory.manhwa);

    expect(items.single.title, 'Test Manga');
    expect(items.single.id, '/read-manga/test_manga/');
    expect(manhwa, isEmpty);
    expect(requests, hasLength(1));
    expect(requests.single.path, '/list/latest/all/1/');
  });

  test(
    'MangaGo falls back to its web reader for protected page URLs',
    () async {
      final provider = MangaGoProvider(
        client: MockClient(
          (_) async => http.Response('<div id="pic_container"></div>', 200),
        ),
      );

      final pages = await provider.getChapterPages(
        '/read-manga/test_manga/uu/nml_chapter-1/pg-1/',
      );

      expect(pages!.pageUrls, isEmpty);
      expect(
        pages.readerUrl,
        'https://www.mangago.me/read-manga/test_manga/uu/nml_chapter-1/pg-1/',
      );
    },
  );

  test(
    'NHentai searches, paginates and skips malformed catalog rows',
    () async {
      final requests = <Uri>[];
      final provider = NhentaiProvider(
        client: MockClient((request) async {
          requests.add(request.url);
          return http.Response(
            '{"result":[null,{},'
            '{"id":123,"media_id":"media-1","num_pages":12,'
            '"title":{"english":"Test Gallery"},'
            '"images":{"thumbnail":{"t":"j"}},'
            '"tags":[{"name":"romance"},null]}]}',
            200,
          );
        }),
      );

      final search = await provider.searchManga('test gallery', limit: 10);
      final page = await provider.getByTag(
        'tag:romance',
        limit: 10,
        offset: 20,
        category: MangaCategory.adult,
      );

      expect(search, hasLength(1));
      expect(search.single.id, '123');
      expect(search.single.title, 'Test Gallery');
      expect(search.single.contentRating, 'pornographic');
      expect(search.single.coverUrl, contains('/media-1/thumb.jpg'));
      expect(search.single.tags, ['romance']);
      expect(page, hasLength(1));
      expect(requests.first.queryParameters['query'], 'test gallery');
      expect(requests.last.queryParameters['query'], 'tag:romance');
      expect(requests.last.queryParameters['page'], '3');
    },
  );

  test('NHentai gallery metadata resolves the reader image URLs', () async {
    final requests = <Uri>[];
    final provider = NhentaiProvider(
      client: MockClient((request) async {
        requests.add(request.url);
        return http.Response(
          '{"media_id":"media-2","images":{"pages":'
          '[{"t":"j"},{"t":"p"}]}}',
          200,
        );
      }),
    );

    final chapters = await provider.getChapters('123');
    final pages = await provider.getChapterPages(chapters.single.id);

    expect(chapters.single.title, 'Full Gallery');
    expect(pages!.pageUrls, [
      'https://i.nhentai.net/galleries/media-2/1.jpg',
      'https://i.nhentai.net/galleries/media-2/2.png',
    ]);
    expect(requests.single.path, '/api/gallery/123');
  });

  test('HManga searches and opens its single-gallery reader chapter', () async {
    final requests = <Uri>[];
    final provider = HmangaProvider(
      client: MockClient((request) async {
        requests.add(request.url);
        if (request.url.path.endsWith('/search')) {
          return http.Response(
            '{"results":[null,{"id":"1758734",'
            '"titles":{"english":"A &amp; B"},'
            '"cover":"https://covers.example/cover.jpg",'
            '"language":"en"}]}',
            200,
          );
        }
        return http.Response(
          '{"id":"1758734","baseurl":"https://cdn.example/gallery/",'
          '"page":["webp","jpg"]}',
          200,
        );
      }),
    );

    final results = await provider.searchManga('A & B');
    final chapters = await provider.getChapters(results.single.id);
    final pages = await provider.getChapterPages(chapters.single.id);

    expect(results.single.title, 'A & B');
    expect(results.single.contentRating, 'pornographic');
    expect(results.single.coverUrl, 'https://covers.example/cover.jpg');
    expect(chapters.single.pageCount, 2);
    expect(pages!.pageUrls, [
      'https://cdn.example/gallery/1.webp',
      'https://cdn.example/gallery/2.jpg',
    ]);
    expect(requests.first.path, '/api/search');
    expect(requests.first.queryParameters['q'], 'A & B');
    expect(requests.last.path, '/api/getdoujin');
    expect(requests.last.queryParameters['id'], '1758734');
  });

  test('MangaDex keeps valid manga when a response row is malformed', () async {
    final provider = MangaDexProvider(
      client: MockClient((_) async {
        return http.Response(
          '{"data":[null,{"id":"broken","attributes":"bad"},'
          '{"id":"valid","attributes":{"title":{"en":"Readable"}}}]}',
          200,
        );
      }),
    );

    final items = await provider.searchManga('readable');

    expect(items, hasLength(1));
    expect(items.single.id, 'valid');
    expect(items.single.title, 'Readable');
  });

  test(
    'ComicK skips malformed catalog rows and tolerates optional field types',
    () async {
      final provider = ComickProvider(
        client: MockClient((_) async {
          return http.Response(
            '[false,{},'
            '{"hid":"valid","title":"Readable","year":"unknown",'
            '"genres":[{"name":"Adventure"},null]},'
            '{"hid":"missing-title"}]',
            200,
          );
        }),
      );

      final items = await provider.searchManga('readable');

      expect(items, hasLength(1));
      expect(items.single.id, 'valid');
      expect(items.single.title, 'Readable');
      expect(items.single.year, isNull);
      expect(items.single.tags, ['Adventure']);
    },
  );
}
