import 'package:anime_waifu/models/waifu_profile.dart';

class PersonaRepository {
  WaifuProfile getWaifuById(String id) {
    return WaifuProfiles.getById(id);
  }
}
