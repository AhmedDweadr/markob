import 'dart:convert';
import 'dart:io';

import 'security.dart';

/// One record, named like the columns in docs/Database.md.
typedef Row = Map<String, dynamic>;

/// Every seed account uses this password. Mock data only.
const seedPassword = 'Markob2026';

/// The whole database as one JSON file, rewritten after every change.
class Store {
  Store._(this._file, this._db);

  final File _file;
  final Map<String, dynamic> _db;

  static Store open(File file) {
    if (file.existsSync()) {
      final store = Store._(file, jsonDecode(file.readAsStringSync()));
      // A db.json from before the locations feature.
      if (!store._db.containsKey('governorates')) {
        store
          .._seedLocations()
          ..save();
      }
      return store;
    }
    return Store._(file, {'users': [], 'companies': [], 'refresh_tokens': []})
      .._seed()
      .._seedLocations()
      ..save();
  }

  List<Row> get users => _table('users');
  List<Row> get companies => _table('companies');
  List<Row> get refreshTokens => _table('refresh_tokens');
  List<Row> get governorates => _table('governorates');
  List<Row> get centers => _table('centers');

  Row? userById(int id) => _find(users, 'id', id);
  Row? userByPhone(String phone) => _find(users, 'mobile_number', phone);
  Row? company(int id) => _find(companies, 'id', id);
  Row? refreshToken(String hash) => _find(refreshTokens, 'token_hash', hash);

  Row addUser(Row user) => _add(users, user);
  Row addCompany(Row company) => _add(companies, company);

  /// Written to a temporary file first, so a crash mid-write cannot leave
  /// half a database.
  void save() {
    _file.parent.createSync(recursive: true);
    final temp = File('${_file.path}.tmp')
      ..writeAsStringSync(const JsonEncoder.withIndent('  ').convert(_db));
    temp.renameSync(_file.path);
  }

  List<Row> _table(String name) => (_db[name] as List).cast<Row>();

  static Row? _find(List<Row> rows, String column, Object value) =>
      rows.where((row) => row[column] == value).firstOrNull;

  // Rows are never removed (deleted accounts stay for old bookings), so
  // the next id is the count plus one.
  static Row _add(List<Row> rows, Row row) {
    final added = {'id': rows.length + 1, ...row};
    rows.add(added);
    return added;
  }

  void _seed() {
    Row company(String name, String status, {String? rejectionReason}) =>
        addCompany({
          'company_name': name,
          'contact_mobile': null,
          'contact_email': null,
          'status': status,
          'rejection_reason': rejectionReason,
        });
    void user(
      String phone,
      String name,
      String role, {
      String status = 'ACTIVE',
      Row? company,
    }) => addUser({
      'full_name': name,
      'mobile_number': phone,
      'password_hash': hashPassword(seedPassword),
      'role': role,
      'status': status,
      'company_id': company?['id'],
    });

    user('+201000000001', 'مدير المنصة', 'PLATFORM_ADMIN');
    user(
      '+201000000002',
      'هشام الدلتا',
      'COMPANY_ADMIN',
      company: company('الدلتا ترانس', 'APPROVED'),
    );
    user(
      '+201000000003',
      'سامي النيل',
      'COMPANY_ADMIN',
      company: company('النيل باص', 'PENDING'),
    );
    user(
      '+201000000004',
      'كريم الصعيد',
      'COMPANY_ADMIN',
      company: company(
        'الصعيد إكسبريس',
        'REJECTED',
        rejectionReason: 'لم نتمكن من التواصل مع رقم الشركة.',
      ),
    );
    user('+201000000005', 'منى حسن', 'CUSTOMER', status: 'SUSPENDED');
    user('+201000000006', 'علي السائق', 'DRIVER');
  }

  /// Sample data for testing, not the full official list.
  void _seedLocations() {
    _db['governorates'] = <Row>[];
    _db['centers'] = <Row>[];
    const data = {
      ('القاهرة', 'Cairo'): [
        ('حلوان', 'Helwan'),
        ('مدينة نصر', 'Nasr City'),
        ('المعادي', 'Maadi'),
      ],
      ('الجيزة', 'Giza'): [
        ('الجيزة', 'Giza'),
        ('6 أكتوبر', '6th of October'),
        ('العياط', 'El Ayyat'),
        ('البدرشين', 'El Badrashein'),
      ],
      ('الإسكندرية', 'Alexandria'): [
        ('برج العرب', 'Borg El Arab'),
        ('العامرية', 'El Amreya'),
      ],
      ('الدقهلية', 'Dakahlia'): [
        ('المنصورة', 'Mansoura'),
        ('طلخا', 'Talkha'),
        ('ميت غمر', 'Mit Ghamr'),
        ('السنبلاوين', 'El Senbellawein'),
      ],
      ('الشرقية', 'Sharqia'): [
        ('الزقازيق', 'Zagazig'),
        ('بلبيس', 'Belbeis'),
        ('منيا القمح', 'Minya El Qamh'),
      ],
      ('أسيوط', 'Asyut'): [
        ('أسيوط', 'Asyut'),
        ('ديروط', 'Dairut'),
        ('منفلوط', 'Manfalut'),
      ],
      ('مطروح', 'Matrouh'): [
        ('مرسى مطروح', 'Marsa Matrouh'),
        ('العلمين', 'El Alamein'),
        ('الضبعة', 'El Dabaa'),
      ],
      // No centers yet: the app still shows it, with an empty center list.
      ('الوادي الجديد', 'New Valley'): [],
    };
    for (final MapEntry(key: (ar, en), value: centers) in data.entries) {
      final governorate = _add(governorates, {
        'governorate_name_ar': ar,
        'governorate_name_en': en,
      });
      for (final (ar, en) in centers) {
        _add(this.centers, {
          'governorate_id': governorate['id'],
          'center_name_ar': ar,
          'center_name_en': en,
        });
      }
    }
  }
}
