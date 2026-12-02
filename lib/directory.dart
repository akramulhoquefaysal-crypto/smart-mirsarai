import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DirectoryData {
  static final Future<List<Map<String,dynamic>>> seed = _load();
  static Future<List<Map<String,dynamic>>> _load() async {
    final raw=jsonDecode(await rootBundle.loadString('data/mirsarai-seed.json')) as List;
    return raw.map((row)=>Map<String,dynamic>.from(row as Map)).toList();
  }
  static bool visible(Map<String,dynamic> row) {
    if(row['published']!=true)return false;
    final raw=row['expiresAt'];
    if(raw==null)return row['category']!='Jobs';
    final date=raw is Timestamp?raw.toDate():DateTime.tryParse(raw.toString());
    return date!=null && date.isAfter(DateTime.now());
  }
  // The bundled guide is informational and only fills gaps before the live
  // tourism migration is confirmed. A confirmed live empty list is authoritative.
  static List<Map<String,dynamic>> tourismDisplay(List<Map<String,dynamic>> bundled,List<Map<String,dynamic>>? live,{required bool migrated}){
    if(migrated&&live!=null)return live;
    if(migrated)return bundled;
    return <String,Map<String,dynamic>>{for(final row in bundled)row['id'].toString():row,for(final row in live??<Map<String,dynamic>>[])row['id'].toString():row}.values.toList();
  }
  static List<Map<String,dynamic>> local(List<Map<String,dynamic>> rows,String category)=>rows.where((r)=>r['category']==category && visible(r)).toList();
}
