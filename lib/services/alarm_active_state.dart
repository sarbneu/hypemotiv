/// Global notifier for active alarm ringing state (locks navigation until disarmed).
library;

import 'package:flutter/foundation.dart';

class AlarmActiveState {
  static final ValueNotifier<bool> isRinging = ValueNotifier<bool>(false);
}
