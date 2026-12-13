/// Travel direction from a destination city relative to the start place.
/// Port of `direction.py`.
library;

import 'dart:math' as math;

const Map<String, (double, double)> cities = {
  'mumbai': (19.076, 72.8777),
  'bombay': (19.076, 72.8777),
  'delhi': (28.6139, 77.209),
  'new delhi': (28.6139, 77.209),
  'bengaluru': (12.9716, 77.5946),
  'bangalore': (12.9716, 77.5946),
  'hyderabad': (17.385, 78.4867),
  'ahmedabad': (23.0225, 72.5714),
  'chennai': (13.0827, 80.2707),
  'madras': (13.0827, 80.2707),
  'kolkata': (22.5726, 88.3639),
  'calcutta': (22.5726, 88.3639),
  'pune': (18.5204, 73.8567),
  'jaipur': (26.9124, 75.7873),
  'surat': (21.1702, 72.8311),
  'lucknow': (26.8467, 80.9462),
  'kanpur': (26.4499, 80.3319),
  'nagpur': (21.1458, 79.0882),
  'indore': (22.7196, 75.8577),
  'bhopal': (23.2599, 77.4126),
  'visakhapatnam': (17.6868, 83.2185),
  'patna': (25.5941, 85.1376),
  'vadodara': (22.3072, 73.1812),
  'baroda': (22.3072, 73.1812),
  'ghaziabad': (28.6692, 77.4538),
  'ludhiana': (30.901, 75.8573),
  'agra': (27.1767, 78.0081),
  'nashik': (19.9975, 73.7898),
  'ranchi': (23.3441, 85.3096),
  'faridabad': (28.4089, 77.3178),
  'meerut': (28.9845, 77.7064),
  'rajkot': (22.3039, 70.8022),
  'varanasi': (25.3176, 82.9739),
  'banaras': (25.3176, 82.9739),
  'benares': (25.3176, 82.9739),
  'srinagar': (34.0837, 74.7973),
  'amritsar': (31.634, 74.8723),
  'chandigarh': (30.7333, 76.7794),
  'guwahati': (26.1445, 91.7362),
  'thiruvananthapuram': (8.5241, 76.9366),
  'trivandrum': (8.5241, 76.9366),
  'kochi': (9.9312, 76.2673),
  'cochin': (9.9312, 76.2673),
  'coimbatore': (11.0168, 76.9558),
  'madurai': (9.9252, 78.1198),
  'mysuru': (12.2958, 76.6394),
  'mysore': (12.2958, 76.6394),
  'vijayawada': (16.5062, 80.648),
  'warangal': (17.9689, 79.5941),
  'noida': (28.5355, 77.391),
  'gurgaon': (28.4595, 77.0266),
  'gurugram': (28.4595, 77.0266),
  'jabalpur': (23.1815, 79.9864),
  'jamshedpur': (22.8046, 86.2029),
  'raipur': (21.2514, 81.6296),
  'kota': (25.2138, 75.8648),
  'prayagraj': (25.4358, 81.8463),
  'allahabad': (25.4358, 81.8463),
  'gwalior': (26.2183, 78.1828),
  'bhubaneswar': (20.2961, 85.8245),
  'cuttack': (20.4625, 85.883),
  'dehradun': (30.3165, 78.0322),
  'shimla': (31.1048, 77.1734),
  'jammu': (32.7266, 74.857),
  'leh': (34.1526, 77.5771),
  'panaji': (15.4909, 73.8278),
  'goa': (15.4909, 73.8278),
  'mangaluru': (12.9141, 74.856),
  'mangalore': (12.9141, 74.856),
  'hubballi': (15.3647, 75.124),
  'hubli': (15.3647, 75.124),
  'tiruchirappalli': (10.7905, 78.7047),
  'trichy': (10.7905, 78.7047),
  'tirupati': (13.6288, 79.4192),
  'puducherry': (11.9416, 79.8083),
  'pondicherry': (11.9416, 79.8083),
  'aurangabad': (19.8762, 75.3433),
  'chhatrapati sambhajinagar': (19.8762, 75.3433),
  'solapur': (17.6599, 75.9064),
  'kolhapur': (16.705, 74.2433),
  'udaipur': (24.5854, 73.7125),
  'jodhpur': (26.2389, 73.0243),
  'ajmer': (26.4499, 74.6399),
  'bikaner': (28.0229, 73.3119),
  'jaisalmer': (26.9157, 70.9083),
  'bhuj': (23.2472, 69.6683),
  'gandhinagar': (23.2156, 72.6369),
  'jamnagar': (22.4707, 70.0577),
  'bhavnagar': (21.7645, 72.1519),
  'dwarka': (22.2394, 68.9678),
  'somnath': (20.888, 70.4012),
  'haridwar': (29.9457, 78.1642),
  'rishikesh': (30.0869, 78.2676),
  'ayodhya': (26.7922, 82.1998),
  'mathura': (27.4924, 77.6737),
  'vrindavan': (27.5806, 77.7006),
  'puri': (19.8135, 85.8312),
  'konark': (19.8876, 86.0945),
  'shirdi': (19.7661, 74.4773),
  'ujjain': (23.1793, 75.7849),
  'omkareshwar': (22.2452, 76.1514),
  'kashi': (25.3176, 82.9739),
  'gaya': (24.7914, 85.0002),
  'nanded': (19.1383, 77.321),
  'amravati': (20.9374, 77.7796),
  'akola': (20.7002, 77.0082),
  'imphal': (24.817, 93.9368),
  'aizawl': (23.7271, 92.7176),
  'kohima': (25.6751, 94.1086),
  'itanagar': (27.0844, 93.6053),
  'gangtok': (27.3314, 88.6138),
  'shillong': (25.5788, 91.8933),
  'agartala': (23.8315, 91.2868),
  'silchar': (24.8333, 92.7789),
  'dibrugarh': (27.4728, 94.912),
  'port blair': (11.6234, 92.7265),
  'kavaratti': (10.5593, 72.6358),
  'daman': (20.3974, 72.8328),
  'silvassa': (20.2763, 73.0083),
  'kurnool': (15.8281, 78.0373),
  'nellore': (14.4426, 79.9865),
  'guntur': (16.3067, 80.4365),
  'karachi': (24.8607, 67.0011),
  'lahore': (31.5204, 74.3587),
  'kathmandu': (27.7172, 85.324),
  'colombo': (6.9271, 79.8612),
  'dhaka': (23.8103, 90.4125),
  'dubai': (25.2048, 55.2708),
  'london': (51.5074, -0.1278),
  'singapore': (1.3521, 103.8198),
  'new york': (40.7128, -74.006),
};

const Map<String, String> _cardinals = {
  'east': 'east',
  'e': 'east',
  'west': 'west',
  'w': 'west',
  'north': 'north',
  'n': 'north',
  'south': 'south',
  's': 'south',
};

String? normalizeDirection(Object? value) {
  if (value == null) return null;
  return _cardinals[value.toString().trim().toLowerCase()];
}

(double, double)? lookupCity(String? name) {
  if (name == null || name.trim().isEmpty) return null;
  final key = name
      .trim()
      .toLowerCase()
      .replaceAll(',', ' ')
      .split(RegExp(r'\s+'))
      .join(' ');
  return cities[key];
}

double bearingDeg(double lat1, double lon1, double lat2, double lon2) {
  final p1 = lat1 * math.pi / 180.0;
  final p2 = lat2 * math.pi / 180.0;
  final dlon = (lon2 - lon1) * math.pi / 180.0;
  final y = math.sin(dlon) * math.cos(p2);
  final x = math.cos(p1) * math.sin(p2) -
      math.sin(p1) * math.cos(p2) * math.cos(dlon);
  return (math.atan2(y, x) * 180.0 / math.pi + 360.0) % 360.0;
}

String cardinalFromBearing(double deg) {
  final d = deg % 360.0;
  if (d >= 315.0 || d < 45.0) return 'north';
  if (d < 135.0) return 'east';
  if (d < 225.0) return 'south';
  return 'west';
}

String directionFromCoordinates(
        double lat1, double lon1, double lat2, double lon2) =>
    cardinalFromBearing(bearingDeg(lat1, lon1, lat2, lon2));

String? directionFromCity(double lat, double lon, String city) {
  final dest = lookupCity(city);
  if (dest == null) return null;
  return directionFromCoordinates(lat, lon, dest.$1, dest.$2);
}
