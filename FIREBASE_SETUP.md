# Firebase setup
1. Enable Cloud Firestore in production mode in project smart-mirsarai.
2. Review and deploy firestore.rules. Client writes are disabled; trusted console operators can manage listings.
3. Add the Android configuration API key as repository Actions secret FIREBASE_API_KEY. Firebase client API keys are not server credentials and will be present in the built app. Apply appropriate restrictions and security rules.
4. Run the Android prototype APK workflow.
5. In Firestore, create collection listings. Each document needs category (Jobs, Economic zone, Healthcare, Emergency, Blood donation, Education, Agriculture, Contacts, Public services, or Tourism), published (boolean), titleBn, titleEn, descriptionBn, descriptionEn (strings).
Only publish verified public information. Never put personal donor phone numbers, private health information or credentials in listings. Authentication, admin dashboard and notifications are not implemented yet.
