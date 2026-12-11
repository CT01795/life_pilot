import 'package:idb_shim/idb_client_native.dart' hide Database;
import 'package:sembast/sembast.dart';
import 'package:sembast_web/utils/jdb.dart';

final Future<Database> familyDatabase = DatabaseFactoryJdb(
  JdbFactoryIdb(idbFactoryWeb),
).openDatabase('family_handbook_v1');
