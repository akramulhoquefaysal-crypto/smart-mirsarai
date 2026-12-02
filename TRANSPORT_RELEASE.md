# Smart Mirsarai V1.8.0 — Transport & Route Information

Based on merged V1.7.0 (33da571575f8fde186f14b290be721d1a85a7122). Transport is a separate Home card; existing ten directory categories, healthcare, donors, weather, login and settings remain intact.

## Data and verification (2026-12-02)
30 records: 23 directed route/mode records (18 exact user-reported fares and 5 source-backed routes with unknown fares), 7 transport/operator/counter records. User-reported fare ranges are preserved verbatim, in BDT per person one way; no return fares or reverse routes are inferred. Unfilled form fields are not evidence of service availability or absence. Route evidence and fare evidence have independent statuses. Every one of the 18 supplied fares is Pending Confirmation, not Verified. A source review date is not a direct confirmation date. No operational time, distance, intermediate stops, or service frequency was inferred. No private driver contacts are included.
The source-backed unknown-fare routes are Thakur Dighi–Madbar Hat CNG, Baraiyarhat–Madbar Hat CNG, Upazila Sadar–Katachhara CNG, Health Complex–Mayani CNG and Health Complex–Durgapur CNG. Historical official route descriptions do not establish current operation. No confirmed current route or fare for the other empty modes.
Public counter phone matches in two directory listings (ENA Mirsarai and Unique Baraiyarhat) are labelled Cross-Checked, not directly confirmed; directory copying remains possible. Conflicting or insufficient contacts omitted. All operators' services and times require current confirmation.
Sources are attached per record in data/transport-seed.json, including government union pages, Inqilab, JagoNews, Suprabhat, local news, public counter directories and TRUCKBD71's institutional page. Facebook searches did not establish independently reliable current fares; no restricted/private groups accessed. The full upazila's transport network is not a complete census.
Bus categories distinguish local service and the reported cross-district Feni direction for browsing, not a verified coach class. No booking, ticket payment, driving/rental instructions, or automatic dispatch. Google Maps links are road directions or address searches, not verified transit routes.

## Implementation
Bilingual route finder with origin, destination, mode, search, separate operator view, 12 category filters, missing-fare filter, source links, verified/cross-checked business dialer, detailed record fields, offline public cache. No reverse or multi-leg route synthesis. Existing authenticated administrator opens Transport management, edits/archives records, checks duplicates, controls active/public status, reviews user corrections, and records append-only audit history. Fare/contact promotion requires distinct HTTPS source URLs and administrator review; software cannot determine source independence or factual truth. Reports require verified email and fixed reason; no free text/private driver details.
Existing app access is unchanged. New Firestore collections: transportDirectory, transportConfig/v1, transportReports. Public reads restricted to published+active. Before migration, bundled data appears as reference; after marker, live rows are authoritative; cache labelled offline. No invented records are shipped.

## Deployment
GitHub commits and APK installation do not deploy Firestore. Authorized project owner can deploy rules and initialize the directory from existing Admin Panel > Transport management > Import researched data. This creates missing records only, keeps edits, writes audit entries, and sets the migration marker. No manual fare entry required. Alternatively use existing authorized Cloud Shell credentials:
```bash
WORKDIR=$(mktemp -d)
git clone --depth 1 --branch transport-v1-8 https://github.com/akramulhoquefaysal-crypto/smart-mirsarai.git "$WORKDIR/app"
cd "$WORKDIR/app"
npx --yes firebase-tools deploy --only firestore:rules --project smart-mirsarai
cd scripts
npm install
node upgrade-transport-v1.mjs --validate-only
node upgrade-transport-v1.mjs
node upgrade-transport-v1.mjs --apply
```
No billing change required for transport directory itself within existing Firestore plan limits. Do not share credentials. Healthcare migration and weather scheduler deployment remain separate.
## QA
6 additional Flutter tests: exact fare preservation, missing prices, directional search, contact/source gates, map URLs, cache, narrow dashboard, detail state. 3 isolated emulator authorization tests: public reads, paired audit and fare validation, correction reports. Existing tests retained. CI security gate before APK/AAB/source packaging. Real device dialing/navigation, production Firebase deployment and import, current transport operations, source independence and APK installation require separate validation. No production migration or live reports were performed by GitHub commits.
