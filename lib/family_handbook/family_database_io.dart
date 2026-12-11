import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';

final Future<Database> familyDatabase = _open();

Future<Database> _open() async {
  final directory = await getApplicationSupportDirectory();
  return databaseFactoryIo.openDatabase(
    '${directory.path}/family_handbook_v1.db',
  );
}
