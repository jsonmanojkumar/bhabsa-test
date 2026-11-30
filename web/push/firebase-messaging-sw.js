importScripts('https://www.gstatic.com/firebasejs/12.18.0/firebase-app-compat.js');
importScripts('https://www.gstatic.com/firebasejs/12.18.0/firebase-messaging-compat.js');

const options = new URL(self.location.href).searchParams;
firebase.initializeApp({
  apiKey: options.get('apiKey'),
  appId: options.get('appId'),
  projectId: options.get('projectId'),
  messagingSenderId: options.get('messagingSenderId'),
});
firebase.messaging();
