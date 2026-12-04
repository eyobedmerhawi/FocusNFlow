
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const { test, before, after, beforeEach } = require('node:test');

const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} = require('@firebase/rules-unit-testing');

const {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  deleteDoc,
  serverTimestamp,
} = require('firebase/firestore');

let env;

const projectId = 'focusnflow-5a5a5';
const aliceId = 'alice-test';
const bobId = 'bob-test';

function db(uid) {
  return env.authenticatedContext(uid).firestore();
}

function roomData(creatorId) {
  return {
    name: 'Algorithms Study Room',
    description: 'Practice algorithms together',
    createdBy: creatorId,
    memberIds: [creatorId],
    memberCount: 1,
    createdAt: serverTimestamp(),
  };
}

before(async () => {
  const rules = fs.readFileSync(
    path.join(__dirname, '..', 'firestore.rules'),
    'utf8'
  );

  env = await initializeTestEnvironment({
    projectId,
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

test('creator can create a valid room', async () => {
  const room = doc(db(aliceId), 'study_rooms', 'room1');

  await assertSucceeds(
    setDoc(room, roomData(aliceId))
  );

  const snapshot = await assertSucceeds(getDoc(room));
  assert.equal(snapshot.data().memberCount, 1);
});

test('signed-out users cannot read rooms', async () => {
  const room = doc(
    env.unauthenticatedContext().firestore(),
    'study_rooms',
    'room1'
  );

  await assertFails(getDoc(room));
});

test('creator cannot impersonate another user', async () => {
  const room = doc(db(aliceId), 'study_rooms', 'room1');

  await assertFails(
    setDoc(room, roomData(bobId))
  );
});

test('another user can join a room', async () => {
  const aliceRoom = doc(db(aliceId), 'study_rooms', 'room1');
  const bobRoom = doc(db(bobId), 'study_rooms', 'room1');

  await assertSucceeds(setDoc(aliceRoom, roomData(aliceId)));

  await assertSucceeds(
    updateDoc(bobRoom, {
      memberIds: [aliceId, bobId],
      memberCount: 2,
    })
  );
});

test('a member can leave their room', async () => {
  const aliceRoom = doc(db(aliceId), 'study_rooms', 'room1');
  const bobRoom = doc(db(bobId), 'study_rooms', 'room1');

  await assertSucceeds(setDoc(aliceRoom, roomData(aliceId)));

  await assertSucceeds(
    updateDoc(bobRoom, {
      memberIds: [aliceId, bobId],
      memberCount: 2,
    })
  );

  await assertSucceeds(
    updateDoc(bobRoom, {
      memberIds: [aliceId],
      memberCount: 1,
    })
  );
});

test('creator cannot leave their own room', async () => {
  const aliceRoom = doc(db(aliceId), 'study_rooms', 'room1');
  const bobRoom = doc(db(bobId), 'study_rooms', 'room1');

  await assertSucceeds(setDoc(aliceRoom, roomData(aliceId)));

  await assertSucceeds(
    updateDoc(bobRoom, {
      memberIds: [aliceId, bobId],
      memberCount: 2,
    })
  );

  await assertFails(
    updateDoc(aliceRoom, {
      memberIds: [bobId],
      memberCount: 1,
    })
  );
});

test('members cannot change room ownership', async () => {
  const aliceRoom = doc(db(aliceId), 'study_rooms', 'room1');
  const bobRoom = doc(db(bobId), 'study_rooms', 'room1');

  await assertSucceeds(setDoc(aliceRoom, roomData(aliceId)));

  await assertFails(
    updateDoc(bobRoom, {
      createdBy: bobId,
    })
  );
});

test('members cannot delete rooms', async () => {
  const aliceRoom = doc(db(aliceId), 'study_rooms', 'room1');

  await assertSucceeds(setDoc(aliceRoom, roomData(aliceId)));

  await assertFails(deleteDoc(aliceRoom));
});

test('a user cannot remove another member', async () => {
  const aliceRoom = doc(db(aliceId), 'study_rooms', 'room1');
  const bobRoom = doc(db(bobId), 'study_rooms', 'room1');

  await assertSucceeds(setDoc(aliceRoom, roomData(aliceId)));

  await assertSucceeds(
    updateDoc(bobRoom, {
      memberIds: [aliceId, bobId],
      memberCount: 2,
    })
  );

  await assertFails(
    updateDoc(aliceRoom, {
      memberIds: [aliceId],
      memberCount: 1,
    })
  );
});

test('a user cannot add another person instead of themselves', async () => {
  const aliceRoom = doc(db(aliceId), 'study_rooms', 'room1');

  await assertSucceeds(setDoc(aliceRoom, roomData(aliceId)));

  await assertFails(
    updateDoc(aliceRoom, {
      memberIds: [aliceId, bobId],
      memberCount: 2,
    })
  );
});
