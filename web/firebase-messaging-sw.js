importScripts(
  'https://www.gstatic.com/firebasejs/10.7.0/firebase-app-compat.js'
);
importScripts(
  'https://www.gstatic.com/firebasejs/10.7.0/firebase-messaging-compat.js'
);

firebase.initializeApp({
  apiKey: 'ISI_API_KEY',
  authDomain: 'ISI_AUTH_DOMAIN',
  projectId: 'smart-canteen-1b9f4',
  storageBucket: 'ISI_STORAGE_BUCKET',
  messagingSenderId: 'ISI_MESSAGING_SENDER_ID',
  appId: 'ISI_APP_ID',
});

const messaging = firebase.messaging();

messaging.onBackgroundMessage((payload) => {
  console.log('Pesan FCM diterima:', payload);

  const title =
    payload.notification?.title || 'Taruna Smart Canteen';

  const options = {
    body:
      payload.notification?.body ||
      'Pesanan kamu sudah siap diambil.',
    icon: '/icons/Icon-192.png',
    data: payload.data || {},
  };

  self.registration.showNotification(title, options);
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();

  event.waitUntil(
    clients.matchAll({
      type: 'window',
      includeUncontrolled: true,
    }).then((clientList) => {
      for (const client of clientList) {
        if ('focus' in client) {
          return client.focus();
        }
      }

      if (clients.openWindow) {
        return clients.openWindow('/');
      }
    })
  );
});