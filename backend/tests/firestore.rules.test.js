const { before, beforeEach, after, describe, test } = require('node:test');
const fs = require('node:fs');
const path = require('node:path');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, updateDoc, deleteDoc, Timestamp } = require('firebase/firestore');

const PROJECT_ID = 'demo-symmetry-news';
const FIRESTORE_HOST = process.env.FIRESTORE_EMULATOR_HOST;

if (!FIRESTORE_HOST) {
  throw new Error(
    'FIRESTORE_EMULATOR_HOST is not set. Run via `npm run test:rules` so emulator is booted automatically.',
  );
}

const rules = fs.readFileSync(path.resolve(__dirname, '../firestore.rules'), 'utf8');

let testEnv;

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      rules,
      host: FIRESTORE_HOST.split(':')[0],
      port: Number(FIRESTORE_HOST.split(':')[1]),
    },
  });
});

beforeEach(async () => {
  await testEnv.clearFirestore();
});

after(async () => {
  await testEnv.cleanup();
});

async function seedDoc(pathRef, data) {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), pathRef), data);
  });
}

function articleBase(overrides = {}) {
  return {
    authorId: 'author-1',
    authorName: 'Author One',
    authorEmail: 'author1@example.com',
    authorPhotoUrl: null,
    title: 'A title',
    subtitle: 'A subtitle',
    description: 'A subtitle',
    category: 'Tech',
    content: 'A lot of content',
    urlToImage: 'https://img.example.com/pic.jpg',
    thumbnailUrl: 'https://img.example.com/pic.jpg',
    isPublished: false,
    isActive: true,
    createdAt: new Date('2026-01-01T00:00:00.000Z'),
    updatedAt: new Date('2026-01-01T00:00:00.000Z'),
    publishedAt: null,
    favoritesVersion: 0,
    ...overrides,
  };
}

function profileBase(overrides = {}) {
  return {
    name: 'Ada',
    email: 'ada@example.com',
    age: 33,
    photoUrl: null,
    createdAt: new Date('2026-01-01T00:00:00.000Z'),
    updatedAt: new Date('2026-01-01T00:00:00.000Z'),
    ...overrides,
  };
}

function favoriteFromArticle(articleId, overrides = {}) {
  return {
    articleId,
    favoritedAt: new Date('2026-01-01T01:00:00.000Z'),
    favoritesVersion: 0,
    firestoreId: articleId,
    authorId: 'author-1',
    author: 'Author One',
    authorPhotoUrl: null,
    title: 'A title',
    description: 'A subtitle',
    category: 'Tech',
    url: '',
    urlToImage: 'https://img.example.com/pic.jpg',
    publishedAt: '2026-01-01',
    content: 'A lot of content',
    createdAt: new Date('2026-01-01T00:00:00.000Z'),
    updatedAt: new Date('2026-01-01T00:00:00.000Z'),
    isPublished: true,
    isActive: true,
    ...overrides,
  };
}

describe('firestore.rules', () => {
  test('public can read published+active article', async () => {
    await seedDoc(
      'articles/article-public',
      articleBase({ isPublished: true, isActive: true }),
    );

    const anonDb = testEnv.unauthenticatedContext().firestore();
    await assertSucceeds(getDoc(doc(anonDb, 'articles/article-public')));
  });

  test('public cannot read draft article', async () => {
    await seedDoc(
      'articles/article-draft',
      articleBase({ isPublished: false, isActive: true }),
    );

    const anonDb = testEnv.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(anonDb, 'articles/article-draft')));
  });

  test('author can create own article', async () => {
    const authorDb = testEnv.authenticatedContext('author-1').firestore();
    await assertSucceeds(
      setDoc(doc(authorDb, 'articles/new-article'), articleBase()),
    );
  });

  test('authenticated user cannot create article for another authorId', async () => {
    const attackerDb = testEnv.authenticatedContext('attacker').firestore();
    await assertFails(
      setDoc(
        doc(attackerDb, 'articles/hijacked-article'),
        articleBase({ authorId: 'author-1' }),
      ),
    );
  });

  test('author can update own article and preserve immutable fields', async () => {
    await seedDoc('articles/article-own', articleBase());

    const authorDb = testEnv.authenticatedContext('author-1').firestore();
    await assertSucceeds(
      updateDoc(doc(authorDb, 'articles/article-own'), {
        title: 'Updated title',
        updatedAt: new Date('2026-01-02T00:00:00.000Z'),
      }),
    );
  });

  test('non-author cannot update article', async () => {
    await seedDoc('articles/article-own', articleBase());

    const attackerDb = testEnv.authenticatedContext('attacker').firestore();
    await assertFails(
      updateDoc(doc(attackerDb, 'articles/article-own'), {
        title: 'Malicious update',
        updatedAt: new Date('2026-01-02T00:00:00.000Z'),
      }),
    );
  });

  test('owner can read and update own user profile', async () => {
    await seedDoc('users/user-1', profileBase());

    const ownerDb = testEnv.authenticatedContext('user-1').firestore();
    await assertSucceeds(getDoc(doc(ownerDb, 'users/user-1')));
    await assertSucceeds(
      updateDoc(doc(ownerDb, 'users/user-1'), {
        name: 'Ada Updated',
        updatedAt: new Date('2026-01-03T00:00:00.000Z'),
      }),
    );
  });

  test('non-owner cannot read or update another profile', async () => {
    await seedDoc('users/user-1', profileBase());

    const attackerDb = testEnv.authenticatedContext('attacker').firestore();
    await assertFails(getDoc(doc(attackerDb, 'users/user-1')));
    await assertFails(
      updateDoc(doc(attackerDb, 'users/user-1'), {
        name: 'Hacked',
        updatedAt: new Date('2026-01-03T00:00:00.000Z'),
      }),
    );
  });

  test('owner can create favorite for active+published article', async () => {
    await seedDoc(
      'articles/article-public',
      articleBase({ isPublished: true, isActive: true }),
    );

    const ownerDb = testEnv.authenticatedContext('user-1').firestore();
    await assertSucceeds(
      setDoc(
        doc(ownerDb, 'users/user-1/favorites/article-public'),
        favoriteFromArticle('article-public'),
      ),
    );
  });

  test('owner cannot favorite draft article', async () => {
    await seedDoc(
      'articles/article-draft',
      articleBase({ isPublished: false, isActive: true }),
    );

    const ownerDb = testEnv.authenticatedContext('user-1').firestore();
    await assertFails(
      setDoc(
        doc(ownerDb, 'users/user-1/favorites/article-draft'),
        favoriteFromArticle('article-draft'),
      ),
    );
  });

  test('only owner can delete own favorite', async () => {
    await seedDoc(
      'articles/article-public',
      articleBase({ isPublished: true, isActive: true }),
    );
    await seedDoc(
      'users/user-1/favorites/article-public',
      favoriteFromArticle('article-public'),
    );

    const ownerDb = testEnv.authenticatedContext('user-1').firestore();
    const attackerDb = testEnv.authenticatedContext('attacker').firestore();

    await assertFails(
      deleteDoc(doc(attackerDb, 'users/user-1/favorites/article-public')),
    );
    await assertSucceeds(
      deleteDoc(doc(ownerDb, 'users/user-1/favorites/article-public')),
    );
  });

});


describe('finanzas rules', () => {
  const now = () => Timestamp.now();

  function expense(overrides = {}) {
    return {
      type: 'expense',
      amountCents: 123456,
      categoryId: 'cat-1',
      description: 'Alquiler',
      occurredAt: now(),
      createdAt: now(),
      updatedAt: now(),
      paymentMethod: 'transfer',
      walletId: 'wallet-1',
      recipient: null,
      receiptPath: null,
      ...overrides,
    };
  }

  function income(overrides = {}) {
    return {
      type: 'income',
      amountCents: 5000000,
      categoryId: 'cat-2',
      description: 'Sueldo',
      occurredAt: now(),
      createdAt: now(),
      updatedAt: now(),
      ...overrides,
    };
  }

  const movementPath = 'users/user-1/finance_movements/m-1';

  test('owner can create, read and delete own movements', async () => {
    const db = testEnv.authenticatedContext('user-1').firestore();
    await assertSucceeds(setDoc(doc(db, movementPath), expense()));
    await assertSucceeds(getDoc(doc(db, movementPath)));
    await assertSucceeds(setDoc(doc(db, 'users/user-1/finance_movements/i-1'), income()));
    await assertSucceeds(deleteDoc(doc(db, movementPath)));
  });

  test('other users and anonymous visitors cannot read or write', async () => {
    await seedDoc(movementPath, expense());
    const attacker = testEnv.authenticatedContext('attacker').firestore();
    const anon = testEnv.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(attacker, movementPath)));
    await assertFails(setDoc(doc(attacker, 'users/user-1/finance_movements/m-2'), expense()));
    await assertFails(deleteDoc(doc(attacker, movementPath)));
    await assertFails(getDoc(doc(anon, movementPath)));
  });

  test('rejects invalid amounts', async () => {
    const db = testEnv.authenticatedContext('user-1').firestore();
    await assertFails(setDoc(doc(db, movementPath), expense({ amountCents: 0 })));
    await assertFails(setDoc(doc(db, movementPath), expense({ amountCents: -100 })));
    await assertFails(setDoc(doc(db, movementPath), expense({ amountCents: 12.5 })));
    await assertFails(setDoc(doc(db, movementPath), expense({ amountCents: 100000000000 })));
  });

  test('rejects future dates and out of range texts', async () => {
    const db = testEnv.authenticatedContext('user-1').firestore();
    const future = Timestamp.fromMillis(Date.now() + 2 * 24 * 60 * 60 * 1000);
    await assertFails(setDoc(doc(db, movementPath), expense({ occurredAt: future })));
    await assertFails(setDoc(doc(db, movementPath), expense({ description: '' })));
    await assertFails(setDoc(doc(db, movementPath), expense({ description: 'a'.repeat(121) })));
    await assertFails(setDoc(doc(db, movementPath), expense({ recipient: 'a'.repeat(61) })));
  });

  test('expenses can list what other people paid back', async () => {
    const db = testEnv.authenticatedContext('user-1').firestore();
    await assertSucceeds(
      setDoc(doc(db, movementPath), expense({
        reimbursements: [{ person: 'Ana', amountCents: 500 }],
      })),
    );
    await assertFails(setDoc(doc(db, movementPath), expense({ reimbursements: 'Ana' })));
    const tooMany = Array.from({ length: 21 }, () => ({ person: 'Ana', amountCents: 1 }));
    await assertFails(setDoc(doc(db, movementPath), expense({ reimbursements: tooMany })));
  });

  test('transfers need a wallet and cash expenses cannot have one', async () => {
    const db = testEnv.authenticatedContext('user-1').firestore();
    await assertFails(setDoc(doc(db, movementPath), expense({ walletId: null })));
    await assertFails(setDoc(doc(db, movementPath), expense({ paymentMethod: 'cash' })));
    await assertSucceeds(
      setDoc(doc(db, movementPath), expense({ paymentMethod: 'cash', walletId: null })),
    );
    await assertFails(setDoc(doc(db, movementPath), expense({ paymentMethod: 'card' })));
    await assertSucceeds(
      setDoc(doc(db, movementPath), expense({ paymentMethod: 'debit', walletId: 'wallet-1' })),
    );
    await assertFails(
      setDoc(doc(db, movementPath), expense({ paymentMethod: 'debit', walletId: null })),
    );
  });

  test('incomes cannot carry expense fields and extra fields are rejected', async () => {
    const db = testEnv.authenticatedContext('user-1').firestore();
    await assertFails(
      setDoc(doc(db, 'users/user-1/finance_movements/i-1'), income({ paymentMethod: 'cash' })),
    );
    await assertFails(setDoc(doc(db, movementPath), expense({ hacked: true })));
  });

  test('expenses can flag a receipt pending upload, incomes cannot', async () => {
    const db = testEnv.authenticatedContext('user-1').firestore();
    await assertSucceeds(setDoc(doc(db, movementPath), expense({ receiptPending: true })));
    await assertFails(setDoc(doc(db, movementPath), expense({ receiptPending: 'yes' })));
    await assertFails(
      setDoc(doc(db, 'users/user-1/finance_movements/i-1'), income({ receiptPending: true })),
    );
  });

  test('owner can attach a receipt path with a partial update', async () => {
    await seedDoc(movementPath, expense());
    const db = testEnv.authenticatedContext('user-1').firestore();
    await assertSucceeds(
      updateDoc(doc(db, movementPath), {
        receiptPath: 'users/user-1/finance_receipts/m-1.jpg',
        updatedAt: now(),
      }),
    );
  });

  test('categories and wallets validate their names and are private', async () => {
    const db = testEnv.authenticatedContext('user-1').firestore();
    const attacker = testEnv.authenticatedContext('attacker').firestore();
    const category = {
      name: 'Kiosco',
      nameKey: 'kiosco',
      type: 'expense',
      colorValue: 4280391411,
      createdAt: now(),
    };
    await assertSucceeds(setDoc(doc(db, 'users/user-1/finance_categories/c-1'), category));
    await assertFails(
      setDoc(doc(db, 'users/user-1/finance_categories/c-2'), { ...category, name: 'a'.repeat(41) }),
    );
    await assertFails(
      setDoc(doc(db, 'users/user-1/finance_categories/c-3'), { ...category, type: 'other' }),
    );
    await assertFails(getDoc(doc(attacker, 'users/user-1/finance_categories/c-1')));

    const wallet = { name: 'Mercado Pago', nameKey: 'mercado pago', createdAt: now() };
    await assertSucceeds(setDoc(doc(db, 'users/user-1/finance_wallets/w-1'), wallet));
    await assertFails(
      setDoc(doc(db, 'users/user-1/finance_wallets/w-2'), { ...wallet, name: 'a'.repeat(31) }),
    );
    await assertFails(setDoc(doc(attacker, 'users/user-1/finance_wallets/w-3'), wallet));
  });
});
