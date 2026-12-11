import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../../core/core.dart';
import '../../core/storage.dart';

class PlaceService {
  static final remote = ValueNotifier<List<Place>>([]);
  static final requests = ValueNotifier<List<Map<String, dynamic>>>([]);
  static final inbox = ValueNotifier<List<Map<String, dynamic>>>([]);

  // NO MOCK DATA - only Firestore
  static List<Place> get all => remote.value;

  static List<Map<String, dynamic>> _readList(String k) {
    final s = Store.getJson(k);
    if (s is! List) return [];
    return s.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static void load() {
    requests.value = _readList('place_requests');
    inbox.value = _readList('inbox');

    // Pehle local cache se dikhao, taake offline me bhi cards aayein
    final cached = _readList('cached_places');
    if (cached.isNotEmpty) {
      remote.value = cached.map((e) => Place.fromMap(e['id'], e)).toList();
    }
    refreshRemote();
  }

  static void reset() {
    remote.value = [];
    requests.value = [];
    inbox.value = [];
  }

  static Future<void> refreshRemote() async {
    try {
      final snap = await FirebaseFirestore.instance.collectionGroup('places').get().timeout(const Duration(seconds: 8));
      remote.value = snap.docs.map((d) => Place.fromMap(d.id, d.data())).toList();
      // Cache kar lo agli baar offline ke liye
      Store.setJson('cached_places', snap.docs.map((d) => {'id': d.id, ...d.data()}).toList());
      _checkReady();
    } catch (_) {
      // Offline hai to kuch mat karo, cached data pehle se dikh raha hoga
    }
  }

  static void _checkReady() {
    final reqs = requests.value.map((r) => Map<String, dynamic>.from(r)).toList();
    final box = [...inbox.value];
    var changed = false;
    for (final r in reqs) {
      if (r['status'] != 'pending') continue;
      final q = (r['q'] as String).toLowerCase();
      final hit = remote.value.any((p) => p.name.toLowerCase().contains(q) || q.contains(p.name.toLowerCase()));
      if (hit) {
        r['status'] = 'ready';
        box.insert(0, {'title': 'Place details are ready', 'body': 'We found details for "${r['q']}". Search for it to see them.', 'at': DateTime.now().toIso8601String()});
        changed = true;
      }
    }
    if (changed) {
      requests.value = reqs;
      inbox.value = box;
      Store.setJson('place_requests', reqs);
      Store.setJson('inbox', box);
    }
  }

  static bool isRequested(String q) =>
      requests.value.any((r) => (r['q'] as String).toLowerCase() == q.trim().toLowerCase());

  static Future<void> request(String q) async {
    q = q.trim();
    if (q.isEmpty || isRequested(q)) return;
    final reqs = [{'q': q, 'status': 'pending', 'at': DateTime.now().toIso8601String()}, ...requests.value];
    requests.value = reqs;
    Store.setJson('place_requests', reqs);
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      FirebaseFirestore.instance
          .collection('placeRequests')
          .add({'uid': uid, 'query': q, 'status': 'pending', 'createdAt': FieldValue.serverTimestamp()})
          .then((_) {}, onError: (_) {});
    }
  }

  static void notify(String title, String body) {
    final box = [{'title': title, 'body': body, 'at': DateTime.now().toIso8601String()}, ...inbox.value];
    inbox.value = box;
    Store.setJson('inbox', box);
  }
}