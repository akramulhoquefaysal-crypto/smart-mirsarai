String textOf(Map<String,dynamic> r,String key)=>(r[key]??'').toString().trim();
String institutionType(Map<String,dynamic> r){
 final raw=textOf(r,'subcategory').toLowerCase();
 final title=(textOf(r,'titleEn')+' '+textOf(r,'titleBn')).toLowerCase();
 if(raw=='primary')return 'Primary Schools';
 if(raw=='madrasa'||raw=='madrasah')return 'Madrasas';
 if(raw.contains('technical')||raw.contains('vocational')||title.contains('vocational')||title.contains('কারিগরি'))return 'Technical and Vocational Institutions';
 if(raw=='school & college'||raw=='higher secondary')return 'Higher Secondary Colleges';
 if(raw=='school'||raw=='secondary')return 'Secondary Schools';
 if(raw=='college')return 'Colleges';
 return 'Other Educational Institutions';
}
const institutionTypes=['Primary Schools','Secondary Schools','Higher Secondary Colleges','Colleges','Madrasas','Technical and Vocational Institutions','Other Educational Institutions'];
String jobDepartment(Map<String,dynamic> r){
 final v=textOf(r,'subcategory').toLowerCase();
 const map={'administration':'Administration','production':'Production','engineering':'Engineering','hr':'Human Resources','accounts':'Accounting and Finance','store & supply chain':'Store and Supply Chain','quality control':'Quality Control'};
 return map[v]??'Other categories';
}
const jobDepartments=['Administration','Production','Engineering','Human Resources','Accounting and Finance','Store and Supply Chain','Quality Control','Other categories'];
bool containsAny(Map<String,dynamic> r,List<String> keys,String query){
 final q=query.trim().toLowerCase();
 return q.isEmpty||keys.any((k)=>textOf(r,k).toLowerCase().contains(q));
}
String cleanInstitutionDescription(String text,String eiin){
 if(eiin.isEmpty)return text;
 return text.replaceAll(RegExp('EIIN\\s*[:：]?\\s*'+RegExp.escape(eiin)+r'[।.;]?'), '').replaceAll(RegExp(r'\s{2,}'),' ').trim();
}
