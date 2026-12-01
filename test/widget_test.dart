import 'package:flutter_test/flutter_test.dart';
import 'package:app/directory.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  test('drafts and expired jobs stay hidden',(){
    expect(DirectoryData.visible({'published':false,'category':'Healthcare'}),false);
    expect(DirectoryData.visible({'published':true,'category':'Jobs'}),false);
    expect(DirectoryData.visible({'published':true,'category':'Jobs','expiresAt':'2000-01-01T00:00:00Z'}),false);
    expect(DirectoryData.visible({'published':true,'category':'Jobs','expiresAt':DateTime.now().add(const Duration(days:1)).toIso8601String()}),true);
    expect(DirectoryData.visible({'published':true,'category':'Healthcare'}),true);
    expect(DirectoryData.visible({'published':true,'category':'Jobs','expiresAt':'invalid'}),false);
  });
  test('seed IDs are unique, categories valid and sources HTTPS',() async{
    final rows=await DirectoryData.seed;
    const categories={'Jobs','Economic zone','Healthcare','Emergency','Blood donation','Education','Agriculture','Contacts','Public services','Tourism'};
    expect(rows.length,greaterThan(0));
    expect(rows.map((r)=>r['id']).toSet().length,rows.length);
    expect(rows.map((r)=>r['category']).toSet(),categories);
    for(final row in rows){
      expect(row['titleBn'],isNotEmpty);
      expect(row['titleEn'],isNotEmpty);
      expect(row['sourceUrl'].toString(),startsWith('https://'));
      expect(row['published'],isA<bool>());
      if(row['category']=='Jobs')expect(DateTime.tryParse(row['expiresAt'].toString()),isNotNull);
    }
  });
}
