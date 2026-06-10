class AstroMath {
  /// Normalize angle to 0-360° range.
  static double normalize(double x) {
    double val = x % 360.0;
    if (val < 0) {
      val += 360.0;
    }
    return val;
  }

  /// Get angular distance between two longitudes.
  static double getAngularDistance(double a, double b) {
    double diff = (a - b).abs();
    if (diff > 180.0) {
      diff = 360.0 - diff;
    }
    return diff;
  }

  /// Get zodiac sign from longitude (0-11).
  static int getSign(double lon) {
    return (lon / 30.0).floor() % 12;
  }

  /// Get longitude within sign (0-30).
  static double getSignLon(double lon) {
    double val = lon % 30.0;
    if (val < 0) {
      val += 30.0;
    }
    return val;
  }

  /// Decimal degrees to DMS.
  static String toDms(double deg) {
    int d = deg.floor();
    double mFloat = (deg - d) * 60.0;
    int m = mFloat.floor();
    double s = (mFloat - m) * 60.0;
    return '$d° $m\' ${s.toStringAsFixed(2)}"';
  }
}
