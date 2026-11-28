/// Everything the app TRACKS about a place: hotels, restaurants, famous spots and tourist reviews.
/// Information only. Nothing here can be bought or paid for in the app.
///
/// SAMPLE DATA: replace with your real data, or later read it from Firestore
/// (e.g. destinations/{name}/hotels). Places without an entry use [PlaceInfo.fallback].
class PlaceInfo {
  final String bestTime, altitude, stay;
  final List<List<String>> hotels; // name, area, rating, approx price per night (info only)
  final List<List<String>> restaurants; // name, speciality, rating, approx price (info only)
  final List<List<String>> spots; // name, details
  final List<List<String>> reviews; // reviewer, rating, text, month
  const PlaceInfo({
    required this.bestTime,
    required this.altitude,
    required this.stay,
    required this.hotels,
    required this.restaurants,
    required this.spots,
    required this.reviews,
  });

  static PlaceInfo of(String placeName) => _data[placeName] ?? fallback;

  static const fallback = PlaceInfo(
    bestTime: 'Check locally',
    altitude: '-',
    stay: '3 to 5 days',
    hotels: [],
    restaurants: [],
    spots: [],
    reviews: [],
  );

  static const _data = <String, PlaceInfo>{
    'Hunza Valley': PlaceInfo(
      bestTime: 'Apr to Oct',
      altitude: '2,500 m',
      stay: '4 to 5 days',
      hotels: [
        ['Karimabad Heights Hotel', 'Town centre, fort view', '4.7', 'PKR 14,000'],
        ['Riverside Lodge', 'Near Attabad Lake', '4.5', 'PKR 9,500'],
        ['Eagle View Guest House', 'Budget stay, mountain views', '4.3', 'PKR 5,000'],
      ],
      restaurants: [
        ['Cafe de Hunza', 'Chapshuro and local breads', '4.6', 'PKR 600'],
        ['Walnut Corner', 'Walnut cake and butter tea', '4.4', 'PKR 400'],
        ['Fort View Kitchen', 'Rooftop dinner, BBQ', '4.5', 'PKR 1,200'],
      ],
      spots: [
        ['Baltit Fort', 'Old fort above Karimabad, 90 minutes, easy'],
        ['Attabad Lake', 'Turquoise lake, boating, 2 hours'],
        ["Eagle's Nest", 'Sunset viewpoint, 3 hours, moderate'],
        ['Passu Cones', 'Famous peaks near the Karakoram Highway'],
      ],
      reviews: [
        ['Ayesha K.', '5', 'Fort views and the lake were unreal. Go in autumn for the colours.', 'Oct 2026'],
        ['Hamza R.', '4', 'Roads are slow after rain, but every stop was worth it.', 'Aug 2026'],
        ['Sana M.', '5', 'Very safe and friendly. Guest houses were clean and simple.', 'Jun 2026'],
      ],
    ),
    'Swat Valley': PlaceInfo(
      bestTime: 'Apr to Oct',
      altitude: '980 m',
      stay: '3 to 4 days',
      hotels: [
        ['Mingora River Hotel', 'Near the river', '4.4', 'PKR 11,000'],
        ['Malam Jabba Lodge', 'Hill resort area', '4.3', 'PKR 8,500'],
        ['Kalam Budget Inn', 'Kalam bazaar', '4.1', 'PKR 4,500'],
      ],
      restaurants: [
        ['Swat Trout House', 'Fresh river trout', '4.5', 'PKR 1,500'],
        ['Kalam Chai Point', 'Tea and snacks by the river', '4.2', 'PKR 300'],
      ],
      spots: [
        ['Malam Jabba', 'Hill station with a chairlift'],
        ['Mahodand Lake', 'Alpine lake past Kalam'],
        ['Butkara Stupa', 'Buddhist heritage site near Mingora'],
      ],
      reviews: [
        ['Usman T.', '5', 'Green everywhere and the river is right next to the road.', 'Sep 2026'],
        ['Mariam A.', '4', 'Crowded on weekends. Weekdays are much calmer.', 'Jul 2026'],
      ],
    ),
    'Skardu': PlaceInfo(
      bestTime: 'May to Sep',
      altitude: '2,230 m',
      stay: '4 to 6 days',
      hotels: [
        ['Shangrila Resort Stay', 'Lower Kachura', '4.6', 'PKR 18,000'],
        ['Indus View Hotel', 'Skardu town', '4.4', 'PKR 10,000'],
        ['Deosai Camp Pods', 'Near Deosai gate', '4.2', 'PKR 6,000'],
      ],
      restaurants: [
        ['Balti Kitchen', 'Balti dishes and apricot dessert', '4.5', 'PKR 900'],
        ['Kachura Cafe', 'Lakeside lunch', '4.3', 'PKR 700'],
      ],
      spots: [
        ['Shangrila Lake', 'Lower Kachura Lake'],
        ['Deosai Plains', 'High plateau, best in summer'],
        ['Shigar Fort', 'Restored fort and museum'],
      ],
      reviews: [
        ['Bilal S.', '5', 'Deosai at sunrise was the best part of our whole trip.', 'Aug 2026'],
        ['Hira N.', '4', 'Book the jeep ahead in peak season. Roads can be rough.', 'Jul 2026'],
      ],
    ),
    'Naran Kaghan': PlaceInfo(
      bestTime: 'Jun to Sep',
      altitude: '2,400 m',
      stay: '3 to 4 days',
      hotels: [
        ['Saif Lake View Hotel', 'Naran bazaar', '4.3', 'PKR 9,000'],
        ['Kunhar Riverside Inn', 'Along the river', '4.2', 'PKR 7,000'],
        ['Kaghan Budget Rooms', 'Near the bus stand', '4.0', 'PKR 4,000'],
      ],
      restaurants: [
        ['Naran Trout Point', 'Grilled trout', '4.4', 'PKR 1,400'],
        ['Lake Side Chai', 'Tea and parathas', '4.2', 'PKR 350'],
      ],
      spots: [
        ['Lake Saif-ul-Malook', 'Famous alpine lake, jeep ride from Naran'],
        ['Lalazar', 'Meadows above Kaghan'],
        ['Babusar Top', 'High pass, open in summer only'],
      ],
      reviews: [
        ['Zain A.', '5', 'The lake is stunning. Start early to beat the traffic.', 'Jul 2026'],
        ['Fatima L.', '3', 'Very crowded in peak season, hotels fill up fast.', 'Jun 2026'],
      ],
    ),
  };
}
