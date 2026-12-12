import 'dart:io';

/// فك ضغط gzip (أندرويد وويندوز).
List<int> gunzip(List<int> bytes) => gzip.decode(bytes);
