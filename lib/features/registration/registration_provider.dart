import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'registration_model.dart';
import 'registration_repository.dart';

final registrationRepositoryProvider =
    Provider<RegistrationRepository>((ref) => RegistrationRepository());

final registrationsStreamProvider =
    StreamProvider<List<RegistrationModel>>((ref) {
  return ref.watch(registrationRepositoryProvider).registrationsStream();
});
