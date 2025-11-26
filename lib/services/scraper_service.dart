import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as parser;
import '../models/tab_model.dart';

class ScraperService {
  static const String _baseUrl = 'https://www.ultimate-guitar.com';
  static const Map<String, String> _headers = {
    'User-Agent': 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
  };

  Future<List<TabModel>> searchTabs(String query, {int page = 1}) async {
    final url = Uri.parse('$_baseUrl/search.php?title=${Uri.encodeComponent(query)}&page=${page}&type=300');
    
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

  Future<String?> fetchTabContent(String tabUrl) async {
    try {
      final response = await http.get(Uri.parse(tabUrl), headers: _headers);
      
      if (response.statusCode == 200) {
        final document = parser.parse(response.body);
        final storeDiv = document.querySelector('div.js-store');
        
        if (storeDiv != null) {
          final dataContent = storeDiv.attributes['data-content'];
          if (dataContent != null) {
            final json = jsonDecode(dataContent);
            final tabData = json['store']['page']['data']['tab_view']['wiki_tab']['content'];
            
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

  Future<List<TabModel>> getTrendingTabs({
    int limit = 10, 
    String period = 'daily',  // 'daily' or 'all-time'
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
              } else if (data['other'] != null && data['other']['tabs'] != null) {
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
