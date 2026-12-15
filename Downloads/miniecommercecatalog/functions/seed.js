// Seeds categories + products. Run from the /functions folder (it has firebase-admin):
//   Emulator : FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 node ../scripts/seed.js
//   Real DB  : GOOGLE_APPLICATION_CREDENTIALS=serviceAccount.json node ../scripts/seed.js
const admin = require('firebase-admin');
admin.initializeApp({ projectId: 'minimart-99708' });
const db = admin.firestore();
const now = admin.firestore.FieldValue.serverTimestamp();

const categories = [
  { id: 'electronics', name: 'Electronics', icon: 'devices', imagePath: 'assets/Electronics.png', sortOrder: 1 },
  { id: 'clothing', name: 'Clothing', icon: 'checkroom', imagePath: 'assets/Fashion.png', sortOrder: 2 },
  { id: 'accessories', name: 'Accessories', icon: 'backpack', imagePath: 'assets/Accessories.png', sortOrder: 3 },
];

const products = [
  { id: 'wireless-headphones', name: 'Wireless Headphones', price: 1200, categoryId: 'electronics',
    imagePath: 'assets/Headphones.png', rating: 4.8, ratingCount: 1200, stock: 40,
    description: 'Comfortable wireless headphones with clear sound. Perfect for listening to music and enjoying your favorite videos.' },
  { id: 'smart-watch', name: 'Smart Watch', price: 1800, categoryId: 'electronics',
    imagePath: 'assets/SmartWatch.png', rating: 4.7, ratingCount: 856, stock: 25,
    description: 'A stylish smartwatch for everyday use. Its modern design makes it a great accessory.' },
  { id: 'casual-t-shirt', name: 'Casual T-Shirt', price: 450, categoryId: 'clothing',
    imagePath: 'assets/CasualShirt.png', rating: 4.5, ratingCount: 640, stock: 120,
    description: 'A comfortable T-shirt for casual outfits. An excellent choice for everyday wear.' },
  { id: 'running-shoes', name: 'Running Shoes', price: 1500, categoryId: 'clothing',
    imagePath: 'assets/RunningShoes.png', rating: 4.6, ratingCount: 932, stock: 60,
    description: 'Lightweight shoes for running and walking. Designed for comfortable everyday movement.' },
  { id: 'coffee-mug', name: 'Coffee Mug', price: 180, categoryId: 'accessories',
    imagePath: 'assets/CoffeMug.png', rating: 4.4, ratingCount: 310, stock: 200,
    description: 'A simple mug for your favorite hot drinks. Enjoy your coffee or tea at home or at work.' },
  { id: 'travel-backpack', name: 'Travel Backpack', price: 850, categoryId: 'accessories',
    imagePath: 'assets/TravelBackpack.png', rating: 4.7, ratingCount: 578, stock: 45,
    description: 'A practical backpack for school and travel. Carry your everyday essentials conveniently.' },
];

// Prefix keywords so "wir" matches "Wireless Headphones" using array-contains.
function keywords(...texts) {
  const out = new Set();
  for (const word of texts.join(' ').toLowerCase().split(/[^a-z0-9]+/).filter(Boolean)) {
    for (let i = 2; i <= word.length; i++) out.add(word.slice(0, i));
  }
  return [...out];
}

(async () => {
  const batch = db.batch();
  const counts = {};
  products.forEach(p => (counts[p.categoryId] = (counts[p.categoryId] || 0) + 1));

  for (const c of categories) {
    const { id, ...data } = c;
    batch.set(db.collection('categories').doc(id),
      { ...data, slug: id, isActive: true, productCount: counts[id] || 0, createdAt: now, updatedAt: now });
  }
  const catName = Object.fromEntries(categories.map(c => [c.id, c.name]));
  for (const p of products) {
    const { id, ...data } = p;
    batch.set(db.collection('products').doc(id), {
      ...data,
      nameLower: p.name.toLowerCase(),
      categoryName: catName[p.categoryId],
      searchKeywords: keywords(p.name, catName[p.categoryId]),
      currency: 'EGP', discountPercent: 0,
      isActive: true, isFeatured: ['smart-watch', 'wireless-headphones'].includes(id),
      createdAt: now, updatedAt: now,
    });
  }
  await batch.commit();
  console.log(`Seeded ${categories.length} categories and ${products.length} products.`);
})();