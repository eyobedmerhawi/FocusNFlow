
const { test, before, after, beforeEach } = require('node:test');
const fs = require('node:fs');
const path = require('node:path');

const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} = require('@firebase/rules-unit-testing');

const {
  doc,
  getDoc,
  setDoc,
  deleteDoc,
  serverTimestamp,
  Timestamp,
} = require('firebase/firestore');

let testEnv;

const PROJECT_ID = 'focusnflow-5a5a5';
const GROUP_ID = 'timer-test-group';
const CREATOR = 'creator-user';
const MEMBER = 'member-user';
const OUTSIDER = 'outsider-user';

const TIMER_PATH =
  `study_groups/${GROUP_ID}/timers/shared`;

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      host: '127.0.0.1',
      port: 8080,
      rules: fs.readFileSync(
        path.join(__dirname, '../firestore.rules'),
        'utf8'
      ),
    },
  });
});

after(async () => {
  await testEnv.cleanup();
});

beforeEach(async () => {
  await testEnv.clearFirestore();

  await testEnv.withSecurityRulesDisabled(
    async (context) => {
      const db = context.firestore();

      await setDoc(
        doc(db, 'study_groups', GROUP_ID),
        {
          name: 'Timer Test Group',
          description: 'Shared timer security tests',
          createdBy: CREATOR,
          memberIds: [CREATOR, MEMBER],
          memberCount: 2,
          createdAt: Timestamp.now(),
        }
      );
    }
  );
});

function timerRef(userId) {
  const db = userId
    ? testEnv.authenticatedContext(userId).firestore()
    : testEnv.unauthenticatedContext().firestore();

  return doc(db, TIMER_PATH);
}

function runningTimer(remainingSeconds = 1500) {
  return {
    status: 'running',
    durationSeconds: 1500,
    remainingSeconds,
    startedAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
  };
}

function pausedTimer(remainingSeconds = 1200) {
  return {
    status: 'paused',
    durationSeconds: 1500,
    remainingSeconds,
    startedAt: null,
    updatedAt: serverTimestamp(),
  };
}

function idleTimer() {
  return {
    status: 'idle',
    durationSeconds: 1500,
    remainingSeconds: 1500,
    startedAt: null,
    updatedAt: serverTimestamp(),
  };
}

async function seedTimer(data) {
  await testEnv.withSecurityRulesDisabled(
    async (context) => {
      await setDoc(
        doc(context.firestore(), TIMER_PATH),
        data
      );
    }
  );
}

// AUTHORIZED ACCESS

test('01 - Creator can read an uninitialized timer', async () => {
  await assertSucceeds(
    getDoc(timerRef(CREATOR))
  );
});

test('02 - Creator can start a timer', async () => {
  await assertSucceeds(
    setDoc(timerRef(CREATOR), runningTimer())
  );
});

test('03 - Group member can read the timer', async () => {
  await seedTimer(runningTimer());

  await assertSucceeds(
    getDoc(timerRef(MEMBER))
  );
});

test('04 - Non-member cannot read the timer', async () => {
  await seedTimer(runningTimer());

  await assertFails(
    getDoc(timerRef(OUTSIDER))
  );
});

test('05 - Unauthenticated user cannot read timer', async () => {
  await seedTimer(runningTimer());

  await assertFails(
    getDoc(timerRef(null))
  );
});

// WRITE PERMISSIONS

test('06 - Member cannot create a timer', async () => {
  await assertFails(
    setDoc(timerRef(MEMBER), runningTimer())
  );
});

test('07 - Non-member cannot create a timer', async () => {
  await assertFails(
    setDoc(timerRef(OUTSIDER), runningTimer())
  );
});

test('08 - Member cannot pause an existing timer', async () => {
  await seedTimer(runningTimer());

  await assertFails(
    setDoc(timerRef(MEMBER), pausedTimer())
  );
});

test('09 - Creator can pause an active timer', async () => {
  await seedTimer({
    ...runningTimer(),
    startedAt: Timestamp.fromMillis(
      Date.now() - 300000
    ),
  });

  await assertSucceeds(
    setDoc(timerRef(CREATOR), pausedTimer(1200))
  );
});

test('10 - Creator can resume a paused timer', async () => {
  await seedTimer(pausedTimer(1200));

  await assertSucceeds(
    setDoc(timerRef(CREATOR), runningTimer(1200))
  );
});

test('11 - Creator can reset a running timer', async () => {
  await seedTimer(runningTimer());

  await assertSucceeds(
    setDoc(timerRef(CREATOR), idleTimer())
  );
});

test('12 - Creator cannot delete timer document', async () => {
  await seedTimer(runningTimer());

  await assertFails(
    deleteDoc(timerRef(CREATOR))
  );
});

// INVALID DATA AND TRANSITIONS

test('13 - Invalid timer duration is rejected', async () => {
  await assertFails(
    setDoc(timerRef(CREATOR), {
      ...runningTimer(),
      durationSeconds: 3600,
    })
  );
});

test('14 - Negative remaining time is rejected', async () => {
  await assertFails(
    setDoc(timerRef(CREATOR), runningTimer(-10))
  );
});

test('15 - Remaining time above duration is rejected', async () => {
  await assertFails(
    setDoc(timerRef(CREATOR), runningTimer(1600))
  );
});

test('16 - Invalid timer status is rejected', async () => {
  await assertFails(
    setDoc(timerRef(CREATOR), {
      ...runningTimer(),
      status: 'invalid',
    })
  );
});

test('17 - Arbitrary start timestamp is rejected', async () => {
  await assertFails(
    setDoc(timerRef(CREATOR), {
      ...runningTimer(),
      startedAt: Timestamp.fromMillis(
        Date.now() - 60000
      ),
    })
  );
});

test('18 - Active timer cannot be restarted directly', async () => {
  await seedTimer(runningTimer());

  await assertFails(
    setDoc(timerRef(CREATOR), runningTimer())
  );
});

test('19 - Resume cannot increase remaining time', async () => {
  await seedTimer(pausedTimer(600));

  await assertFails(
    setDoc(timerRef(CREATOR), runningTimer(1200))
  );
});

test('20 - Expired timer can start a new session', async () => {
  await seedTimer({
    ...runningTimer(),
    startedAt: Timestamp.fromMillis(
      Date.now() - 1600000
    ),
  });

  await assertSucceeds(
    setDoc(timerRef(CREATOR), runningTimer())
  );
});

test('21 - Expired timer cannot be paused', async () => {
  await seedTimer({
    ...runningTimer(),
    startedAt: Timestamp.fromMillis(
      Date.now() - 1600000
    ),
  });

  await assertFails(
    setDoc(timerRef(CREATOR), pausedTimer(100))
  );
});

test('22 - Unexpected document fields are rejected', async () => {
  await assertFails(
    setDoc(timerRef(CREATOR), {
      ...runningTimer(),
      unauthorizedField: true,
    })
  );
});

test('23 - Alternate timer document ID is rejected', async () => {
  const db = testEnv
    .authenticatedContext(CREATOR)
    .firestore();

  await assertFails(
    setDoc(
      doc(db, `study_groups/${GROUP_ID}/timers/other`),
      runningTimer()
    )
  );
});

test('24 - Former member loses timer read access', async () => {
  await seedTimer(runningTimer());

  await testEnv.withSecurityRulesDisabled(
    async (context) => {
      await setDoc(
        doc(context.firestore(), 'study_groups', GROUP_ID),
        {
          memberIds: [CREATOR],
          memberCount: 1,
        },
        { merge: true }
      );
    }
  );

  await assertFails(
    getDoc(timerRef(MEMBER))
  );
});
