// Model only. No sample data here anymore.
// Data lives in Firestore: collection `placeInfos`, doc id = place name.
// Example: placeInfos / "Hunza Valley"
class PlaceInfo {
  final String bestTime, altitude, stay;
  final List<List<String>> hotels;
  final List<List<String>> restaurants;
  final List<List<String>> spots;
  final List<List<String>> reviews;

  const PlaceInfo({
    required this.bestTime,
    required this.altitude,
    required this.stay,
    required this.hotels,
    required this.restaurants,
    required this.spots,
    required this.reviews,
  });

  static const fallback = PlaceInfo(
    bestTime: 'Check locally',
    altitude: '-',
    stay: '3 to 5 days',
    hotels: [],
    restaurants: [],
    spots: [],
    reviews: [],
  );

  // Firestore -> PlaceInfo. Handles both new Map format and old List format.
  factory PlaceInfo.fromMap(Map<String, dynamic> m) {
    List<List<String>> _toListList(dynamic v, List<String> keys) {
      if (v is! List) return [];
      return v.map<List<String>>((e) {
        if (e is Map) {
          return keys.map((k) => (e[k] ?? '').toString()).toList();
        }
        if (e is List) return e.map((x) => x.toString()).toList();
        return [];
      }).toList();
    }

    return PlaceInfo(
      bestTime: (m['bestTime'] ?? 'Check locally').toString(),
      altitude: (m['altitude'] ?? '-').toString(),
      stay: (m['stay'] ?? '3 to 5 days').toString(),
      hotels: _toListList(m['hotels'], ['name', 'area', 'rating', 'price']),
      restaurants: _toListList(m['restaurants'], ['name', 'speciality', 'rating', 'price']),
      spots: _toListList(m['spots'], ['name', 'details']),
      reviews: _toListList(m['reviews'], ['reviewer', 'rating', 'text', 'month']),
    );
  }
}