import 'package:flutter_test/flutter_test.dart';
import 'package:app/directory.dart';

void main(){
  final guide=<Map<String,dynamic>>[
    {'id':'lake','published':true,'titleBn':'Lake'},
    {'id':'park','published':true,'titleBn':'Park'}
  ];
  test('temporary empty live result does not erase guide before migration',(){
    expect(DirectoryData.tourismDisplay(guide,null,migrated:false).length,2);
    expect(DirectoryData.tourismDisplay(guide,[],migrated:false).length,2);
    expect(DirectoryData.tourismDisplay(guide,[{'id':'lake','published':true,'titleBn':'Updated lake'}],migrated:false).length,2);
  });
  test('after migration live publication state is authoritative',(){
    expect(DirectoryData.tourismDisplay(guide,[],migrated:true),isEmpty);
    expect(DirectoryData.tourismDisplay(guide,[guide.first],migrated:true),[guide.first]);
  });
}
