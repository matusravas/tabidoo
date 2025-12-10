import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as parser;
import 'package:html/dom.dart';
import '../models/tab_model.dart';

class ScraperService {
  static const String _baseUrl = 'https://www.ultimate-guitar.com';
  static const Map<String, String> _headers = {
    'User-Agent':
        'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
  };

  static const String _supermusicUrl = 'http://supermusic.cz';
  static const String _pisnickyAkordyUrl = 'https://pisnicky-akordy.cz';
  static const String _pisnickyAkordySearchUrl =
      'https://pisnicky-akordy.cz/meilisearch/indexes/pa_hlavni_index/search';

  /// Parses a tab URL and returns a TabModel with content
  Future<TabModel?> parseTabFromUrl(String url) async {
    url = url.trim();

    // Detect source and parse accordingly
    if (url.contains('ultimate-guitar.com')) {
      return await _parseUltimateGuitarUrl(url);
    } else if (url.contains('supermusic.cz')) {
      return await _parseSupermusicUrl(url);
    } else if (url.contains('pisnicky-akordy.cz')) {
      return await _parsePisnickyAkordyUrl(url);
    }

    return null; // Unknown source
  }

  /// Parse Ultimate Guitar URL
  Future<TabModel?> _parseUltimateGuitarUrl(String url) async {
    try {
      // Fetch the page to extract metadata
      final response = await http.get(Uri.parse(url), headers: _headers);

      if (response.statusCode == 200) {
        final document = parser.parse(response.body);
        final storeDiv = document.querySelector('div.js-store');

        if (storeDiv != null) {
          final dataContent = storeDiv.attributes['data-content'];
          if (dataContent != null) {
            final json = jsonDecode(dataContent);
            final tabData = json['store']['page']['data']['tab'];

            if (tabData != null) {
              final tabModel = TabModel(
                id: tabData['id'].toString(),
                title: tabData['song_name'] ?? 'Unknown',
                artist: tabData['artist_name'] ?? 'Unknown',
                url: url,
                type: tabData['type'] ?? 'Tab',
                rating: (tabData['rating'] as num?)?.toDouble() ?? 0.0,
                votes: (tabData['votes'] as num?)?.toInt() ?? 0,
              );

              // Fetch content
              final content = await fetchTabContent(url);
              return tabModel.copyWith(content: content);
            }
          }
        }
      }
    } catch (e) {
      print('Error parsing Ultimate Guitar URL: $e');
    }
    return null;
  }

  /// Parse Supermusic URL
  Future<TabModel?> _parseSupermusicUrl(String url) async {
    try {
      final response = await http.get(Uri.parse(url), headers: _headers);

      if (response.statusCode == 200) {
        final document = parser.parse(response.body);

        // Extract title and artist from page
        // Structure: div.artist-header-content > h1.artist-name (artist)
        //            div.song-name-mobile (song title)
        String title = 'Unknown';
        String artist = 'Unknown';

        // Get artist name
        final artistElement =
            document.querySelector('div.artist-header-content h1.artist-name');
        if (artistElement != null) {
          artist = artistElement.text.trim();
        }

        // Get song title
        final titleElement = document.querySelector('div.song-name-mobile');
        if (titleElement != null) {
          title = titleElement.text.trim();
        }

        final tabModel = TabModel(
          id: url.hashCode.toString(),
          title: title,
          artist: artist,
          url: url,
          type: 'Chords',
          rating: 0.0,
          votes: 0,
          source: 'supermusic',
        );

        // Fetch content
        final content = await fetchSupermusicContent(url);
        return tabModel.copyWith(content: content);
      }
    } catch (e) {
      print('Error parsing Supermusic URL: $e');
    }
    return null;
  }

  /// Parse Pisnicky-Akordy URL
  Future<TabModel?> _parsePisnickyAkordyUrl(String url) async {
    try {
      final response = await http.get(Uri.parse(url), headers: _headers);

      if (response.statusCode == 200) {
        final document = parser.parse(response.body);

        // Extract metadata
        final titleElement = document.querySelector('h1');
        String title = titleElement?.text.trim() ?? 'Unknown';

        // Try to find artist in breadcrumb or subtitle
        final artistElement = document.querySelector('.breadcrumb a, h2');
        String artist = artistElement?.text.trim() ?? 'Unknown';

        final tabModel = TabModel(
          id: url.hashCode.toString(),
          title: title,
          artist: artist,
          url: url,
          type: 'Chords',
          rating: 0.0,
          votes: 0,
          source: 'pisnicky',
        );

        // Fetch content
        final content = await fetchPisnickyAkordyContent(url);
        return tabModel.copyWith(content: content);
      }
    } catch (e) {
      print('Error parsing Pisnicky-Akordy URL: $e');
    }
    return null;
  }

  Future<List<TabModel>> searchTabs(String query, {int page = 1}) async {
    final url = Uri.parse(
        '$_baseUrl/search.php?title=${Uri.encodeComponent(query)}&page=${page}&type=300');

    try {
      final response = await http.get(url, headers: _headers);

      if (response.statusCode == 200) {
        final document = parser.parse(response.body);
        final storeDiv = document.querySelector('div.js-store');

        if (storeDiv != null) {
          final dataContent = storeDiv.attributes['data-content'];
          if (dataContent != null) {
            final json = jsonDecode(dataContent);
            final results = json['store']['page']['data']['results'] as List;

            final tabs = results
                .where((t) => t['type'] == 'Chords' || t['type'] == 'Tab')
                .map((t) => TabModel(
                      id: t['id'].toString(),
                      title: t['song_name'],
                      artist: t['artist_name'],
                      url: t['tab_url'],
                      type: t['type'],
                      rating: (t['rating'] as num).toDouble(),
                      votes: (t['votes'] as num).toInt(),
                    ))
                .toList();

            // Sort by relevance: prioritize votes and rating
            tabs.sort((a, b) {
              // Calculate relevance score (votes weighted 70%, rating weighted 30%)
              final scoreA = (a.votes * 0.7) + (a.rating * 100 * 0.3);
              final scoreB = (b.votes * 0.7) + (b.rating * 100 * 0.3);
              return scoreB.compareTo(scoreA); // Descending order
            });

            return tabs;
          }
        }
      }
    } catch (e) {
      print('Error searching tabs: $e');
    }
    return [];
  }

  Future<List<TabModel>> searchSupermusicTabs(String query,
      {int page = 1}) async {
    // Supermusic search URL - replace spaces with +
    final searchQuery = query.replaceAll(' ', '+');
    final url = Uri.parse('$_supermusicUrl/najdi.php?hladane=$searchQuery');

    try {
      final response = await http.get(url, headers: _headers);

      if (response.statusCode == 200) {
        final document = parser.parse(response.body);
        final tabs = <TabModel>[];

        // Find the results list container
        final resultsList = document.querySelector('div.results-list');
        if (resultsList == null) {
          print('Results list not found');
          return tabs;
        }

        // Each result is a direct child div of results-list
        final results = resultsList.children.where((e) => e.localName == 'div');

        for (final result in results) {
          // Only process results that are songs (have badge-song)
          final resultTitle = result.querySelector('h3.result-title');
          if (resultTitle == null) continue;

          final songBadge = resultTitle.querySelector('span.badge.badge-song');
          if (songBadge == null) continue; // Skip non-song results

          // Find the song link (in h3 > a)
          final songLink = result.querySelector('h3 a[href*="piesen.php"]');
          if (songLink == null) continue;

          final href = songLink.attributes['href'];
          if (href == null) continue;

          // Extract ID from href
          final idMatch = RegExp(r'id=(\d+)').firstMatch(href);
          if (idMatch == null) continue;

          final songId = idMatch.group(1)!;
          final id = 'sm_$songId';
          final title = songLink.text.trim();

          if (title.isEmpty) continue;

          // Find artist link in the same result div
          final artistLink = result.querySelector('a[href*="skupina.php"]');
          final artist = artistLink?.text.trim() ?? 'Unknown';

          final fullUrl =
              href.startsWith('http') ? href : '$_supermusicUrl/$href';

          // Avoid duplicates
          if (!tabs.any((t) => t.id == id)) {
            tabs.add(TabModel(
              id: id,
              title: title,
              artist: artist,
              url: fullUrl,
              type: 'Chords',
              rating: 0.0,
              votes: 0,
              source: 'supermusic',
            ));
          }
        }

        print('Found ${tabs.length} supermusic tabs');
        return tabs;
      }
    } catch (e) {
      print('Error searching supermusic tabs: $e');
    }
    return [];
  }

  Future<List<TabModel>> searchPisnickyAkordyTabs(String query,
      {int page = 1}) async {
    try {
      final body = jsonEncode({
        'q': query,
        'facets': ['type'],
        'limit': 20,
        'offset': (page - 1) * 20,
      });

      final response = await http.post(
        Uri.parse(_pisnickyAkordySearchUrl),
        headers: {
          ..._headers,
          'Content-Type': 'application/json',
        },
        body: body,
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final hits = json['hits'] as List;
        final tabs = <TabModel>[];

        for (final hit in hits) {
          // Only process Song type results (skip Albums, Artists, etc.)
          final type = hit['type'] as List?;
          if (type == null || !type.contains('Song')) continue;

          // Skip diskografie/* urls as requested
          final slug = hit['slug'] as String?;
          if (slug == null || slug.startsWith('diskografie/')) continue;

          final id = 'pa_${hit['id']}';
          final name = hit['name'] as String;
          final interpreter = hit['interpreter'] as Map<String, dynamic>?;
          final artist = interpreter?['name'] as String? ?? 'Unknown';

          // Build URL from slug
          final url = '$_pisnickyAkordyUrl/$slug';

          tabs.add(TabModel(
            id: id,
            title: name,
            artist: artist,
            url: url,
            type: 'Chords',
            rating: 0.0,
            votes: 0,
            source: 'pisnicky-akordy',
          ));
        }

        print('Found ${tabs.length} pisnicky-akordy tabs');
        return tabs;
      }
    } catch (e) {
      print('Error searching pisnicky-akordy tabs: $e');
    }
    return [];
  }

  Future<String?> fetchTabContent(String tabUrl) async {
    // Route to appropriate fetcher based on URL
    if (tabUrl.contains('supermusic.cz')) {
      return fetchSupermusicContent(tabUrl);
    } else if (tabUrl.contains('pisnicky-akordy.cz')) {
      return fetchPisnickyAkordyContent(tabUrl);
    }

    // Default: Ultimate Guitar
    try {
      final response = await http.get(Uri.parse(tabUrl), headers: _headers);

      if (response.statusCode == 200) {
        final document = parser.parse(response.body);
        final storeDiv = document.querySelector('div.js-store');

        if (storeDiv != null) {
          final dataContent = storeDiv.attributes['data-content'];
          if (dataContent != null) {
            final json = jsonDecode(dataContent);
            final tabData = json['store']['page']['data']['tab_view']
                ['wiki_tab']['content'];

            if (tabData != null) {
              return tabData
                  .replaceAll('[ch]', '')
                  .replaceAll('[/ch]', '')
                  .replaceAll('[tab]', '')
                  .replaceAll('[/tab]', '');
            }
          }
        }
      }
    } catch (e) {
      print('Error fetching content: $e');
    }
    return null;
  }

  Future<String?> fetchSupermusicContent(String tabUrl) async {
    try {
      // Force HTTP to avoid TLS issues
      final url = Uri.parse(tabUrl.replaceFirst('https://', 'http://'));
      final response = await http.get(url, headers: _headers);

      if (response.statusCode == 200) {
        final document = parser.parse(response.body);

        // Extract chords from chord scheme section if available
        String chordSchemeStr = '';
        final chordSchemesDiv =
            document.querySelector('div.chord-schemes-horizontal');
        if (chordSchemesDiv != null) {
          final chordLinks = chordSchemesDiv.querySelectorAll('a.chord');
          if (chordLinks.isNotEmpty) {
            final chords = chordLinks
                .map((link) => link.text.trim())
                .where((c) => c.isNotEmpty)
                .toList();
            if (chords.isNotEmpty) {
              // Prepend chords as a line at the beginning
              chordSchemeStr = '${chords.join(' ')}\n\n';
            }
          }
        }

        // Try to find the new div.chord-text structure first
        final chordTextDiv = document.querySelector('div.chord-text');
        if (chordTextDiv != null) {
          // Build formatted string with chords in brackets
          final buffer = StringBuffer();

          // Add chord scheme if found
          if (chordSchemeStr.isNotEmpty) {
            buffer.write(chordSchemeStr);
          }

          void processNode(node) {
            if (node.nodeType == 3) {
              // Text node
              buffer.write(node.text);
            } else if (node is Element) {
              if (node.localName == 'sup') {
                // Extract chord from the <a> tag inside <sup>
                final chordLink = node.querySelector('a.chord');
                if (chordLink != null) {
                  buffer.write('[${chordLink.text.trim()}]');
                }
              } else {
                // Process children for other elements
                for (var child in node.nodes) {
                  processNode(child);
                }
              }
            }
          }

          for (var child in chordTextDiv.nodes) {
            processNode(child);
          }

          return buffer.toString().trim();
        }

        // Fallback to old pre element structure
        var preElement = document.querySelector('pre.piesen_text');
        preElement ??= document.querySelector('pre.chord');
        preElement ??= document.querySelector('pre');

        if (preElement != null) {
          // Get the text content
          String content = preElement.text;

          // Clean up the content - Supermusic uses special formatting
          content = content.trim();

          // Prepend chord scheme if found
          if (chordSchemeStr.isNotEmpty) {
            content = chordSchemeStr + content;
          }

          return content;
        }
      }
    } catch (e) {
      print('Error fetching supermusic content: $e');
    }
    return null;
  }

  Future<String?> fetchPisnickyAkordyContent(String tabUrl) async {
    try {
      final response = await http.get(Uri.parse(tabUrl), headers: _headers);

      if (response.statusCode == 200) {
        final document = parser.parse(response.body);

        // Find the songtext div
        final songTextDiv = document.querySelector('div#songtext');
        if (songTextDiv == null) return null;

        // Get the pre element inside
        final preElement = songTextDiv.querySelector('pre');
        if (preElement == null) return null;

        // Build formatted string with chords in brackets
        final buffer = StringBuffer();

        void processNode(node) {
          if (node.nodeType == 3) {
            // Text node
            buffer.write(node.text);
          } else if (node is Element) {
            if (node.localName == 'span' && node.classes.contains('akord')) {
              // Extract chord from the <a> tag inside <span class="akord">
              final chordLink = node.querySelector('a');
              if (chordLink != null) {
                buffer.write('[${chordLink.text.trim()}]');
              }
            } else {
              // Process children for other elements (like <el class="aline">)
              for (var child in node.nodes) {
                processNode(child);
              }
            }
          }
        }

        for (var child in preElement.nodes) {
          processNode(child);
        }

        return buffer.toString().trim();
      }
    } catch (e) {
      print('Error fetching pisnicky-akordy content: $e');
    }
    return null;
  }

  Future<List<TabModel>> getTrendingTabs(
      {int limit = 10,
      String period = 'daily', // 'daily' or 'all-time'
      String orderBy = 'hits' // 'hits' or 'rating'
      }) async {
    // Ultimate Guitar Top 100 endpoint
    // For all-time hits total: order=hitstotal_desc&type=all
    // For daily/rating: different structure

    String urlString = '$_baseUrl/top/tabs';

    // Build query parameters based on period and order
    final params = <String>[];

    if (period == 'all-time') {
      if (orderBy == 'hits') {
        // All-time total hits
        params.add('order=hitstotal_desc');
        params.add('type=all');
      } else {
        // All-time by rating
        params.add('period=all-time');
        params.add('orderby=rating');
      }
    } else {
      // Daily
      if (orderBy == 'rating') {
        params.add('orderby=rating');
      }
      // Daily hits is the default
    }

    if (params.isNotEmpty) {
      urlString += '?' + params.join('&');
    }

    final url = Uri.parse(urlString);
    print('Fetching top tabs from: $urlString');

    try {
      final response = await http.get(url, headers: _headers);

      if (response.statusCode == 200) {
        final document = parser.parse(response.body);
        final storeDiv = document.querySelector('div.js-store');

        if (storeDiv != null) {
          final dataContent = storeDiv.attributes['data-content'];
          if (dataContent != null) {
            final json = jsonDecode(dataContent);

            try {
              // Navigate to the top tabs data
              final data = json['store']['page']['data'];

              // Try multiple possible data locations
              List<dynamic>? tabsList;

              if (data['tabs'] != null) {
                tabsList = data['tabs'] as List;
              } else if (data['other'] != null &&
                  data['other']['tabs'] != null) {
                tabsList = data['other']['tabs'] as List;
              } else if (data['data'] != null && data['data']['tabs'] != null) {
                tabsList = data['data']['tabs'] as List;
              }

              if (tabsList != null) {
                final tabs = _parseTabsList(tabsList);
                print('Found ${tabs.length} top tabs');
                return tabs.take(limit).toList();
              }
            } catch (e) {
              print('Error parsing top tabs: $e');
            }
          }
        }
      }
    } catch (e) {
      print('Error fetching top tabs: $e');
    }

    return [];
  }

  List<TabModel> _parseTabsList(List tabsList) {
    return tabsList
        .where((t) => t['type'] == 'Chords' || t['type'] == 'Tab')
        .map((t) => TabModel(
              id: t['id'].toString(),
              title: t['song_name'] ?? t['title'] ?? 'Unknown',
              artist: t['artist_name'] ?? t['artist'] ?? 'Unknown',
              url: t['tab_url'] ?? t['url'] ?? '',
              type: t['type'] ?? 'Tab',
              rating: (t['rating'] as num?)?.toDouble() ?? 0.0,
              votes: (t['votes'] as num?)?.toInt() ?? 0,
            ))
        .toList();
  }
}
