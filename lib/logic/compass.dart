import 'dart:math';

/// حساب اتجاه أعلى الهاتف من الشمال المغناطيسي (بالدرجات، ٠–٣٦٠ باتجاه عقارب الساعة)
/// من قراءة حسّاس التسارع (الجاذبية) وحسّاس المغناطيس — بطريقة أندرويد نفسها (getRotationMatrix).
/// يعيد null إذا كانت القراءة غير صالحة (الهاتف في وضع حرّ أو مجال مغناطيسي ضعيف جداً).
double? headingFrom(double ax, double ay, double az, double mx, double my, double mz) {
  // H = M × A (الشرق)
  var hx = my * az - mz * ay, hy = mz * ax - mx * az, hz = mx * ay - my * ax;
  final normH = sqrt(hx * hx + hy * hy + hz * hz);
  final normA = sqrt(ax * ax + ay * ay + az * az);
  if (normH < 0.1 || normA < 0.1) return null;
  hx /= normH;
  hy /= normH;
  hz /= normH;
  final gx = ax / normA, gy = ay / normA, gz = az / normA;
  // N = A × H (الشمال)
  final my2 = gz * hx - gx * hz;
  final deg = atan2(hy, my2) * 180 / pi;
  return (deg + 360) % 360;
}

/// الفرق بين اتجاهين في المدى (−١٨٠، ١٨٠]: موجب = استدر يميناً.
double turnBy(double from, double to) {
  var d = (to - from) % 360;
  if (d > 180) d -= 360;
  if (d <= -180) d += 360;
  return d;
}

/// تنعيم القراءة حتى لا ترتجف الإبرة (مع مراعاة الالتفاف عند ٣٦٠).
double smooth(double? prev, double next, [double k = 0.15]) {
  if (prev == null) return next;
  return (prev + turnBy(prev, next) * k + 360) % 360;
}
