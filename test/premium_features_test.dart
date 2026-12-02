import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/directory_filters.dart';
import 'package:app/government_services.dart';
import 'package:app/job_workspace.dart';

void main(){
 test('existing institution categories normalize without rewriting records',(){
  expect(institutionType({'subcategory':'Primary'}),'Primary Schools');
  expect(institutionType({'subcategory':'School'}),'Secondary Schools');
  expect(institutionType({'subcategory':'School & college'}),'Higher Secondary Colleges');
  expect(institutionType({'subcategory':'College'}),'Colleges');
  expect(institutionType({'subcategory':'Madrasa'}),'Madrasas');
  expect(institutionType({'titleEn':'Vocational institute'}),'Technical and Vocational Institutions');
  expect(institutionType({}),'Other Educational Institutions');
 });
 test('Bangla and English search and missing location are handled',(){
  final row={'titleBn':'মীরসরাই বিদ্যালয়','titleEn':'Mirsharai School','locationEn':'Sonapahar'};
  expect(containsAny(row,['titleBn','titleEn'],'মীরসরাই'),isTrue);
  expect(containsAny(row,['titleBn','titleEn'],'MIRSHARAI'),isTrue);
  expect(containsAny(row,['union'],'unknown'),isFalse);
  expect(cleanInstitutionDescription('EIIN: 104658। পরীক্ষা','104658'),isNot(contains('104658')));
 });
 test('job categories and application destination allowlist',(){
  expect(jobDepartment({'subcategory':'HR'}),'Human Resources');
  expect(jobDepartment({'subcategory':'Store & supply chain'}),'Store and Supply Chain');
  expect(allowedApplicationLink('https://bdjobs.com/h/details/1'),isTrue);
  expect(allowedApplicationLink('https://bdjobs.com.evil.example/'),isFalse);
  expect(allowedApplicationLink('http://bdjobs.com/'),isFalse);
  expect(allowedApplicationLink('https://bdjobs.com@evil.example/'),isFalse);
 });
 test('exam destinations are approved HTTPS hosts',(){
  expect(examServices.length,6);
  expect(examServices.every((s)=>officialExamUrl(s.url)),isTrue);
  expect(officialExamUrl('https://www.nu.ac.bd.evil.example/'),isFalse);
 });
 test('saved jobs are deduplicated, account scoped and statuses manual',()async{
  SharedPreferences.setMockInitialValues({});
  final prefs=await SharedPreferences.getInstance();
  final a=JobWorkspaceStore(prefs,'test-a'),b=JobWorkspaceStore(prefs,'test-b');
  final row={'id':'test-job','titleBn':'পরীক্ষা','titleEn':'Test','company':'Test company'};
  await a.saveJob(row);await a.saveJob(row);
  expect(a.jobs(a.read()).length,1);
  expect(b.jobs(b.read()),isEmpty);
  await a.status('test-job','portal opened');
  expect(a.jobs(a.read()).single['status'],'portal opened');
 });
}
