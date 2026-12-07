// Seeds Firestore from mock_data.json.
// Usage (from the seed/ folder):
//   export GOOGLE_APPLICATION_CREDENTIALS=/path/to/serviceAccountKey.json
//   node seed.js
// Safe to re-run: fixed doc IDs mean documents are overwritten, not duplicated,
// and documents removed from mock_data.json are automatically deleted.

const { initializeApp } = require('firebase-admin/app');
const { getFirestore, Timestamp } = require('firebase-admin/firestore');
const data = require('./mock_data.json');

initializeApp(); // reads GOOGLE_APPLICATION_CREDENTIALS
const db = getFirestore();

async function main() {
  const batch = db.batch();
  let count = 0;
  let deletedCount = 0;

  for (const [collection, docs] of Object.entries(data)) {
    const validIds = new Set(Object.keys(docs));
    const existingSnap = await db.collection(collection).get();

    //for del docs not in mock data
    for (const existingDoc of existingSnap.docs) {
      if (!validIds.has(existingDoc.id)) {
        batch.delete(existingDoc.ref);
        deletedCount++;
        console.log(`Deleted stale doc: ${collection}/${existingDoc.id}`);
      }
    }

    for (const [id, fields] of Object.entries(docs)) {
      const doc = { ...fields };
      if (collection === 'routes') {
        doc.last_verified = Timestamp.now();
        if (Array.isArray(doc.path)) {
          doc.path = doc.path.map(([lng, lat]) => ({ lng, lat }));
        }
      }
      batch.set(db.collection(collection).doc(id), doc);
      count++;
    }
  }

  await batch.commit();
  console.log(`Seeded ${count} documents, deleted ${deletedCount} stale documents.`);
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});