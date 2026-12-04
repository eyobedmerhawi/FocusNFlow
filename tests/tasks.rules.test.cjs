
const { initializeTestEnvironment, assertFails, assertSucceeds } =
  require('@firebase/rules-unit-testing');

const fs = require('node:fs');
const { before, after, beforeEach, test } = require('node:test');

let testEnv;

const projectId = 'focusnflow-tasks-rules-test';

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId,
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

beforeEach(async () => {
  await testEnv.clearFirestore();
});

function dbFor(uid) {
  return testEnv.authenticatedContext(uid).firestore();
}

function validTask(uid) {
  return {
    userId: uid,
    title: 'Study for exam',
    description: 'Review class notes',
    completed: false,
    createdAt: new Date(),
  };
}

async function seedTask(id = 'task1', uid = 'user1') {
  await testEnv.withSecurityRulesDisabled(async (context) => {
    await context.firestore()
      .collection('tasks')
      .doc(id)
      .set(validTask(uid));
  });
}

test('Owner can read their task', async () => {
  await seedTask();

  await assertSucceeds(
    dbFor('user1').collection('tasks').doc('task1').get()
  );
});

test('Other user cannot read task', async () => {
  await seedTask();

  await assertFails(
    dbFor('user2').collection('tasks').doc('task1').get()
  );
});

test('Unauthenticated user cannot read task', async () => {
  await seedTask();

  await assertFails(
    testEnv.unauthenticatedContext()
      .firestore().collection('tasks').doc('task1').get()
  );
});

test('Owner can create valid task', async () => {
  await assertSucceeds(
    dbFor('user1').collection('tasks').doc('newTask').set({
      userId: 'user1',
      title: 'New task',
      description: 'Complete assignment',
      completed: false,
      createdAt: require('firebase/firestore').serverTimestamp(),
    })
  );
});

test('User cannot create task for another user', async () => {
  await assertFails(
    dbFor('user2').collection('tasks').doc('newTask').set({
      userId: 'user1',
      title: 'Unauthorized task',
      completed: false,
      createdAt: require('firebase/firestore').serverTimestamp(),
    })
  );
});

test('Empty title is rejected', async () => {
  await assertFails(
    dbFor('user1').collection('tasks').doc('newTask').set({
      userId: 'user1',
      title: '',
      completed: false,
      createdAt: require('firebase/firestore').serverTimestamp(),
    })
  );
});

test('Title longer than 120 characters is rejected', async () => {
  await assertFails(
    dbFor('user1').collection('tasks').doc('newTask').set({
      userId: 'user1',
      title: 'A'.repeat(121),
      completed: false,
      createdAt: require('firebase/firestore').serverTimestamp(),
    })
  );
});

test('Description longer than 1000 characters is rejected', async () => {
  await assertFails(
    dbFor('user1').collection('tasks').doc('newTask').set({
      userId: 'user1',
      title: 'Test',
      description: 'A'.repeat(1001),
      completed: false,
      createdAt: require('firebase/firestore').serverTimestamp(),
    })
  );
});

test('New task cannot start completed', async () => {
  await assertFails(
    dbFor('user1').collection('tasks').doc('newTask').set({
      userId: 'user1',
      title: 'Test',
      completed: true,
      createdAt: require('firebase/firestore').serverTimestamp(),
    })
  );
});

test('Owner can edit title and description', async () => {
  await seedTask();

  await assertSucceeds(
    dbFor('user1').collection('tasks').doc('task1').update({
      title: 'Updated title',
      description: 'Updated description',
    })
  );
});

test('Owner can mark task completed', async () => {
  await seedTask();

  await assertSucceeds(
    dbFor('user1').collection('tasks').doc('task1').update({
      completed: true,
    })
  );
});

test('Owner can add a due date', async () => {
  await seedTask();

  await assertSucceeds(
    dbFor('user1').collection('tasks').doc('task1').update({
      dueAt: new Date('2026-12-09T12:00:00Z'),
    })
  );
});

test('Other user cannot edit task', async () => {
  await seedTask();

  await assertFails(
    dbFor('user2').collection('tasks').doc('task1').update({
      title: 'Unauthorized edit',
    })
  );
});

test('Owner cannot change task userId', async () => {
  await seedTask();

  await assertFails(
    dbFor('user1').collection('tasks').doc('task1').update({
      userId: 'user2',
    })
  );
});

test('Owner cannot remove createdAt', async () => {
  await seedTask();

  const { deleteField } = require('firebase/firestore');

  await assertFails(
    dbFor('user1').collection('tasks').doc('task1').update({
      createdAt: deleteField(),
    })
  );
});

test('Owner can delete their task', async () => {
  await seedTask();

  await assertSucceeds(
    dbFor('user1').collection('tasks').doc('task1').delete()
  );
});

test('Other user cannot delete task', async () => {
  await seedTask();

  await assertFails(
    dbFor('user2').collection('tasks').doc('task1').delete()
  );
});
