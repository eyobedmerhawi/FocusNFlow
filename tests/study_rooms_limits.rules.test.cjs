
const { before, after, test } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');

const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} = require('@firebase/rules-unit-testing');

const {
  doc,
  setDoc,
  getDoc,
  updateDoc,
  deleteDoc,
  serverTimestamp,
} = require('firebase/firestore');

let testEnv;

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: 'focusnflow-groups-test',
    firestore: {
      host: '127.0.0.1',
      port: 8080,
      rules: fs.readFileSync('firestore.rules', 'utf8'),
    },
  });
});

after(async () => {
  if (testEnv) {
    await testEnv.cleanup();
  }
});

function asUser(uid) {
  return testEnv.authenticatedContext(uid).firestore();
}

function groupData(creatorId) {
  return {
    name: 'Algorithms Study Group',
    description: 'Practice together',
    createdBy: creatorId,
    memberIds: [creatorId],
    memberCount: 1,
    createdAt: serverTimestamp(),
  };
}

async function seedGroup(groupId, creatorId = 'alice') {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await setDoc(
      doc(context.firestore(), 'study_groups', groupId),
      groupData(creatorId),
    );
  });
}

test('Creator can create a study group', async () => {
  const db = asUser('alice');

  await assertSucceeds(
    setDoc(doc(db, 'study_groups', 'create-allowed'), groupData('alice')),
  );
});

test('Signed-out users cannot read groups', async () => {
  await seedGroup('anonymous-read');

  const db = testEnv.unauthenticatedContext().firestore();

  await assertFails(
    getDoc(doc(db, 'study_groups', 'anonymous-read')),
  );
});

test('Users cannot create groups for another creator', async () => {
  const db = asUser('bob');

  await assertFails(
    setDoc(doc(db, 'study_groups', 'spoof-creator'), groupData('alice')),
  );
});

test('Authenticated users can read groups', async () => {
  await seedGroup('read-allowed');

  await assertSucceeds(
    getDoc(doc(asUser('bob'), 'study_groups', 'read-allowed')),
  );
});

test('Users can join a group', async () => {
  await seedGroup('join-allowed');

  await assertSucceeds(
    updateDoc(doc(asUser('bob'), 'study_groups', 'join-allowed'), {
      memberIds: ['alice', 'bob'],
      memberCount: 2,
    }),
  );
});

test('Members can leave a group', async () => {
  await seedGroup('leave-allowed');

  await testEnv.withSecurityRulesDisabled(async (context) => {
    await updateDoc(
      doc(context.firestore(), 'study_groups', 'leave-allowed'),
      {
        memberIds: ['alice', 'bob'],
        memberCount: 2,
      },
    );
  });

  await assertSucceeds(
    updateDoc(doc(asUser('bob'), 'study_groups', 'leave-allowed'), {
      memberIds: ['alice'],
      memberCount: 1,
    }),
  );
});

test('Creator cannot leave their group', async () => {
  await seedGroup('creator-leave');

  await assertFails(
    updateDoc(doc(asUser('alice'), 'study_groups', 'creator-leave'), {
      memberIds: [],
      memberCount: 0,
    }),
  );
});

test('Users cannot remove other members', async () => {
  await seedGroup('remove-other');

  await testEnv.withSecurityRulesDisabled(async (context) => {
    await updateDoc(
      doc(context.firestore(), 'study_groups', 'remove-other'),
      {
        memberIds: ['alice', 'bob', 'charlie'],
        memberCount: 3,
      },
    );
  });

  await assertFails(
    updateDoc(doc(asUser('bob'), 'study_groups', 'remove-other'), {
      memberIds: ['alice', 'bob'],
      memberCount: 2,
    }),
  );
});

test('Users cannot add another person instead of themselves', async () => {
  await seedGroup('add-other');

  await assertFails(
    updateDoc(doc(asUser('bob'), 'study_groups', 'add-other'), {
      memberIds: ['alice', 'charlie'],
      memberCount: 2,
    }),
  );
});

test('Users cannot change group ownership', async () => {
  await seedGroup('change-owner');

  await assertFails(
    updateDoc(doc(asUser('bob'), 'study_groups', 'change-owner'), {
      createdBy: 'bob',
    }),
  );
});

test('Users cannot falsify the member count', async () => {
  await seedGroup('fake-count');

  await assertFails(
    updateDoc(doc(asUser('bob'), 'study_groups', 'fake-count'), {
      memberIds: ['alice', 'bob'],
      memberCount: 99,
    }),
  );
});

test('Users cannot create duplicate member IDs', async () => {
  await seedGroup('duplicate-members');

  await assertFails(
    updateDoc(doc(asUser('bob'), 'study_groups', 'duplicate-members'), {
      memberIds: ['alice', 'bob', 'bob'],
      memberCount: 3,
    }),
  );
});

test('Users cannot exceed the 50-member limit', async () => {
  await seedGroup('full-group');

  const existingMembers = [
    'alice',
    ...Array.from({ length: 49 }, (_, i) => `member-${i}`),
  ];

  await testEnv.withSecurityRulesDisabled(async (context) => {
    await updateDoc(
      doc(context.firestore(), 'study_groups', 'full-group'),
      {
        memberIds: existingMembers,
        memberCount: 50,
      },
    );
  });

  await assertFails(
    updateDoc(doc(asUser('bob'), 'study_groups', 'full-group'), {
      memberIds: [...existingMembers, 'bob'],
      memberCount: 51,
    }),
  );
});

test('Users cannot delete study groups', async () => {
  await seedGroup('delete-denied');

  await assertFails(
    deleteDoc(doc(asUser('alice'), 'study_groups', 'delete-denied')),
  );
});
