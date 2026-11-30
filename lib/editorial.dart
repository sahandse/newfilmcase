import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth.dart';

abstract final class CinemaSection {
  static const names = {'boxoffice':'باکس‌آفیس','calendar':'تقویم انتشار','news':'اخبار سینما'};
  static const sources = {
    'boxoffice':'https://www.imdb.com/chart/boxoffice/',
    'calendar':'https://www.imdb.com/calendar',
    'news':'https://www.imdb.com/news/movie',
  };
}
class CinemaEntry {
  final String id,kind,title,summary,source,image,date,region,status;
  final int? rank,gross,previous;
  final int revision;
  const CinemaEntry({required this.id,required this.kind,required this.title,this.summary = '',required this.source,
    this.image = '',this.date = '',this.region = '',this.status = 'draft',this.rank,this.gross,this.previous,this.revision = 0});
  factory CinemaEntry.fromJson(Map<String,dynamic> j) => CinemaEntry(id: '${j['id']}',kind: '${j['kind']}',title: '${j['title']}',
    summary: '${j['summary'] ?? ''}',source: '${j['source_url'] ?? ''}',image: '${j['image_url'] ?? ''}',date: '${j['event_date'] ?? ''}',
    region: '${j['region'] ?? ''}',status: '${j['status'] ?? 'draft'}',rank: int.tryParse('${j['rank_no']}'),gross: int.tryParse('${j['gross_usd']}'),
    previous: int.tryParse('${j['previous_rank']}'),revision: int.tryParse('${j['revision']}') ?? 0);
  Map<String,dynamic> toJson() => {'id':id,'kind':kind,'title':title,'summary':summary,'source_url':source,'image_url':image,
    'event_date':date,'region':region,'status':status,'rank_no':rank,'gross_usd':gross,'previous_rank':previous,'revision':revision};
}
class EditorialStore extends ChangeNotifier {
  final AuthClient auth;
  EditorialStore(this.auth);
  List<CinemaEntry> entries = [];
  final Set<String> loaded = {};
  bool get localPreview => !auth.configured;
  Future<List<CinemaEntry>> fetch(String kind,{bool admin = false}) async {
    if(localPreview) {
      final prefs = await SharedPreferences.getInstance();
      final data = jsonDecode(prefs.getString('cinema-local-preview') ?? '[]') as List;
      entries = data.map((j) => CinemaEntry.fromJson(j as Map<String,dynamic>)).toList();
    } else {
      final response = await auth.call(admin ? 'admin/editorial/list' : 'editorial/list',{'kind':kind});
      final values = (response['items'] as List).map((j) => CinemaEntry.fromJson(j as Map<String,dynamic>)).toList();
      entries = [...entries.where((e) => e.kind != kind),...values];
    }
    loaded.add(kind);
    notifyListeners();
    return entries.where((e) => e.kind == kind && (admin || e.status == 'published')).toList();
  }
  Future<void> save(CinemaEntry entry) async {
    if(localPreview) {
      final id = entry.id.isEmpty ? DateTime.now().microsecondsSinceEpoch.toString() : entry.id;
      final copy = CinemaEntry.fromJson({...entry.toJson(),'id':id,'revision':entry.revision+1});
      entries = [...entries.where((e) => e.id != id),copy];
      await persist();
    } else {await auth.call('admin/editorial/save',entry.toJson());}
    await fetch(entry.kind,admin: true);
  }
  Future<void> delete(CinemaEntry entry) async {
    if(localPreview) {entries.removeWhere((e) => e.id == entry.id);await persist();}
    else {await auth.call('admin/editorial/delete',{'id':entry.id,'revision':entry.revision});}
    await fetch(entry.kind,admin: true);
  }
  Future<void> persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('cinema-local-preview',jsonEncode(entries.map((e) => e.toJson()).toList()));
  }
}
