
const fs = require('node:fs');
const path = require('node:path');
const { test, before, after, beforeEach } = require('node:test');

const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} = require('@firebase/rules-unit-testing');

const {
  doc,
  setDoc,
  updateDoc,
  serverTimestamp,
} = require('firebase/firestore');

let env;

const aliceId = 'alice-test';
const bobId = 'bob-test';

function db(uid) {
  return env.authenticatedContext(uid).firestore();
}

before(async () => {
  const rules = fs.readFileSync(
    path.join(__dirname, '..', 'firestore.rules'),
    'utf8'
  );

  env = await initializeTestEnvironment({
    projectId: 'focusnflow-5a5a5',
    firestore: {
      host: '127.0.0.1',
      port: 8080,
      rules,
    },
  });
});

after(async () => {
  if (env) {
    await env.cleanup();
  }
});

beforeEach(async () => {
  await env.clearFirestore();
});

async function createRoom(roomId = 'room1') {
  const room = doc(db(aliceId), 'study_rooms', roomId);

  await assertSucceeds(
    setDoc(room, {
      name: 'Algorithms Study Room',
      description: 'Study together',
      createdBy: aliceId,
      memberIds: [aliceId],
      memberCount: 1,
      createdAt: serverTimestamp(),
    })
  );

  return room;
}

test('cannot join a room that already has 50 members', async () => {
  await createRoom();

  const members = [
    aliceId,
    ...Array.from({ length: 49 }, (_, i) => `member-${i}`),
  ];

  await env.withSecurityRulesDisabled(async (context) => {
    await updateDoc(
      doc(context.firestore(), 'study_rooms', 'room1'),
      {
        memberIds: members,
        memberCount: 50,
      }
    );
  });

  await assertFails(
    updateDoc(doc(db(bobId), 'study_rooms', 'room1'), {
      memberIds: [...members, bobId],
      memberCount: 51,
    })
  );
});

test('cannot insert duplicate member IDs', async () => {
  await createRoom();

  await assertFails(
    updateDoc(doc(db(bobId), 'study_rooms', 'room1'), {
      memberIds: [aliceId, bobId, bobId],
      memberCount: 3,
    })
  );
});

test('cannot falsify member count', async () => {
  await createRoom();

  await assertFails(
    updateDoc(doc(db(bobId), 'study_rooms', 'room1'), {
      memberIds: [aliceId, bobId],
      memberCount: 25,
    })
  );
});
