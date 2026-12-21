'use strict';

const { readFileSync } = require('node:fs');
const { resolve } = require('node:path');
const { describe, it, before, after, beforeEach } = require('node:test');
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
  collection,
  query,
  where,
  orderBy,
  getDocs,
} = require('firebase/firestore');

const PROJECT_ID = 'demo-clb';
const RULES = readFileSync(resolve(__dirname, '../../firestore.rules'), 'utf8');

const ADMIN = { uid: 'admin-1', email: 'admin@example.com', email_verified: true };
const MEMBER = { uid: 'member-1', email: 'member@example.com', email_verified: true };
const MEMBER_UNVERIFIED = {
  uid: 'member-unverified',
  email: 'unverified@example.com',
  email_verified: false,
};
const COACH_A = { uid: 'coach-a', email: 'coach-a@example.com', email_verified: true };
const COACH_A_UNVERIFIED = {
  uid: 'coach-a-unverified',
  email: 'coach-a@example.com',
  email_verified: false,
};
const COACH_B = { uid: 'coach-b', email: 'coach-b@example.com', email_verified: true };
const LEGACY_COACH = {
  uid: 'legacy-coach',
  email: 'legacy@example.com',
  email_verified: false,
};
const STRANGER = { uid: 'stranger-1', email: 'stranger@example.com', email_verified: true };
const INVITEE = { uid: 'invitee-1', email: 'invitee@example.com', email_verified: true };
const INVITEE_UNVERIFIED = {
  uid: 'invitee-unverified',
  email: 'invitee@example.com',
  email_verified: false,
};
const OTHER_INVITEE = {
  uid: 'invitee-2',
  email: 'other-invitee@example.com',
  email_verified: true,
};

let testEnv;

function authed(user) {
  return testEnv.authenticatedContext(user.uid, {
    email: user.email,
    email_verified: user.email_verified,
  }).firestore();
}

function guest() {
  return testEnv.unauthenticatedContext().firestore();
}

async function seed() {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();

    await setDoc(doc(db, 'users', ADMIN.uid), {
      role: 'admin',
      email: ADMIN.email,
      fullName: 'Admin',
    });
    await setDoc(doc(db, 'users', MEMBER.uid), {
      role: 'member_user',
      email: MEMBER.email,
      fullName: 'Member',
      clubId: 'club-a',
      clubName: 'Club A',
      regionId: 'kanto',
      regionName: 'Kanto',
      createdAt: new Date('2024-01-01'),
    });
    await setDoc(doc(db, 'users', MEMBER_UNVERIFIED.uid), {
      role: 'member_user',
      email: MEMBER_UNVERIFIED.email,
      fullName: 'Unverified',
    });
    await setDoc(doc(db, 'users', COACH_A.uid), {
      role: 'member_user',
      email: COACH_A.email,
      fullName: 'Coach A',
    });
    await setDoc(doc(db, 'users', COACH_B.uid), {
      role: 'member_user',
      email: COACH_B.email,
      fullName: 'Coach B',
    });
    await setDoc(doc(db, 'users', LEGACY_COACH.uid), {
      role: 'coach',
      email: LEGACY_COACH.email,
      fullName: 'Legacy Coach',
    });
    await setDoc(doc(db, 'users', 'pending-user'), {
      role: 'member_user',
      email: 'pending@example.com',
      fullName: 'Pending User',
    });
    await setDoc(doc(db, 'users', 'member-b'), {
      role: 'member_user',
      email: 'member-b@example.com',
      fullName: 'Member B',
      clubId: 'club-b',
      clubName: 'Club B',
      regionId: 'kanto',
      regionName: 'Kanto',
      createdAt: new Date('2024-01-01'),
    });
    await setDoc(doc(db, 'users', INVITEE.uid), {
      role: 'member_user',
      email: INVITEE.email,
      fullName: 'Invitee',
    });
    await setDoc(doc(db, 'users', OTHER_INVITEE.uid), {
      role: 'member_user',
      email: OTHER_INVITEE.email,
      fullName: 'Other Invitee',
    });

    await setDoc(doc(db, 'clubs', 'club-a'), {
      name: 'Club A',
      regionId: 'kanto',
      regionName: 'Kanto',
      coaches: [{ email: COACH_A.email, name: 'Coach A' }],
      coachEmails: [COACH_A.email],
      createdAt: new Date('2024-01-01'),
    });
    await setDoc(doc(db, 'clubs', 'club-b'), {
      name: 'Club B',
      regionId: 'kanto',
      regionName: 'Kanto',
      coaches: [{ email: COACH_B.email, name: 'Coach B' }],
      coachEmails: [COACH_B.email],
      createdAt: new Date('2024-01-02'),
    });
    await setDoc(doc(db, 'clubs', 'club-legacy'), {
      name: 'Legacy Club',
      regionId: 'kanto',
      regionName: 'Kanto',
      coachEmail: LEGACY_COACH.email,
      coachName: 'Legacy Coach',
      coachUid: LEGACY_COACH.uid,
      createdAt: new Date('2024-01-03'),
    });

    await setDoc(doc(db, 'sessions', 'session-a'), {
      title: 'Session A',
      clubId: 'club-a',
      date: new Date('2024-06-01'),
    });
    await setDoc(doc(db, 'sessions', 'session-b'), {
      title: 'Session B',
      clubId: 'club-b',
      date: new Date('2024-06-02'),
    });
    await setDoc(doc(db, 'sessions', 'session-legacy'), {
      title: 'Legacy Session',
      clubId: 'club-legacy',
      date: new Date('2024-06-03'),
    });
    await setDoc(doc(db, 'sessions', 'session-no-club'), {
      title: 'No Club',
      date: new Date('2024-06-04'),
    });

    await setDoc(doc(db, 'groups', 'group-a'), {
      name: 'Group A',
      clubId: 'club-a',
      memberIds: [MEMBER.uid, 'other'],
      createdAt: new Date('2024-01-01'),
    });
    await setDoc(doc(db, 'groups', 'group-b'), {
      name: 'Group B',
      clubId: 'club-b',
      memberIds: [MEMBER.uid],
      createdAt: new Date('2024-01-02'),
    });
    await setDoc(doc(db, 'groups', 'group-no-club'), {
      name: 'No Club Group',
      memberIds: [],
      createdAt: new Date('2024-01-03'),
    });
    await setDoc(doc(db, 'groups', 'group-docs'), {
      name: 'Group Docs',
      clubId: 'club-a',
      memberIds: ['cm-member', 'cm-b', MEMBER.uid],
      createdAt: new Date('2024-01-04'),
    });

    await setDoc(doc(db, 'announcements', 'ann-a'), {
      title: 'Ann A',
      clubId: 'club-a',
      createdAt: new Date('2024-01-01'),
    });
    await setDoc(doc(db, 'announcements', 'ann-b'), {
      title: 'Ann B',
      clubId: 'club-b',
      createdAt: new Date('2024-01-02'),
    });

    await setDoc(doc(db, 'club-members', 'cm-member'), {
      userId: MEMBER.uid,
      memberEmail: MEMBER.email,
      memberName: 'Member',
      clubId: 'club-a',
      clubName: 'Club A',
      status: 'active',
      joinedAt: new Date('2024-02-01'),
    });
    await setDoc(doc(db, 'club-members', 'cm-pending'), {
      userId: 'pending-user',
      memberEmail: 'pending@example.com',
      memberName: 'Pending User',
      clubId: 'club-a',
      clubName: 'Club A',
      status: 'pending',
      joinedAt: new Date('2024-02-02'),
    });
    await setDoc(doc(db, 'club-members', 'cm-b'), {
      userId: 'member-b',
      memberEmail: 'member-b@example.com',
      memberName: 'Member B',
      clubId: 'club-b',
      clubName: 'Club B',
      status: 'active',
      joinedAt: new Date('2024-02-03'),
    });
    await setDoc(doc(db, 'club-members', 'cm-unverified'), {
      userId: MEMBER_UNVERIFIED.uid,
      memberEmail: MEMBER_UNVERIFIED.email,
      memberName: 'Unverified',
      clubId: 'club-a',
      status: 'pending',
      joinedAt: new Date('2024-02-04'),
    });

    await setDoc(doc(db, 'registrations', 'reg-1'), {
      fullName: 'Guest',
      status: 'pending',
      createdAt: new Date('2024-01-01'),
    });
    await setDoc(doc(db, 'fund_members', 'fm-1'), {
      name: 'Fund Member',
      order: 1,
    });
    await setDoc(doc(db, 'fund_expenses', 'fe-1'), {
      year: 2024,
      amount: 1000,
    });

    await setDoc(doc(db, 'coachInvites', `club-a_${INVITEE.email}`), {
      clubId: 'club-a',
      clubName: 'Club A',
      email: INVITEE.email,
      name: 'Invitee Coach',
      invitedBy: ADMIN.uid,
      invitedAt: new Date('2024-03-01'),
      status: 'pending',
    });
    await setDoc(doc(db, 'coachInvites', `club-a_${OTHER_INVITEE.email}`), {
      clubId: 'club-a',
      clubName: 'Club A',
      email: OTHER_INVITEE.email,
      name: 'Other Invitee',
      invitedBy: ADMIN.uid,
      invitedAt: new Date('2024-03-02'),
      status: 'pending',
    });
  });
}

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: { rules: RULES },
  });
});

after(async () => {
  await testEnv.cleanup();
});

beforeEach(async () => {
  await testEnv.clearFirestore();
  await seed();
});

describe('blocked cases', () => {
  it('thành viên không tự đổi role', async () => {
    const db = authed(MEMBER);
    await assertFails(updateDoc(doc(db, 'users', MEMBER.uid), { role: 'admin' }));
  });

  it('không tạo users với role admin', async () => {
    const db = authed(STRANGER);
    await assertFails(
      setDoc(doc(db, 'users', STRANGER.uid), {
        role: 'admin',
        email: STRANGER.email,
        fullName: 'Nope',
      }),
    );
  });

  it('HLV CLB A không sửa session CLB B', async () => {
    const db = authed(COACH_A);
    await assertFails(updateDoc(doc(db, 'sessions', 'session-b'), { title: 'Hacked' }));
  });

  it('HLV CLB A không sửa nhóm CLB B', async () => {
    const db = authed(COACH_A);
    await assertFails(updateDoc(doc(db, 'groups', 'group-b'), { name: 'Hacked' }));
  });

  it('HLV CLB A không sửa thành viên CLB B', async () => {
    const db = authed(COACH_A);
    await assertFails(updateDoc(doc(db, 'club-members', 'cm-b'), { status: 'pending' }));
  });

  it('không đổi clubId của session sang CLB khác', async () => {
    const db = authed(COACH_A);
    await assertFails(updateDoc(doc(db, 'sessions', 'session-a'), { clubId: 'club-b' }));
  });

  it('email chưa xác minh không dùng coachEmails', async () => {
    const db = authed(COACH_A_UNVERIFIED);
    await assertFails(
      setDoc(doc(db, 'sessions', 'session-new'), {
        title: 'New',
        clubId: 'club-a',
        date: new Date(),
      }),
    );
  });

  it('người lạ không đọc users', async () => {
    const db = authed(STRANGER);
    await assertFails(getDoc(doc(db, 'users', MEMBER.uid)));
  });

  it('người lạ không đọc club-members', async () => {
    const db = authed(STRANGER);
    await assertFails(getDoc(doc(db, 'club-members', 'cm-member')));
  });

  it('thành viên không tự duyệt pending thành active', async () => {
    const db = authed({
      uid: 'pending-user',
      email: 'pending@example.com',
      email_verified: true,
    });
    await assertFails(updateDoc(doc(db, 'club-members', 'cm-pending'), { status: 'active' }));
  });

  it('thành viên không tự thêm mình vào coachEmails', async () => {
    const db = authed(MEMBER);
    await assertFails(
      updateDoc(doc(db, 'clubs', 'club-a'), {
        coachEmails: [COACH_A.email, MEMBER.email],
      }),
    );
  });
});

describe('guest and public reads', () => {
  it('khách đọc được clubs, sessions, groups, announcements', async () => {
    const db = guest();
    await assertSucceeds(getDoc(doc(db, 'clubs', 'club-a')));
    await assertSucceeds(getDocs(query(collection(db, 'clubs'), orderBy('createdAt'))));
    await assertSucceeds(getDocs(query(collection(db, 'sessions'), orderBy('date'))));
    await assertSucceeds(getDocs(query(collection(db, 'groups'), orderBy('createdAt'))));
    await assertSucceeds(
      getDocs(query(collection(db, 'announcements'), orderBy('createdAt', 'desc'))),
    );
  });

  it('khách tạo được registrations, không đọc được', async () => {
    const db = guest();
    await assertSucceeds(
      setDoc(doc(db, 'registrations', 'reg-guest'), {
        fullName: 'Guest 2',
        createdAt: new Date(),
      }),
    );
    await assertFails(getDoc(doc(db, 'registrations', 'reg-1')));
  });

  it('khách không tạo club-members', async () => {
    const db = guest();
    await assertFails(
      setDoc(doc(db, 'club-members', 'cm-guest'), {
        userId: 'x',
        status: 'pending',
        clubId: 'club-a',
      }),
    );
  });
});

describe('admin', () => {
  it('admin ghi clubs, sessions, groups, announcements', async () => {
    const db = authed(ADMIN);
    await assertSucceeds(updateDoc(doc(db, 'clubs', 'club-a'), { name: 'Club A2' }));
    await assertSucceeds(updateDoc(doc(db, 'sessions', 'session-no-club'), { title: 'Admin' }));
    await assertSucceeds(updateDoc(doc(db, 'groups', 'group-no-club'), { name: 'Admin Group' }));
    await assertSucceeds(updateDoc(doc(db, 'announcements', 'ann-a'), { title: 'Admin Ann' }));
  });

  it('admin list club-members và users theo clubId', async () => {
    const db = authed(ADMIN);
    await assertSucceeds(
      getDocs(query(collection(db, 'club-members'), orderBy('joinedAt', 'desc'))),
    );
    await assertSucceeds(
      getDocs(query(collection(db, 'users'), where('clubId', '==', 'club-a'))),
    );
    await assertSucceeds(
      getDocs(query(collection(db, 'club-members'), where('clubId', '==', 'club-a'))),
    );
  });

  it('admin đọc/ghi quỹ và registrations', async () => {
    const db = authed(ADMIN);
    await assertSucceeds(getDocs(query(collection(db, 'fund_members'), orderBy('order'))));
    await assertSucceeds(getDocs(query(collection(db, 'fund_expenses'), orderBy('year'))));
    await assertSucceeds(
      getDocs(query(collection(db, 'registrations'), orderBy('createdAt', 'desc'))),
    );
    await assertSucceeds(updateDoc(doc(db, 'registrations', 'reg-1'), { status: 'approved' }));
  });

  it('admin đổi role users', async () => {
    const db = authed(ADMIN);
    await assertSucceeds(updateDoc(doc(db, 'users', MEMBER.uid), { role: 'admin' }));
  });
});

describe('member', () => {
  it('thành viên đọc hồ sơ của mình, sửa field hồ sơ', async () => {
    const db = authed(MEMBER);
    await assertSucceeds(getDoc(doc(db, 'users', MEMBER.uid)));
    await assertSucceeds(updateDoc(doc(db, 'users', MEMBER.uid), { fullName: 'Member 2' }));
  });

  it('thành viên tạo hồ sơ role member_user không clubId', async () => {
    const db = authed(STRANGER);
    await assertSucceeds(
      setDoc(doc(db, 'users', STRANGER.uid), {
        role: 'member_user',
        email: STRANGER.email,
        fullName: 'Stranger',
      }),
    );
  });

  it('thành viên không tạo hồ sơ kèm clubId', async () => {
    const db = authed(STRANGER);
    await assertFails(
      setDoc(doc(db, 'users', STRANGER.uid), {
        role: 'member_user',
        email: STRANGER.email,
        clubId: 'club-a',
      }),
    );
  });

  it('thành viên list club-members theo userId và memberEmail', async () => {
    const db = authed(MEMBER);
    await assertSucceeds(
      getDocs(query(collection(db, 'club-members'), where('userId', '==', MEMBER.uid))),
    );
    await assertSucceeds(
      getDocs(
        query(collection(db, 'club-members'), where('memberEmail', '==', MEMBER.email)),
      ),
    );
  });

  it('thành viên tạo club-members pending của chính mình', async () => {
    const db = authed(STRANGER);
    await assertSucceeds(
      setDoc(doc(db, 'users', STRANGER.uid), {
        role: 'member_user',
        email: STRANGER.email,
      }),
    );
    await assertSucceeds(
      setDoc(doc(db, 'club-members', 'cm-new'), {
        userId: STRANGER.uid,
        memberEmail: STRANGER.email,
        memberName: 'Stranger',
        clubId: 'club-b',
        status: 'pending',
        joinedAt: new Date(),
      }),
    );
  });

  it('thành viên chỉ đổi memberName trên club-members', async () => {
    const db = authed(MEMBER);
    await assertSucceeds(
      updateDoc(doc(db, 'club-members', 'cm-member'), { memberName: 'Member New' }),
    );
  });

  it('thành viên tự xoá uid khỏi groups.memberIds', async () => {
    const db = authed(MEMBER);
    await assertSucceeds(
      updateDoc(doc(db, 'groups', 'group-a'), { memberIds: ['other'] }),
    );
  });

  it('thành viên không xoá người khác khỏi nhóm', async () => {
    const db = authed(MEMBER);
    await assertFails(updateDoc(doc(db, 'groups', 'group-a'), { memberIds: [MEMBER.uid] }));
  });

  it('thành viên tự gỡ ID club-members của mình khỏi nhóm', async () => {
    const db = authed(MEMBER);
    await assertSucceeds(
      updateDoc(doc(db, 'groups', 'group-docs'), {
        memberIds: ['cm-b', MEMBER.uid],
      }),
    );
  });

  it('thành viên không gỡ ID club-members của người khác', async () => {
    const db = authed(MEMBER);
    await assertFails(
      updateDoc(doc(db, 'groups', 'group-docs'), {
        memberIds: ['cm-member', MEMBER.uid],
      }),
    );
  });

  it('thành viên không gỡ 2 ID một lúc khỏi nhóm', async () => {
    const db = authed(MEMBER);
    await assertFails(
      updateDoc(doc(db, 'groups', 'group-docs'), { memberIds: ['cm-b'] }),
    );
  });

  it('thành viên không gỡ ID của mình rồi thêm ID khác', async () => {
    const db = authed(MEMBER);
    await assertFails(
      updateDoc(doc(db, 'groups', 'group-docs'), {
        memberIds: ['cm-b', MEMBER.uid, 'intruder'],
      }),
    );
  });

  it('thành viên không ghi sessions', async () => {
    const db = authed(MEMBER);
    await assertFails(updateDoc(doc(db, 'sessions', 'session-a'), { title: 'Nope' }));
  });

  it('thành viên không đọc quỹ', async () => {
    const db = authed(MEMBER);
    await assertFails(getDoc(doc(db, 'fund_members', 'fm-1')));
  });

  it('email chưa xác minh không list club-members theo memberEmail', async () => {
    const db = authed(MEMBER_UNVERIFIED);
    await assertFails(
      getDocs(
        query(
          collection(db, 'club-members'),
          where('memberEmail', '==', MEMBER_UNVERIFIED.email),
        ),
      ),
    );
    await assertSucceeds(
      getDocs(
        query(
          collection(db, 'club-members'),
          where('userId', '==', MEMBER_UNVERIFIED.uid),
        ),
      ),
    );
  });
});

describe('coach', () => {
  it('HLV CLB A tạo/sửa/xoá session, nhóm, thông báo CLB A', async () => {
    const db = authed(COACH_A);
    await assertSucceeds(
      setDoc(doc(db, 'sessions', 'session-a2'), {
        title: 'A2',
        clubId: 'club-a',
        date: new Date(),
      }),
    );
    await assertSucceeds(updateDoc(doc(db, 'sessions', 'session-a'), { title: 'A updated' }));
    await assertSucceeds(deleteDoc(doc(db, 'sessions', 'session-a')));
    await assertSucceeds(updateDoc(doc(db, 'groups', 'group-a'), { name: 'Group A2' }));
    await assertSucceeds(updateDoc(doc(db, 'announcements', 'ann-a'), { title: 'Ann A2' }));
  });

  it('HLV không sửa document không có clubId', async () => {
    const db = authed(COACH_A);
    await assertFails(updateDoc(doc(db, 'sessions', 'session-no-club'), { title: 'Nope' }));
    await assertFails(updateDoc(doc(db, 'groups', 'group-no-club'), { name: 'Nope' }));
  });

  it('HLV list club-members theo clubId đang đứng', async () => {
    const db = authed(COACH_A);
    await assertSucceeds(
      getDocs(
        query(
          collection(db, 'club-members'),
          where('clubId', '==', 'club-a'),
          orderBy('joinedAt', 'desc'),
        ),
      ),
    );
  });

  it('HLV không list toàn bộ club-members', async () => {
    const db = authed(COACH_A);
    await assertFails(
      getDocs(query(collection(db, 'club-members'), orderBy('joinedAt', 'desc'))),
    );
  });

  it('HLV duyệt pending và ghi club fields lên users', async () => {
    const db = authed(COACH_A);
    await assertSucceeds(
      updateDoc(doc(db, 'club-members', 'cm-pending'), { status: 'active' }),
    );
    await assertSucceeds(
      updateDoc(doc(db, 'users', 'pending-user'), {
        clubId: 'club-a',
        clubName: 'Club A',
        regionId: 'kanto',
        regionName: 'Kanto',
      }),
    );
  });

  it('HLV không ghi clubId CLB khác lên users', async () => {
    const db = authed(COACH_A);
    await assertFails(
      updateDoc(doc(db, 'users', 'pending-user'), {
        clubId: 'club-b',
        clubName: 'Club B',
        regionId: 'kanto',
        regionName: 'Kanto',
      }),
    );
  });

  it('HLV không kéo user đang ở CLB B sang CLB mình', async () => {
    const db = authed(COACH_A);
    await assertFails(
      updateDoc(doc(db, 'users', 'member-b'), {
        clubId: 'club-a',
        clubName: 'Club A',
        regionId: 'kanto',
        regionName: 'Kanto',
      }),
    );
  });

  it('HLV không ghi club fields lên user admin', async () => {
    const db = authed(COACH_A);
    await assertFails(
      updateDoc(doc(db, 'users', ADMIN.uid), {
        clubId: 'club-a',
        clubName: 'Club A',
        regionId: 'kanto',
        regionName: 'Kanto',
      }),
    );
  });

  it('HLV CLB cũ coachUid vẫn quản lý được khi email chưa xác minh', async () => {
    const db = authed(LEGACY_COACH);
    await assertSucceeds(
      updateDoc(doc(db, 'sessions', 'session-legacy'), { title: 'Legacy updated' }),
    );
  });

  it('HLV không đổi clubId/userId của club-members', async () => {
    const db = authed(COACH_A);
    await assertFails(
      updateDoc(doc(db, 'club-members', 'cm-pending'), { clubId: 'club-b' }),
    );
  });
});

describe('coach invites', () => {
  const inviteId = `club-a_${INVITEE.email}`;
  const otherInviteId = `club-a_${OTHER_INVITEE.email}`;

  function invitePayload(email, name) {
    return {
      clubId: 'club-b',
      clubName: 'Club B',
      email,
      name,
      invitedBy: ADMIN.uid,
      invitedAt: new Date('2024-04-01'),
      status: 'pending',
    };
  }

  it('admin tạo và huỷ lời mời', async () => {
    const db = authed(ADMIN);
    const newId = `club-b_${STRANGER.email}`;
    await assertSucceeds(
      setDoc(doc(db, 'coachInvites', newId), invitePayload(STRANGER.email, 'New Coach')),
    );
    await assertSucceeds(getDoc(doc(db, 'coachInvites', newId)));
    await assertSucceeds(
      getDocs(query(collection(db, 'coachInvites'), where('clubId', '==', 'club-a'))),
    );
    await assertSucceeds(deleteDoc(doc(db, 'coachInvites', newId)));
  });

  it('người được mời đọc được lời mời của mình, không đọc của người khác', async () => {
    const db = authed(INVITEE);
    await assertSucceeds(getDoc(doc(db, 'coachInvites', inviteId)));
    await assertSucceeds(
      getDocs(query(collection(db, 'coachInvites'), where('email', '==', INVITEE.email))),
    );
    await assertFails(getDoc(doc(db, 'coachInvites', otherInviteId)));
    await assertFails(
      getDocs(query(collection(db, 'coachInvites'), where('email', '==', OTHER_INVITEE.email))),
    );
  });

  it('chấp nhận đúng cách thì thêm HLV được', async () => {
    const db = authed(INVITEE);
    await assertSucceeds(
      updateDoc(doc(db, 'clubs', 'club-a'), {
        coaches: [
          { email: COACH_A.email, name: 'Coach A' },
          { email: INVITEE.email, name: 'Invitee Coach' },
        ],
        coachEmails: [COACH_A.email, INVITEE.email],
      }),
    );
    await assertSucceeds(deleteDoc(doc(db, 'coachInvites', inviteId)));
  });

  it('thêm email khác bị chặn', async () => {
    const db = authed(INVITEE);
    await assertFails(
      updateDoc(doc(db, 'clubs', 'club-a'), {
        coaches: [
          { email: COACH_A.email, name: 'Coach A' },
          { email: OTHER_INVITEE.email, name: 'Invitee Coach' },
        ],
        coachEmails: [COACH_A.email, OTHER_INVITEE.email],
      }),
    );
  });

  it('sửa tên CLB khi chấp nhận bị chặn', async () => {
    const db = authed(INVITEE);
    await assertFails(
      updateDoc(doc(db, 'clubs', 'club-a'), {
        name: 'Hacked',
        coaches: [
          { email: COACH_A.email, name: 'Coach A' },
          { email: INVITEE.email, name: 'Invitee Coach' },
        ],
        coachEmails: [COACH_A.email, INVITEE.email],
      }),
    );
  });

  it('xoá HLV khác khi chấp nhận bị chặn', async () => {
    const db = authed(INVITEE);
    await assertFails(
      updateDoc(doc(db, 'clubs', 'club-a'), {
        coaches: [{ email: INVITEE.email, name: 'Invitee Coach' }],
        coachEmails: [INVITEE.email],
      }),
    );
  });

  it('không có lời mời thì không tự thêm vào CLB', async () => {
    const db = authed(STRANGER);
    await assertFails(
      updateDoc(doc(db, 'clubs', 'club-a'), {
        coaches: [
          { email: COACH_A.email, name: 'Coach A' },
          { email: STRANGER.email, name: 'Stranger' },
        ],
        coachEmails: [COACH_A.email, STRANGER.email],
      }),
    );
  });

  it('email chưa xác minh không chấp nhận lời mời', async () => {
    const db = authed(INVITEE_UNVERIFIED);
    await assertFails(getDoc(doc(db, 'coachInvites', inviteId)));
    await assertFails(
      updateDoc(doc(db, 'clubs', 'club-a'), {
        coaches: [
          { email: COACH_A.email, name: 'Coach A' },
          { email: INVITEE.email, name: 'Invitee Coach' },
        ],
        coachEmails: [COACH_A.email, INVITEE.email],
      }),
    );
    await assertFails(deleteDoc(doc(db, 'coachInvites', inviteId)));
  });

  it('người lạ không đọc/ghi coachInvites', async () => {
    const db = authed(STRANGER);
    await assertFails(getDoc(doc(db, 'coachInvites', inviteId)));
    await assertFails(
      getDocs(query(collection(db, 'coachInvites'), where('clubId', '==', 'club-a'))),
    );
    await assertFails(
      setDoc(
        doc(db, 'coachInvites', `club-a_${STRANGER.email}`),
        invitePayload(STRANGER.email, 'Stranger'),
      ),
    );
    await assertFails(
      updateDoc(doc(db, 'coachInvites', inviteId), { status: 'pending' }),
    );
    await assertFails(deleteDoc(doc(db, 'coachInvites', inviteId)));
  });

  it('khách không đọc/ghi coachInvites', async () => {
    const db = guest();
    await assertFails(getDoc(doc(db, 'coachInvites', inviteId)));
    await assertFails(
      setDoc(
        doc(db, 'coachInvites', `club-b_${STRANGER.email}`),
        invitePayload(STRANGER.email, 'Guest'),
      ),
    );
  });
});
