// AWBAH notification service worker.
// Only shows system notifications (adhan, reminders, «نسمة ذكر») and brings
// the app forward when one is tapped. It does not cache anything, so the web
// app always loads the latest deploy.
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (e) => e.waitUntil(self.clients.claim()));

self.addEventListener('notificationclick', (e) => {
  e.notification.close();
  e.waitUntil(
    self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then((list) => {
      for (const c of list) {
        if (new URL(c.url).origin === self.location.origin && 'focus' in c) return c.focus();
      }
      return self.clients.openWindow('/');
    }),
  );
});
