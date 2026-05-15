const { onDocumentWritten } = require('firebase-functions/v2/firestore');
const { initializeApp } = require('firebase-admin/app');
const { getMessaging } = require('firebase-admin/messaging');

initializeApp();

const TOPIC = 'schedule_updates';

exports.notifyOnSessionChange = onDocumentWritten('sessions/{sessionId}', async (event) => {
  const before = event.data?.before?.data();
  const after = event.data?.after?.data();

  let title, body;

  if (!before && after) {
    // Tạo mới
    title = 'Lịch tập mới';
    body = `${after.title} - ${formatDate(after.date)} lúc ${after.startTime}`;
  } else if (before && !after) {
    // Xóa
    title = 'Buổi tập đã bị hủy';
    body = `${before.title} ngày ${formatDate(before.date)} đã bị xóa`;
  } else if (before && after) {
    // Cập nhật
    title = 'Lịch tập đã thay đổi';
    body = `${after.title} - ${formatDate(after.date)} lúc ${after.startTime}`;
  } else {
    return;
  }

  const message = {
    topic: TOPIC,
    notification: { title, body },
    android: { notification: { channelId: 'schedule_updates' } },
    apns: { payload: { aps: { sound: 'default' } } },
  };

  await getMessaging().send(message);
  console.log(`FCM sent to topic "${TOPIC}": ${title}`);
});

// Gửi thông báo khi admin tạo/sửa announcement
exports.notifyOnAnnouncement = onDocumentWritten('announcements/{id}', async (event) => {
  const after = event.data?.after?.data();
  if (!after) return; // xóa → không gửi

  const groupIds = after.groupIds ?? ['all'];
  const topics = groupIds.includes('all')
    ? ['all']
    : groupIds.map(id => `group_${id}`);

  const sends = topics.map(topic =>
    getMessaging().send({
      topic,
      notification: { title: after.title, body: after.body },
      android: { notification: { channelId: 'announcements' } },
      apns: { payload: { aps: { sound: 'default' } } },
    })
  );

  await Promise.all(sends);
  console.log(`Announcement FCM sent to topics: ${topics.join(', ')}`);
});

function formatDate(firestoreTimestamp) {
  if (!firestoreTimestamp) return '';
  const date = firestoreTimestamp.toDate();
  return `${date.getDate().toString().padStart(2, '0')}/${(date.getMonth() + 1).toString().padStart(2, '0')}/${date.getFullYear()}`;
}
